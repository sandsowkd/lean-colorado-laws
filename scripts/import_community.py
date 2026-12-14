"""Import the public association, school, county and special-district PDF inventory."""
from concurrent.futures import ThreadPoolExecutor, as_completed
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
from lxml import html
from import_local import ROOT, download, lean_module, ocr_pdf, write_json

OUT = ROOT / 'web/data/community'


def extract(doc, cache, *, offline=False, ocr=False):
    key = hashlib.sha256(doc["url"].encode()).hexdigest()[:24]
    if doc.get("html"):
        page=cache / (key+'.html')
        if offline and not page.is_file(): raise ValueError('Download pending')
        download(doc['url'],page)
        nodes=html.parse(str(page)).xpath('//*[contains(@class,"field--name-body")]')
        if not nodes: raise ValueError('Policy missing')
        text='\n'.join(' '.join(p.text_content().split()) for p in nodes[0].xpath('.//p|.//li[not(.//li)]|.//h2|.//h3'))
        if len(text)<130:raise ValueError('Insufficient text')
        return {**doc, 'method':'Publisher HTML', 'sha256':hashlib.sha256(page.read_bytes()).hexdigest(), 'text':text}
    pdf, scan = cache / (key+'.pdf'), cache / (key+'.ocr')
    if offline and not pdf.is_file():
        raise ValueError('Download pending')
    download(doc['url'], pdf)
    if not pdf.read_bytes()[:900].count(b'%PDF'):
        raise ValueError('Publisher did not return a PDF')
    body = subprocess.check_output(['pdftotext','-layout', str(pdf), '-'], text=True,
                                   stderr=subprocess.DEVNULL, timeout=90).strip()
    method='PDF text'
    mixed=cache / (key+'.mixed')
    if mixed.exists():
        body=mixed.read_text()
        method='PDF text with OCR on scanned pages'
    elif len(body.split()) < max(28, 17*body.count('\f')):
        if not scan.exists() and ocr:
            text = ocr_pdf(pdf,cache,scale=1550)
            scan.write_text(text)
        if not scan.exists(): raise ValueError('Scan requires OCR')
        body = scan.read_text().strip()
        method='OCR transcript'
    if len(body.split()) < 14: raise ValueError('Insufficient text')
    return {**doc, 'method':method, 'sha256':hashlib.sha256(pdf.read_bytes()).hexdigest(), 'text':body}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('cache',type=Path)
    p.add_argument('--offline',action='store_true')
    p.add_argument('--ocr',action='store_true')
    p.add_argument('--jobs',type=int,default=3)
    p.add_argument('--only',nargs='+')
    p.add_argument('--inventory',type=Path,default=ROOT/'sources/community.json')
    a=p.parse_args()
    a.cache.mkdir(exist_ok=True,parents=True)
    OUT.mkdir(exist_ok=True,parents=True)
    index=[]
    for collection in json.loads(a.inventory.read_text()):
        key=collection['id']
        docs=collection.pop('documents')
        path=OUT / (key+'.json')
        if not a.only or key in a.only:
            pending,records=[],{}
            with ThreadPoolExecutor(max_workers=a.jobs) as pool:
                jobs={pool.submit(extract,doc,a.cache,offline=a.offline,ocr=a.ocr):doc for doc in docs}
                for job in as_completed(jobs):
                    doc=jobs[job]
                    try:records[doc['url']]=job.result()
                    except (ValueError, OSError, subprocess.SubprocessError) as exc:
                        pending.append({**doc,'issue':str(exc)[:250]})
            rows=[records[d['url']] for d in docs if d['url'] in records]
            module='Community'+key
            if rows: lean_module(ROOT / f'ColoradoLaw/Published/{module}.lean',module,rows,collection['urls'][0])
            write_json(path,{'collection':{**collection,'records':len(rows),'pending':len(pending),'module':module},
                             'records':rows,'pending':sorted(pending,key=lambda i:i['url'])})
            print(key, len(rows),'records',len(pending),'pending',flush=True)
        if path.exists(): index.append(json.loads(path.read_text())['collection'])
    write_json(OUT/(a.inventory.stem+'-index.json'),index)

if __name__=='__main__':main()
