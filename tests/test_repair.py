"""Only run copies of the engine in an isolated fake home on macOS."""
import os
import plistlib
from pathlib import Path
import shlex
import subprocess
import tempfile
import unittest

ENGINE = (Path(__file__).resolve().parents[1] / '修复微信截图.command').read_text()
PAIR = ('global_config', 'global_config.crc')


class Repair(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="test WWR ")
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.cfg = self.home / 'Library/Containers/com.tencent.xinWeChat/Data/Documents/xwechat_files/all_users/config'
        self.cfg.mkdir(parents=True)
        self.vault = self.home / '微信配置备份/WindowRepair'
        self.app = self.home / 'WeChat.app/Contents'
        self.app.mkdir(parents=True)
        (self.app / 'Info.plist').write_bytes(plistlib.dumps(dict(CFBundleIdentifier='com.tencent.xinWeChat')))
        self.other = [self.cfg / 'other', self.cfg.parents[1] / 'fake-chat.db']
        for f in self.other:
            f.write_bytes(b'untouched')
        self.files = [self.cfg / n for n in PAIR]
        self.old = [b'old-0\0', b'old-1\0']
        self.write(self.old)
        self.fake = ENGINE.replace('emulate -LR zsh', 'emulate -LR zsh\nexport HOME=' + shlex.quote(str(self.home)))
        self.fake = self.fake.replace('/Applications/WeChat.app', '$HOME/WeChat.app')
        self.fake = self.fake.replace('/usr/bin/pgrep', '/usr/bin/false').replace('/usr/sbin/lsof', '/usr/bin/false')
        self.fake = self.fake.replace('/usr/bin/open "$app"', 'for item in "$pair[@]"; do [[ -e "$cfg/$item" ]] || print fresh > "$cfg/$item"; done')
        self.assertNotIn('/usr/bin/open', self.fake)
        self.assertIn('export HOME=', self.fake)
        self.assertNotIn('/Applications/', self.fake)

    def write(self, data):
        for f, value in zip(self.files, data):
            f.write_bytes(value)

    def run_engine(self, mode='--repair', code=0, change=None):
        text = self.fake.replace('/bin/sleep 1', ':')
        if change:
            self.assertIn(change[0], text)
            text = text.replace(*change)
        path = self.home / 'mock.command'
        path.write_text(text)
        p = subprocess.run(['/bin/zsh', '-f', str(path), mode], cwd=self.home,
                           env=dict(HOME=str(self.home), PATH='/bin:/usr/bin', LANG='en_US.UTF-8'),
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=15, text=True)
        self.assertEqual(p.returncode, code, p.stdout)
        for f in self.other:
            self.assertEqual(f.read_bytes(), b'untouched')
        return p.stdout

    def pair(self, values):
        self.assertEqual([f.read_bytes() for f in self.files], values)

    def test_round_trip(self):
        self.run_engine()
        self.pair([b'fresh\n'] * 2)
        src, = self.vault.glob('repair-*')
        for folder in ('copy', 'original'):
            self.assertEqual([(src / folder / n).read_bytes() for n in PAIR], self.old)
        self.assertEqual(src.stat().st_mode & 0o077, 0)
        self.run_engine('--restore')
        self.pair(self.old)
        self.run_engine('--restore', 1)
        self.pair(self.old)

    def test_check_no_writes(self):
        self.assertIn('2 / 2', self.run_engine('--check'))
        self.assertFalse(self.vault.exists())
        self.pair(self.old)

    def test_missing(self):
        self.files[1].unlink()
        self.run_engine(code=1)
        self.assertEqual(self.files[0].read_bytes(), self.old[0])
        self.assertFalse(self.files[1].exists())

    def test_link(self):
        self.files[1].unlink()
        self.files[1].symlink_to(self.other[0])
        self.run_engine(code=1)
        self.assertTrue(self.files[1].is_symlink())

    def test_busy(self):
        result = self.run_engine(code=1, change=('/usr/bin/false -t', '/usr/bin/true -t'))
        self.assertIn('仍被占用', result)
        self.pair(self.old)

    def test_locked(self):
        self.vault.mkdir(parents=True, mode=0o700)
        lock = self.vault / '.working'
        lock.mkdir()
        self.run_engine(code=1)
        self.assertTrue(lock.exists())
        self.pair(self.old)

    def test_backup_failure(self):
        result = self.run_engine(code=1, change=('/bin/cp -p', '/usr/bin/false'))
        self.assertIn('备份未通过校验', result)
        self.pair(self.old)

    def test_relaunch(self):
        result = self.run_engine(code=1, change=('ensure_idle\nchanging=1', 'is_running() { return 0; }\nensure_idle\nchanging=1'))
        self.assertIn('备份已通过', result)
        self.assertIn('完全退出后再运行', result)
        self.pair(self.old)

    def test_rollback(self):
        result = self.run_engine(code=1, change=('  move_new "$cfg/$name" "$batch/original/$name"', '  [[ $name != global_config.crc ]] && move_new "$cfg/$name" "$batch/original/$name"'))
        self.assertIn('尝试放回', result)
        self.pair(self.old)
        self.assertFalse((self.vault / '.working').exists())

    def test_restore_rollback(self):
        self.run_engine()
        self.run_engine('--restore', 1, ('    move_new "$batch/staged-$name"', '    [[ $name != global_config.crc ]] && move_new "$batch/staged-$name"'))
        self.pair([b'fresh\n'] * 2)
        self.run_engine('--restore')
        self.pair(self.old)

    def test_corrupt_backup(self):
        self.run_engine()
        (next(self.vault.glob('repair-*')) / 'copy' / PAIR[1]).write_bytes(b'bad')
        self.run_engine('--restore', 1)
        self.pair([b'fresh\n'] * 2)

    def test_restore_without_regeneration(self):
        self.run_engine(code=3, change=('print fresh > "$cfg/$item"', ':'))
        self.run_engine('--restore')
        self.pair(self.old)

    def test_wait_timeout(self):
        result = self.run_engine(code=1, change=('/usr/bin/false -x', '/usr/bin/true -x'))
        self.assertIn('90 秒', result)
        self.pair(self.old)

    def test_multiple_repairs(self):
        self.run_engine()
        second = [b'second', b'second-crc']
        self.write(second)
        self.run_engine(change=('/bin/date +%Y%m%d-%H%M%S', 'print 29990101-010101'))
        self.run_engine('--restore')
        self.pair(second)
        self.run_engine('--restore')
        self.pair(self.old)


if __name__ == '__main__':
    unittest.main()
