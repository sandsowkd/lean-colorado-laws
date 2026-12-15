"""Exercise the actual interface on loopback, including self-contained HTML. Requires Playwright and Chromium."""
from pathlib import Path
from playwright.sync_api import expect, sync_playwright
from argparse import ArgumentParser
import json
import shutil

args=ArgumentParser(description=__doc__)
args.add_argument('address',help='HTML file or local URL')
args.add_argument('--shots',type=Path)
opts=args.parse_args()
standalone=not opts.address.startswith('http')
if standalone:
    from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
    import threading, atexit
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path!='/':
                self.send_error(404)
                return
            file=Path(opts.address)
            self.send_response(200)
            self.send_header("Content-Type","text/html; charset=utf-8")
            self.send_header("Content-Length",str(file.stat().st_size))
            self.end_headers()
            with file.open('rb') as stream:shutil.copyfileobj(stream,self.wfile)
    server=ThreadingHTTPServer(('127.0.0.1',0),Handler)
    threading.Thread(target=server.serve_forever,daemon=True).start()
    atexit.register(server.shutdown)
    base=f'http://127.0.0.1:{server.server_port}/'
else:
    base=opts.address
data=Path(__file__).resolve().parents[1]/'web/data'
findings=json.loads((data/'findings.json').read_text())
topics=json.loads((data/'hoa-checks.json').read_text())
expect.set_options(timeout=25000)

