"""Petite boite a outils voxel : formes -> grille -> maillage -> Blender/GLB."""
import numpy as np, colorsys, math
def hexc(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def noise3(p,s,seed=0):
    """bruit de valeur lisse, p (...,3) -> 0..1"""
    q=p/s; i=np.floor(q).astype(np.int64); f=q-i; f=f*f*(3-2*f); r=0
    def h(a,b,c):
        n=(a*374761393+b*668265263+c*2147483647+seed*1274126177)&0xffffffff
        n=((n^(n>>13))*1274126177)&0xffffffff; return ((n^(n>>16))&0xffff)/65535.
    for dx in(0,1):
        for dy in(0,1):
            for dz in(0,1):
                w=(f[...,0] if dx else 1-f[...,0])*(f[...,1] if dy else 1-f[...,1])*(f[...,2] if dz else 1-f[...,2])
                r=r+w*h(i[...,0]+dx,i[...,1]+dy,i[...,2]+dz)
    return r
class Part:
    """liste de formes. code: 0 normal, .5 teintable, 1 lumineux"""
    def __init__(s,name='',pivot=(0,0,0),parent=None): s.name=name;s.pivot=np.array(pivot,float);s.parent=parent;s.sh=[];s.k=0.0
    def cap(s,a,b,ra,rb,col,code=0,sx=1,hard=False): s.sh.append(('c',np.array(a,float),np.array(b,float),ra,rb,col,code,sx,hard));return s
    def ell(s,c,r,col,code=0,rough=0,hard=False): s.sh.append(('e',np.array(c,float),np.array(r,float),rough,0,col,code,1,hard));return s
    def box(s,c,h,col,code=0,hard=True): s.sh.append(('b',np.array(c,float),np.array(h,float),0,0,col,code,1,hard));return s
    # --- formes generales : fonction de distance f(points)->(d,h) ; h = hauteur relative -1..1 passee aux couleurs marquees .aux
    # mode : 'add' ajoute, 'paint' recolore les voxels existants, 'cut' enleve
    def fn(s,lo,hi,f,col,code=0,hard=False,mode='add'): s.sh.append(('f',np.array(lo,float),np.array(hi,float),f,mode,col,code,1,hard));return s
    def loft(s,st,col,code=0,p=2.2,hard=False,mode='add',grow=0.,sm=.05,cx=0.):
        """corps le long de z, axe x=cx. st : lignes (z, y centre, demi-largeur, haut, bas) ; p = exposant (2 rond, 4 carre)"""
        st=np.array(st,float);st=st[np.argsort(st[:,0],kind='stable')];z=np.linspace(st[0,0],st[-1,0],160);T=np.stack([np.interp(z,st[:,0],st[:,i]) for i in range(1,5)],1)
        if sm:
            k=np.exp(-np.linspace(-2,2,max(3,int(160*sm))|1)**2);k/=k.sum();w=len(k)//2
            T=np.stack([np.convolve(np.pad(T[:,i],w,mode='reflect',reflect_type='odd'),k,'valid') for i in range(4)],1)
        T[:,1:]=np.maximum(T[:,1:],1e-3)+grow
        def f(G):
            zc=np.clip(G[...,2],z[0],z[-1]);cy,rx,up,dn=[np.interp(zc,z,T[:,i]) for i in range(4)]
            dy=G[...,1]-cy;ry=np.where(dy>0,up,dn);h=dy/ry
            q=(np.abs((G[...,0]-cx)/rx)**p+np.abs(h)**p)**(1/p)
            return np.maximum((q-1)*np.minimum(rx,ry),np.abs(G[...,2]-zc)-1e-4+np.where(G[...,2]==zc,-9,0)),h
        m=T[:,1].max();return s.fn((cx-m,(T[:,0]-T[:,3]).min(),z[0]-grow),(cx+m,(T[:,0]+T[:,2]).max(),z[-1]+grow),f,col,code,hard,mode)
    def tube(s,pts,r,col,code=0,sx=1.,hard=False,n=6,mode='add'):
        """tube lisse passant par pts, rayons r ; sx = aplatissement en x"""
        pts=np.array(pts,float);r=np.array(r,float);t=np.linspace(0,len(pts)-1,n*(len(pts)-1)+1)
        def cr(A):
            A=np.concatenate([2*A[:1]-A[1:2],A,2*A[-1:]-A[-2:-1]]);i=np.minimum(t.astype(int),len(A)-4);u=(t-i).reshape(-1,*[1]*(A.ndim-1))
            a,b,c,d=A[i],A[i+1],A[i+2],A[i+3];return .5*(2*b+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3)
        Q=cr(pts);R=np.interp(t,np.arange(len(r)),r)
        def f(G):
            D=None
            m0=s.vs0*.72
            for a,b,ra,rb in zip(Q[:-1],Q[1:],np.maximum(R[:-1],m0),np.maximum(R[1:],m0)):
                ab=b-a;p=G-a;u=np.clip((p@ab)/max(ab@ab,1e-9),0,1);q=p-u[...,None]*ab;q[...,0]=q[...,0]/sx
                L=ab/max(np.linalg.norm(ab),1e-9);U=np.array([0,1,0])-L[1]*L;U/=max(np.linalg.norm(U),1e-6)
                rr=ra+(rb-ra)*u;d=np.linalg.norm(q,axis=-1)-rr;h=(q@U)/rr
                if D is None: D,H=d,h
                else: k=d<D;D=np.where(k,d,D);H=np.where(k,h,H)
            return D,H
        e=max(R.max(),1e-4)*max(1,sx);return s.fn(Q.min(0)-e,Q.max(0)+e,f,col,code,hard,mode)
    def poly(s,o,u,v,pts,th,col,code=0,hard=True,mode='add',th2=None):
        """plaque : polygone pts (a,b) dans le repere o+a*u+b*v, demi-epaisseur th (th2 a l'extremite b max). h = b relatif 0..1"""
        o,u,v=[np.array(k,float) for k in(o,u,v)];u=u/np.linalg.norm(u);v=v-u*(v@u);v=v/np.linalg.norm(v);w=np.cross(u,v);pts=np.array(pts,float)
        mb=max(pts[:,1].max(),1e-6);tilt=np.abs(w).sum()
        def f(G):
            p=G-o;a=p@u;b=p@v;c=np.abs(p@w);ins=np.zeros(a.shape,bool);dd=np.full(a.shape,1e9)
            for (x0,y0),(x1,y1) in zip(pts,np.roll(pts,-1,0)):
                if y0!=y1: ins^=((b>y0)!=(b>y1))&(a<(x1-x0)*(b-y0)/(y1-y0)+x0)
                ex,ey=x1-x0,y1-y0;t=np.clip(((a-x0)*ex+(b-y0)*ey)/max(ex*ex+ey*ey,1e-12),0,1);dd=np.minimum(dd,np.hypot(a-x0-t*ex,b-y0-t*ey))
            d=np.where(ins,-dd,dd-s.vs0*.25);T=np.maximum(th if th2 is None else th+(th2-th)*np.clip(b/mb,0,1),s.vs0*.505*tilt)
            return np.maximum(d,c-T),b/mb
        C=o+pts[:,:1]*u+pts[:,1:]*v;e=max(th,th2 or 0);return s.fn(C.min(0)-e-1e-3,C.max(0)+e+1e-3,f,col,code,hard,mode)
    vs0=.02
    def grid(s,vs,seed=0,align=False):
        """align : grille calee sur le pivot (evite les faces coplanaires entre pieces et cale le grain du shader). s.k = fusion lisse des formes douces."""
        lo=np.full(3,1e9);hi=-lo;m0=vs*.72;s.vs0=vs;B=[]
        s.sh=[q if q[0]=='f' else (q[0],q[1],q[2] if q[0]=='c' else np.maximum(q[2],vs*.51),max(q[3],m0) if q[0]=='c' else q[3],max(q[4],m0) if q[0]=='c' else q[4],*q[5:]) for q in s.sh]
        for t,a,b,ra,rb,_,_,sx,_ in s.sh:
            if t=='c': e=max(ra,rb)*max(1,sx);l=np.minimum(a,b)-e;h=np.maximum(a,b)+e
            elif t=="f": l=a-vs*1.2;h=b+vs*1.2
            else: e=b*(1+(1.5*ra if t=='e' else 0));l=a-e;h=a+e
            B.append((l,h))
            if t!='f' or rb=='add': lo=np.minimum(lo,l);hi=np.maximum(hi,h)
        of=s.pivot%vs if align else np.zeros(3)
        o=np.floor((lo-of)/vs-1).astype(int); n=(np.ceil((hi-of)/vs+1).astype(int)-o)
        g=np.stack(np.meshgrid(*[(np.arange(n[i])+o[i]+.5)*vs+of[i] for i in range(3)],indexing='ij'),-1)
        occ=np.zeros(n,bool);col=np.zeros((*n,4),np.float32);best=np.full(n,1e9);K=s.k
        for (t,a,b,ra,rb,c,code,sx,hard),(l,h) in zip(s.sh,B):
            i0=np.clip(np.floor((l-K-of)/vs).astype(int)-o-1,0,n);i1=np.clip(np.ceil((h+K-of)/vs).astype(int)-o+1,0,n)
            if (i1<=i0).any(): continue
            sl=tuple(slice(x,y) for x,y in zip(i0,i1));G=g[sl];H=None;O=occ[sl];BE=best[sl];CO=col[sl]
            if t=='c':
                ab=b-a;p=G-a;u=np.clip((p@ab)/max(ab@ab,1e-9),0,1);q=p-u[...,None]*ab;q[...,0]/=sx
                rr=ra+(rb-ra)*u;d=np.linalg.norm(q,axis=-1)-rr;H=q[...,1]/rr
            elif t=='e':
                q=np.linalg.norm((G-a)/b,axis=-1);H=(G[...,1]-a[1])/b[1]
                if ra: q=q+(noise3(G,max(vs*2.2,min(b)*.35),seed)-.5)*2*ra+(noise3(G,vs*1.01,seed+5)-.5)*ra
                d=(q-1)*min(b)
            elif t=='b': d=np.max(np.abs(G-a)-b,axis=-1);H=(G[...,1]-a[1])/b[1]
            else: d,H=ra(G)
            if t=='f' and rb=='cut': O&=~(d<=1e-6);continue
            if t=='f' and rb=='paint': m=(d<=1e-6)&O
            elif hard: m=d<=1e-6;BE[m]=-9
            elif K>0:
                e=np.maximum(K-np.abs(d-BE),0)/K;nd=np.where(BE<-8,BE,np.minimum(d,BE)-e*e*K*.25)
                m=(nd<=1e-6)&((d<BE)|~O);BE[...]=np.where(BE<-8,BE,np.minimum(nd,BE))
            else: m=(d<=1e-6)&(d<BE);BE[...]=np.where(m,d,BE)
            if m.any():
                P=G[m]; cc=(c(P,H[m]) if getattr(c,'aux',0) else c(P)) if callable(c) else np.broadcast_to(np.array(hexc(c) if isinstance(c,str) else c),(len(P),3))
                CO[m,:3]=cc; CO[m,3]=code; O|=m
        return occ,col,o*vs+of
def mesh(occ,col,org,vs,ao=.42):
    """faces visibles, occlusion ambiante cuite, fusion en bandes"""
    occ=np.pad(occ,1);col=np.pad(col,((1,1),(1,1),(1,1),(0,0)));org=org-vs
    c8=np.clip(col*255,0,255).astype(np.uint8)
    V=[];C=[];U=[];N=[]
    for ax in range(3):
        u,v=(ax+1)%3,(ax+2)%3
        for sg in(1,-1):
            f=occ&~np.roll(occ,-sg,ax); I=np.argwhere(f)
            if not len(I): continue
            F=I.copy();F[:,ax]+=sg; A=[]
            def oc(du,dv):
                J=F.copy();J[:,u]+=du;J[:,v]+=dv;return occ[tuple(J.T)].astype(int)
            for su,sv in((0,0),(1,0),(1,1),(0,1)):
                du,dv=2*su-1,2*sv-1;a,b,c=oc(du,0),oc(0,dv),oc(du,dv);A.append(np.where((a&b)==1,3,a+b+c))
            A=np.stack(A,1)
            K=c8[tuple(I.T)]; key=np.concatenate([K,A],1).astype(np.int64)
            # fusion le long de u
            order=np.lexsort((I[:,u],I[:,v],I[:,ax]));I=I[order];key=key[order]
            flat=(key[:,4:]==key[:,4:5]).all(1)
            j=np.zeros(len(I),bool)
            j[1:]=(I[1:,ax]==I[:-1,ax])&(I[1:,v]==I[:-1,v])&(I[1:,u]==I[:-1,u]+1)&(key[1:]==key[:-1]).all(1)&flat[1:]
            st=np.flatnonzero(~j);ln=np.diff(np.append(st,len(I)));I=I[st];key=key[st]
            fl2=(key[:,4:]==key[:,4:5]).all(1);kk=key[:,0]|key[:,1]<<8|key[:,2]<<16|key[:,3]<<24|key[:,4]<<32
            order=np.lexsort((I[:,v],kk,ln,I[:,u],I[:,ax]));I=I[order];key=key[order];ln=ln[order];kk=kk[order];fl2=fl2[order]
            j=np.zeros(len(I),bool)
            j[1:]=(I[1:,ax]==I[:-1,ax])&(I[1:,u]==I[:-1,u])&(ln[1:]==ln[:-1])&(kk[1:]==kk[:-1])&(I[1:,v]==I[:-1,v]+1)&fl2[1:]&fl2[:-1]
            st=np.flatnonzero(~j);hv=np.diff(np.append(st,len(I)));I=I[st];key=key[st];ln=ln[st]
            q=np.zeros((len(I),4,3))
            for k,(su,sv) in enumerate(((0,0),(1,0),(1,1),(0,1))):
                q[:,k]=I;q[:,k,ax]+=(sg>0);q[:,k,u]+=su*ln;q[:,k,v]+=sv*hv
            sh=1-ao*key[:,4:]/3.
            cc=(key[:,None,:3]/255.)*sh[...,None]
            uv=np.zeros((len(I),4,2));uv[...,0]=vs;uv[...,1]=(key[:,3]/255.)[:,None]
            # diagonale selon l'ombre
            fl=(sh[:,0]+sh[:,2])<(sh[:,1]+sh[:,3])
            for arr in(q,cc,uv): arr[fl]=np.roll(arr[fl],-1,1)
            if sg<0: q=q[:,::-1];cc=cc[:,::-1];uv=uv[:,::-1]
            V.append(q*vs+org);C.append(cc);U.append(uv)
    return np.concatenate(V),np.concatenate(C),np.concatenate(U)
def lin(c): return np.where(c<=.04045,c/12.92,((np.maximum(c,0)+.055)/1.055)**2.4)
def to_glb(name,parts,path,blend=None):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat=bpy.data.materials.new('vox');obs={}
    for p,(V,C,U) in parts:
        n=len(V);me=bpy.data.meshes.new(p.name);W=(V-p.pivot).reshape(-1,3);W=np.stack([W[:,0],-W[:,2],W[:,1]],1)
        me.vertices.add(n*4);me.vertices.foreach_set('co',W.ravel().astype(np.float32))
        me.loops.add(n*4);me.loops.foreach_set('vertex_index',np.arange(n*4,dtype=np.int32))
        me.polygons.add(n);me.polygons.foreach_set('loop_start',np.arange(0,n*4,4,dtype=np.int32))
        me.update(calc_edges=True)
        ca=me.color_attributes.new('Col','FLOAT_COLOR','CORNER');rgba=np.ones((n*4,4),np.float32);rgba[:,:3]=lin(C.reshape(-1,3))  # glTF/Godot : couleurs lineaires
        ca.data.foreach_set('color',rgba.ravel());me.color_attributes.active_color=ca
        uv=me.uv_layers.new(name='UVMap');w=U.reshape(-1,2).copy();w[:,1]=1-w[:,1];uv.data.foreach_set('uv',w.ravel().astype(np.float32))
        me.materials.append(mat)
        ob=bpy.data.objects.new(p.name,me);bpy.context.collection.objects.link(ob);obs[p.name]=(ob,p)
    for ob,p in obs.values():
        o=p.pivot
        if p.parent: ob.parent=obs[p.parent][0];o=o-obs[p.parent][1].pivot
        ob.location=(o[0],-o[2],o[1])
    if blend: bpy.ops.wm.save_as_mainfile(filepath=blend,compress=True)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_vertex_color='ACTIVE',export_normals=True,export_materials='EXPORT',export_animations=False,export_yup=True)
