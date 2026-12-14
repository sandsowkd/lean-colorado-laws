"""Reconcile explicit section references with the C.R.S. transcriptions in Lean.

Only an immediate priority marker is classified. A match is not an assertion
that any text is binding, current or actually overrides a competing duty.
"""
from argparse import ArgumentParser
from collections import Counter,defaultdict
from pathlib import Path
import re
import subprocess
from screen import ROOT,DATA,sources,read
from import_crs import write_json

NUMBER=r'[0-9]{1,2}(?:\.[0-9]+)?-[0-9]{1,3}(?:\.[0-9]+)?-[0-9]{1,5}(?:\.[0-9]+)*(?:[a-zA-Z])?(?![\w-]|\.\d)'
SECTION=re.compile(r'(?:\bsections? |§{1,2} *)('+NUMBER+r')',re.I)
OTHER=re.compile(r'\b('+NUMBER+r')')
CRS=r'(?:C\.? *R\.? *S\.?|Colorado Revised Statutes)'
FRONT=re.compile(CRS+r' *,? *(?:(?:§{1,2}|sections?) *)?$',re.I)
BACK=re.compile(r'^(?: *\([^)]{1,7}\))* *,? *'+CRS+r'(?=\W|$)',re.I)
MARKERS=[(re.compile(r'\b'+phrase+r' *$',re.I),tag) for phrase,tag in [
    ('subject to(?: the provisions of)?','subject'),
    ('except as (?:otherwise )?provided (?:in|by|under)','except'),
    ('notwithstanding(?: the provisions of)?','despite')]]
DIRECTION={'subject':'target','except':'target','cite':'-','despite':'source'}
LABEL={'subject':'Subject to','except':'Except as provided','despite':'Notwithstanding'}

def extract(authority,text):
    body=(text.split('Source:',1)[0] if authority=='C.R.S.' else text)
    pattern=SECTION if authority=='C.R.S.' else OTHER
    for m in pattern.finditer(body):
        before=body[max(0,m.start()-108):m.start()]
        if authority!='C.R.S.':
            pre=FRONT.search(before)
            if not pre and not BACK.search(body[m.end():m.end()+78]):continue
            before=before[:pre.start()] if pre else re.sub(r'(?:sections? |§{1,2} *)$','',before,flags=re.I)
        kind=next((tag for regex,tag in MARKERS if regex.search(before)),'cite')
        snippet=' '.join(body[max(0,m.start()-111):m.end()+133].split()) if kind!='cite' else ''
        yield m[1],kind,m.start(1),snippet

def verify(check=False):
    catalog=[line.rstrip('\n').split('\t') for line in (ROOT/'sources/records.tsv').open()]
    statutes=defaultdict(list)
    for i,authority,cite,url in catalog:
        if authority=='C.R.S.':statutes[cite].append(i)
    links=[]
    contexts={}
    for i,(authority,doc) in enumerate(sources()):
        assert catalog[i][:3]==[str(i),authority,' '.join(doc['citation'].split())],i
        for target,rel,pos,context in extract(authority,doc['text']):
            if context:contexts[len(links)]=context
            links.append((str(i),target,rel,str(pos)))
    assert len(catalog)==i+1
    rows=''.join('\t'.join(t)+'\n' for t in links)
    path=ROOT/'sources/references.tsv'
    if check:assert path.read_text()==rows
    else:path.write_text(rows)
    subprocess.run(['lake','build','references'],cwd=ROOT,check=True)
    outputs=subprocess.check_output([ROOT/'.lake/build/bin/references'],text=True,cwd=ROOT).splitlines()
    assert len(outputs)==len(links)>0
    counts=Counter()
    selections=[]
    priority={}
    for i,(result,(origin,dest,kind,pos)) in enumerate(zip(outputs,links)):
        n,res,side=result.split('\t')
        matches=statutes.get(dest,[])
        expected=matches[0] if len(matches)==1 else '+' if matches else '?'
        assert (str(i),expected,DIRECTION[kind])==(n,res,side)
        counts['unique' if res.isdigit() else 'multiple' if res=='+' else 'unmatched']+=1
        if side=='-':continue
        counts[kind]+=1
        _,authority,cite,url=catalog[int(origin)]
        if res.isdigit() and res!=origin:
            key=(origin,res) if side=='source' else (res,origin)
            priority.setdefault(key,[]).append(i)
        selections.append(dict(citation=cite,heading=f"{LABEL[kind]} § {dest}",url=url,
            text=contexts[i],method=f"{authority} · {LABEL[kind]} · "+('one exact citation' if res.isdigit() else 'citation unresolved'),
            target=dest,record=int(origin),offset=int(pos),targetURL=catalog[int(res)][3] if res.isdigit() else ''))
    opposed=[(a,b) for a,b in priority if (b,a) in priority and int(a)<int(b)]
    data=dict(records=len(catalog),references=len(links),counts=dict(counts),
              marked=selections,reciprocal=[list(p) for p in opposed])
    if check: assert read('references')==data
    else:write_json(DATA/'references.json',data)
    print(len(links),'references,',len(selections),'markers,',len(opposed),'reciprocal directions,',dict(counts))
    for a,b in opposed[:12]:print(catalog[int(a)][2],catalog[int(b)][2])

if __name__=='__main__':
    p=ArgumentParser(description=__doc__)
    p.add_argument('--check',action='store_true')
    verify(p.parse_args().check)
