"""Icone du jeu : tete de tyrannosaure sur un soleil couchant."""
import os,math
RACINE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import numpy as np, decor as d, export_creatures as X
from PIL import Image,ImageDraw
Q=[]
for n,o,par,(V,C,U,N) in X.pieces('tyrannosaure'):
    if n not in('head','jaw','neck'): continue
    if n=='jaw':
        a=-.42;R=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]);V=(V-o)@R.T+o;N=N@R.T
    Q.append((V,C,U,N))
t=d.view(Q,460,-140,14,ss=3,outline=5)
S=Image.new('RGBA',(1024,1024),(0,0,0,0));D=ImageDraw.Draw(S);M=Image.new('L',S.size,0);ImageDraw.Draw(M).rounded_rectangle((8,8,1016,1016),190,fill=255)
D.rectangle((0,0,1024,1024),fill='#ff9d3c');D.ellipse((152,90,872,810),fill='#ffc35a');D.ellipse((242,180,782,720),fill='#ffe08a');D.ellipse((-260,690,820,1500),fill='#6fb344');D.ellipse((380,740,1500,1560),fill='#5a9c3a')
S.putalpha(M);S=S.resize((512,512),Image.LANCZOS);S.alpha_composite(t,(26,36))
S.resize((256,256),Image.LANCZOS).save(RACINE+'/godot/icon.png');S.save(RACINE+'/godot/icon.ico',sizes=[(256,256),(128,128),(64,64),(48,48),(32,32),(16,16)])
