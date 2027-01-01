#!/usr/bin/env python3
"""Fail safely when a deploy environment omits required Terraform inputs."""

from __future__ import annotations

import argparse
import os
import pathlib
import re
import sys


VARIABLE_BLOCK = re.compile(r'(?ms)^variable\s+"([^"]+)"\s*\{(.*?)^\}')
PLACEHOLDERS = ("example.invalid", "replace-with", "your-domain", "_example")


def required_variables(terraform_dir: pathlib.Path) -> set[str]:
    required: set[str] = set()
    for source in terraform_dir.glob("*.tf"):
        for match in VARIABLE_BLOCK.finditer(source.read_text(encoding="utf-8")):
            name, body = match.groups()
            if not re.search(r"(?m)^[ \t]*default[ \t]*=", body):
                required.add(name)
    return required


def assigned_value(name: str, text: str) -> str | None:
    assignment = re.compile(rf"(?m)^[ \t]*{re.escape(name)}[ \t]*=[ \t]*(.*?)[ \t]*$")
    match = assignment.search(text)
    return match.group(1).strip() if match else None


def missing_required(terraform_dir: pathlib.Path, tfvars: str) -> list[str]:
    missing = []
    for name in sorted(required_variables(terraform_dir)):
        value = assigned_value(name, tfvars)
        if value is None or value in ("", '""', "''", "null"):
            missing.append(name)
    return missing


def check(terraform_dir: pathlib.Path, tfvars: str) -> list[str]:
    missing = missing_required(terraform_dir, tfvars)
    if any(marker in tfvars.lower() for marker in PLACEHOLDERS):
        missing.append("sample placeholder values")
    return missing


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--terraform-dir", type=pathlib.Path, default=pathlib.Path("terraform"))
    parser.add_argument("--tfvars", type=pathlib.Path)
    args = parser.parse_args()

    tfvars = args.tfvars.read_text(encoding="utf-8") if args.tfvars else os.environ.get("TF_VARS_HCL", "")
    errors = check(args.terraform_dir, tfvars)
    if errors:
        print("Deployment configuration is incomplete: " + ", ".join(errors), file=sys.stderr)
        return 1
    print("All required Terraform inputs are present; values were not printed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
