from PIL import Image,ImageDraw
from pathlib import Path
# 128x72, one bitmap and one attribute per 8x8 cell. Black paper.
def make(n):
 im=Image.new('1',(128,88 if n==3 else 72)); d=ImageDraw.Draw(im)
 def p(points,fill=1): d.polygon(points,fill=fill)
 def e(box,fill=1): d.ellipse(box,fill=fill)
 def line(points,w=2,fill=1): d.line(points,fill=fill,width=w)
 if n==0:
  p([(12,26),(8,12),(18,3),(37,3),(52,17),(64,1),(76,17),(91,3),(110,3),(120,12),(116,26),(98,17),(90,30),(38,30),(30,17)])
  e((5,22,15,32)); e((112,22,122,32)); e((31,20,97,69)); p([(28,49),(9,60),(29,65),(40,71),(48,62),(80,62),(88,71),(99,65),(119,60),(100,49)])
  p([(36,31),(49,25),(60,37),(51,45),(40,42)],0); p([(92,31),(79,25),(68,37),(77,45),(88,42)],0)
  e((45,32,51,38)); e((77,32,83,38)); e((59,39,69,48),0)
  p([(43,48),(64,55),(85,48),(77,63),(64,68),(51,63)],0)
  for x in range(52,79,6): p([(x,53),(x+3,53),(x+1,58)])
  for x in [18,104]: line([(x,60),(x+7,56)],1,0)
 elif n==1:
  p([(36,28),(17,25),(7,13),(6,2),(15,12),(34,15),(45,23),(83,23),(94,15),(113,12),(122,2),(121,13),(111,25),(92,28)])
  e((29,7,99,59)); p([(39,43),(89,43),(86,65),(74,71),(54,71),(42,65)])
  e((53,11,75,28),0); e((60,15,68,24)); line([(64,16),(64,23)],2,0)
  p([(35,31),(58,29),(54,43),(42,45)],0); p([(93,31),(70,29),(74,43),(86,45)],0)
  e((43,34,49,40)); e((79,34,85,40)); p([(64,40),(58,49),(70,49)],0)
  p([(46,52),(82,52),(77,64),(51,64)],0)
  for x in range(49,83,6): line([(x,52),(x,58)],2); line([(x,61),(x,65)],2)
 elif n==2:
  # eight curled arms, four on each side, layered behind the body
  for side in (-1,1):
   def mirror(pts): return [(64+side*x,y) for x,y in pts]
   for pts in [[(23,30),(39,15),(51,12),(59,19),(54,28),(47,26)],[(27,38),(46,33),(57,37),(61,46),(54,49)],[(25,46),(43,47),(53,57),(51,65),(43,66)],[(18,51),(31,62),(38,69),(47,69)]]:
    line(mirror(pts),8); line(mirror(pts),1,0)
   for x,y in [(38,18),(47,35),(42,51),(32,64)]: e((64+side*x-1,y-1,64+side*x+1,y+1),0)
  e((32,14,96,66)); p([(43,19),(40,3),(51,11),(64,0),(77,11),(88,3),(85,19)])
  line([(45,15),(83,15)],2,0); p([(64,5),(60,10),(64,14),(68,10)],0)
  p([(37,30),(55,34),(59,43),(45,45)],0); p([(91,30),(73,34),(69,43),(83,45)],0)
  e((46,36,51,42)); e((77,36,82,42)); e((50,45,78,67),0)
  for x in range(53,78,6): p([(x,48),(x+4,48),(x+2,55)]); p([(x,64),(x+4,64),(x+2,58)])
 elif n==3:
  # Native Circus Tony redesign: black paper and one ink per 8x8 cell.
  source=Image.open(Path(__file__).with_name('rodas_circus.png')).convert('RGB')
  from PIL import ImageChops
  rr,gg,bb=source.split()
  im.paste(ImageChops.lighter(ImageChops.lighter(rr,gg),bb).point(lambda x: 255 if x else 0,'1'),(0,0))
 return im
palette={0:(0,0,0),2:(255,0,0),3:(255,0,255),5:(0,255,255),6:(255,255,0),7:(255,255,255)}
def data(n):
 im=make(n); out=[]; preview=Image.new('RGB',im.size)
 native=Image.open(Path(__file__).with_name('rodas_circus.png')).convert('RGB') if n==3 else None
 for cy in range(im.height//8):
  for cx in range(16):
   # coherent tile colors, no attribute clash
   if n==0: ink=3 if cy<3 else (7 if cy<6 else 2); ink=6 if cy==3 and cx in (0,1,14,15) else ink
   elif n==1: ink=7 if cy>=2 or cx<5 or cx>10 else 3
   elif n==3:
    colors=set(native.crop((cx*8,cy*8,cx*8+8,cy*8+8)).getdata())-{(0,0,0)}
    assert len(colors)<=1
    ink=next((k for k,v in palette.items() if v in colors),7)
   else: ink=6 if cy<2 and 5<=cx<=10 else 3; ink=7 if cy>=6 and 6<=cx<=9 else ink
   for y in range(8):
    v=0
    for x in range(8):
     bit=im.getpixel((cx*8+x,cy*8+y)); v=(v<<1)|bool(bit)
     preview.putpixel((cx*8+x,cy*8+y),palette[ink] if bit else (0,0,0))
    out.append(v)
   out.append(0x40|ink)
 return out,preview
if __name__=='__main__':
 out=[]; sheet=Image.new('RGB',(512,88))
 for n in range(4):
  a,p=data(n); sheet.paste(p,(128*n,0)); p.resize((512,p.height*4),Image.Resampling.NEAREST).save(f'jefe_{n+1}.png'); out.append(f'giant_art{n+1}:'); out += [' DB '+','.join(map(str,a[i:i+18])) for i in range(0,len(a),18)]
 Path('giant_art.asm').write_text('\n'.join(out)+'\n'); sheet.resize((2048,352),Image.Resampling.NEAREST).save('jefes_preview.png')
