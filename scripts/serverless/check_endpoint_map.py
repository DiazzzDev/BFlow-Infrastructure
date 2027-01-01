#!/usr/bin/env python3
"""Check the endpoint map against Go, Terraform v1/v2, and parity cases."""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path


ROOT = Path(os.environ.get("SERVERLESS_ROOT", Path(__file__).resolve().parents[2])).resolve()
METHODS = {"GET", "POST", "PUT", "PATCH", "DELETE"}
ROUTE = re.compile(r'["`](GET|POST|PUT|PATCH|DELETE) (/api/v1/[^"`\s]*)["`]')
PATH_LITERAL = re.compile(r'["`](/api/v[12]/[^"`\s]*)["`]')
METHOD_PATH = re.compile(r'http\.Method(Get|Post|Put|Patch|Delete)\s*,\s*["`](/api/v[12]/[^"`\s]*)["`]')
ASSIGNED_PATH = re.compile(r"\b([A-Za-z_]\w*)\s*(?::=|=)\s*[\"`](/api/v1/[^\"`]+)[\"`]")
ROUTE_EXPRESSION = re.compile(r'["`](GET|POST|PUT|PATCH|DELETE) ["`]\s*\+\s*([A-Za-z_]\w*)(?:\s*\+\s*["`]([^"`]*)["`])?')
EXECUTION_NOTE = (
    "This checker only detects a static parity test case. GitHub CI does not run the isolated monolith suite, "
    "so it cannot certify that a case ran in the latest CI run."
)


def terraform_routes(path: Path, local_name: str) -> set[str]:
    source = path.read_text(encoding="utf-8")
    match = re.search(rf"\b{re.escape(local_name)}\s*=\s*\{{(.*?)^  \}}", source, re.S | re.M)
    if not match:
        raise ValueError(f"could not find Terraform local {local_name} in {path.name}")
    return {f"{method} {route}" for method, route in ROUTE.findall(match.group(1))}


def source_routes() -> set[str]:
    routes: set[str] = set()
    for path in (ROOT / "internal").rglob("*.go"):
        if path.name.endswith("_test.go"):
            continue
        source = path.read_text(encoding="utf-8")
        routes.update(f"{method} {route}" for method, route in ROUTE.findall(source))
        assigned = dict(ASSIGNED_PATH.findall(source))
        for method, variable, suffix in ROUTE_EXPRESSION.findall(source):
            if variable in assigned:
                routes.add(f"{method} {assigned[variable]}{suffix}")
        if '"/api/v1/" + handler.kind + "s"' in source:
            for method, suffix in re.findall(r'["`](GET|POST|PUT|PATCH|DELETE) ["`]\s*\+\s*base(?:\s*\+\s*["`]([^"`]*)["`])?', source):
                for kind in ("income", "expense"):
                    routes.add(f"{method} /api/v1/{kind}s{suffix}")
        if 'for _, prefix := range []string{"/api/v1", "/api/v2"}' in source:
            for suffix in re.findall(r'case prefix \+ ["`]([^"`]+)["`]', source):
                routes.update(f"POST {prefix}{suffix}" for prefix in ("/api/v1", "/api/v2"))
        if "request.RequestContext.HTTP.Method != http.MethodPost" in source:
            routes.update(f"POST {route}" for route in PATH_LITERAL.findall(source) if route.endswith("/webhooks/polar"))
    return routes


def expected_v2(route: str) -> str:
    if route.startswith("/api/v1/tranfers"):
        return route.replace("/api/v1/tranfers", "/api/v2/transfers", 1)
    return route.replace("/api/v1/", "/api/v2/", 1)


def route_pattern(route: str) -> re.Pattern[str]:
    segments = route.split("/")
    encoded = [r"[^/]+" if segment.startswith("{") and segment.endswith("}") else re.escape(segment) for segment in segments]
    return re.compile("^" + "/".join(encoded) + "$")


