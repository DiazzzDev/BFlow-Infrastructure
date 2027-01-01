#!/usr/bin/env python3
"""Compare environment reads reachable from each Lambda command with Terraform."""

from __future__ import annotations

import argparse
import os
import pathlib
import re
import sys


ROOT = pathlib.Path(
    os.environ.get("SERVERLESS_ROOT", pathlib.Path(__file__).resolve().parents[2])
).resolve()
MODULE = (ROOT / "go.mod").read_text(encoding="utf-8").splitlines()[0].split()[1]
IMPLICIT_LAMBDA_ENV = {"AWS_REGION", "AWS_LAMBDA_FUNCTION_NAME"}

# Value overrides passed to secrets.Value are useful for local runs/tests. Lambda
# deployments pass the corresponding *_PARAMETER_NAME and keep secret values in SSM.
LOCAL_SECRET_OVERRIDES = {"DATABASE_URL", "POLAR_ACCESS_TOKEN", "AWS_SES_FROM_EMAIL"}

COMMAND_RESOURCE: dict[str, tuple[str, str | None]] = {
    "authz": ("authz", None),
    "auth": ("public_api", "auth"),
    "contact": ("public_api", "contact"),
    "legal": ("public_api", "legal"),
    "dashboard": ("read_api", "dashboard"),
    "wallets": ("read_api", "wallets"),
    "transactions": ("read_api", "transactions"),
    "transfers": ("read_api", "transfers"),
    "plans": ("read_api", "plans"),
    "budgets": ("read_api", "budgets"),
    "categories": ("read_api", "categories"),
    "notifications": ("read_api", "notifications"),
    "users": ("read_api", "users"),
    "files": ("read_api", "files"),
    "receipts": ("read_api", "receipts"),
    "categories-write": ("write_api", "categories"),
    "budgets-write": ("write_api", "budgets"),
    "wallets-write": ("write_api", "wallets"),
    "incomes-write": ("write_api", "incomes"),
    "expenses-write": ("write_api", "expenses"),
    "transfers-write": ("write_api", "transfers"),
    "recurring-crud": ("write_api", "recurring-crud"),
    "subscriptions-write": ("write_api", "subscriptions"),
    "gmail": ("write_api", "gmail"),
    "maintenance": ("maintenance", None),
    "recurring": ("recurring", None),
    "subscription-webhooks": ("subscription_webhooks", None),
    "gmail-jobs": ("gmail_jobs", None),
    "gmail-auto-sync": ("gmail_auto_sync", None),
    "gmail-import": ("gmail_import", None),
    "subscriptions-jobs": ("subscription_jobs", None),
    "subscription-reminders": ("subscription_reminders", None),
    "receipt-ocr-request": ("receipt_ocr", "request"),
    "receipt-ocr-result": ("receipt_ocr", "result"),
}

EFFECT_CONSTRUCTORS = {
    "NewAWSNotificationDispatcher": "aws_notifications.go",
    "NewAWSContactMailer": "contact_email.go",
    "NewAWSAccountDeletionMailer": "account_deletion_email.go",
    "NewAWSWalletInvitationMailer": "wallet_invitation_email.go",
}


def braced_block(text: str, opening: int) -> tuple[str, int] | None:
    """Return a brace block's content/end, ignoring braces in strings/comments."""
    if opening >= len(text) or text[opening] != "{":
        return None
    depth = 0
    quoted = False
    escaped = False
    line_comment = False
    hash_comment = False
    for index in range(opening, len(text)):
        char = text[index]
        next_char = text[index + 1] if index + 1 < len(text) else ""
        if line_comment or hash_comment:
            if char == "\n":
                line_comment = hash_comment = False
            continue
        if quoted:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                quoted = False
            continue
        if char == '"':
            quoted = True
        elif char == "#":
            hash_comment = True
        elif char == "/" and next_char == "/":
            line_comment = True
        elif char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return text[opening + 1 : index], index + 1
    return None


def matching_blocks(text: str, pattern: str) -> list[tuple[str, str]]:
    blocks = []
    for match in re.finditer(pattern, text):
        opening = match.end() - 1
        block = braced_block(text, opening)
        if block:
            blocks.append((match.group(1), block[0]))
    return blocks


def terraform_sources(terraform_dir: pathlib.Path) -> list[str]:
    return [path.read_text(encoding="utf-8") for path in sorted(terraform_dir.glob("*.tf"))]


def resource_blocks(terraform_dir: pathlib.Path) -> dict[str, str]:
    resources: dict[str, str] = {}
    pattern = r'resource\s+"aws_lambda_function"\s+"([^\"]+)"\s*\{'
    for source in terraform_sources(terraform_dir):
        for name, body in matching_blocks(source, pattern):
            resources[name] = body
    return resources


