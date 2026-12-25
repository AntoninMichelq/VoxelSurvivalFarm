"""Peau des creatures, style dessin anime.
Formes douces : grille -> surface lissee, couleurs en aplats (palette de l'espece) a bords nets.
Formes nettes (dents, griffes, cornes, plumes, voiles, cretes) : surfaces exactes, sans grille. Yeux : boules, iris, pupille, reflet, paupiere des betes mechantes.
Sortie : triangles (V (n,3,3), couleurs sRGB (n,3,3), uv (n,3,2) = (0, code), normales (n,3,3))."""
import ctypes, math, numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates,binary_erosion
from scipy.spatial import Delaunay
from skimage.measure import marching_cubes
import meshoptimizer as mo
from lisse import normales,taubin,etale,aviver
from vox import hexc
NOIR='#0a0805';VIF=1.3
A=lambda c:np.array(hexc(c) if isinstance(c,str) else c,float)
def vif(c): return aviver(np.atleast_2d(A(c)),VIF)
# ------------------------------------------------------------------ palette
def teintes(p,P,h,c):
    """couleur d'une forme aux points P (metres), hauteur relative h"""
    if not callable(c): return np.broadcast_to(A(c),(len(P),3)).copy()
    return np.array(c(P,h) if getattr(c,'aux',0) else c(P),float)
def palette(parts,vs,seuil=.15,n=14):
    """quelques aplats pour toute la bete -> (couleurs (k,3), codes (k,))"""
    L=[]
    for p in parts:
        sh=p.sh;occ,col,_=grille(p,vs*1.3)
        if occ is None: continue
        b=occ&~binary_erosion(occ);L.append(col[b])
        p.sh=sh
    return regroupe(np.concatenate(L),seuil,n)
def regroupe(X,seuil=.15,n=14):
    """couleurs (n,4 : rgb, code) -> les aplats qui les resument"""
    q=np.concatenate([np.round(X[:,:3]*40),X[:,3:]*2],1);u,w=np.unique(q,axis=0,return_counts=True);u=u[np.argsort(-w)];w=np.sort(w)[::-1];C,K=u[:,:3]/40,u[:,3]
    def d(a,b): e=a[:,None]-b[None];l=e@np.array([.3,.59,.11]);return np.sqrt(((e-l[...,None])**2).sum(-1)*1.6+l**2*.8)
    I=[]
    for i in range(len(C)):
        if w[i]<w.sum()*.0004 and I: continue
        J=[j for j in I if K[j]==K[i]]
        if not J or d(C[i:i+1],C[J]).min()>seuil: I.append(i)
        if len(I)>=n: break
    Q,k=C[I].copy(),K[I]
    for _ in range(4):
        g=(d(C,Q)+9*(K[:,None]!=k[None])).argmin(1)
        for j in range(len(Q)):
            m=g==j
            if m.any(): Q[j]=(C[m]*w[m,None]).sum(0)/w[m].sum()
    return Q,np.round(k/2,1)
def proche(c,k,pal):
    Q,K=pal;e=c[:,None]-Q[None];l=e@np.array([.3,.59,.11]);return (np.sqrt(((e-l[...,None])**2).sum(-1)*1.6+l**2*.8)+9*(np.abs(k[:,None]-K[None])>.2)).argmin(1)
# ------------------------------------------------------------------ surfaces a aplats
def decoupe(V,N,F,M):
    """coupe les triangles sur les frontieres entre aplats ; M (nv,k) : poids de chaque aplat -> V, N, F, aplat des faces"""
    l=M.argmax(1);E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1);E=E[l[E[:,0]]!=l[E[:,1]]]
    if not len(E): return V,N,F,l[F[:,0]]
    E=np.unique(E,axis=0);a,b=E.T;d0=M[a,l[a]]-M[a,l[b]];d1=M[b,l[b]]-M[b,l[a]];t=np.clip(d0/(d0+d1+1e-9),.12,.88)[:,None]
    n=len(V);key=a*n+b;W=[V,V[a]*(1-t)+V[b]*t];O=[N,N[a]*(1-t)+N[b]*t];num=lambda i,j:n+np.searchsorted(key,np.minimum(i,j)*n+np.maximum(i,j))
    L=l[F];e=np.stack([L[:,0]==L[:,1],L[:,1]==L[:,2],L[:,2]==L[:,0]],1);s=e.sum(1);R=[F[s==3]];Q=[L[s==3][:,0]]
    for i in range(3): # un coin seul
        m=(s==1)&e[:,(i+1)%3];o,p,q=F[m,i],F[m,(i+1)%3],F[m,(i+2)%3];x,y=num(o,p),num(o,q);R+=[np.stack(z,1) for z in((o,x,y),(x,p,q),(x,q,y))];Q+=[l[o],l[p],l[p]]
    m=s==0
    if m.any():
        G=F[m];c=n+len(E)+np.arange(len(G));W.append(V[G].mean(1));O.append(N[G].mean(1));x=[num(G[:,i],G[:,(i+1)%3]) for i in range(3)]
        for i in range(3): R+=[np.stack((G[:,i],x[i],c),1),np.stack((G[:,i],c,x[i-1]),1)];Q+=[l[G[:,i]]]*2
    N=np.concatenate(O);return np.concatenate(W),N/(np.linalg.norm(N,axis=1)[:,None]+1e-12),np.concatenate(R),np.concatenate(Q)
