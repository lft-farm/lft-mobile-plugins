import json
from pathlib import Path
import subprocess
import sys
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "plugins/mobile-release/skills/levelplay-ads/scripts/banner_events.py"


def events(text):
    result = subprocess.run([sys.executable, "-I", str(SCRIPT)], input=text,
                            text=True, capture_output=True, check=True)
    assert "private-value" not in result.stdout + result.stderr
    return json.loads(result.stdout)


class BannerLogTests(unittest.TestCase):
    def test_no_impression_from_init_or_load(self):
        result = events("AD_BANNER_READY\nAD_BANNER_REQUEST\nAD_BANNER_LOADED network=private-value")
        self.assertEqual((result["ready"], result["request"], result["loaded"], result["displayed"]), (1, 1, 1, 0))

    def test_existing_native_logs(self):
        result = events("bannerLoadFailed code=1\nbannerLoaded network=a\nbannerDisplayed network=a\n"
                        "bannerDisplayFailed: private-value\nAD_BANNER_DISPLAYED network=b")
        self.assertEqual(result["loaded"], 1)
        self.assertEqual(result["displayed"], 2)
        self.assertEqual(result["display_failed"], 1)
        self.assertEqual(result["load_failed"], 1)

    def test_failure_stage(self):
        result = events("AD_BANNER_INIT_FAILED code=10\nAD_BANNER_FAILED stage=presenter\n"
                        "AD_BANNER_FAILED stage=load\nAD_BANNER_FAILED stage=display\n"
                        "AD_BANNER_FAILED stage=timeout\nAD_BANNER_FAILED private-value")
        for key in ("init_failed", "presenter", "load_failed", "display_failed", "timeout", "other_failure"):
            self.assertEqual(result[key], 1)

    def test_unrelated_messages_are_not_events(self):
        result = events("Game Center banner\nread request\nAD_BANNER_REQUESTED\nnotbannerLoaded\n"
                        "banner settings\n[LevelPlay SDK] initWithRequest\nprivate-value")
        self.assertEqual(sum(result.values()), 0)
