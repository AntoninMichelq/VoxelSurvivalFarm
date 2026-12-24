"""Decor voxel : noyau (grille, maillage, GLB, rendu de controle) partage par decor_trees/props/crops/build/items.
Convention : metres, -Z = avant, couleurs sRGB ici, converties en lineaire a l'ecriture du GLB (comme glTF le demande)."""
import numpy as np, math, json, struct, colorsys
from vox import noise3, hexc
def rgb(c): return np.array(hexc(c) if isinstance(c,str) else c,float)
def shade(c,f):
    """eclaircit (f>1) ou assombrit une couleur"""
    c=rgb(c); return tuple(np.clip(c*f if f<=1 else 1-(1-c)*(2-f),0,1))
def pal(cols,s=.35,seed=0,stretch=(1,1,1)):
    """taches douces de plusieurs teintes"""
    A=np.array([rgb(c) for c in cols]);st=np.array(stretch,float)
    def f(P):
        n=noise3(P/st,s,seed+11)*.65+noise3(P/st,s*.45,seed+12)*.35
        return A[np.clip(((n-.22)/.56*len(A)).astype(int),0,len(A)-1)]
    return f
def grain(cols,seed=0):
    """teinte au hasard voxel par voxel"""
    A=np.array([rgb(c) for c in cols])
    return lambda P:A[np.clip((noise3(P+.0001,.0071,seed)*len(A)).astype(int),0,len(A)-1)]
