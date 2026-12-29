"""Give the host a conditional end-of-work instruction. Never process a transcript."""
import json
import os
from pathlib import Path
import sys


def mobile_project(root):
    # Cheap hints only. The skill still checks the actual merged work.
    markers = ("android", "ios", "app/src/main/AndroidManifest.xml",
               "ProjectSettings/ProjectVersion.txt", "unity/ProjectSettings/ProjectVersion.txt",
               "mobile/android", "mobile/ios", "apps/android", "apps/ios")
    if any((root / marker).exists() for marker in markers):
        return True
    patterns = ("*.xcodeproj", "*.xcworkspace", "Dart/*/android", "Dart/*/ios",
                "apps/*/android", "apps/*/ios", "*/ProjectSettings/ProjectVersion.txt")
    return any(any(root.glob(pattern)) for pattern in patterns)


def instruction(event):
    if not isinstance(event, dict) or event.get("hook_event_name") != "UserPromptSubmit":
        return
    if event.get("agent_id") or event.get("permission_mode") == "plan":
        return
    cwd = event.get("cwd")
    if not isinstance(cwd, str) or not Path(cwd).is_absolute():
        return
    here = Path(cwd).resolve()
    root = next((p for p in (here, *here.parents) if (p / ".git").exists()), None)
    if root is None:
        return
    modes = {os.getenv(key, "").strip().lower()
             for key in ("RETROSPECTIVE_MODE", "LFT_MOBILE_RETROSPECTIVE")}
    if modes.intersection({"off", "0", "disabled", "false", "none", "no"}):
        return
    config = root / ".asdd/config.json"
    if config.is_file():
        if config.is_symlink() or config.stat().st_size > 1024 * 1024:
            return
        features = json.loads(config.read_text(encoding="utf-8")).get("features", {})
        if features.get("retrospective", True) is not True:
            return
    if os.getenv("LFT_MOBILE_RETROSPECTIVE", "").strip().lower() != "on":
        if not (mobile_project(root) or (here != root and mobile_project(here))):
            return
    skill = Path(__file__).resolve().parents[1] / "skills/mobile-retrospective/SKILL.md"
    if not skill.is_file():
        return
    condition = " Apply only with existing retrospective approval for this task." if "ask" in modes else ""
    return (
        "Only if this turn completes a confirmed mobile app PR merge, after cleanup and any "
        "configured ACE and ff-dev-toolkit retrospective, apply mobile-feedback:mobile-retrospective "
        f"once per PR using {skill}. Reuse previous observations. Skip knowledge-only, skill-only "
        "and non-mobile work. Do not restart the workflow. Only for verified high-impact improvements, "
        "follow the skill's checks to auto-file a public issue in lft-farm/lft-mobile-plugins. "
        "No other posts. "
        "If proposing a mobile skill change, follow the skill's final report format. "
        "Show mobile proposals first and distinguish them from any general workflow result. "
        "Stay silent when there is no actionable mobile skill proposal." + condition
    )


if __name__ == "__main__":
    try:
        context = instruction(json.load(sys.stdin))
        if context:
            print(json.dumps({"hookSpecificOutput": {
                "hookEventName": "UserPromptSubmit", "additionalContext": context}}))
    except (OSError, ValueError, AttributeError, RuntimeError):
        # A broken hint or project file must not block the developer's prompt.
        pass
