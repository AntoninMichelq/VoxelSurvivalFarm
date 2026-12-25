"""Peau lisse : transforme une grille pleine (forme, couleurs, codes) en surface arrondie de dessin anime.
Contour de la grille -> lissage qui garde le volume et les pieces minces -> simplification -> normales douces, couleurs franches, ombre douce des creux.
Sortie : triangles (V (n,3,3), couleurs sRGB (n,3,3), uv (n,3,2) = (0, code), normales (n,3,3))."""
import ctypes, numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates
from scipy.sparse import coo_matrix
from skimage.measure import marching_cubes
import meshoptimizer as mo
from meshoptimizer.simplifier import lib as _l
_p,_z=ctypes.POINTER,ctypes.c_size_t
_l.meshopt_simplifyWithAttributes.argtypes=[_p(ctypes.c_uint),_p(ctypes.c_uint),_z,_p(ctypes.c_float),_z,_z,_p(ctypes.c_float),_z,_p(ctypes.c_float),_z,_p(ctypes.c_ubyte),_z,ctypes.c_float,ctypes.c_uint,_p(ctypes.c_float)]
_l.meshopt_simplifyWithAttributes.restype=_z
def normales(V,F):
    a=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);N=np.zeros_like(V)
    for k in range(3): np.add.at(N,F[:,k],a)
    return N/(np.linalg.norm(N,axis=1)[:,None]+1e-12)
def taubin(V,F,n,fixe=None,l=.55,m=-.57):
    """lissage sans retrecissement ; fixe (nv,3) : coordonnees a ne pas toucher"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);E=np.concatenate([E,E[:,::-1]]);k=len(V)
    A=coo_matrix((np.ones(len(E),np.float32),(E[:,0],E[:,1])),(k,k)).tocsr();A.data[:]=1;d=np.asarray(A.sum(1)).ravel()[:,None]+1e-9;W=V.copy()
    for i in range(2*n):
        D=(A@W)/d-W
        if fixe is not None: D[fixe]=0
        W+=(l if i%2==0 else m)*D
    return W
def etale(N,F,n):
    """adoucit une grandeur portee par les points (normales)"""
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);E=np.concatenate([E,E[:,::-1]]);A=coo_matrix((np.ones(len(E),np.float32),(E[:,0],E[:,1])),(len(N),)*2).tocsr()
    for _ in range(n): N=N+A@N/3;N=N/(np.linalg.norm(N,axis=1)[:,None]+1e-12)
    return N
def aviver(c,k):
    """couleurs plus franches"""
    if k==1: return c
    g=c@np.array([.3,.59,.11]);return np.clip((g[:,None]+(c-g[:,None])*k)*(1+.12*(k-1)/.3),0,1)
def lisse(occ,col,code,org,vs,tours=9,err=.012,cible=None,ao=.45,flou=.9,bornes=None,fond=True,rayon=3.,fidele=1.,doux=0,vif=1.):
    """col en 0..1 (…,3), code 0/1/2 (normal, teintable, lumineux) ; err : ecart permis en fraction de la taille ; cible : nombre de triangles vise ;
    bornes=(lo,hi) : les points poses sur cette boite y restent (murs, dalles) ; fond=False enleve le dessous (y minimal)"""
    P=3;O=np.pad(occ,P);f=O.astype(np.float32);C=np.pad(np.asarray(col,np.float32)[...,:3],((P,P),)*3+((0,0),));K=np.pad(code,P);o=np.asarray(org,float)-P*vs
    V,F,_,_=marching_cubes(f,.5,allow_degenerate=False);V=V.astype(np.float64);F=F[:,::-1].astype(np.int64)
    if np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])).sum()<0: F=F[:,::-1]
    fx=None
    if bornes is not None:
        lo,hi=[(np.array(b,float)-o)/vs-.5 for b in bornes];fx=(np.abs(V-lo)<.02)|(np.abs(V-hi)<.02)
    W=taubin(V,F,tours,fx) if tours else V;N=normales(W,F)
    if doux: N=etale(N,F,doux)
    # couleur : moyenne des voxels pleins de meme code autour du point, prise juste sous la peau
    w=gaussian_filter(f,flou)+1e-6;S=(V-normales(V,F)*.45).T;c=np.stack([map_coordinates(gaussian_filter(C[...,i]*f,flou),S,order=1)/map_coordinates(w,S,order=1) for i in range(3)],1)
    T=V[F].mean(1)-np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])*.35;kf=[]
    q=np.rint(T).astype(int);k0=K[tuple(q.T)];bad=~O[tuple(q.T)]
    if bad.any():
        from scipy.ndimage import distance_transform_edt as edt
        J=edt(~O,return_distances=False,return_indices=True);kk=K[tuple(J)];k0=np.where(bad,kk[tuple(q.T)],k0)
    # ombre douce : part de matiere autour d'un point decolle de la surface
    g=gaussian_filter(f,rayon);b=map_coordinates(g,(W+N*1.2).T,order=1);s=1-ao*np.clip((b-.36)/.42,0,1);c=np.clip(aviver(c,vif)*s[:,None],0,1)
    W=W*vs+o+.5*vs;out=[]
    size=float((W.max(0)-W.min(0)).max());nt=len(F)
    for k in np.unique(k0):
        f_=F[k0==k];idx=np.ascontiguousarray(f_.ravel(),np.uint32);dst=np.zeros_like(idx);at=np.concatenate([c,N],1).astype(np.float32)
        r=np.zeros(1,np.float32)
        n=mo.simplify_with_attributes(dst,idx,W.astype(np.float32),at,np.array([.35,.35,.35,.12,.12,.12],np.float32)*fidele,target_index_count=0 if cible is None else int(3*cible*len(f_)/nt)//3*3,target_error=err if cible is None else max(err,.06),options=1 if len(np.unique(k0))>1 else 0,result_error=r)
        if cible is not None and n>3*cible*1.4: # la forme ne se laisse pas assez reduire : methode sans contrainte
            d2=np.zeros_like(idx);n2=mo.simplify_sloppy(d2,idx,W.astype(np.float32),target_index_count=max(12,int(3*cible*len(f_)/nt)//3*3),target_error=1.)
            if n2>=12: dst,n=d2,n2
        G=dst[:n].reshape(-1,3).astype(int)
        if len(G)==0: G=f_
        if not fond: G=G[~((W[G][:,:,1]<=W[:,1].min()+vs*.3).all(1))]
        u=np.zeros((len(G),3,2));u[...,1]=k/2;out.append((W[G],c[G],u,N[G]))
    return [np.concatenate(x) for x in zip(*out)]
