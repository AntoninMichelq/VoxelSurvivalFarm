"""Icones 96 px du bestiaire : godot/icons/creatures/<id>.png, modeles du jeu, tete un peu grossie et lisere clair pour rester lisibles a 48 px sur fond sombre.
python3 icones_creatures.py [ids...]   (sans argument : toutes les especes de data/creatures.json)"""
import json,os,sys
import numpy as np
from multiprocessing import Pool
from PIL import Image
from scipy.ndimage import gaussian_filter,distance_transform_edt as edt
import decor as d, export_creatures as X
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/godot/'
CAT={k:v['cat'] for k,v in json.load(open(R+'data/creatures.json')).items()}
VUE={'poisson':((-104,-114),(10,16)),'mer':((-114,-126,-138),(14,24)),'vol':((-128,-140,-150),(26,38)),'oiseau':((-118,-128,-138),(8,14))} # lacets et plongees essayes ; les autres de trois quarts
def pieces(i):
    P=X.pieces(i);pv={p[0]:np.array(p[1],float) for p in P};T={p[0]:p[3] for p in P};a=np.concatenate([t[0].reshape(-1,3) for t in T.values()]);n='head'
    if n in T:
        h=T[n][0].reshape(-1,3);f=float(np.clip(.34*np.ptp(a,axis=0).max()/np.ptp(h,axis=0).max(),1,1.8))
        for m in(n,'jaw'):
            if m in T: T[m]=((T[m][0]-pv[n])*f+pv[n],*T[m][1:])
    return list(T.values())
def une(i):
    """garde, parmi quelques vues proches, celle qui remplit le mieux la case"""
    ys,ps=VUE.get(CAT.get(i),((-122,-132,-142,-150),(13,22)));Q=pieces(i)
    y,p=max(((y,p) for y in ys for p in ps),key=lambda v:(np.asarray(d.view(Q,48,*v,ss=1))[...,3]>0).sum())
    n=96*4;a=np.asarray(d.view(Q,n,y,p,ss=1,outline=5,fit=.93)).astype(float)/255;c=a[...,:3];m=a[...,3]>.5;l=c[m].mean();c=c**(.72 if l<.3 else .84) # bete sombre : on eclaircit
    k=np.clip(7-edt(~m),0,1);c=np.where(m[...,None],c,np.array([1.,.95,.82]));A=np.maximum(m,k*.92)[...,None];o=np.concatenate([c*A,A],-1).reshape(96,4,96,4,4).mean((1,3));o[...,:3]/=np.maximum(o[...,3:],1e-6)
    f=f'{R}icons/creatures/{i}.png';Image.fromarray((np.clip(o,0,1)*255+.5).astype(np.uint8),'RGBA').save(f,optimize=True);return i,os.path.getsize(f)
if __name__=='__main__':
    os.makedirs(R+'icons/creatures',exist_ok=True);ids=sys.argv[1:] or [i for i in CAT if i in X.c.CREA]
    with Pool(2) as p: L=p.map(une,ids,chunksize=4)
    print(len(L),'icones,',sum(n for _,n in L)//1024,'Ko ; sans modele :',[i for i in CAT if i not in X.c.CREA] or 'aucune')
