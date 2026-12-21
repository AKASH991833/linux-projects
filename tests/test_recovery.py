import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[1] / '06-Backup-Recovery/scripts'


class Recovery(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.data, self.repo, self.drills = root/'data', root/'repo', root/'drills'
        self.data.mkdir()
        self.env = dict(os.environ, BACKUP_SOURCES=str(self.data), BACKUP_DIR=str(self.repo),
                        RESTORE_ROOT=str(self.drills))
        self.file = self.data/'test file'
        self.file.write_bytes(b'original')
        (self.data/'empty').touch()
        (self.data/'link').symlink_to('test file')

    def call(self, *args, fail=False):
        result = subprocess.run(['bash', SCRIPTS / args[0], *args[1:]], env=self.env,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        self.assertEqual(result.returncode != 0, fail, result.stdout)
        return result.stdout

    def save(self, mode='full'):
        self.call('backup.sh', mode)
        return self.repo / next(self.repo.glob('.*_latest')).read_text()

    def restore(self, *args):
        text = self.call('restore-drill.sh', *args)
        self.assertIn('DRILL PASSED', text)
        return Path(text.strip().split(' in ')[-1]) / self.data.relative_to('/')

    def test_full_and_unique_drills(self):
        archive = self.save('auto')
        first = self.restore()
        self.assertNotEqual(first, self.restore(archive))
        self.assertEqual((first/'link').read_bytes(), b'original')
        self.assertEqual((first/'empty').stat().st_size, 0)

    def test_chain_preserves_changes_and_deletions(self):
        full = self.save()
        self.file.write_bytes(b'updated')
        self.save('inc')
        (self.data/'empty').unlink()
        (self.data/'नई file').write_bytes(b'new')
        self.save('inc')
        target = self.restore()
        self.assertFalse((target/'empty').exists())
        self.assertEqual((target/'test file').read_bytes(), b'updated')
        self.assertEqual((target/'नई file').read_bytes(), b'new')
        self.assertEqual((self.restore(full)/'test file').read_bytes(), b'original')

    def test_missing_parent(self):
        full = self.save()
        self.save('inc')
        full.unlink()
        self.call('restore-drill.sh', fail=True)

    def test_corrupt_archive(self):
        self.save().write_bytes(b'bad')
        self.assertIn('corrupt archive', self.call('restore-drill.sh', fail=True))

    def test_readable_wrong_content(self):
        meta = Path(str(self.save())+'.json')
        data = json.loads(meta.read_text())
        data['files'][str(self.file.relative_to('/'))] = hashlib.sha256(b'other').hexdigest()
        meta.write_text(json.dumps(data))
        self.assertIn('mismatch', self.call('restore-drill.sh', fail=True))
        self.assertFalse(list(self.drills.iterdir()))

    def test_failed_inc_keeps_last_good_backup(self):
        self.call('backup.sh', 'inc', fail=True)
        full = self.save()
        Path(str(full)+'.snar').write_bytes(b'broken')
        self.call('backup.sh', 'inc', fail=True)
        self.restore()

    def test_no_unverified_legacy_restore(self):
        Path(str(self.save())+'.json').unlink()
        self.call('restore-drill.sh', fail=True)

    def test_overlapping_paths(self):
        self.env['BACKUP_DIR'] = str(self.data/'backups')
        self.call('backup.sh', 'full', fail=True)

    def test_rotation_keeps_required_parent(self):
        full = self.save()
        os.utime(full, (1, 1))
        inc = self.save('inc')
        self.restore()
        os.utime(inc, (1, 1))
        self.save()
        self.assertFalse(full.exists() or inc.exists())
        self.restore()

    def test_links_and_hardlinks(self):
        os.link(self.file, self.data/'hardlink')
        self.save()
        (self.data/'link').unlink()
        (self.data/'link').symlink_to('empty')
        self.save('inc')
        target = self.restore()
        self.assertEqual(os.readlink(target/'link'), 'empty')
        self.assertTrue((target/'hardlink').samefile(target/'test file'))

    def test_unsafe_restore_root(self):
        self.save()
        self.drills.mkdir()
        self.drills.chmod(0o777)
        self.assertIn('private restore', self.call('restore-drill.sh', fail=True))

    def test_concurrent_writer(self):
        import fcntl
        self.save()
        with (self.repo/'.backup.lock').open('a') as f:
            fcntl.flock(f, fcntl.LOCK_EX)
            self.call('backup.sh', 'inc', fail=True)
        self.restore()

    def test_new_source_set_requires_full(self):
        self.save()
        self.env['BACKUP_SOURCES'] = str(self.data/'empty')
        self.assertIn('sources changed', self.call('backup.sh', 'inc', fail=True))
        self.restore()
