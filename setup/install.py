#!/usr/bin/python3
"""Install a fresh, local-only copy. No model, network or Keychain calls."""
import os
import plistlib
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SITE_FILES = ('ai.py', 'app.js', 'briefing.py', 'collect.py', 'dawn.svg',
              'index.html', 'style.css', 'update.py')
BUNDLES = {'晨线.app': 'local.MorningLine.Reader',
           '晨线设置.app': 'local.MorningLine.settings',
           '晨线更新.app': 'local.morningline.scheduler'}


def verify(bundle):
    info = plistlib.loads((bundle / 'Contents/Info.plist').read_bytes())
    if bundle.is_symlink() or info.get('CFBundleIdentifier') != BUNDLES[bundle.name]:
        raise ValueError('Unexpected bundle ' + bundle.name)
    subprocess.run(['/usr/bin/codesign', '--verify', '--strict', str(bundle)], check=True)


def install(user_home):
    support = user_home / 'Library/Application Support/MorningLine'
    applications = user_home / 'Applications'
    targets = [support, applications / '晨线.app', applications / '晨线更新.app']
    for target in targets:
        if os.path.lexists(target):
            raise SystemExit('Existing installation preserved. Already present: ' + target.name)
    for name in BUNDLES:
        verify(ROOT / '.cache' / name)
    support.parent.mkdir(parents=True, exist_ok=True)
    applications.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=user_home) as tmp:
        stage = Path(tmp)
        base = stage / support.name
        (base / 'data').mkdir(mode=0o700, parents=True)
        (base / 'site').mkdir()
        for name in SITE_FILES:
            shutil.copy2(ROOT / 'site' / name, base / 'site' / name)
        for name in BUNDLES:
            copy = (base if name == '晨线设置.app' else stage) / name
            shutil.copytree(ROOT / '.cache' / name, copy)
            verify(copy)
        moved = []
        try:
            for target in targets:
                if os.path.lexists(target):
                    raise FileExistsError(target.name)
                (stage / target.name).rename(target)
                moved.append(target)
        except Exception:
            for target in reversed(moved):
                target.rename(stage / target.name)
            raise


if __name__ == '__main__':
    os.umask(0o077)
    install(Path.home())
    print('Installed MorningLine. AI analysis and scheduling are off by default.')