def parity_paths() -> list[tuple[Path, str, str]]:
    files = list((ROOT / "internal" / "parity").glob("*_integration_test.go")) + list((ROOT / "tools" / "parity").glob("*_test.go"))
    results: list[tuple[Path, str, str]] = []
    for path in files:
        source = path.read_text(encoding="utf-8")
        results.extend((path, method, route) for method, route in ROUTE.findall(source))
        results.extend((path, method.upper(), route.split("?", 1)[0]) for method, route in METHOD_PATH.findall(source))
        if path.name == "read_api_integration_test.go" and "TestReadAPIEndpointsMatchMonolith" in source:
            results.extend((path, "GET", route.split("?", 1)[0]) for route in PATH_LITERAL.findall(source))
        if 'const base = "/api/v1/recurring"' in source and "TestRecurringCRUDMatchesMonolith" in source:
            results.extend((path, method, route) for method, route in (
                ("GET", "/api/v1/recurring"), ("GET", "/api/v1/recurring/{id}"),
                ("GET", "/api/v1/recurring/wallet/{walletId}"), ("POST", "/api/v1/recurring"),
                ("PUT", "/api/v1/recurring/{id}"), ("DELETE", "/api/v1/recurring/{id}"),
                ("PATCH", "/api/v1/recurring/{id}/activate"), ("PATCH", "/api/v1/recurring/{id}/deactivate"),
                ("PATCH", "/api/v1/recurring/{id}/end-date"), ("GET", "/api/v1/recurring/wallet/{walletId}"),
            ))
        if path.name == "subscriptions_integration_test.go":
            results.extend((path, method, route) for method, route in (
                ("GET", "/api/v1/subscriptions"), ("GET", "/api/v1/subscriptions/current"),
                ("POST", "/api/v1/subscriptions/checkout"), ("POST", "/api/v1/subscriptions/portal"),
                ("PATCH", "/api/v1/subscriptions/{id}/cancel"), ("POST", "/api/v1/webhooks/polar"),
            ))
        if path.name == "transfers_write_test.go" and "TestTransferCreateParityOnMonolithRoute" in source:
            results.append((path, "POST", "/api/v1/tranfers"))
    return results


def matching_parity(operation: dict, parity: list[tuple[Path, str, str]]) -> list[Path]:
    patterns = [route_pattern(route) for route in (operation.get("routeV1"), operation["routeV2"]) if route]
    return [path for path, method, test_path in parity if method == operation["method"] and any(pattern.fullmatch(test_path) for pattern in patterns)]


def read_exceptions() -> dict[tuple[str, str], dict[str, str]]:
    path = ROOT / "docs" / "parity-exceptions.md"
    if not path.exists():
        return {}
    lines = path.read_text(encoding="utf-8").splitlines()
    header: list[str] | None = None
    exceptions: dict[tuple[str, str], dict[str, str]] = {}
    for line in lines:
        if not line.strip().startswith("|"):
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        normalized = [re.sub(r"[^a-z0-9]", "", cell.lower()) for cell in cells]
        if {"type", "method", "routev1", "reason", "evidence", "ownerstagetest"}.issubset(normalized):
            header = normalized
            continue
        if header is None or all(re.fullmatch(r"[-: ]+", cell or " ") for cell in cells):
            continue
        if len(cells) != len(header):
            raise ValueError("parity exception table row has a different number of cells than its header")
        entry = dict(zip(header, cells, strict=True))
        key = (entry["method"], entry["routev1"])
        if key in exceptions:
            raise ValueError(f"duplicate parity exception for {key[0]} {key[1]}")
        exceptions[key] = entry
    return exceptions


