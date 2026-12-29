"""Offline release, localization, and conflict regression tests."""
from pathlib import Path
import subprocess
import tempfile
import zipfile
import shutil
import json
import build
import sync


def run():
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        build.DIST = root/'dist'
        sync.ROOT = root
        source = root/'source'
        name = 'WarlockToolsForever'
        folder = source/name
        shutil.copytree(build.BASE/name,folder)
        toc = folder/(name+'.toc')
        toc.write_text(toc.read_text().replace('1.21.1','1.22.0'))
        path = folder/'Options.lua'
        sample = '\nlocal function Example(row) row:SetText("Show the absorb amount") row:SetText("New sample label") row:RegisterEvent("PLAYER_LOGIN") end\n'
        path.write_text(path.read_text()+sample)
        sync.sync(source)
        archive = build.DIST/'candidate.zip'
        original = archive.read_bytes()
        with zipfile.ZipFile(archive) as z:
            assert '1.22.0-fork.1' in z.read(name+'/'+toc.name).decode()
            assert 'row:RegisterEvent("PLAYER_LOGIN")' in z.read(name+'/Options.lua').decode()
            assert '显示剩余吸收量' in z.read('DyresShieldsUp/Options.lua').decode()
        report = json.loads((build.DIST/'candidate.json').read_text())
        assert 'New sample label' in report[name]['review']
        path.write_text('local incompatible = true\n')
        try:
            sync.sync(source)
        except subprocess.CalledProcessError as error:
            assert error.cmd[:2]==['git','apply']
            assert archive.read_bytes()==original
        else:
            raise AssertionError('Conflict did not stop the build')
        print('Simulated upgrade and conflict protection OK')


if __name__=='__main__':
    run()
