#!/usr/bin/env python3
"""Owned temporary app replacement for attended installers; see docs/LOCAL-INSTALL.md.

Use Transaction from the existing guarded installer, never to quit or launch apps.
The CLI only reports an existing transaction and cannot replace an app. — GPT-6.1 Sol
"""
from __future__ import annotations

import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile
from typing import Callable, Any
import uuid


class StagingError(RuntimeError):
    pass


class Transaction:
    """Ethan's staging is one locked, recoverable install, outside Applications. — GPT-6.1 Sol"""

    def __init__(self, destination: Path, state_file: Path | None = None, *,
                 native: Callable[[Path], Path] | None = None,
                 fallback_parent: Path | None = None,
                 applications: tuple[Path, ...] = (),
                 copy: Callable[[Path, Path], None] | None = None):
        self.destination = destination.absolute()
        key = hashlib.sha256(str(self.destination).encode()).hexdigest()[:24]
        self.state_file = (state_file or Path.home() / 'Library/Application Support/Agentic Mouse/InstallTransactions'
                           / (key + '.json')).absolute()
        self.applications = (Path('/Applications'), Path.home() / 'Applications', *applications)
        self.native = native or native_directory
        self.fallback_parent = fallback_parent or Path(tempfile.gettempdir())
        self.copy = copy or copy_bundle
        self.record: dict[str, Any] | None = None
        self.lock = None

    def __enter__(self) -> Transaction:
        self._outside_applications(self.state_file)
        self.state_file.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        if self.state_file.is_symlink():
            raise StagingError('Refusing a symlinked transaction record')
        fd = os.open(str(self.state_file) + '.lock', os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW, 0o600)
        self.lock = os.fdopen(fd, 'r+')
        try:
            lock_info = os.fstat(fd)
            if lock_info.st_uid != os.getuid() or lock_info.st_nlink != 1:
                raise StagingError('Foreign transaction lock')
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            if self.state_file.exists():
                self.record = json.loads(self.state_file.read_text())
                if (self.record.get('cleanupCommitted') is True
                        and not Path(self.record['root']).exists()
                        and self.record.get('destination') == str(self.destination)
                        and snapshot(self.destination) == self.record.get('completedInstalled')):
                    self.state_file.unlink()
                    self.record = None
                else:
                    self._owned_root()
        except BaseException:
            self.lock.close()
            raise
        return self

    def __exit__(self, *_: object) -> None:
        if self.lock:
            self.lock.close()

    def prepare(self, candidate: Path, validate: Callable[[Path], None]) -> Path:
        self._require_lock()
        if self.record:
            self.discard()  # Only a still-prepared, unchanged transaction can be retired here.
        if self.destination.is_symlink() or not self.destination.parent.is_dir():
            raise StagingError('Destination must have a real existing parent and must not be a symlink')
        root = self._allocate()
        token = str(uuid.uuid4())
        (root / 'ownership.json').write_text(json.dumps({'id': token, 'destination': str(self.destination)}))
        payload = root / 'payload.noindex'
        payload.mkdir(mode=0o700)
        self.record = {'schema': 1, 'id': token, 'destination': str(self.destination),
                       'root': str(root), 'rootIdentity': identity(root),
                       'old': snapshot(self.destination), 'new': None}
        self._save()
        incoming = payload / 'incoming.app'
        self.copy(candidate, incoming)
        self.record['new'] = snapshot(incoming)
        self._save()
        try:
            validate(incoming)
        except BaseException:
            self.discard()
            raise
        return incoming

    def status(self) -> str:
        self._require_lock()
        if not self.record:
            return 'none'
        self._owned_root()
        incoming, outgoing = self._paths()
        old, new = self.record['old'], self.record['new']
        actual = snapshot(self.destination)
        if new is None:
            return 'incomplete-copy-preserved'
        if actual == old and snapshot(incoming) == new and not outgoing.exists():
            return 'prepared'
        if actual is None and old is not None and snapshot(outgoing) == old and snapshot(incoming) == new:
            return 'outgoing-displaced'
        if actual == new and not incoming.exists() and snapshot(outgoing) == old:
            return 'installed-unverified'
        raise StagingError('Installed or staged contents changed; preserve this transaction for inspection')

    def swap(self, before_swap: Callable[[Path, Path], None]) -> None:
        if self.status() != 'prepared':
            raise StagingError('Only the verified prepared transaction can be swapped')
        incoming, outgoing = self._paths()
        before_swap(self.destination, incoming)
        if self.status() != 'prepared':
            raise StagingError('Transaction changed during the app-specific preflight')
        if self.destination.exists():
            os.rename(self.destination, outgoing)
        try:
            os.rename(incoming, self.destination)
        except BaseException:
            if outgoing.exists():
                os.rename(outgoing, self.destination)
            raise

    def finish(self, verify_installed: Callable[[Path], None]) -> None:
        if self.status() != 'installed-unverified':
            raise StagingError('No installed transaction to verify')
        verify_installed(self.destination)
        if self.status() != 'installed-unverified':
            raise StagingError('Installed contents changed during verification')
        self._remove_owned()

    def restore(self, verify_stopped: Callable[[Path], None]) -> None:
        state = self.status()
        if state not in ('installed-unverified', 'outgoing-displaced'):
            raise StagingError('No exact outgoing app available for recovery')
        incoming, outgoing = self._paths()
        verify_stopped(self.destination)
        if self.status() != state:
            raise StagingError('Recovery state changed during the app-specific stopped check')
        if self.destination.exists():
            os.rename(self.destination, incoming)
        if outgoing.exists():
            os.rename(outgoing, self.destination)
        self.discard()

    def discard(self) -> None:
        if self.status() != 'prepared':
            raise StagingError('Previous transaction needs explicit verification or stopped-app recovery')
        self._remove_owned()

    def _allocate(self) -> Path:
        try:
            root = self.native(self.destination)
        except (OSError, subprocess.SubprocessError):
            parent = self.fallback_parent
            self._outside_applications(parent)
            if parent.stat().st_dev != self.destination.parent.stat().st_dev:
                raise StagingError('No same-filesystem temporary fallback')
            root = Path(tempfile.mkdtemp(prefix='agentic-mouse-replacement-', dir=parent))
        self._outside_applications(root)
        info = root.lstat()
        if (not stat.S_ISDIR(info.st_mode) or root.is_symlink() or info.st_uid != os.getuid()
                or info.st_mode & 0o022 or info.st_dev != self.destination.parent.stat().st_dev
                or any(root.iterdir())):
            raise StagingError('Replacement directory is unsafe; installed app is untouched')
        return root

    def _owned_root(self) -> Path:
        assert self.record is not None
        if self.record.get('schema') != 1 or self.record.get('destination') != str(self.destination):
            raise StagingError('Transaction belongs to another destination')
        root = Path(self.record['root'])
        self._outside_applications(root)
        info = root.lstat()
        if (root.is_symlink() or not stat.S_ISDIR(info.st_mode) or info.st_uid != os.getuid()
                or info.st_mode & 0o022 or identity(root) != self.record['rootIdentity']
                or info.st_dev != self.destination.parent.stat().st_dev):
            raise StagingError('Transaction root identity changed')
        marker = root / 'ownership.json'
        if marker.is_symlink() or json.loads(marker.read_text()) != {
                'id': self.record['id'], 'destination': str(self.destination)}:
            raise StagingError('Transaction ownership is missing or foreign')
        payload = root / 'payload.noindex'
        if payload.is_symlink() or not payload.is_dir():
            raise StagingError('Payload directory changed')
        if set(p.name for p in root.iterdir()) != {'ownership.json', 'payload.noindex'}:
            raise StagingError('Foreign files in replacement directory; preserve them')
        if set(p.name for p in payload.iterdir()) - {'incoming.app', 'outgoing.app'}:
            raise StagingError('Foreign payload files; preserve them')
        return root

    def _outside_applications(self, path: Path) -> None:
        actual = path.resolve()
        if any(actual == p.resolve() or actual.is_relative_to(p.resolve()) for p in self.applications):
            raise StagingError('Staging and transaction records must stay outside Applications')

    def _paths(self) -> tuple[Path, Path]:
        root = self._owned_root() / 'payload.noindex'
        return root / 'incoming.app', root / 'outgoing.app'

    def _save(self) -> None:
        fd, name = tempfile.mkstemp(prefix='.transaction-', dir=self.state_file.parent)
        try:
            with os.fdopen(fd, 'w') as stream:
                json.dump(self.record, stream, indent=2)
                stream.flush()
                os.fsync(stream.fileno())
            os.replace(name, self.state_file)
        finally:
            Path(name).unlink(missing_ok=True)

    def _remove_owned(self) -> None:
        root = self._owned_root()
        self.record['cleanupCommitted'] = True
        self.record['completedInstalled'] = snapshot(self.destination)
        self._save()
        shutil.rmtree(root)
        self.state_file.unlink()
        self.record = None

    def _require_lock(self) -> None:
        if self.lock is None or self.lock.closed:
            raise StagingError('Use the transaction inside its locked context')