def load_routes(terraform_dir: Path | None = None) -> tuple[set[str], set[str]]:
    terraform_dir = terraform_dir or Path(
        os.environ.get("SERVERLESS_TERRAFORM_DIR", ROOT / "terraform")
    )
    terraform_main_path = terraform_dir / "main.tf"
    terraform_write_path = terraform_dir / "write-path.tf"
    tf_v1 = terraform_routes(terraform_main_path, "read_routes")
    tf_write = terraform_routes(terraform_write_path, "write_routes_v1")
    tf_v1 |= tf_write
    tf_v1 |= terraform_routes(terraform_main_path, "public_api_routes")
    terraform_main = terraform_main_path.read_text(encoding="utf-8")
    terraform_write = terraform_write_path.read_text(encoding="utf-8")
    if 'resource "aws_lambda_function_url" "subscription_webhooks"' in terraform_main:
        tf_v1.add("POST /api/v1/webhooks/polar")
    tf_all = set(tf_v1)
    if "read_routes_v2" not in terraform_main or "write_routes_v2" not in terraform_write:
        raise ValueError("Terraform v2 route expansions are missing")
    if "public_api_routes_v2" not in terraform_main:
        raise ValueError("Terraform public API routes do not define v2 aliases")
    if 'resource "aws_apigatewayv2_route" "public_api"' not in terraform_main or "for_each  = local.all_public_api_routes" not in terraform_main:
        raise ValueError("Terraform public route resource does not consume the v1/v2 route map")
    if 'route == "GET /api/v1/tranfers" ? "GET /api/v2/transfers"' not in terraform_main:
        raise ValueError("Terraform read route expansion is missing the transfer alias")
    if 'route == "POST /api/v1/tranfers" ? "POST /api/v2/transfers"' not in terraform_write:
        raise ValueError("Terraform write route expansion is missing the transfer alias")
    tf_all.update(f"{method} {expected_v2(route)}" for method, route in (item.split(" ", 1) for item in tf_v1))
    return tf_v1, tf_all


def check(terraform_dir: Path | None = None) -> tuple[list[str], dict[str, int]]:
    endpoint_map = json.loads((ROOT / "docs" / "v2-endpoint-map.json").read_text(encoding="utf-8"))
    go_routes = source_routes()
    tf_v1, tf_all = load_routes(terraform_dir)
    parity = parity_paths()
    exceptions = read_exceptions()
    operations = endpoint_map["operations"]
    errors: list[str] = []
    known: dict[tuple[str, str], dict] = {}
    counts = {"implemented": 0, "code": 0, "case": 0, "executed": 0, "partial": 0, "missing_exception": 0}

    for operation in operations:
        method, v1, v2 = operation["method"], operation["routeV1"], operation["routeV2"]
        key = (method, v1)
        known[key] = operation
        route_key = f"{method} {v1}"
        is_declared_implemented = operation.get("status") == "implementada" or operation.get("implementationStatus") == "implementada"
        has_go = route_key in go_routes
        has_tf_v1 = route_key in tf_v1
        has_any_code = has_go or has_tf_v1
        if operation.get("status") == "implementada":
            counts["implemented"] += 1
        if is_declared_implemented or has_any_code:
            counts["code"] += 1
            missing: list[str] = []
            if not has_go:
                missing.append("Go route table")
            if not has_tf_v1:
                missing.append("Terraform v1 route")
            if expected_v2(v1) != v2:
                missing.append("canonical v2 route mapping")
            elif f"{method} {v2}" not in tf_all:
                missing.append("Terraform v2 route mapping")
            if missing:
                errors.append(f"{method} {v2}: missing {', '.join(missing)}")

        test_cases = matching_parity(operation, parity)
        exception = exceptions.get(key)
        parity_status = str(operation.get("parityStatus", "")).upper()
        partial = "PARCIAL" in parity_status or "PARTIAL" in parity_status
        if test_cases:
            counts["case"] += 1
        if partial:
            counts["partial"] += 1
        if parity_status == "EJECUTADA_EN_DOCKER" and operation.get("parityRunDate"):
            if not test_cases:
                errors.append(f"{method} {v2}: executed parity record has no static test case")
            else:
                counts["executed"] += 1

        if is_declared_implemented or has_any_code:
            if not test_cases:
                if exception is None or exception.get("type", "").lower() != "missing-case":
                    errors.append(f"{method} {v2}: no parity case and no documented missing-case exception")
                    counts["missing_exception"] += 1
            elif partial:
                if exception is None or exception.get("type", "").lower() != "partial":
                    errors.append(f"{method} {v2}: partial parity needs a documented partial exception")
            elif exception is not None:
                errors.append(f"{method} {v2}: parity exception is stale because a full case exists")

    for key, exception in exceptions.items():
        operation = known.get(key)
        if operation is None:
            errors.append(f"parity exception does not match an endpoint-map operation: {key[0]} {key[1]}")
            continue
        if any(not exception.get(field, "").strip() for field in ("reason", "evidence", "ownerstagetest")):
            errors.append(f"parity exception needs reason, evidence, and owner stage test: {key[0]} {key[1]}")
            continue
        exception_type = exception.get("type", "").lower()
        test_cases = matching_parity(operation, parity)
        if exception_type == "missing-case" and test_cases:
            errors.append(f"missing-case exception is stale because a test case exists: {key[0]} {key[1]}")
        elif exception_type == "partial" and (not test_cases or "PARCIAL" not in str(operation.get("parityStatus", "")).upper() and "PARTIAL" not in str(operation.get("parityStatus", "")).upper()):
            errors.append(f"partial exception needs a static case and PARCIAL parityStatus: {key[0]} {key[1]}")
        elif exception_type not in {"missing-case", "partial"}:
            errors.append(f"unsupported parity exception type {exception_type!r}: {key[0]} {key[1]}")

    counts["exceptions"] = len(exceptions)
    return errors, counts


