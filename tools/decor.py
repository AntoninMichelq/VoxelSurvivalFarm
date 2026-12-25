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
        """flatb<1 : dessous aplati ; rough : bosses rondes ; holes : ignore (feuillage plein, style dessin anime)"""
        holes=0;rough*=.55
        c=np.array(c,float);r=np.array(r if np.ndim(r) else (r,r,r),float);r=np.maximum(r,s.vs*.52);s.seed+=7;sd=s.seed if seed is None else seed;ns=ns or max(s.vs*2.3,min(r)*.42)
        def f(P):
            d=(P-c)/r
            if flatb!=1: d=d.copy();d[...,1]=np.where(d[...,1]<0,d[...,1]/flatb,d[...,1])
            q=np.sqrt((d**2).sum(-1))
            if rough: q=q+(noise3(P,ns,sd)-.5)*2*rough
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
def mesh(g,vs,ao=.42,bottom=True,keepcav=False,bornes=None,cible=None,tours=12,err=.0035,flou=.42,doux=2,vif=1.18,**k):
    """grille -> triangles lisses (V,C,U,N). bornes : boite sur laquelle les bords restent poses (pieces de construction jointives)"""
    from lisse import lisse
    occ,col,code,org=g
    if not keepcav: occ=fill(occ)
    return lisse(occ,col/255.,code,org,vs,tours,err,cible,ao,flou,bornes,bottom,doux=doux,vif=vif,**{a:b for a,b in k.items() if a in('rayon','fidele')})
def lin(c): return np.where(c<=.04045,c/12.92,((np.clip(c,0,1)+.055)/1.055)**2.4)
def glb(path,parts):
    """parts : [(nom, pivot, parent, triangles)] -> GLB (couleur COLOR_0 lineaire 8 bits, UV.y = code). Points communs soudes."""
    bv=[];ac=[];bin=b'';me=[];no=[];ix={p[0]:i for i,p in enumerate(parts)};pv={p[0]:np.array(p[1],float) for p in parts}
    def put(a,ct,ty,tg,**k):
        nonlocal bin
        b=a.tobytes();b+=b'\0'*(-len(b)%4);bv.append(dict(buffer=0,byteOffset=len(bin),byteLength=len(b),target=tg));bin+=b
        ac.append(dict(bufferView=len(bv)-1,componentType=ct,count=len(a),type=ty,**k));return len(ac)-1
    for nm,p,par,(V,C,U,N) in parts:
        n=len(V)*3;W=(V-pv[nm]).reshape(-1,3).astype(np.float32);c=np.full((n,4),255,np.uint8);c[:,:3]=lin(C.reshape(-1,3))*255+.5;M=N.reshape(-1,3).astype(np.float32);u=U.reshape(-1,2).astype(np.float32)
        K=np.concatenate([np.round(W*20000),c,np.round(M*60),u*2],1).astype(np.int64);_,i0,f=np.unique(K,axis=0,return_index=True,return_inverse=True);f=f.ravel();W,c,M,u=W[i0],c[i0],M[i0],u[i0];n=len(W)
        at=dict(POSITION=put(W,5126,'VEC3',34962,min=W.min(0).tolist(),max=W.max(0).tolist()),NORMAL=put(M,5126,'VEC3',34962),
            TEXCOORD_0=put(u,5126,'VEC2',34962),COLOR_0=put(c,5121,'VEC4',34962,normalized=True))
        idx=put(f.astype(np.uint16),5123,'SCALAR',34963) if n<65536 else put(f.astype(np.uint32),5125,'SCALAR',34963)
        me.append(dict(name=nm,primitives=[dict(attributes=at,indices=idx,material=0)]))
        nd=dict(name=nm,mesh=len(me)-1,translation=(pv[nm]-(pv[par] if par else 0)).tolist());ch=[ix[q[0]] for q in parts if q[2]==nm]
        if ch: nd['children']=ch
        no.append(nd)
    js=dict(asset=dict(version='2.0',generator='decor.py'),scene=0,scenes=[dict(nodes=[i for i,p in enumerate(parts) if not p[2]])],nodes=no,meshes=me,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(bin))],
        materials=[dict(name='toon',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.92))])
    j=json.dumps(js,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(bin))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(bin),b'BIN\0')+bin)
