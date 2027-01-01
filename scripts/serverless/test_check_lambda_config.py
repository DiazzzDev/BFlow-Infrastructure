import tempfile
import unittest
from pathlib import Path
from unittest import mock

import check_lambda_config as checker


class LambdaConfigCheckerTest(unittest.TestCase):
    def test_reports_both_missing_and_unused_environment_names(self) -> None:
        self.assertEqual(
            checker.compare_environment_names("cmd/example", {"USED", "MISSING"}, {"USED", "UNUSED"}),
            [
                "cmd/example: read but not defined: MISSING",
                "cmd/example: defined but not read: UNUSED",
            ],
        )

    def test_reads_environment_names_from_lambda_resource(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            terraform_dir = Path(directory)
            (terraform_dir / "lambda.tf").write_text(
                'resource "aws_lambda_function" "example" {\n'
                '  environment { variables = { FIRST = "one", SECOND = "two" } }\n'
                '}\n',
                encoding="utf-8",
            )
            self.assertEqual(checker.terraform_env(terraform_dir, "example", None), {"FIRST", "SECOND"})

    def test_only_scans_the_effect_constructor_wired_by_the_command(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            module = "example.test/serverless"
            (root / "go.mod").write_text(f"module {module}\n", encoding="utf-8")
            command = root / "cmd" / "example"
            command.mkdir(parents=True)
            (command / "main.go").write_text(
                'package main\nimport "example.test/serverless/internal/platform/effects"\n'
                'func run() { effects.NewAWSContactMailer() }\n',
                encoding="utf-8",
            )
            effects_dir = root / "internal" / "platform" / "effects"
            effects_dir.mkdir(parents=True)
            (effects_dir / "contact_email.go").write_text(
                'package effects\nfunc setup() { os.Getenv("CONTACT_SETTING") }\n', encoding="utf-8"
            )
            (effects_dir / "unused_email.go").write_text(
                'package effects\nfunc setup() { os.Getenv("UNRELATED_SETTING") }\n', encoding="utf-8"
            )
            with mock.patch.object(checker, "ROOT", root), mock.patch.object(checker, "MODULE", module):
                sources = checker.reachable_sources(command)
            reads, _, _ = checker.code_environment_reads(sources)
            self.assertIn("CONTACT_SETTING", reads)
            self.assertNotIn("UNRELATED_SETTING", reads)


if __name__ == "__main__":
    unittest.main()
