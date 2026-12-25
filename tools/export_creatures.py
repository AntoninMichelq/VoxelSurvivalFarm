"""Exporte les creatures : godot/models/creatures/<id>.glb, <id>_lod1.glb (voxels 2x plus gros, vue lointaine) et blend/creatures/<id>.blend
python3 export_creatures.py [ids...]"""
import sys,os;from vox import *;import creatures as c
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));G=R+'/godot/models/creatures/';B=R+'/blend/creatures/'
os.makedirs(G,exist_ok=True);os.makedirs(B,exist_ok=True)
def M(p,v):
    """p.fin < 1 : piece en voxels plus fins (petites tetes) ; une piece trop mince pour la grille prend un pas plus fin"""
    w=v*getattr(p,'fin',1.)
    for _ in range(5):
        g=p.grid(w,align=True)
        if g[0].any(): return mesh(*g,w)
        w*=.7
    raise ValueError(p.name)
for i in sys.argv[1:] or c.CREA:
    P,vs=c.CREA[i];Q=[(p,M(p,vs)) for p in P];n=sum(len(q[1][0]) for q in Q);to_glb(i,Q,G+i+'.glb',B+i+'.blend');m=0
    if os.path.exists(B+i+'.blend1'): os.remove(B+i+'.blend1')
    if n>5000:
        L=vs*2.1
        for p in P: p.k=max(p.k,L*.3)
        Q=[(p,M(p,L)) for p in P];m=sum(len(q[1][0]) for q in Q);to_glb(i,Q,G+i+'_lod1.glb')
    print('OK',i,n,m,flush=True)
