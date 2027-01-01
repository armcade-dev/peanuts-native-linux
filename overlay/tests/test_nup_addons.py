"""scripts/pack_dump.py nup_scan: the add-ons of a .nup in .nup files of their own beside it (patches/), which the pack names and AppRun links"""
import pathlib
import sys
import tempfile
import types
import unittest
from unittest import mock

REPO = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / 'packer')); sys.path.insert(0, str(REPO / 'scripts'))
import pack_dump   # noqa: E402

nup = pack_dump.nup
APP = 0x0100152000022000


class Inside(pathlib.PurePosixPath):   # a path inside a .nup: every file asked for is there
    def is_file(self): return True


def package(kind, tid, version=0, selector='base'):
    return types.SimpleNamespace(kind=kind, title_id=tid, version=version, selector=selector, program=0, exefs=1, romfs=1)


class AddOnsBeside(unittest.TestCase):
    def scan(self, game, files):
        with tempfile.TemporaryDirectory() as t:
            for name in files: pathlib.Path(t, name).touch()

            def open_nup(p):
                packages = files[pathlib.Path(p).name]
                if packages is None: raise nup.Error('not a NUP file')
                return types.SimpleNamespace(path=str(p), packages=packages)
            with mock.patch.object(nup, 'open_nup', open_nup), mock.patch.object(pack_dump, 'program_id', return_value=APP), mock.patch.object(pack_dump.romfs, 'Path', Inside):
                app, versions, dlc = pack_dump.nup_scan(pathlib.Path(t, game))
        return sorted(versions), {k: pathlib.PurePosixPath(v).relative_to(t).as_posix() for k, v in dlc.items()}

    def test_a_nup_of_its_own(self):
        add_on = package(nup.ADDON, APP + 0x1001, selector='addon/0100152000023001')
        files = {'Game.nup': [package(nup.BASE, APP), package(nup.UPDATE, APP, 7, 'update/7')], 'Game DLC.nup': [add_on], 'Broken.nup': None,
                 'Other DLC.nup': [package(nup.ADDON, 0x0100AAAA00001001, selector='addon/0100AAAA00001001')],
                 'Game v9.nup': [package(nup.UPDATE, APP, 9, 'update/9')]}   # (the version stays the chosen file's)
        self.assertEqual(self.scan('Game.nup', files), ([7], {APP + 0x1001: 'Game DLC.nup:addon/0100152000023001/romfs'}))

    def test_the_games_own_first(self):
        add_on = package(nup.ADDON, APP + 0x1001, selector='addon/0100152000023001')
        files = {'Game.nup': [package(nup.BASE, APP), add_on], 'Game DLC.nup': [add_on]}
        self.assertEqual(self.scan('Game.nup', files)[1], {APP + 0x1001: 'Game.nup:addon/0100152000023001/romfs'})


if __name__ == '__main__':
    unittest.main()