class G:
    """grille voxel peinte forme par forme (la derniere gagne ; col=None creuse)"""
    def __init__(s,vs,off=(0,0,0),name='mesh',pivot=(0,0,0),parent=None): s.vs=vs;s.off=np.array(off,float)*vs;s.sh=[];s.name=name;s.pivot=np.array(pivot,float);s.parent=parent;s.seed=0
    def add(s,lo,hi,f,col,code=0,under=False): s.sh.append((np.minimum(lo,hi).astype(float),np.maximum(lo,hi).astype(float),f,col,code,under));return s
    def cap(s,a,b,ra,rb=None,col='#888888',code=0,sx=1,sy=1,under=False,flat=False):
        rb=ra if rb is None else rb;m0=s.vs*.55;ra=max(ra,m0);rb=max(rb,m0);a=np.array(a,float);b=np.array(b,float);R=max(ra,rb)
        def f(P):
            ab=b-a;p=P-a;t=(p@ab)/max(ab@ab,1e-9);u=np.clip(t,0,1);q=p-u[...,None]*ab;q[...,0]/=sx;q[...,1]/=sy
            m=(q**2).sum(-1)<=(ra+(rb-ra)*u)**2
            return m&(t>=-1e-6)&(t<=1+1e-6) if flat else m
        return s.add(np.minimum(a,b)-R*max(1,sx,sy),np.maximum(a,b)+R*max(1,sx,sy),f,col,code,under)
    def path(s,pts,ra,rb,col,code=0,**k):
        n=len(pts)-1
        for i in range(n): s.cap(pts[i],pts[i+1],ra+(rb-ra)*i/n,ra+(rb-ra)*(i+1)/n,col,code,**k)
        return s
    def ell(s,c,r,col,code=0,rough=0,ns=None,seed=None,flatb=1,under=False,holes=0):
        """flatb<1 : dessous aplati ; holes : trous en surface"""
        c=np.array(c,float);r=np.array(r if np.ndim(r) else (r,r,r),float);r=np.maximum(r,s.vs*.52);s.seed+=7;sd=s.seed if seed is None else seed;ns=ns or max(s.vs*2.3,min(r)*.42)
        def f(P):
            d=(P-c)/r
            if flatb!=1: d=d.copy();d[...,1]=np.where(d[...,1]<0,d[...,1]/flatb,d[...,1])
            q=np.sqrt((d**2).sum(-1))
            if rough: q=q+(noise3(P,ns,sd)-.5)*2*rough+(noise3(P,s.vs*1.7,sd+3)-.5)*rough*.7
            m=q<=1
            if holes: m&=~((q>.55)&(noise3(P,s.vs*2.1,sd+5)>1-holes))
            return m
        return s.add(c-r*(1+rough*1.4),c+r*(1+rough*1.4),f,col,code,under)
    def box(s,c,h,col,code=0,under=False):
        c=np.array(c,float);h=np.maximum(np.array(h,float),s.vs*.5)
        return s.add(c-h,c+h,lambda P:(np.abs(P-c)<=h+1e-6).all(-1),col,code,under)
    def ib(s,x0,y0,z0,x1,y1,z1,col,code=0,under=False):
        """boite en indices de voxels [debut,fin["""
        v=s.vs;a=np.array((x0,y0,z0))*v+s.off;b=np.array((x1,y1,z1))*v+s.off
        return s.add(a,b,lambda P:((P>a)&(P<b)).all(-1),col,code,under)
    def cyl(s,c,r,h,col,code=0,r2=None,rin=0,ax=1,under=False):
        """cylindre droit de base c, hauteur h le long de l'axe ax ; rin = creux"""
        c=np.array(c,float);r2=r if r2 is None else r2;R=max(r,r2);o=[i for i in range(3) if i!=ax]
        lo=c-R;hi=c+R;lo[ax]=c[ax];hi[ax]=c[ax]+h
        def f(P):
            t=(P[...,ax]-c[ax])/h;d=np.hypot(P[...,o[0]]-c[o[0]],P[...,o[1]]-c[o[1]])
            return (t>=-1e-6)&(t<=1+1e-6)&(d<=r+(r2-r)*t)&(d>=rin)
        return s.add(lo,hi,f,col,code,under)
    def pix(s,rows,cols,at,ax='zy',thick=1,codes={},th={}):
        """dessin en caracteres : 1re ligne en haut ; ax='zy' : colonnes vers +Z. at = coin bas gauche (centre du 1er voxel), epaisseur centree"""
        v=s.vs;H=len(rows);W=max(map(len,rows));M=np.full((H,W),' ')
        for j,l in enumerate(rows):
            for i,ch in enumerate(l): M[H-1-j,i]=ch
        at=np.array(at,float);at=s.off+(np.floor((at-s.off)/v+1e-6)+.5)*v;d=dict(x=0,y=1,z=2);i0,i1=d[ax[0]],d[ax[1]];i2=3-i0-i1
        for ch in sorted(set(M.ravel())-{' ','.'}):
            t=th.get(ch,thick)*v/2
            lo=np.zeros(3);hi=np.zeros(3);lo[i0]=at[i0]-v;hi[i0]=at[i0]+W*v;lo[i1]=at[i1]-v;hi[i1]=at[i1]+H*v;lo[i2]=at[i2]-t;hi[i2]=at[i2]+t
            def f(P,ch=ch,t=t):
                a=np.rint((P[...,i0]-at[i0])/v).astype(int);b=np.rint((P[...,i1]-at[i1])/v).astype(int);ok=(a>=0)&(a<W)&(b>=0)&(b<H)&(np.abs(P[...,i2]-at[i2])<=t+1e-6)
                return ok&(M[np.clip(b,0,H-1),np.clip(a,0,W-1)]==ch)
            s.add(lo,hi,f,cols[ch],codes.get(ch,0))
        return s
    def grid(s):
        v=s.vs;lo=np.min([a for a,*_ in s.sh],0);hi=np.max([b for _,b,*_ in s.sh],0)
        o=np.floor((lo-s.off)/v).astype(int)-1;n=np.ceil((hi-s.off)/v).astype(int)+1-o;org=o*v+s.off
        occ=np.zeros(n,bool);col=np.zeros((*n,3),np.uint8);code=np.zeros(n,np.uint8)
        for a,b,f,c,k,under in s.sh:
            i0=np.maximum(np.floor((a-org)/v).astype(int)-1,0);i1=np.minimum(np.ceil((b-org)/v).astype(int)+1,n);sl=tuple(slice(x,y) for x,y in zip(i0,i1))
            P=np.stack(np.meshgrid(*[org[i]+(np.arange(i0[i],i1[i])+.5)*v for i in range(3)],indexing='ij'),-1)
            m=f(P)
            if under: m&=~occ[sl]
            if not m.any(): continue
            if c is None: occ[sl][m]=False;continue
            occ[sl][m]=True;code[sl][m]=round(k*2)
            col[sl][m]=np.clip((c(P[m]) if callable(c) else rgb(c))*255+.5,0,255)
        return occ,col,code,org
