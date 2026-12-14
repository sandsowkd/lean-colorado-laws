"""Produce a source-linked Markdown register and an inventory reconciled with the UI."""
from collections import Counter
from screen import read, ROOT

def group(x):
    if x['holding']:return 'holding'
    if x['id'].startswith('collections-') and x['finding']=='direct':return 'collection'
    if x['id'].startswith('gvr-old-'):return 'older'
    return x['finding']

SECTIONS={
 'direct':'Conditional municipal conflicts',
 'collection':'Conditional HOA conflicts over collection and fines',
 'gap':'Local smoking provisions below the modeled state floor',
 'holding':'Conflicts addressed by courts under the law then before them',
 'older':'Older HOA wording and subsequent resolutions',
 'review':'Unresolved applicability or implementation',
 'disjoint':'Different factual or legal scopes',
 'compatible':'Compatible applications',
}

def source(s):
    name=s['citation'].replace('|',' / ')
    return f"[{name}]({s['url']})"

def main():
    coverage=read('coverage')
    screen=read('screen')
    findings=read('findings')
    groups=Counter(group(f) for f in findings)
    total=lambda field:sum(x.get(field,0) for x in screen['summary'].values())
    result=['# Colorado conflict register','',
        'This snapshot compares published texts under specified assumptions. The legal readings, scope facts and court holdings are inputs. Lean verifies their logical consequences. No conclusion about a particular property or legal dispute follows without checking the governing instruments and dates.','',
        '| Category | Comparisons |','| --- | ---: |']
    for key,label in SECTIONS.items(): result.append(f'| {label} | {groups[key]} |')
    result.extend(['','The smoking comparisons identify narrower local coverage. The statewide prohibition continues to apply in the examples. '
        'The three sentencing comparisons arise from a single Colorado Supreme Court decision. The appellate ruling about Aurora commissioners was unpublished.',''])
    for key,label in SECTIONS.items():
        result.extend(['## '+label,''])
        for x in findings:
            if group(x)!=key:continue
            result.extend(['### '+x['title'],'',x['period'],'',x['explanation'],'',
              '- '+source(x['higher'])+' — '+x['higher']['reading'],
              '- '+source(x['local'])+' — '+x['local']['reading']])
            if x['holding']:result.append('- '+source(x['holding'])+' — '+x['holding']['reading'])
            for s in x['support']:result.append('- '+source(s)+' — '+s['reading'])
            result.append('')
    result.extend(['## Automated wording review','',
      f"The scan visited {total('records'):,} text records. The grammar recognized {screen['fragments']:,} fragments in {total('matched'):,} records. "
      f"Lean and a separate Python implementation agreed on {screen['pairs']} opposite-phrase pairs in {len(screen['groups'])} groups. "
      "Counting provisions use different ballot types or eligibility conditions. Licensing provisions concern distinct permits or conditions for issuance and denial. These matches do not establish further legal contradictions. The UI provides the excerpts.",''])
    (ROOT/'CONFLICTS.md').write_text('\n'.join(result))
    inventory=['# Colorado atlas inventory','',
        'The December 14, 2026 retrieval includes documents of different dates. A source record can be a numbered provision, a complete instrument, a court text or a structural entry. Counts include duplicate publications, older versions and repeals.','',
        f"- {total('records'):,} text records. The numbered record list is in `sources/records.tsv`.",
        f"- {sum(g['records'] for g in coverage['prior']):,} earlier chapter links. These are metadata entries outside the text count.",
        f"- {len(findings)} scenario comparisons, {len(read('hoa-checks'))} statewide HOA protection tests and {sum(len(x['answers']) for x in read('hoa-checks'))} complete HOA fact assignments.",
        f"- {total('requires'):,} positive and {total('prohibits'):,} negative lexical fragments. A fragment is interpreted conditionally on the same action, actor and circumstances.",
        f"- {total('records')-total('matched'):,} records without a grammar match. These could contain duties that this extraction misses.",'',
        '## Local codes','',
        'Pending counts refer to discovered publisher pages or links. Reading an index page may reveal additional sections. A zero means no known retrieval gap within the visited links. It does not establish a comprehensive code inventory.','',
        '| Publisher collection | Texts | Pending |','| --- | ---: | ---: |']
    for item in sorted(coverage['local'],key=lambda x:x['name']):
        inventory.append(f"| [{item['name']}]({item['url']}) | {item['records']:,} | {item['pending']:,} |")
    inventory.extend([f"| **Total** | **{coverage['localTotal']:,}** | **{sum(x['pending'] for x in coverage['local']):,}** |",'',
        '## Additional association, district and county sources','',
        '| Collection | Kind | Texts | Pending |','| --- | --- | ---: | ---: |'])
    for item in coverage['community']:
        inventory.append(f"| [{item['name']}]({item['urls'][0]}) | {item['kind'].upper()} | {item['records']} | {item['pending']} |")
    inventory.extend(['','## Texts included in the screen','',
        '| Collection | Records | Records with fragments | Positive fragments | Negative fragments |','| --- | ---: | ---: | ---: | ---: |'])
    for key,x in sorted(screen['summary'].items()):
        inventory.append(f"| {key} | {x['records']:,} | {x.get('matched',0):,} | {x.get('requires',0):,} | {x.get('prohibits',0):,} |")
    (ROOT/'INVENTORY.md').write_text('\n'.join(inventory)+'\n')

if __name__=='__main__':main()
