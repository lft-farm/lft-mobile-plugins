import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "plugins/mobile-release/skills/app-update-gate"
CASES = SKILL / "assets/cases.json"
DRIVER = ROOT / "tests/app_update_gate_cases.swift"
GROUPS = ("compare", "unreadable", "stages", "answers", "reads", "notices")


class CasesTests(unittest.TestCase):
    def test_every_group_has_both_outcomes(self):
        cases = json.loads(CASES.read_text(encoding="utf-8"))
        for group in GROUPS:
            self.assertTrue(cases[group], group)
        self.assertEqual({item[2] for item in cases["compare"]}, {-1, 0, 1})
        self.assertEqual({item["stage"] for item in cases["stages"]}, {"normal", "notice", "limit", "block"})
        self.assertEqual({item["outcome"] for item in cases["answers"]},
                         {"adopted", "older", "noSettings", "malformed", "failed"})
        self.assertEqual({item["reads"] for item in cases["reads"]}, {True, False})
        self.assertEqual({item["shows"] for item in cases["notices"]}, {"notice", "limit", None})

    def test_names_are_unique(self):
        cases = json.loads(CASES.read_text(encoding="utf-8"))
        for group in ("stages", "answers", "reads", "notices"):
            names = [item["name"] for item in cases[group]]
            self.assertEqual(len(names), len(set(names)), group)

    def test_rejected_answers_keep_saved_settings(self):
        cases = json.loads(CASES.read_text(encoding="utf-8"))
        for item in cases["answers"]:
            if item["outcome"] != "adopted":
                self.assertEqual(item["settings"], item["saved"], item["name"])


@unittest.skipUnless(shutil.which("swiftc"), "swiftc がないので、Swift の見本を確かめられない")
class SwiftSampleTests(unittest.TestCase):
    def test_sample_passes_every_case(self):
        sources = sorted((SKILL / "assets/swift").glob("*.swift"))
        self.assertTrue(sources)
        with tempfile.TemporaryDirectory() as folder:
            main = Path(folder) / "main.swift"   # この名前でないと、いちばん外に文を書けない
            shutil.copy(DRIVER, main)
            program = Path(folder) / "cases"
            built = subprocess.run(["swiftc", "-swift-version", "6", "-module-cache-path", f"{folder}/modules",
                                    "-o", program, *sources, main], text=True, capture_output=True)
            self.assertEqual(built.returncode, 0, built.stderr)
            result = subprocess.run([program, CASES], text=True, capture_output=True)
        self.assertEqual((result.returncode, result.stderr), (0, ""))
        cases = json.loads(CASES.read_text(encoding="utf-8"))
        self.assertEqual(json.loads(result.stdout), {group: len(cases[group]) for group in GROUPS})


class PublicContentTests(unittest.TestCase):
    """配信元、ストアの ID、社内のアプリは、公開する文書と見本に書かない。"""

    def test_no_delivery_host_or_store_id(self):
        allowed = {"example.com", "developer.apple.com", "developer.android.com"}
        for file in SKILL.rglob("*"):
            if not file.is_file():
                continue
            text = file.read_text(encoding="utf-8")
            hosts = set(re.findall(r"https?://([\w.-]+)", text))
            self.assertLessEqual(hosts, allowed, file)
            self.assertNotRegex(text, r"com\.lftfarm|/apple/\d|\bid\d{9,}", str(file))


if __name__ == "__main__":
    unittest.main()
