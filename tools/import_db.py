"""Build a private snapshot from the installed ForeverDB.net data, without running its Lua."""
from pathlib import Path
import re, json, argparse, hashlib, tempfile
from datetime import date
from release import RUNTIME, SOURCE, pack

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source",nargs="?",type=Path,default=Path(r"C:\Games\World of Warcraft\_forever_\Interface\AddOns\ForeverDB"))
parser.add_argument("--check",action="store_true",help="Compare without changing files")
parser.add_argument("--date",type=date.fromisoformat,default=date.today())
args = parser.parse_args()
src = args.source
root = Path(__file__).absolute().parents[1]
out = root / 'WhatsThisFor'
approved = json.loads((root/'tools/reviewed.json').read_text())
inputs = {name:(src/name).read_bytes() for name in approved}
digest = lambda data: hashlib.sha256(data).hexdigest()
changed = [n for n in inputs if digest(inputs[n]) != approved[n]]
for name in changed:
    print('Review required:',name,digest(inputs[name]))
if any(n.endswith('.txt') for n in changed):
    raise SystemExit("License or notices changed. Review before importing.")
if changed and not args.check:
    raise SystemExit("Unreviewed data. Use --check to preview.")
toc = (src/'ForeverDB.toc').read_text(encoding='utf-8-sig')
if not re.search(r'^## X-Curse-Project-ID: 1725334\s*$',toc,re.M):
    raise ValueError("Expected the ForeverDB.net addon")
def read(name):
    return inputs['Data/'+name+'.lua'].decode('utf-8-sig').replace('\r\n','\n')

def rows(file, key):
    block = read(file).split('ns.'+key+' = {',1)[1].split('\n}',1)[0]
    matches = re.findall(r'^\s*\[(\d+)\]="(.*)",?\s*$',block,re.M)
    if not matches or len(matches) != len(block.strip().splitlines()) or len(set(k for k,v in matches)) != len(matches):
        raise ValueError(key)
    return {int(k): v.split('|')+['']*16 for k,v in matches}

def quote(s):
    return json.dumps(s.replace(r'\"','"'),ensure_ascii=False)

raw = read('Recipes')
skills = dict(Alchemy=171, Blacksmithing=164, Enchanting=333, Engineering=202,
              Leatherworking=165, Tailoring=197, Mining=186, Cooking=185,
              Herbalism=182, Skinning=393, Fishing=356, **{'First Aid':129})
recipes = {}
materials = {}
line = raw.split('ns.recipes = {')[1].splitlines()[0]
parts = re.split(r'(?:\["([^"]+)"\]|(\w+))=\{\{',line)
for i in range(1,len(parts),3):
    skill = skills[parts[i] or parts[i+1]]
    for row in parts[i+2].split('},{'):
        m = re.match(r'(\d+),"((?:\\.|[^"\\])*)",(\d+),[^,]*,[^,]*,[^,]*,(\d+),[^,]*,"([^"]*)"',row)
        if not m: raise ValueError(row[:120])
        spell,name,level,product,reagents = m.groups()
        if not reagents: continue
        reags = {}
        for pair in reagents.split(','):
            k,v = map(int,pair.split(':'))
            if min(k,v)<=0: raise ValueError('Invalid reagent')
            reags[k] = reags.get(k,0)+v
        materials[int(spell)] = tuple(reags)
        fields = ','.join('[%d]=%d'%kv for kv in reags.items())
        recipes[int(spell)] = '{s=%d,l=%d,m=%s,name=%s,re={%s}}'%(skill,int(level),int(product) or 'nil',quote(name),fields)

classic = rows('QuestClassic','qcQuests')
forever = rows('QuestForever','qfQuests')
community = rows('QuestQuestie','qqQuests')
npc_names = rows('QuestForever','qfNpcNames')
npc_spots = rows('QuestForever','qfNpcSpots')
classic_npcs = rows('QuestClassic','qcNpc')
community_npcs = rows('QuestQuestie','qqNpc')

