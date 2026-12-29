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
        self.assertEqual(normal.count("auto-file a public issue in lft-farm/lft-mobile-plugins"), 1)
        self.assertIn("Stay silent", normal)
        self.assertNotIn("or post anything", normal)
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

    def setup_filing(self):
        self.item = dict(action="improve", skill="mobile-device-qa", topic="focus-after-cancel",
                         repo="owner/private-project", pr=419)
        self.cli("record", data=self.item)
        self.args = ["file", self.item["topic"], "--impact", "major-omission",
                     "--public-reviewed", "--unique-verified"]
        self.draft = dict(title="戻る操作を中断したときのフォーカスを検証する",
                          problem="予測型 Back を中断するとフォーカスを失った",
                          benefit="入力画面のキーボード操作不能を検出できる",
                          change="中断後にフォーカスを照合する",
                          verify="中断して元の欄に入力できる", exclude="戻る操作を確定した場合")
        self.history = self.home / "calls"
        self.env["PATH"] = str(self.home) + os.pathsep + self.env["PATH"]
        fake = self.home / "gh"
        fake.write_text(f"#!{sys.executable}\n" + """
import json, os, sys
from pathlib import Path
root = Path.home()
endpoint = "repos/lft-farm/lft-mobile-plugins/issues"
prefix = ["api", "--hostname", "github.com"]
mode = os.getenv("MODE")
with (root / "calls").open("a") as log:
    if sys.argv[1:] == prefix + [endpoint + "?state=all&per_page=100", "--paginate", "--slurp"]:
        print("GET", file=log)
        if mode == "lookup-error":
            sys.exit("sensitive-error")
        pages = [[dict(body=None)]]
        if (root / "issue").exists():
            pages.append([json.loads((root / "issue").read_text())])
        print(json.dumps(pages))
    else:
        assert sys.argv[1:] == prefix + [endpoint, "--method", "POST", "--input", "-"]
        print("POST", file=log)
        issue = json.load(sys.stdin)
        issue["html_url"] = "https://github.com/lft-farm/lft-mobile-plugins/issues/123"
        (root / "issue").write_text(json.dumps(issue))
        if mode == "timeout":
            sys.exit("sensitive-error")
        print(json.dumps(issue))
""")
        fake.chmod(0o700)

    def test_file_only_reviewed_high_impact_ready(self):
        self.setup_filing()
        self.cli(*self.args, data=self.draft, error=True)
        self.cli("record", data=dict(self.item, pr=420))
        for args in [self.args[:-1], self.args[:-2] + self.args[-1:],
                     self.args[:3] + ["minor"] + self.args[4:]]:
            self.cli(*args, data=self.draft, error=True)
        for change in [dict(log="sensitive-log"), dict(verify=""), dict(problem="owner/private"),
                       dict(title="sensitive-@handle"), dict(change="https://example.org")]:
            self.cli(*self.args, data=dict(self.draft, **change), error=True)
        for key in ["LFT_MOBILE_ISSUES", "RETROSPECTIVE_MODE", "LFT_MOBILE_RETROSPECTIVE"]:
            self.env[key] = "OFF"
            self.cli(*self.args, data=self.draft, error=True)
            del self.env[key]
        self.assertFalse(self.history.exists())
        result = self.cli(*self.args, data=self.draft)
        self.assertTrue(result["created"])
        issue = load(self.home / "issue")
        self.assertEqual(result["url"], issue["html_url"])
        self.assertIn("mobile-device-qa", issue["title"])
        self.assertIn("重大な見落としの防止", issue["body"])
        self.assertIn("<!-- mobile-retrospective:focus-after-cancel -->", issue["body"])
        for value in self.draft.values():
            self.assertIn(value, issue["title"] + issue["body"])
        for private in ["private-project", "419", "420"]:
            self.assertNotIn(private, str(issue))
        self.assertEqual(self.cli("list")[0]["status"], "proposed")
        self.cli(*self.args, data=self.draft, error=True)
        self.assertEqual(self.history.read_text().splitlines(), ["GET", "POST"])
        self.assertNotIn(self.draft["title"].encode(), self.db.read_bytes())

    def test_confirmed_correction_can_file_after_one_pr(self):
        self.setup_filing()
        self.args[3] = "incorrect-guidance"
        draft = dict(self.draft, guidance="中断後に同じ画面なら合格とする",
                     expected="入力を継続する仕様なので元の入力欄にフォーカスが必要")
        for missing in ("guidance", "expected"):
            self.cli(*self.args, data={k: v for k, v in draft.items() if k != missing}, error=True)
        self.cli(*self.args, data=dict(draft, guidance="sensitive-owner/project"), error=True)
        self.env["LFT_MOBILE_ISSUES"] = "off"
        self.cli(*self.args, data=draft, error=True)
        del self.env["LFT_MOBILE_ISSUES"]
        self.assertFalse(self.history.exists())
        self.assertTrue(self.cli(*self.args, data=draft)["created"])
        issue = load(self.home / "issue")
        for value in ("誤った手順の訂正", draft["guidance"], draft["expected"]):
            self.assertIn(value, issue["body"])
        self.assertEqual(self.cli("list")[0]["status"], "proposed")
        self.cli(*self.args, data=draft, error=True)
        self.assertEqual(self.history.read_text().splitlines(), ["GET", "POST"])

    def test_correction_cannot_bypass_new_skill_or_closed_decisions(self):
        self.setup_filing()
        self.args[3] = "incorrect-guidance"
        draft = dict(self.draft, guidance="現行の指示", expected="期待結果と根拠")
        for status in ("done", "dismissed"):
            self.cli("status", self.item["topic"], status)
            self.cli(*self.args, data=draft, error=True)
        self.args[1] = "new-topic"
        for repo in ("owner/one", "owner/two"):
            self.cli("record", data=dict(self.item, topic=self.args[1], action="new", repo=repo))
            self.cli(*self.args, data=draft, error=True)
        self.assertFalse(self.history.exists())

    def test_lookup_failure_and_closed_duplicate(self):
        self.setup_filing()
        self.cli("record", data=dict(self.item, pr=420))
        self.env["MODE"] = "lookup-error"
        self.cli(*self.args, data=self.draft, error=True)
        self.assertEqual(self.cli("list")[0]["status"], "ready")
        del self.env["MODE"]
        (self.home / "issue").write_text(json.dumps(dict(
            html_url="https://github.com/lft-farm/lft-mobile-plugins/issues/99",
            body="<!-- mobile-retrospective:focus-after-cancel -->", state="closed")))
        self.assertFalse(self.cli(*self.args, data=self.draft)["created"])
        self.assertEqual(self.history.read_text().splitlines(), ["GET", "GET"])

    def test_uncertain_post_reconciles_without_reposting(self):
        self.setup_filing()
        self.cli("record", data=dict(self.item, pr=420))
        self.env["MODE"] = "timeout"
        self.cli(*self.args, data=self.draft, error=True)
        self.assertEqual(self.cli("list")[0]["status"], "filing")
        issue = self.home / "issue"
        saved = issue.read_text()
        issue.unlink()
        self.cli(*self.args, error=True)
        issue.write_text(saved)
        self.assertFalse(self.cli(*self.args)["created"])
        self.assertEqual(self.cli("list")[0]["status"], "proposed")
        self.assertEqual(self.history.read_text().splitlines(), ["GET", "POST", "GET", "GET"])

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
