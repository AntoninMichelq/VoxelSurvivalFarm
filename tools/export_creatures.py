"""Exporte les creatures : godot/models/creatures/<id>.glb (peau lisse) et <id>_lod1.glb (vue lointaine).
python3 export_creatures.py [ids...]"""
import sys,os
from multiprocessing import Pool
from vox import peau_lisse
import creatures as c
from decor import glb
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));G=R+'/godot/models/creatures/'
FIN=.5 # pas de la grille, en fraction du pas de dessin de l'espece
def pieces(i,loin=False):
    P,vs=c.CREA[i];return [(p.name,p.pivot,p.parent,peau_lisse(p,vs*(1.1 if loin else FIN),**(dict(err=.03,tours=8,flou=1.) if loin else {}))) for p in P]
def une(i):
    Q=pieces(i);glb(G+i+'.glb',Q);L=pieces(i,True);glb(G+i+'_lod1.glb',L);return i,sum(len(q[3][0]) for q in Q),sum(len(q[3][0]) for q in L)
if __name__=='__main__':
    os.makedirs(G,exist_ok=True)
    with Pool(4) as p: N=[(print('OK',*r,flush=True),r)[1] for r in p.imap_unordered(une,sys.argv[1:] or list(c.CREA))]
    print(len(N),'especes ; triangles, moyenne',sum(n[1] for n in N)//len(N),'max',max((n[1],n[0]) for n in N),'; de loin',sum(n[2] for n in N)//len(N))
