'use strict';

const el = (selector) => document.querySelector(selector);
const all = (selector) => [...document.querySelectorAll(selector)];
const nf = new Intl.NumberFormat('en-US');
const svgNS = 'http://www.w3.org/2000/svg';
const cache = new Map();

function load(path) {
  if (!cache.has(path)) {
    cache.set(path, fetch(`./data/${path}.json`).then((response) => {
      if (!response.ok) throw new Error(`Could not load ${path}.`);
      return response.json();
    }).catch((error) => {
      cache.delete(path);
      throw error;
    }));
  }
  return cache.get(path);
}

function escapeText(value) {
  return String(value ?? '').replace(/[&<>"']/g, (character) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[character]);
}
const text = escapeText;

function safeUrl(value) {
  try {
    const url = new URL(value);
    return ['https:', 'http:'].includes(url.protocol) ? text(url.href) : '#';
  } catch {
    return '#';
  }
}

function external(url, label) {
  return `<a href="${safeUrl(url)}" target="_blank" rel="noopener">${text(label)} <span class="arrow-up" aria-hidden="true"></span></a>`;
}

const types = {
  county: ['County', 'County boundary'],
  place: ['Municipality', 'Municipal boundary'],
  school: ['School district', 'School district boundary'],
  special: ['Special district', 'Special district boundary'],
  house: ['State House district', 'House district boundary'],
  senate: ['State Senate district', 'Senate district boundary'],
  judicial: ['Judicial district', 'Judicial district boundary'],
  tribal: ['Tribal area', 'Tribal area boundary'],
  division: ['Census county subdivision', 'Census division boundary'],
};
const collections = {
  statutes: 'Colorado Revised Statutes',
  constitution: 'Colorado Constitution',
  periods: 'Statutory time periods',
  references: 'Rule exceptions and priority',
  session: '2026 session laws',
  agencies: 'Code of Colorado Regulations',
  municipal: 'Municipal and county codes',
  community: 'County, district and court documents',
  hoa: 'Private HOA documents',
  ccioa: 'Common Interest Ownership Act',
  decisions: 'Court opinions and orders',
  prior: '2016–2025 session laws',
  tribal: 'Southern Ute tribal code',
  district: 'District and utility rules',
  court: 'Adopted court orders',
  register: 'Recent Colorado Register filings',
  boulder: 'Boulder County ordinances',
  bvsd: 'Boulder Valley board policies',
  sources: 'Other legal sources',
};
const labels = {
  operational: 'Operational conflict',
  direct: 'Direct contradiction',
  gap: 'Local rule below state floor',
  compatible: 'Compatible in scenario',
  disjoint: 'Outside this scenario',
  review: 'Needs review',
};
const regionSources = {
  '08013': [
    ['#laws/boulder', 'County ordinances', 'Published ordinance collection'],
    ['https://bouldercounty.gov/property-and-land/land-use/planning/land-use-code/', 'Land Use Code', 'Publisher'],
  ],
  '08031': [['https://library.municode.com/co/denver/codes/code_of_ordinances', 'Denver Code of Ordinances', 'Publisher']],
  'place-0820000': [['https://library.municode.com/co/denver/codes/code_of_ordinances', 'Denver Code of Ordinances', 'Publisher']],
  'place-0807850': [['https://bouldercolorado.gov/services/municipal-code-and-charter', 'Boulder municipal code and charter', 'Publisher']],
  'place-0845970': [['https://library.municode.com/co/longmont/codes/code_of_ordinances', 'Longmont municipal code and charter', 'Publisher']],
  'place-0827425': [['https://www.fcgov.com/cityclerk/codes', 'Fort Collins codes', 'Publisher']],
  'school-0802490': [['#laws/bvsd', 'Board policies', 'Published policy collection']],
  'tribal-3925': [['#laws/tribal', 'Southern Ute tribal code', 'Published code and constitution']],
  'tribal-4470': [['https://www.utemountainutetribe.com/', 'Ute Mountain Ute Tribe', 'Tribal government']],
};
const state = {
  region: null, county: null, activeLayer: 'county', layers: new Map(),
  categories: null, corpus: null, findings: [], casesByRegion: new Map(),
  findingFilter: 'all', library: null, libraryRevision: 0, initial: null,
  zoom: 1, cx: 0, cy: 0,
};
const compassLabels = [
  ['WYOMING', .46, .033], ['NEBRASKA', .87, .031], ['UTAH', .034, .53],
  ['KANSAS', .961, .50], ['NEW MEXICO', .46, .96], ['OKLAHOMA', .89, .96],
];

function displayName(region) {
  if (region.layer === 'county' && region.id === '08031') return 'Denver County';
  if (region.layer === 'county' && region.id === '08014') return 'Broomfield County';
  if (region.layer === 'place') return region.name.replace(/ (city|town)$/i, '');
  return region.name;
}

function layer(id) {
  if (!state.layers.has(id)) {
    state.layers.set(id, load(`map/${id}`).catch((error) => {
      state.layers.delete(id);
      throw error;
    }));
  }
  return state.layers.get(id);
}

function itemLink(href, title, caption, icon = '▤') {
  const target = href.startsWith('#') ? `href="${text(href)}"` :
    `href="${safeUrl(href)}" target="_blank" rel="noopener"`;
  return `<a class="detail-item" ${target}><span class="item-icon" aria-hidden="true">${icon}</span>
    <span><strong>${text(title)}</strong><small>${text(caption)}</small></span><span class="item-arrow arrow-up" aria-hidden="true"></span></a>`;
}

function itemButton(data, title, caption, icon = '⌑') {
  return `<button type="button" class="detail-item" ${data}><span class="item-icon" aria-hidden="true">${icon}</span>
    <span><strong>${text(title)}</strong><small>${text(caption)}</small></span><span class="item-arrow" aria-hidden="true">›</span></button>`;
}

function setViewBox() {
  if (!state.categories) return;
  const w = state.categories.width / state.zoom;
  const h = state.categories.height / state.zoom;
  el('#geography').setAttribute('viewBox', `${state.cx - w / 2} ${state.cy - h / 2} ${w} ${h}`);
  el('#zoom-in').disabled = state.zoom >= 6;
  el('#zoom-out').disabled = state.zoom <= 1;
}

function resetPosition() {
  if (!state.categories) return;
  state.zoom = 1;
  state.cx = state.categories.width / 2;
  state.cy = state.categories.height / 2;
  setViewBox();
}

function svg(tag, attributes, content) {
  const element = document.createElementNS(svgNS, tag);
  for (const [name, value] of Object.entries(attributes)) element.setAttribute(name, value);
  if (content) element.textContent = content;
  return element;
}

function regionPath(region, overlay, dimmed) {
  const withCase = state.casesByRegion.has(region.id);
  const inactive = overlay && dimmed;
  const mainCounty = !overlay && state.activeLayer !== 'county';
  const classname = `region shade-${Number(region.id.replace(/\D/g, '')) % 4}` +
    (overlay ? ' overlay' : '') + (mainCounty ? ' main-county' : '') +
    (withCase ? ' has-case' : '') + (state.region?.id === region.id ? ' chosen' : '') +
    (inactive ? ' dimmed' : '');
  return svg('path', {
    d: region.path, class: classname, 'fill-rule': 'evenodd',
    'data-region': region.id, tabindex: overlay ? '-1' : '0', role: 'button',
    'aria-label': displayName(region), 'aria-pressed': String(state.region?.id === region.id),
  });
}

async function renderMap() {
  const active = state.activeLayer;
  const counties = await layer('county');
  const visible = active === 'county' ? [] : await layer(active);
  if (state.activeLayer !== active) return;
  const map = el('#geography');
  const drawing = document.createDocumentFragment();
  for (const region of counties) drawing.append(regionPath(region, false, false));
  if (active === 'county') {
    const crowded = new Set(['08014', '08031', '08019', '08047', '08059', '08093', '08117']);
    for (const region of counties) {
      if (crowded.has(region.id) || !region.point) continue;
      drawing.append(svg('text', {
        x: region.point[0], y: region.point[1],
        class: `map-label${state.casesByRegion.has(region.id) ? ' with-case' : ''}`,
      }, region.name.replace(/ County$/, '')));
    }
  }
  for (const region of visible) {
    if (!region.path) continue;
    drawing.append(regionPath(region, true, Boolean(state.county && !region.counties?.includes(state.county.id))));
  }
  for (const [name, x, y] of compassLabels) {
    drawing.append(svg('text', {x: x * state.categories.width, y: y * state.categories.height, class: 'map-neighbor'}, name));
  }
  map.replaceChildren(drawing);
  el('#layer-legend').textContent = types[active][1];
  el('#map-source').href = state.categories.layers.find(({id}) => id === active).source;
  el('#map-instruction').textContent = active === 'county'
    ? 'Select a county to explore its laws and overlapping districts.'
    : `Select a ${types[active][0].toLowerCase()} or use the jurisdiction search.`;
}

function renderDetail() {
  const here = state.region;
  const detail = el('#jurisdiction-detail');
  if (!here) {
    const statutory = state.corpus.sections - state.corpus.groups[0].sections;
    detail.innerHTML = `
      <p class="eyebrow">State jurisdiction</p>
      <h2 id="detail-title">State of Colorado</h2>
      <p>Open a collection or select a county on the map to explore local jurisdictions.</p>
      <h3 class="detail-heading">State collections</h3>
      <div class="detail-items">
        ${itemLink('#laws/statutes', 'Colorado Revised Statutes', `${nf.format(statutory)} published section records in Lean`)}
        ${itemLink('#laws/constitution', 'Colorado Constitution', `${nf.format(state.corpus.groups[0].sections)} published section records in Lean`, '§')}
        ${itemLink('#laws/agencies', 'Code of Colorado Regulations', `${nf.format(state.coverage.ccr.imported ?? 0)} rule documents in Lean`)}
        ${itemLink('#hoa', 'HOA rules and protections', 'Check a restriction or browse associations')}
        ${itemLink('#laws/session', '2026 session laws', `${state.session.chapters} chapter texts in Lean`)}
        ${itemLink('#laws/prior', 'Earlier session laws', '2016–2025 chapter index and selected archive texts')}
        ${itemLink('#laws/community/directives', 'Chief Justice Directives', 'Statewide court administration')}
        ${itemLink('#laws/municipal', 'Municipal and county codes', `${nf.format(state.coverage.localTotal)} published provisions in Lean`)}
        ${itemLink('#findings', 'State and local comparisons', `${state.findings.length} Lean-checked scenarios`, '↔')}
      </div>`;
    return;
  }
  const county = here.layer === 'county';
  const official = regionSources[here.id] ?? (here.layer === 'judicial' ?
    [['https://www.coloradojudicial.gov/courts/trial-courts', 'Colorado trial courts', 'Judicial Branch directory']] : []);
  const sources = [
    ...state.coverage.local.filter((item) => item.jurisdiction === here.id && item.records > 0)
      .map((item) => [`#laws/municipal/${item.group}-${item.id}`, 'Published code',
        `${nf.format(item.records)} imported provisions`]),
    ...state.coverage.districts.filter((item) => item.id === here.id)
      .map((item) => [`#laws/district/${item.id}`, item.name, 'Published rules and policies']),
    ...state.coverage.community.filter((item) => item.regions.includes(here.id))
      .map((item) => [`#laws/${item.kind === 'hoa' ? 'hoa' : 'community'}/${item.id}`, item.name,
        `${item.kind === 'hoa' ? 'Private association' : 'Public documents'} · ${item.records} texts`]),
    ...official,
  ];
  const affiliated = state.casesByRegion.get(here.id) ?? [];
  const parent = state.county && !county ? state.county : null;
  const countyLinks = county ? ['place', 'school', 'special', 'judicial', 'tribal', 'division'].map((id) =>
    itemButton(`data-overlap="${id}"`, state.categories.layers.find((entry) => entry.id === id).name,
      id === 'division' ? 'Census statistical areas' : 'Overlapping territories')).join('') : '';
  detail.innerHTML = `
    <div class="breadcrumb"><button data-reset-region>Colorado</button>
      ${parent ? `<span>›</span><button data-region-link="${text(parent.id)}">${text(displayName(parent))}</button>` : ''}
      <span>›</span><span>${text(types[here.layer][0])}</span>
    </div>
    <p class="eyebrow">${text(types[here.layer][0])}</p>
    <h2 id="detail-title">${text(displayName(here))}</h2>
    <p>${county ? 'Explore local collections and jurisdictions that overlap this county.' :
      (here.counties?.length ? `Mapped across ${here.counties.length} ${here.counties.length === 1 ? 'county' : 'counties'}.` :
        'This entry is listed in the boundary inventory.')}</p>
    ${affiliated.length ? `<h3 class="detail-heading">Lean comparisons</h3>${affiliated.map((finding) =>
      itemLink(`#findings/${finding.id}`, finding.title, statusLabels[groupOf(finding)] || labels[finding.finding], '↔')).join('')}` : ''}
    <h3 class="detail-heading">Local sources</h3>
    ${sources.map(([href, title, caption]) => itemLink(href, title, caption)).join('')}
    ${here.website ? itemLink(here.website, 'District website', 'Government GIS directory') : ''}
    ${!sources.length ? '<p class="soft-note">Local legal text for this jurisdiction is pending.</p>' : ''}
    ${countyLinks ? `<h3 class="detail-heading">Explore within this county</h3>${countyLinks}<div id="overlap-results"></div>` : ''}`;
}

async function selectRegion(id, {focus = false} = {}) {
  const idLayer = id.includes('-') ? id.split('-')[0] : 'county';
  if (!Object.hasOwn(types, idLayer)) return;
  const records = await layer(idLayer);
  const selected = records.find((record) => record.id === id);
  if (!selected) return;
  state.region = selected;
  if (idLayer === 'county') state.county = selected;
  else if (!selected.counties?.includes(state.county?.id)) state.county = null;
  state.activeLayer = idLayer;
  el('#layer-picker').value = idLayer;
  if (focus && selected.point) {
    state.zoom = idLayer === 'county' ? 1 : 2.1;
    [state.cx, state.cy] = state.zoom === 1 ? [state.categories.width / 2, state.categories.height / 2] : selected.point;
    setViewBox();
  }
  renderDetail();
  await renderMap();
}

async function showOverlap(id) {
  const county = state.county;
  if (!county) return;
  state.activeLayer = id;
  el('#layer-picker').value = id;
  const hosts = await layer(id);
  const targets = hosts.filter((record) => record.counties?.includes(county.id));
  if (state.region?.id !== county.id || state.activeLayer !== id) return;
  const title = state.categories.layers.find((entry) => entry.id === id).name;
  el('#overlap-results').innerHTML = `<div class="overlap-list"><h3 class="detail-heading">${text(title)} · ${nf.format(targets.length)}</h3>
    ${targets.map((region) => itemButton(`data-region-link="${text(region.id)}"`, displayName(region), types[id][0])).join('')}
    ${!targets.length ? '<p class="soft-note">No mapped overlap was found in this layer.</p>' : ''}</div>`;
  await renderMap();
}

function sourceTile(source, label) {
  return `<div class="source-tile"><span>${text(label || source.authority)}</span>
    ${external(source.url, source.citation)}<p>${text(source.reading)}</p></div>`;
}

const hoaCase = (finding) => (finding.id.startsWith('hoa-records-') || finding.id.startsWith('hoa-meetings-')) || finding.id.startsWith('collections-') || finding.id.startsWith('gvr-') || finding.id.startsWith('highlands-') || ['beaver-solar','pinery-sign','adu-woodmoor'].includes(finding.id);
function groupOf(finding) {
  if (finding.id.startsWith('school-') && finding.finding === 'direct') return 'district';
  if (finding.finding === 'direct' &&
      (finding.id.startsWith('collections-') || finding.id.startsWith('hoa-meetings-'))) return 'collection';
  if (finding.id.startsWith('gvr-old-')) return 'earlier';
  if (finding.holding) return 'historical';
  return finding.finding;
}
const statusLabels = {district: 'Conditional district conflict', collection: 'Conditional HOA conflict', direct: 'Conditional text conflict', earlier: 'Earlier wording', historical: 'Historical holding',
  gap: 'Local rule below state floor', compatible: 'Compatible in scenario'};
function openQuestions(finding) {
  if (!finding.openFacts?.length) return '';
  return `<div class="model-questions" data-scenario="${text(finding.id)}">
    <h3>Test the missing facts</h3>
    <p>The source comparison stays open. Select hypothetical answers to inspect Lean’s result with those additional assumptions.</p>
    ${finding.openFacts.map(f => `<label><span>${text(f)}</span><select>
      <option value="">Unknown</option><option value="1">Yes</option><option value="0">No</option>
    </select></label>`).join('')}
    <output aria-live="polite">Choose an answer for each fact.</output>
  </div>`;
}

document.addEventListener('change', event => {
  const panel = event.target.closest('[data-scenario]');
  if (!panel) return;
  const item = state.findings.find(f => f.id === panel.dataset.scenario);
  const facts = [...panel.querySelectorAll('select')].map(s => s.value);
  const out = panel.querySelector('output');
  if (facts.includes('')) {
    out.textContent = 'Choose an answer for each fact.';
    return;
  }
  const index = facts.reduce((n,v) => n*2+Number(v),0);
  const status = item.resolutions[index];
  out.textContent = 'Hypothetical result · '+(status === 'direct' ? 'The two modeled rules conflict under these assumptions.' :
      status === 'disjoint' ? 'At least one modeled rule is outside this scenario.' : labels[status]);
});

function findingsHtml(findings, openId = '', idPrefix = 'finding') {
  if (!findings.length) return '<p class="soft-note">No comparisons match this filter.</p>';
  return `<div class="finding-list">${findings.map((finding) => `
    <details id="${idPrefix}-${text(finding.id)}"${finding.id === openId ? ' open' : ''}>
      <summary><span><strong>${text(finding.title)}</strong><small>${text(finding.period)}</small></span>
        <span class="badge ${text(finding.finding)}">${text(statusLabels[groupOf(finding)] || labels[finding.finding])}</span></summary>
      <div class="finding-detail"><strong class="citation">Lean result · ${text(labels[finding.finding])}</strong><p>${text(finding.explanation)}</p>
        <div class="rule-grid">${sourceTile(finding.higher, `${finding.higher.authority} · ${finding.id.startsWith('collections-') && finding.finding === 'compatible' ? 'Statutory limit' : finding.higherEffect}`)}
          ${sourceTile(finding.local, `${finding.local.authority} · ${finding.id.startsWith('collections-') ? 'Selected policy action' : finding.finding === 'review' ? 'Hypothetical application' : finding.localEffect}`)}</div>
        ${finding.holding || finding.support.length ? `<div class="rule-grid">${finding.holding ? sourceTile(finding.holding) : ''}
          ${finding.support.map((source) => sourceTile(source)).join('')}</div>` : ''}
        <h3 class="detail-heading">Scenario facts</h3>
        <ul>${finding.present.map((fact) => `<li>${text(fact)}</li>`).join('')}
          ${finding.absent.map((fact) => `<li>Excluded: ${text(fact)}</li>`).join('')}</ul>
        ${openQuestions(finding)}
      </div>
    </details>`).join('')}</div>`;
}

function reviewSummary(report) {
  const bucket = Object.values(report.summary);
  const total = (key) => nf.format(bucket.reduce((count, row) => count + (row[key] || 0), 0));
  const note = {
    'district area': 'The Regional Transportation District provisions distinguish at least half from less than half of a subdivided lot. See the transit parcel comparison in Outside scope.',
    'subsequent fiscal year': 'The clauses distinguish credits to the capital construction fund from transfers and expenditures out of it. See the capital fund comparison in Outside scope.',
    ballot: 'The conditions differ. A voter who cured a signature mismatch may be eligible even when another voter’s registration cannot be verified.',
    judge: 'The passages in Julien and Casper address different facts about bias. See the judicial disqualification entry in Outside scope.',
    license: 'The license type and eligibility conditions differ. This group includes alternative livestock farms, local permits and animal tags.'};
  return `<details class="review-panel">
    <summary>Wording review · ${nf.format(report.pairs)} pairs across ${report.groups.length} phrase groups</summary>
    <p>Scanned ${total('records')} published records. Lean parsed ${nf.format(report.fragments)} duty and prohibition fragments from ${total('matched')} records. It compared ${nf.format(report.keys)} distinct combinations of actor and action wording. ${report.within} pairs occur within a single record.</p>
    <p>Assuming every phrase applies at once, doing everything required would leave ${report.unmet} prohibition fragments unsatisfied. This text test deliberately ignores differences of scope. The groups below explain why the matched terms can have different meanings.</p>
    <p>Different wording can hide equivalent duties. The extractor can miss conditions, negation, exceptions and dates. Orders, earlier texts and repeated publications are included. No legal conclusion follows from the absence of a match.</p>
    ${report.groups.map((group) => `<details class="phrase-group">
      <summary>${text(group.actor)} · ${text(group.action)}</summary>
      <p>${text(note[group.actor] || 'Check operative definitions, dates and conditions before comparing the two excerpts.')}</p>
      ${group.rows.map((row) => `<article><strong>${text(row.authority)} · ${external(row.url,row.citation)}</strong>
        <p>${text(row.heading)}</p><blockquote>…${text(row.context)}…</blockquote></article>`).join('')}
    </details>`).join('')}
    <details class="phrase-group"><summary>Coverage by collection</summary>
    <table><thead><tr><th>Collection</th><th>Scanned</th><th>With fragments</th></tr></thead><tbody>
    ${Object.entries(report.summary).map(([name,counts]) => `<tr><td>${text(name)}</td><td>${nf.format(counts.records)}</td><td>${nf.format(counts.matched || 0)}</td></tr>`).join('')}
    </tbody></table></details></details>`;
}

function renderFindings(openId) {
  const filters = [['all', 'All'], ['direct', 'Municipal conflicts'], ['district', 'District conflicts'], ['collection', 'HOA conflicts'], ['gap', 'State floor gaps'],
    ['historical', 'Court holdings'], ['earlier', 'Earlier wording'], ['compatible', 'Compatible'], ['disjoint','Outside scope'], ['review', 'Needs review'], ['hoa','HOA'], ['school','School districts'], ['adu','Accessory units'], ['records','Records access'], ['meetings','HOA meetings'], ['rtd','RTD'], ['directives','Court directives']];
  const matches = (filter) => state.findings.filter((f) => filter === 'all' ||
    groupOf(f) === filter || (filter === 'hoa' && hoaCase(f)) || (filter === 'school' && f.id.startsWith('school-')) || (filter === 'adu' && f.id.startsWith('adu-')) || (filter === 'records' && f.id.includes('-records-')) ||
    (filter === 'meetings' && f.id.startsWith('hoa-meetings-')) ||
    (filter === 'rtd' && f.id.startsWith('rtd-')) ||
    (filter === 'directives' && f.id.startsWith('court-pause')));
  el('#finding-filters').innerHTML = filters.map(([id, label]) =>
    `<button type="button" data-finding-filter="${id}" aria-pressed="${state.findingFilter === id}">${label} · ${matches(id).length}</button>`).join('');
  const shown = matches(state.findingFilter).sort((a,b) => {
    const rank = (item) => filters.findIndex(([key]) => key === groupOf(item));
    return rank(a) - rank(b);
  });
  el('#all-findings').innerHTML = findingsHtml(shown, openId);
  if (openId) requestAnimationFrame(() => document.getElementById('finding-' + openId)?.scrollIntoView({block:'start'}));
}

function setupHOA(checks) {
  const groups = state.coverage.community.filter((x) => x.kind === 'hoa');
  el('#hoa-count').textContent = `${groups.reduce((n,x) => n + x.records,0)} public documents from ${groups.length} associations. Coverage is partial.`;
  el('#hoa-associations').innerHTML = groups.map((group) =>
    itemLink('#laws/hoa/' + group.id, group.name, `${group.records} documents${group.pending ? ' · ' + group.pending + ' pending' : ''}`)).join('');
  el('#hoa-cases').innerHTML = findingsHtml(state.findings.filter(hoaCase).sort((a,b) =>
    Number(groupOf(a) === 'earlier') - Number(groupOf(b) === 'earlier')), '', 'homeowner');
  const picker = el('#topic');
  const topicGroups = new Map();
  checks.forEach((check, index) => {
    const section = check.citation.split('38-33.3-')[1]?.split('(')[0];
    const label = ['308','310'].includes(section) ? 'Meetings and voting' : section === '317' ? 'Records and privacy' : /^38-33.3-106.5\([456]\)/.test(check.citation) ? 'Housing and development' : section?.startsWith('106') ? 'Home, yard and parking' :
      /[Ff]oreclos|[Pp]lan|[Pp]ayoff|installments/.test(check.title) ? 'Payment plans and foreclosure' : 'Fines, fees and collection';
    if (!topicGroups.has(label)) {
      const group = document.createElement('optgroup');
      group.label = label;
      topicGroups.set(label, group);
      picker.append(group);
    }
    topicGroups.get(label).append(new Option(check.title, String(index)));
  });
  const form = el('#hoa-facts');
  function update() {
    const check = checks[Number(picker.value)];
    const values = check.questions.map((_,i) => new FormData(form).get('q'+i));
    const missing = values.filter((v) => v === null).length;
    const index = values.reduce((n,v) => n*2 + Number(v),0);
    const result = el('#hoa-result');
    const applies = !missing && check.answers[index];
    result.className = missing ? 'pending' : applies ? 'applies' : 'review';
    result.textContent = missing ? `Choose Yes or No for ${missing} remaining ${missing === 1 ? 'fact' : 'facts'}.` :
      applies ? check.consequence : 'This test does not establish the protection. Other provisions may still apply.';
  }
  function render() {
    const check = checks[Number(picker.value)];
    form.innerHTML = check.questions.map((q,i) =>
      `<fieldset><legend>${text(q)}</legend><div>${['Yes','No'].map((value,j) =>
        `<label><input type="radio" name="q${i}" value="${1-j}"><span>${value}</span></label>`).join('')}</div></fieldset>`).join('');
    el('#hoa-source').innerHTML = external('https://olls.info/crs/crs2026-title-38.pdf','C.R.S. § '+check.citation.split(' and ')[0]) +
      (check.citation.includes('37-96.5') ? external('https://olls.info/crs/crs2026-title-37.pdf','C.R.S. § 37-96.5-103') : '') +
      (check.citation.includes('29-35') ? external('https://olls.info/crs/crs2026-title-29.pdf','C.R.S. § '+check.citation.split(' and ')[1]) : '') +
      '<button class="quiet-button" type="button" id="reset-hoa">Reset answers</button>';
    el('#reset-hoa').onclick = () => { form.reset(); update(); };
    update();
  }
  picker.onchange = render;
  form.onchange = update;
  render();
}

function heading(label, description, url, urlLabel) {
  return `<div class="library-head"><div><h2>${text(label)}</h2><p>${text(description)}</p></div>
    ${url ? `<span class="quiet-button">${external(url, urlLabel || 'Source')}</span>` : ''}</div>`;
}

const sourceCollections = [
  ['Colorado Court Rules', 'Colorado Court Rules and related judiciary materials.', 'https://content.leg.colorado.gov/agencies/office-legislative-legal-services/colorado-revised-statutes'],
  ['Colorado Supreme Court opinions', 'Published judicial opinions.', 'https://www.coloradojudicial.gov/supreme-court/opinions'],
  ['Prior Colorado session laws', 'General Assembly archive of prior editions.', 'https://content.leg.colorado.gov/agencies/office-legislative-legal-services/session-laws-archive'],
  ['Colorado Register', 'Notices of rulemaking and new and amended rules.', 'https://www.sos.state.co.us/CCR/RegisterHome.do'],
  ['Denver Charter and Code', 'City and County of Denver code publisher.', 'https://library.municode.com/co/denver/codes/code_of_ordinances'],
  ['Boulder County Land Use Code', 'County rules and regulations for land use.', 'https://bouldercounty.gov/property-and-land/land-use/planning/land-use-code/'],
  ['Boulder Valley School District board policies', 'School district policy catalog.', 'https://www.bvsd.org/about/board-of-education/policies'],
];

// ISO civil dates, with UTC arithmetic to avoid daylight saving transitions.
// Only the weekend offset comes from Lean. The calendar here supplies
// recurring holidays and user-specified closures for a conditional example.
const dayMs = 86400000;
const dateCode = (date) => new Date(date).toISOString().slice(0,10);
function parseDate(code) {
  const t = Date.parse(code+'T00:00:00Z');
  return /^\d{4}-\d{2}-\d{2}$/.test(code) && Number.isFinite(t) && dateCode(t) === code ? t : null;
}
function recurringHoliday(t) {
  const date = new Date(t);
  const m = date.getUTCMonth()+1, d = date.getUTCDate(), weekday = date.getUTCDay();
  const nth = Math.ceil(d/7);
  return ['1-1','6-19','7-4','11-11','12-25'].includes(m+'-'+d) ||
    (weekday === 1 && (([1,2].includes(m) && nth === 3) || (m === 5 && d+7>31) ||
                       ([9,10].includes(m) && nth === 1))) ||
    (weekday === 4 && m === 11 && nth === 4);
}
function deadline(record) {
  const start = parseDate(el('#period-start').value);
  if (start === null) return 'Choose the date of the triggering event above to test this time phrase.';
  const additional = el('#period-closed').value.trim().split(/[,\s]+/).filter(Boolean).map(parseDate);
  if (additional.includes(null)) return 'Enter valid additional holiday dates as YYYY-MM-DD.';
  const holiday = (t) => recurringHoliday(t) || additional.includes(t);
  const weekday = (new Date(start).getUTCDay()+6)%7;
  const nominal = start + record.days * dayMs;
  let end = start + record.offsets[weekday]*dayMs;
  for (let i=0; i<366; i++,end+=dayMs) {
    const wd = new Date(end).getUTCDay();
    if (wd===0 || wd===6 || holiday(end) || (wd===1 && holiday(end-dayMs))) continue;
    return 'Day '+record.days+' falls on '+dateCode(nominal)+'. Modeled end date · '+dateCode(end);
  }
  return 'No eligible end date was found in the supplied calendar.';
}

function periodControls() {
  return `<div class="period-controls">
    <label>Trigger date<input type="date" id="period-start"></label>
    <label>Other applicable holidays<input type="text" id="period-closed" placeholder="YYYY-MM-DD, YYYY-MM-DD"></label>
    <p>Assumes ${external('https://olls.info/crs/crs2026-title-02.pdf','C.R.S. § 2-4-108')} governs. The first day is excluded. Lean supplies the weekend adjustment. The browser adds recurring holidays and Sunday observance under ${external('https://olls.info/crs/crs2026-title-24.pdf','§ 24-11-101')} and any dates you enter. Verify one-off holidays, exceptions, court rules, filing times and the actual trigger before relying on a date.</p>
  </div>`;
}

async function openLibrary(collection, selectedTitle = '') {
  if (!Object.hasOwn(collections, collection)) collection = 'statutes';
  const revision = ++state.libraryRevision;
  el('#collections').innerHTML = Object.entries(collections).map(([key, label]) =>
    `<a href="#laws/${key}"${key === collection ? ' aria-current="page"' : ''}>${label}</a>`).join('');
  const selectedCollection = el('#collections [aria-current]');
  if (selectedCollection) el('#collections').scrollLeft = selectedCollection.offsetLeft - el('#collections').offsetLeft - 8;
  const main = el('#library-main');
  state.library = null;
  const assoc = collection === 'hoa';
  const ccioa = collection === 'ccioa';
  const periods = collection === 'periods';
  const refs = collection === 'references';
  const community = assoc || collection === 'community';
  const decisions = collection === 'decisions';
  const prior = collection === 'prior';
  const statute = collection === 'statutes' || collection === 'constitution';
  const session = collection === 'session';
  const local = ['boulder', 'bvsd'].includes(collection);
  const agency = collection === 'agencies';
  const municipal = collection === 'municipal';
  const supplements = {tribal: 'southern-ute', district: 'district-rules', court: 'court-orders', register: 'register'};
  const supplement = supplements[collection];
  const transcribed = refs || periods || community || ccioa || decisions || prior || statute || session || local || agency || municipal || Boolean(supplement);
  if (collection === 'sources') {
    main.innerHTML = heading(collections.sources, 'Public collections for continuing source research.') +
      sourceCollections.map(([name, description, url]) =>
        `<div class="law-row">${external(url, name)}<p>${text(description)}</p></div>`).join('');
    return;
  }
  const groups = community ? state.coverage.community.filter((x) => (x.kind === 'hoa') === assoc) :
    decisions ? state.coverage.decisions : prior ? state.coverage.prior : municipal ? state.coverage.local.filter((entry) => entry.records > 0).map((entry) =>
    ({...entry, datasetId: entry.id, id: `${entry.group}-${entry.id}`})) :
    collection === 'district' ? [{id: 'all', name: 'All district and utility collections'}, ...state.coverage.districts] :
    state.corpus.groups.filter((group) => statute && ((collection === 'constitution') === (group.id === '00')));
  const selected = groups.find(({id}) => id === selectedTitle) ?? groups[0];
  if (refs) {
    const data = await load('references');
    if (revision !== state.libraryRevision) return;
    main.innerHTML = heading(collections.references,
      `Lean checked ${nf.format(data.references)} section references in ${nf.format(data.records)} publication records. ${nf.format(data.marked.length)} have an explicit priority or exception phrase. Each match needs a reading of both provisions. The phrase alone cannot resolve a conflict.`);
    main.insertAdjacentHTML('beforeend', '<details class="review-panel"><summary>Three section pairs point both ways</summary><p>§ 29-4-227(2) changes the refund rule for § 39-26-703(2)(d) at the start of 2017. The two periods do not overlap.</p><p>§§ 42-4-309 and 42-4-310 cover inspection procedures and certificate duration. The matched version of § 309(3)(b) is marked effective July 1, 2027.</p><p>§§ 44-3-301 and 44-3-402 distinguish use of another licensee’s privileges from issuance of a permit. Their exceptions address different subsections.</p></details>');
  } else if (periods) {
    main.innerHTML = heading(collections.periods,
      'Search conditional time phrases by citation or topic. Confirm the operative language in the source. Some excerpts include exceptions, earlier versions or nonbinding statements.') + periodControls();
  } else if (ccioa) {
    main.innerHTML = heading(collections.ccioa, `${state.coverage.ccioa} records from Title 38, Article 33.3. Includes repeals and publication notes.`,
      'https://olls.info/crs/crs2026-title-38.pdf', 'Title 38');
  } else if (community || decisions || prior) {
    const note = assoc ? 'Private HOA instruments. Check effective dates and later amendments.' :
      decisions ? 'Court texts via Justia. Includes procedural orders and grants of review. Check disposition and subsequent history.' :
      prior ? `${nf.format(selected.textRecords ?? 0)} chapter texts imported from the University of Colorado archive. Remaining entries link to the legislature.` :
      'Published county, district, library and court documents. Verify OCR against the original.';
    main.innerHTML = heading(selected.name,
      `${nf.format(selected.records)} ${prior ? 'links' : 'texts'}${selected.pending ? ' · '+selected.pending+' pending' : ''}. ${note}`,
      selected.urls?.[0] ?? selected.url, 'Publisher');
  } else if (statute) {
    const description = `${nf.format(selected.sections)} published section records imported into Lean from this file.`;
    main.innerHTML = heading(collections[collection], description, selected.source, 'Publisher PDF');
  } else if (session) {
    main.innerHTML = heading(collections.session,
      `${state.session.chapters} chapter texts in Lean. ${state.session.pending ? state.session.pending + ' indexed chapters are awaiting text. ' : ''}Read the publisher PDFs for original formatting.`,
      state.session.source, 'Publisher index');
  } else if (local || supplement) {
    const descriptions = {
      court: 'Adopted rule-change orders from the Colorado Judicial Branch archive.',
      register: 'Adopted rule filings published after the source directory’s effective-date cutoff. Check each filing’s effective and expiration dates.',
    };
    main.innerHTML = heading(collections[collection],
      descriptions[collection] || 'Published documents with source links. Check OCR transcriptions against the original.',
      selected?.url, 'Publisher');
  } else if (agency) {
    const cutoff = state.coverage.ccrEffectiveThrough;
    main.innerHTML = heading(collections.agencies,
      `${nf.format(state.coverage.ccr.imported ?? 0)} current rule documents in Lean. ${cutoff ? `Publisher effective-date cutoff ${cutoff}.` : ''}`,
      'https://www.sos.state.co.us/CCR/Welcome.do', 'Secretary of State');
  } else if (municipal && selected) {
    main.innerHTML = heading(selected.name,
      `${nf.format(selected.records)} published provisions imported into Lean. ${selected.pending ? `${selected.pending} publisher items require review.` : ''}`,
      selected.url, 'Publisher code');
  } else {
    main.innerHTML = heading(collections[collection], 'Publisher links indexed from public sources.');
  }
  if (window.publisherEdition && !periods && !refs) {
    const fixed = {
      boulder: [['Boulder County ordinances', 'https://bouldercounty.gov/government/ordinances/']],
      bvsd: [['Boulder Valley School District', 'https://www.bvsd.org/about/board-of-education/policies']],
      tribal: [['Southern Ute tribal code', 'https://www.southernute-nsn.gov/government/tribal-code/']],
      court: [['Adopted court rule changes', 'https://www.coloradojudicial.gov/supreme-court/adopted-proposed-rule-changes?status_rule_change=adopted']],
      register: [['Colorado Register', 'https://www.sos.state.co.us/CCR/RegisterHome.do']],
      agencies: [['Colorado regulations', 'https://www.sos.state.co.us/CCR/NumericalDeptList.do']],
      ccioa: [['Colorado Common Interest Ownership Act in Title 38', 'https://olls.info/crs/crs2026-title-38.pdf']],
      session: [['2026 session laws', state.session.source]],
    };
    const rows = fixed[collection] || groups.filter(g => g.url || g.urls || g.source)
      .map(g => [g.name, g.url || g.urls?.[0] || g.source]);
    main.innerHTML = heading(collections[collection], 'Quick edition · Open a publisher for legal text. The full atlas includes offline search.') +
      (assoc || ccioa ? '<a href="#hoa" class="library-return">Check a state HOA protection →</a>' : '') +
      rows.sort((a,b) => Number(b[0] === selected?.name) - Number(a[0] === selected?.name))
        .map(([name, url]) => `<div class="law-row">${external(url, name)}</div>`).join('');
    return;
  }
  if (assoc || ccioa) main.insertAdjacentHTML('beforeend', '<a href="#hoa" class="library-return">Check a state HOA protection →</a>');
  main.insertAdjacentHTML('beforeend', `<div class="library-filters">${groups.length > 1 ? `<label class="sr-only" for="title-picker">${community || decisions || prior ? 'Choose a collection' : municipal ? 'Choose a local code' : collection === 'district' ? 'District or utility' : 'Statute title'}</label>
    <select id="title-picker" data-collection="${text(collection)}">${groups.map(({id, name}) => `<option value="${text(id)}"${id === selected.id ? ' selected' : ''}>${text(name)}</option>`).join('')}</select>` : ''}
    <label class="sr-only" for="law-query">Search this collection</label>
    <input type="search" id="law-query" disabled placeholder="${agency ? 'Search by CCR number, title, or department' : 'Search by citation, heading, or text'}"></div>
    <div id="library-rows"><p class="loading">Loading records…</p></div><div id="library-pages"></div>`);
  try {
    const sessionData = session ? await load('session-text') : null;
    const extra = community || decisions ? await load(`${community ? 'community' : 'decisions'}/${selected.id}`) : null;
    const records = extra ? [...extra.records,...extra.pending.map((r) => ({...r,issue:'Full text pending',method:'Source link only'}))] :
      refs ? (await load('references')).marked :
      periods ? await load('periods') :
      prior ? await load('prior/'+selected.id) :
      ccioa ? (await load('crs/38')).filter((r) => r.citation.startsWith('38-33.3-')) :
      statute ? await load(`crs/${selected.id}`) :
      agency ? (await load('ccr/index')).rules :
      municipal ? (selected ? (await load(`${selected.group}/${selected.datasetId}`)).records : []) :
      supplement ? (await load(supplement)).records.filter((record) =>
        collection !== 'district' || !selected || selected.id === 'all' || record.jurisdiction === selected.id) :
      session ? [...sessionData.chapters, ...sessionData.pending.map((chapter) => ({
        ...chapter, heading: 'Chapter text unavailable', method: 'Source link only',
      }))] :
      local ? await load('local-text').then((data) => [
        ...data.groups[collection],
        ...data.pending.filter((item) => item.group === collection).map((item) => ({
          ...item, citation: 'Source link only',
          heading: item.url.split('/').at(-1).replace(/\.pdf$/i, '').replaceAll('-', ' '),
          method: 'Text pending',
        })),
      ]) : (await load('catalog'))[collection];
    if (revision !== state.libraryRevision) return;
    state.library = {records, transcribed, query: '', page: 0};
    el('#law-query').disabled = false;
    renderLibraryRows();
  } catch {
    if (revision === state.libraryRevision) el('#library-rows').textContent = 'This collection could not be loaded.';
  }
}

function renderLibraryRows() {
  const {records, query, transcribed, page} = state.library;
  const terms = query.toLowerCase().trim().split(/\s+/).filter(Boolean);
  const matching = terms.length ? records.filter((record) => {
    const find = [record.citation, record.heading, record.text, record.phrase,record.description, record.method, record.department, record.date]
      .filter(Boolean).join(' ').toLowerCase();
    return terms.every((term) => find.includes(term));
  }).sort((first, second) => {
    const normalized = query.toLowerCase().trim().replace(/^§\s*/, '');
    const rank = (record) => {
      const citation = String(record.citation).toLowerCase().replace(/^§\s*/, '');
      if (citation === normalized) return 0;
      return String(record.heading).toLowerCase().includes(normalized) ? 1 : 2;
    };
    return rank(first) - rank(second);
  }) : records;
  const pageSize = 24;
  const shown = matching.slice(page * pageSize, (page + 1) * pageSize);
  el('#library-rows').innerHTML = shown.length ? shown.map((record) => transcribed ?
    `<details class="law-entry"${record.version && record.status === 'imported' ? ` data-rule-text="${text(record.id)}"` : ''}>
      <summary><span class="citation">${text(record.citation)}${record.offsets ? ' · '+Number(record.days)+' days' : ''}</span>${text(record.heading)}</summary>
      ${record.offsets ? `<p class="date-outcome">${text(deadline(record))}</p>` : ''}
       ${record.method || record.date || record.status ? `<p class="library-note">${text([record.status, record.date,
        record.expires ? `Expires ${record.expires}` : '', record.method].filter(Boolean).join(' · '))}</p>` : ''}
      ${record.description ? `<p class="library-note">${text(record.description)}</p>` : ''}
      ${record.url ? external(record.pdf ?? record.url, 'Original published document') : ''}
      ${record.archive ? external(record.archive, 'University of Colorado archive record') : ''}
      ${record.pdf ? external(record.url, record.archive ? 'Legislature’s chapter PDF' : 'Publisher version history') : ''}
      ${record.targetURL ? external(record.targetURL, 'Referenced statute · § '+record.target) : ''}
      <pre>${text(record.text || (record.target ? 'Open the original to review the scope of the cross-reference.' : record.offsets ? 'Open the linked title for the text of this time phrase.' : record.status === 'imported' ? 'Loading rule text…' :
        record.status === 'repealed' ? 'The publisher lists this rule as repealed.' :
        record.issue || 'The source link is available for this record.'))}</pre></details>` :
    `<div class="law-row"><span class="citation">${text(record.citation)}</span>${external(record.url, record.heading)}
      ${record.date || record.department || record.description ? `<p>${text(record.date ? `Effective date: ${record.date}` : (record.department || record.description))}</p>` : ''}</div>`).join('') :
    '<p class="soft-note">No records match this search.</p>';
  el('#library-pages').innerHTML = `<div class="pages"><button class="quiet-button" data-page="-1"${page === 0 ? ' disabled' : ''}>Previous</button>
    <span>${nf.format(matching.length)} records${shown.length ? ` · ${page + 1} of ${Math.ceil(matching.length / pageSize)} pages` : ''}</span>
    <button class="quiet-button" data-page="1"${(page + 1) * pageSize >= matching.length ? ' disabled' : ''}>Next</button></div>`;
}

function route() {
  const [section, tab = '', selectedTitle] = location.hash.slice(1).split('/');
  const active = ['map', 'laws', 'hoa', 'findings'].includes(section) ? section : 'map';
  for (const name of ['map', 'laws', 'hoa', 'findings']) {
    el(`#${name}-view`).hidden = active !== name;
    const nav = el(`[data-route="${name}"]`);
    if (active === name) nav.setAttribute('aria-current', 'page');
    else nav.removeAttribute('aria-current');
  }
  if (!tab || active !== 'findings') window.scrollTo(0,0);
  if (active === 'laws') openLibrary(tab, selectedTitle);
  if (active === 'findings') {
    if (tab) state.findingFilter = 'all';
    renderFindings(tab);
  }
  if (active === 'map' && tab) selectRegion(tab, {focus: true}).catch(showMapError);
}

function journey() {
  const search = el('#jurisdiction-search');
  const suggestions = el('#jurisdiction-results');
  function hideSearch() {
    suggestions.hidden = true;
    search.setAttribute('aria-expanded', 'false');
  }
  let searchRevision = 0;
  search.addEventListener('input', async () => {
    const revision = ++searchRevision;
    const query = search.value.trim().toLowerCase();
    if (!query) return hideSearch();
    try {
      const groups = await Promise.all(state.categories.layers.map(({id}) => layer(id)));
      if (revision !== searchRevision || document.activeElement !== search) return;
      const items = [...groups.flat()].filter((region) =>
        `${region.name} ${types[region.layer][0]} ${region.id}`.toLowerCase().includes(query))
        .sort((a, b) => Number(!displayName(a).toLowerCase().startsWith(query)) - Number(!displayName(b).toLowerCase().startsWith(query)));
      const results = items.slice(0, 9);
      suggestions.innerHTML = results.map((region) =>
        `<li><button data-region-link="${text(region.id)}">${text(displayName(region))}<small>${text(types[region.layer][0])}</small></button></li>`).join('') ||
        '<li class="empty-search">No jurisdictions found.</li>';
      suggestions.hidden = false;
      search.setAttribute('aria-expanded', 'true');
    } catch {
      suggestions.innerHTML = '<li class="empty-search">Search data could not be loaded.</li>';
      suggestions.hidden = false;
      search.setAttribute('aria-expanded', 'true');
    }
  });
  search.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') hideSearch();
    if (!suggestions.hidden && ['ArrowDown', 'Enter'].includes(event.key)) {
      event.preventDefault();
      if (event.key === 'Enter') suggestions.querySelector('button')?.click();
      else suggestions.querySelector('button')?.focus();
    }
  });
  suggestions.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') {
      hideSearch();
      search.focus();
    }
  });

  document.addEventListener('click', async (event) => {
    const target = event.target.closest('button');
    if (!event.target.closest('.detail-search')) hideSearch();
    if (!target) return;
    if (target.hasAttribute('data-methodology')) el('#methodology').showModal();
    if (target.hasAttribute('data-reset-region')) {
      state.region = null;
      state.county = null;
      state.activeLayer = 'county';
      el('#layer-picker').value = 'county';
      resetPosition();
      renderDetail();
      renderMap().catch(showMapError);
    }
    if (target.dataset.regionLink) {
      hideSearch();
      search.value = '';
      selectRegion(target.dataset.regionLink, {focus: true}).catch(showMapError);
    }
    if (target.dataset.overlap) showOverlap(target.dataset.overlap).catch(showMapError);
    if (target.dataset.findingFilter) {
      state.findingFilter = target.dataset.findingFilter;
      renderFindings();
      el(`[data-finding-filter="${state.findingFilter}"]`)?.focus();
    }
    if (target.dataset.page && state.library) {
      state.library.page += Number(target.dataset.page);
      renderLibraryRows();
    }
  });
  document.addEventListener('input', (event) => {
    if (['period-start','period-closed'].includes(event.target.id) && state.library) {
      const selected = all('#library-rows details').map(d => d.open);
      renderLibraryRows();
      all('#library-rows details').forEach((d,i) => { d.open = selected[i]; });
    }
    if (event.target.id === 'law-query' && state.library) {
      state.library.query = event.target.value;
      state.library.page = 0;
      renderLibraryRows();
    }
  });
  document.addEventListener('change', (event) => {
    if (event.target.id === 'title-picker') location.hash = `laws/${event.target.dataset.collection}/${event.target.value}`;
    if (event.target.id === 'layer-picker') {
      state.activeLayer = event.target.value;
      renderMap().catch(showMapError);
    }
  });
  el('#library-main').addEventListener('toggle', async (event) => {
    const details = event.target;
    const rule = details.dataset?.ruleText;
    if (!details.open || !rule || details.dataset.loaded) return;
    const body = details.querySelector('pre');
    try {
      body.textContent = (await load(`ccr/rule/${rule}`)).text;
      details.dataset.loaded = 'true';
    } catch {
      body.textContent = 'The rule text could not be loaded. Use the original published PDF.';
    }
  }, true);
  addEventListener('hashchange', route);
}