def contacts(refs):
    result = []
    for npc in dict.fromkeys(map(int,re.findall(r'n(\d+)',refs))):
        old = classic_npcs.get(npc,['',''])
        extra = community_npcs.get(npc,['',''])
        name = npc_names.get(npc,[''])[0] or extra[0] or old[0]
        if not name: continue
        spots = npc_spots.get(npc,[''])[0] or extra[1] or old[1]
        # Each packed spot is map * 1,000,000 + x * 10,000 + y * 10.
        maps = sorted({int(s,36)//1000000 for s in spots.split() if s.isalnum()})
        result.append('{'+quote(name)+',maps={'+','.join(map(str,maps))+'}}')
    return '{'+','.join(result)+'}'

quests, qx, flags = {}, {}, {}
objectives_by_quest = {}
for q in sorted(set(classic)|set(community)):
    c = classic.get(q,['']*16)
    a = community.get(q,['']*16)
    use_alt = a[6] and ('o' in a[9] or not c[11])
    objectives = a[6] if use_alt else c[11]
    items = {int(k):int(v) for k,v in re.findall(r'(?:^|;)i(\d+):(\d+)',objectives)}
    if len(items)!=len(re.findall(r'i\d+:\d+',objectives)) or any(k<=0 or v<=0 for k,v in items.items()): raise ValueError(f'Invalid objectives in {q}')
    if not items: continue
    objectives_by_quest[q] = tuple(items)
    title = forever.get(q,[''])[0] or c[0] or a[0] or f'Quest #{q}'
    f = forever.get(q,['']*16)
    start = f[4] or (a[4] if 's' in a[9] and a[4] else c[9] or a[4])
    end = f[5] or (a[5] if 'e' in a[9] and a[5] else c[10] or a[5])
    info = [quote(title)]
    level = f[1] or c[1] or a[1]
    if level.isdigit() and int(level)>0: info.append('level='+str(int(level)))
    giver, receiver = contacts(start), contacts(end)
    if giver!='{}': info.append('giver='+giver)
    if receiver!='{}':
        info.append('same=true' if receiver==giver else 'receiver='+receiver)
    quests[q] = '{'+','.join(info)+'}'
    counts = '' if use_alt else ',counts={'+','.join('[%d]=%d'%kv for kv in items.items() if kv[1]>0)+'}'
    qx[q] = '{[10]={'+','.join(map(str,items))+'}'+counts+'}'
    if 'p' in c[13]: flags[q] = '"p"'

names = {k:v[0] for k,v in rows('QuestForever','qfItems').items()}
names.update({int(k):v for k,v in re.findall(r'\[(\d+)\]="((?:\\.|[^"\\])*)"',raw.split('ns.names = ')[1].splitlines()[0])})
items = {k:'{'+quote(v)+'}' for k,v in names.items()}
if not (recipes and qx and items): raise ValueError('Incomplete snapshot')
version = re.search(r'^## Version: ([\w.]+)',toc,re.M)[1]
headers = []
for name in ('Recipes','QuestClassic','QuestForever','QuestQuestie'):
    head = read(name).split('local _, ns = ...',1)[0].strip().splitlines()
    if not head or not head[0].startswith('-- Data: ForeverDB.net (https://foreverdb.net)') or not all(h.startswith('--') for h in head):
        raise ValueError('Review header: '+name)
    headers.extend(['-- Original notices from Data/'+name+'.lua',*head])
lines = [*headers,
         '-- Modified by WhatsThisFor contributors on '+args.date.isoformat()+' from ForeverDB.net '+version,
         '-- Selected and merged recipes, names, objectives and NPC maps. Other fields omitted.',
         '-- Data from ForeverDB.net (https://foreverdb.net)',
         '-- GPLv3 with attribution for ForeverDB.net material. Original LICENSE.txt is ForeverDB-LICENSE.txt.',
         '-- See COPYING.txt and NOTICE.txt. No warranty.',
         'local _, addon = ...','local db = {}','addon.snapshot = db','db.version = '+quote(version)]
# Positive references are recipe spells, negative references are quest IDs.
uses = {}
for mapping,sign in [(materials,1),(objectives_by_quest,-1)]:
    for key,ids in mapping.items():
        if key <= 0: raise ValueError('Invalid source ID')
        for item in ids:
            uses.setdefault(item,[]).append(sign*key)
reverse = {k:'{'+','.join(map(str,v))+'}' for k,v in sorted(uses.items())}
lines.append('db.stats = {total=%d,recipes=%d,quests=%d}' % (
    len(uses),sum(map(len,materials.values())),sum(map(len,objectives_by_quest.values()))))
order = sorted(names,key=lambda i:(names[i].lower(),i))
lines.append('db.nameOrder = {'+','.join(map(str,order))+'}')
for key,table in [('item',items),('recipe',recipes),('quest',quests),('qx',qx),('qflag',flags),('uses',reverse)]:
    lines.append('db.'+key+' = {}')
    lines.extend('db.%s[%d] = %s'%(key,k,v) for k,v in table.items())
snapshot = ('\n'.join(lines)+'\n').encode()
def metrics(data):
    text = data.decode('utf8')
    names = set(re.findall(r'^db.item\[(\d+)\]',text,re.M))
    reagents = [i for row in re.findall(r'^db.recipe.*?re=\{(.*?)\}',text,re.M) for i in re.findall(r'\[(\d+)\]=',row)]
    targets = [i for row in re.findall(r'^db.qx.*?\[10\]=\{(.*?)\}',text,re.M) for i in row.split(',')]
    used = set(reagents+targets)
    return dict(recipes=text.count('\ndb.recipe['), quests=text.count('\ndb.quest['),
                items=len(used), recipeUses=len(reagents), questUses=len(targets),
                missingNames=len(used-names), knownQuestCounts=text.count(',counts={'))
path = out/'Data/Snapshot.lua'
previous = metrics(path.read_bytes()) if path.exists() else {}
current = metrics(snapshot)
for k,v in current.items():
    print(f'{k}: {previous.get(k,"-")} -> {v} ({v-previous.get(k,v):+d})')
if not all(current[k] for k in ('recipes','quests','items','recipeUses','questUses')):
    raise ValueError('Empty index')
if changed: raise SystemExit('Preview only. Review input changes before updating tools/reviewed.json.')
if args.check: raise SystemExit(0)

files = {name:(out/name).read_bytes() for name in RUNTIME}
files.update({'ForeverDB-LICENSE.txt':inputs['LICENSE.txt'],'NOTICE.txt':inputs['NOTICE.txt'],
              'COPYING.txt':inputs['COPYING.txt'],'Data/Snapshot.lua':snapshot})
for line in files['WhatsThisFor.toc'].decode().splitlines():
    if line.endswith('.lua') and line.replace('\\','/') not in files:
        raise ValueError('Missing addon file '+line)
report = dict(version=version, modified=args.date.isoformat(), inputs=approved,
              snapshotSHA256=digest(snapshot), metrics=current,
              foreverWithoutStructuredRecord=len(set(forever)-set(classic)-set(community)))
with tempfile.TemporaryDirectory(dir=root) as temp:
    stage = Path(temp)
    package = {'WhatsThisFor/'+k:v for k,v in files.items()}
    pack(stage/'WhatsThisFor.zip',package)
    manifest = (json.dumps(report,indent=2)+'\n').encode()
    sources = {**package,'data-report.json':manifest}
    for name in SOURCE:
        sources[name]=(root/name).read_bytes()
    pack(stage/'WhatsThisFor-source.zip',sources)
    updates = {out/k:v for k,v in files.items() if k in ('ForeverDB-LICENSE.txt','COPYING.txt','NOTICE.txt','Data/Snapshot.lua')}
    updates[root/'data-report.json']=manifest
    for target, data in updates.items():
        (stage/target.name).write_bytes(data)
    targets = [*updates,root/'WhatsThisFor-source.zip',root/'WhatsThisFor.zip']
    old = {p:p.read_bytes() if p.exists() else None for p in targets}
    replaced = []
    try:
        for target in targets:
            (stage/target.name).replace(target)
            replaced.append(target)
    except OSError:
        for target in reversed(replaced):
            if old[target] is None: target.unlink()
            else: target.write_bytes(old[target])
        raise
