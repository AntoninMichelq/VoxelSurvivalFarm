"""Formes dessinees directement en triangles (vegetaux, rochers) : boules, tiges, feuilles, blocs, revolutions. Aucune grille, chaque piece garde sa couleur franche.
M(q) accumule les pieces ; q = niveau de detail (0 pres .. 3 horizon). M.tri() rend (V,C,U,N) comme decor.mesh."""
import numpy as np, math
from functools import lru_cache
from decor import rgb,pal,shade
from lisse import normales,aviver
def rampe(cols,h):
    """couleur le long d'une echelle 0..1"""
    A=np.array([rgb(c) for c in cols]);x=np.clip(h,0,1)*(len(A)-1);i=np.minimum(x.astype(int),len(A)-2);t=(x-i)[...,None];t=t*t*(3-2*t);return A[i]*(1-t)+A[i+1]*t
def deg(cols,y0,y1): return lambda P:rampe(cols,(P[:,1]-y0)/(y1-y0))
@lru_cache(None)
def geo(f):
    """sphere en 20 f2 triangles ; f=0 : octaedre"""
    if f==0: V=np.array([(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)],float);return V,np.array([(0,2,4),(4,2,1),(1,2,5),(5,2,0),(4,3,0),(1,3,4),(5,3,1),(0,3,5)])
    a=(1+5**.5)/2;V=np.array([(-1,a,0),(1,a,0),(-1,-a,0),(1,-a,0),(0,-1,a),(0,1,a),(0,-1,-a),(0,1,-a),(a,0,-1),(a,0,1),(-a,0,-1),(-a,0,1)],float)
    T=[(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)];P=[]
    for i,j,k in T:
        g=lambda u,v:(V[i]*(f-u-v)+V[j]*u+V[k]*v)/f
        for u in range(f):
            for v in range(f-u):
                P+=[g(u,v),g(u+1,v),g(u,v+1)]
                if u+v<f-1: P+=[g(u+1,v),g(u+1,v+1),g(u,v+1)]
    P=np.array(P);P/=np.linalg.norm(P,axis=1)[:,None];_,i,F=np.unique(np.round(P*1e5).astype(int),axis=0,return_index=True,return_inverse=True);return P[i],F.ravel().reshape(-1,3)
def courbe(pts,n):
    """n+1 points sur une courbe souple passant par pts"""
    P=np.array(pts,float)
    if len(P)==2: t=np.linspace(0,1,n+1)[:,None];return P[0]*(1-t)+P[1]*t
    Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]);o=[]
    for x in np.linspace(0,len(P)-1,n+1): i=min(int(x),len(P)-2);t=x-i;a,b,c,d=Q[i:i+4];o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o)
def grappe(B,k):
    """rassemble des boules en k plus grosses, meme encombrement"""
    c=np.array([b[0] for b in B],float);r=np.array([b[1] if np.ndim(b[1]) else (b[1],b[1]*.85,b[1]) for b in B],float);i=[int(np.argmax(np.hypot(c[:,0]-c[:,0].mean(),c[:,2]-c[:,2].mean())))]
    while len(i)<min(k,len(B)): i.append(int(np.argmax(np.min([np.linalg.norm(c-c[j],axis=1) for j in i],0))))
    g=c[i]
    for _ in range(6): a=np.argmin(np.linalg.norm(c[:,None]-g[None],axis=2),1);g=np.array([c[a==j].mean(0) if (a==j).any() else g[j] for j in range(len(g))])
    o=[]
    for j in range(len(g)):
        if (a==j).any(): lo=(c-r)[a==j].min(0);hi=(c+r)[a==j].max(0);o.append(((lo+hi)/2,(hi-lo)/2))
    return o
def unit(v): v=np.array(v,float);return v/(np.linalg.norm(v)+1e-12)
def repere(d):
    """deux axes perpendiculaires a d"""
    d=unit(d);u=np.cross(d,(0,0,1) if abs(d[2])<.8 else (1,0,0));u=unit(u);return u,np.cross(d,u)