function mapEvents() {
  const map = el('#geography');
  const stage = el('#map-stage');
  const tooltip = el('#map-tooltip');
  const choose = (target) => {
    const id = target.closest('[data-region]')?.dataset.region;
    if (id) selectRegion(id).catch(showMapError);
  };

  el('#zoom-in').onclick = () => {
    state.zoom = Math.min(6, state.zoom * 1.45);
    setViewBox();
  };
  el('#zoom-out').onclick = () => {
    state.zoom = Math.max(1, state.zoom / 1.45);
    if (state.zoom === 1) resetPosition();
    else setViewBox();
  };
  el('#zoom-reset').onclick = resetPosition;
  map.addEventListener('keydown', (event) => {
    if (['Enter', ' '].includes(event.key)) {
      event.preventDefault();
      const id = event.target.dataset.region;
      choose(event.target);
      if (id) requestAnimationFrame(() => map.querySelector(`[data-region="${CSS.escape(id)}"]`)?.focus());
    }
  });
  map.addEventListener('pointermove', (event) => {
    const label = event.target.closest('[data-region]')?.getAttribute('aria-label');
    tooltip.hidden = !label || event.pointerType === 'touch';
    if (tooltip.hidden) return;
    const bounds = stage.getBoundingClientRect();
    tooltip.textContent = label;
    tooltip.style.left = `${Math.max(3, Math.min(event.clientX - bounds.left + 12, stage.clientWidth - tooltip.offsetWidth - 5))}px`;
    tooltip.style.top = `${Math.max(3, event.clientY - bounds.top - 29)}px`;
  });
  map.addEventListener('pointerleave', () => { tooltip.hidden = true; });
  let drag = null;
  let suppressClick = false;
  map.addEventListener('pointerdown', (event) => {
    if (event.button !== 0 || state.zoom === 1) return;
    drag = {x: event.clientX, y: event.clientY, cx: state.cx, cy: state.cy, started: false};
  });
  addEventListener('pointermove', (event) => {
    if (!drag) return;
    const dx = event.clientX - drag.x;
    const dy = event.clientY - drag.y;
    if (!drag.started && Math.hypot(dx, dy) < 5) return;
    drag.started = true;
    const scale = map.getScreenCTM().a;
    state.cx = drag.cx - dx / scale;
    state.cy = drag.cy - dy / scale;
    setViewBox();
  });
  const release = () => {
    if (!drag) return;
    suppressClick = drag.started;
    drag = null;
    setTimeout(() => { suppressClick = false; }, 0);
  };
  addEventListener('pointerup', release);
  addEventListener('pointercancel', release);
  map.addEventListener('click', (event) => {
    if (!suppressClick) choose(event.target);
  });
}

