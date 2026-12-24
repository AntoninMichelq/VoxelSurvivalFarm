"""Icones 96 px du bestiaire : godot/icons/creatures/<id>.png, meme rendu que les icones d'objets.
python3 icones_creatures.py [ids...]   (sans argument : toutes les especes de data/creatures.json)"""
import json,os,sys
from multiprocessing import Pool
from vox import *
import creatures as c, decor as d
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/godot/'
CAT={k:v['cat'] for k,v in json.load(open(R+'data/creatures.json')).items()}
VUE={'poisson':((-104,-114),(10,16)),'mer':((-114,-126,-138),(14,24)),'vol':((-128,-140,-150),(26,38)),'oiseau':((-122,-134,-146),(14,24,34))} # lacets et plongees essayes ; les autres de trois quarts
def quads(i):
    """maillage en voxels assez fins pour 96 px, sans plus"""
    P,vs=c.CREA[i];Q=[]
    for p in P:
        w=vs*getattr(p,'fin',1.);V,C,U=mesh(*p.grid(w,align=True),w)
        n=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,1]);n/=np.linalg.norm(n,axis=1)[:,None]+1e-9
        Q.append((V,C,U,n))
    return Q
def une(i):
    """garde, parmi quelques vues proches, celle qui remplit le mieux la case"""
    from PIL import Image
    ys,ps=VUE.get(CAT.get(i),((-122,-132,-142,-150),(13,22)));Q=quads(i)
    y,p=max(((y,p) for y in ys for p in ps),key=lambda v:(np.asarray(d.view(Q,48,*v,ss=1))[...,3]>0).sum())
    a=np.asarray(d.view(Q,96,y,p,ss=5,outline=1.0,fit=.95)).astype(float)/255;a[...,:3]=a[...,:3]**.86 # fond sombre : on eclaircit un peu
    f=f'{R}icons/creatures/{i}.png';Image.fromarray((a*255+.5).astype(np.uint8),'RGBA').save(f,optimize=True);return i,os.path.getsize(f)
if __name__=='__main__':
    os.makedirs(R+'icons/creatures',exist_ok=True);ids=sys.argv[1:] or [i for i in CAT if i in c.CREA]
    with Pool(2) as p: L=p.map(une,ids,chunksize=4)
    print(len(L),'icones,',sum(n for _,n in L)//1024,'Ko ; sans modele :',[i for i in CAT if i not in c.CREA] or 'aucune')
