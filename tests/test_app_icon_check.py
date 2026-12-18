import importlib.util
import unittest
from pathlib import Path

SCRIPT = (Path(__file__).resolve().parents[1] /
          "plugins/mobile-release/skills/app-icon-check/scripts/inspect_apk.py")
spec = importlib.util.spec_from_file_location("icons", SCRIPT)
icons = importlib.util.module_from_spec(spec)
spec.loader.exec_module(icons)


class AndroidIcons(unittest.TestCase):
    def test_follow_layers_aliases_and_fallback(self):
        manifest = """A: android:icon(0x01010002)=@0x7f000001
        A: android:roundIcon(0x0101052c)=@0x7f000002"""
        table = """resource 0x7f000001 mipmap/ic_launcher
          (mdpi) (file) res/A.png type=PNG
          (anydpi) (file) res/B.xml type=XML
        resource 0x7f000002 mipmap/ic_round
          () @0x7f000003
        resource 0x7f000003 drawable/brand
          (hdpi) (file) res/C.webp type=FILE
        resource 0x7f000004 drawable/unrelated
          () (file) res/D.png type=PNG"""
        xml = {"res/B.xml": "A: android:drawable(0x01010199)=@0x7f000003"}
        self.assertEqual(set(icons.collect(manifest, table, xml.__getitem__)),
                         {"res/A.png", "res/B.xml", "res/C.webp"})

    def test_missing_or_unresolved_icon_is_inconclusive(self):
        for manifest in ["", "A: android:icon(0x01010002)=@0x7f000001"]:
            with self.assertRaises(ValueError):
                icons.collect(manifest, "", None)
