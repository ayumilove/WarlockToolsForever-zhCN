"""Build in isolation. A failed build never replaces an existing archive."""
import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path
from lupa.lua51 import LuaRuntime
from catalog import ROOT, translate, save

BASE = ROOT/'upstream'
NAMES = sorted(p.name for p in BASE.iterdir() if p.is_dir())
DIST = ROOT/'dist'


def version(folder):
    toc = (folder/(folder.name+'.toc')).read_text()
    return re.search(r'(?m)^## Version: (\d+\.\d+\.\d+)$',toc)[1]


def manifest(root):
    return {name:dict(version=version(root/name), files={
        str(f.relative_to(root/name)):hashlib.sha256(f.read_bytes()).hexdigest()
        for f in sorted((root/name).rglob('*')) if f.is_file()}) for name in NAMES}


def validate(folder):
    lua = LuaRuntime()
    for path in folder.rglob('*.lua'):
        lua.compile(path.read_bytes(), name=str(path))
    toc = (folder/(folder.name+'.toc')).read_text().splitlines()
    for line in toc:
        if line and not line.startswith('#') and not (folder/line.replace('\\','/')).is_file():
            raise ValueError(f'{folder.name}: missing {line}')
    if (folder/'Locales.lua').exists() and toc.index('Locales.lua')>toc.index('Core.lua'):
        raise ValueError('Locale loaded too late')


def build(source, test=False):
    if manifest(BASE)!=json.loads((ROOT/'upstream.lock.json').read_text()):
        raise ValueError('Baseline changed. Check upstream.lock.json.')
    DIST.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        work = tmp/'package'
        report = {}
        for name in NAMES:
            folder = work/name
            shutil.copytree(source/name,folder)
            old,new = version(BASE/name),version(folder)
            patch = ROOT/'patches'/(name+'.patch')
            if patch.exists():
                diff = patch.read_bytes().replace(b'a/upstream/',b'a/')
                for prefix in (b' ## Version: ', b'Fork: '):
                    diff = diff.replace(prefix+old.encode(),prefix+new.encode())
                subprocess.run(['git','apply','--no-index','--whitespace=nowarn','-'],input=diff,cwd=work,check=True)
            pending = translate(folder)
            validate(folder)
            report[name] = dict(previous=old,version=new,review=pending)
            print(name,old,'->',new,'review:',len(pending))
        shutil.copytree(ROOT/'ForeverCastCN',work/'ForeverCastCN')
        validate(work/'ForeverCastCN')
        if test:
            for script,cwd in [('test_merge.py',work),('test_plates.py',work),('test_cast.py',work/'ForeverCastCN'),('test_display.py',work/'ForeverCastCN')]:
                subprocess.run([sys.executable,ROOT/script],cwd=cwd,check=True)
        save(tmp/'review.json',report)
        with zipfile.ZipFile(tmp/'build.zip','w',zipfile.ZIP_DEFLATED) as z:
            for path in sorted(work.rglob('*')):
                if path.is_file():
                    info = zipfile.ZipInfo(path.relative_to(work).as_posix())
                    info.compress_type = zipfile.ZIP_DEFLATED
                    info.external_attr = 0o100644 << 16
                    z.writestr(info,path.read_bytes())
        label = 'baseline' if source==BASE else 'candidate'
        (tmp/'review.json').replace(DIST/(label+'.json'))
        (tmp/'build.zip').replace(DIST/(label+'.zip'))


if __name__=='__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--source',type=Path,default=BASE)
    opts = cli.parse_args()
    source = opts.source.resolve()
    build(source, test=source==BASE)