def aplats(V,N,F,M,pal,ombre,cible,err=.05,pn=.10):
    """surface decoupee en aplats, simplifiee en gardant les frontieres (coutures)"""
    V,N,F,q=decoupe(V,N,F,M);k=len(V);u,i=np.unique(F+q[:,None]*k,return_inverse=True);i=np.ascontiguousarray(i.reshape(-1),np.uint32);W,N,L=V[u%k],N[u%k],u//k
    o=ombre(W,N);c0=vif(pal[0])[L]
    if cible<len(F):
        r=np.zeros(1,np.float32);dst=np.zeros_like(i);n=mo.simplify_with_attributes(dst,i,W.astype(np.float32),np.concatenate([N,o[:,None]],1).astype(np.float32),np.array([pn,pn,pn,.12],np.float32),target_index_count=int(cible)*3,target_error=err,options=0,result_error=r)
        if n>=12: i=dst[:n]
    G=i.reshape(-1,3).astype(int);t=np.zeros((len(G),3,2));t[...,1]=pal[1][L[G[:,0]]][:,None];return W[G],np.clip(c0*o[:,None],0,1)[G],t,N[G]
def uni(V,N,F,c,code,ombre):
    o=ombre(V,N)[:,None];C=np.clip(aviver(c,VIF)*o,0,1);t=np.zeros((len(F),3,2));t[...,1]=code;return V[F],C[F],t,N[F]
# ------------------------------------------------------------------ grille des formes douces
def nette(q):
    """forme rendue par une surface exacte ?"""
    t,f,mode,hard=q[0],q[3],q[4],q[8]
    if t=='b': return True
    return bool(hard) and (t=='c' or (t=='e' and not q[3]) or (t=='f' and mode=='add' and hasattr(f,'exact')))
def grille(p,w):
    sh=p.sh
    try:
        for _ in range(5):
            p.sh=sh;occ,col,org=p.grid(w,align=True)
            if occ.any(): return occ,col,org
            w*=.7
        return None,None,None
    finally: p.sh=sh
def douce(p,w,pal,tours,flou,doux):
    """-> points, normales, faces, poids des aplats, grille pleine (bordee), origine"""
    if not any(q[0]!='f' or q[4]=='add' for q in p.sh): return None
    occ,col,org=grille(p,w)
    if occ is None: return None
    return maille(occ,col,org,w,pal,tours,min(flou,getattr(p,'flou',9.)),doux)
def maille(occ,col,org,w,pal,tours,flou,doux):
    P=3;    O=np.pad(occ,P);f=O.astype(np.float32);C=np.pad(col,((P,P),)*3+((0,0),));o=org-P*w
    V,F,_,_=marching_cubes(f,.5,allow_degenerate=False);V=V.astype(float);F=F[:,::-1].astype(np.int64)
    if np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])).sum()<0: F=F[:,::-1]
    n0=normales(V,F);W=taubin(V,F,tours);N=etale(normales(W,F),F,doux)
    b=O&~binary_erosion(O,iterations=2);L=np.full(O.shape,-1,np.int16);L[b]=proche(C[b][:,:3].astype(float),C[b][:,3].astype(float),pal);S=(V-n0*.45).T;M=np.zeros((len(V),len(pal[0])),np.float32)
    for k in np.unique(L[b]): M[:,k]=map_coordinates(gaussian_filter((L==k).astype(np.float32),flou),S,order=1)
    return W*w+o+.5*w,N,F,M,f,o
