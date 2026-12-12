"""Run with python3 tests/test_android_play_signing.py and JDK 17 or newer."""
import hashlib
import json
import os
from pathlib import Path
import secrets
import subprocess
import tempfile
import unittest
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
PLUGIN = ROOT / "plugins/mobile-release"
SOURCE = PLUGIN / "skills/android-play-signing/scripts/VerifyUpload.java"
MANIFEST = "base/manifest/AndroidManifest.xml"


class AndroidSigning(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.root = Path(tmp.name)
        subprocess.run(["javac", "-d", ".", str(SOURCE)], cwd=cls.root, check=True)
        # Disposable fixtures. No production credentials or valid app are needed.
        env = dict(os.environ, FIXTURE_PASS=secrets.token_hex(24))
        options = ["-keystore", "fixture.p12", "-storetype", "PKCS12",
                   "-storepass:env", "FIXTURE_PASS"]
        def run(*args):
            return subprocess.run(args, env=env, cwd=cls.root, check=True,
                                  stdout=subprocess.PIPE).stdout
        run("keytool", "-genkeypair", *options, "-alias", "demo", "-keyalg", "RSA",
            "-keysize", "2048", "-validity", "2", "-dname", "CN=Test Only")
        der = run("keytool", "-exportcert", *options, "-alias", "demo")
        cls.fingerprint = hashlib.sha256(der).hexdigest()
        for name, entry in [("bundle", MANIFEST), ("candidate", MANIFEST), ("wrong", "other.xml")]:
            with ZipFile(cls.root / (name + ".zip"), "w") as archive:
                archive.writestr(entry, b"mock manifest " + name.encode())
            run("jarsigner", *options, "-signedjar", name + ".aab", name + ".zip", "demo")
        run("keytool", "-genkeypair", *options, "-alias", "other", "-keyalg", "RSA",
            "-keysize", "2048", "-validity", "2", "-dname", "CN=Other Test Only")
        run("jarsigner", *options, "-signedjar", "other.aab", "candidate.zip", "other")

    def verify(self, name, expected, fingerprint=None):
        result = subprocess.run(["java", "VerifyUpload", name, fingerprint or self.fingerprint],
                                cwd=self.root, capture_output=True, text=True)
        self.assertEqual(result.returncode, expected, result.stderr)
        self.assertNotIn(name, result.stderr)
        return result.stderr

    def test_plugin_catalogs(self):
        for catalog in [".agents/plugins", ".claude-plugin"]:
            entries = json.loads((ROOT / catalog / "marketplace.json").read_text())["plugins"]
            match, = [p for p in entries if p["name"] == "mobile-release"]
            source = match["source"]
            self.assertEqual(ROOT / (source if isinstance(source, str) else source["path"]), PLUGIN)
        base = json.loads((PLUGIN / "plugin.json").read_text())
        for folder in [".codex-plugin", ".claude-plugin"]:
            actual = json.loads((PLUGIN / folder / "plugin.json").read_text())
            for key in base:
                self.assertEqual(base[key], actual[key])

    def test_signed(self):
        self.verify("bundle.aab", 0)
        self.verify("bundle.aab", 0, bytes.fromhex(self.fingerprint).hex(":").upper())

    def test_migration(self):
        def compare(before, after, fingerprint, status):
            result = subprocess.run(["java", "VerifyUpload", "--compare", before, after, fingerprint],
                                    cwd=self.root, capture_output=True, text=True)
            self.assertEqual(result.returncode, status, result.stderr)
            for value in [before, after, fingerprint]:
                self.assertNotIn(value, result.stdout + result.stderr)
            return result.stderr

        fp = bytes.fromhex(self.fingerprint).hex(":").upper()
        compare("bundle.aab", "candidate.aab", fp, 0)
        self.assertIn("Baseline", compare("other.aab", "candidate.aab", fp, 1))
        self.assertIn("Candidate", compare("bundle.aab", "other.aab", fp, 1))
        compare("bundle.aab", "candidate.aab", "0" * 64, 1)
        compare("bundle.aab", "candidate.zip", fp, 1)
        compare("bundle.aab", "absent.aab", fp, 1)
        compare("bundle.aab", "candidate.aab", "ab:cd", 2)
        (self.root / "alias.aab").symlink_to("bundle.aab")
        compare("bundle.aab", "alias.aab", fp, 1)

    def test_mismatch_and_bad_input(self):
        self.verify("bundle.aab", 1, "0" * 64)
        self.verify("bundle.aab", 2, "ab:cd")
        self.verify("private-path.aab", 1)
        self.verify("wrong.aab", 1)
        self.verify("bundle.zip", 1)

    def test_tampered_or_extra_entry(self):
        with ZipFile(self.root / "bundle.aab") as original:
            with ZipFile(self.root / "tampered.aab", "w") as changed:
                for name in original.namelist():
                    changed.writestr(name, b"changed" if name == MANIFEST else original.read(name))
        self.assertNotIn(MANIFEST, self.verify("tampered.aab", 1))
        extra = self.root / "extra.aab"
        extra.write_bytes((self.root / "bundle.aab").read_bytes())
        with ZipFile(extra, "a") as archive:
            archive.writestr("META-INF/config.txt", b"unsigned")
        self.verify("extra.aab", 1)


if __name__ == "__main__":
    unittest.main()
