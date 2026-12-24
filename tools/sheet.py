"""Planche de controle : python3 sheet.py out.png [yaw=-130] [pitch=15] [size=360] [ids...]"""
import sys;from vox import *;import creatures as c;from PIL import Image
opt=dict(yaw=-130,pitch=15,size=360,col=5);ids=[]
for a in sys.argv[2:]:
    if '=' in a: k,v=a.split('=');opt[k]=int(v)
    else: ids.append(a)
ids=ids or list(c.CREA);ims=[];Z=opt['size']
for i in ids:
    P,vs=c.CREA[i];Q=[(lambda w:mesh(*p.grid(w,align=True),w))(vs*getattr(p,'fin',1.)) for p in P];n=sum(len(q[0]) for q in Q);print(i,n)
    ims.append(icon(Q,size=Z,yaw=opt['yaw'],pitch=opt['pitch'],bg=(120,150,170,255)))
w=min(opt['col'],len(ims));S=Image.new('RGB',(w*Z,-(-len(ims)//w)*Z))
for k,m in enumerate(ims): S.paste(m.convert('RGB'),(k%w*Z,k//w*Z))
S.save(sys.argv[1])