def reduce(g,f,vs,wood=1.6,vol=1.12):
    """LOD : blocs de f^3 voxels, seuil choisi pour garder le volume ; bois favorise pour ne pas perdre les troncs"""
    occ,col,code,org=g;ref=np.round(org/vs).astype(int);pre=ref%f;n=np.array(occ.shape)+pre;post=(-n)%f
    p=[(a,b) for a,b in zip(pre,post)];O=np.pad(occ,p);C=np.pad(col,p+[(0,0)]);K=np.pad(code,p)
    m=np.array(O.shape)//f
    def bl(a): return a.reshape(m[0],f,m[1],f,m[2],f,*a.shape[3:]).transpose(0,2,4,1,3,5,*range(6,a.ndim+3)).reshape(*m,f**3,*a.shape[3:])
    o=bl(O);c=bl(C);k=bl(K);cov=o.mean(-1);w=((k==0)&o).mean(-1);sc=cov+w*(wood-1)
    s=np.sort(sc[sc>0])[::-1];N=min(len(s)-1,int(occ.sum()*vol/f**3));R=sc>=max(s[N],.06)
    from scipy.ndimage import label
    lb,nl=label(R,np.ones((3,3,3)))
    if nl>1: sz=np.bincount(lb.ravel());sz[0]=0;R=np.isin(lb,np.flatnonzero(sz>=max(4,sz.max()*.02))) # pas de bloc flottant
    # teinte dominante : couleur la plus frequente du bloc parmi le code majoritaire
    I=np.argwhere(R);cc=np.zeros((*m,3),np.uint8);kk=np.zeros(m,np.uint8)
    for i in map(tuple,I):
        oo=o[i];ks=k[i][oo];kb=np.bincount(ks,weights=np.where(ks==0,wood,1)).argmax();q=c[i][oo][ks==kb]
        u,ct=np.unique(q,axis=0,return_counts=True);cc[i]=u[ct.argmax()];kk[i]=kb
    return R,cc,kk,(ref-pre)*vs
def fill(occ):
    """bouche les cavites fermees (faces jamais vues)"""
    from scipy.ndimage import binary_fill_holes
    return binary_fill_holes(occ)
def macro(g,vs,k=.45,r=.55,lv=6,codes=(1,)):
    """grande occlusion : assombrit par paliers ce qui est enfoui sous ou entre d'autres touffes"""
    from scipy.ndimage import uniform_filter
    occ,col,code,org=g;n=max(1,int(round(r/vs)));p=2*n;B=np.pad(occ.astype(np.float32),p)
    b=uniform_filter(B,2*n+1);up=np.roll(b,-n,1)[p:-p,p:-p,p:-p];q=np.clip((up-.22)/.5,0,1);q=np.round(q*lv)/lv;m=occ&np.isin(code,codes);col=col.copy();col[m]=col[m]*(1-k*q[m])[:,None];return occ,col,code,org
