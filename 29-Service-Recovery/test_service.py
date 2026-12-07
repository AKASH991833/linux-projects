import sqlite3
import tempfile
import unittest
from contextlib import closing
from pathlib import Path

from service import copy_db, rows, seed, write


class RecoveryContract(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.TemporaryDirectory()
        self.addCleanup(self.work.cleanup)
        self.root = Path(self.work.name).resolve()
        self.db = self.root / "live.sqlite"
        seed(self.db)

    def test_snapshot_contains_commits_in_open_wal(self):
        snap = self.root / "copy.sqlite"
        with closing(sqlite3.connect(self.db)) as writer:
            writer.execute("PRAGMA wal_autocheckpoint=0")
            writer.execute("INSERT INTO orders VALUES ('wal-only', 7)")
            writer.commit()
            wal = self.root / "live.sqlite-wal"
            self.assertGreater(wal.stat().st_size, 0)
            copy_db(self.db, snap)
            writer.execute("INSERT INTO orders VALUES ('after-snapshot', 8)")
            writer.commit()
        self.assertEqual([oid["id"] for oid in rows(snap)], ["wal-only"])

    def test_refuses_destination_with_sidecar_and_does_not_overwrite(self):
        write(self.db, "committed")
        snap = self.root / "copy.sqlite"
        copy_db(self.db, snap)
        dest = self.root / "restored.sqlite"
        dest.write_text("original")
        (self.root / "restored.sqlite-wal").write_bytes(b"pretend active")
        with self.assertRaisesRegex(ValueError, "may be live"):
            copy_db(snap, dest, replace=True)
        self.assertEqual(dest.read_text(), "original")

    def test_refuses_sidecars_even_without_a_destination_database(self):
        write(self.db, "committed")
        for suffix in ("-wal", "-shm", "-journal"):
            with self.subTest(suffix=suffix):
                target = self.root / "fresh.sqlite"
                sidecar = self.root / ("fresh.sqlite" + suffix)
                sidecar.write_bytes(b"leftover data")
                try:
                    with self.assertRaisesRegex(ValueError, "may be live"):
                        copy_db(self.db, target)
                    self.assertFalse(target.exists())
                    self.assertEqual(sidecar.read_bytes(), b"leftover data")
                    self.assertFalse(list(self.root.glob(".recovery-*")))
                finally:
                    target.unlink(missing_ok=True)
                    sidecar.unlink()

    def test_invalid_snapshot_does_not_publish_partial_restore(self):
        broken = self.root / "broken.sqlite"
        broken.write_text("not a SQLite database")
        dest = self.root / "restored.sqlite"
        with self.assertRaises(sqlite3.DatabaseError):
            copy_db(broken, dest)
        self.assertFalse(dest.exists())
        self.assertFalse(list(self.root.glob(".recovery-*")))

    def test_refuses_to_overwrite_existing_snapshot(self):
        write(self.db, "committed")
        existing = self.root / "existing.sqlite"
        existing.write_text("keep")
        with self.assertRaisesRegex(ValueError, "destination exists"):
            copy_db(self.db, existing)
        self.assertEqual(existing.read_text(), "keep")


if __name__ == "__main__":
    unittest.main(verbosity=2)