function showMapError(error) {
  console.error(error);
  el('#map-instruction').textContent = 'This map layer could not be loaded. Try a different layer or reload.';
}

async function initialize() {
  try {
    [state.categories, state.corpus, state.findings, state.session, state.coverage] = await Promise.all([
      load('map/index'), load('crs/index'), load('findings'), load('session-index'), load('coverage'),
    ]);
    setupHOA(await load('hoa-checks'));
    const report = await load('screen');
    if (report.fragments) el('#wording-review').innerHTML = reviewSummary(report);
    for (const finding of state.findings) {
      for (const id of finding.jurisdictions.filter((value) => value !== '08')) {
        state.casesByRegion.set(id, [...(state.casesByRegion.get(id) ?? []), finding]);
      }
    }
    el('#layer-picker').innerHTML = state.categories.layers.map(({id, name}) =>
      `<option value="${text(id)}">${text(name)}</option>`).join('');
    const mapped = Object.fromEntries(state.categories.layers.map(({id, count}) => [id, count]));
    el('#metrics').innerHTML = [
      [mapped.county, 'Counties mapped'],
      [mapped.place, 'Municipalities mapped'],
      [state.corpus.sections, 'Constitution and statute records'],
      [state.findings.length, 'Lean-checked comparisons'],
    ].map(([value, label]) => `<div class="metric"><span class="metric-value">${nf.format(value)}</span><span class="metric-label">${label}</span></div>`).join('');
    el('#featured-findings').innerHTML = findingsHtml(state.findings.filter((finding) => ['direct', 'collection', 'gap'].includes(groupOf(finding))).slice(0,4), '', 'featured');
    resetPosition();
    journey();
    mapEvents();
    renderDetail();
    route();
    renderMap().catch(showMapError);
  } catch (error) {
    showMapError(error);
    el('#jurisdiction-detail').textContent = 'The atlas data could not be loaded. Reload the page to retry.';
  }
}

initialize();