def ombreur(f,o,w,ao=.42,r=3.):
    """ombre douce des creux : part de matiere autour d'un point decolle de la surface"""
    if f is None: return lambda V,N:np.ones(len(V))
    g=gaussian_filter(f,r)
    def h(V,N): return 1-ao*np.clip((map_coordinates(g,((V-o)/w-.5+N*1.2).T,order=1)-.36)/.42,0,1)
    return h
# ------------------------------------------------------------------ formes exactes
def tube(Q,R,sx,nu,ronds=True):
    """tube a bouts ronds le long de Q ; sx : aplatissement en x -> V, N, F, hauteur"""
    Q=np.array(Q,float);R=np.array(R,float);T=np.gradient(Q,axis=0) if len(Q)>2 else np.repeat(Q[-1:]-Q[:1],len(Q),0);T/=np.linalg.norm(T,axis=1)[:,None]+1e-12
    # bouts : anneaux de fermeture
    def bout(c,t,r,k): return [(c+t*r*math.sin(a),r*math.cos(a)) for a in k]
    A0=bout(Q[0],-T[0],R[0],(.8,)) if ronds and R[0]>R[-1]*.5 else [];A1=bout(Q[-1],T[-1],R[-1],(.8,)) if ronds and R[-1]>R[0]*.5 else [];P=[a[0] for a in A0]+list(Q)+[a[0] for a in A1];r=[a[1] for a in A0]+list(R)+[a[1] for a in A1];D=[T[0]]*len(A0)+list(T)+[T[-1]]*len(A1)
    ref=np.array([1.,0,0]);V=[];H=[];th=np.arange(nu)*2*math.pi/nu
    for c,t,q in zip(P,D,r):
        x=ref-t*(ref@t)
        if np.linalg.norm(x)<.2: x=np.array([0,0,1.])-t*t[2]
        x/=np.linalg.norm(x);y=np.cross(t,x);y=-y if y[1]<0 else y;e=np.cos(th)[:,None]*x+np.sin(th)[:,None]*y;e[:,0]*=sx;V.append(c+e*q);H.append(np.sin(th))
    k=len(P);V=np.concatenate(V+[[Q[0]-T[0]*R[0]],[Q[-1]+T[-1]*R[-1]]]);H=np.concatenate(H+[[0],[0]]);F=[]
    for i in range(k-1):
        for j in range(nu): a,b=i*nu+j,i*nu+(j+1)%nu;F+=[(a,b,b+nu),(a,b+nu,a+nu)]
    for j in range(nu): F+=[(k*nu,(j+1)%nu,j),(k*nu+1,(k-1)*nu+j,(k-1)*nu+(j+1)%nu)]
    F=np.array(F);return oriente(V,F)+(H,)
def oriente(V,F):
    c=V.mean(0)
    if np.einsum('ij,ij->i',V[F[:,0]]-c,np.cross(V[F[:,1]]-c,V[F[:,2]]-c)).sum()<0: F=F[:,::-1]
    return V,normales(V,F),F
def boule(c,r,nu,nv,p=2.):
    """ellipsoide, ou boite arrondie si p>2"""
    a=np.arange(nu)*2*math.pi/nu;b=np.arange(1,nv)*math.pi/nv;s=lambda x:np.sign(x)*np.abs(x)**(2/p)
    V=np.array([[s(np.sin(j))*s(np.cos(i)),s(np.cos(j)),s(np.sin(j))*s(np.sin(i))] for j in b for i in a]+[[0,1,0],[0,-1,0]]);k=nv-1;F=[]
    for j in range(k-1):
        for i in range(nu): x,y=j*nu+i,j*nu+(i+1)%nu;F+=[(x,y,y+nu),(x,y+nu,x+nu)]
    for i in range(nu): F+=[(k*nu,(i+1)%nu,i),(k*nu+1,(k-1)*nu+i,(k-1)*nu+(i+1)%nu)]
    return oriente(V*r+c,np.array(F))+(V[:,1],)
def lisse2d(P,n=2,k=.22):
    """arrondit les coins d'un polygone"""
    for _ in range(n): Q=np.roll(P,-1,0);P=np.stack([P*(1-k)+Q*k,P*k+Q*(1-k)],1).reshape(-1,2)
    return P