_D=np.array([d for d in np.stack([np.cos(np.arange(60)*2.39996)*np.sqrt(1-(1-2*(np.arange(60)+.5)/60)**2),1-2*(np.arange(60)+.5)/60,np.sin(np.arange(60)*2.39996)*np.sqrt(1-(1-2*(np.arange(60)+.5)/60)**2)],1)])
def seen(occ,F,ax,sg,n=90):
    """une face est gardee si au moins un rayon s'echappe"""
    v=np.zeros(len(F),bool);sh=np.array(occ.shape)
    for d in _D[_D[:,ax]*sg>.08]:
        J=np.flatnonzero(~v)
        if not len(J): break
        p=F[J]+.5;a=np.ones(len(J),bool);out=np.zeros(len(J),bool)
        for t in range(1,n):
            q=np.floor(p+d*t).astype(int);o=((q<0)|(q>=sh)).any(1);out|=o&a;a&=~o
            if not a.any(): break
            i=np.flatnonzero(a);a[i]=~occ[tuple(q[i].T)]
        v[J]=out|a
    return v
def mesh(g,vs,ao=.42,merge=True,bottom=True,keepcav=False,aolv=3,flatleaf=False,cull=False):
    """-> quads (n,4,3), couleurs sRGB (n,4,3), uv (n,4,2), normales (n,3) ; fusion gloutonne 2D"""
    occ,col,code,org=g
    if not keepcav: occ=fill(occ)
    occ=np.pad(occ,1);col=np.pad(col,((1,1),(1,1),(1,1),(0,0)));code=np.pad(code,1);org=org-vs;out=[]
    full=np.argwhere(occ);ymin=full[:,1].min()
    for ax in range(3):
        u,v=(ax+1)%3,(ax+2)%3
        for sg in(1,-1):
            I=np.argwhere(occ&~np.roll(occ,-sg,ax))
            if ax==1 and sg<0 and not bottom: I=I[I[:,1]>ymin]
            if not len(I): continue
            if cull: F=I.copy();F[:,ax]+=sg;I=I[seen(occ,F,ax,sg)]
            K=np.concatenate([col[tuple(I.T)],code[tuple(I.T)][:,None]],1).astype(np.int64)
            if ao:
                F=I.copy();F[:,ax]+=sg;A=[]
                def oc(du,dv): J=F.copy();J[:,u]+=du;J[:,v]+=dv;return occ[tuple(J.T)].astype(int)
                for du,dv in((-1,-1),(1,-1),(1,1),(-1,1)): a,b,c=oc(du,0),oc(0,dv),oc(du,dv);A.append(np.where((a&b)==1,3,a+b+c))
                A=np.stack(A,1)
                if flatleaf: lf=(K[:,3]==1)|(flatleaf=='tout');A[lf]=np.array([0,0,0,0,1,1,1,1,2,2,2,2,3])[A[lf].sum(1)][:,None]
                if aolv==2: A=np.array([0,0,2,3])[A]
            else: A=np.zeros((len(I),4),int)
            key=np.concatenate([K,A],1);lu=np.ones(len(I),int);lv=lu.copy()
            def run(I,key,lu,lv,a,b,L,O,can):
                od=np.lexsort((I[:,a],I[:,b],*key.T,O,I[:,ax]));I,key,lu,lv,L,O,can=[x[od] for x in(I,key,lu,lv,L,O,can)]
                j=np.zeros(len(I),bool);j[1:]=(I[1:,ax]==I[:-1,ax])&(I[1:,b]==I[:-1,b])&(I[1:,a]==I[:-1,a]+L[:-1])&(O[1:]==O[:-1])&(key[1:]==key[:-1]).all(1)&can[1:]
                st=np.flatnonzero(~j);cnt=np.add.reduceat(L,st);return I[st],key[st],lu[st],lv[st],cnt
            if merge:
                I,key,lu,lv,c=run(I,key,lu,lv,u,v,lu,lv,(key[:,4]==key[:,5])&(key[:,7]==key[:,6]));lu=c
                I,key,lu,lv,c=run(I,key,lu,lv,v,u,lv,lu,(key[:,4]==key[:,7])&(key[:,5]==key[:,6]));lv=c
            q=np.zeros((len(I),4,3))
            for k,(a,b) in enumerate(((0,0),(1,0),(1,1),(0,1))): q[:,k]=I;q[:,k,ax]+=(sg>0);q[:,k,u]+=a*lu;q[:,k,v]+=b*lv
            sh=1-ao*key[:,4:]/3.;cc=(key[:,None,:3]/255.)*sh[...,None]
            uv=np.zeros((len(I),4,2));uv[...,0]=vs;uv[...,1]=(key[:,3]/2.)[:,None]
            fl=(sh[:,0]+sh[:,2])<(sh[:,1]+sh[:,3])
            for x in(q,cc): x[fl]=np.roll(x[fl],-1,1)
            if sg<0: q=q[:,::-1];cc=cc[:,::-1]
            N=np.zeros((len(I),3));N[:,ax]=sg;out.append((q*vs+org,cc,uv,N))
    return [np.concatenate(x) for x in zip(*out)]
