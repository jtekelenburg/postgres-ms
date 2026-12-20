import hashlib
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from source_profile import load_lock, verify_bundle, verify_sources

class SourceProfileTest(unittest.TestCase):
    def test_lock(self):
        lock = load_lock()
        self.assertEqual(lock["postgresql"], "18.4")
        self.assertEqual(lock["babelfish"], "6.1.0")
        self.assertEqual(len(lock["sources"]), 2)
        self.assertEqual(len(lock["optional_sources"]), 3)
        for source in lock["sources"] + lock["optional_sources"]:
            self.assertRegex(source["commit"], r"^[0-9a-f]{40}$")
        self.assertRegex(lock["bundle"]["sha256"], r"^[0-9a-f]{64}$")

    def test_verified_payload_and_tampering(self):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "bundle.gz"
            data = b"fixture"
            path.write_bytes(data)
            spec = {"size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
            verify_bundle(path, spec)
            path.write_bytes(b"changed")
            self.assertRaises(ValueError, verify_bundle, path, spec)
            path.write_bytes(b"longer than fixture")
            self.assertRaises(ValueError, verify_bundle, path, spec)

    def test_uninitialized_sources_fail(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertRaises(ValueError, verify_sources, Path(d), load_lock())

if __name__ == "__main__":
    unittest.main()
