"""Build a scoped review queue from opposed written duties across the atlas.

This lexical pass deliberately keeps its assumptions separate from the
hand-checked comparisons. Conditions and legal cross-references may change
the analysis. Do not treat the output as a list of legal contradictions.
"""
import json, subprocess, hashlib
from collections import Counter,defaultdict
from pathlib import Path
import re
from import_crs import ROOT, write_json

DATA = ROOT/'web/data'

def read(path):
    return json.loads((DATA/(path+'.json')).read_text())

def sources():
    for path in sorted((DATA/'crs').glob('[0-9]*.json')):
        key=path.stem
        for row in read('crs/'+key):
            yield 'C.R.S.' if key!='00' else 'Constitution', dict(**row,url=f'https://olls.info/crs/crs2026-title-{key}.pdf')
    for rule in read('ccr/index')['rules']:
        if rule['status']=='imported':
            yield 'CCR',{**rule,'text':read('ccr/rule/'+str(rule['id']))['text']}
    for title,key in [('Adopted rule orders','court-orders'),('Colorado Register','register'),
                      ('Southern Ute','southern-ute'),('Districts and utilities','district-rules')]:
        for row in read(key)['records']:
            if row.get('text'):yield title,row
    for row in read('session-text')['chapters']:yield '2026 session laws',row
    for k,items in read('local-text')['groups'].items():
        for row in items: yield 'Boulder County' if k=='boulder' else 'Boulder Valley',row
    inventory=read('coverage')
    for entry in inventory['local']:
        for row in read(entry['group']+'/'+entry['id'])['records']:yield entry['name'],row
    for group in ['community','decisions']:
        for entry in inventory[group]:
            for row in read(group+'/'+entry['id'])['records']:
                yield entry['name'],row
    for session in inventory['prior']:
        if session.get('textRecords'):
            for row in read('prior/'+session['id']):
                if row.get('text'):
                    yield session['name'] + ' session laws', {**row, 'url': row['pdf']}

# A fragment is keyed only on the named actor and full following verb phrase.
# Modal 'may' alone never implies a permission overriding another prohibition.
PATTERN=re.compile(r"\b(?:(?P<neg>no)|an?|the|any|each) (?P<actor>[a-z][a-z'-]*(?: [a-z][a-z'-]*){0,3}?) (?P<modal>shall not|must not|may not|shall|must|may) (?P<action>[a-z][^.;:!?]{6,225})(?=[.;:!?]|$)",re.ASCII)
GUARDS=re.compile(r'\b(?:if|unless|except|when|whenever|provided|before|after|until|subject to|notwithstanding|however|otherwise|upon|prior to|during)\b')
SKIP=re.compile(r'\b(?:or|and|that|such|which|who|for|in|is|this|it|its|the|any|of|shall|must|may|no|not|to|on)\b')

def field(s):
    return ' '.join(s.split())

def scan():
    if not (DATA/'ccr/index.json').exists():
        raise SystemExit("The full text archive is required. Use scripts/verify_checkpoint.py for the GitHub edition.")
    counts=defaultdict(Counter)
    buckets=defaultdict(list)
    rows=[]
    negative_lead=re.compile(r'\b(?:neither|nor|no|not|without)\b')
    with (ROOT/'sources/records.tsv').open('w') as lookup, (ROOT/'sources/clauses.tsv').open('w') as clauses:
        for serial,(authority,doc) in enumerate(sources()):
            summary=counts[authority]
            summary['records']+=1
            print(serial,field(authority),field(doc['citation']),field(doc.get('url','')),sep='\t',file=lookup)
            body=' '.join(doc['text'].lower().split())
            covered=False
            for m in PATTERN.finditer(body):
                actor=m['actor']
                modal=m['modal']
                if SKIP.search(actor) or (modal=='may' and not m['neg']): continue
                if m['neg'] and modal.endswith(' not'): continue
                prefix=body[max(0,m.start()-160):m.start()]
                if negative_lead.search(re.split('[.;:!?]',prefix)[-1]):continue
                action=m['action'].strip().strip(',')
                if not 2<=len(action.split())<=30 or action.startswith(('not ','be deemed','be construed')):continue
                if action.endswith((' that',' the following',', c',' for',' to',' in',' as',' of')):continue
                if GUARDS.search(action):continue
                effect='prohibits' if m['neg'] or modal.endswith(' not') else 'requires'
                covered=True
                summary[effect]+=1
                index=len(rows)
                print(serial,'no' if m['neg'] else modal,actor,action,file=clauses,sep='\t')
                rows.append((authority,doc['citation'],effect,serial,m.group(),doc.get('url'),doc['heading'],
                    prefix+m.group()+body[m.end():m.end()+170],actor,action))
                buckets[(actor,action)].append(index)
            if covered:summary['matched']+=1
    print('Extracted',len(rows),'fragments.',flush=True)
    subprocess.run(['lake','build','screen'],check=True,cwd=ROOT)
    result=subprocess.check_output([str(ROOT/'.lake/build/bin/screen')],text=True,cwd=ROOT)
    *lines, summary = result.splitlines()
    label, keys, demanded, failed = summary.split('\t')
    assert label == 'summary'
    witnesses=set(tuple(map(int,line.split())) for line in lines)
    expected={(i,j) for group in buckets.values() if len({rows[k][2] for k in group})>1 for j in group for i in group
              if i<j and rows[i][2]!=rows[j][2]}
    if witnesses != expected: raise ValueError("Lean and Python results differ")
    positive={r[8:] for r in rows if r[2]=='requires'}
    violations=[i for i,r in enumerate(rows) if r[2]=='prohibits' and r[8:] in positive]
    assert (len(buckets),len(positive),len(violations))==tuple(map(int,(keys,demanded,failed)))
    assert set(violations)=={i for pair in expected for i in pair if rows[i][2]=='prohibits'}
    same=sum(1 for i,j in expected if rows[i][3]==rows[j][3])
    groups=defaultdict(dict)
    for pair in sorted(witnesses):
        for i in pair:
            a,c,e,serial,s,url,heading,context,actor,action=rows[i]
            groups[actor,action][i]=dict(authority=a,citation=c,effect=e,record=serial,clause=s,
                url=url,heading=heading,context=context)
    # Keep the exact matched occurrences for replay without the full corpus.
    matched = {index for pair in witnesses for index in pair}
    table = (ROOT/'sources/clauses.tsv').read_bytes()
    sample = ROOT/'tests/fixtures/clauses.tsv'
    sample.parent.mkdir(parents=True, exist_ok=True)
    sample.write_bytes(b''.join(line for i,line in enumerate(table.splitlines(keepends=True)) if i in matched))
    (ROOT/'sources/clauses.sha256').write_text(hashlib.sha256(table).hexdigest()+'  sources/clauses.tsv\n')
    return dict(summary=counts,fragments=len(rows),pairs=len(witnesses),within=same,
        keys=len(buckets),demanded=len(positive),unmet=len(violations),
        groups=[dict(actor=actor,action=action,rows=list(values.values())) for (actor,action),values in groups.items()])

if __name__=='__main__':
    data=scan()
    write_json(DATA/'screen.json',data)
    print(sum(x['records'] for x in data['summary'].values()),'records',len(data['groups']),'opposed wording groups')
