"""Exercise the packaged hooks and candidate workflow against a disposable home."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
PLUGIN = ROOT / "plugins/mobile-feedback"
SKILL = PLUGIN / "skills/mobile-retrospective"
SCRIPT = SKILL / "scripts/candidates.py"


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


class MobileFeedback(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name).resolve()
        self.repo = self.home / "sample project"
        self.repo.mkdir()
        (self.repo / ".git").touch()  # Git worktrees have a file here.
        self.env = dict(HOME=str(self.home), PATH=os.environ["PATH"],
                        CLAUDE_PLUGIN_ROOT=str(PLUGIN))
        self.db = self.home / ".local/state/lft-mobile-plugins/candidates.sqlite3"

    def test_catalogs(self):
        base = load(PLUGIN / "plugin.json")
        for host in [".claude-plugin", ".codex-plugin"]:
            manifest = load(PLUGIN / host / "plugin.json")
            self.assertEqual({k: manifest[k] for k in base}, base)
            catalog = ROOT / (".agents/plugins" if host == ".codex-plugin" else host)
            entry, = [e for e in load(catalog / "marketplace.json")["plugins"]
                      if e["name"] == base["name"]]
            src = entry["source"]
            self.assertEqual(ROOT / (src if isinstance(src, str) else src["path"]), PLUGIN)
            self.assertEqual(PLUGIN / manifest.get("hooks", "./hooks/hooks.json"),
                             PLUGIN / "hooks/hooks.json")
            self.assertEqual(list((PLUGIN / manifest.get("skills", "skills")).glob("*/SKILL.md")),
                             [SKILL / "SKILL.md"])

    def hook(self, event=None, **env):
        hooks = load(PLUGIN / "hooks/hooks.json")["hooks"]
        self.assertEqual(set(hooks), {"UserPromptSubmit"})
        group, = hooks["UserPromptSubmit"]
        command, = group["hooks"]
        body = dict(hook_event_name="UserPromptSubmit", cwd=str(self.repo),
                    prompt="sensitive-prompt", transcript_path="sensitive-path")
        body.update(event or {})
        result = subprocess.run(["sh", "-c", command["command"]], cwd=self.repo,
                                env={**self.env, **env}, input=json.dumps(body), text=True,
                                capture_output=True, timeout=command["timeout"], check=True)
        self.assertFalse(result.stderr)
        self.assertFalse(self.db.exists())
        if result.stdout:
            out = json.loads(result.stdout)["hookSpecificOutput"]
            self.assertEqual(out["hookEventName"], body["hook_event_name"])
            self.assertNotIn("sensitive-", out["additionalContext"])
            self.assertIn(str(SKILL / "SKILL.md"), out["additionalContext"])
            return out["additionalContext"]

    def test_hook_scope(self):
        self.assertIsNone(self.hook())
        self.assertTrue(self.hook(LFT_MOBILE_RETROSPECTIVE="on"))
        (self.repo / "Dart/app/android").mkdir(parents=True)
        self.assertTrue(self.hook())
        self.assertTrue(self.hook({"cwd": str(self.repo / "Dart")}))
        self.assertIsNone(self.hook({"agent_id": "nested"}))
        self.assertIsNone(self.hook({"hook_event_name": "Stop"}))
        self.assertIsNone(self.hook({"permission_mode": "plan"}))
        self.assertIsNone(self.hook({"cwd": str(self.home)}))

    def test_hook_respects_opt_out(self):
        (self.repo / "Example.xcodeproj").mkdir()
        normal = self.hook()
        self.assertTrue(normal)
        self.assertNotEqual(self.hook(RETROSPECTIVE_MODE="ask"), normal)
        self.assertIsNone(self.hook(RETROSPECTIVE_MODE="OFF", LFT_MOBILE_RETROSPECTIVE="on"))
        self.assertIsNone(self.hook(LFT_MOBILE_RETROSPECTIVE="off"))
        config = self.repo / ".asdd/config.json"
        config.parent.mkdir()
        for body in ['{"features":{"retrospective":false}}', '{', 'null']:
            config.write_text(body)
            self.assertIsNone(self.hook())

    def cli(self, *args, data=None, error=False):
        result = subprocess.run([sys.executable, "-I", SCRIPT, *args], cwd=self.repo,
                                input=json.dumps(data), text=True, capture_output=True, env=self.env)
        if error:
            self.assertNotEqual(result.returncode, 0)
            self.assertNotIn("sensitive-", result.stderr + result.stdout)
            return
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_existing_skill_across_sessions(self):
        self.assertEqual(self.cli("list"), [])
        self.assertFalse(self.db.exists())
        item = dict(action="improve", skill="mobile-device-qa", topic="focus-after-cancel",
                    repo="owner/private-project", pr=4)
        self.assertEqual(self.cli("record", data=item)["status"], "tracking")
        repeated = self.cli("record", data=dict(item, repo=item["repo"].upper()))
        self.assertFalse(repeated["added"])
        self.assertEqual(repeated["prs"], 1)
        self.assertEqual(self.cli("record", data=dict(item, pr=5))["status"], "ready")
        for i, status in enumerate(["proposed", "done", "dismissed"], start=6):
            self.cli("status", item["topic"], status)
            self.assertEqual(self.cli("record", data=dict(item, pr=i))["status"], status)
        self.assertEqual(self.cli("list")[0]["prs"], 5)
        self.assertEqual(self.db.stat().st_mode & 0o077, 0)
        self.assertNotIn(b"private-project", self.db.read_bytes())
        self.assertEqual(list(self.repo.iterdir()), [self.repo / ".git"])

    def test_new_skill_needs_distinct_projects(self):
        item = dict(action="new", skill="mobile-deep-links", topic="cold-start-routing",
                    repo="owner/one", pr=7)
        self.cli("record", data=item)
        self.assertEqual(self.cli("record", data=dict(item, pr=8))["status"], "tracking")
        self.cli("record", data=dict(item, action="improve"), error=True)
        self.assertEqual(self.cli("record", data=dict(item, repo="owner/two"))["status"], "ready")
        self.assertEqual(self.cli("list")[0]["projects"], 2)

    def test_rejects_unstructured_or_untrusted_input(self):
        item = dict(action="improve", skill="mobile-motion", topic="cancel-spring",
                    repo="owner/app", pr=1)
        for change in [dict(pr=True), dict(repo="bad"), dict(topic="sensitive-raw text"),
                       dict(log="sensitive-log"), dict(action="general")]:
            self.cli("record", data=dict(item, **change), error=True)
        self.assertFalse(self.db.exists())
        self.db.parent.mkdir(parents=True)
        self.db.symlink_to(self.repo / "not-a-db")
        self.cli("record", data=item, error=True)
        self.assertFalse((self.repo / "not-a-db").exists())


if __name__ == "__main__":
    unittest.main()
