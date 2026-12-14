"""Extract positive, forward, calendar-day limits in Colorado statute bodies.

The match is a parameterized time condition, not a finding that the rule
applies or that section 2-4-108 controls that particular period.
"""
import argparse
from pathlib import Path
import re
import subprocess
from screen import DATA, ROOT, read
from import_crs import write_json

BASE='zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen'.split()
TENS='zero ten twenty thirty forty fifty sixty seventy eighty ninety'.split()
def spelling(n):
    if n<20: return BASE[n]
    if n<100: return TENS[n//10]+(' '+BASE[n%10] if n%10 else '')
    return BASE[n//100]+' hundred'+(' '+spelling(n%100) if n%100 else '')
NUMBERS={spelling(n):n for n in range(1,1000)}
LIMIT=re.compile(r'\b(?P<intro>within|not later than|no later than) (?P<days>\d{1,4}|[a-z-]+(?: [a-z-]+){0,4}?) (?:calendar )?days? (?P<kind>after|following) (?P<event>[^.;:\n]{4,135})',re.I)
def extract():
    for title in read('crs/index')['groups']:
        if title['id']=='00':continue
        for row in read('crs/'+title['id']):
            body=row['text'].split('Source:',1)[0]
            for match in LIMIT.finditer(body):
                term=match['days'].lower().replace('-',' ')
                days=int(term) if term.isdigit() else NUMBERS.get(term)
                if not days:continue
                start=match.start()
                context=' '.join(body[max(0,start-140):min(len(body),match.end()+55)].split())
                yield dict(citation=row['citation'],heading=row['heading'],url=title['source'],
                    days=days,locator=str(start),phrase=match[0],text=context)

def verify(check=False):
    rows=list(extract())
    path=ROOT/'sources/periods.tsv'
    lines=''.join(f"{r['citation']}\t{r['days']}\t{r['locator']}\n" for r in rows)
    if check:assert lines==path.read_text()
    else:path.write_text(lines)
    results=subprocess.check_output(['lake','env','lean','--run','formal/Periods.lean',str(path)],text=True,cwd=ROOT).splitlines()
    assert len(results)==len(rows)>0
    for k,(row,result) in enumerate(zip(rows,results)):
        index,cite,offsets=result.split('\t')
        assert int(index)==k and cite==row['citation']
        out=[int(value) for value in offsets.split(',')]
        d=row['days']
        assert out==[d+[0,0,0,0,0,2,1][(w+d)%7] for w in range(7)]
        row['offsets']=out
        row['method']='Conditional time phrase · statute text offset '+row['locator']
    if check:assert rows==read('periods')
    else:write_json(DATA/'periods.json',rows)
    print(f"{len(rows):,} periods in {len(set(r['citation'] for r in rows)):,} statutory citations. All {7*len(rows):,} weekday results matched.")
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--check',action='store_true')
    verify(p.parse_args().check)
