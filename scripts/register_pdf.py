"""Make a compact, linked PDF from the Lean scenario exports. Requires reportlab."""
from pathlib import Path
import argparse
from html import escape
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph
from report import group, read

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('out',type=Path)
args=parser.parse_args()
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
for family in ['Sans','Serif']:
    for weight in ['Regular','Bold']:
        face='Atlas'+family+('Bold' if weight=='Bold' else '')
        path=Path('/usr/share/fonts/truetype/liberation')/('Liberation'+family+'-'+weight+'.ttf')
        pdfmetrics.registerFont(TTFont(face,str(path)))
        pdfmetrics.registerFontFamily(face,normal=face,bold=face)
pdf=Canvas(str(args.out),pagesize=(612,792),pageCompression=1)
pdf.setTitle('Colorado Law Atlas | Conflict register')
pdf.setAuthor('Colorado Law Atlas')
green='#254f40'
ink='#20352e'
gray='#4d625b'
rust='#984628'
rules='#d7dfd6'
x=42
width=528
findings=read('findings')
screen=read('screen')
cats=[
 ('direct','Conditional municipal conflicts','If state law controls and the locality applies the quoted restriction, the modeled duties conflict. The analysis does not determine enforceability.'),
 ('school','School district conflicts','The charge and unit cost in this example are hypothetical. Check the governing fee law, the district’s current schedule and the actual bill.'),
 ('collection','Conditional HOA conflicts','Each example assumes the state provision governs and the association applies the wording as described. Posted documents can be replaced. No current enforcement is established.'),
 ('gap','Smoking rules below the state floor','State law still prohibits the modeled smoking. A municipal exception can leave a gap even when it creates no right to smoke.'),
 ('holding','Court findings','Read each decision under the law then in effect. The three sentencing scenarios come from a single decision. The Aurora housing ruling is unpublished.'),
 ('older','Older HOA language','These are comparisons of earlier wording against later law. Both examples have newer resolutions on the same subject.'),
 ('review','Questions for review','The text alone does not establish what happens in practice. Check amendments, exemptions and any specific rule relied upon in practice.'),
 ('disjoint','Different scopes','The conditions that would trigger one of the two rules are absent from the example.'),
 ('compatible','Compatible applications','Both rules can be followed on the listed assumptions. These examples leave other fact patterns open.')]

def line(y):
    pdf.setStrokeColor(HexColor(rules))
    pdf.line(x,y,570,y)

def text(x,y,value,size=10,font='AtlasSans',color=ink):
    pdf.setFillColor(HexColor(color))
    pdf.setFont(font,size)
    pdf.drawString(x,y,value)

def para(y,value,size=10,color=ink,font='AtlasSans',offset=0,w=None):
    style=ParagraphStyle('body',fontName=font,fontSize=size,leading=size*1.34,textColor=HexColor(color),splitLongWords=True)
    p=Paragraph(value,style)
    _,height=p.wrap(w or width-offset,760)
    p.drawOn(pdf,x+offset,y-height)
    return y-height

def header():
    pdf.setFillColor(HexColor(green))
    pdf.rect(0,785,612,7,stroke=0,fill=1)
    text(x,751,'COLORADO LAW ATLAS',10,'AtlasSansBold',green)
    text(463,751,'15 DECEMBER 2026',9,'AtlasSansBold',gray)
    line(739)
    line(46)
    text(x,29,'Lean 4.19.0   /   Scenario review   /   Source links open the publisher',8.5,'AtlasSans',gray)
    text(545,28,'%02d'%pdf.getPageNumber(),10,'AtlasSansBold',green)

def link(src):
    return '<a href="'+escape(src['url'],quote=True)+'" color="'+green+'"><u>'+escape(src['citation'])+'</u></a>'

def title(value):
    text(x,691,value,31,'AtlasSerif',green)

header()
title('Colorado conflict register')
y=para(672,'Which local rules differ from state law?',18,ink,'AtlasSansBold')
y=para(y-8,'Three occupancy limits, two accessory dwelling rules, Vail’s bag fee split, a school district copying charge, five HOA collection or fine scenarios and one HOA meeting threshold conflict if the cited terms apply and state law governs.',11,gray)
y-=20
for key,label,_ in cats:
    count=sum(group(r)==key for r in findings)
    line(y)
    text(x+2,y-23,str(count),16,'AtlasSerifBold',rust if key in ('direct','school','gap','collection') else green)
    text(x+43,y-21,label,10.5,'AtlasSansBold',ink)
    text(482,y-21,'View section  >',9,'AtlasSans',green)
    pdf.linkRect('',key,(x,y-29,570,y),relative=0,thickness=0)
    y-=29