def plaque(o,u,v,pts,th,th2,pas):
    """plaque bombee a bord fin : polygone pts dans le repere o+a*u+b*v -> V, N, F, h"""
    w=np.cross(u,v);mb=max(pts[:,1].max(),1e-6);P=lisse2d(pts);L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[P,P[:1]],axis=0),axis=1))];m=max(10,int(L[-1]/pas));s=np.arange(m)*L[-1]/m;Pc=np.r_[P,P[:1]];B=np.stack([np.interp(s,L,Pc[:,i]) for i in(0,1)],1)
    def dedans(X):
        i=np.zeros(len(X),bool);d=np.full(len(X),1e9)
        for (x0,y0),(x1,y1) in zip(B,np.roll(B,-1,0)):
            if y0!=y1: i^=((X[:,1]>y0)!=(X[:,1]>y1))&(X[:,0]<(x1-x0)*(X[:,1]-y0)/(y1-y0)+x0)
            ex,ey=x1-x0,y1-y0;t=np.clip(((X[:,0]-x0)*ex+(X[:,1]-y0)*ey)/max(ex*ex+ey*ey,1e-12),0,1);d=np.minimum(d,np.hypot(X[:,0]-x0-t*ex,X[:,1]-y0-t*ey))
        return i,d
    lo,hi=B.min(0),B.max(0);gx,gy=np.meshgrid(np.arange(lo[0],hi[0]+pas,pas),np.arange(lo[1],hi[1]+pas,pas*.87),indexing='ij');gx=gx+(np.arange(gx.shape[1])%2)*pas*.5;I=np.stack([gx.ravel(),gy.ravel()],1)
    i,d=dedans(I);k=i&(d>pas*.55);I,d=I[k],d[k];X=np.r_[B,I];d=np.r_[np.zeros(m),d];T=Delaunay(X+np.random.default_rng(1).normal(0,pas*1e-4,X.shape)).simplices;c=X[T];g=aire(c);T=T[np.abs(g)>pas*pas*1e-3];T=T[dedans(X[T].mean(1))[0]]
    c=X[T];g=aire(c);T[g<0]=T[g<0][:,::-1]
    e=(th if th2 is None else th+(th2-th)*np.clip(X[:,1]/mb,0,1))*np.ones(len(X));z=e*np.clip(d/(2.5*e+1e-9),0,1)**.5;Z=o+X[:,:1]*u+X[:,1:]*v
    E=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1);ue,ce=np.unique(E,axis=0,return_counts=True);bord=np.zeros(len(X),bool);bord[ue[ce==1]]=True;z[~bord]=np.maximum(z[~bord],e[~bord]*.3);z[bord]=0
    n=len(X);d2=np.arange(n)+n;d2[bord]=np.flatnonzero(bord);V=np.r_[Z+w*z[:,None],Z-w*z[:,None]];F=np.r_[T,d2[T][:,::-1]];us=np.unique(F);r=np.zeros(2*n,int);r[us]=np.arange(len(us));V=V[us];F=r[F];return V,normales(V,F),F,np.r_[X[:,1],X[:,1]][us]/mb
def aire(c): a,b=c[:,1]-c[:,0],c[:,2]-c[:,0];return a[:,0]*b[:,1]-a[:,1]*b[:,0]
def voisins(M,F,n):
    from scipy.sparse import coo_matrix
    E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]);E=np.concatenate([E,E[:,::-1]]);B=coo_matrix((np.ones(len(E),np.float32),(E[:,0],E[:,1])),(len(M),)*2).tocsr();d=np.asarray(B.sum(1)).ravel()[:,None]+1e-9
    for _ in range(n): M=.5*M+.5*(B@M)/d
    return M
