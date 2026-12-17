"""Count distinct mobile PRs locally. No source text, Git access or network."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import sqlite3
import sys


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
        if status == "tracking" and (prs if action == "improve" else projects) >= 2:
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


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list")
    commands.add_parser("record", help="read a single observation as JSON from stdin")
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
        if not db.execute("UPDATE candidates SET status=? WHERE topic=?",
                          (args.value, args.topic)).rowcount:
            raise ValueError
        return next(summary(db, args.topic))


if __name__ == "__main__":
    try:
        print(json.dumps(main()))
    except (OSError, ValueError, OverflowError, RecursionError, sqlite3.Error):
        sys.exit("Cannot process candidate. Check fields, existing topic, and private state directory.")
