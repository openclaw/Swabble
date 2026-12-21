"""Check CLI argument validation against a temporary config."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


class CommandTests(unittest.TestCase):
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