def bande(n,m,ferme=True):
    """triangles d'une grille n anneaux x m colonnes"""
    F=[]
    for i in range(n-1):
        for j in range(m if ferme else m-1): a,b=i*m+j,i*m+(j+1)%m;F+=[(a,b,a+m),(b,b+m,a+m)]
    return np.array(F)
class M:
    def __init__(s,q=0): s.q=q;s.T=[]
    def relever(s,k,i=0):
        """tourne les normales vers le ciel : feuilles minces claires des deux cotes"""
        for j in range(i,len(s.T)): V,C,U,N=s.T[j];N=N*(1-k)+np.array([0,k,0]);s.T[j]=(V,C,U,N/np.linalg.norm(N,axis=2)[...,None])
    def k(s,*v): return v[min(s.q,len(v)-1)]
    def add(s,V,F,N,col,code=0):
        """pose des triangles (points partages) ; ils se tournent du cote de leurs normales"""
        V=np.asarray(V,float);F=np.asarray(F)
        if len(F)==0: return s
        C=np.asarray(col(V) if callable(col) else col if np.ndim(col)==2 else np.tile(rgb(col),(len(V),1)),float)
        f=np.einsum('ij,ij->i',np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]),N[F].sum(1))<0;F=F.copy();F[f]=F[f][:,::-1];a=np.linalg.norm(np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]),axis=1);F=F[a>1e-9]
        U=np.zeros((len(F),3,2));U[...,1]=code;s.T.append((V[F],C[F],U,N[F]));return s
    def tri(s,vif=1.18):
        V,C,U,N=[np.concatenate(x) for x in zip(*s.T)];C=aviver(C.reshape(-1,3),vif).reshape(C.shape);return V,np.where(U[...,1:]>.75,C*.74,C),U,N # le shader multiplie les parties lumineuses
    # --- pieces
    def boule(s,c,r,col,code=0,f=None,plat=1.):
        V,F=geo(s.k(4,3,2,1) if f is None else f);r=np.array(r if np.ndim(r) else (r,)*3,float);W=V*r;W[:,1]=np.where(W[:,1]<0,W[:,1]*plat,W[:,1]);N=V/r;return s.add(W+c,F,N/np.linalg.norm(N,axis=1)[:,None],col,code)
    def touffes(s,B,cols,code=.5,creux=.5,eparse=False,f=None,bas=.35,plat=.72):
        """feuillage : B = [(centre, rayons)] ; boules qui se mordent, creux sombres, dessus clairs. A l'horizon : quelques grosses boules (toutes si eparse)"""
        if s.q==3 and not eparse: B=grappe(B,5)
        c=np.array([b[0] for b in B],float);r=np.array([b[1] if np.ndim(b[1]) else (b[1],b[1]*.85,b[1]) for b in B],float);y0=(c-r)[:,1].min();y1=(c+r)[:,1].max()
        def dans(P,j): d=(P-c[j])/r[j];d[:,1]=np.where(d[:,1]<0,d[:,1]/plat,d[:,1]);return np.linalg.norm(d,axis=1)
        def teint(P,N,h):
            S=P+N*r.mean()*.3;o=sum(np.clip(1.05-dans(S,j),0,1) for j in range(len(c)));return rampe(cols,h)*(1-creux*np.clip(o*1.5,0,1))[:,None]
        V0,F0=geo(f if f is not None else s.k(4,2,1,1));g=(1.03,1.06,1.02,1.2 if eparse else 1.1)[s.q] # q=2 sert d'ombre portee aux deux premiers : il doit rester dedans
        for j in range(len(c)):
            W=V0*r[j]*g;W[:,1]=np.where(W[:,1]<0,W[:,1]*plat,W[:,1]);P=W+c[j];N=V0/r[j];N/=np.linalg.norm(N,axis=1)[:,None];F=F0
            for m in range(len(c)):
                if m!=j: k=dans(P,m)<.98*g;F=F[~k[F].all(1)]
            s.add(P,F,N,teint(P,N,.62*(V0[:,1]*.5+.5)+.38*(P[:,1]-y0)/(y1-y0)+.02),code)
        return s
    def tige(s,pts,r,col,code=0,seg=None,n=None,bout=True,prof=None,aplati=1.,axe=None):
        """tube souple ; r : rayon(s) le long ; col : couleur, liste (base -> bout) ou f(P) ; prof(u,angle) : relief du rayon ; aplati : epaisseur relative selon axe"""
        seg=seg or s.k(8,6,4,3);n=n or max(1,s.k(3,2,1,1)*(len(pts)-1) if len(pts)>2 else 1);P=courbe(pts,n);u=np.linspace(0,1,n+1);r=np.interp(u,np.linspace(0,1,len(r)),r) if np.ndim(r) else np.full(n+1,float(r))
        d=np.gradient(P,axis=0);d/=np.linalg.norm(d,axis=1)[:,None]+1e-12;a=repere(d[0])[0] if axe is None else np.array(axe,float);R=[];th=np.arange(seg)*2*math.pi/seg
        if bout: e=r[-1];P=np.vstack([P,P[-1]+d[-1]*e*.55,P[-1]+d[-1]*e*.9]);d=np.vstack([d,d[-1:],d[-1:]]);r=np.append(r,[e*.8,e*.12]);u=np.append(u,[1,1])
        for i in range(len(P)):
            a=unit(a-d[i]*(a@d[i]));b=np.cross(d[i],a);q=np.array([1. if prof is None else prof(u[i],t) for t in th])*r[i];R.append(P[i]+np.outer(np.cos(th)*q,a)+np.outer(np.sin(th)*q*aplati,b))
        V=np.concatenate(R);F=bande(len(P),seg);N=normales(V,F);ax=np.repeat(P,seg,0);N=N if ((V-ax)*N).sum()>0 else -N;U=np.repeat(u,seg)
        return s.add(V,F,N,rampe(col,U) if isinstance(col,list) else col(V) if callable(col) else col,code)
    def feuille(s,pts,w,cols,code=0,n=6,ep=.012,creux=.18,dents=0,haut=None,pointe=True):
        """feuille epaisse le long d'une courbe : w = demi-largeur ; cols = [base, bout] ou [base, milieu, bout] ; dents : encoches de chaque cote ; creux : pli en gouttiere"""
        P=courbe(pts,n);u=np.linspace(0,1,n+1);d=np.gradient(P,axis=0);d/=np.linalg.norm(d,axis=1)[:,None]+1e-12;h=np.array((0,1,0) if haut is None else haut,float);k=np.cross(d,h);k[np.linalg.norm(k,axis=1)<.05]=repere(d[0])[0]
        for i in range(1,n+1):
            if k[i]@k[i-1]<0: k[i]*=-1
        k/=np.linalg.norm(k,axis=1)[:,None];z=np.cross(k,d);W=w*np.sin((.09+.91*u**.8)*math.pi)**.75 if pointe else w*(1-.25*u)
        if dents: W=W*np.where(np.arange(n+1)%2==1,1,1-dents);W[-1]=0
        if pointe: W[-1]=0
        av=d*(W*(.55 if dents else .0))[:,None]*np.where(np.arange(n+1)%2==1,1,0)[:,None]
        G=P-k*W[:,None]+z*(W*creux)[:,None]+av;D=P+k*W[:,None]+z*(W*creux)[:,None]+av;b=P-z*(ep*np.clip(1.4-u,.3,1))[:,None];A=rampe(cols,u);T=np.stack([G,P+z*ep*.3,D],1).reshape(-1,3);B=np.stack([G,b,D],1).reshape(-1,3);F=bande(n+1,3,False);C=np.repeat(A,3,0);C2=C*np.tile([1,.9,1],n+1)[:,None]
        Z=np.repeat(z,3,0);N=normales(T,F);N=np.where((N*Z).sum(1)[:,None]<0,-N,N);N=N*.6+Z*.4;N/=np.linalg.norm(N,axis=1)[:,None];M_=normales(B,F);M_=np.where((M_*Z).sum(1)[:,None]>0,-M_,M_)
        s.add(T,F,N,C2,code);return s.add(B,F,M_,C*.8,code)
    def losange(s,p,d,L,w,col,code=0,haut=(0,1,0),dos=True):
        """petite feuille de 4 triangles, 8 avec le dos"""
        d=unit(d);k=unit(np.cross(d,haut));z=np.cross(k,d);p=np.array(p,float);m=p+d*L*.45;T=np.array([p,m-k*w,m+z*w*.35,m+k*w,p+d*L]);F=np.array([(0,1,2),(0,2,3),(1,4,2),(2,4,3)]);N=normales(T,F);N=np.where((N@z)[:,None]<0,-N,N);C=np.array([rgb(col)*x for x in(.82,1,.93,1,1.06)]).clip(0,1);s.add(T,F,N,C,code)
        if not dos: return s
        B=T.copy();B[2]=m-z*w*.15;return s.add(B,F,-N,C*.8,code)
    def tour(s,prof,c,col,code=0,seg=None,relief=None,axe=None):
        """forme de revolution ; prof = [(rayon, hauteur)] ; relief(angle, i) : facteur du rayon ; axe : direction du haut"""
        seg=seg or s.k(16,10,7,5);th=np.arange(seg)*2*math.pi/seg;R=np.array([[(r*(1 if relief is None else relief(t,i))*math.cos(t),y,r*(1 if relief is None else relief(t,i))*math.sin(t)) for t in th] for i,(r,y) in enumerate(prof)]).reshape(-1,3);F=bande(len(prof),seg);N=normales(R,F);p=np.array(prof,float);e=np.diff(p,axis=0);e=np.vstack([e[:1],(e[1:]+e[:-1])/2,e[-1:]]) if len(p)>2 else np.vstack([e,e])
        X=np.stack([np.repeat(e[:,1],seg)*np.tile(np.cos(th),len(p)),np.repeat(-e[:,0],seg),np.repeat(e[:,1],seg)*np.tile(np.sin(th),len(p))],1);N=np.where((N*X).sum(1)[:,None]<0,-N,N)
        if axe is not None: d=unit(axe);a,b=repere(d);A=np.stack([a,d,b],1);R=R@A.T;N=N@A.T
        C=rampe(col,np.repeat(np.linspace(0,1,len(p)),seg)) if isinstance(col,list) else col
        return s.add(R+c,F,N,C,code)
    def pastille(s,p,n,a,b,col,code=0,h=.25,seg=7,haut=None):
        """petit bouton bombe pose sur une surface de normale n ; a, b : demi-axes ; haut : direction de a"""
        n=unit(n);u=repere(n)[0] if haut is None else unit(np.array(haut,float)-n*(np.array(haut,float)@n));w=np.cross(n,u);p=np.array(p,float);t=np.arange(seg)*2*math.pi/seg;m=min(a,b);E=p-n*m*.2+np.outer(np.cos(t)*a,u)+np.outer(np.sin(t)*b,w);I=p+n*m*h*.8+np.outer(np.cos(t)*a*.62,u)+np.outer(np.sin(t)*b*.62,w);V=np.vstack([E,I,p+n*m*h]);F=[]
        for i in range(seg): j=(i+1)%seg;F+=[(i,j,seg+i),(j,seg+j,seg+i),(seg+i,seg+j,2*seg)]
        N=np.vstack([(E-p)/np.linalg.norm(E-p,axis=1)[:,None]*.7+n*.7,(I-p)/np.linalg.norm(I-p,axis=1)[:,None]*.25+n,n[None]]);return s.add(V,np.array(F),N/np.linalg.norm(N,axis=1)[:,None],col,code)
    def facettes(s,V,F,col,code=0):
        """triangles plats (cristaux)"""
        V=np.asarray(V,float);F=np.asarray(F);P=V[F].reshape(-1,3);n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);n/=np.linalg.norm(n,axis=1)[:,None]+1e-12;o=V.mean(0);n=np.where(((V[F].mean(1)-o)*n).sum(1)[:,None]<0,-n,n)
        C=np.repeat(col,3,0) if np.ndim(col)==2 and len(col)==len(F) else col;return s.add(P,np.arange(len(P)).reshape(-1,3),np.repeat(n,3,0),C,code)
    def bloc(s,b,cols,code=0,n=300,f=8,sol=-.03):
        """pierre a grandes facettes douces"""
        D,F=geo(f);P,N,w=b.peau(D);C=b.teinte(w,N,cols);k=(P[:,1]<sol)[F].all(1);F=F[~k];F=reduit(P,F,N,C,n);return s.add(P,F,N,C,code)
    def calotte(s,b,col,code=0,ang=1.0,ep=.07,seg=None,ox=.35,seed=1,axe=(0,1,0)):
        """couche posee sur le dessus d'un bloc (neige, mousse) : bord ondule et bombe"""
        seg=seg or s.k(20,14,9,8);rs=np.random.default_rng(seed);t=np.arange(seg)*2*math.pi/seg;ph=rs.random(3)*6;e=ang*(1+ox*(.55*np.sin(t*2+ph[0])+.45*np.sin(t*3+ph[1])+.35*np.sin(t*5+ph[2])));V=[];Q=(0.02,.3,.6,.84,.96,1.) if s.q==0 else (.02,.5,.9,1.);ax=unit(axe);a,c=repere(ax)
        for q in Q:
            D=np.cos(e*q)[:,None]*ax+(np.sin(e*q)*np.cos(t))[:,None]*a+(np.sin(e*q)*np.sin(t))[:,None]*c;P,N,_=b.peau(D);V.append(P+N*(ep*(1-q**5)**.5 if q<1 else -.02))
        V=np.concatenate(V);F=bande(len(Q),seg);N=normales(V,F);G=V-b.c;N=N if (G*N).sum()>0 else -N;return s.add(V,F,N,col,code)
