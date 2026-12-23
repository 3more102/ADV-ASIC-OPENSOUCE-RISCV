from pathlib import Path
import fitz
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit
pdfmetrics.registerFont(TTFont('D','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'))
pdfmetrics.registerFont(TTFont('DB','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'))
base=Path('cumulative_sources'); out=Path('cumulative_output'); name='Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf'; W,H=A4
cover=out/'cover.pdf'; c=canvas.Canvas(str(cover),pagesize=A4)
def text(x,y,s,size=10,bold=False,col='#16364D'):
 c.setFillColor(HexColor(col));c.setFont('DB' if bold else 'D',size);c.drawString(x,H-y,s)
def para(y,s,size=10,lead=15,x=38,width=519):
 for l in simpleSplit(s,'D',size,width):text(x,y,l,size);y+=lead
 return y
c.setFillColor(HexColor('#112C43'));c.rect(0,H-230,W,230,fill=1,stroke=0)
text(38,42,'NANENG 501 / 439  |  ENGINEERING PROJECT',10,True,'#80D8D0')
text(38,92,'RISC-V',38,True,'#FFFFFF');text(38,137,'ASIC vs FPGA',31,True,'#FFFFFF');text(38,167,'Open-source timing optimization',15,False,'#D0EDF0');text(38,207,'Omar Islam  |  [student ID omitted]  |  23 December 2026',10,True,'#FFFFFF')
text(38,265,'CURRENT VERIFIED INDEPENDENT CORE',10,True,'#008888')
for x,head,num,detail in [(38,'ASIC · EXTRACTED TT','585 MHz','Setup/hold pass; DRT and electrical violations zero (TT).'),(302,'FPGA · INTERNAL SETUP','118.55 MHz','Strict 115 MHz target passes; 120 MHz fails.')]:
 c.setFillColor(HexColor('#EAF4F5'));c.roundRect(x,H-390,255,106,8,fill=1,stroke=0);text(x+11,305,head,9,True);text(x+11,342,num,23,True,'#037D80');para(360,detail,8.7,12,x+11,232)
y=419;text(38,y,'How to read this single cumulative report',15,True);y+=25
for s in ['Part I · pp. 2–6: Independently authored RV32I core; architecture, eight timing optimization variants, functional verification, ASIC post-route SPEF timing, FPGA place-and-route, and replay instructions.','Part II · pp. 7–11: Prior assigned-core commercial-tool history and earlier open-source neutral fixtures. Retained as evidence, not interchangeable with Part I.','Part III · pp. 12–13: New, tested optimization cycles are appended in this same document. Prior results and rejected candidates remain visible.']:
 y=para(y,s,10,15)+12
text(38,y+4,'Interpretation',12,True);y=para(y+24,'Independent core measurements are not a claim of timing closure on the original assigned RTL, fabrication signoff, or FPGA board validation. The separately authored source was selected by the user.','#' if False else 9.8,14)+12
text(38,y,'Design validation: 400,128 register assertions • 46 audited FPGA route reports',9.2,True)
text(38,804,'Consolidated edition | Rev10 | Preserve original evidence and scope labels',8,False,'#456575');c.showPage();c.save()
d=fitz.open(str(cover)); part1=fitz.open(str(base/'Omar_Islam_Independent_RISCV_ASIC_FPGA_Timing.pdf')); part2=fitz.open(str(base/name));d.insert_pdf(part1);d.insert_pdf(part2); d.insert_pdf(fitz.open(str(out/"cycle2.pdf")))
d.set_toc([[1,'Report overview',1],[1,'Part I — Independent open-source RV32I core',2],[2,'Design evolution and verification',3],[2,'ASIC physical implementation',4],[2,'FPGA physical timing',5],[2,'Results, limitations and replay',6],[1,'Part II — Historical assigned core and neutral fixtures',7],[2,'Assigned ASIC timing history',8],[2,'Assigned FPGA timing and resources',9],[2,'Neutral open-source physical evidence',10],[2,'Prior validation and next steps',11],[1,'Part III — Latest measured optimization cycle',12],[2,'Physical evidence and FPGA tuning',13]])
d.set_metadata({'title':'RISC-V ASIC vs FPGA — cumulative timing optimization','author':'Omar Islam','subject':'Open-source implementation, timing and physical evidence','keywords':'RISC-V, ASIC, FPGA, OpenROAD, Yosys, nextpnr'})
# Keep previous page footers verbatim, add overall page numbers in unused bottom margin.
for n,p in enumerate(d):p.insert_text((p.rect.width-71,p.rect.height-7),f'Page {n+1} / {len(d)}',fontsize=6.6,fontname='helv',color=(.20,.35,.45))
d.save(str(out/name),garbage=4,deflate=True)
assert len(d)==13
for n in range(13):
 textp=d[n].get_text(); assert textp.strip() and f'Page {n+1} / 13' in textp
 d[n].get_pixmap(matrix=fitz.Matrix(.67,.67),alpha=False).save(str(out/f'preview-{n+1:02}.png'))
from PIL import Image,ImageOps,ImageDraw
ims=[Image.open(out/f'preview-{i+1:02}.png').convert('RGB') for i in range(13)]
width,height=ims[0].size; tile=Image.new('RGB',(width*3,height*5),'#ddd')
for i,img in enumerate(ims):tile.paste(img,((i%3)*width,(i//3)*height))
tile.save(out/'contact.png')
print(out/name, (out/name).stat().st_size,len(d))