def exactes(p,reste,vs,pal,ombre,taille,loin,sobre=0):
    """surfaces exactes des formes nettes de p ; reste : toutes les formes (les peintures posees apres comptent) ; sobre 0.. : de moins en moins de triangles"""
    R=[];petit=taille*((.02 if loin else 0)+(.012 if loin else .004)*sobre);z_=max(0,1-.22*sobre);cotes=lambda n:max(3 if sobre>2 else 4,int(round(n*(z_ if not loin else z_*.6))))
    for i,q in enumerate(reste):
        if not nette(q): continue
        t,a,b,ra,rb,c,code,sx,_=q;fn=callable(c)
        if t=='c':
            L=np.linalg.norm(b-a);r=max(ra,rb)
            if max(L,r*2)<petit: continue
            m=vs*.45;k=np.linspace(0,1,3 if fn and not loin and L>taille*.03 else 2)[:,None];g=r>taille*.012;V,N,F,h=tube(a+(b-a)*k,max(ra,m*.6)+(max(rb,m*.35)-max(ra,m*.6))*k[:,0],sx,cotes(6 if r<taille*.008 else 8 if r<taille*.02 else 14),g and not loin)
        elif t in 'eb':
            g=b.max()/taille
            if g*2*taille<petit: continue
            nu,nv=(6,4) if g<.012 else (8,5) if g<.02 else (12,7) if g<.05 else (18,11)
            if t=='b': nu,nv=max(nu,8),max(nv,6)
            if fn and g>.012 and not loin: nu,nv=30,18
            V,N,F,h=boule(a,np.maximum(b*(1. if t=='e' else 1.06),vs*.3),cotes(nu),max(3,int(round(nv*(z_ if not loin else z_*.6)))),2. if t=='e' or g<.012 else 4.)
        else:
            K=ra.exact
            if np.linalg.norm(b-a)<petit: continue
            if K[0]=='tube':
                _,Q,r,s=K;n=len(Q);g=r.max();u=min(n,(5 if g>taille*.012 else 3) if loin else 5 if g<taille*.015 else 11);j=np.unique(np.round(np.linspace(0,n-1,max(3,int(u*max(z_,.8 if g>taille*.012 else .5))))).astype(int));V,N,F,h=tube(Q[j],np.maximum(r[j],vs*(.2 if r[-1]<g*.6 else .3)),s,cotes(6 if g<taille*.008 else 8 if g<taille*.02 else 14),g>taille*.008 and not loin)
            else:
                _,o,u,v,pts,th,th2=K;e=np.ptp(pts,axis=0);z=float(min(e));pas=max(e.max()/(9 if loin else 34 if fn and e.max()>taille*.08 else 14),z/(3 if loin else 10));V,N,F,h=plaque(o,u,v,pts,max(th,vs*.3),None if th2 is None else max(th2,vs*.2),pas)
        T=teintes(p,V,h,c);cd=np.full(len(V),float(code));peint=fn
        for z in reste[i+1:]:
            if z[0]=='f' and z[4]=='paint' and (V.max(0)>=z[1]).all() and (V.min(0)<=z[2]).all():
                d,hh=z[3](V);m=d<=1e-6
                if m.any(): T[m]=teintes(p,V[m],hh[m],z[5]);cd[m]=z[6];peint=True
        if t=='f' and ra.exact[0]=='poly' or t=='e' and len(F)>900:
            g=(np.linalg.norm(e) if t=='f' else b.max()*2)/taille;n=int((30 if loin else 70)*max(1,min(g/.05,6 if peint else 2.5))*z_)
            if peint: M=voisins(np.eye(len(pal[0]),dtype=np.float32)[proche(T,cd,pal)],F,2)
            else: M=np.zeros((len(V),1),np.float32);M[:]=1
            R.append(aplats(V,N,F,M,pal if peint else (T[:1],cd[:1]),ombre,n,.04))
        else: R.append(uni(V,N,F,T,code,ombre))
    return R
# ------------------------------------------------------------------ yeux
def calotte(c,B,axe,ang,col,code,k=1.,nu=14,nv=3):
    """calotte de boule : B colonnes (cote, haut, dehors) en metres, axe dans ce repere, demi-ouverture ang"""
    z=axe/np.linalg.norm(axe);x=np.cross([0,1,0] if abs(z[1])<.9 else [1,0,0],z);x/=np.linalg.norm(x);y=np.cross(z,x);b=np.linspace(0,ang,nv+1)[1:];a=np.arange(nu)*2*math.pi/nu
    U=np.array([z]+[z*math.cos(j)+(x*math.cos(i)+y*math.sin(i))*math.sin(j) for j in b for i in a]);F=[(0,1+i,1+(i+1)%nu) for i in range(nu)]
    for j in range(nv-1):
        for i in range(nu): p,q=1+j*nu+i,1+j*nu+(i+1)%nu;F+=[(p,p+nu,q+nu),(p,q+nu,q)]
    F=np.array(F);V=U@B.T*k+c;N=U@np.linalg.inv(B);N/=np.linalg.norm(N,axis=1)[:,None]
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);
    if (n*N[F].mean(1)).sum()<0: F=F[:,::-1]
    t=np.zeros((len(F),3,2));t[...,1]=code;return V[F],np.broadcast_to(A(col),(len(F),3,3)).copy(),t,N[F]
