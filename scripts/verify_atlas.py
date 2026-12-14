"""Reconcile the Lean modules, exports, extracted fragments and UI source records."""
from collections import Counter
from pathlib import Path
import hashlib
import json
import re
import subprocess
from screen import sources, ROOT, DATA, read

LOW = re.compile('[\\x00-\\x08\\x0b\\x0c\\x0e-\\x1f]')

def digest(parts):
    return hashlib.sha256(b'\0'.join(LOW.sub(' ',x).encode() for x in parts)).digest()

def verify():
    for source,target in [('Export','findings'),('ExportHOA','hoa-checks')]:
        actual=subprocess.check_output(['lake','env','lean','--run',f'formal/{source}.lean'],cwd=ROOT)
        assert actual==(DATA/f'{target}.json').read_bytes(),target+' stale'
    seen=Counter()
    modules=sorted((ROOT/'ColoradoLaw/Published').glob('*.lean'))
    for module in modules:
        if module.stem in ['ClauseCorpus','PriorSessions']:continue
        for line in module.open():
            if not line.startswith('  ⟨'):continue
            fields=json.loads('['+line.strip().rstrip(',')[1:-1]+']')
            assert len(fields)==3
            seen[digest(fields)]+=1
    reviewed=read('screen')
    summary=reviewed['summary']
    missing=[]
    count=0
    with (ROOT/'sources/records.tsv').open() as references:
        for serial,(authority,row) in enumerate(sources()):
            count+=1
            expected='\t'.join([str(serial)]+[' '.join(field.split()) for field in [authority,row['citation'],row.get('url','')]])
            assert references.readline().rstrip('\n')==expected,serial
            text=row['text']
            step=50000 if authority=='CCR' else max(1,len(text))
            for start in range(0,max(1,len(text)),step):
                cite=row['citation']
                if len(text)>step: cite+=f' · text part {start//step+1}'
                signature=digest((cite,row['heading'],text[start:start+step]))
                if seen[signature]<1:missing.append((authority,cite))
                seen[signature]-=1
        assert not references.readline()
    assert count==sum(item['records'] for item in summary.values())
    assert not missing and not +seen,(len(missing),missing[:6],sum((+seen).values()))
    checks=read('hoa-checks')
    assert all(len(x['answers'])==2**len(x['questions']) and sum(x['answers'])==1 for x in checks)
    findings=read('findings')
    assert len({x['id'] for x in findings})==len(findings)
    locations={'08'} | {x['id'] for layer in read('map/index')['layers'] for x in read('map/'+layer['id'])}
    assert all(loc in locations for case in findings for loc in case['jurisdictions'])
    assert all(loc in locations for item in read('coverage')['community'] for loc in item['regions'])
    assert all(x['jurisdiction'] in locations for x in read('coverage')['local'])
    assert reviewed['fragments']==sum(x.get('requires',0)+x.get('prohibits',0) for x in summary.values())
    assert len((ROOT/'sources/clauses.tsv').read_bytes().split(b'\n'))-1==reviewed['fragments']
    assert hashlib.sha256((ROOT/'sources/clauses.tsv').read_bytes()).hexdigest() in (ROOT/'ColoradoLaw/Published/ClauseCorpus.lean').read_text()
    prior=read('prior/index')
    assert sum(x['records'] for x in prior)==sum(line.startswith('  ⟨') for line in (ROOT/'ColoradoLaw/Published/PriorSessions.lean').open())
    print(f"{len(modules)} modules, {count:,} source records and {reviewed['fragments']:,} fragments reconciled.")
    print(f"{len(findings)} comparisons and {sum(len(t['answers']) for t in checks)} HOA inputs match the Lean exports.")

if __name__=='__main__':verify()
