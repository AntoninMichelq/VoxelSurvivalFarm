"""Icone du jeu : tete de tyrannosaure en voxels sur une case d'herbe."""
import os
RACINE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
from vox import *; import creatures as c; from PIL import Image, ImageDraw, ImageFilter
P,vs=c.CREA['tyrannosaure'];Q=[]
for p in P:
    if p.name in('head','jaw','neck'):
        V,C,U=mesh(*p.grid(vs),vs)
        if p.name=='jaw':
            a=-.42;o=p.pivot;W=V-o;y,z=W[...,1].copy(),W[...,2].copy();W[...,1]=y*math.cos(a)-z*math.sin(a);W[...,2]=y*math.sin(a)+z*math.cos(a);V=W+o
        Q.append((V,C,U))
t=icon(Q,size=460,yaw=-140,pitch=14)
S=Image.new('RGBA',(512,512),(0,0,0,0));d=ImageDraw.Draw(S);n=16;u=512//n
import random;random.seed(4)
for i in range(n):
    for j in range(n):
        if (i in(0,n-1)) and (j in(0,n-1)): continue
        b=(255,196,72) if j<n*.55 else (104,176,62) if j<n*.72 else (122,82,48)
        if j<n*.55: b=tuple(int(x*(1-.018*j)) for x in b)
        k=random.uniform(.93,1.05);d.rectangle([i*u,j*u,i*u+u-1,j*u+u-1],fill=tuple(min(255,int(x*k)) for x in b)+(255,))
sh=Image.new('RGBA',S.size,(0,0,0,0));sh.paste((40,20,5,120),(26+10,30+12),t.split()[3]);S=Image.alpha_composite(S,Image.composite(sh,Image.new('RGBA',S.size),S.split()[3]))
f=Image.new('RGBA',S.size,(0,0,0,0));f.paste(t,(26,30),t);S=Image.alpha_composite(S,f)
S.resize((256,256),Image.LANCZOS).save(RACINE+'/godot/icon.png');S.save(RACINE+'/godot/icon.ico',sizes=[(256,256),(128,128),(64,64),(48,48),(32,32),(16,16)])
