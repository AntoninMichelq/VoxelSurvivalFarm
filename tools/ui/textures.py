# Matieres de fond des habillages : tuiles 512x512 raccordables, generees par bruit spectral (periodique).
import os
RACINE=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
N=512; D=RACINE+'/godot/ui_assets/tex/'; R=np.random.default_rng(7)
fx=np.fft.fftfreq(N)[:,None]*N; fy=np.fft.fftfreq(N)[None,:]*N
def bruit(b=1.6,lo=0,hi=999,ax=1.0,ay=1.0):
    k=np.sqrt((fx*ax)**2+(fy*ay)**2); k[0,0]=1
    f=np.fft.fft2(R.standard_normal((N,N)))*np.where((k>=lo)&(k<=hi),k**-b,0); f[0,0]=0
    a=np.real(np.fft.ifft2(f)); a-=a.mean(); return a/(a.std()+1e-9)
def rampe(t,cols):
    t=np.clip(t,0,1)*(len(cols)-1); i=np.minimum(t.astype(int),len(cols)-2); f=(t-i)[...,None]
    c=np.array([[int(h[j:j+2],16) for j in(1,3,5)] for h in cols],float); return c[i]*(1-f)+c[i+1]*f
def sauve(n,a): Image.fromarray(np.clip(a,0,255).astype('uint8')).save(D+n+'.png',optimize=True)
def relief(h,s=1.0): return (np.roll(h,1,0)-np.roll(h,-1,0)+np.roll(h,1,1)-np.roll(h,-1,1))*s
def crete(b=1.4,lo=1,hi=40): return 1-np.abs(np.tanh(bruit(b,lo,hi)))
# strates : roche sombre en couches, cailloux
yy=np.arange(N)[:,None]/N; v=np.sin(2*np.pi*(yy*9+.10*bruit(2.6,0,10)))+.5*np.sin(2*np.pi*(yy*21+.12*bruit(2.4,0,12))); g=rampe(.5+.20*v+.03*bruit(.4),['#1f1319','#2b1c23','#38252c','#4a3037','#573d42'])
sauve('strates',g+relief(bruit(1.4,6,120),1.2)[...,None])
# aquarelle : cyanotype, coups de pinceau
g=rampe(.5+.17*bruit(2.2,0,40,ay=.25)+.05*bruit(.5),['#08264e','#0f3566','#17498a','#2c69ab']); sauve('aquarelle',g)
# rondins : tas de buches dans l'ombre
im=Image.new('RGB',(N*2,N*2),'#0f0804'); d=ImageDraw.Draw(im)
for j in range(4):
    for i in range(4):
        x=i*256+(128 if j%2 else 0); y=j*256+64
        for dx in(-1024,0,1024):
            for dy in(-1024,0,1024):
                q=126
                for k,c in((1,'#1d1109'),(.93,'#33200f'),(.90,'#2a190c')): d.ellipse([x+dx-q*k,y+dy-q*k,x+dx+q*k,y+dy+q*k],fill=c)
                for k in(.76,.62,.49,.36,.22,.10): d.ellipse([x+dx-q*k,y+dy-q*k*.98,x+dx+q*k,y+dy+q*k],outline='#3f2814',width=3)
sauve('rondins',np.array(im.resize((N,N),Image.LANCZOS)).astype(float)+bruit(.6)[...,None]*1.5)
# lcd : cristaux liquides
g=np.ones((N,N,3))*np.array([178,190,110.]); m=np.zeros((N,N)); m[::4,:]=1; m[:,::4]=1; sauve('lcd',g-m[...,None]*np.array([13,13,12])+bruit(2.2,0,20)[...,None]*2.2)
# paroi : grotte claire a l'ocre
h=bruit(1.9,1,60); g=rampe(.55+.16*bruit(2.3,0,14)+.03*bruit(.3),['#a87a4a','#c99c62','#dcae72','#ecc991','#f4dbae'])+relief(h,5.0)[...,None]; sauve('paroi',g)
# denim : toile de jean
X,Y=np.meshgrid(np.arange(N),np.arange(N)); t=((X+Y)%4<2)*1.0; g=rampe(.45+.10*bruit(1.8,0,40)+.05*bruit(.1),['#16213a','#1f2f52','#2b4068','#3a527c'])+t[...,None]*7; sauve('denim',g)
# pierre : mur sombre de chapelle
im=np.zeros((N,N,3)); base=rampe(.5+.16*bruit(1.7,0,80),['#1a1c2a','#232635','#2c2f3c','#363a4a'])+relief(bruit(1.2,5,120),1.2)[...,None]; m=np.zeros((N,N))
for j in range(8): m[(j*64):(j*64+4),:]=1
for j in range(8):
    for i in range(4): x=(i*128+(64 if j%2 else 0))%N; m[j*64:j*64+64,x:x+4]=1
sauve('pierre',base*(1-.55*m[...,None]))
