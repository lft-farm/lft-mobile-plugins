"""Count mobile PRs locally. Only the explicit file command contacts GitHub."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys

MIN_IMPROVEMENT_PRS = 2
MIN_NEW_SKILL_PROJECTS = 2
REPOSITORY = "lft-farm/lft-mobile-plugins"
ISSUES = f"repos/{REPOSITORY}/issues"
DISABLED = {"off", "0", "false", "no", "none", "disabled"}
UNSAFE_TEXT = re.compile(r"[/\\@#<>`]|[\w.-]+\.[a-zA-Z]{2,}\b|[a-zA-Z0-9_-]{32,}")
CORRECTION = "incorrect-guidance"
IMPACTS = {"major-omission": "重大な見落としの防止", "repeated-rework": "繰り返す大きな手戻りの削減",
           CORRECTION: "誤った手順の訂正"}
ISSUE_FIELDS = {"problem": "実測した条件と結果", "benefit": "防げる問題と再利用先",
                "change": "変更案", "verify": "受け入れ条件", "exclude": "対象外の例"}


def slug(value):
    if not isinstance(value, str) or len(value) > 64 or not re.fullmatch(r"[a-z][a-z0-9]*(?:-[a-z0-9]+)*", value):
        raise ValueError
    return value


def observation():
    item = json.load(sys.stdin)
    if not isinstance(item, dict) or set(item) != {"repo", "pr", "action", "skill", "topic"}:
        raise ValueError
    repo, pr = item["repo"], item["pr"]
    if not isinstance(repo, str) or not re.fullmatch(r"[\w.-]+/[\w.-]+", repo, re.ASCII):
        raise ValueError
    if type(pr) is not int or pr < 1 or item["action"] not in ("improve", "new"):
        raise ValueError
    project = hashlib.sha256(repo.lower().encode()).hexdigest()
    return (item["action"], slug(item["skill"]), slug(item["topic"]), project, pr)


def summary(db, topic=None):
    rows = db.execute("""
        SELECT action, skill, topic, count(*), count(DISTINCT project), status
        FROM observations JOIN candidates USING(topic)
        WHERE ? IS NULL OR topic = ?
        GROUP BY topic ORDER BY topic
    """, (topic, topic))
    for action, skill, key, prs, projects, status in rows:
        if status == "tracking" and (
            (action == "improve" and prs >= MIN_IMPROVEMENT_PRS)
            or (action == "new" and projects >= MIN_NEW_SKILL_PROJECTS)
        ):
            status = "ready"
        yield dict(topic=key, action=action, skill=skill, prs=prs, projects=projects, status=status)


def record(db, item):
    action, skill, topic, project, pr = item
    db.execute("INSERT OR IGNORE INTO candidates VALUES (?,?,?,'tracking')", (topic, action, skill))
    target = db.execute("SELECT action,skill FROM candidates WHERE topic=?", (topic,)).fetchone()
    if target != (action, skill):
        raise ValueError  # Reuse the existing topic and owner instead of splitting counts.
    added = db.execute("INSERT OR IGNORE INTO observations VALUES (?,?,?)", (topic, project, pr))
    return dict(next(summary(db, topic)), added=bool(added.rowcount))


def issue_payload(candidate, marker, impact):
    draft = json.load(sys.stdin)
    fields = ISSUE_FIELDS
    if impact == CORRECTION:
        fields = {"guidance": "誤りのある現行の指示", "expected": "正しい判断とその根拠", **ISSUE_FIELDS}
    if not isinstance(draft, dict) or set(draft) != {"title", *fields}:
        raise ValueError
    # The agent must also review the wording. Do not accept pasted links, paths or logs.
    for value in draft.values():
        if (not isinstance(value, str) or not value.strip() or len(value) > 500
                or not value.isprintable() or UNSAFE_TEXT.search(value)):
            raise ValueError
    skill = slug(candidate["skill"])
    kind = "既存スキルの強化" if candidate["action"] == "improve" else "新規スキルの追加"
    sections = [f"## {label}\n\n{draft[key]}" for key, label in fields.items()]
    return {"title": f"[{skill}] {draft['title']}",
            "body": "\n\n".join([f"{kind}（{IMPACTS[impact]}）", *sections, marker])}


def github(endpoint, payload=None):
    args = ["gh", "api", "--hostname", "github.com", endpoint]
    args += ["--paginate", "--slurp"] if payload is None else ["--method", "POST", "--input", "-"]
    result = subprocess.run(args, input=json.dumps(payload) if payload else "", text=True,
                            capture_output=True, check=True, timeout=30)
    return json.loads(result.stdout)


def file_issue(db, topic, impact):
    for key in ("LFT_MOBILE_ISSUES", "LFT_MOBILE_RETROSPECTIVE", "RETROSPECTIVE_MODE"):
        if os.getenv(key, "").strip().lower() in DISABLED:
            raise ValueError
    candidate = next(summary(db, topic), None)
    if not candidate:
        raise ValueError
    allowed = {"ready", "filing"}
    if impact == CORRECTION:
        if candidate["action"] != "improve":
            raise ValueError
        allowed.add("tracking")
    if candidate["status"] not in allowed:
        raise ValueError
    marker = f"<!-- mobile-retrospective:{topic} -->"
    pending = candidate["status"] == "filing"
    payload = None if pending else issue_payload(candidate, marker, impact)
    pages = github(f"{ISSUES}?state=all&per_page=100")
    if not isinstance(pages, list) or not pages or not all(isinstance(p, list) and p for p in pages):
        raise ValueError
    match = None
    for page in pages:
        for entry in page:
            if (not isinstance(entry, dict) or "body" not in entry
                    or not isinstance(entry["body"], (str, type(None)))):
                raise ValueError
            if marker in (entry["body"] or ""):
                match = entry
    created = match is None
    if created:
        # Reserve before sending. After an ambiguous failure only reconcile, never repost.
        if pending or not db.execute(
            "UPDATE candidates SET status='filing' WHERE topic=? AND status='tracking'", (topic,)
        ).rowcount:
            raise ValueError
        db.commit()
        match = github(ISSUES, payload)
    if not isinstance(match, dict) or not isinstance(match.get("body"), str) or marker not in match["body"]:
        raise ValueError
    url = match.get("html_url", "")
    expected = rf"https://github\.com/{REPOSITORY}/issues/[1-9][0-9]*"
    if not isinstance(url, str) or not re.fullmatch(expected, url, re.I):
        raise ValueError
    if not db.execute("UPDATE candidates SET status='proposed' WHERE topic=? AND status IN ('tracking','filing')",
                      (topic,)).rowcount:
        raise ValueError
    return dict(status="proposed", created=created, url=url)


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list")
    commands.add_parser("record", help="read a single observation as JSON from stdin")
    issue = commands.add_parser("file", help=f"publish a reviewed high-impact issue to {REPOSITORY}")
    issue.add_argument("topic", type=slug)
    issue.add_argument("--impact", choices=IMPACTS, required=True)
    issue.add_argument("--public-reviewed", action="store_true", required=True)
    issue.add_argument("--unique-verified", action="store_true", required=True)
    state = commands.add_parser("status")
    state.add_argument("topic", type=slug)
    state.add_argument("value", choices=["tracking", "proposed", "done", "dismissed"])
    args = parser.parse_args()
    item = observation() if args.command == "record" else None
    root = Path.home() / ".local/state/lft-mobile-plugins"
    path = root / "candidates.sqlite3"
    os.umask(0o077)
    if root.is_symlink() or path.is_symlink() or (path.exists() and not path.is_file()):
        raise ValueError
    if not path.exists() and not item:
        if args.command == "list":
            return []
        raise ValueError
    root.mkdir(mode=0o700, parents=True, exist_ok=True)
    if root.stat().st_mode & 0o077:
        raise ValueError
    with sqlite3.connect(path) as db:
        db.execute("""CREATE TABLE IF NOT EXISTS candidates (
            topic TEXT PRIMARY KEY, action TEXT, skill TEXT, status TEXT)""")
        db.execute("""CREATE TABLE IF NOT EXISTS observations (
            topic TEXT, project TEXT, pr INTEGER, PRIMARY KEY(topic,project,pr))""")
        if item:
            return record(db, item)
        if args.command == "list":
            return list(summary(db))
        if args.command == "file":
            return file_issue(db, args.topic, args.impact)
        if not db.execute("UPDATE candidates SET status=? WHERE topic=?",
                          (args.value, args.topic)).rowcount:
            raise ValueError
        return next(summary(db, args.topic))


if __name__ == "__main__":
    try:
        print(json.dumps(main()))
    except subprocess.SubprocessError:
        sys.exit("GitHub request failed. Check candidate status and existing issues before retrying.")
    except (OSError, ValueError, OverflowError, RecursionError, sqlite3.Error):
        sys.exit("Cannot process candidate. Check fields, existing topic, and private state directory.")
