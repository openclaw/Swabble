"""Check CLI argument validation against a temporary config."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


class CommandTests(unittest.TestCase):
    def setUp(self):
        home = tempfile.TemporaryDirectory()
        self.addCleanup(home.cleanup)
        self.root = Path(home.name)
        self.env = dict(os.environ, HOME=home.name, CFFIXED_USER_HOME=home.name,
                        SWABBLE_LAUNCH_AGENTS_DIR=str(self.root / "agents"))

    def cli(self, *args, **overrides):
        return subprocess.run([BINARY, *args], env=dict(self.env, **overrides), cwd=self.root,
                              text=True, capture_output=True, timeout=10)

    def test_help_does_not_execute_commands(self):
        for command in ("", "serve", "transcribe", "test-hook", "mic", "mic list", "mic set",
                        "service", "service install", "service uninstall", "service status", "doctor",
                        "setup", "health", "tail-log", "start", "stop", "restart", "status",
                        "setup --config sample", "mic set 3", "test-hook hi", "transcribe missing",
                        "serve --no-wake", "health --json", "status --json"):
            with self.subTest(command=command):
                result = self.cli(*command.split(), "--help")
                self.assertEqual(result.returncode, 0, result.stderr)
                name = " ".join(command.split()[:2 if command.startswith(("mic ", "service ")) else 1])
                self.assertTrue(result.stdout.startswith("Usage: swabble " + name))
                self.assertEqual(result.stderr, "")
        self.assertFalse((self.root / "sample").exists())
        self.assertFalse((self.root / "agents").exists())
        self.assertFalse((self.root / ".config/swabble/config.json").exists())

    def test_blank_values_are_rejected_before_io(self):
        (self.root / "  ").write_text("{")
        for command in ("status", "doctor", "setup", "mic set 2", "test-hook hi", "serve"):
            for args in (["--config"], ["--config="], ["--config", ""], ["--config", "  "],
                         ["--config", "", "--config", "  "]):
                with self.subTest(command=command, args=args):
                    result = self.cli(*command.split(), *args)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn("--config", result.stderr)
        for flag in ("--locale", "--output", "--format", "--max-length"):
            for args in ([flag], [flag, ""], [flag, "  "], [flag + "="]):
                with self.subTest(args=args):
                    result = self.cli("transcribe", "missing", *args)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(flag, result.stderr)
        for command in ("transcribe", "test-hook", "mic set"):
            for value in ("", "  "):
                result = self.cli(*command.split(), value)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("blank", result.stderr)
        self.assertEqual((self.root / "  ").read_text(), "{")

    def test_explicit_config_errors_do_not_show_default_status(self):
        self.cli("status", "--json").check_returncode()
        for path in ("missing.json", "broken.json"):
            if path == "broken.json":
                (self.root / path).write_text("{")
            result = self.cli("status", "--json", "--config", path)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, "")

    def test_help_after_separator_is_hook_text(self):
        config = self.root / "sample.json"
        self.cli("setup", "--config", config).check_returncode()
        settings = json.loads(config.read_text())
        settings["hook"].update(command="/bin/echo", prefix="text: ")
        config.write_text(json.dumps(settings))
        result = self.cli("test-hook", "--config", config, "--", "--help")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("text: --help", result.stdout)

    def test_blank_service_override_never_selects_default_directory(self):
        for command in ("install", "status", "uninstall"):
            for value in ("", "  "):
                with self.subTest(command=command, value=value):
                    result = self.cli("service", command, SWABBLE_LAUNCH_AGENTS_DIR=value)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn("SWABBLE_LAUNCH_AGENTS_DIR", result.stderr)

    def test_mic_set_only_saves_valid_indices(self):
        with tempfile.TemporaryDirectory() as directory:
            config = Path(directory) / "config.json"
            options = ["--config", config]
            subprocess.run([BINARY, "setup", *options], check=True)
            subprocess.run([BINARY, "mic", "set", "3", *options], check=True)
            original = config.read_bytes()
            self.assertEqual(json.loads(original)["audio"]["deviceIndex"], 3)
            for args in ([], ["bad"], ["1.5"], ["9" * 50]):
                with self.subTest(args=args):
                    result = subprocess.run([BINARY, "mic", "set", *args, *options], capture_output=True)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertEqual(config.read_bytes(), original)

    def test_transcription_requires_a_file_and_a_valid_length(self):
        for args, expected in [
            ([], "inputFile"),
            (["missing", "--format", "srt", "--max-length", "bad"], "max length"),
            (["missing", "--format", "srt", "--max-length", "0"], "max length"),
        ]:
            with self.subTest(args=args):
                result = subprocess.run([BINARY, "transcribe", *args], text=True, capture_output=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(expected, result.stderr)


if __name__ == "__main__":
    BINARY = Path(sys.argv.pop(1)).resolve()
    unittest.main()
