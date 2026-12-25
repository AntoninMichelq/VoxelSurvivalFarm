"""Formes de dessin anime en vrais triangles : pave aux aretes rondes, prisme biseaute, solide de revolution, tuyau, caillou.
Limites de couleur nettes, dimensions exactes, peu de triangles. Sert aux constructions et aux objets ; la peau lisse (lisse.py) sert au vivant.
Metres, -Z = avant, couleurs sRGB. Chaque forme rend F, on enchaine : f.pave(..).tour(..)"""
import numpy as np, math
from contextlib import contextmanager
from decor import rgb,shade
from lisse import aviver
from vox import noise3
VIF=1.12
def rot(rx=0,ry=0,rz=0):
    """rotation en degres, autour de z puis x puis y"""
    a,b,c=np.radians((rx,ry,rz));X=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]);Y=np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]);Z=np.array([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]]);return Y@X@Z
def vers(d):
    """rotation qui amene +Y sur d"""
    y=np.array(d,float);y/=np.linalg.norm(y);a=np.array([0,0,1.]) if abs(y[2])<.9 else np.array([1.,0,0]);x=np.cross(y,a);x/=np.linalg.norm(x);return np.stack([x,y,np.cross(x,y)],1)
def normales(V,F,angle):
    """normale de chaque coin : moyenne des faces voisines qui tournent de moins de angle degres"""
    from scipy.sparse import coo_matrix
    g=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);u=g/(np.linalg.norm(g,axis=1)[:,None]+1e-15);n=len(F)
    B=coo_matrix((np.ones(3*n),(np.arange(3*n),F.ravel())),(3*n,len(V))).tocsr();P=(B@B.T).tocoo();i,j=P.row,P.col;k=(u[i//3]*u[j//3]).sum(1)>math.cos(math.radians(angle))-1e-9
    N=np.zeros((3*n,3));np.add.at(N,i[k],g[j[k]//3]);return (N/(np.linalg.norm(N,axis=1)[:,None]+1e-15)).reshape(n,3,3)
def oreilles(p):
    """triangles d'un polygone simple oriente dans le sens direct"""
    I=list(range(len(p)));T=[];X=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    while len(I)>3:
        for k in range(len(I)):
            a,b,c=I[k-1],I[k],I[(k+1)%len(I)]
            if X(p[a],p[b],p[c])<=1e-12: continue
            if any(X(p[a],p[b],p[q])>=-1e-12 and X(p[b],p[c],p[q])>=-1e-12 and X(p[c],p[a],p[q])>=-1e-12 for q in I if q not in(a,b,c)): continue
            T.append((a,b,c));I.pop(k);break
        else: I.pop(0)
    return T+[tuple(I)]
def retrait(p,d):
    """polygone direct rentre de d (nombre ou une valeur par cote)"""
    n=len(p);p=np.asarray(p,float);d=np.broadcast_to(np.asarray(d,float),(n,));e=np.roll(p,-1,0)-p;e/=np.linalg.norm(e,axis=1)[:,None]+1e-15;m=np.stack([-e[:,1],e[:,0]],1);o=np.empty_like(p)
    for i in range(n):
        a,b=m[i-1],m[i];D=a[0]*b[1]-a[1]*b[0]
        o[i]=p[i]+(a*(d[i-1]+d[i])/2 if abs(D)<.12 else np.array([d[i-1]*b[1]-a[1]*d[i],a[0]*d[i]-d[i-1]*b[0]])/D)
    return o
def rond(p,r,n=2,sauf=()):
    """arrondit les coins d'un polygone ; sauf : numeros de coins laisses vifs"""
    p=[np.array(q,float) for q in p];o=[]
    for i,q in enumerate(p):
        if i in sauf: o.append(q);continue
        a,b=p[i-1]-q,p[(i+1)%len(p)]-q;la,lb=np.linalg.norm(a),np.linalg.norm(b);k=min(r,la*.48,lb*.48);A,B_=q+a/la*k,q+b/lb*k
        for t in np.linspace(0,1,n+1): o.append(A*(1-t)**2+2*q*t*(1-t)+B_*t*t)
    return np.array(o)
def courbe(P,k=4,ferme=False):
    """courbe douce passant par les points"""
    P=np.array(P,float);n=len(P)
    if n<3: return P
    G=lambda i:P[i%n] if ferme else P[i] if 0<=i<n else (2*P[0]-P[1] if i<0 else 2*P[-1]-P[-2]);o=[]
    for i in range(n if ferme else n-1):
        a,b,c,d=G(i-1),G(i),G(i+1),G(i+2)
        for t in np.arange(k)/k: o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o if ferme else o+[P[-1]])
def rect(x0,y0,x1,y1): return np.array([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],float)
def disque(r,n=12,c=(0,0),ry=None,a0=0): a=np.arange(n)*2*math.pi/n+a0;return np.stack([c[0]+r*np.cos(a),c[1]+(ry or r)*np.sin(a)],1)
class F:
    def __init__(s,name='mesh',pivot=(0,0,0),parent=None): s.name=name;s.pivot=np.array(pivot,float);s.parent=parent;s.L=[];s.M=np.eye(3);s.T=np.zeros(3);s.k=0
    @contextmanager
    def a(s,t=(0,0,0),rx=0,ry=0,rz=0,e=1,R=None):
        """repere local : place t, rotation, echelle"""
        m=(s.M,s.T);A=(rot(rx,ry,rz) if R is None else R)@np.diag(np.broadcast_to(np.asarray(e,float),(3,)));s.T=s.T+s.M@np.array(t,float);s.M=s.M@A
        try: yield s
        finally: s.M,s.T=m
    def tri(s,V,C,N,code=0):
        """C : une couleur, une par triangle ou une par coin"""
        V=np.asarray(V,float);n=len(V)
        if not n: return s
        C=rgb(C) if isinstance(C,(str,tuple)) else np.asarray(C,float);C=np.broadcast_to(C[:,None] if C.ndim==2 else C,(n,3,3))
        N=np.asarray(N)@np.linalg.inv(s.M);V=V@s.M.T+s.T
        if np.linalg.det(s.M)<0: V,C,N=V[:,::-1],C[:,::-1],N[:,::-1]
        k=np.linalg.norm(np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]),axis=1)>1e-10;U=np.zeros((n,3,2));U[...,1]=code
        s.L.append((V[k],np.clip(aviver(C.reshape(-1,3),VIF),0,1).reshape(n,3,3)[k],U[k],(N/(np.linalg.norm(N,axis=-1)[...,None]+1e-15))[k]));return s
    def maille(s,V,Fa,C,code=0,angle=50,fn=None):
        """maillage indexe ; C : couleur, ou une par face, ou fonction du centre des faces ; fn deforme les points"""
        V=np.asarray(V,float);Fa=np.asarray(Fa,int);V=fn(V) if fn else V
        if callable(C): C=C(V[Fa].mean(1))
        return s.tri(V[Fa],C,normales(V,Fa,angle),code)
    # ------------------------------------------------------------ pave
    def pave(s,lo,hi,col,r=.02,joint='',cj=None,sans='',code=0,**fc):
        """pave aux aretes rondes (44 triangles). joint : axes dont les faces, donc les aretes, tournent au sombre ; sans : faces cachees a omettre ('-y+z') ; x=,y_=.. couleur d'une face"""
        lo,hi=np.minimum(lo,hi).astype(float),np.maximum(lo,hi).astype(float);c,h=(lo+hi)/2,(hi-lo)/2;r=min(r,h.min()*.98);A=[];col=rgb(col);cj=shade(col,.5) if cj is None else rgb(cj);om={(('xyz'.index(sans[i+1])),1 if sans[i]=='+' else -1) for i in range(0,len(sans),2)}
        fcol=lambda a,q:rgb(fc['xyz'[a]+('' if q>0 else '_')]) if 'xyz'[a]+('' if q>0 else '_') in fc else np.array(cj) if 'xyz'[a] in joint else col
        def p(a,q,b,t,d,u): v=np.zeros(3);v[a]=q*h[a];v[b]=t*(h[b]-r);v[d]=u*(h[d]-r);n=np.zeros(3);n[a]=q;return v+c,n,fcol(a,q)
        for a in range(3):
            b,d=(a+1)%3,(a+2)%3
            for q in(-1,1):
                if (a,q) not in om: A.append([p(a,q,b,t,d,u) for t,u in((-1,-1),(1,-1),(1,1),(-1,1))])
                if r>1e-4: # arete vers la face voisine b
                    for t in(-1,1): A.append([p(a,q,b,t,d,-1),p(a,q,b,t,d,1),p(b,t,a,q,d,1),p(b,t,a,q,d,-1)])
        if r>1e-4: A+=[[p(0,x,1,y,2,z),p(1,y,0,x,2,z),p(2,z,0,x,1,y)] for x in(-1,1) for y in(-1,1) for z in(-1,1)]
        V,N,C=[],[],[]
        for f in A:
            for t in((0,1,2),(0,2,3))[:len(f)-2]:
                v=[f[i] for i in t];X=np.array([q[0] for q in v]);
                if np.cross(X[1]-X[0],X[2]-X[0])@(X.mean(0)-c)<0: v=v[::-1]
                V.append([q[0] for q in v]);N.append([q[1] for q in v]);C.append([q[2] for q in v])
        return s.tri(V,np.array(C),N,code)
    def bloc(s,c,d,col,r=.02,**k): c,d=np.array(c,float),np.array(d,float);return s.pave(c-d/2,c+d/2,col,r,**k) # centre et taille
    # ------------------------------------------------------------ prisme
    def prisme(s,p,w0,w1,col,r=.02,ri=None,ax=2,cb=None,cc=None,dur=False,bouts=(1,1),cote=True,code=0,lisse=50,q=None):
        """polygone p epaissi de w0 a w1 le long de ax (plan : ax 2 = xy, 1 = xz, 0 = zy), aretes rondes de r. ri : largeur du biseau vue de face ; cb : couleur du biseau, ou liste par cote ;
        cc : couleur du chant ; dur : biseau a facettes (lame) ; bouts : faces gardees ; cote=False : chant cache, omis ; q : contour interieur (meme nombre de points)"""
        p=np.asarray(p,float);S=lambda q:(q[:,0]*np.roll(q[:,1],-1)-np.roll(q[:,0],-1)*q[:,1]).sum()
        q=None if q is None else np.asarray(q,float)
        if S(p)<0: p=p[::-1];q=None if q is None else q[::-1];ri,cb=[np.roll(np.array(x,object if x is cb else float)[::-1],-1).tolist() if isinstance(x,list) else x for x in(ri,cb)]
        K=np.linalg.norm(p-np.roll(p,1,0),axis=1)>1e-6;p=p[K];q=None if q is None else q[K];n=len(p);w0,w1=min(w0,w1),max(w0,w1);r=min(r,(w1-w0)/2);ri=r if ri is None else ri;q=q if q is not None else retrait(p,ri) if r>0 else p;pm=dict([(2,(0,1,2)),(1,(0,2,1)),(0,(2,1,0))])[ax]
        def P(u,w): o=np.zeros((len(u),3));o[:,pm[0]]=u[:,0];o[:,pm[1]]=u[:,1];o[:,pm[2]]=w;return o
        flip=ax!=2;e=np.roll(p,-1,0)-p;e=np.stack([e[:,1],-e[:,0]],1)/(np.linalg.norm(e,axis=1)[:,None]+1e-15);co=math.cos(math.radians(lisse));na,nb=e.copy(),e.copy() # normales au debut et a la fin de chaque cote
        for i in range(n):
            if e[i-1]@e[i]>co: m=e[i-1]+e[i];m/=np.linalg.norm(m);na[i]=m;nb[i-1]=m
        V,N,C=[],[],[];col=rgb(col);cs=[rgb(x) for x in cb] if isinstance(cb,list) else None;cb=col if cb is None or cs else rgb(cb);cc=col if cc is None else rgb(cc);Z=lambda w:P(np.zeros((1,2)),w)[0]
        def add(v,nn,c): V.append(v[::-1] if flip else v);N.append(nn[::-1] if flip else nn);C.append([c]*3 if np.ndim(c)==1 else c[::-1] if flip else c)
        T=oreilles([tuple(x) for x in q]);j=np.roll(np.arange(n),-1);A,B_=P(q,w0),P(q,w1);E0,E1=P(p,w0+r),P(p,w1-r);Na,Nb=P(na,0),P(nb,0);dn,up=Z(-1.),Z(1.)
        for a,b,c in T:
            if bouts[1]: add([B_[a],B_[b],B_[c]],[up]*3,col)
            if bouts[0]: add([A[c],A[b],A[a]],[dn]*3,col)
        for i in range(n):
            k=j[i];cb=cs[i] if cs else cb
            if cote and w1-w0>2*r+1e-6: add([E0[i],E0[k],E1[k]],[Na[i],Nb[i],Nb[i]],cc);add([E0[i],E1[k],E1[i]],[Na[i],Nb[i],Na[i]],cc)
            if r<=0: continue
            for ok,I,O,z,w in((bouts[1],B_,E1,up,1),(bouts[0],A,E0,dn,0)):
                if not ok: continue
                if dur: m=np.cross(O[k]-O[i],I[i]-O[i]);m=m*(1 if (w==1)!=flip else -1);m/=np.linalg.norm(m)+1e-15;ni=nk=no=np_=m;c0=c1=cb
                else: ni=nk=z;no,np_=Na[i],Nb[i];c0,c1=(col,cc) if cb is col else (cb,cb)
                t=[([O[i],O[k],I[k]],[no,np_,nk],[c1,c1,c0]),([O[i],I[k],I[i]],[no,nk,ni],[c1,c0,c0])]
                for v,m_,c in t: add(v if w else v[::-1],m_ if w else m_[::-1],c if w else c[::-1])
        return s.tri(V,np.array(C),N,code)
    # ------------------------------------------------------------ revolution
    def tour(s,c,prof,col,n=12,d=None,e=(1,1),angle=46,code=0,fn=None,a0=0,arc=None):
        """profil [(rayon,hauteur[,couleur])] de bas en haut par l'exterieur, tourne autour de +Y (ou de d) depuis c ; la couleur d'un point vaut pour le segment qui y arrive"""
        R=np.array([(q[0],q[1]) for q in prof],float);cs=[rgb(q[2]) if len(q)>2 and q[2] is not None else rgb(col) for q in prof];m=len(R);A=np.arange(n)*2*math.pi/n+a0
        V=np.stack([R[:,0,None]*np.cos(A)*e[0],np.repeat(R[:,1,None],n,1),R[:,0,None]*np.sin(A)*e[1]],-1).reshape(-1,3);Fa,C=[],[]
        for i in range(m-1):
            for k in range(n):
                a,b,q,t=i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k
                if R[i,0]>1e-9: Fa.append((a,q,b) if R[i+1,0]>1e-9 else (a,i*n+n,b));C.append(cs[i+1])
                if R[i+1,0]>1e-9: Fa.append((a if R[i,0]>1e-9 else i*n,t,q));C.append(cs[i+1])
        V=np.vstack([V,V[-1:]]) # les points d'un pole se confondent
        for i in range(m):
            if R[i,0]<=1e-9: Fa=[tuple(i*n if i*n<=x<i*n+n else x for x in f) for f in Fa]
        Fa=[tuple(((m-1)*n if x==i*n+n and R[i+1,0]<=1e-9 and i==m-2 else x) for x in f) for i,f in((min((min(f))//n,m-2),f) for f in Fa)]
        with s.a(c,R=vers(d) if d is not None else np.eye(3)): return s.maille(V,Fa,np.array(C),code,angle,fn)
    def boule(s,c,r,col,n=10,m=6,code=0,fn=None,d=None,bas=-1,haut=1,angle=70):
        """ellipsoide ; bas/haut : tranche gardee, en fraction du rayon ; col fonction : couleur d'apres le centre des faces (repere de la boule)"""
        r=np.broadcast_to(np.asarray(r,float),(3,));t=np.linspace(math.asin(bas),math.asin(haut),m+1);R=[(math.cos(x) if abs(math.cos(x))>1e-6 else 0,math.sin(x)) for x in t]
        if bas>-1: R=[(0,bas)]+R
        if haut<1: R=R+[(0,haut)]
        with s.a(c,R=(vers(d) if d is not None else np.eye(3))@np.diag(r)): return s._t(R,col,n,code,fn,angle,r)
    def _t(s,R,col,n,code,fn,angle,r):
        # normales prises dans l'espace deforme : la matrice d'echelle s'en charge
        k=len(s.L);s.tour((0,0,0),R,'#ffffff' if callable(col) else col,n,angle=angle,code=code,fn=fn)
        if callable(col): V,C,U,N=s.L[k];W=(V.mean(1)-s.T)@np.linalg.inv(s.M).T;s.L[k]=(V,np.broadcast_to(aviver(np.array(col(W)),VIF)[:,None],C.shape),U,N)
        return s
    def cyl(s,c,r,h,col,r2=None,n=12,b=.012,d=None,bout=None,code=0,e=(1,1)):
        """cylindre ou cone tronque aux bords ronds, base c ; bout : couleur des disques"""
        r2=r if r2 is None else r2;b=min(b,h*.45,r*.6,r2*.6);k=bout or col;return s.tour(c,[(0,0),(r-b,0,k),(r,b,col),(r2,h-b,col),(r2-b,h,col),(0,h,k)],col,n,d,e,50,code)
    def anneau(s,c,R,r,col,n=16,m=6,d=None,e=(1,1),arc=1.,code=0):
        """tore ou portion de tore autour de +Y (ou d)"""
        k=max(3,int(round(n*arc)));A=np.arange(k+(arc<1))*2*math.pi*arc/k;P=np.stack([R*np.cos(A)*e[0],0*A,R*np.sin(A)*e[1]],1)
        with s.a(c,R=vers(d) if d is not None else np.eye(3)): return s.tuyau(P,r,col,m,ferme=arc>=1,k=0,code=code)
    # ------------------------------------------------------------ tuyau
    def tuyau(s,pts,r,col,n=6,k=3,bouts='rond',ferme=False,plat=None,code=0,angle=65,a0=0):
        """tube le long des points (courbe douce si k), rayon constant ou liste etalee ; plat=(direction,facteur) l'ecrase ; col : couleur ou liste (bandes) ; bouts : rond, plat"""
        P=np.array(pts,float);P=courbe(P,k,ferme) if k and len(P)>2 else P;m=len(P);r=np.atleast_1d(np.asarray(r,float));r=np.interp(np.linspace(0,1,m),np.linspace(0,1,len(r)),r) if len(r)>1 else np.full(m,r[0])
        T=np.gradient(P,axis=0) if not ferme else np.roll(P,-1,0)-np.roll(P,1,0);T/=np.linalg.norm(T,axis=1)[:,None]+1e-15
        if bouts=='rond' and not ferme:
            G=lambda i,q:[(P[i]+T[i]*q*r[i]*h,r[i]*w,T[i]) for h,w in((.55,.84),(.9,.42))];a=[x for x in G(0,-1)][::-1];b=G(-1,1);P=np.array([x[0] for x in a]+list(P)+[x[0] for x in b]);r=np.array([x[1] for x in a]+list(r)+[x[1] for x in b]);T=np.array([x[2] for x in a]+list(T)+[x[2] for x in b]);m=len(P)
        u=np.cross(T[0],[0,0,1] if abs(T[0][2])<.9 else [1,0,0]);A=np.arange(n)*2*math.pi/n+a0;V=[]
        for i in range(m):
            u=u-T[i]*(u@T[i]);u/=np.linalg.norm(u)+1e-15;w=np.cross(T[i],u);o=(np.outer(np.cos(A),u)+np.outer(np.sin(A),w))*r[i]
            if plat is not None: x=np.array(plat[0],float);x=x-T[i]*(x@T[i]);x/=np.linalg.norm(x)+1e-15;o=o-np.outer(o@x,x)*(1-plat[1])
            V.append(P[i]+o)
        V=np.concatenate(V);Fa,C=[],[];L=[rgb(c) for c in col] if isinstance(col,list) else [rgb(col)];M=m if ferme else m-1
        for i in range(M):
            for j in range(n): a,b,c,d=i*n+j,i*n+(j+1)%n,((i+1)%m)*n+(j+1)%n,((i+1)%m)*n+j;Fa+=[(a,b,c),(a,c,d)];C+=[L[min(len(L)-1,int(i*len(L)/M))]]*2
        if not ferme:
            for i,q in((0,1),(m-1,0)): b=len(V);V=np.vstack([V,V[i*n:i*n+n].mean(0)]);Fa+=[(b,i*n+(j+1)%n,i*n+j) if q else (b,i*n+j,i*n+(j+1)%n) for j in range(n)];C+=[L[0 if q else -1]]*n
        return s.maille(V,Fa,np.array(C),code,angle)
    def cap(s,a,b,ra,rb=None,col='#888888',n=8,**k): return s.tuyau([a,b],[ra,ra if rb is None else rb],col,n,0,**k)
    def feuille(s,pts,l,col,ep=.18,n=6,haut=(0,1,0),bouts='rond',**k):
        """feuille, plume ou petale : fuseau aplati le long des points, largeur l"""
        P=courbe(pts,2) if len(pts)>2 else np.linspace(pts[0],pts[1],5);t=np.linspace(0,1,len(P));return s.tuyau(P,list(l*np.maximum(np.sin(math.pi*(t*.86+.07))**.8,.12)),col,n,0,bouts,plat=(haut,ep),**k)
    def flamme(s,c,r,h,seed=0,n=7):
        """langue de feu : goutte penchee, jaune au pied, orange, pointe rouge"""
        x=.4*r*math.sin(seed*2.3);z=.4*r*math.cos(seed*1.7);j,o,v=[('#ffd23e','#ff9a1e','#ff5a12'),('#ffe066','#ffb52a','#f8480e')][seed%2]
        def fn(V): V=V.copy();t=np.clip(V[:,1]/h,0,1);V[:,0]+=x*2*t**2;V[:,2]+=z*2*t**2;return V
        return s.tour(c,[(0,0),(.72*r,.05*h,j),(r,.22*h,j),(.86*r,.42*h,o),(.5*r,.68*h,v),(0,h,v)],o,n,code=1,fn=fn,angle=80,a0=seed)
    def teinte(s,k,cond,c):
        """recolore les triangles de la forme k ou cond(centre, dans le repere global) est vrai"""
        V,C,U,N=s.L[k];m=cond(V.mean(1));C=np.array(C);C[m]=aviver(np.array([rgb(c)]),VIF);s.L[k]=(V,C,U,N);return s
    def filtre(s,k,cond):
        """retire des formes posees depuis k les triangles ou cond(centre, normale) est vrai (faces cachees)"""
        for i in range(k,len(s.L)): V=s.L[i][0];g=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]);g/=np.linalg.norm(g,axis=1)[:,None]+1e-15;m=~cond(V.mean(1),g);s.L[i]=tuple(x[m] for x in s.L[i])
        return s
    def caillou(s,c,r,col,seed=0,n=9,m=6,force=.16,code=0,angle=48):
        """pierre ronde a quelques pans francs"""
        rs=np.random.default_rng(seed+100);D=rs.normal(size=(7,3));D/=np.linalg.norm(D,axis=1)[:,None];K=rs.uniform(.74,.95,7)
        def fn(V):
            V=V*(1+(noise3(V+seed*3.1+9,.9,seed)-.5)*2*force)[:,None]
            for d,k in zip(D,K): h=V@d;V=V-np.outer(np.maximum(h-k,0),d)
            return V
        return s.boule(c,r,col,n,m,code,fn,angle=angle)
    # ------------------------------------------------------------ petits details
    def clou(s,c,d,r=.022,col='#59636d',h=.012,n=6): return s.tour(c,[(r,-.004),(r*.95,h*.45),(r*.5,h),(0,h)],col,n,d,angle=80)
    def pose(s,q,A=np.eye(3),t=(0,0,0),e=1.,teinte=None):
        """ajoute un maillage deja fait (creature)"""
        V,C,U,N=q;A=np.array(A,float);C=teinte(C) if teinte else C;s.L.append(((V@(A*e).T+np.array(t)),C,U*0 if teinte else U,N@A.T));return s
    def q(s): return [np.concatenate([l[i] for l in s.L]) for i in range(4)]
