"""Build a versioned distribution from the reviewed snapshot, without WoW."""
import hashlib
import json
import re
import tempfile
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

root = Path(__file__).absolute().parents[1]
out = root/'WhatsThisFor'
RUNTIME = (
    'Bindings.xml','Core.lua','Tooltips.lua','WhatsThisFor.toc','Data/ItemIndex.lua',
    'Data/ForeverDBProvider.lua','LICENSE.txt')
def pack(path, entries):
    with ZipFile(path,'w') as z:
        for name,content in sorted(entries.items()):
            z.writestr(ZipInfo(name),content,compress_type=ZIP_DEFLATED)
    with ZipFile(path) as z:
        if z.testzip() or set(z.namelist())!=set(entries): raise ValueError('Invalid ZIP')

SOURCE = ['README.md','CHANGELOG.md','CONTRIBUTING.md','.gitignore','.gitattributes',
                 'tools/import_db.py','tools/release.py','tools/reviewed.json','tests/run.lua','tests/bench.lua','tests/test_import.py']

def main():
    files = {n:(out/n).read_bytes() for n in (*RUNTIME,'ForeverDB-LICENSE.txt',
             'NOTICE.txt','COPYING.txt','Data/Snapshot.lua')}
    report = json.loads((root/'data-report.json').read_text())
    pins = json.loads((root/'tools/reviewed.json').read_text())
    if report['inputs'] != pins:
        raise ValueError('Snapshot and reviewed inputs disagree')
    expected = {'Data/Snapshot.lua':report['snapshotSHA256'],
                'ForeverDB-LICENSE.txt':pins['LICENSE.txt'],
                'COPYING.txt':pins['COPYING.txt'],'NOTICE.txt':pins['NOTICE.txt']}
    for name, digest in expected.items():
        if hashlib.sha256(files[name]).hexdigest()!=digest:
            raise ValueError('Changed file: '+name)
    toc = files['WhatsThisFor.toc'].decode()
    match = re.search(r'^## Version: ([0-9]+[.][0-9]+[.][0-9]+)\s*$',toc,re.M)
    if not match:
        raise ValueError('Expected a three-part version in the TOC')
    version = match[1]
    for line in toc.splitlines():
        if line.endswith('.lua') and line.replace(chr(92),'/') not in files:
            raise ValueError('Missing addon file: '+line)
    if not (root/'README.md').read_text('utf8').startswith('# WhatsThisFor (WTF)'):
        raise ValueError('Check the project README')
    if ('## '+version+' ') not in (root/'CHANGELOG.md').read_text('utf8'):
        raise ValueError('Missing changelog for '+version)
    package = {'WhatsThisFor/'+k:v for k,v in files.items()}
    source = {**package,**{n:(root/n).read_bytes() for n in [*SOURCE,'data-report.json']}}
    target = root/'dist'/version
    target.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target) as tmp:
        checksums = []
        for suffix,entries in [('',package),('-source',source)]:
            name = 'WhatsThisFor-'+version+suffix+'.zip'
            path = Path(tmp)/name
            pack(path,entries)
            checksums.append(hashlib.sha256(path.read_bytes()).hexdigest()+'  '+name)
        (Path(tmp)/'SHA256SUMS.txt').write_text(chr(10).join(checksums)+chr(10),encoding='ascii')
        for path in Path(tmp).iterdir():
            path.replace(target/path.name)
    print('Prepared',target)

if __name__=='__main__':
    main()