with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path=shutil.which('chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
    errors=[]
    def open_page(width,height):
        p=browser.new_page(viewport={'width':width,'height':height})
        p.on('pageerror',lambda e:errors.append(str(e)))
        if standalone:
            p.on('request',lambda req:errors.append('External request '+req.url) if req.url.startswith('http') and req.url!=base else None)
        p.goto(base,wait_until='domcontentloaded',timeout=120000)
        expect(p.locator('#geography path.region')).to_have_count(64)
        return p
    def route(url):
        page.evaluate('target=>location.hash=target',url)
        page.wait_for_timeout(80)
    def shot(name):
        if opts.shots:
            opts.shots.mkdir(parents=True,exist_ok=True)
            page.screenshot(path=opts.shots/(name+'.png'))
    def layout():
        assert page.evaluate('document.documentElement.scrollWidth <= innerWidth'),page.url
    page=open_page(1440,1040)
    layout()
    shot('atlas')
    page.locator('[data-route=hoa]').click()
    expect(page.locator('#topic option')).to_have_count(len(topics))
    expect(page.locator('#hoa-associations a')).to_have_count(6)
    for i,answer in enumerate(['Yes','Yes','No']):
        page.locator('#hoa-facts fieldset').nth(i).get_by_text(answer,exact=True).click()
    expect(page.locator('#hoa-result')).to_have_class('applies')
    shot('hoa')
    page.locator('#hoa-facts fieldset').nth(2).get_by_text('Yes',exact=True).click()
    expect(page.locator('#hoa-result')).to_have_class('review')
    page.locator('#topic').select_option(index=9)
    expect(page.locator('#hoa-source a')).to_have_count(2)
    expect(page.locator('#hoa-result')).to_have_class('pending')
    page.locator('#topic').select_option(label='Interest above 8% per year')
    for i in range(2):
        page.locator('#hoa-facts fieldset').nth(i).get_by_text('Yes',exact=True).click()
    expect(page.locator('#hoa-result')).to_contain_text('may not charge')
    page.locator('#topic').select_option(label='Foreclosure for fines alone')
    for i in range(2):
        page.locator('#hoa-facts fieldset').nth(i).get_by_text('Yes',exact=True).click()
    expect(page.locator('#hoa-result')).to_contain_text('may not foreclose')
    page.locator('#topic').select_option(label='New restriction on middle housing')
    for i,answer in enumerate(['Yes','Yes','Yes','No']):
        page.locator('#hoa-facts fieldset').nth(i).get_by_text(answer,exact=True).click()
    expect(page.locator('#hoa-result')).to_have_class('applies')
    page.locator('#hoa-facts fieldset').nth(3).get_by_text('Yes',exact=True).click()
    expect(page.locator('#hoa-result')).to_have_class('review')
    page.locator('#topic').select_option(label='Accessory unit at a detached home')
    expect(page.locator('#hoa-source a')).to_have_count(2)
    page.locator('#topic').select_option(label='Copy charge above the estimate')
    for i,answer in enumerate(['Yes','Yes','No']):
        page.locator('#hoa-facts fieldset').nth(i).get_by_text(answer,exact=True).click()
    expect(page.locator('#hoa-result')).to_contain_text('estimated cost')
    page.locator('#hoa-facts fieldset').nth(2).get_by_text('Yes',exact=True).click()
    expect(page.locator('#hoa-result')).to_have_class('review')
    page.locator('#topic').select_option(label='Secret ballots in contested board elections')
    for i,answer in enumerate(['Yes','No','No']):
        page.locator('#hoa-facts fieldset').nth(i).get_by_text(answer,exact=True).click()
    expect(page.locator('#hoa-result')).to_contain_text('must use secret ballots')
    page.locator('#hoa-associations a[href$="/gvr"]').click()
    if page.evaluate('!!window.publisherEdition'):
        expect(page.locator('#library-main .law-row').first).to_contain_text('Green Valley Ranch')
        for name in ['statutes','constitution','tribal','district','agencies','session','ccioa','community','decisions','municipal','prior','boulder','bvsd','court','register']:
            route('laws/'+name)
            expect(page.locator('#library-main .law-row a').first).to_be_visible()
        route('map/school-0805370')
        expect(page.locator('#jurisdiction-detail')).to_contain_text('age six')
    else:
        expect(page.locator('#library-main h2')).to_contain_text('Green Valley Ranch')
        page.locator('#law-query').fill('45 days')
        expect(page.locator('.law-entry').first).to_be_visible()
        route('laws/ccioa')
        expect(page.locator('#library-pages')).to_contain_text('84 records')
        page.locator('#law-query').fill('38-33.3-106.5')
        expect(page.locator('.law-entry').first).to_contain_text('Prohibitions contrary')
        route('map/08035')
        expect(page.locator('#detail-title')).to_contain_text('Douglas County')
        expect(page.locator('#jurisdiction-detail')).to_contain_text('Highlands Ranch Community Association')
        route('map/school-0803990')
        expect(page.locator('#jurisdiction-detail')).to_contain_text('Poudre School District')
        page.locator('#jurisdiction-detail a[href$="/poudre"]').click()
        page.locator('#law-query').fill('Policy ADC')
        expect(page.locator('.law-entry').first).to_contain_text('Tobacco-Free')
        for key,title in [('community/stvrain','St. Vrain'),('community/directives','Chief Justice Directives'),('community/rtdboard','Regional Transportation District'),('decisions/SC2025','Supreme Court'),
                ('decisions/CA2026','Court of Appeals'),('prior/2025a','2025 Regular'),('municipal/municipal-NO7219','Northglenn'),
                ('tribal','Southern Ute'),('register','Register'),('court','court orders'),('district','utility rules')]:
            route('laws/'+key)
            expect(page.locator('#library-main h2')).to_contain_text(title)
            expect(page.locator('.law-entry').first).to_be_visible()
        route('laws/prior/2025a')
        page.locator('#law-query').fill('HB25-1001')
        entry=page.locator('.law-entry').first
        entry.locator('summary').click()
        expect(entry.locator('pre')).to_contain_text('CHAPTER 228')
        expect(entry.get_by_text('University of Colorado archive record')).to_be_visible()
        route('laws/community/directives')
        page.locator('#law-query').fill('26-02')
        entry=page.locator('.law-entry').first
        entry.locator('summary').click()
        expect(entry.locator('pre')).to_contain_text('December 15, 2026')
        route('laws/agencies')
        page.locator('#law-query').fill('1 CCR 101-1 fiscal rules')
        entry=page.locator('.law-entry').first
        entry.locator('summary').click()
        expect(entry.locator('pre')).not_to_have_text('Loading rule text…')
        assert len(entry.locator('pre').inner_text())>10000
    route('laws/references')
    page.locator('#law-query').fill('Notwithstanding')
    expect(page.locator('.law-entry').first).to_contain_text('Notwithstanding')
    expect(page.locator('#library-rows a[href*="crs2026-title"]').first).to_have_attribute('target','_blank')
    route('laws/periods')
    page.locator('#law-query').fill('1-1-107')
    page.locator('#period-start').fill('2027-01-15')
    page.locator('#library-rows summary').first.click()
    expect(page.locator('.date-outcome').first).to_contain_text('2027-01-19')
    page.locator('#period-closed').fill('2027-01-19')
    expect(page.locator('.date-outcome').first).to_contain_text('2027-01-20')
    expect(page.locator('.date-outcome').first).to_be_visible()
    shot('periods')
    route('findings')
    expect(page.locator('#all-findings details')).to_have_count(len(findings))
    page.locator('[data-finding-filter=direct]').click()
    expect(page.locator('#all-findings details')).to_have_count(6)
    page.locator('#all-findings summary').first.click()
    shot('register')
    page.locator('[data-finding-filter=collection]').click()
    expect(page.locator('#all-findings details')).to_have_count(6)
    page.locator('#finding-collections-castle-interest summary').click()
    expect(page.locator('#finding-collections-castle-interest')).to_contain_text('24%')
    shot('collections')
    page.locator('[data-finding-filter=district]').click()
    expect(page.locator('#all-findings details')).to_have_count(1)
    page.locator('#finding-school-records-poudre summary').click()
    expect(page.locator('#finding-school-records-poudre')).to_contain_text('267 pages')
    shot('district')
    page.locator('[data-finding-filter=records]').click()
    expect(page.locator('#all-findings details')).to_have_count(12)
    page.locator('#finding-hoa-records-central summary').click()
    evidence=page.locator('#finding-hoa-records-central .model-questions')
    evidence.locator('select').select_option(label='Yes')
    expect(evidence.locator('output')).to_contain_text('conflict')
    evidence.locator('select').select_option(label='No')
    expect(evidence.locator('output')).to_contain_text('outside')
    page.locator('[data-finding-filter=school]').click()
    expect(page.locator('#all-findings details')).to_have_count(15)
    page.locator('#finding-school-vrain-notice summary').click()
    expect(page.locator('#finding-school-vrain-notice')).to_contain_text('age six')
    page.locator('[data-finding-filter=adu]').click()
    expect(page.locator('#all-findings details')).to_have_count(8)
    page.locator('#finding-adu-joint summary').click()
    expect(page.locator('#finding-adu-joint')).to_contain_text('simultaneous-construction')
    page.locator('#finding-adu-parking-question summary').click()
    panel=page.locator('#finding-adu-parking-question .model-questions')
    panel.locator('select').select_option(label='No')
    expect(panel.locator('output')).to_contain_text('conflict')
    panel.locator('select').select_option(label='Yes')
    expect(panel.locator('output')).to_contain_text('outside')
    panel.locator('select').select_option(label='Unknown')
    expect(panel.locator('output')).to_contain_text('Choose')
    route('findings/aurora-commissioners')
    expect(page.locator('#finding-aurora-commissioners')).to_have_attribute('open','')
    page.locator('#wording-review > details > summary').click()
    expect(page.locator('#wording-review')).to_contain_text('ballot')
    page.locator('[data-finding-filter=disjoint]').click()
    expect(page.locator('#all-findings details')).to_have_count(10)
    page.locator('#finding-rtd-share summary').click()
    expect(page.locator('#finding-rtd-share')).to_contain_text('Exactly half')
    expect(page.locator('#wording-review')).to_contain_text('capital construction fund')
    page.locator('[data-finding-filter=directives]').click()
    expect(page.locator('#all-findings details')).to_have_count(3)
    page.locator('#finding-court-pause summary').click()
    expect(page.locator('#finding-court-pause')).to_contain_text('December 15, 2026')
    question=page.locator('#finding-court-pause select')
    question.select_option(label='Yes')
    expect(page.locator('#finding-court-pause output')).to_contain_text('conflict')
    page.locator('[data-finding-filter=meetings]').click()
    expect(page.locator('#all-findings details')).to_have_count(7)
    page.locator('#finding-hoa-meetings-woodmoor-special summary').click()
    expect(page.locator('#finding-hoa-meetings-woodmoor-special')).to_contain_text('25% minimum')
    assert not errors,errors
    page.close()
    page=open_page(390,844)
    for part in ['map','hoa','laws/hoa/hrca','laws/periods','laws/decisions/CA2026','findings','findings/gvr-old-signs']:
        route(part)
        layout()
        if part=='hoa':shot('mobile')
    page.locator('[data-finding-filter=directives]').click()
    expect(page.locator('#all-findings details')).to_have_count(3)
    page.locator('#finding-court-pause summary').click()
    expect(page.locator('#finding-court-pause')).to_contain_text('December 15, 2026')
    question=page.locator('#finding-court-pause select')
    question.select_option(label='Yes')
    expect(page.locator('#finding-court-pause output')).to_contain_text('conflict')
    page.locator('[data-finding-filter=meetings]').click()
    expect(page.locator('#all-findings details')).to_have_count(7)
    page.locator('#finding-hoa-meetings-woodmoor-special summary').click()
    expect(page.locator('#finding-hoa-meetings-woodmoor-special')).to_contain_text('25% minimum')
    assert not errors,errors
    browser.close()
    print('Passed desktop and mobile map, HOA checker, community sources, prior sessions, courts, restrictions, filtering, offline data and review queue.')
