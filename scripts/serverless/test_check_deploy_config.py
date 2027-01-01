import pathlib
import tempfile
import unittest

from check_deploy_config import check, missing_required
from check_runtime_inputs import runtime_reference_errors, scalar_value, string_map
from unittest.mock import patch


class DeployConfigChecks(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = pathlib.Path(self.temp.name)
        (self.root / "variables.tf").write_text(
            'variable "region" {\n  type = string\n}\n'
            'variable "optional" {\n  type = string\n  default = ""\n}\n',
            encoding="utf-8",
        )

    def tearDown(self):
        self.temp.cleanup()

    def test_missing_required_input_is_named_without_revealing_values(self):
        self.assertEqual(missing_required(self.root, 'region = "secret"'), [])
        self.assertEqual(missing_required(self.root, 'optional = "x"'), ["region"])

    def test_blank_and_sample_placeholders_fail(self):
        self.assertEqual(missing_required(self.root, 'region = ""'), ["region"])
        self.assertEqual(check(self.root, 'region = "https://example.invalid"'), ["sample placeholder values"])

    def test_runtime_references_read_tfvars_and_variable_defaults(self):
        (self.root / "variables.tf").write_text(
            'variable "database_url_parameter_name" {\n  type = string\n  default = "/bflow/db"\n}\n'
            'variable "write_database_url_parameter_names" {\n  type = map(string)\n'
            '  default = {\n    api = "/bflow/api"\n  }\n}\n',
            encoding="utf-8",
        )
        self.assertEqual(scalar_value("database_url_parameter_name", "", self.root), "/bflow/db")
        self.assertEqual(
            string_map("write_database_url_parameter_names", "", self.root),
            {"api": "/bflow/api"},
        )
        self.assertEqual(scalar_value("gmail_oauth_secret_arn", 'gmail_oauth_secret_arn = "arn:test"', self.root), "arn:test")

    def test_aws_reference_check_never_needs_secret_values(self):
        refs = '\n'.join(
            f'{name} = "/{name}"' for name in (
                "database_url_parameter_name", "polar_secret_parameter_name",
                "polar_access_token_parameter_name", "ses_from_email_parameter_name",
                "recurring_database_url_parameter_name",
                "maintenance_database_url_parameter_name",
            )
        ) + '\nwrite_database_url_parameter_names = {\n  api = "/api-db"\n}\n' + 'gmail_oauth_secret_arn = "arn:test"'
        with patch("check_runtime_inputs.aws_text", side_effect=["SecureString"] * 7 + ["SecureString", "arn:test"]):
            self.assertEqual(runtime_reference_errors(refs, self.root), [])


if __name__ == "__main__":
    unittest.main()