def yeux(p):
    """reconnait les yeux dessines (blanc ou iris, puis pupille noire), les retire des formes -> [(centre, rayons, couleur, code, direction)], formes"""
    sh=p.sh;ote=set();Y=[];noir=lambda q:q[0] in 'be' and isinstance(q[5],str) and q[5] in(NOIR,'#141210')
    for i,q in enumerate(sh):
        if not noir(q): continue
        c,r=q[1],q[2];L=[]
        for j in range(max(0,i-4),i):
            a=sh[j]
            if a[0] in 'be' and j not in ote and not noir(a) and not callable(a[5]) and np.sign(a[1][0])==np.sign(c[0]) and (np.abs(a[1]-c)<=(a[2]+r)*1.15+1e-6).all() and a[2][1:].max()>=r[1:].min()*.95: L.append(j)
        if not L: continue
        a=sh[L[-1]];ote|={i,*L};pe=None;R=max(a[2][1],a[2][2]*.72)*(1.3 if a[0]=='b' else 1.12);d=c-a[1]
        for j in range(max(0,i-6),min(len(sh),i+5)): # arcade et reflet dessines : remplaces par la paupiere
            z=sh[j]
            if z[0]=='c' and np.sign(z[1][0])==np.sign(c[0]) and np.linalg.norm((z[1]+z[2])/2-a[1])<R*4.2 and max(z[3],z[4])<R*2: ote.add(j);pe=z[5] if not callable(z[5]) else pe
            if z[0]=='b' and isinstance(z[5],str) and z[5]=='#ffffff' and np.linalg.norm(z[1]-c)<R*2: ote.add(j)
        Y.append((a[1],R,a[5],a[6],d,pe))
    return Y,[q for i,q in enumerate(sh) if i not in ote]
def pose_yeux(p,Y,f,o,w,loin):
    """yeux ronds poses sur la peau : f grille pleine (bordee), o son origine, w son pas"""
    Q=[];g=gaussian_filter(f,2.2) if f is not None else None;mech=getattr(p,'mechant',False)
    at=lambda G,P:map_coordinates(G,((P-o)/w-.5).reshape(-1,3).T,order=1,mode='nearest')
    for c,R,col,code,d,pau in Y:
        sg=np.sign(c[0]) or 1;face=abs(d[2])>abs(d[0])*2.2 and d[2]<0;n0=np.array([sg*.35,.05,-1.]) if face else np.array([sg*1.,.12,-.22]);n0/=np.linalg.norm(n0);n=n0;C=c
        if f is not None:
            i=int(np.clip((c[2]-o[2])/w,2,f.shape[2]-3));col_=f[:,:,i-1:i+2].any(2).any(0);yi=int((c[1]-o[1])/w);H=min(col_.sum()*w,R*9.5);R=float(np.clip(R*1.15,.17*H,.28*H))*(1. if mech else 1.1)
            t=np.arange(-3*R,3.5*R,w*.25);m=at(f,c+n0*t[:,None])>.5
            if m.any():
                C=c+n0*t[np.flatnonzero(m)[-1]];e=1.5*w;G=np.array([at(g,C+e*v)[0]-at(g,C-e*v)[0] for v in np.eye(3)]);G=-G/(np.linalg.norm(G)+1e-9);n=n0*1.1+G
                if G@n0<-.2: n=n0
                n/=np.linalg.norm(n)
        av=np.array([-sg*.35,0,-1.]);av-=n*(av@n);av/=np.linalg.norm(av);ha=np.array([0,1.,0]);ha=ha-n*ha[1];ha/=np.linalg.norm(ha);cote=av-ha*(av@ha);cote/=np.linalg.norm(cote)
        B=np.stack([cote,ha,n],1)*np.array([R,R,R*.72]);C=C-n*R*.12;K=lambda axe,ang,c_,cd,k,nu,nv:Q.append(calotte(C,B,axe,ang,c_,cd,k,nu,nv));v=lambda *x:np.array(x,float);nu=6 if loin else 14;nv=2 if loin else 3
        s=A(col);clair=s.max()-s.min()<.32;iris=vif(col)[0] if not clair else A('#5a3a22');reg=v(.22,-.02,1)
        K(v(0,0,1),1.62,'#1c1512',0,1.13,nu,nv)
        if mech:
            K(v(0,0,1),1.7,np.minimum(iris*1.05,1),1 if code else 0,1.05*1.13,nu,nv);K(reg,.55,NOIR,0,1.30,nu,max(1,nv-1))
        else:
            K(v(0,0,1),1.7,'#fbf8ee',0,1.05*1.13,nu,nv);K(reg,.86,iris,0,1.28,nu,nv);K(reg,.57,NOIR,0,1.37,nu,max(1,nv-1))
        if not loin: K(v(.02,.42,1),.21,'#ffffff',1,1.46,8,1)
        if mech:
            a=.45;pe=vif('#3a3028' if pau is None else pau)[0];K(v(math.sin(a),math.cos(a),.05),1.12,pe,0,1.48,nu,nv+1)
    return Q