line(y)
y=para(y-24,'How to read the findings',16,green,'AtlasSerifBold')
y=para(y-6,f'Lean checked {len(findings)} scenarios under the stated readings and assumptions. A conflict does not, by itself, establish preemption or an enforceable claim. Historical court findings use the cited holdings as inputs. Prior wording can remain online after a replacement takes effect.',10.5,gray)
y=para(y-14,'HOA coverage',16,green,'AtlasSerifBold')
y=para(y-5,f'The atlas includes 115 documents from six associations, 84 Common Interest Ownership Act records and {len(read("hoa-checks"))} interactive state protection tests. A county location cannot establish HOA membership or which covenant applies to a property.',10.5,gray)
y=para(y-15,'How much was screened',16,green,'AtlasSerifBold')
count=sum(x['records'] for x in screen['summary'].values())
y=para(y-5,f"The text pass examined {count:,} published records and parsed {screen['fragments']:,} fragments. Its {screen['pairs']} opposite-wording pairs concerned ballots, licensing, judicial bias, fund transfers and district boundaries. Different conditions explain these matches. Statewide coverage remains incomplete.",10.5,gray)
assert y>50,y
pdf.showPage()
for key,label,desc in cats:
    entries=[r for r in findings if group(r)==key]
    def newpage(first):
        header()
        if first:
            pdf.bookmarkPage(key)
            pdf.addOutlineEntry(label,key)
        title(label)
        return para(673,desc,10,gray)-16
    y=newpage(True)
    for i,f in enumerate(entries):
        # Measure blocks before drawing to prevent orphaned links or split scenarios.
        refs=[f['higher'],f['local']]+([f['holding']] if f['holding'] else [])+f['support']
        lines=[(escape(f['title']),12,ink,'AtlasSansBold',4),
               (escape(f['period']),9,rust,'AtlasSansBold',6),
               (escape(f['explanation']),10,ink,'AtlasSans',6),
               (' &nbsp; / &nbsp; '.join(link(src) for src in refs),9,green,'AtlasSans',9)]
        height=0
        for val,size,color,font,pad in lines:
            p=Paragraph(val,ParagraphStyle('measure',fontName=font,fontSize=size,leading=size*1.34))
            height+=p.wrap(width-32,720)[1]+pad
        if y-height<72:
            pdf.showPage()
            y=newpage(False)
        line(y)
        text(x,y-23,'%02d'%(i+1),12,'AtlasSerifBold',green)
        y-=10
        for val,size,color,font,pad in lines:
            y=para(y,val,size,color,font,32)-pad
        assert y>46,(key,y)
        y-=6
    pdf.showPage()
header()
title('Cross-reference review')
refs=read('references')
terms=read('periods')
y=para(669, f"Of {refs['references']:,} explicit references, {refs['counts']['unique']:,} matched one statutory record by number, {refs['counts']['multiple']} matched more than one and {refs['counts']['unmatched']:,} had no exact match. A number can be historical or part of a grouped repeal. Exact matches still need a date and scope check.",11,gray)
y=para(y-19,'Three pairs with priority wording in both directions',16,green,'AtlasSerifBold')
y=para(y-8,f"Lean classified {len(refs['marked']):,} adjacent exception or priority phrases. The cited text may give one rule priority over another only in certain circumstances. The following three pairs require review at the subsection level.",10.5,gray)
for label,description,links in [
 ('Housing authority tax refunds', 'A 2016 exception and the procedure from January 2017 concern different filing periods. See the refund comparison in Different scopes.', [('29','§ 29-4-227(2)'),('39','§ 39-26-703(2)(d)')]),
 ('Vehicle inspection', 'Inspection procedures and the duration of an emissions certificate raise different questions. The matched version of § 42-4-309(3)(b) is marked effective July 1, 2027.', [('42','§§ 42-4-309 and 42-4-310')]),
 ('Alcohol licenses', 'The restrictions on using another licensee’s privileges and the conditions on issuing a location permit refer to different subsections.', [('44','§§ 44-3-301 and 44-3-402')])]:
    line(y-12)
    y=para(y-25,label,12,ink,'AtlasSansBold')
    y=para(y-4,description,10.5,gray)
    y=para(y-4,' &nbsp; / &nbsp; '.join(link({'url':'https://olls.info/crs/crs2026-title-'+n+'.pdf','citation':t}) for n,t in links),10,green)
y=para(y-26,'Statutory time periods',16,green,'AtlasSerifBold')
y=para(y-5,f"The date tool covers {len(terms):,} positive day counts from {len(set(r['citation'] for r in terms)):,} statutory citations. Lean and Python agreed on {len(terms)*7:,} weekday offsets before holidays. The browser adds recurring holidays and dates supplied by the reader. Verify the governing rule and trigger independently.",10.5,gray)
assert y>50,y
pdf.showPage()
pdf.save()
