"""Index Colorado judicial decisions and orders. Save only the opinion container."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
from pathlib import Path
import re
import subprocess
from urllib.parse import urljoin
from lxml import html
from import_local import ROOT, lean_module, write_json

OUT=ROOT/'web/data/decisions'

def read(url,work,offline):
    file=work/(hashlib.sha256(url.encode()).hexdigest()[:24]+'.html')
    if not file.exists():
        if offline: raise ValueError('Page not saved')
        target=file.with_suffix('.part')
        status=subprocess.check_output(['curl','--max-time','36','-sSL','-w','%{response_code}','-o',str(target),url],text=True)
        if status=='429': raise RuntimeError('Paused after publisher rate limit')
        if status!='200':raise ValueError('HTTP '+status)
        target.rename(file)
    return html.fromstring(file.read_bytes(),parser=html.HTMLParser(encoding='utf-8'))

def transcription(item,args):
    try:
        doc=read(item['url'],args.work,args.offline)
        nodes=doc.xpath('//*[@id="opinion"]')
        if len(nodes)!=1: raise ValueError('Opinion body missing')
        for elem in nodes[0].xpath('.//script|.//style|.//iframe|.//noscript'):
            elem.drop_tree()
        body='\n'.join(' '.join(s.split()) for s in nodes[0].text_content().splitlines() if s.strip())
        body=re.sub('^Download PDF\\s*','',body).strip()
        if len(body)<60: raise ValueError('Insufficient text')
        return dict(**item,text=body,method='Court text via Justia')
    except (ValueError,OSError,subprocess.SubprocessError) as e:return dict(**item,issue=str(e)[:120])

def year_index(court,year,args):
    root=f'https://law.justia.com/cases/colorado/{court}/{year}/'
    doc=read(root,args.work,args.offline)
    last=max([1]+[int(n) for href in doc.xpath('//a/@href') if href.startswith('/cases/colorado/'+court+'/') for n in re.findall(r'page=(\d+)',href)])
    entries={}
    for number in range(1,last+1):
        if number>1: doc=read(root+'?page='+str(number),args.work,args.offline)
        for a in doc.xpath('//a[@href]'):
            url=urljoin(root,a.get('href'))
            if not url.startswith(root) or not url.endswith('.html'):continue
            heading=' '.join(a.text_content().split())
            if not heading:continue
            slug=url.split('/')[-1][:-5]
            entries[url]=dict(heading=heading,url=url,citation=f'{year} · {slug.upper()}')
    return entries,root

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('work',type=Path)
    parser.add_argument('--jobs',type=int,default=3)
    parser.add_argument('--offline',action='store_true')
    parser.add_argument('--start',type=int,default=2013)
    parser.add_argument('--end',type=int,default=2026)
    parser.add_argument('--court',choices=['supreme-court','court-of-appeals'],default='supreme-court')
    args=parser.parse_args()
    OUT.mkdir(exist_ok=True)
    args.work.mkdir(parents=True,exist_ok=True)
    court=args.court
    short,label=('SC','Supreme Court') if court=='supreme-court' else ('CA','Court of Appeals')
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for year in range(args.end,args.start-1,-1):
            try: entries,root=year_index(court,year,args)
            except ValueError as e: print(year,e,flush=True);continue
            if not entries: print(year,'no records');continue
            rows=list(pool.map(lambda item:transcription(item,args),entries.values()))
            records=[r for r in rows if r.get('text')]
            missing=[r for r in rows if not r.get('text')]
            if records:
                module=f'Judicial{short}{year}'
                lean_module(ROOT/f'ColoradoLaw/Published/{module}.lean',module,records,root)
                info=dict(id=short+str(year),url=root,name=f'{year} · {label}',records=len(records),pending=len(missing))
                write_json(OUT/(info['id']+'.json'),dict(collection=info,records=records,pending=missing))
            print(year,len(records),'texts,',len(missing),'pending',flush=True)

if __name__=='__main__':main()
