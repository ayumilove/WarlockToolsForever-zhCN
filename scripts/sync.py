"""Fetch official release ZIPs or stage an existing CurseForge directory."""
import argparse
import hashlib
import io
import json
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path
from build import BASE, NAMES, ROOT, build, manifest, save, version


def fetch(url):
    return subprocess.check_output(['curl','-fsSL','--max-time','90','--retry','1',
                                    '--proto','=https','--max-filesize','67108864',url])


def number(text):
    return tuple(map(int,text.split('.')))


def release(name):
    url = f'https://api.github.com/repos/Dyres-Addons/{name}/releases/latest'
    item = json.loads(fetch(url))
    tag = item['tag_name'].lstrip('v')
    if not re.fullmatch(r'\d+\.\d+\.\d+',tag):
        raise ValueError(tag)
    print(name,version(BASE/name),'->',tag,flush=True)
    return tag,item['assets']


def unpack(name,asset,dest):
    url = asset['browser_download_url']
    if not url.startswith(f'https://github.com/Dyres-Addons/{name}/releases/download/'):
        raise ValueError(url)
    data = fetch(url)
    if asset.get('digest') and asset['digest']!='sha256:'+hashlib.sha256(data).hexdigest():
        raise ValueError('Archive checksum mismatch')
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        if sum(i.file_size for i in z.infolist())>128*1024**2:
            raise ValueError('Oversize archive')
        for item in z.infolist():
            path = Path(item.filename)
            if not path.parts or path.parts[0]!=name or '..' in path.parts or chr(92) in item.filename:
                raise ValueError(item.filename)
            if not item.is_dir():
                target = dest/path
                target.parent.mkdir(parents=True,exist_ok=True)
                with target.open('xb') as out:
                    out.write(z.read(item))


def sync(local=None, check=False):
    cache = ROOT/'.cache'
    cache.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=cache) as tmp:
        dest = Path(tmp)
        for name in NAMES:
            old = version(BASE/name)
            if local:
                folder = local/name
                tag = version(folder) if folder.exists() else old
                print(name,old,'->',tag)
            else:
                tag,assets = release(name)
            if check: continue
            if number(tag)<=number(old):
                shutil.copytree(BASE/name,dest/name)
            elif local:
                if any(p.is_symlink() for p in folder.rglob('*')) or folder.is_symlink():
                    raise ValueError('Links are not supported')
                shutil.copytree(folder,dest/name)
            else:
                choices = [a for a in assets if a['name'].startswith(name+'-') and a['name'].endswith('.zip')]
                if len(choices)!=1: raise ValueError(f'{name}: ambiguous release ZIP')
                unpack(name,choices[0],dest)
            if version(dest/name)!=max(old,tag,key=number):
                raise ValueError('Unexpected TOC version')
        if check: return
        info = manifest(dest)
        key = hashlib.sha256(json.dumps(info,sort_keys=True).encode()).hexdigest()[:16]
        snapshot = cache/key
        if not snapshot.exists(): dest.rename(snapshot)
        if manifest(snapshot)!=info: raise ValueError('Cache changed')
        print('Snapshot:',snapshot,flush=True)
        build(snapshot)
        save(ROOT/'dist/candidate.lock.json',info)


if __name__=='__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--local',type=Path,help='Directory containing clean upstream AddOns')
    cli.add_argument('--check',action='store_true')
    args = cli.parse_args()
    sync(args.local,args.check)
