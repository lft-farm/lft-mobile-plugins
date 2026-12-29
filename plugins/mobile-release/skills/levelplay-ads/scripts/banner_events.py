"""単一セッションから既知のバナー通知だけを数える。入力行や識別子を出力しない。"""
import json
import re
import sys
from collections import Counter

EVENTS = {
    "init_failed": ("AD_BANNER_INIT_FAILED",),
    "ready": ("AD_BANNER_READY",),
    "request": ("AD_BANNER_REQUEST",),
    "loaded": ("AD_BANNER_LOADED", "bannerLoaded"),
    "displayed": ("AD_BANNER_DISPLAYED", "bannerDisplayed"),
    "load_failed": ("AD_BANNER_LOAD_FAILED", "bannerLoadFailed"),
    "display_failed": ("AD_BANNER_DISPLAY_FAILED", "bannerDisplayFailed"),
    "timeout": ("AD_BANNER_TIMEOUT",),
    "presenter": ("AD_BANNER_PRESENTER",),
    "other_failure": (),
}
NAMES = {name: kind for kind, names in EVENTS.items() for name in names}
TOKEN = re.compile(r"(?<![\w])(" + "|".join(NAMES) + r"|AD_BANNER_FAILED)(?![\w])")
STAGES = {"load": "load_failed", "display": "display_failed",
          "timeout": "timeout", "presenter": "presenter"}


def summarize(lines):
    counts = Counter()
    for line in lines:
        event = TOKEN.search(line)
        if not event:
            continue
        name = event[1]
        if name == "AD_BANNER_FAILED":
            stage = re.search(r"\bstage=(\w+)", line[event.end():])
            counts[STAGES.get(stage[1] if stage else "", "other_failure")] += 1
        else:
            counts[NAMES[name]] += 1
    return {key: counts[key] for key in EVENTS}


if __name__ == "__main__":
    print(json.dumps(summarize(sys.stdin)))
