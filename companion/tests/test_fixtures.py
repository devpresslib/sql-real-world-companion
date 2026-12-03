import io
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "python"))
from fixtures import emit


class FixtureTests(unittest.TestCase):
    def fixture(self, seed):
        output = io.StringIO()
        emit(output, "small", seed)
        return output.getvalue()

    def test_same_seed_produces_identical_sql(self):
        self.assertEqual(self.fixture(42), self.fixture(42))

    def test_different_seed_changes_sql(self):
        self.assertNotEqual(self.fixture(42), self.fixture(43))

    def test_order_copy_retains_both_source_offsets(self):
        orders = self.fixture(42).split("COPY public.orders FROM STDIN WITH (FORMAT csv);\n")[1]
        orders = orders.split("\\.\n", 1)[0]
        self.assertIn("-05:00,complete", orders)
        self.assertIn("+09:00,complete", orders)


if __name__ == "__main__":
    unittest.main()
