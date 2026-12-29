import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class AskBensonPipelineTests(unittest.TestCase):
    def run_script(self, script: str, *args: str) -> subprocess.CompletedProcess:
        return subprocess.run(
            [sys.executable, str(ROOT / script), *args],
            check=False, capture_output=True, text=True,
        )

    def test_private_context_excludes_location_by_default_and_uid(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "plans.json"
            output = Path(directory) / "context.json"
            source.write_text(json.dumps([{
                "id": "private-doc-id",
                "uid": "private-user-id",
                "title": "Farm plan",
                "category": "plot",
                "description": "Call me at owner@example.com",
                "lengthMetres": 20,
                "widthMetres": 30,
                "areaSqMetres": 600,
                "location": "Exact private location",
                "progress": 35,
                "status": "in_progress",
            }]), encoding="utf-8")
            result = self.run_script(
                "prepare_app_context.py", "--input", str(source), "--output", str(output)
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            data = json.loads(output.read_text(encoding="utf-8"))
            self.assertEqual(data["purpose"], "private_inference_context_only")
            self.assertNotIn("uid", json.dumps(data))
            self.assertNotIn("location", data["plans"][0])
            self.assertNotIn("owner@example.com", json.dumps(data))
            self.assertEqual(data["plans"][0]["areaSqMetres"], 600.0)

    def test_context_can_include_location_only_when_requested(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "plans.json"
            output = Path(directory) / "context.json"
            source.write_text(json.dumps([{
                "title": "Plot", "category": "plot", "location": "Owner-approved place"
            }]), encoding="utf-8")
            result = self.run_script(
                "prepare_app_context.py", "--input", str(source), "--output", str(output),
                "--include-location",
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            data = json.loads(output.read_text(encoding="utf-8"))
            self.assertEqual(data["plans"][0]["location"], "Owner-approved place")

    def test_three_consent_examples_produce_nonempty_splits(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "examples.jsonl"
            output = Path(directory) / "processed"
            rows = [
                {"consent": True, "instruction": f"Task {i}", "output": f"Answer {i}"}
                for i in range(3)
            ]
            rows.append({"consent": False, "instruction": "Private", "output": "Do not train"})
            source.write_text("\n".join(json.dumps(row) for row in rows), encoding="utf-8")
            result = self.run_script(
                "prepare_dataset.py", "--input", str(source), "--output-dir", str(output)
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            manifest = json.loads((output / "manifest.json").read_text(encoding="utf-8"))
            self.assertEqual(manifest["consented_examples"], 3)
            self.assertEqual(manifest["splits"]["train.jsonl"], 1)
            self.assertEqual(manifest["splits"]["validation.jsonl"], 1)
            self.assertEqual(manifest["splits"]["test.jsonl"], 1)


if __name__ == "__main__":
    unittest.main()
