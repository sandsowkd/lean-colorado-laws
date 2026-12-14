"""Incrementally resume municipal.codes downloads, obeying per-site crawl delays.

Only downloads to cache. Run import_municipalcodes.py CACHE --merge to publish.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import time
from pathlib import Path
from urllib.robotparser import RobotFileParser
import subprocess
from import_municipalcodes import OUTPUT

def get(url):
    return subprocess.check_output(["curl","--max-time","30","-fsS",url])

def resume(item, work, limit):
    origin = item["url"]
    policy = RobotFileParser()
    policy.parse(get(origin + 'robots.txt').decode().splitlines())
    delay = max(policy.crawl_delay("*") or 0, 11)
    pending = json.loads((OUTPUT / f"{item['id']}.json").read_text())['pending']
    count = 0
    for row in pending:
        url = row['url']
        key = hashlib.sha256(url.encode()).hexdigest()[:20]
        target = work / (key + '.html')
        if target.exists() or not url.startswith(origin) or not policy.can_fetch('*', url):
            continue
        time.sleep(delay)
        try:
            body = get(url)
        except subprocess.CalledProcessError:
            print("Paused on HTTP or network error",url,flush=True)
            break
        if b'<main' not in body:
            print("Unexpected response",url,flush=True)
            break
        temp = target.with_suffix('.tmp')
        temp.write_bytes(body)
        temp.rename(target)
        count += 1
        if count % 10 == 1: print(item['id'], count,flush=True)
        if count >= limit: break
    return count

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("work",type=Path)
    p.add_argument("--per-site",type=int,default=75)
    a=p.parse_args()
    if a.per_site < 1: p.error('--per-site must be at least 1')
    a.work.mkdir(parents=True,exist_ok=True)
    sites=json.loads((OUTPUT / "index.json").read_text())["collections"]
    with ThreadPoolExecutor(max_workers=len(sites)) as pool:
        futures=[pool.submit(resume,s,a.work,a.per_site) for s in sites if s["pending"]]
        for job in futures:
            try: print(job.result(),"pages saved")
            except subprocess.CalledProcessError as exc: print(exc)