def icon(quads,path=None,size=96,yaw=-40,pitch=28,bg=None):
    """rendu orthographique logiciel, sert aux icones et aux controles"""
    from PIL import Image,ImageDraw
    V=np.concatenate([q[0] for q in quads]);C=np.concatenate([q[1] for q in quads])
    y,p=math.radians(yaw),math.radians(pitch)
    n=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,1]);n/=np.linalg.norm(n,axis=1)[:,None]+1e-9
    R=np.array([[math.cos(y),0,math.sin(y)],[0,1,0],[-math.sin(y),0,math.cos(y)]])
    X=np.array([[1,0,0],[0,math.cos(p),-math.sin(p)],[0,math.sin(p),math.cos(p)]])@R
    W=V@X.T;nn=n@X.T;k=nn[:,2]>0.001;W=W[k];C=C[k];n=n[k]
    L=np.clip(n@np.array([.35,.85,.4]),0,1)*.55+.55
    S=size*2;lo=W[...,:2].reshape(-1,2).min(0);hi=W[...,:2].reshape(-1,2).max(0);s=(S*.92)/max(hi-lo);c=(lo+hi)/2
    P=(W[...,:2]-c)*s*np.array([1,-1])+S/2
    im=Image.new('RGBA',(S,S),bg or(0,0,0,0));d=ImageDraw.Draw(im)
    c8=np.clip(C.mean(1)*L[:,None]*255,0,255).astype(int)
    for i in np.argsort(W[...,2].mean(1)):
        t=(*c8[i],255);d.polygon([tuple(a) for a in P[i]],fill=t,outline=t)
    im=im.resize((size,size),Image.LANCZOS)
    if path: im.save(path)
    return im
