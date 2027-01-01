#!/usr/bin/env python3
"""Check AWS metadata for runtime references without reading secret values."""

from __future__ import annotations

import argparse
import pathlib
import re
import subprocess
import sys

from check_deploy_config import VARIABLE_BLOCK, assigned_value


PARAMETER_TYPES = {
    "database_url_parameter_name": {"SecureString"},
    "polar_secret_parameter_name": {"SecureString"},
    "polar_access_token_parameter_name": {"SecureString"},
    "ses_from_email_parameter_name": {"String", "SecureString"},
    "recurring_database_url_parameter_name": {"SecureString"},
    "maintenance_database_url_parameter_name": {"SecureString"},
}


def scalar_value(name: str, tfvars: str, terraform_dir: pathlib.Path) -> str | None:
    value = assigned_value(name, tfvars)
    if value is not None:
        match = re.fullmatch(r'"([^"\n]+)"', value)
        return match.group(1) if match else None
    for source in terraform_dir.glob("*.tf"):
        for match in VARIABLE_BLOCK.finditer(source.read_text(encoding="utf-8")):
            if match.group(1) != name:
                continue
            default = re.search(r'(?m)^[ \t]*default[ \t]*=[ \t]*"([^"\n]+)"', match.group(2))
            return default.group(1) if default else None
    return None


def string_map(name: str, tfvars: str, terraform_dir: pathlib.Path) -> dict[str, str]:
    assignment = re.search(rf"(?ms)^[ \t]*{re.escape(name)}[ \t]*=[ \t]*\{{(.*?)^[ \t]*\}}", tfvars)
    block = assignment.group(1) if assignment else ""
    if not assignment:
        for source in terraform_dir.glob("*.tf"):
            for match in VARIABLE_BLOCK.finditer(source.read_text(encoding="utf-8")):
                if match.group(1) != name:
                    continue
                default = re.search(r"(?ms)^[ \t]*default[ \t]*=[ \t]*\{(.*?)^[ \t]*\}", match.group(2))
                block = default.group(1) if default else ""
                break
    return {
        key: value
        for key, value in re.findall(r'(?m)^[ \t]*([A-Za-z0-9_-]+)[ \t]*=[ \t]*"([^"\n]+)"', block)
    }


def aws_text(*args: str) -> str | None:
    result = subprocess.run(
        ["aws", *args, "--output", "text"],
        check=False,
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        return None
    return result.stdout.strip()


def runtime_reference_errors(tfvars: str, terraform_dir: pathlib.Path) -> list[str]:
    errors: list[str] = []
    references: list[tuple[str, str, set[str]]] = []
    for variable, allowed_types in PARAMETER_TYPES.items():
        value = scalar_value(variable, tfvars, terraform_dir)
        if value:
            references.append((variable, value, allowed_types))
        else:
            errors.append(f"missing parameter reference: {variable}")

    for key, value in string_map("write_database_url_parameter_names", tfvars, terraform_dir).items():
        references.append((f"write_database_url_parameter_names[{key}]", value, {"SecureString"}))

    for variable, name, allowed_types in references:
        actual_type = aws_text(
            "ssm",
            "describe-parameters",
            "--parameter-filters",
            f"Key=Name,Option=Equals,Values={name}",
            "--query",
            "Parameters[0].Type",
        )
        if actual_type not in allowed_types:
            errors.append(f"missing, inaccessible, or wrong-type SSM reference: {variable}")

    secret_arn = scalar_value("gmail_oauth_secret_arn", tfvars, terraform_dir)
    if not secret_arn:
        errors.append("missing Secrets Manager reference: gmail_oauth_secret_arn")
    elif aws_text("secretsmanager", "describe-secret", "--secret-id", secret_arn, "--query", "ARN") != secret_arn:
        errors.append("missing or inaccessible Secrets Manager reference: gmail_oauth_secret_arn")

    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("tfvars", type=pathlib.Path)
    parser.add_argument("--terraform-dir", type=pathlib.Path, default=pathlib.Path("terraform"))
    args = parser.parse_args()
    errors = runtime_reference_errors(args.tfvars.read_text(encoding="utf-8"), args.terraform_dir)
    if errors:
        print("Runtime reference preflight failed: " + "; ".join(errors), file=sys.stderr)
        return 1
    print("Runtime SSM and Secrets Manager references exist; secret values were not read.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