class Bloc:
    """caillou : intersection adoucie de demi-espaces ; dur grand = aretes nettes"""
    def __init__(s,c,r,seed,plans=13,dur=16):
        rs=np.random.default_rng(seed);s.c=np.array(c,float);s.r=np.array(r if np.ndim(r) else (r,)*3,float);i=np.arange(plans)+.5;h=1-2*i/plans;a=i*2.39996+rs.random()*6;d=np.stack([np.cos(a)*np.sqrt(1-h*h),h,np.sin(a)*np.sqrt(1-h*h)],1)+rs.normal(size=(plans,3))*.28;s.n=d/np.linalg.norm(d,axis=1)[:,None];s.t=rs.uniform(.74,.98,plans);s.p=dur;s.v=rs.uniform(-1,1,plans)
    def peau(s,D):
        x=D/s.r;x=x/np.linalg.norm(x,axis=1)[:,None];g=np.maximum(x@s.n.T,0)/s.t;S=(g**s.p).sum(1);x=x*(S**(-1/s.p))[:,None];w=(np.maximum(x@s.n.T,0)/s.t)**(s.p-1);N=(w/s.t)@s.n/s.r;return x*s.r+s.c,N/np.linalg.norm(N,axis=1)[:,None],w/w.sum(1)[:,None]
    def teinte(s,w,N,cols): return rampe(cols,.42+.42*N[:,1]+.16*(w@s.v))
    def point(s,d): P,N,_=s.peau(np.array([d],float));return P[0],N[0]
def reduit(P,F,N,C,n):
    """simplifie en gardant aretes et couleurs"""
    import meshoptimizer as mo
    if len(F)<=n: return F
    i=np.ascontiguousarray(F.ravel(),np.uint32);o=np.zeros_like(i);k=mo.simplify_with_attributes(o,i,P.astype(np.float32),np.concatenate([C,N],1).astype(np.float32),np.array([.1,.1,.1,.2,.2,.2],np.float32),target_index_count=n*3,target_error=.2,options=0,result_error=np.zeros(1,np.float32));return o[:k].reshape(-1,3).astype(int)
