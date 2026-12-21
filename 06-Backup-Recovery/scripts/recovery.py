"""GNU tar generations with atomic publication and a full file inventory."""
import datetime
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import socket
import stat
import subprocess
import sys
import tempfile
import time


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(path):
    h = hashlib.sha256()
    with path.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            h.update(chunk)
    return h.hexdigest()


def inventory(root, sources):
    """Use relative names in both live and restored trees. Never follow links."""
    result = {}

    def add(path, device):
        meta = path.lstat()
        key = str(path.relative_to(root))
        if stat.S_ISLNK(meta.st_mode):
            result[key] = 'link:' + os.readlink(path)
        elif stat.S_ISREG(meta.st_mode):
            result[key] = digest(path)
        elif stat.S_ISDIR(meta.st_mode) and device == meta.st_dev:
            for child in path.iterdir():
                add(child, device)

    for source in sources:
        start = root / source
        add(start, start.lstat().st_dev)
    return result


def read_point(archive):
    data = json.loads(Path(str(archive) + '.json').read_text())
    chain = data['chain']
    require(chain and chain[-1][0] == archive.name, 'wrong manifest')
    for name, expected in chain:
        require(Path(name).name == name and name.endswith('.tar.gz'), 'invalid chain path')
        part = archive.parent / name
        require(not part.is_symlink() and digest(part) == expected, 'corrupt archive: ' + name)
    return data


def rotate(directory, prefix, active, days):
    # Keep whole generations whenever ANY member is inside retention.
    groups = {}
    for meta in directory.glob(prefix + '*.tar.gz.json'):
        name = meta.name[:-5]
        record = json.loads(meta.read_text())
        groups.setdefault(record['chain'][0][0], []).append(name)
    for base, names in groups.items():
        if active in names or base not in names:
            continue
        if all((directory / n).stat().st_mtime < time.time() - 86400 * days for n in names):
            for name in names:
                for suffix in ('.snar', '.json', ''):
                    (directory / (name + suffix)).unlink(missing_ok=True)


def backup(directory, prefix, latest, mode):
    if mode == 'list':
        for path in sorted(directory.glob('*.tar.gz')):
            print(path)
        return
    days = int(os.getenv('RETENTION_DAYS', '14'))
    require(days >= 1, 'invalid retention')
    raw = os.getenv('BACKUP_SOURCES', '/etc /home /var/www /srv/company-data').split()
    sources = []
    for entry in raw:
        path = Path(entry)
        require(path.is_absolute() and path.resolve() == path and path != Path('/'),
                'use canonical absolute source paths')
        require(directory != path and path not in directory.parents, 'backup inside source')
        require(not any(path == p or p in path.parents or path in p.parents for p in sources),
                'overlapping sources')
        sources.append(path)
    require(sources, 'empty source list')
    names = [str(p.relative_to('/')) for p in sources]
    if mode == 'auto':
        mode = 'full'
        if latest.exists() and datetime.date.today().weekday() != 6:
            previous = directory / latest.read_text()
            base = json.loads(Path(str(previous) + '.json').read_text())['chain'][0][0]
            if (directory / base).stat().st_mtime > time.time() - 7 * 86400:
                mode = 'inc'
    require(mode in ('inc', 'full'), 'usage: backup.sh full|inc|auto|list')
    label = prefix + mode + '_' + datetime.datetime.now().strftime('%Y%m%d_%H%M%S_%f')
    name = label + '.tar.gz'
    with tempfile.TemporaryDirectory(dir=directory) as tmp:
        stage = Path(tmp)
        snapshot = stage / (name + '.snar')
        chain = []
        if mode == 'inc':
            require(latest.exists(), 'run a full backup first')
            prev = directory / latest.read_text()
            parent = read_point(prev)
            require(names == parent['sources'], 'sources changed, start a new full backup')
            shutil.copyfile(str(prev) + '.snar', snapshot)
            require(digest(snapshot) == parent['snapshot'], 'damaged incremental state')
            chain = parent['chain']
        expected = inventory(Path('/'), names)
        require(expected, 'no regular files or links in sources')
        archive = stage / name
        subprocess.run(['tar', '-czf', archive, '--listed-incremental=' + str(snapshot),
                        '--one-file-system', '-C', '/', '--', *names], check=True)
        subprocess.run(['tar', '-tzf', archive], stdout=subprocess.DEVNULL, check=True)
        require(inventory(Path('/'), names) == expected, 'source data changed during backup')
        chain.append([name, digest(archive)])
        data = dict(chain=chain, sources=names, files=expected, snapshot=digest(snapshot))
        (stage / (name + '.json')).write_text(json.dumps(data, sort_keys=True))
        for suffix in ('', '.snar', '.json'):
            os.replace(stage / (name + suffix), directory / (name + suffix))
        (stage / 'latest').write_text(name)
        os.replace(stage / 'latest', latest)
    print('Published', directory / name)
    rotate(directory, prefix, name, days)


def restore(archive):
    data = read_point(archive)
    root = Path(os.getenv('RESTORE_ROOT', '/tmp/restore-drill'))
    root.mkdir(parents=True, exist_ok=True)
    require(not root.is_symlink() and root.stat().st_uid == os.geteuid() and
            not root.stat().st_mode & 0o022, 'use a private restore directory')
    target = Path(tempfile.mkdtemp(prefix='verified-', dir=root))
    try:
        for name, _ in data['chain']:
            subprocess.run(['tar', '-xzf', archive.parent / name,
                            '--listed-incremental=/dev/null', '-C', target], check=True)
        actual = inventory(target, ['.'])
        require(actual and actual == data['files'], 'file inventory or SHA-256 mismatch')
    except BaseException:
        shutil.rmtree(target)
        raise
    print('DRILL PASSED:', len(actual), 'entries verified in', target)


def main(operation, *args):
    os.umask(0o077)
    explicit = operation == 'restore' and args
    directory = (Path(args[0]).absolute().parent if explicit else
                 Path(os.getenv('BACKUP_DIR', '/backup')).resolve())
    directory.mkdir(parents=True, exist_ok=True)
    prefix = re.sub('[^a-zA-Z0-9_-]', '_', socket.gethostname().split('.')[0]) + '_'
    latest = directory / ('.' + prefix + 'latest')
    with (directory / '.backup.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        if operation == 'backup':
            require(len(args) == 1, 'usage: backup.sh full|inc|auto|list')
            backup(directory, prefix, latest, args[0])
        else:
            require(operation == 'restore' and len(args) <= 1, 'usage: restore-drill.sh [archive]')
            restore(Path(args[0]).absolute() if explicit else directory / latest.read_text())


if __name__ == '__main__':
    try:
        main(*sys.argv[1:])
    except (OSError, ValueError, KeyError, IndexError, TypeError, subprocess.CalledProcessError) as error:
        sys.exit('Recovery operation failed: ' + str(error))