def native_directory(destination: Path) -> Path:
    helper = Path(__file__).with_name('allocate-install-directory.swift')
    return Path(subprocess.check_output(['/usr/bin/swift', str(helper), str(destination)],
                                       text=True, timeout=30).strip())


def copy_bundle(source: Path, destination: Path) -> None:
    subprocess.run(['/usr/bin/ditto', str(source), str(destination)], check=True, timeout=120)


def identity(path: Path) -> list[int]:
    info = path.lstat()
    return [info.st_dev, info.st_ino]


def snapshot(path: Path) -> dict[str, object] | None:
    if not path.exists() and not path.is_symlink():
        return None
    if path.is_symlink() or not path.is_dir():
        raise StagingError('Expected a real app bundle directory')
    digest = hashlib.sha256()
    for parent, directories, files in os.walk(path, followlinks=False):
        directories.sort()
        for name in sorted(directories + files):
            item = Path(parent) / name
            info = item.lstat()
            digest.update(str(item.relative_to(path)).encode() + b'\0')
            digest.update(str((info.st_mode, info.st_size if stat.S_ISREG(info.st_mode) else 0)).encode())
            if stat.S_ISLNK(info.st_mode):
                digest.update(os.readlink(item).encode())
            elif stat.S_ISREG(info.st_mode):
                with item.open('rb') as stream:
                    for block in iter(lambda: stream.read(1024 * 1024), b''):
                        digest.update(block)
            elif not stat.S_ISDIR(info.st_mode):
                raise StagingError('Unexpected special file in app bundle')
    return {'identity': identity(path), 'sha256': digest.hexdigest()}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--destination', type=Path, required=True)
    parser.add_argument('--state-file', type=Path, help='Fixture override; normal callers share the destination journal')
    args = parser.parse_args()
    with Transaction(args.destination, args.state_file) as transaction:
        print(json.dumps({'status': transaction.status(), 'transaction': transaction.record}, indent=2))