def reconcile_unverified_parity() -> int:
    path = ROOT / "docs" / "v2-endpoint-map.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    parity = parity_paths()
    changed = 0
    for operation in data["operations"]:
        if operation.get("status") != "implementada" or matching_parity(operation, parity):
            continue
        operation["status"] = "pendiente"
        operation["implementationStatus"] = "implementada"
        operation["parityStatus"] = "NO VERIFICADO"
        operation["parityEvidence"] = "No matching runnable parity path exists under internal/** or tools/parity/**."
        print(f"Marked pending without parity: {operation['method']} {operation['routeV2']}")
        changed += 1
    if changed:
        path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return changed


def record_executed_parity(run_date: str) -> int:
    """Record a successful local Docker parity run after all suites pass."""
    path = ROOT / "docs" / "v2-endpoint-map.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    parity = parity_paths()
    exceptions = read_exceptions()
    changed = 0
    for operation in data["operations"]:
        key = (operation["method"], operation["routeV1"])
        cases = matching_parity(operation, parity)
        status = str(operation.get("parityStatus", "")).upper()
        if not cases or "PARCIAL" in status or "PARTIAL" in status:
            continue
        if key in exceptions:
            continue
        operation["status"] = "implementada"
        operation["implementationStatus"] = "implementada"
        operation["parityStatus"] = "EJECUTADA_EN_DOCKER"
        operation["parityRunDate"] = run_date
        operation["parityEvidence"] = (
            f"Successful isolated Docker parity run on {run_date}; case detected in "
            f"{cases[0].relative_to(ROOT).as_posix()}."
        )
        changed += 1
    if changed:
        path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Recorded executed Docker parity for {changed} full cases on {run_date}.")
    return changed


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serverless-root", type=Path, default=ROOT)
    parser.add_argument("--terraform-dir", type=Path)
    parser.add_argument("--reconcile-unverified-parity", action="store_true", help="mark implemented entries pending when no parity case exists")
    parser.add_argument("--record-parity-executed", metavar="YYYY-MM-DD", help="after both isolated Docker parity suites pass, record matching full cases as executed")
    arguments = parser.parse_args()
    ROOT = arguments.serverless_root.resolve()
    terraform_dir = arguments.terraform_dir or Path(
        os.environ.get("SERVERLESS_TERRAFORM_DIR", ROOT / "terraform")
    )
    if arguments.reconcile_unverified_parity:
        reconcile_unverified_parity()
    if arguments.record_parity_executed:
        record_executed_parity(arguments.record_parity_executed)
    failures, report = check(terraform_dir)
    print(f"Endpoint map: {report['implemented']} marked implemented; {report['code']} operations have Go/Terraform implementation evidence.")
    print(f"Parity: {report['case']} static test cases detected; {report['executed']} marked as locally executed; {report['partial']} partial; {report['exceptions']} documented exceptions.")
    print(EXECUTION_NOTE)
    if failures:
        print("Endpoint map consistency failed:", file=sys.stderr)
        for failure in failures:
            print(f"- {failure}", file=sys.stderr)
        raise SystemExit(1)
    print("Endpoint map consistency passed: Go and Terraform v1/v2 routes and parity evidence are present or explicitly excepted.")