def lin(c): return np.where(c<=.04045,c/12.92,((np.clip(c,0,1)+.055)/1.055)**2.4)
def glb(path,parts):
    """parts : [(nom, pivot, parent, quads)] -> GLB (couleur COLOR_0 lineaire 8 bits, UV codes)"""
    bv=[];ac=[];bin=b'';me=[];no=[];ix={p[0]:i for i,p in enumerate(parts)};pv={p[0]:np.array(p[1],float) for p in parts}
    def put(a,ct,ty,tg,**k):
        nonlocal bin
        b=a.tobytes();b+=b'\0'*(-len(b)%4);bv.append(dict(buffer=0,byteOffset=len(bin),byteLength=len(b),target=tg));bin+=b
        ac.append(dict(bufferView=len(bv)-1,componentType=ct,count=len(a),type=ty,**k));return len(ac)-1
    for nm,p,par,(V,C,U,N) in parts:
        n=len(V);W=(V-pv[nm]).reshape(-1,3).astype(np.float32);c=np.full((n*4,4),255,np.uint8);c[:,:3]=lin(C.reshape(-1,3))*255+.5
        f=(np.arange(n)[:,None]*4+np.array([0,2,1,0,3,2]))  # sens retabli plus bas si besoin
        f=(np.arange(n)[:,None]*4+np.array([0,1,2,0,2,3])).ravel()
        at=dict(POSITION=put(W,5126,'VEC3',34962,min=W.min(0).tolist(),max=W.max(0).tolist()),NORMAL=put(np.repeat(N,4,0).astype(np.float32),5126,'VEC3',34962),
            TEXCOORD_0=put(U.reshape(-1,2).astype(np.float32),5126,'VEC2',34962),COLOR_0=put(c,5121,'VEC4',34962,normalized=True))
        idx=put(f.astype(np.uint16),5123,'SCALAR',34963) if n*4<65536 else put(f.astype(np.uint32),5125,'SCALAR',34963)
        me.append(dict(name=nm,primitives=[dict(attributes=at,indices=idx,material=0)]))
        nd=dict(name=nm,mesh=len(me)-1,translation=(pv[nm]-(pv[par] if par else 0)).tolist());ch=[ix[q[0]] for q in parts if q[2]==nm]
        if ch: nd['children']=ch
        no.append(nd)
    js=dict(asset=dict(version='2.0',generator='decor.py'),scene=0,scenes=[dict(nodes=[i for i,p in enumerate(parts) if not p[2]])],nodes=no,meshes=me,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(bin))],
        materials=[dict(name='vox',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.92))])
    j=json.dumps(js,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(bin))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(bin),b'BIN\0')+bin)