def local_object(terraform_dir: pathlib.Path, name: str) -> str | None:
    pattern = rf"(?m)^[ \t]*{re.escape(name)}[ \t]*=[ \t]*\{{"
    for source in terraform_sources(terraform_dir):
        match = re.search(pattern, source)
        if match:
            block = braced_block(source, match.end() - 1)
            if block:
                return block[0]
    return None


def map_keys(block: str) -> set[str]:
    return set(re.findall(r"(?:^|[,\n])[ \t]*([A-Z][A-Z0-9_]*)[ \t]*=", block))


def local_map_keys(terraform_dir: pathlib.Path, local_name: str, key: str) -> set[str]:
    value = local_object(terraform_dir, local_name)
    if value is None:
        return set()
    for entry, body in matching_blocks(value, r"(?m)^[ \t]*([A-Za-z0-9_-]+)[ \t]*=[ \t]*\{"):
        if entry == key:
            return map_keys(body)
    inline = re.search(rf"(?m)^[ \t]*{re.escape(key)}[ \t]*=[ \t]*\{{([^}}]*)\}}", value)
    return map_keys(inline.group(1)) if inline else set()


def local_entry_property_keys(terraform_dir: pathlib.Path, local_name: str, entry_key: str, property_name: str) -> set[str]:
    value = local_object(terraform_dir, local_name)
    if value is None:
        return set()
    for entry, body in matching_blocks(value, r"(?m)^[ \t]*([A-Za-z0-9_-]+)[ \t]*=[ \t]*\{"):
        if entry != entry_key:
            continue
        property_match = re.search(rf"(?m)^[ \t]*{re.escape(property_name)}[ \t]*=[ \t]*\{{", body)
        if not property_match:
            return set()
        property_block = braced_block(body, property_match.end() - 1)
        return map_keys(property_block[0]) if property_block else set()
    return set()


def terraform_env(terraform_dir: pathlib.Path, resource: str, key: str | None) -> set[str]:
    body = resource_blocks(terraform_dir).get(resource)
    if body is None:
        return set()
    environment_match = re.search(r"\benvironment\s*\{", body)
    if not environment_match:
        return set()
    environment = braced_block(body, environment_match.end() - 1)
    if not environment:
        return set()
    env_body = environment[0]
    variables_match = re.search(r"\bvariables\s*=", env_body)
    if not variables_match:
        return set()
    expression = env_body[variables_match.end() :]
    names: set[str] = set()

    # Literal map (also the common map passed to merge).
    first_map = re.search(r"\{", expression)
    if first_map:
        literal = braced_block(expression, first_map.start())
        if literal:
            names.update(map_keys(literal[0]))

    if key is not None:
        # Terraform locals used by public/read API for_each resources.
        for local_name in re.findall(r"lookup\(local\.([A-Za-z0-9_]+),\s*each\.key", expression):
            names.update(local_map_keys(terraform_dir, local_name, key))

        # Some resources carry a separate env map in each.value.<property>.
        for local_name in re.findall(r"for_each\s*=\s*local\.([A-Za-z0-9_]+)", body):
            for property_name in re.findall(r"each\.value\.([A-Za-z0-9_]+)", expression):
                names.update(local_entry_property_keys(terraform_dir, local_name, key, property_name))

        # Include map alternatives only for the domain selected by each.key.
        conditional = re.compile(
            r'(contains\s*\(\s*\[([^\]]*)\]\s*,\s*each\.key\s*\)|each\.key\s*==\s*"([^\"]+)")\s*\?\s*\{',
            re.S,
        )
        for match in conditional.finditer(expression):
            allowed = set(re.findall(r'"([^\"]+)"', match.group(2) or ""))
            if match.group(3):
                allowed.add(match.group(3))
            if key not in allowed:
                continue
            branch = braced_block(expression, match.end() - 1)
            if branch:
                names.update(map_keys(branch[0]))

    return names


def go_imports(source: str) -> set[str]:
    imports: set[str] = set()
    pattern = re.compile(r"(?ms)\bimport\s*(?:\((.*?)\)|\"([^\"]+)\")")
    for block, single in pattern.findall(source):
        if single:
            imports.add(single)
        else:
            imports.update(re.findall(r'(?m)^\s*(?:[A-Za-z_.][A-Za-z0-9_.]*\s+)?"([^\"]+)"', block))
    return imports


def package_files(directory: pathlib.Path) -> list[pathlib.Path]:
    return [path for path in directory.glob("*.go") if not path.name.endswith("_test.go")]


