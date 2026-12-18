"""Exercise successful and rejected builds in a disposable workspace."""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

root = Path(__file__).absolute().parents[1]
source = Path(sys.argv[1] if len(sys.argv)>1 else r'C:\Games\World of Warcraft\_forever_\Interface\AddOns\ForeverDB')
with TemporaryDirectory(dir=root) as folder:
    base = Path(folder)
    for name in ['WhatsThisFor','tools','tests']:
        shutil.copytree(root/name,base/name)
    for name in ['README.md','CHANGELOG.md','CONTRIBUTING.md','.gitignore','.gitattributes']:
        shutil.copyfile(root/name,base/name)
    db = base/'upstream'
    pins = base/'tools/reviewed.json'
    reviewed = json.loads(pins.read_text())
    for name in [*reviewed,'ForeverDB.toc']:
        (db/name).parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(source/name,db/name)

    def run(*args, reject=False):
        r = subprocess.run([sys.executable,'tools/import_db.py',str(db),*args],
                           cwd=base,capture_output=True,text=True)
        assert (r.returncode!=0)==reject, (r.stdout,r.stderr)
        return r.stdout+r.stderr

    def artifacts():
        return {p:(base/p).read_bytes() for p in ['WhatsThisFor.zip','WhatsThisFor-source.zip',
                'WhatsThisFor/Data/Snapshot.lua','data-report.json']}

    (base/'WhatsThisFor/Unrelated.lua').write_text('not part of release')
    run('--check')
    assert not (base/'WhatsThisFor.zip').exists()
    run()
    expected = artifacts()
    run()
    assert artifacts()==expected
    with ZipFile(base/'WhatsThisFor.zip') as z:
        assert z.testzip() is None
        assert 'WhatsThisFor/Unrelated.lua' not in z.namelist()
        assert z.read('WhatsThisFor/ForeverDB-LICENSE.txt')==(db/'LICENSE.txt').read_bytes()
        lua = z.read('WhatsThisFor/Data/Snapshot.lua')
        for name in reviewed:
            if name.endswith('.lua'):
                head = (db/name).read_text(encoding='utf-8-sig').split('local _, ns = ...')[0]
                assert head.strip().encode() in lua
        assert b'-- Modified by WhatsThisFor' in lua
    for name in reviewed:
        file = db/name
        original = file.read_bytes()
        file.write_bytes(original+b'\n')
        assert 'Review required' in run(reject=True)
        assert artifacts()==expected
        file.write_bytes(original)
    name = 'Data/Recipes.lua'
    file = db/name
    file.write_bytes(file.read_bytes().replace(b'ns.recipes =',b'ns.invalid ='))
    reviewed[name] = hashlib.sha256(file.read_bytes()).hexdigest()
    pins.write_text(json.dumps(reviewed))
    run(reject=True)
    assert artifacts()==expected
    print('OK - repeatable package, notices, allowlist, 7 changed inputs, invalid format, previous release intact')