def view(Q,size=96,yaw=-40,pitch=25,roll=0,bg=None,tint=None,ss=3,outline=0,fit=.94,scale=None):
    """rendu orthographique avec tampon de profondeur, eclairage doux. Q : liste de quads"""
    from PIL import Image
    V=np.concatenate([q[0] for q in Q]);C=np.concatenate([q[1] for q in Q]);U=np.concatenate([q[2] for q in Q]);N=np.concatenate([q[3] for q in Q]);k=U[:,0,1]
    C=C.copy()
    if tint is not None: C[k==.5]*=rgb(tint)
    y,p,r=[math.radians(a) for a in(yaw,pitch,roll)]
    M=np.array([[math.cos(r),-math.sin(r),0],[math.sin(r),math.cos(r),0],[0,0,1]])@np.array([[1,0,0],[0,math.cos(p),-math.sin(p)],[0,math.sin(p),math.cos(p)]])@np.array([[math.cos(y),0,math.sin(y)],[0,1,0],[-math.sin(y),0,math.cos(y)]])
    W=V@M.T;n=N@M.T;vis=n[:,2]>1e-3;W,C,k,n=W[vis],C[vis],k[vis],n[vis]
    L=np.clip(n@(np.array([-.42,.75,.55])/1.02),0,1)*.62+.5;L=np.where(k==1,1.12,L)
    S=size*ss;lo=W[...,:2].reshape(-1,2).min(0);hi=W[...,:2].reshape(-1,2).max(0);sc=scale*ss if scale else S*fit/max(hi-lo);c=(lo+hi)/2
    X=(W[...,0]-c[0])*sc+S/2;Y=-(W[...,1]-c[1])*sc+S/2;Z=W[...,2]
    zb=np.full((S,S),-1e9);im=np.zeros((S,S,4),np.float32)
    # echantillonnage de chaque quad (parallelogramme) a pas sous-pixel
    e1=np.hypot(X[:,1]-X[:,0],Y[:,1]-Y[:,0]);e2=np.hypot(X[:,3]-X[:,0],Y[:,3]-Y[:,0]);nu=np.maximum(1,np.ceil(e1*1.5)).astype(int);nv=np.maximum(1,np.ceil(e2*1.5)).astype(int)
    lim=2_000_000;cnt=nu*nv;i0=0
    while i0<len(cnt):
        cs=np.cumsum(cnt[i0:]);i1=i0+max(1,int(np.searchsorted(cs,lim)));ct=cnt[i0:i1];id=np.repeat(np.arange(i0,i1),ct);t=np.arange(len(id))-np.repeat(np.cumsum(ct)-ct,ct)
        a=((t%nu[id])+.5)/nu[id];b=((t//nu[id])+.5)/nv[id];w=np.stack([(1-a)*(1-b),a*(1-b),a*b,(1-a)*b],1)
        x=(X[id]*w).sum(1).astype(int);yy=(Y[id]*w).sum(1).astype(int);z=(Z[id]*w).sum(1);ok=(x>=0)&(x<S)&(yy>=0)&(yy<S);x,yy,z,id,w=x[ok],yy[ok],z[ok],id[ok],w[ok]
        np.maximum.at(zb,(yy,x),z);m=z>=zb[yy,x]-1e-9;x,yy,id,w=x[m],yy[m],id[m],w[m]
        im[yy,x,:3]=np.clip((C[id]*w[...,None]).sum(1)*L[id][:,None],0,1);im[yy,x,3]=1;i0=i1
    if outline:
        from scipy.ndimage import binary_dilation
        a=im[...,3]>0;d=binary_dilation(a,iterations=round(outline*ss))&~a;im[d]=(.07,.06,.09,.92)
    pm=im.copy();pm[...,:3]*=im[...,3:];pm=pm.reshape(size,ss,size,ss,4).mean((1,3));A=pm[...,3:];o=np.concatenate([pm[...,:3]/np.maximum(A,1e-6),A],-1)
    I=Image.fromarray((np.clip(o,0,1)*255+.5).astype(np.uint8),'RGBA')
    if bg: b=Image.new('RGBA',I.size,bg);b.alpha_composite(I);I=b
    return I
