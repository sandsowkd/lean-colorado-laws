"""Index the legislature's older session-law tables. No chapter PDF is fetched."""
import argparse
import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
from urllib.parse import urljoin
from build_catalog import content, read, STATE
from import_local import ROOT, download, write_json
from import_crs import lean_string

SOURCE = STATE + '/laws/session-laws'
OUT = ROOT / 'web/data/prior'

def page(session, number, work):
    url=SOURCE+'?'+('page='+str(number)+'&' if number>1 else '')+'sess='+session
    doc=read(download(url,work/f'{session}-{number}.html'))
    active=doc.xpath('//select[@name="sess"]/option[@selected]/@value')
    if active != [session]: raise RuntimeError('Wrong session at '+url)
    last=max([1]+[int(n) for href in doc.xpath('//a[contains(@href,"page=")]/@href')
                      for n in re.findall(r'[?&]page=(\d+)',href)])
    result=[]
    for row in doc.xpath('//tr[td[@data-label="Chapter #"]]'):
        columns={c.get('data-label'):c for c in row.xpath('./td')}
        number=content(columns['Chapter #'])
        measure=columns['Measure'].find('.//a')
        pdf=columns['Chapter Text'].xpath('.//a/@href')
        if measure is None or not pdf: raise ValueError('Missing measure at '+url)
        name=' '.join(measure.xpath('string(./br/following-sibling::text()[1])').split())
        result.append(dict(citation=f'Ch. {number} · {(measure.text or "").strip()}',
            heading=name or content(measure),date=content(columns['Effective Date']),
            url=urljoin(STATE,pdf[0]),method='Index only'))
    return last,result

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('work',type=Path)
    a=p.parse_args()
    a.work.mkdir(parents=True,exist_ok=True)
    OUT.mkdir(exist_ok=True,parents=True)
    all_sessions=read(download(SOURCE,a.work/'sessions.html')).xpath('//select[@name="sess"]/option')
    summaries=[]
    lines=['-- Metadata only. See the signed chapter links for legal text.','import ColoradoLaw.Corpus',
        'namespace ColoradoLaw.Published.PriorSessions',
        'structure ChapterLink where\n  session : String\n  citation : String\n  heading : String\n  effective : String\n  url : String\n']
    with ThreadPoolExecutor(max_workers=3) as pool:
        for opt in all_sessions:
            sess=opt.get('value')
            if not re.fullmatch(r'(?:201[6-9]|202[0-5])[ab]',sess):continue
            last,rows=page(sess,1,a.work)
            for _,extra in pool.map(lambda n:page(sess,n,a.work),range(2,last+1)):rows.extend(extra)
            if not rows:
                print(sess,'no entries',flush=True)
                continue
            assert len(set(x['url'] for x in rows))==len(rows),sess
            target = OUT / (sess + '.json')
            saved = json.loads(target.read_text()) if target.is_file() else []
            archived = {(r['url'],r['citation']): r for r in saved if r.get('text')}
            for row in rows:
                old = archived.get((row['url'],row['citation']))
                if old:
                    row.update({key: old[key] for key in ('archive','pdf','sha256','method','text','description') if key in old})
            summary = dict(id=sess,name=content(opt),records=len(rows),url=SOURCE+'?sess='+sess)
            if (count := sum(bool(row.get('text')) for row in rows)):
                summary['textRecords'] = count
            summaries.append(summary)
            write_json(target,rows)
            for first in range(0,len(rows),24):
                lines.append(f'def links{sess}_{first} : Array ChapterLink := #[')
                lines.append(',\n'.join('  ⟨'+', '.join(lean_string(s) for s in [sess,row['citation'],row['heading'],row['date'],row['url']])+'⟩' for row in rows[first:first+24]))
                lines.append(']\n')
            print(sess,len(rows),flush=True)
    lines.append('end ColoradoLaw.Published.PriorSessions\n')
    (ROOT/'ColoradoLaw/Published/PriorSessions.lean').write_text('\n'.join(lines))
    write_json(OUT/'index.json',summaries)

if __name__=='__main__':main()
