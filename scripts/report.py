"""Produce a source-linked Markdown register and an inventory reconciled with the UI."""
from collections import Counter
from screen import read, ROOT

def group(x):
    if x['holding']:return 'holding'
    if x['id'].startswith('school-') and x['finding']=='direct':return 'school'
    if x['id'].startswith(('collections-','hoa-meetings-')) and x['finding']=='direct':return 'collection'
    if x['id'].startswith('gvr-old-'):return 'older'
    return x['finding']

SECTIONS={
 'direct':'Conditional municipal conflicts',
 'school':'Conditional school district conflicts',
 'collection':'Conditional HOA conflicts',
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
    refs=read('references')
    terms=read('periods')
    assert sum(groups.values())==sum(groups[k] for k in SECTIONS)

    total=lambda field:sum(x.get(field,0) for x in screen['summary'].values())
    result=['# Colorado conflict register','',
        'This snapshot compares published texts under specified assumptions. The legal readings, scope facts and court holdings are inputs. [Lean verifies the conditional results](ColoradoLaw/Findings.lean). No conclusion about a particular property or legal dispute follows without checking the governing instruments and dates.','',
        '| Category | Comparisons |','| --- | ---: |']
    for key,label in SECTIONS.items():
        slug = label.lower().replace(' ', '-')
        result.append(f'| [{label}](#{slug}) | {groups[key]} |')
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
      "The two within-record matches concern the direction of capital fund transactions and the 50% transit district threshold. Counting provisions use different ballot types or eligibility conditions. Licensing provisions concern distinct permits or conditions for issuance and denial. Judicial recusal passages assume opposite facts about bias. These matches do not establish further legal contradictions. The UI provides the excerpts.",''])
    result.extend(['## Priority and exception wording','',
        f"Lean resolved the target numbers of {refs['references']:,} explicit references against the C.R.S. index. {refs['counts']['unique']:,} matched one record, {refs['counts']['multiple']:,} matched multiple records and {refs['counts']['unmatched']:,} had no exact match. A missing exact match can reflect a historical section, a grouped repeal or an extraction error. The scan identified {len(refs['marked']):,} immediate markers.",'',
        'Three pairs had markers pointing both ways. Only the first involves competing time rules. The distinct legal questions in the other two pairs are readings supplied to Lean.','',
        '- [§ 29-4-227(2)](https://olls.info/crs/crs2026-title-29.pdf) refers to [§ 39-26-703(2)(d)](https://olls.info/crs/crs2026-title-39.pdf) for two different periods. See the refund entry above.',
        '- [§§ 42-4-309 and 42-4-310](https://olls.info/crs/crs2026-title-42.pdf) concern inspection procedure and certificate duration. The matched text of § 309(3)(b) is marked effective July 1, 2027.',
        '- [§§ 44-3-301 and 44-3-402](https://olls.info/crs/crs2026-title-44.pdf) address exercising another licensee’s privileges and issuance of a location permit. The references point to different subsections.',''])
    (ROOT/'CONFLICTS.md').write_text('\n'.join(result))
    inventory=['# Colorado atlas inventory','',
        'The December 14–15, 2026 retrieval includes documents of different dates. A source record can be a numbered provision, a complete instrument, a court text or a structural entry. Counts include duplicate publications, older versions and repeals.','',
        f"- {total('records'):,} text records. See the [numbered source index](https://github.com/sandsowkd/lean-colorado-laws/blob/main/sources/records.tsv).",
        f"- {sum(g['records'] for g in coverage['prior']):,} earlier chapter links. {sum(g.get('textRecords',0) for g in coverage['prior']):,} have archived chapter text included in the text count.",
        f"- {len(findings)} scenario comparisons, {len(read('hoa-checks'))} statewide HOA protection tests and {sum(len(x['answers']) for x in read('hoa-checks'))} complete HOA fact assignments.",
        f"- {total('requires'):,} positive and {total('prohibits'):,} negative lexical fragments. A fragment is interpreted conditionally on the same action, actor and circumstances.",
        f"- {screen['keys']:,} actor and action keys, {screen['demanded']:,} with at least one grammatical requirement. Assuming all fragments apply at once would leave {screen['unmet']} prohibition occurrences unsatisfied. The source scopes differ.",
        f"- {total('records')-total('matched'):,} records without a grammar match. These could contain duties that this extraction misses.",'',
        f"- {refs['references']:,} explicit C.R.S. references with {len(refs['marked']):,} priority or exception markers.",
        f"- {len(terms):,} positive day periods across {len(set(t['citation'] for t in terms)):,} statutory citations. All {7*len(terms):,} weekday calculations were checked.",'',
        '## Local codes','',
        'Pending counts refer to discovered publisher pages or links. Reading an index page may reveal additional sections. A zero means no known retrieval gap within the visited links. It does not establish a comprehensive code inventory.','',
        '| Publisher collection | Texts | Pending |','| --- | ---: | ---: |']
    for item in sorted(coverage['local'],key=lambda x:x['name']):
        inventory.append(f"| [{item['name']}]({item['url']}) | {item['records']:,} | {item['pending']:,} |")
    inventory.extend([f"| **Total** | **{coverage['localTotal']:,}** | **{sum(x['pending'] for x in coverage['local']):,}** |",'',
        '## Association, district, county and court collections','',
        '| Collection | Kind | Texts | Pending |','| --- | --- | ---: | ---: |'])
    for item in coverage['community']:
        inventory.append(f"| [{item['name']}]({item['urls'][0]}) | {item['kind'].upper()} | {item['records']} | {item['pending']} |")
    inventory.extend(['','## Texts included in the screen','',
        '| Collection | Records | Records with fragments | Positive fragments | Negative fragments |','| --- | ---: | ---: | ---: | ---: |'])
    for key,x in sorted(screen['summary'].items()):
        inventory.append(f"| {key} | {x['records']:,} | {x.get('matched',0):,} | {x.get('requires',0):,} | {x.get('prohibits',0):,} |")
    (ROOT/'INVENTORY.md').write_text('\n'.join(inventory)+'\n')

if __name__=='__main__':main()