# ------------------------------------------------------------------ bete entiere
class Piece:
    """piece en preparation : yeux mis a part, formes douces en grille, formes nettes"""
    def __init__(s,p,vs,pal,tours,flou,doux):
        s.p=p;s.pal=pal;s.w=w=vs*getattr(p,'fin',1.);orig=p.sh;s.Y,s.reste=yeux(p)
        try: p.sh=[q for q in s.reste if not nette(q)];s.D=douce(p,w,pal,tours,flou,doux) if p.sh else None
        finally: p.sh=orig
        s.f,s.o=s.D[4:] if s.D else (None,None);s.om=ombreur(s.f,s.o,w);s.e=binary_erosion(s.f>0).astype(np.float32) if s.D else None
    def nettes(s,taille,loin,sobre):
        E=exactes(s.p,s.reste,s.w,s.pal,s.om,taille,loin,sobre)
        if s.e is None: return E
        G=[] # rien de noye sous la peau
        for x in E:
            k=map_coordinates(s.e,((x[0].reshape(-1,3)-s.o)/s.w-.5).T,order=0).reshape(-1,3).min(1)<.5
            if k.any(): G.append([z[k] for z in x])
        return G
    def yeux(s,loin):
        if not s.Y: return []
        f,o=s.f,s.o
        if f is None: # tete entierement en formes nettes : en grille le temps de poser les yeux
            orig=s.p.sh;s.p.sh=s.reste;occ,_,org=grille(s.p,s.w);s.p.sh=orig
            if occ is not None: f=np.pad(occ,3).astype(np.float32);o=org-3*s.w
        return pose_yeux(s.p,s.Y,f,o,s.w,loin)
    def poids(s): return 0 if not s.D else len(s.D[2])**.62*(s.w**2)**.30*(getattr(s.p,'soin',2.4) if s.p.name=='head' else 1.)
def bete(P,vs,loin=False,cible=None):
    """toutes les pieces d'une espece, au plus pres du nombre de triangles vise -> [triangles]"""
    w=vs*(.8 if loin else .5);X=np.array([v for p in P for q in p.sh for v in((q[1],q[2]) if q[0] in 'cf' and (q[0]=='c' or q[4]=='add') else (q[1],) if q[0] in 'eb' else ())]);t=float(np.ptp(X,axis=0).max());cible=cible or (2000 if loin else 9000 if t>1.6 else 5600)
    pal=palette(P,vs);L=[Piece(p,w,pal,*((8,1.,3) if loin else (14,2.6,9))) for p in P];Y=[s.yeux(loin) for s in L];n=lambda E:sum(len(x[0]) for e in E for x in e)
    for sobre in range(10 if loin else 6):
        E=[s.nettes(t,loin,sobre) for s in L]
        if n(E)<cible*(.5 if any(s.D for s in L) else 1.): break
    r=max(cible-n(E)-n(Y),cible*.35);q=[s.poids() for s in L];S=sum(q) or 1;R=[]
    for s,e,y,a in zip(L,E,Y,q):
        T=e+y
        if s.D: W,N,F,M=s.D[:4];T=[aplats(W,N,F,M,pal,s.om,max(int(r*a/S),16 if loin else 60),pn=.05)]+T
        if not T: V=np.repeat(s.p.pivot[None,None],3,1);T=[(np.array(V),np.zeros((1,3,3)),np.zeros((1,3,2)),np.ones((1,3,3))*[0,1,0])]
        R.append([np.concatenate(z) for z in zip(*T)])
    return R
