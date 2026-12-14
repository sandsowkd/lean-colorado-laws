"""Recover image-only pages inside mixed PDFs from the reviewed inventory."""
from pathlib import Path
import argparse
from concurrent.futures import ThreadPoolExecutor
import json,hashlib,os,subprocess,tempfile
from import_community import OUT

def fill(task):
    work,doc=task
    key=hashlib.sha256(doc['url'].encode()).hexdigest()[:24]
    pdf=work/(key+'.pdf')
    target=work/(key+'.mixed')
    if target.exists() or not pdf.exists():return
    text=subprocess.check_output(['pdftotext','-layout',str(pdf),'-'],text=True,stderr=subprocess.DEVNULL)
    pages=text.rstrip('\n').split('\f')
    if pages and not pages[-1].strip():pages.pop()
    changed=[]
    for n,body in enumerate(pages,1):
        if len(body.split())>=15: continue
        with tempfile.TemporaryDirectory(dir=work) as tmp:
            path=Path(tmp)/'page'
            subprocess.run(['pdftoppm','-f',str(n),'-l',str(n),'-singlefile','-jpeg','-scale-to','1600',str(pdf),str(path)],check=True,stderr=subprocess.DEVNULL,timeout=60)
            alt=subprocess.check_output(['tesseract',str(path)+'.jpg','stdout'],text=True,
                stderr=subprocess.DEVNULL,timeout=75,env={**os.environ,'OMP_THREAD_LIMIT':'1'}).strip()
            if len(alt.split())>=max(len(body.split())+5,12):
                pages[n-1]=alt
                changed.append(n)
    if changed:
        target.write_text('\f'.join(pages).strip())
        print(doc['citation'],changed,flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('work',type=Path)
    p.add_argument('--jobs',type=int,default=2)
    a=p.parse_args()
    docs=[(a.work,r) for path in sorted(OUT.glob('*.json')) if not path.stem.endswith('index')
        for r in json.loads(path.read_text())['records'] if r['method']=='PDF text']
    docs.sort(key=lambda x:not x[1]['citation'].startswith(('HRCA','GVR','DOUGLAS')))
    with ThreadPoolExecutor(max_workers=a.jobs) as pool: list(pool.map(fill,docs))