def view(Q,size=96,yaw=-40,pitch=25,roll=0,bg=None,tint=None,ss=3,outline=0,fit=.94,scale=None):
    """rendu orthographique de dessin anime (paliers de lumiere, contour). Q : liste de jeux de triangles"""
    from PIL import Image
    V,C,U,N=[np.concatenate([q[i] for q in Q]) for i in range(4)];k=U[:,0,1];C=C.copy()
    if tint is not None: C[k==.5]*=rgb(tint)
    y,p,r=[math.radians(a) for a in(yaw,pitch,roll)]
    M=np.array([[math.cos(r),-math.sin(r),0],[math.sin(r),math.cos(r),0],[0,0,1]])@np.array([[1,0,0],[0,math.cos(p),-math.sin(p)],[0,math.sin(p),math.cos(p)]])@np.array([[math.cos(y),0,math.sin(y)],[0,1,0],[-math.sin(y),0,math.cos(y)]])
    W=V@M.T;n=N@M.T;g=np.cross(W[:,1]-W[:,0],W[:,2]-W[:,0]);vis=g[:,2]>0;W,C,k,n=W[vis],C[vis],k[vis],n[vis]
    S=size*ss;lo=W[...,:2].reshape(-1,2).min(0);hi=W[...,:2].reshape(-1,2).max(0);sc=scale*ss if scale else S*fit/max(hi-lo);c=(lo+hi)/2
    X=(W[...,0]-c[0])*sc+S/2;Y=-(W[...,1]-c[1])*sc+S/2;Z=W[...,2];zb=np.full((S,S),-1e9);im=np.zeros((S,S,4),np.float32);nm=np.zeros((S,S,3),np.float32);kd=np.zeros((S,S),np.float32)
    e=np.maximum(np.hypot(X-np.roll(X,1,1),Y-np.roll(Y,1,1)).max(1),.5);m_=np.maximum(1,np.ceil(e*1.5)).astype(int)
    for m in np.unique(m_):
        a,b=np.meshgrid(np.arange(m),np.arange(m),indexing='ij');u=((a+.33)/m).ravel();v=((b+.33)/m).ravel();j=u+v<=1;u,v=u[j],v[j];w=np.stack([1-u-v,u,v],1);I=np.flatnonzero(m_==m)
        for h in range(0,len(I),max(1,1_500_000//len(w))):
            i=I[h:h+max(1,1_500_000//len(w))];x=(X[i]@w.T).ravel().astype(int);yy=(Y[i]@w.T).ravel().astype(int);z=(Z[i]@w.T).ravel();ok=(x>=0)&(x<S)&(yy>=0)&(yy<S);id=np.repeat(i,len(w))[ok];ww=np.tile(w,(len(i),1))[ok];x,yy,z=x[ok],yy[ok],z[ok]
            np.maximum.at(zb,(yy,x),z);t=z>=zb[yy,x]-1e-9;x,yy,id,ww=x[t],yy[t],id[t],ww[t]
            im[yy,x,:3]=(C[id]*ww[...,None]).sum(1);im[yy,x,3]=1;nm[yy,x]=(n[id]*ww[...,None]).sum(1);kd[yy,x]=k[id]
    nm/=np.linalg.norm(nm,axis=2)[...,None]+1e-9;l=nm@(np.array([-.42,.75,.55])/1.02);st=lambda a,b:np.clip((l-a)/(b-a),0,1)
    L=.66+.36*st(.02,.12)+.14*st(.72,.80);L=np.where(kd==1,1.12,L);im[...,:3]=np.clip(im[...,:3]*L[...,None],0,1)
    if outline:
        from scipy.ndimage import binary_dilation,maximum_filter
        a=im[...,3]>0;d=binary_dilation(a,iterations=round(outline*ss))&~a;H=float(zb[a].max()-zb[a].min()) if a.any() else 1
        z=np.where(a,zb,-1e9);inn=a&(maximum_filter(z,max(3,int(outline*ss)|1))-z>H*.09);im[inn,:3]*=.42;im[d]=(.10,.07,.09,1)
    pm=im.copy();pm[...,:3]*=im[...,3:];pm=pm.reshape(size,ss,size,ss,4).mean((1,3));A=pm[...,3:];o=np.concatenate([pm[...,:3]/np.maximum(A,1e-6),A],-1)
    I=Image.fromarray((np.clip(o,0,1)*255+.5).astype(np.uint8),'RGBA')
    if bg: b=Image.new('RGBA',I.size,bg);b.alpha_composite(I);I=b
    return I
