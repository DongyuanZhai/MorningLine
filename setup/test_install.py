"""Smoke-test the locally built apps with a temporary home, never the live installation."""
import plistlib
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from install import install, SITE_FILES

with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    install(root)
    dest = root / 'Library/Application Support/MorningLine'
    assert not list((dest / 'data').iterdir())
    assert {p.name for p in (dest / 'site').iterdir()} == set(SITE_FILES)
    scheduler = root / 'Applications/晨线更新.app/Contents/Library/LaunchAgents/local.morningline.digest.plist'
    intervals = plistlib.loads(scheduler.read_bytes())['StartCalendarInterval']
    assert intervals[0] == {'Hour': 8, 'Minute': 15}
    sentinel = dest / 'data/reading.json'
    sentinel.write_bytes(b'{}')
    try:
        install(root)
    except SystemExit as refused:
        assert 'preserved' in str(refused)
    else:
        raise AssertionError('Installer replaced an existing application')
    assert sentinel.read_bytes() == b'{}'
    print('PASS: fresh installation, no enabled key, schedule, refusal to overwrite')