def reachable_sources(command_dir: pathlib.Path) -> list[tuple[pathlib.Path, str]]:
    pending = [command_dir]
    visited: set[pathlib.Path] = set()
    found: list[tuple[pathlib.Path, str]] = []
    while pending:
        directory = pending.pop()
        if directory in visited or not directory.is_dir():
            continue
        visited.add(directory)
        # Effects is a package of adapters. Only constructors actually wired by
        # this Lambda contribute environment reads; scanning every adapter here
        # would attribute unrelated SES and email settings to every cmd.
        if directory == ROOT / "internal" / "platform" / "effects":
            continue
        for source_file in package_files(directory):
            if directory == ROOT / "internal" / "receiptapp" and source_file.name == "adapters.go":
                continue
            source = source_file.read_text(encoding="utf-8")
            found.append((source_file, source))
            for import_path in go_imports(source):
                if not import_path.startswith(MODULE + "/"):
                    continue
                relative = import_path[len(MODULE) + 1 :]
                pending.append(ROOT / pathlib.Path(relative))
    if any(re.search(r"\bNewReceiptHandler\s*\(", source) for _, source in found):
        adapter_file = ROOT / "internal" / "receiptapp" / "adapters.go"
        found.append((adapter_file, adapter_file.read_text(encoding="utf-8")))
    wired_calls = {
        constructor
        for _, source in found
        for constructor in EFFECT_CONSTRUCTORS
        if re.search(rf"\b{constructor}\s*\(", source)
    }
    effects_dir = ROOT / "internal" / "platform" / "effects"
    for constructor in sorted(wired_calls):
        source_file = effects_dir / EFFECT_CONSTRUCTORS[constructor]
        found.append((source_file, source_file.read_text(encoding="utf-8")))
    return found


def code_environment_reads(sources: list[tuple[pathlib.Path, str]]) -> tuple[set[str], set[str], set[str]]:
    reads: set[str] = set()
    parameter_name_envs: set[str] = set()
    optional_overrides: set[str] = set()
    getenv = re.compile(r"os\.(?:Getenv|LookupEnv)\(\s*\"([A-Z][A-Z0-9_]*)\"\s*\)")
    secret_value = re.compile(r"secrets\.Value\([^,]+,\s*\"([A-Z][A-Z0-9_]*)\"\s*,\s*\"([A-Z][A-Z0-9_]*)\"\s*\)")
    helper_env = re.compile(r"(?:requiredEnv|secretsEnv)\(([^)]*)\)", re.S)
    for _, source in sources:
        reads.update(getenv.findall(source))
        for direct, parameter_env in secret_value.findall(source):
            optional_overrides.add(direct)
            parameter_name_envs.add(parameter_env)
            reads.add(direct)
            reads.add(parameter_env)
        for arguments in helper_env.findall(source):
            reads.update(re.findall(r'"([A-Z][A-Z0-9_]*)"', arguments))
    return reads, parameter_name_envs, optional_overrides


def compare_environment_names(label: str, reads: set[str], defined: set[str]) -> list[str]:
    """Return missing and unused Terraform environment names for one Lambda."""
    missing = sorted(reads - defined)
    unused = sorted(defined - reads)
    errors = []
    if missing:
        errors.append(f"{label}: read but not defined: {', '.join(missing)}")
    if unused:
        errors.append(f"{label}: defined but not read: {', '.join(unused)}")
    return errors


def configuration_errors(root: pathlib.Path = ROOT, terraform_dir: pathlib.Path | None = None) -> list[str]:
    terraform_dir = terraform_dir or pathlib.Path(
        os.environ.get("SERVERLESS_TERRAFORM_DIR", root / "terraform")
    )
    commands = {path.name: path for path in (root / "cmd").iterdir() if path.is_dir()}
    errors: list[str] = []
    for command in sorted(commands):
        mapping = COMMAND_RESOURCE.get(command)
        if mapping is None:
            errors.append(f"cmd/{command}: no Terraform Lambda mapping")
            continue
        sources = reachable_sources(commands[command])
        reads, _, optional_overrides = code_environment_reads(sources)
        resource, key = mapping
        defined = terraform_env(terraform_dir, resource, key)
        required_reads = reads - optional_overrides - IMPLICIT_LAMBDA_ENV
        label = f"cmd/{command} ({resource}{f'[{key}]' if key else ''})"
        errors.extend(compare_environment_names(label, required_reads, defined))
    for command in sorted(set(COMMAND_RESOURCE) - set(commands)):
        errors.append(f"cmd/{command}: Terraform mapping has no cmd directory")
    return errors


def main() -> int:
    global ROOT, MODULE
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serverless-root", type=pathlib.Path, default=ROOT)
    parser.add_argument("--terraform-dir", type=pathlib.Path)
    arguments = parser.parse_args()

    ROOT = arguments.serverless_root.resolve()
    MODULE = (ROOT / "go.mod").read_text(encoding="utf-8").splitlines()[0].split()[1]
    terraform_dir = arguments.terraform_dir or pathlib.Path(
        os.environ.get("SERVERLESS_TERRAFORM_DIR", ROOT / "terraform")
    )
    errors = configuration_errors(root=ROOT, terraform_dir=terraform_dir)
    if errors:
        print("Lambda configuration mismatch:", file=sys.stderr)
        for error in errors:
            print(f"- {error}", file=sys.stderr)
        return 1
    print(f"Checked environment and SSM parameter-name wiring for {len(COMMAND_RESOURCE)} Lambda commands.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
