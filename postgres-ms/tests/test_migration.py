import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from migration import inspect, mask, split_batches

class MigrationTest(unittest.TestCase):
    def test_go(self):
        sql = "SELECT 'GO';\nGO 2 -- repeat\nSELECT 1\ngo\n"
        batches = split_batches(sql)
        self.assertEqual([(x.line, x.repeat) for x in batches], [(1, 2), (3, 1)])

    def test_no_false_go(self):
        sql = "SELECT 'a\nGO\nb';\n/*\nGO\n*/\nSELECT [GO];\nGO\n"
        self.assertEqual(len(split_batches(sql)), 1)

    def test_features(self):
        sql = "SELECT TOP (1) [NOLOCK] FROM #temp;\n-- EXEC\nSELECT 'THROW', @@ROWCOUNT;"
        report = inspect(sql)
        self.assertEqual({x["feature"]: x["lines"] for x in report["features"]},
                         {"top": [1], "temp_table": [1], "variable": [3]})

    def test_nested_comments_and_quotes(self):
        self.assertNotIn("TOP", mask("/* outer /* TOP */ end */ SELECT 'a''TOP', [x]]TOP]"))
        self.assertRaises(ValueError, mask, "/* missing")
        self.assertRaises(ValueError, mask, "'missing")
        self.assertRaises(ValueError, split_batches, "SELECT 1\nGO 0\n")

if __name__ == "__main__":
    unittest.main()
