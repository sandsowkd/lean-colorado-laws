"""Check the public proof bundle and standalone map without the bulk archive."""
from pathlib import Path
import base64
import gzip
import json
import re
import subprocess

ROOT=Path(__file__).resolve().parents[1]

def run(*args):
    return subprocess.check_output(args,cwd=ROOT)

def check():
    subprocess.run(['lake','build'],cwd=ROOT,check=True)
    subprocess.run(['lake','env','lean','formal/Audit.lean'],cwd=ROOT,check=True)
    html=(ROOT/'Review.html').read_text()
    bundles=dict(re.findall(r'<script id="bundle-([^"]+)" type="application/octet-stream">([^<]+)</script>',html))
    def decoded(key):
        return gzip.decompress(base64.b64decode(bundles[key],validate=True))
    def read(key):
        return json.loads(decoded(key))
    for name in ['findings','hoa-checks','coverage','screen','crs/index','session-index']:
        assert decoded(name)==(ROOT/'web/data'/f'{name}.json').read_bytes(),name
    for script,name in [('Export','findings'),('ExportHOA','hoa-checks')]:
        assert run('lake','env','lean','--run',f'formal/{script}.lean')==decoded(name),script
    findings=read('findings')
    topics=read('hoa-checks')
    assert len(findings)==len(set(case['id'] for case in findings))
    assert all(len(p['answers'])==2**len(p['questions']) and sum(p['answers'])==1 for p in topics)
    for case in findings:
        if case['finding']=='review':
            assert case['openFacts'] and len(case['resolutions']) == 2**len(case['openFacts'])
            assert not (set(case['openFacts']) & set(case['present']+case['absent']))
        else:assert not case['openFacts'] and not case['resolutions']
    places={'08'}
    for layer in read('map/index')['layers']:
        rows=read('map/'+layer['id'])
        assert len(rows)==layer['count']
        places.update(row['id'] for row in rows)
    assert all(place in places for case in findings for place in case['jurisdictions'])
    assert read('references')['records']==sum(s['records'] for s in read('screen')['summary'].values())
    intervals=read('periods')
    lines=run('lake','env','lean','--run','formal/Periods.lean','sources/periods.tsv').decode().splitlines()
    assert len(lines)==len(intervals)
    for index,(period,row) in enumerate(zip(intervals,lines)):
        num,cite,offsets=row.split('\t')
        assert num==str(index) and cite==period['citation']
        assert list(map(int,offsets.split(',')))==period['offsets']
        for weekday,offset in enumerate(period['offsets']):
            expected=period['days']
            while (weekday+expected)%7>=5:expected+=1
            assert offset==expected
    print(f"Verified {len(findings)} comparisons, {len(topics)} HOA topics, {len(intervals)} periods and {len(places)-1} mapped entries.")
if __name__=='__main__': check()
