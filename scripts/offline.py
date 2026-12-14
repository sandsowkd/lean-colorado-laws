"""Make an offline HTML atlas with indexed, independently compressed data files."""
import argparse
from base64 import b64encode
from pathlib import Path
import gzip
import json
from import_crs import ROOT

WEB=ROOT/'web'
LOADER="""
async function load(path) {
  if (!cache.has(path)) {
    const data = document.getElementById('bundle-' + path);
    if (!data) throw new Error('Missing bundled file ' + path);
    const bytes = atob(data.textContent);
    const input = new Uint8Array(bytes.length);
    for (let i=0;i<bytes.length;i++) input[i] = bytes.charCodeAt(i);
    const stream = new Blob([input]).stream().pipeThrough(new DecompressionStream('gzip'));
    cache.set(path,new Response(stream).json());
  }
  return cache.get(path);
}
"""

def inline(path,kind):
    return 'data:'+kind+';base64,'+b64encode(path.read_bytes()).decode()

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('out',type=Path)
    parser.add_argument('--review',action='store_true',help='Keep map, proof results and publisher directory without bulk texts')
    args=parser.parse_args()
    index=(WEB/'index.html').read_text()
    css=(WEB/'styles.css').read_text()
    for font in (WEB/'fonts').glob('*.woff2'):
        css=css.replace('./fonts/'+font.name,inline(font,'font/woff2'))
    index=index.replace('./mark.svg',inline(WEB/'mark.svg','image/svg+xml'))
    index=index.replace('<link rel="stylesheet" href="./styles.css">','<style>'+css+'</style>')
    index=index.replace('<script defer src="./app.js"></script>','')
    js=(WEB/'app.js').read_text()
    js=js[:js.index('function load(')]+LOADER+js[js.index('function escapeText'):]
    if args.review:
        js = 'window.publisherEdition = true;\n'+js
        index = index.replace('Law library','Source directory').replace('2026 edition</a>','Quick edition</a>').replace('Search published texts by title, government, district or association.', 'Open a publisher to review the original text.')
    if '</script' in js.lower(): raise ValueError('Embedded closing tag in JS')
    with args.out.open('w') as dest:
        dest.write(index.split('</body>')[0])
        for p in sorted((WEB/'data').rglob('*.json')):
            key=p.relative_to(WEB/'data').with_suffix('').as_posix()
            if args.review and not (key.startswith('map/') or key in ('references','periods','crs/index','findings','hoa-checks','session-index','coverage','screen')): continue
            if not all(ch.isalnum() or ch in '/-._' for ch in key):raise ValueError(key)
            data=p.read_bytes()
            if args.review and key=='references':
                refs=json.loads(data)
                for row in refs['marked']:row.pop('text')
                data=json.dumps(refs,separators=(',',':')).encode()
            if args.review and key=='periods':
                data=json.dumps([{k:r[k] for k in ('citation','heading','days','offsets','url','method')} for r in json.loads(data)],separators=(',',':')).encode()
            encoded=b64encode(gzip.compress(data,compresslevel=5,mtime=0)).decode()
            dest.write(f'<script id="bundle-{key}" type="application/octet-stream">{encoded}</script>\n')
        dest.write('<script>'+js+'</script></body></html>\n')
    print(args.out,args.out.stat().st_size,'bytes')

if __name__=='__main__':main()
