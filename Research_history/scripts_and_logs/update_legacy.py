import fitz,json,pathlib
s=pathlib.Path('../riscv-sequential-gate/report/validated8/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf')
d=fitz.open(s)
for p in d:
 p.add_redact_annot(fitz.Rect(449,18,563,35),fill=(1,1,1));p.apply_redactions(images=0,graphics=1,text=0)
 # Helvetica fits prior revision header.
 label='23 DEC 2026 · REV 9'; p.insert_text((559-fitz.get_text_length(label,fontname='helv',fontsize=8),30),label,fontsize=8,fontname='helv',color=(.28,.39,.48))
summary=json.load(open('summary.json'));v=summary['variants'];best=max(v,key=lambda k:v[k]['fpga']['best_any'] or 0)
f=v[best]['fpga']['best_any'];a=v['fast']['joint_global_best_mhz'] or 575
p=d[0]
p.draw_rect(fitz.Rect(36,771,559,798),color=None,fill=(.91,.96,.96),overlay=True)
peak=max([x['asic']['best_mhz'] or 0 for x in v.values() if x['asic'].get('status')=='TIMING_DRT_PASS'],default=0)
text=f'NEW INDEPENDENT RV32I: FPGA {f:.2f} MHz internal setup; ASIC {a} MHz global estimate, {peak} MHz extracted timing/DRT-only (electrical issues remain). Detailed companion report. Not the assigned core.'
remain=p.insert_textbox(fitz.Rect(42,774,554,797),text,fontsize=7.3,fontname='helv',color=(.05,.29,.32),lineheight=1.12)
assert remain>=0,remain
d.set_metadata({**d.metadata,'title':'RISC-V ASIC vs FPGA | Timing optimization Rev 9'})
out=pathlib.Path('updated_legacy');out.mkdir(exist_ok=True)
d.save(out/s.name,garbage=4,deflate=True)
print(out/s.name)
