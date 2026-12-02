"""Disposable bundle fixtures for attended replacement; never target installed apps. — GPT-6.1 Sol"""
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location('app_install_staging', ROOT / 'Scripts/app_install_staging.py')
S = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = S
SPEC.loader.exec_module(S)


class AppInstallStagingTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='mouse-install-fixture-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve()
        self.applications = self.root / 'Applications'
        self.personal = self.root / 'personal/Applications'
        self.applications.mkdir()
        self.personal.mkdir(parents=True)
        self.installed = self.applications / 'Fixture.app'
        self.candidate = self.root / 'candidate.app'
        self.state = self.root / 'state/transaction.json'
        for path, text in [(self.installed, 'old'), (self.candidate, 'new')]:
            path.mkdir()
            (path / 'binary').write_text(text)
        self.staging = self.root / 'temporary'
        self.staging.mkdir()

    def native(self, _):
        return Path(tempfile.mkdtemp(dir=self.staging, prefix='NSIRD_'))

    def transaction(self, **kwargs):
        self.assertTrue(self.installed.is_relative_to(self.root))
        self.assertTrue(self.state.is_relative_to(self.root))
        return S.Transaction(self.installed, self.state, native=kwargs.pop('native', self.native),
                             fallback_parent=kwargs.pop('fallback_parent', self.staging),
                             applications=(self.applications, self.personal),
                             copy=lambda a, b: shutil.copytree(a, b, symlinks=True), **kwargs)

    def validate(self, path):
        self.assertEqual((path / 'binary').read_text(), 'new')

    def test_normal_callers_share_one_destination_journal_without_task_paths(self):
        one = S.Transaction(self.installed)
        two = S.Transaction(self.installed)
        other = S.Transaction(self.applications / 'Other.app')
        self.assertEqual(one.state_file, two.state_file)
        self.assertNotEqual(one.state_file, other.state_file)
        self.assertFalse(one.state_file.is_relative_to(self.applications))

    def test_success_and_repeat_are_unique_outside_applications_on_same_filesystem(self):
        roots = []
        for _ in range(2):
            with self.transaction() as tx:
                incoming = tx.prepare(self.candidate, self.validate)
                roots.append(tx.record['root'])
                self.assertFalse(incoming.is_relative_to(self.applications))
                self.assertFalse(incoming.is_relative_to(self.personal))
                self.assertEqual(incoming.stat().st_dev, self.installed.parent.stat().st_dev)
                self.assertEqual(incoming.parent.name, 'payload.noindex')
                tx.swap(lambda *_: None)
                self.assertEqual(tx.status(), 'installed-unverified')
                tx.finish(self.validate)
                self.assertFalse(Path(roots[-1]).exists())
                self.assertFalse(self.state.exists())
        self.assertNotEqual(*roots)

    def test_failed_candidate_validation_cleans_only_its_own_staging(self):
        with self.transaction() as tx:
            def reject(_): raise ValueError('bad signature fixture')
            with self.assertRaises(ValueError): tx.prepare(self.candidate, reject)
            self.assertEqual((self.installed / 'binary').read_text(), 'old')
            self.assertFalse(self.state.exists())
            self.assertEqual(list(self.staging.iterdir()), [])

    def test_failed_second_rename_restores_original_immediately(self):
        with self.transaction() as tx:
            incoming = tx.prepare(self.candidate, self.validate)
            rename = os.rename
            def fail_install(a, b):
                if a == incoming: raise OSError('fixture replacement failed')
                rename(a, b)
            with patch.object(S.os, 'rename', side_effect=fail_install):
                with self.assertRaises(OSError): tx.swap(lambda *_: None)
            self.assertEqual((self.installed / 'binary').read_text(), 'old')
            self.assertEqual(tx.status(), 'prepared')
            tx.discard()

    def test_interrupted_prepared_transaction_is_reconciled_before_next_prepare(self):
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            old_root = Path(tx.record['root'])
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            self.assertFalse(old_root.exists())
            tx.discard()

    def test_interruption_after_outgoing_move_requires_explicit_stopped_recovery(self):
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            _, outgoing = tx._paths()
            os.rename(self.installed, outgoing)
        with self.transaction() as tx:
            self.assertEqual(tx.status(), 'outgoing-displaced')
            with self.assertRaises(S.StagingError): tx.prepare(self.candidate, self.validate)
            self.assertTrue(outgoing.exists())
            tx.restore(lambda _: None)
        self.assertEqual((self.installed / 'binary').read_text(), 'old')
        self.assertFalse(self.state.exists())

    def test_installed_unverified_survives_reentry_and_failed_runtime_check(self):
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            tx.swap(lambda *_: None)
        with self.transaction() as tx:
            self.assertEqual(tx.status(), 'installed-unverified')
            def not_ready(_): raise ValueError('fixture runtime not ready')
            with self.assertRaises(ValueError): tx.finish(not_ready)
            self.assertTrue(self.state.exists())
            tx.restore(lambda _: None)
        self.assertEqual((self.installed / 'binary').read_text(), 'old')

    def test_foreign_root_and_payload_files_are_preserved(self):
        for inside_payload in [False, True]:
            with self.subTest(inside_payload=inside_payload):
                with self.transaction() as tx:
                    tx.prepare(self.candidate, self.validate)
                    root = Path(tx.record['root'])
                    foreign = (root / 'payload.noindex' if inside_payload else root) / 'foreign.txt'
                    foreign.write_text('keep')
                    with self.assertRaises(S.StagingError): tx.discard()
                    self.assertEqual(foreign.read_text(), 'keep')
                    foreign.unlink()
                    tx.discard()

    def test_changed_installed_bundle_and_forged_ownership_stop_cleanup(self):
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            root = Path(tx.record['root'])
            marker = root / 'ownership.json'
            original = marker.read_bytes()
            marker.write_text('{}')
            with self.assertRaises(S.StagingError): tx.discard()
            marker.write_bytes(original)
            (self.installed / 'foreign.txt').write_text('keep')
            with self.assertRaises(S.StagingError): tx.discard()
            self.assertTrue(root.exists())
            (self.installed / 'foreign.txt').unlink()
            tx.discard()

    def test_live_owner_lock_refuses_a_competing_installer(self):
        with self.transaction():
            with self.assertRaises(BlockingIOError):
                with self.transaction(): self.fail('competing owner admitted')

    def test_native_failure_uses_unique_verified_same_volume_fallback(self):
        def unavailable(_): raise OSError('fixture native failure')
        with self.transaction(native=unavailable) as tx:
            tx.prepare(self.candidate, self.validate)
            self.assertTrue(Path(tx.record['root']).is_relative_to(self.staging))
            self.assertEqual(self.installed.stat().st_dev, Path(tx.record['root']).stat().st_dev)
            tx.discard()

    def test_unsafe_native_directory_or_fallback_never_touches_installed_app(self):
        for parent in [self.applications, self.personal]:
            with self.subTest(parent=parent):
                bad = parent / 'foreign-staging'
                bad.mkdir()
                (bad / 'foreign.txt').write_text('keep')
                with self.transaction(native=lambda _: bad) as tx:
                    with self.assertRaises(S.StagingError): tx.prepare(self.candidate, self.validate)
                self.assertEqual((bad / 'foreign.txt').read_text(), 'keep')
                def unavailable(_): raise OSError('fixture native failure')
                with self.transaction(native=unavailable, fallback_parent=parent) as tx:
                    with self.assertRaises(S.StagingError): tx.prepare(self.candidate, self.validate)
                self.assertEqual((self.installed / 'binary').read_text(), 'old')

    def test_cross_filesystem_fallback_is_refused_before_creation(self):
        class OtherVolume(type(self.staging)):
            def stat(inner, **_):
                return SimpleNamespace(st_dev=self.installed.parent.stat().st_dev + 1)
        def unavailable(_): raise OSError('fixture native failure')
        with self.transaction(native=unavailable, fallback_parent=OtherVolume(self.staging)) as tx:
            with self.assertRaises(S.StagingError): tx.prepare(self.candidate, self.validate)
        self.assertEqual(list(self.staging.iterdir()), [])
        self.assertEqual((self.installed / 'binary').read_text(), 'old')

    def test_first_install_can_be_verified_or_recovered_to_absence(self):
        shutil.rmtree(self.installed)
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            tx.swap(lambda *_: None)
            tx.restore(lambda _: None)
        self.assertFalse(self.installed.exists())

    def test_partial_copy_is_preserved_and_next_run_reports_it(self):
        with self.transaction() as tx:
            def broken_copy(_, target):
                target.mkdir()
                (target / 'partial').write_text('partial')
                raise OSError('copy interrupted')
            tx.copy = broken_copy
            with self.assertRaises(OSError): tx.prepare(self.candidate, self.validate)
            root = Path(tx.record['root'])
        with self.transaction() as tx:
            self.assertEqual(tx.status(), 'incomplete-copy-preserved')
            with self.assertRaises(S.StagingError): tx.prepare(self.candidate, self.validate)
        self.assertTrue(root.exists())
        self.assertEqual((self.installed / 'binary').read_text(), 'old')

    def test_foreign_outgoing_bundle_change_blocks_finish(self):
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            tx.swap(lambda *_: None)
            _, outgoing = tx._paths()
            foreign = outgoing / 'foreign.txt'
            foreign.write_text('keep')
            with self.assertRaises(S.StagingError): tx.finish(self.validate)
            self.assertEqual(foreign.read_text(), 'keep')
            foreign.unlink()
            tx.finish(self.validate)

    def test_reentry_after_cleanup_before_journal_removal(self):
        with self.transaction() as tx:
            tx.prepare(self.candidate, self.validate)
            tx.swap(lambda *_: None)
            unlink = Path.unlink
            def interrupted(path, *args, **kwargs):
                if path == self.state: raise OSError('journal unlink interrupted')
                return unlink(path, *args, **kwargs)
            with patch.object(Path, 'unlink', interrupted):
                with self.assertRaises(OSError): tx.finish(self.validate)
            self.assertTrue(self.state.exists())
        with self.transaction() as tx:
            self.assertEqual(tx.status(), 'none')
        self.assertFalse(self.state.exists())
        self.assertEqual((self.installed / 'binary').read_text(), 'new')


if __name__ == '__main__':
    unittest.main()
