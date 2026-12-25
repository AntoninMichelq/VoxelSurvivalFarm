"""Dinosaures bipedes, a plumes et hadrosaures (version 0.2) : complete creatures.CREA.
bip() : anatomie parametrique libre (dos, cou, queue, pattes, bras, tete) ; hadro() : grands herbivores a bec ; decor propre a chaque espece dans une fonction x_<nom>(c)."""
import creatures as _cr
from creatures import *
from vox import *
V=np.array
# --------------------------------------------------------------------------------------------- peaux
def cellules(Q,s,seed=0):
    """distances aux deux graines les plus proches (ecailles, taches de girafe)"""
    q=Q/s;i=np.floor(q).astype(np.int64);f=q-i;a=np.full(len(Q),9.);b=a.copy()
    def h(v,k):
        n=(v[:,0]*374761393+v[:,1]*668265263+v[:,2]*2147483647+(seed*7+k)*1274126177)&0xffffffff;n=((n^(n>>13))*1274126177)&0xffffffff;return ((n^(n>>16))&0xffff)/65535.
    for dx in(-1,0,1):
        for dy in(-1,0,1):
            for dz in(-1,0,1):
                v=i+V([dx,dy,dz]);d=np.sqrt(sum((V([dx,dy,dz])[k]+h(v,k)-f[:,k])**2 for k in range(3)));m=d<a;b=np.where(m,a,np.minimum(b,d));a=np.where(m,d,a)
    return a,b
def peau(base,belly,dark,S,pat='tigre',seed=1,ps=1.,lo=-.38,ac=None,fine=1.,zone=(),bas=None):
    """comme hide, avec d'autres motifs ; ac : couleur d'accent ; zone : (f(Q,h)->masque, couleur) appliquees a la fin"""
    b,w,k=A(base),A(belly),A(dark);ac=A(ac) if ac is not None else mix(b,w,.5)
    def f(P,h):
        Q=P/S;x,y,z=np.abs(Q[:,0]),Q[:,1],Q[:,2];n=noise3(Q,.12*ps,seed);n2=noise3(Q,.030*fine,seed+3);n3=noise3(Q,.055*fine,seed+9)
        c=np.repeat(b[None],len(P),0);hh=h+(n2-.5)*.5;m=np.zeros(len(P),bool);e=m.copy();a=m.copy();c[hh>.62]=b*.80
        if pat=='tigre': q=np.sin(z*34/ps+n*7+h*1.4);m=(q>.62)&(h>-.30);e=(q>.36)&(h>-.15)&~m
        elif pat=='selle': q=np.sin(z*10/ps+n*2.2);m=hh>.28-.62*q;a=(hh>.12-.62*q)&~m
        elif pat=='perles': d,_=cellules(Q,.085*ps,seed);a=d<.30;m=(d<.50)&~a;e=hh>.4
        elif pat=='girafe': d,d2=cellules(Q,.13*ps,seed);m=d2-d>.16;a=~m;c[:]=b
        elif pat=='lignes': q=np.sin(h*8.5+n*2.0);m=(q>.45)&(h>-.35);a=(q<-.72)&(h>-.2)
        elif pat=='plumes':
            u=noise3(Q*V([1,1,.22])+Q[:,2:]*V([[0,.42,0]]),.028,seed+21);t=np.mod(z/.085/ps+noise3(Q,.05,seed+5)*1.1+h*.4,1);m=t>.80;e=(u>.60)&~m;a=(u<.30)&~m;c[hh>.62]=b*.86
        elif pat=='pie': m=n>.54;e=(n>.50)&~m
        elif pat=='serpent': t=np.abs(np.mod(z/.20/ps+.5,1)-.5)*2;q=(1-t)*1.15+hh-.92;m=(q>.0)&(h>-.1);a=(q>-.22)&(h>-.2)&~m;m&=~((q>.42)&(q<.62))
        elif pat=='flammes': q=.12+.55*np.sin(z*15/ps+n*3.2);m=hh>q;a=(hh>q-.22)&~m
        elif pat=='croco': q=np.sin(z*13/ps+n*2.4);m=(q>.25)&(hh>-.05)&(n3>.32);e=(hh>.35)|((q>-.1)&(hh>.0))
        elif pat=='ecailles': d,d2=cellules(Q,.055*ps,seed);m=(d2-d<.13)&(h>-.3);e=n>.6;a=(n<.36)&~m
        elif pat=='bandes': q=np.sin(z*12/ps+n*1.8);m=q>.35-.3*h;e=(q>.1-.3*h)&~m
        elif pat=='tachete': q=noise3(Q,.075*ps,seed+1);m=q>.64;e=(q>.55)&~m
        elif pat=='marbre': m=n>.60;e=(n>.5)&~m;a=n<.30
        elif pat=='dos': m=hh>.35;e=(hh>.12)&~m
        up=h>lo+.12;c[e&up]=b*.66+k*.34;c[a&up]=ac;c[m&up]=k
        c[(hh<lo+.16)&(h<.3)]=(b+w)*.5;c[hh<lo]=w
        for zf,zc in zone: s=zf(Q,h,n);c[s]=A(zc)*(.90 if False else 1.)
        g=np.select([n2>.67,n2<.33],[1.09,.90],1.);g=np.where(n3>.80,g*.89,g)
        return np.clip(c*g[:,None],0,1)
    f.aux=1;return f
def fcol(a,b,tip=None,bars=0,rib=None):
    """couleur d'une plume selon h (0 racine..1 pointe)"""
    a,b=A(a),A(b);t=A(tip) if tip else b
    def f(P,h):
        c=np.repeat(a[None],len(P),0);c[h>.45]=b
        if bars: c=np.where((np.mod(h*bars,1)>.55)[:,None],b,a)
        c[h>.80]=t;return c
    f.aux=1;return f
def shag(p,a=.03,s=.045,seed=1):
    """ebouriffe la derniere forme : meches couchees vers l'arriere et le bas"""
    t,lo,hi,f,*r=p.sh[-1];S=p.S;am=a*S
    def g(G):
        d,h=f(G);Q=G/S;n=noise3(Q*V([1,1,.26])+Q[...,2:]*V([0,.5,0]),s,seed);return d-(n-.40)*2.2*am,h
    p.sh[-1]=(t,lo-am*1.4,hi+am*1.4,g,*r);return p
def tube_cou(p,pts,r,col,sx=1.):
    """tube dont h suit la nuque (dos du cou) meme quand le cou est vertical ou penche en arriere"""
    p.tube(pts,r,col,sx=sx);t,lo,hi,f,*q=p.sh[-1];C=V([lerp3(pts,u) for u in np.linspace(0,1,40)])*p.S
    def g(G):
        d,h=f(G);yz=G[...,1:];D=((yz[...,None,:]-C[:,1:])**2).sum(-1);i=np.clip(D.argmin(-1),1,38);L=C[i+1,1:]-C[i-1,1:];L/=np.linalg.norm(L,axis=-1)[...,None]+1e-9
        e=yz-C[i,1:];rr=np.interp(i/39,np.linspace(0,1,len(r)),r)*p.S;return d,np.clip((e[...,0]*-L[...,1]+e[...,1]*L[...,0])/rr,-1.2,1.2)
    p.sh[-1]=(t,lo,hi,g,*q);return p
def plume(p,o,v,L,w,col,u=None,th=.007):
    """une plume : racine o, direction v, longueur L, demi-largeur w ; u = sens de la largeur"""
    v=V(v,float);v/=np.linalg.norm(v)
    if u is None: u=np.cross(v,[0,1,.01])
    p.poly(o,u,v,[(-w*.55,0),(-w,.35*L),(-w*.9,.75*L),(-w*.35,.97*L),(w*.35,.97*L),(w*.9,.75*L),(w,.35*L),(w*.55,0)],th,col)
def meche(p,o,v,L,r,col): v=V(v,float);v/=np.linalg.norm(v);p.cap(o,V(o)+v*L,r,r*.35,col,hard=True)
def lame(p,pts,th,col,th2=None,mode='add'):
    """crete mediane : polygone (z,y) dans le plan de symetrie"""
    p.poly((0,0,0),(0,0,1),(0,1,0),pts,th,col,th2=th2,mode=mode)
def degrade(cols,y0,y1,S,ax=1):
    C=np.stack([A(c) for c in cols])
    def f(P): return C[np.clip(((P[:,ax]/S-y0)/(y1-y0)*len(C)).astype(int),0,len(C)-1)]
    return f
def raies(a,b,S,w,ax=2,k=.5,inc=0.):
    a,b=A(a),A(b)
    def f(P): return np.where((np.mod((P[:,ax]+inc*P[:,1])/S/w,1)<k)[:,None],a,b)
    return f
# --------------------------------------------------------------------------------------------- tetes : (t, haut, bas, demi-largeur) en longueurs de crane
TETES=dict(HEADS)
TETES.update({
'cerato':dict(up=[(-.10,.07,-.10,.08),(0,.18,-.14,.14),(.15,.235,-.12,.165),(.30,.245,-.08,.145),(.48,.215,-.05,.11),(.68,.195,-.05,.095),(.86,.165,-.05,.085),(.96,.10,-.04,.065),(1,.04,-.03,.04)],
 lo=[(.0,-.05,-.16,.10),(.16,-.08,-.215,.145),(.42,-.05,-.165,.108),(.7,-.045,-.14,.085),(.92,-.045,-.12,.06)],eye=(.29,.135),teeth=(9,.115,.018),es=.034),
'megalo':dict(up=[(-.10,.06,-.10,.09),(0,.15,-.13,.15),(.15,.185,-.11,.17),(.30,.18,-.08,.145),(.5,.15,-.05,.112),(.72,.135,-.045,.098),(.9,.115,-.045,.086),(1,.04,-.03,.05)],
 lo=[(.0,-.05,-.15,.10),(.16,-.08,-.20,.145),(.42,-.05,-.155,.11),(.7,-.045,-.13,.09),(.93,-.045,-.115,.065)],eye=(.28,.105),teeth=(11,.072,.017),es=.032),
'majunga':dict(up=[(-.12,.10,-.14,.13),(0,.27,-.19,.21),(.18,.32,-.17,.245),(.36,.305,-.11,.215),(.58,.265,-.07,.18),(.80,.235,-.06,.165),(.94,.17,-.055,.14),(1,.06,-.04,.08)],
 lo=[(.0,-.07,-.20,.14),(.18,-.12,-.275,.20),(.45,-.07,-.215,.155),(.75,-.06,-.185,.135),(.93,-.06,-.15,.10)],eye=(.31,.17),teeth=(9,.055,.018),es=.036),
'carcha':dict(up=[(-.10,.07,-.10,.08),(0,.165,-.13,.13),(.13,.205,-.11,.150),(.26,.215,-.075,.140),(.42,.205,-.05,.105),(.62,.185,-.045,.088),(.80,.155,-.045,.078),(.93,.105,-.04,.066),(1,.03,-.03,.035)],
 lo=[(.0,-.05,-.155,.09),(.15,-.08,-.215,.125),(.4,-.05,-.17,.10),(.7,-.045,-.155,.08),(.9,-.045,-.165,.072),(.96,-.06,-.12,.045)],eye=(.25,.125),teeth=(13,.082,.016),es=.026),
'sucho':dict(up=[(-.06,.045,-.06,.055),(0,.095,-.08,.08),(.12,.125,-.075,.092),(.24,.115,-.05,.075),(.40,.075,-.032,.050),(.60,.056,-.024,.038),(.78,.050,-.012,.036),(.88,.060,-.042,.052),(.96,.045,-.055,.050),(1,.012,-.04,.028)],
 lo=[(.0,-.04,-.10,.065),(.12,-.06,-.135,.088),(.35,-.032,-.092,.056),(.65,-.024,-.075,.040),(.80,-.024,-.085,.050),(.90,-.05,-.092,.052),(.96,-.06,-.08,.03)],eye=(.18,.088),teeth=(18,.042,.0095),es=.023),
'troo':dict(up=[(-.10,.08,-.09,.09),(0,.18,-.12,.145),(.16,.21,-.10,.165),(.30,.18,-.065,.135),(.48,.11,-.045,.080),(.72,.08,-.035,.056),(.9,.062,-.03,.045),(1,.02,-.015,.025)],
 lo=[(.0,-.05,-.13,.09),(.16,-.075,-.16,.12),(.42,-.045,-.11,.075),(.75,-.035,-.085,.045),(.94,-.035,-.07,.03)],eye=(.27,.085),teeth=(12,.032,.010),es=.068),
'ovi':dict(up=[(-.12,.10,-.14,.12),(0,.24,-.20,.17),(.2,.29,-.18,.19),(.42,.26,-.12,.155),(.62,.19,-.07,.115),(.82,.10,-.05,.085),(.95,-.01,-.07,.05),(1,-.07,-.12,.025)],
 lo=[(.0,-.08,-.20,.12),(.2,-.13,-.26,.155),(.5,-.08,-.22,.13),(.78,-.055,-.17,.085),(.90,-.07,-.13,.045)],eye=(.33,.105),teeth=(0,0,0),es=.060),
'orni':dict(up=[(-.10,.07,-.09,.08),(0,.165,-.12,.125),(.18,.18,-.10,.145),(.34,.145,-.065,.108),(.55,.09,-.04,.070),(.78,.06,-.035,.055),(.93,.032,-.035,.042),(1,.0,-.035,.025)],
 lo=[(.0,-.05,-.13,.085),(.18,-.075,-.155,.11),(.45,-.045,-.11,.075),(.78,-.04,-.085,.05),(.94,-.04,-.07,.032)],eye=(.27,.070),teeth=(0,0,0),es=.062),
'coelo':dict(up=[(-.08,.06,-.08,.07),(0,.125,-.10,.105),(.16,.148,-.085,.118),(.32,.135,-.055,.092),(.52,.10,-.04,.066),(.74,.080,-.035,.052),(.92,.062,-.03,.042),(1,.02,-.015,.025)],
 lo=[(.0,-.045,-.115,.075),(.16,-.065,-.145,.10),(.42,-.045,-.105,.068),(.75,-.035,-.08,.046),(.94,-.035,-.068,.03)],eye=(.24,.075),teeth=(12,.036,.010),es=.050),
'canard':dict(up=[(-.10,.06,-.10,.08),(0,.14,-.14,.11),(.14,.165,-.13,.12),(.28,.145,-.09,.10),(.48,.10,-.05,.074),(.68,.075,-.045,.078),(.84,.060,-.05,.120),(.95,.035,-.055,.125),(1,.0,-.055,.085)],
 lo=[(.0,-.06,-.15,.085),(.16,-.10,-.20,.10),(.45,-.055,-.15,.07),(.70,-.045,-.115,.070),(.85,-.05,-.105,.105),(.95,-.055,-.09,.085)],eye=(.22,.085),teeth=(0,0,0),es=.030),
'drac':dict(up=[(-.12,.09,-.12,.12),(0,.17,-.16,.18),(.18,.185,-.15,.20),(.4,.165,-.09,.155),(.62,.13,-.065,.112),(.84,.10,-.055,.088),(1,.02,-.045,.045)],
 lo=[(.0,-.07,-.17,.12),(.2,-.10,-.21,.15),(.5,-.065,-.155,.11),(.8,-.055,-.125,.075),(.95,-.055,-.10,.05)],eye=(.31,.065),teeth=(6,.028,.011),es=.046),
'dryo':dict(up=[(-.10,.08,-.10,.10),(0,.20,-.16,.155),(.2,.235,-.15,.17),(.42,.18,-.10,.135),(.65,.12,-.07,.098),(.86,.07,-.06,.07),(1,.0,-.06,.035)],
 lo=[(.0,-.07,-.17,.11),(.2,-.11,-.21,.14),(.5,-.075,-.17,.105),(.8,-.06,-.12,.07),(.95,-.06,-.10,.04)],eye=(.32,.075),teeth=(0,0,0),es=.070),
'masia':dict(up=[(-.10,.07,-.09,.08),(0,.16,-.12,.13),(.16,.19,-.10,.15),(.32,.17,-.065,.12),(.52,.125,-.04,.088),(.74,.115,-.02,.074),(.90,.105,-.005,.066),(1,.05,.01,.04)],
 lo=[(.0,-.05,-.14,.09),(.16,-.075,-.18,.12),(.42,-.045,-.14,.085),(.72,-.035,-.12,.066),(.92,-.05,-.13,.050)],eye=(.27,.085),teeth=(8,.045,.013),es=.050),
'yuty':dict(up=[(-.10,.08,-.10,.10),(0,.18,-.14,.17),(.14,.225,-.12,.20),(.28,.225,-.085,.18),(.42,.215,-.055,.132),(.62,.20,-.05,.112),(.82,.175,-.05,.10),(.94,.12,-.045,.082),(1,.04,-.03,.045)],
 lo=[(.0,-.05,-.165,.12),(.16,-.08,-.225,.165),(.4,-.055,-.185,.125),(.7,-.05,-.155,.098),(.92,-.05,-.14,.07)],eye=(.27,.125),teeth=(10,.078,.018),es=.030),
})
class Ctx: pass
VOX=[.04]      # taille de voxel de l'espece en cours de fabrication
FIN=[1.]       # finesse des voxels de la tete (p.fin)
vox=lambda p:VOX[0]*getattr(p,'fin',1.)/p.S
def cale(p,ax,v): o,q=p.pivot[ax]/p.S,vox(p);return o+round((v-o)/q)*q
def pave(p,x,y,z,col,code=0):
    """boite de voxels entiers, bornes (lo,hi) en unites de l'espece"""
    l=V([x[0],y[0],z[0]])*p.S;h=V([x[1],y[1],z[1]])*p.S;Part.box(p,(l+h)/2,(h-l)/2,col,code)
def oeil(h,s,xs,y,z,r,iris,dark,fente=True):
    """oeil net, cale sur la grille : iris lumineux, pupille verticale (fente) ou ronde, reflet, orbite sombre"""
    q=vox(h);nh=max(2,round(2*r/q));nw=max(3,round((2.9 if fente else 2.1)*r/q));nw+=1-nw%2;y0,z0=cale(h,1,y-nh*q/2),cale(h,2,z-nw*q/2);z1=z0+nw*q;y1=y0+nh*q;X0=xs*.55;X1=cale(h,0,xs+.45*q) if s>0 else -cale(h,0,-(xs+.45*q))
    X1=max(X1,X0+2*q);o=lambda a,b:(s*a,s*b) if s>0 else (s*b,s*a);h.dab((s*xs,(y0+y1)/2,(z0+z1)/2),(xs*.6,nh*q*.5+1.4*q,nw*q*.5+1.4*q),mix(dark,'#000000',.45))
    pave(h,o(X0,X1),(y0,y1),(z0,z1),iris,1);k=1 if nw<7 else 3;zc=z0+(nw-k)//2*q
    if not fente: k=max(1,nw-2);zc=z0+(nw-k)//2*q
    pave(h,o(X0,X1+.02*q),(y0 if fente or nh<4 else y0+q*(nh>4),y1 if fente or nh<4 else y1-q),(zc,zc+k*q),BLACK)
    if nh>=4 and not fente: pave(h,o(X0,X1+.02*q),(y1-2*q,y1-q),(zc,zc+q),'#ffffff')
    return y1,z0,z1
def dents(p,xf,yf,z0,z1,L,sens,n=0,crocs=(),col=T):
    """rangee de dents d'un voxel (deux pour les crocs des grandes especes) separees par un vide ; xf, yf : fonctions de z"""
    q=vox(p);a,b=cale(p,2,z0),cale(p,2,z1);m=int(round((b-a)/q));w=2 if L>4.6*q else 1;pas=w+1
    if n: pas=max(pas,int(m/n))
    for s in(-1,1):
        for i,k in enumerate(range(0,m-w+1,pas)):
            z=a+k*q;l=L*(1.35 if i in crocs else (.72 if i%2 else 1.));x=xf(z+q/2);y=yf(z+q/2);t=cale(p,0,s*x);xx=(t-q*w,t) if s>0 else (t,t+q*w)
            e=y+sens*l;pave(p,xx,(min(y-sens*1.2*q,e),max(y-sens*1.2*q,e)),(z,z+q*w),col if i%3 else T2)
            if w==2: pave(p,(xx[0]+.5*q,xx[0]+1.5*q),(min(e,e+sens*q),max(e,e+sens*q)),(z+.5*q,z+1.5*q),col)
# --------------------------------------------------------------------------------------------- bipede general
def bip(H,base,belly,dark,kind='megalo',hl=.5,pat='tigre',ps=1.,seed=1,ac=None,zone=(),fine=1.,eye='#ffcc22',lo=-.38,
        L=1.,B=1.,D=1.,rise=0.,chest=1.,vent=0.,dos=None,nl=.42,na=48,nr=None,ncol=None,incl=0.,hbase=None,gorge=None,
        tl=1.,tr=1.,tc=(-.05,.03),tsx=.86,lg=(.56,-.12,.21,.155),lr=1.,cu=1.,ot=1.,sock=None,tarse=None,
        arm=1.,ar=None,fing=3,claw=.09,az=0.,aw=(-.17,.06,-.235,-.13),feat=(),extra=None,poil=0.,bec=None,crocs=1.,scars=0,brow=1.,clawc=CLAW,mou=GUM):
    """L longueur du tronc, B largeur, D profondeur, rise montee vers l'avant, dos [(z,plus)] bosse ; nl/na longueur et angle du cou ;
    lg genou et cheville (y,z) ; aw coude et poignet ; poil ebouriffe ; bec (t0,couleur)"""
    S=H;P,new=rig(S,.05);c=Ctx();c.S,c.H=S,H;zone=list(zone)
    pk=lambda b=base,w=belly,k=dark,s=S,p=pat,q=ps,z=zone,**o:peau(b,w,k,s,p,seed,q,ac=ac,zone=z,**{'fine':fine,'lo':lo,**o})
    sk=pk();leg=pk(w=mix(base,belly,.25),lo=-2.);sock=sock or mix(base,dark,.75);pl='plumes' if pat=='plumes' else 'marbre'
    fl=(lambda p,k=1.:shag(p,poil*k,.045,seed)) if poil else (lambda p,k=1.:p)
    g=lambda z:1.03+rise*max(-z,0)+max(-z/L-.5,0)*.35
    zz=V([.46,.32,.12,-.10*L,-.36*L,-.56*L,-.72*L,-.84*L]);w=V([.10,.15,.19,.182,.212*chest,.20*chest,.145,.09])*B
    up=V([.09,.16*B,.20*B,.195*B,.205*B,.19*B,.15*B,.10*B])*(.5+.5*D);dn=V([.09,.15*B,.19*B,.185*B+vent,.27*B*chest+vent*.85,.245*B*chest+vent*.35,.17*B,.11*B])*D
    ux=V([np.interp(z,[a for a,_ in dos],[q for _,q in dos]) for z in zz]) if dos else 0
    if dos:   # stations plus serrees pour la bosse
        z2=np.linspace(.46,-.84*L,16);I=lambda a:np.interp(z2,zz[::-1],a[::-1]);w,up,dn=I(w),I(up),I(dn);zz=z2;up=up+V([np.interp(z,[a for a,_ in dos],[q for _,q in dos]) for z in zz])
    st=[(z,g(z),*q) for z,*q in zip(zz,w,up,dn)];b=new('body',(0,1,.05));b.loft(st,sk,p=2.25);fl(b)
    b.ell((0,.80,.16),(.07*B,.10,.10),sk);z0=-.68*L;gy=g(-.60*L)
    for s in(-1,1): b.ell((s*.155*B*chest,gy-.05,-.60*L+az),(.075*B,.12*B,.12),leg).ell((s*.12*B,1.08,.10),(.10*B,.14*B,.20),leg)
    top=lambda z:np.interp(z,[q[0] for q in st][::-1],[q[1]+q[3] for q in st][::-1]);wid=lambda z:np.interp(z,[q[0] for q in st][::-1],[q[2] for q in st][::-1])
    # cou
    a=math.radians(na);yb0=g(z0)+.03;nb=V([0,yb0,z0-.02]);dr=lambda k,l:nb+l*nl*V([0,math.sin(a+k),-math.cos(a+k)])
    r0,r1=nr or(.150*B,.105*(hl/.55)**.5);E=dr(0,1.);N=[V([0,yb0-.03,z0+.11]),dr(-.30,.30),dr(.10,.72),E]
    n=new('neck',(0,yb0,z0+.02),'body');nc=ncol or (sk if not gorge else pk(z=zone+[(lambda Q,h,n:h+.35*n<-.12,gorge)]));tube_cou(n,N,[r0*1.12,r0*.98,(r0+r1)*.5*.92,r1],nc,sx=.88);fl(n,.9)
    # tete
    hd=TETES[kind];f=hl;ny,nz=E[1],E[2]+.055*min(f/.5,1.);h=new('head',(0,ny-.01,nz-.01),'neck');h.fin=FIN[0];X=lambda t:nz+.02*f-t*f;y0=ny
    R=[(t,q-incl*t,d-incl*t,v) for t,q,d,v in hd['up']];J=[(t,q-incl*t,d-incl*t,v) for t,q,d,v in hd['lo']];ti=[q[0] for q in R];tj=[q[0] for q in J]
    wu=lambda t:np.interp(t,ti,[q[3] for q in R])*f;yb=lambda t:y0+np.interp(t,ti,[q[2] for q in R])*f;yt=lambda t:y0+np.interp(t,ti,[q[1] for q in R])*f
    hb=hbase or base;hc=pk(b=hb,w=mix(hb,belly,.6),s=S*.62,q=ps*.9,lo=-.62,p=pat if pat not in('girafe','selle','serpent') else 'marbre',z=())
    h.k=.03*S;h.loft([(X(t),y0+(q+d)/2*f,v*f,(q-d)/2*f,(q-d)/2*f) for t,q,d,v in R],hc,p=2.7,sm=.03)
    if bec: h.loft([(X(t),(yt(t)+yb(t))/2,wu(t)*1.06+.004,(yt(t)-yb(t))/2+.012*f,(yt(t)-yb(t))/2+.012*f) for t in np.linspace(bec[0],1.,6)],bec[1],hard=True,sm=0,p=2.5)
    h.loft([(X(t),yb(t)+.012*f,wu(t)*.72,.022*f,.03*f) for t in(.30,.45,.6,.75,.9)],MOUTH,p=3,mode='paint')
    et,ey=hd['eye'];ey-=incl*et;es=hd['es']*f;ex=wu(et);eyy=y0+ey*f;ez=X(et);hr=(yt(et)-yb(et))/2;exx=ex*max(1-abs((eyy-(yt(et)+yb(et))/2)/hr)**2.7,.2)**(1/2.7);exx=max(exx,.97*ex)
    for s in(-1,1):
        h.ell((s*ex*.70,yb(.13)+.05*f,X(.12)),(.35*ex,.11*f,.12*f),hc)
        if not bec and kind not in('orni','canard'): h.dab((s*ex*.8,(yb(.5)+yt(.5))/2+.01*f,X(.54)),(ex*.6,.032*f,.080*f),mix(hb,dark,.6))
        oy1,oz0,oz1=oeil(h,s,exx,eyy,ez,es,eye,dark,es<.028)
        if brow: rb=max(es*.65*brow,.72*vox(h));h.cap((s*ex*.80,oy1+rb+es*.8*brow,oz1+es*1.2),(s*ex*.86,oy1+rb*.98,oz0-es*1.1),max(es*1.0*brow,rb),rb,mix(dark,hb,.25),hard=True)
        h.box((s*wu(.93)*.70,yt(.93)-.040*f,X(.935)),(wu(.93)*.28,.013*f,.020*f),BLACK)
    nt,L_,tr_=hd['teeth'];tf=.94 if kind not in('carno','majunga') else .90
    h.loft([(X(t),yb(t)+.006*f,wu(t)*1.06,.016*f,.05*f) for t in np.linspace(.30,tf+.02,7)],mix(MOUTH,'#000000',.35),p=3,mode='paint',sm=0)
    if nt: dents(h,lambda z:wu((nz+.02*f-z)/f)*.97,lambda z:yb((nz+.02*f-z)/f),X(tf),X(.31),L_*f*crocs,-1,nt*1.7,(1,2,6))
    # machoire
    j=new('jaw',(0,yb(.06)-.02*f,X(.05)),'head');j.fin=FIN[0];JW=lambda t:np.interp(t,tj,[q[3] for q in J])*f;JT=lambda t:y0+np.interp(t,tj,[q[1] for q in J])*f
    jc=peau(mix(hb,belly,.25),belly,mix(dark,hb,.35),S*.62,'marbre',seed+2,ps,lo=-.30)
    j.loft([(X(t),y0+(q+d)/2*f,v*f*.93,(q-d)/2*f,(q-d)/2*f) for t,q,d,v in J],jc if not gorge else tone(gorge,S,.08,seed),p=2.6,sm=.03)
    if bec: j.loft([(X(t),y0+sum(np.interp(t,tj,[q[k] for q in J]) for k in(1,2))/2*f,JW(t)*.99+.004,*[(np.interp(t,tj,[q[1]-q[2] for q in J])/2+.008)*f]*2) for t in np.linspace(bec[0],tj[-1],5)],mix(bec[1],'#000000',.18),hard=True,sm=0,p=2.5)
    j.loft([(X(t),JT(t)+.004*f,JW(t)*1.05,.02*f,.030*f) for t in(.26,.4,.55,.7,.86,.92)],mix(MOUTH,'#000000',.35),p=3,mode='paint',sm=0);j.loft([(X(t),JT(t)-.008*f,JW(t)*.66,.02*f,.022*f) for t in(.14,.3,.5,.7,.86)],MOUTH,p=3,mode='paint');j.loft([(X(t),JT(t)+.006*f,JW(t)*.42*q,.018*f,.02*f) for t,q in((.16,1),(.4,1.05),(.62,.95),(.76,.4))],mou,p=2,hard=True)
    if nt: dents(j,lambda z:JW((nz+.02*f-z)/f)*.80,lambda z:JT((nz+.02*f-z)/f),X(tf-.05),X(.36),L_*f*.62,1,nt*1.5)
    for i in range(scars):
        s=1 if i%2 else -1;h.scar((s*ex*.9,yt(.5+.1*i)-.03*f,X(.42+.12*i)),(s*ex*.9,yb(.5)+.03*f,X(.55+.10*i)),.013*f);b.scar((s*.2*B,1.12-.05*i,-.30-.12*i),(s*.22*B,.92,-.42-.12*i),.012);b.scar((s*.2*B,1.12-.05*i,-.25-.12*i),(s*.22*B,.95,-.36-.12*i),.012)
    # queue
    TL=1.62*tl;pz=[.36,.36+.24*TL,.36+.50*TL,.36+.76*TL,.36+TL];tz=lambda z:max((z-.36)/TL,0);dq=(lambda z:np.interp(z,[a for a,_ in dos],[q for _,q in dos])) if dos else (lambda z:0)
    rr=lambda u:max(1-u,0)**1.15*.172*B*tr+max(.012,.62*VOX[0]/S/min(tsx,1));cy=lambda u:1.03+tc[0]*math.sin(min(u,1)*2.6)+tc[1]*u;tt=[]
    for i in range(4):
        t=new('tail%d'%(i+1),(0,cy(tz(pz[i])),pz[i]),'body' if i==0 else 'tail%d'%i);q=[]
        for z in np.linspace(pz[i]-(.09 if i==0 else .035),pz[i+1],6): u=tz(z);q.append((z,cy(u),rr(u)*tsx,rr(u)*1.04+dq(z),rr(u)*1.04))
        t.loft(q,sk);fl(t,1.-.15*i)
        if i: r=rr(tz(pz[i]));t.ell((0,cy(tz(pz[i])),pz[i]),(r*tsx,r,r),sk)
        tt.append(t)
    # pattes
    ky,kz,ay,azz=lg;fc=pk(b=sock,w=sock,k=mix(sock,'#000000',.4),p='marbre',q=.5,lo=-2.,z=());c.cuisse,c.jambe,c.pied,c.bras={},{},{},{};tarse=tarse and pk(b=tarse,w=tarse,k=mix(tarse,'#000000',.3),p='marbre',q=.5,lo=-2.,z=())
    for s,l in((-1,'L'),(1,'R')):
        x=.165*B*s;xk=.185*B*s;r=B*lr
        t=new('thigh_'+l,(x,1.0,.07),'body');t.k=.06*S;t.ell((x*1.02,.99,.05),(.115*r*cu**.5,.20*r*cu**.5,.20*r*cu),leg).tube([(x*1.02,.95,.04),(xk,ky+.18,(kz)*.35),(xk,ky+.01,kz-.01)],[.15*r*cu,.125*r*cu**.6,.078*r],leg,sx=.78);fl(t,.8)
        t.tube([(x,.95,.16),(xk,ky+.16,.06),(xk,ky+.02,kz+.03)],[.12*r*cu,.085*r*cu,.05*r],leg,sx=.75)
        q=new('shin_'+l,(xk,ky,kz),'thigh_'+l);lc=tarse or leg;my=(ky+ay)/2
        q.ell((xk,ky+.005,kz-.01),(.066*r,.078*r,.078*r),leg).tube([(xk,ky-.01,kz+.02),(xk,my+.04,(kz+azz)/2+.01),(xk,ay,azz+.005)],[.082*r,.082*r*cu**.4,.042*r],lc if not poil else leg,sx=.85)
        if poil: fl(q,.6)
        q.tube([(xk,ky-.04,kz-.01),(xk,ay,azz-.005)],[.055*r,.036*r],lc)
        o=new('foot_'+l,(xk,ay,azz),'shin_'+l);o.ell((xk,ay+.005,azz+.003),(.044*r,.05*r,.05*r),fc).tube([(xk,ay,azz),(xk,.055+(ay-.055)*.36,-.02+(azz+.02)*.46),(xk,.055,-.02)],[.042*r,.038*r,.048*r],fc)
        for d in(-1,0,1):
            aa=d*.42;l_=(.20-.03*abs(d))*ot;e=(xk+math.sin(aa)*l_*B**.5,.030,-.02-math.cos(aa)*l_);o.tube([(xk+d*.02*B,.05,-.01),((xk+e[0])/2+d*.012,.052,-.02-l_*.45),e],[.040*r,.034*r,.026*r],fc)
            if 'faucille' in feat and d==-s: k=1.25 if 'grandefaucille' in feat else 1.;o.tube([(e[0],.06,e[2]+.03),(e[0],.06+.08*k,e[2]-.01*k),(e[0],.06+.075*k,e[2]-.065*k),(e[0],.055+.045*k,e[2]-.105*k)],[.030,.027*k,.018*k,.006],clawc,hard=True)
            else: o.tube([(e[0],.038,e[2]+.01),(e[0]+math.sin(aa)*.04,.035,e[2]-.045),(e[0]+math.sin(aa)*.06,.010,e[2]-.085)],[.022*r,.017*r,.006],clawc,hard=True)
        o.cap((xk-s*.03,.10,.06),(xk-s*.05,.04,.10),.016*r,.010*r,clawc,hard=True)
        # bras
        a=arm;x=.175*B*chest*s;q_=max(a,.62) if ar is None else ar;zz_=-.60*L+az;sy=gy-.08;e=V([x+s*.045*a,sy+aw[0]*a,zz_+aw[1]*a]);wr=V([x+s*.02*a,sy+aw[2]*a,zz_+aw[3]*a]);m=new('arm_'+l,(x,sy,zz_),'body');m.k=.02*S
        m.ell((x,sy,zz_),(.062*q_,.075*q_,.075*q_),leg).tube([(x,sy,zz_),e],[.062*q_,.044*q_],leg);fl(m,.5);m.tube([e,wr],[.046*q_,.032*q_],leg);v=wr-e;v/=np.linalg.norm(v)
        for d in {3:(-1,0,1),2:(-.6,.6),1:(0,),4:(-1.3,-.45,.45,1.3)}[fing]:
            k=wr+V([d*.032*a,-.035*a,-.055*a]);m.cap(wr,k,.021*q_,.016*q_,fc);cl=(claw if not('pouce' in feat and d==-s) else claw*2.4)*a;m.tube([k,(k[0],k[1]-cl*.45,k[2]-cl*.55),(k[0],k[1]-cl*1.0,k[2]-cl*.45)],[.018*q_*(1.4 if cl>.2 else 1),.014*q_*(1.3 if cl>.2 else 1),.005],clawc,hard=True)
        c.cuisse[l],c.jambe[l],c.pied[l],c.bras[l]=t,q,o,(m,e,wr,s)
    c.oeil=lambda:[oeil(h,s,exx,eyy,ez,es,eye,dark,es<.028) for s in(-1,1)];c.__dict__.update(b=b,n=n,h=h,j=j,t=tt,X=X,yt=yt,yb=yb,wu=wu,JW=JW,JT=JT,y0=y0,f=f,top=top,wid=wid,N=N,nr=(r0,r1),pz=pz,cy=cy,tz=tz,rr=rr,TL=TL,L=L,B=B,base=base,belly=belly,dark=dark,sk=sk,hc=hc,E=E,ex=ex,ey=eyy,ez=ez,es=es,g=g,xk=.185*B,lg=lg,seed=seed)
    if extra: extra(c)
    return P
# --------------------------------------------------------------------------------------------- pieces communes
def ecussons(c,z0=None,z1=None,k=1.,col=None,rang=(0,),pas=.085,queue=3,haut=.03):
    """rangees d'osteodermes sur le dos et la queue"""
    if col is None: col=mix(c.dark,'#000000',.2)
    for z in np.arange(z0 if z0 is not None else -.66*c.L,z1 if z1 is not None else .40,pas):
        for r in rang:
            for s in((-1,1) if r else(1,)): c.b.ell((s*r*c.B,c.top(z)-.55*r*c.B*(r>.1)-.008+haut*.3,z),(.030*k,haut*k,.032*k),col,hard=True)
    for i in range(queue):
        for z in np.arange(c.pz[i]+.04,c.pz[i+1]-.02,pas):
            u=c.tz(z);q=1-.7*u
            for r in rang:
                for s in((-1,1) if r else(1,)): c.t[i].ell((s*r*c.rr(u)*5,c.cy(u)+c.rr(u)*(1-.35*(r>.1)),z),(.026*k*q,haut*k*q+.006,.030*k*q),col,hard=True)
def crin(c,col,k=1.,z0=None,z1=.40,queue=2,cou=True,col2=None):
    """criniere de filaments"""
    for i,z in enumerate(np.arange(z0 if z0 is not None else -.70*c.L,z1,.045)): meche(c.b,(0,c.top(z)-.02,z),(0,.75,.7),.11*k*(1+.25*(i%2)),.016,col2 if col2 and i%3==0 else col)
    for i in range(queue):
        for z in np.arange(c.pz[i],c.pz[i+1]-.02,.05): u=c.tz(z);meche(c.t[i],(0,c.cy(u)+c.rr(u)*.8,z),(0,.6,.9),.09*k*(1-.6*u),.014,col)
    if cou:
        for u in np.linspace(.12,.98,8): q=lerp3(c.N,u);meche(c.n,q+V([0,c.nr[1]*.75,.04]),(0,.7,.75),.12*k,.017,col2 if col2 and int(u*16)%3==0 else col)
def lerp3(N,u):
    N=np.array(N,float);t=u*(len(N)-1);i=min(int(t),len(N)-2);return N[i]*(1-(t-i))+N[i+1]*(t-i)
def ailes(c,L=(.16,.30),n=9,w=.034,cols=None,bars=0,tip=None,dos=.35,mult=1.):
    """remiges le long de l'avant-bras et de la main"""
    for l,(m,e,wr,s) in c.bras.items():
        hand=wr+(wr-e)*.45
        for lay,(k,cc) in enumerate(((1.,cols[0]),(.55,cols[1]))):
            for i in range(n if lay==0 else n-2):
                u=i/(n-1);o=e*(1-u)+hand*u+V([s*(.012+.010*lay),0,.01]);d=V([s*(.30+.10*u),-.30-.55*u,1.0-.55*u]);l_=(L[0]+(L[1]-L[0])*math.sin(min(u*1.25,1)*1.57))*k*mult
                plume(m,o,d,l_,w*(1.1 if lay else 1),fcol(cc,mix(cc,c.dark,.25) if not bars else cols[2 if len(cols)>2 else 1],tip if lay==0 else None,bars if lay==0 else 0),u=(s*dos,.8,.45))
def eventail(c,L=.34,n=7,w=.045,cols=None,tip=None,bars=0,ouv=62,seg=3,lift=.12,z=None):
    """eventail de plumes au bout de la queue"""
    t=c.t[seg];ze=z or c.pz[seg+1]-.10
    for r in(-1,1):
        for i in range(n):
            u=i/(n-1);a=math.radians(ouv)*u*r;o=(0,c.cy(c.tz(ze))+.006*(i%2),ze-.06*u);l=L*(1-.22*u*u);plume(t,o,(math.sin(a),lift,math.cos(a)),l,w,fcol(cols[i%len(cols)],mix(cols[i%len(cols)],c.dark,.2),tip,bars),u=(math.cos(a),0,-math.sin(a)))
def palme(c,seg=(1,2,3),L=(.08,.20),pas=.055,w=.028,cols=None,tip=None,bars=0,ang=(60,25),bout=True):
    """plumes de chaque cote de la queue, en feuille de palmier"""
    a0,a1=c.pz[seg[0]],c.pz[seg[-1]+1]
    for i in seg:
        for k,z in enumerate(np.arange(c.pz[i]+.01,c.pz[i+1],pas)):
            v=(z-a0)/(a1-a0);a=math.radians(ang[0]+(ang[1]-ang[0])*v);u=c.tz(z);l=L[0]+(L[1]-L[0])*min(1,v*1.6)
            for s in(-1,1): plume(c.t[i],(s*c.rr(u)*.6,c.cy(u),z),(s*math.sin(a),.03,math.cos(a)),l,w,fcol(cols[k%len(cols)],mix(cols[k%len(cols)],c.dark,.25),tip,bars),u=(math.cos(a),0,-s*math.sin(a)))
    if bout: plume(c.t[seg[-1]],(0,c.cy(1),a1-.06),(0,.03,1),L[1]*1.1,w*1.2,fcol(cols[0],cols[0],tip,bars),u=(1,0,0))
def collerette(c,col,col2,n=11,L=.13,u0=.55,rangs=3,r=.018):
    """fraise de plumes autour du cou"""
    for q in range(rangs):
        u=u0+(.98-u0)*q/max(rangs-1,1);p=lerp3(c.N,u);rad=c.nr[0]+(c.nr[1]-c.nr[0])*u
        for i in range(n): a=(i-(n-1)/2)/(n-1)*4.6;meche(c.n,p+V([math.sin(a)*rad*.80,math.cos(a)*rad*.85,.02]),(math.sin(a)*.8,math.cos(a)*.55,.95),L,r,col if (i+q)%2 else col2)
def huppe(c,col,n=6,L=.22,t=.10,col2=None,r=.024,pente=.55):
    f=c.f
    for i in range(n): v=i/(n-1);c.h.cap((0,c.yt(t)-.03*f,c.X(t+.10-.14*v)),(0,c.yt(t)+(L*pente*(1.2-v))*f,c.X(t-.04-L*(.35+1.1*v))),r*f*1.3,r*f*.5,col2 if col2 and i%2 else col,hard=True)
def crocsdehors(c): pass
# --------------------------------------------------------------------------------------------- decors propres aux especes
def x_cerato(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu;H_='#c22f1f'
    lame(c.h,[(X(.95),yt(.9)-.03*f),(X(.91),yt(.88)+.12*f),(X(.80),yt(.8)+.34*f),(X(.71),yt(.8)+.42*f),(X(.68),yt(.7)+.16*f),(X(.62),yt(.7)-.03*f)],.038*f,degrade(['#6d1f18',H_,H_,'#f2b04a'],yt(.8)-.02,yt(.8)+.40*f,c.S),th2=.014*f)
    for s in(-1,1): c.h.poly((s*wu(.32)*.66,yt(.32)-.05*f,0),(0,0,1),(s*.30,1,0),[(X(.46),0),(X(.40),.16*f),(X(.28),.27*f),(X(.19),.13*f),(X(.15),0)],.026*f,degrade(['#6d1f18',H_,'#f2b04a'],yt(.32)-.04*f,yt(.32)+.21*f,c.S))
    ecussons(c,k=.95,col='#1d1712',haut=.042,pas=.075,queue=4)
def x_megalo(c):
    ecussons(c,k=.8,rang=(.05,),haut=.02,queue=2,col=mix(c.dark,c.base,.2));f=c.f
    for i in range(4): c.h.ell((0,c.yt(.42+.11*i)+.002*f,c.X(.42+.11*i)),(.030*f,.018*f,.030*f),c.dark,hard=True)
def x_cryo(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu;t=.33;o=V([0,yt(t)-.05*f,X(t)]);n=11;pts=[(-.10*f,0)]
    for i in range(n): a=(i/(n-1)-.5)*2.15;r=(.50 if i%2==0 else .43)*f*(1-.10*abs(a));pts.append((math.sin(a)*r*.90,math.cos(a)*r))
    def cf(P):
        d=(P/c.S-o)/f;a=np.arctan2(np.abs(d[:,0]),d[:,1]+.02);r=np.linalg.norm(d,axis=1);q=np.where((np.mod(a*4.6,1)<.55)[:,None],A('#ef7a24'),A('#c23a1c'));return np.where((r>.425)[:,None],A('#ffd15a'),np.where((np.abs(r-.30)<.03)[:,None],A('#7d1f14'),q))
    c.h.poly(o,(1,0,0),(0,1,-.38),pts+[(.10*f,0)],.022*f,cf,th2=.016*f)
    for s in(-1,1): c.h.cap((s*wu(.2)*.75,yt(.2)-.03*f,X(.22)),(s*wu(.2)*1.1,yt(.2)+.07*f,X(.16)),.035*f,.012*f,'#c23a1c',hard=True)
    for i in range(4): c.h.ell((0,yt(.45+.11*i),X(.45+.11*i)),(.022*f,.028*f,.045*f),'#ef7a24',hard=True)
    ecussons(c,k=.7,haut=.026,queue=3,col='#26303c')
def x_carcha(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu
    for i in range(9):
        t=.34+.065*i
        for s in(-1,1): c.h.ell((s*wu(t)*.55,yt(t)-.006*f,X(t)),(.022*f,.026*f,.026*f),'#5a3a24' if i%2 else '#8a5c38',hard=True)
    for s in(-1,1): c.h.ell((s*wu(.27)*.75,yt(.27)-.005*f,X(.27)),(.045*f,.040*f,.085*f),'#5a3a24',hard=True)
    ecussons(c,k=1.,haut=.036,queue=4,col='#4a2f1e',pas=.07)
    for u in np.linspace(.15,.9,6): q=lerp3(c.N,u);c.n.ell(q+V([0,c.nr[0]*(1-.25*u),.03]),(.022,.036,.036),'#4a2f1e',hard=True)
def x_tarbo(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu
    for s in(-1,1):
        c.h.ell((s*wu(.30)*.70,yt(.30)-.010*f,X(.33)),(.045*f,.048*f,.10*f),'#a8462a',hard=True);c.h.dab((s*wu(.6),yt(.6)-.08*f,X(.62)),(.10*f,.05*f,.24*f),'#a8462a')
    for i in range(6): c.h.ell((0,yt(.42+.085*i)+.004*f,X(.42+.085*i)),(.040*f,.026*f,.030*f),'#7a3220' if i%2 else '#a8462a',hard=True)
    ecussons(c,k=1.15,rang=(.06,.14),haut=.026,queue=3,col='#23241f')
def x_alberto(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu
    for s in(-1,1): c.h.poly((s*wu(.36)*.62,yt(.36)-.03*f,0),(0,0,1),(s*.28,1,0),[(X(.46),0),(X(.38),.115*f),(X(.33),.12*f),(X(.24),0)],.026*f,'#e8c25a')
    for i,z in enumerate(np.arange(-.60*c.L,.40,.07)): c.b.ell((0,c.top(z)-.004,z),(.020,.020,.030),'#22352f',hard=True)
def x_gorgo(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu
    for s in(-1,1): c.h.ell((s*wu(.34)*.66,yt(.34),X(.35)),(.035*f,.055*f,.065*f),'#f0a03a',hard=True)
    crin(c,'#2c1712',1.35,z1=.30,queue=1,col2='#6b2c1c')
    for r in(-1,1):
        for i,z in enumerate(np.arange(-.70*c.L,.05,.07)): meche(c.b,(r*c.wid(z)*.42,c.top(z)-.045,z),(r*.5,.35,.9),.13,.018,'#2c1712' if i%2 else '#6b2c1c')
        for u in np.linspace(.2,.95,6): q=lerp3(c.N,u);meche(c.n,q+V([r*c.nr[1]*.6,c.nr[1]*.55,.03]),(r*.5,.45,.85),.13,.018,'#2c1712' if int(u*20)%2 else '#6b2c1c')
    for l,(m,e,wr,s) in c.bras.items():
        for i in range(5): u=i/4;meche(m,e*(1-u)+wr*u,(s*.5,-.4,1),.07,.012,'#2c1712')
    for i,z in enumerate(np.arange(c.pz[2],c.pz[4]-.05,.05)):
        t=c.t[2 if z<c.pz[3] else 3]
        for a in(-1,0,1): u=c.tz(z);meche(t,(a*c.rr(u)*.5,c.cy(u)+c.rr(u)*.5,z),(a*.6,.6,1),.10,.013,'#2c1712' if i%2 else '#6b2c1c')
def x_majunga(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu
    c.h.loft([(X(.32),yt(.25)-.02*f,.055*f,.06*f,.05*f),(X(.24),yt(.22)+.01*f,.075*f,.115*f,.06*f),(X(.15),yt(.16)+.01*f,.065*f,.10*f,.06*f),(X(.09),yt(.1)-.02*f,.04*f,.05*f,.05*f)],tone('#7a2b22',c.S,.14,3,.02),hard=True)
    for i in range(16):
        t=.40+.038*i;s=(-1,0,1)[i%3];c.h.ell((s*wu(t)*.55,yt(t)-.008*f*abs(s),X(t)),(.030*f,.024*f,.026*f),'#5e241d' if i%2 else '#94503a',hard=True)
    ecussons(c,k=.8,rang=(.05,),haut=.024,queue=3,col='#4a1d18')
def x_sucho(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu;z=np.linspace(-.62*c.L,.40,15);S=c.S
    lame(c.b,[(q,c.top(q)-.05+(.20*math.sin((q+.62*c.L)/(.40+.62*c.L)*math.pi*.92+.12)**.8)) for q in z]+[(.40,.98),(-.62*c.L,.98)],.026,raies('#3c4720','#a9a347',S,.075,k=.6),th2=.014)
    for i in range(3):
        q=np.linspace(c.pz[i]-.01,c.pz[i+1]+.01,5);lame(c.t[i],[(v,c.cy(c.tz(v))+c.rr(c.tz(v))+.075*(1-c.tz(v))*(1 if k%2 else .7)) for k,v in enumerate(q)]+[(q[-1],c.cy(c.tz(q[-1]))),(q[0],c.cy(c.tz(q[0])))],.016,raies('#3c4720','#a9a347',S,.075,k=.6))
    lame(c.h,[(X(.30),yt(.3)-.01*f),(X(.42),yt(.42)+.035*f),(X(.56),yt(.56)+.02*f),(X(.66),yt(.66)-.01*f)],.014*f,'#c9a63a')
    for r in(.09,.15):
        for s in(-1,1):
            for zz in np.arange(-.56*c.L,.35,.10): c.b.ell((s*r*c.B,c.top(zz)-.035-r*.5+0*.1,zz+r*.3),(.020,.022,.030),'#323c1c',hard=True)
def x_irrit(c):
    f,X,yt,wu=c.f,c.X,c.yt,c.wu;S=c.S
    lame(c.h,[(X(.62),yt(.62)-.01*f),(X(.48),yt(.48)+.06*f),(X(.30),yt(.30)+.13*f),(X(.10),yt(.10)+.17*f),(X(-.10),yt(0)+.15*f),(X(-.20),yt(0)+.09*f),(X(-.02),yt(0)-.04*f)],.018*f,degrade(['#12423f','#e2622c','#e2622c','#ffc24a'],yt(.3)-.02*f,yt(.1)+.17*f,S))
    q=np.linspace(-.34*c.L,.44,13);lame(c.b,[(v,c.top(min(v,.40))-.05+.36*math.sin((v+.34*c.L)/(.44+.34*c.L)*math.pi)**.55) for v in q]+[(.44,.98),(-.34*c.L,.98)],.018,voilec('#e2622c','#12423f','#ffc24a',S,c.top,.30))
    lame(c.t[0],[(.36,c.cy(0)),(.36,c.cy(0)+.24),(.50,c.cy(.1)+.20),(.66,c.cy(.2)+.13),(.66,c.cy(.2))],.014,voilec('#e2622c','#12423f','#ffc24a',S,c.top,.30))
def voilec(a,k,e,S,top,h_):
    a,k,e=A(a),A(k),A(e)
    def f(P):
        z,y=P[:,2]/S,P[:,1]/S;n=noise3(P/S,.07,5);t=V([top(min(q,.40)) for q in z]) if len(z)<4000 else np.interp(z,np.linspace(-2,2,200),[top(min(q,.40)) for q in np.linspace(-2,2,200)]);u=(y-t)/h_
        c=np.where((np.mod(z/.085,1)<.30)[:,None],k,a);c=np.where((u+.25*(n-.5)>.72)[:,None],e,c);return np.where((u+.3*(n-.5)<.10)[:,None],k*1.2,c)
    return f
def x_deino(c):
    f=c.f;ailes(c,(.20,.38),10,.036,('#1c1716','#8c2f24'),tip='#e9e2d4');palme(c,(1,2,3),(.10,.22),.055,.030,('#1c1716','#2b2220'),tip='#e9e2d4',ang=(50,22));collerette(c,'#1c1716','#5a1e18',11,.12,.35,4);huppe(c,'#1c1716',7,.30,.10,'#e9e2d4')
    for i,z in enumerate(np.arange(-.62*c.L,.30,.085)):
        for s in(-1,1): plume(c.b,(s*.05*c.B,c.top(z)-.03,z),(s*.35,.12,1),.15,.030,'#1c1716' if i%2 else '#5a1e18',u=(1,-.3*s,0))
    for l,s in(('L',-1),('R',1)):
        for i in range(4): meche(c.cuisse[l],(s*(c.xk+.03),.86-.06*i,.12-.03*i),(s*.35,-.6,.8),.13,.020,'#1c1716')
def x_troo(c):
    f,X,yt=c.f,c.X,c.yt
    for s in(-1,1):
        for i in range(4): c.h.cap((s*c.wu(.12)*(.55+.1*i),yt(.14)-.03*f,X(.16-.03*i)),(s*c.wu(.12)*(1.1+.22*i),yt(.14)+(.20-.035*i)*f,X(.04-.05*i)),.028*f,.010*f,'#e6e3da' if i%2 else '#3a3f4a',hard=True)
        c.h.dab((s*c.ex,c.ey-.02*f,c.ez),(c.ex*.6,.15*f,.14*f),'#eceae2');c.h.dab((s*c.ex,c.ey,c.ez),(c.ex*.6,.105*f,.105*f),'#3a3f4a')
    c.oeil()
    ailes(c,(.12,.24),8,.030,('#565d6a','#c9c6bc','#e6e3da'),bars=4,tip='#e6e3da');eventail(c,.26,5,.036,('#565d6a','#c9c6bc'),'#e6e3da',4,48);collerette(c,'#e6e3da','#8b909a',9,.08,.55,2,.015)
def x_ovi(c):
    f,X,yt=c.f,c.X,c.yt
    c.h.loft([(X(.70),yt(.62)-.05*f,.030*f,.05*f,.05*f),(X(.56),yt(.5)-.02*f,.050*f,.18*f,.06*f),(X(.40),yt(.4)-.02*f,.060*f,.30*f,.06*f),(X(.22),yt(.2)-.03*f,.055*f,.30*f,.06*f),(X(.08),yt(.05)-.03*f,.035*f,.17*f,.06*f)],degrade(['#c33c1e','#e2622c','#f4a736','#ffd75e'],yt(.3)-.02*f,yt(.3)+.27*f,c.S),hard=True)
    for s in(-1,1): c.j.ell((s*.035*f,c.JT(.4)-.20*f,X(.34)),(.028*f,.075*f,.040*f),'#d23a2a',hard=True)
    ailes(c,(.16,.30),9,.034,('#164f7c','#2aa39a','#e8b23a'),tip='#f4a736');eventail(c,.40,7,.050,('#164f7c','#2aa39a'),'#f4a736',0,72,z=c.pz[4]-.14);collerette(c,'#1d7f86','#164f7c',9,.09,.50,3)
def x_giganto(c):
    f,X,yt=c.f,c.X,c.yt
    c.h.loft([(X(.62),yt(.5)-.05*f,.034*f,.06*f,.05*f),(X(.46),yt(.4)-.02*f,.060*f,.22*f,.06*f),(X(.26),yt(.2)-.02*f,.068*f,.40*f,.06*f),(X(.06),yt(.05)-.03*f,.058*f,.36*f,.06*f),(X(-.08),yt(0)-.05*f,.036*f,.20*f,.05*f)],degrade(['#6e5a3a','#b08a48','#dcb85e','#f2dc92'],yt(.2)-.02*f,yt(.2)+.38*f,c.S),hard=True)
    c.n.tube([lerp3(c.N,.62)+V([.02,-c.nr[1]*.8,-.02]),lerp3(c.N,.55)+V([.02,-c.nr[1]*1.6-.06,-.05])],[.028,.022],'#d8302a',hard=True);c.n.tube([lerp3(c.N,.62)+V([-.02,-c.nr[1]*.8,-.02]),lerp3(c.N,.55)+V([-.02,-c.nr[1]*1.6-.04,-.05])],[.028,.022],'#d8302a',hard=True)
    ailes(c,(.20,.42),10,.042,('#f0ece2','#1d1f26'),tip='#1d1f26');eventail(c,.44,6,.055,('#f0ece2','#2b2e38'),'#1d1f26',0,60,z=c.pz[4]-.14)
    for i in range(3):
        for a in np.linspace(-1.9,1.9,9): q=lerp3(c.N,.06+.10*i);r=c.nr[0]*(1.05-.1*i);meche(c.n,q+V([math.sin(a)*r*.8,math.cos(a)*r*.8,.05]),(math.sin(a)*.6,math.cos(a)*.4,1),.13,.022,'#1d1f26' if i%2 else '#3a3e4c')
    for l,s in(('L',-1),('R',1)):
        for i in range(5): meche(c.cuisse[l],(s*(c.xk+.03),.84-.05*i,.10-.03*i),(s*.3,-.8,.6),.13,.024,'#1d1f26')
def x_galli(c):
    for i,z in enumerate(np.arange(-.55*c.L,.35,.06)): c.b.ell((0,c.top(z)-.006,z),(.016,.016,.026),c.dark,hard=True)
def x_struthio(c):
    ailes(c,(.18,.34),10,.044,('#f4f1ea','#1a1b20'),tip='#f4f1ea');eventail(c,.42,6,.060,('#f4f1ea','#e2dccf'),'#cfc7b6',0,60,z=c.pz[4]-.16,lift=.45);eventail(c,.30,5,.055,('#ffffff','#f4f1ea'),'#e2dccf',0,50,z=c.pz[4]-.20,lift=1.0)
    for i in range(3):   # collier blanc a la base du cou nu
        u=.26+.05*i;q=lerp3(c.N,u);r=c.nr[0]+(c.nr[1]-c.nr[0])*u
        for a in np.linspace(-math.pi,math.pi,14)[:-1]: meche(c.n,q+V([math.sin(a)*r*.85,.0,-math.cos(a)*r*.75]),(math.sin(a)*.7,-.55,-math.cos(a)*.7+.25),.085,.024,'#ffffff' if i else '#d9d4c8')
    huppe(c,'#1a1b20',5,.16,.10,None,.018)
    for z in np.arange(-.50*c.L,.40,.075):
        for s in(-1,1):
            for q in(.45,.85): meche(c.b,(s*c.wid(z)*q,c.top(z)-.03-.12*q*q,z),(s*.35,.1-.4*q,1),.12,.024,'#26272e' if q<.6 else '#1a1b20')
def x_coelo(c): crin(c,'#4a1f14',.55,z1=.2,queue=1)
def x_micro(c):
    I_=('#16213f','#1f5f8a','#1b3a6b');ailes(c,(.30,.62),12,.042,('#141b30','#1f5f8a'),tip='#2fa6c4');eventail(c,.42,6,.050,('#141b30','#1b3a6b'),'#2fa6c4',0,42,z=c.pz[4]-.18);huppe(c,'#1f5f8a',6,.26,.10,'#141b30');collerette(c,'#1b3a6b','#141b30',9,.09,.4,3)
    ky,kz,ay,az=c.lg
    for l,s in(('L',-1),('R',1)):   # ailes des pattes
        for i in range(9): u=i/8;o=V([s*(c.xk+.02),ky*(1-u)+ay*u,kz*(1-u)+az*u+.02]);plume(c.jambe[l],o,(s*(.75-.25*u),-.10+.10*u,1),.26+.20*math.sin(u*2.6),.036,fcol('#141b30','#1b3a6b','#2fa6c4'),u=(0,1,.1))
        for i in range(3): u=i/2;plume(c.pied[l],V([s*(c.xk+.01),ay-.02-.05*u,az+.01-.03*u]),(s*.5,.05,1),.34-.05*i,.034,fcol('#141b30','#1b3a6b','#2fa6c4'),u=(0,1,.1))
def x_archeo(c):
    ailes(c,(.30,.56),12,.042,('#3b2a1c','#c98f3e','#8a5a2a'),tip='#f3ead2',bars=0);palme(c,(0,1,2,3),(.10,.26),.060,.032,('#3b2a1c','#6b4726'),tip='#f3ead2',ang=(62,26));collerette(c,'#e2b45a','#c98f3e',9,.08,.45,3,.016)
    ky,kz,ay,az=c.lg
    for l,s in(('L',-1),('R',1)):
        for i in range(5): u=i/4;meche(c.jambe[l],V([s*(c.xk+.01),ky*(1-u)+(ay+.12)*u,kz*(1-u)+az*u*.6+.03]),(s*.2,-.6,.9),.10,.018,'#3b2a1c')
def x_yuty(c):
    f,X,yt=c.f,c.X,c.yt
    lame(c.h,[(X(.42),yt(.42)-.02*f),(X(.50),yt(.5)+.055*f),(X(.66),yt(.66)+.065*f),(X(.84),yt(.84)+.035*f),(X(.93),yt(.93)-.02*f)],.030*f,'#5d7d96')
    for s in(-1,1): c.h.cap((s*c.wu(.32)*.72,yt(.32)-.02*f,X(.32)),(s*c.wu(.32)*.95,yt(.32)+.08*f,X(.27)),.038*f,.016*f,'#5d7d96',hard=True)
    for r in range(4):
        u=.10+.27*r;p=lerp3(c.N,u);rad=c.nr[0]+(c.nr[1]-c.nr[0])*u
        for a in np.linspace(-2.7,2.7,13): meche(c.n,p+V([math.sin(a)*rad*.8,math.cos(a)*rad*.85,.03]),(math.sin(a)*.7,math.cos(a)*.45-.35,.85),.17,.026,'#ffffff' if (r+int(a*3))%2 else '#c9d3da')
    crin(c,'#ffffff',1.3,z1=.36,queue=3,cou=False,col2='#aebcc6')
    for l,(m,e,wr,s) in c.bras.items():
        for i in range(8): u=i/7;meche(m,e*(1-u)+wr*u,(s*.35,-.75,.55),.13,.018,'#f2f5f6' if i%2 else '#c9d3da')
    for l,s in(('L',-1),('R',1)):
        for i in range(7): meche(c.cuisse[l],(s*(c.xk+.05),.90-.055*i,.14-.035*i),(s*.25,-.8,.6),.14,.026,'#f2f5f6' if i%2 else '#c9d3da')
    for i in range(4):
        for z in np.arange(c.pz[i]+.03,c.pz[i+1],.07):
            u=c.tz(z);r=c.rr(u)
            for a in(-2.4,-1.5,1.5,2.4): meche(c.t[i],(math.sin(a)*r*.8,c.cy(u)+math.cos(a)*r*.8,z),(math.sin(a)*.5,math.cos(a)*.3-.35,1),.12*(1-.3*u),.022,'#f2f5f6' if int(z*30+a)%2 else '#c9d3da')
def x_mono(c):
    f,X,yt=c.f,c.X,c.yt
    c.h.loft([(X(.97),yt(.95)-.02*f,.028*f,.03*f,.03*f),(X(.84),yt(.84)-.01*f,.040*f,.10*f,.03*f),(X(.64),yt(.64)-.01*f,.046*f,.15*f,.03*f),(X(.42),yt(.42)-.01*f,.046*f,.13*f,.03*f),(X(.22),yt(.22)-.01*f,.040*f,.08*f,.03*f),(X(.12),yt(.12)-.02*f,.025*f,.03*f,.02*f)],degrade(['#d98a1e','#f5c531','#f5c531','#fff0a0'],yt(.6)-.02*f,yt(.6)+.14*f,c.S),hard=True)
    for i in range(3): c.h.dab((0,yt(.6)+.065*f,X(.40+.17*i)),(.09*f,.030*f,.045*f),'#a8560f')
    ecussons(c,k=.75,haut=.030,queue=3,col='#16224a')
def x_conca(c):
    S=c.S;f=c.f
    lame(c.b,[(-.62*c.L,1.12),(-.50*c.L,c.top(-.5*c.L)+.07),(-.36*c.L,c.top(-.36*c.L)+.26),(-.22*c.L,c.top(-.22*c.L)+.44),(-.10*c.L,c.top(-.10*c.L)+.47),(.02,c.top(.02)+.36),(.12,c.top(.12)+.17),(.24,c.top(.24)+.05),(.30,1.05)],.045,voilec('#2f7f9c','#4a2430','#f2d9a0',S,c.top,.48),th2=.018)
    for i in range(2):
        q=np.linspace(c.pz[i]-.01,c.pz[i+1]+.01,6);lame(c.t[i],[(v,c.cy(c.tz(v))+c.rr(c.tz(v))+.06+(.08*math.sin((v-.36)/(c.pz[2]-.36)*3.1))) for v in q]+[(q[-1],c.cy(c.tz(q[-1]))),(q[0],c.cy(c.tz(q[0])))],.016,raies('#2f7f9c','#4a2430',S,.085,k=.65))
    for l,(m,e,wr,s) in c.bras.items():
        for i in range(7): u=i/6;m.cap(e*(1-u)+wr*u+V([s*.02,.01,.02]),e*(1-u)+wr*u+V([s*.07,.02-.03*u,.17-.03*u]),.013,.006,'#f2d9a0' if i%2 else '#4a2430',hard=True)
    for s in(-1,1): c.h.ell((s*c.wu(.33)*.65,c.yt(.33),c.X(.34)),(.03*f,.045*f,.09*f),'#2f7f9c',hard=True)
def x_masia(c):
    f,X=c.f,c.X
    for i in range(5):
        for s in(-1,1): t=.92-.035*i;c.j.tube([(s*c.JW(t)*(.35+.13*i),c.JT(t)-.03*f,X(t)),(s*c.JW(t)*(.5+.18*i),c.JT(t)+.030*f,X(t+.075-.010*i)),(s*c.JW(t)*(.55+.18*i),c.JT(t)+.075*f,X(t+.115-.018*i))],[.017*f,.013*f,.005*f],T,hard=True)
    for i in range(3):
        for s in(-1,1): t=.95-.05*i;c.h.tube([(s*c.wu(t)*(.4+.2*i),c.yb(t)+.02*f,X(t)),(s*c.wu(t)*(.5+.2*i),c.yb(t)-.05*f,X(t+.05))],[.016*f,.005*f],T2,hard=True)
    for i,z in enumerate(np.arange(-.60*c.L,.35,.055)): c.b.cap((0,c.top(z)-.02,z),(0,c.top(z)+.035,z+.03),.018,.007,'#f0c53a',hard=True)
def x_cheirus(c):
    S=c.S;f=c.f
    for i,z in enumerate(np.arange(-.60*c.L,.44,.050)): meche(c.b,(0,c.top(z)-.03,z),(0,.55,.85),.15,.024,'#4a3826' if i%2 else '#a08a5c')
    for z in np.arange(-.58*c.L,.30,.10):
        for s in(-1,1):
            for q in(.50,.92): meche(c.b,(s*c.wid(z)*q,c.g(z)+(c.top(z)-c.g(z))*(1-q*q)**.5*.9,z),(s*.5,-.55,.75),.15,.026,'#4a3826' if q<.6 else '#8b7650')
    for u in np.linspace(.05,.75,7):
        q=lerp3(c.N,u)
        for a in(-2.6,-1.6,-.5,.5,1.6,2.6): r=c.nr[0]+(c.nr[1]-c.nr[0])*u;meche(c.n,q+V([math.sin(a)*r*.8,math.cos(a)*r*.8,.02]),(math.sin(a)*.6,-.6,.55),.13*(1-.4*u),.022,'#8b7650' if int(a*4+u*20)%2 else '#4a3826')
    eventail(c,.30,6,.046,('#e9dcc0','#4a3826'),'#2f7fa8',0,55)
    for l,(m,e,wr,s) in c.bras.items():
        for i in range(8): u=i/7;meche(m,e*(1-u)+wr*u,(s*.35,-.7,.6),.17-.05*u,.020,'#4a3826' if i%2 else '#8b7650')
def pics_crane(c,L,horn,rang,museau=.05):
    """cornes et noeuds osseux a l'arriere du crane"""
    f,X,yt,wu=c.f,c.X,c.yt,c.wu
    for s in(-1,1):
        for (t,hx,hy,lx,ly,lz,r) in rang: o=V([s*wu(t)*hx,yt(t)+hy*f,X(t)]);d=V([s*lx,ly,lz])*L*f;c.h.tube([o,o+d*.55+V([0,-.02*f,0]),o+d+V([0,.05*f*L,0])],[r*f,r*.72*f,.010*f],horn,hard=True)
        for i in range(7): t=.50+.065*i;c.h.cap((s*wu(t)*.70,yt(t)-.012*f,X(t)),(s*wu(t)*(.85+.05*(i%2)),yt(t)+museau*f*(1 if i%2 else 1.5),X(t)+.01),.022*f,.009*f,horn,hard=True)
        for i in range(4): t=.14+.09*i;c.h.ell((s*wu(t)*.97,yt(t)-.055*f,X(t)),(.028*f,.026*f,.026*f),horn,hard=True)
def x_stygi(c):
    f,X,yt=c.f,c.X,c.yt
    c.h.ell((0,yt(.22)-.02*f,X(.22)),(.155*f,.23*f,.21*f),degrade(['#5a2a1c','#d2502a','#f08a34','#ffc35a'],yt(.2)-.04*f,yt(.2)+.20*f,c.S),hard=True)
    pics_crane(c,.44,'#1e1a18',[(.02,.62,-.03,.55,.35,1.,.050),(.04,.85,-.09,.95,.10,.85,.045),(.05,.92,-.17,.85,-.30,.70,.038)])
    ecussons(c,k=.75,haut=.030,queue=2,col='#1e2a18')
def x_draco(c):
    pics_crane(c,.40,'#efe2c2',[(.0,.40,-.03,.22,.62,1.,.045),(.02,.72,-.05,.50,.42,1.,.048),(.05,.92,-.10,.95,.12,.75,.040),(.06,.95,-.18,.75,-.32,.65,.032),(.20,.80,-.03,.40,.55,.30,.030),(.30,.85,-.03,.35,.50,.15,.026)],.07)
    for i,z in enumerate(np.arange(-.66*c.L,.40,.065)): c.b.cap((0,c.top(z)-.03,z),(0,c.top(z)+.055,z+.04),.024,.007,'#efe2c2',hard=True)
    for i in range(3):
        for z in np.arange(c.pz[i]+.03,c.pz[i+1]-.02,.075): u=c.tz(z);c.t[i].cap((0,c.cy(u)+c.rr(u)*.8,z),(0,c.cy(u)+c.rr(u)+.045*(1.1-u),z+.035),.020*(1.1-u)+.004,.006,'#efe2c2',hard=True)
def x_acro(c):
    S=c.S;hx=lambda z:.20+.05*math.sin((z+.7*c.L)*2.4);col=voilec('#a8501f','#141d16','#e0a23c',S,c.top,.24)
    q=np.linspace(-.72*c.L,.44,16);lame(c.b,[(v,c.top(min(v,.40))+hx(v)*(1 if k%2 else .90)) for k,v in enumerate(q)]+[(.44,1.),(-.72*c.L,1.05)],.060,col,th2=.028)
    N=[lerp3(c.N,u) for u in np.linspace(.0,.96,9)];up_=[(p[2]+.02*k/9+.05*(k>5),p[1]+c.nr[0]*.8+.17*(1-k/9)**.8*(1 if k%2 else .9)) for k,p in enumerate(N)];lame(c.n,up_+[(p[2],p[1]) for p in N[::-1]],.045,raies('#a8501f','#141d16',S,.085,k=.62),th2=.020)
    for i in range(3):
        q=np.linspace(c.pz[i]-.01,c.pz[i+1]+.01,6);lame(c.t[i],[(v,c.cy(c.tz(v))+c.rr(c.tz(v))+.20*(1-c.tz(v))**1.5*(1 if k%2 else .88)) for k,v in enumerate(q)]+[(q[-1],c.cy(c.tz(q[-1]))),(q[0],c.cy(c.tz(q[0])))],.040-.010*i,raies('#a8501f','#141d16',S,.085,k=.62),th2=.018)
    f=c.f
    for s in(-1,1): c.h.ell((s*c.wu(.32)*.62,c.yt(.32),c.X(.36)),(.028*f,.045*f,.12*f),'#a8501f',hard=True)
def x_guan(c):
    f,X,yt=c.f,c.X,c.yt
    lame(c.h,[(X(.90),yt(.9)-.02*f),(X(.80),yt(.8)+.16*f),(X(.60),yt(.6)+.32*f),(X(.36),yt(.36)+.37*f),(X(.12),yt(.12)+.34*f),(X(-.02),yt(0)+.27*f),(X(.16),yt(.2)+.16*f),(X(.28),yt(.28)-.02*f)],.020*f,degrade(['#7d1626','#c8213a','#e8455a','#ffb0a0'],yt(.5)-.02*f,yt(.5)+.32*f,c.S))
    for i in range(3): c.h.dab((0,yt(.5)+(.13+.03*i)*f,X(.70-.17*i)),(.05,.042*f,.055*f),'#7d1626')
    ailes(c,(.08,.15),7,.022,('#a8803e','#e3c27a'),tip='#fff3d0');crin(c,'#a8803e',.8,z1=.3,queue=2,col2='#6e4c22');palme(c,(2,3),(.06,.11),.05,.022,('#a8803e','#6e4c22'),tip='#fff3d0',ang=(45,22));collerette(c,'#a8803e','#fff3d0',9,.08,.45,3,.015)
def x_monony(c):
    f=c.f;eventail(c,.22,5,.032,('#f6ece6','#c99aa8'),'#7a4a58',0,45);collerette(c,'#ffffff','#e6c6cc',11,.07,.5,3,.014);huppe(c,'#c99aa8',5,.20,.08,'#7a4a58',.018)
    for l,(m,e,wr,s) in c.bras.items(): m.tube([wr,wr+V([0,-.05,-.075]),wr+V([-s*.01,-.125,-.095]),wr+V([-s*.015,-.17,-.07])],[.030,.028,.018,.005],'#2a2521',hard=True)
def x_dryo(c):
    f=c.f
    for i,z in enumerate(np.arange(-.60*c.L,.38,.05)): c.b.cap((0,c.top(z)-.02,z),(0,c.top(z)+.028,z+.025),.013,.005,'#e8edb0',hard=True)
    for i in range(2):
        for z in np.arange(c.pz[i],c.pz[i+1]-.02,.05): u=c.tz(z);c.t[i].cap((0,c.cy(u)+c.rr(u)*.85,z),(0,c.cy(u)+c.rr(u)+.024,z+.025),.012,.005,'#e8edb0',hard=True)
def x_austro(c):
    f,X,yt=c.f,c.X,c.yt
    for i in range(3): c.h.tube([(0,yt(.06)-.02*f,X(.12-.03*i)),(0,yt(.06)+(.08-.02*i)*f,X(-.16-.03*i)),(0,yt(.06)+(.03-.05*i)*f,X(-.44+.05*i))],[.020*f,.016*f,.006*f],'#1d2f4f' if i%2==0 else '#3f6fa8',hard=True)
    ailes(c,(.12,.22),8,.032,('#3f6fa8','#dfe6ea'),tip='#1d2f4f');palme(c,(1,2,3),(.09,.20),.060,.032,('#3f6fa8','#1d2f4f'),tip='#f4f7f8',ang=(48,20));collerette(c,'#ffffff','#b9c7d2',11,.13,.10,4,.020)
    for u in(.35,.45,.55): q=lerp3(c.N,u);meche(c.n,q+V([0,-c.nr[1]*.8,.0]),(0,-1,.25),.17,.016,'#ffffff')
def x_sino(c):
    f=c.f;crin(c,'#a8451c',.75,z1=.36,queue=4,col2='#f3e2c4')
    for s in(-1,1): c.h.dab((s*c.ex,c.ey,c.ez-.02*f),(c.ex*.6,.075*f,.17*f),'#4a1c10')
    c.oeil()
def x_yi(c):
    S=c.S;f=c.f
    def mem(P,h):
        x=np.abs(P[:,0])/S;n=noise3(P/S,.06,7);k=np.sin(h*22+n*2)>.80;q=np.repeat(A('#8a3a34')[None],len(P),0);q[n>.62]=A('#a8564a');q[k]=A('#4a1c1e');q[h>.93]=A('#2a1416');return q
    mem.aux=1
    for l,(m,e,wr,s) in c.bras.items():   # membrane tendue entre le corps, le doigt et la tige du poignet
        o=V([s*.12,c.g(-.5)-.05,-.42]);tip=wr+(wr-e)*.75;rod=wr+V([s*.12,-.10,.42]);w=(wr-V([o[0],wr[1],wr[2]]));dn=V([s*.42,-1,0]);dn/=np.linalg.norm(dn);u=V([0,0,1.])
        pr=lambda p:((p-o)@u,(p-o)@dn);a,b,d=pr(wr),pr(tip),pr(rod);m.poly(o,u,dn,[(-.16,0),pr(e),(a[0],a[1]),(b[0],b[1]+.02),((b[0]+d[0])/2,(b[1]+d[1])/2-.02),(d[0],d[1]+.02),((d[0]+.44)/2,d[1]*.66),(.46,.06),(.40,0)],.008,mem)
        m.tube([wr,(wr+rod)/2+V([0,.02,0]),rod],[.022,.017,.010],'#3a1c1a',hard=True);m.tube([wr,(wr+tip)/2,tip],[.022,.018,.008],'#3a1c1a',hard=True)
    for i,(a,L) in enumerate(((-.30,.62),(-.10,.80),(.10,.80),(.30,.62))): plume(c.t[3],(0,c.cy(1),c.pz[4]-.08),(math.sin(a),.10,math.cos(a)),L,.026,fcol('#c9b6a0','#8a6a58','#f2e6d2',5),u=(1,0,-a))
    collerette(c,'#c9b6a0','#5e4a44',11,.09,.35,4,.017);huppe(c,'#d8602c',6,.26,.10,'#f2a03a',.022,.9)
def x_halszka(c):
    f=c.f;eventail(c,.18,5,.036,('#f2efe6','#6b4a34'),'#2f2620',0,50)
    q0=c.N
    for a in np.linspace(-math.pi,math.pi,12)[:-1]: q=lerp3(q0,.62);r=c.nr[0]+(c.nr[1]-c.nr[0])*.62;meche(c.n,q+V([math.sin(a)*r*.75,0,-math.cos(a)*r*.7]),(math.sin(a)*.5,-.8,-math.cos(a)*.5),.045,.018,'#ffffff')
    for l,(m,e,wr,s) in c.bras.items():   # nageoire de plumes
        for i in range(7): u=i/6;plume(m,e*(1-u)+(wr+(wr-e)*.4)*u,(s*(.45-.2*u),-.45,.9-.5*u),.17-.05*u,.030,fcol('#7a5238','#4a3226','#f2efe6'),u=(s*.3,.8,.5))
    for l,s in(('L',-1),('R',1)):   # pieds palmes
        o=c.pied[l];o.poly((s*c.xk,.045,-.01),(1,0,0),(0,-.10,-1),[(-.03,0),(-.095,.165),(-.035,.150),(0,.20),(.035,.150),(.095,.165),(.03,0)],.010,'#e08a2c')
def x_hetero(c):
    f=c.f
    for s in(-1,1):   # canines
        c.j.tube([(s*c.JW(.78)*.85,c.JT(.78)-.02*f,c.X(.79)),(s*c.JW(.78)*1.15,c.JT(.78)+.07*f,c.X(.82)),(s*c.JW(.78)*1.10,c.JT(.78)+.17*f,c.X(.80))],[.030*f,.026*f,.012*f],T,hard=True)
        c.h.tube([(s*c.wu(.72)*.85,c.yb(.72)+.02*f,c.X(.71)),(s*c.wu(.72)*1.05,c.yb(.72)-.13*f,c.X(.73))],[.028*f,.010*f],T,hard=True)
    for i,z in enumerate(np.arange(-.66*c.L,.40,.045)):
        for a in(-.5,0,.5): meche(c.b,(a*.10,c.top(z)-.03,z),(a*.7,.85,.75),.17+.05*(i%2),.013,'#f0e2b8' if (i+int(a*2))%3 else '#1f1712')
    for i in range(3):
        for k,z in enumerate(np.arange(c.pz[i],c.pz[i+1]-.02,.05)): u=c.tz(z);meche(c.t[i],(0,c.cy(u)+c.rr(u)*.8,z),(.15*(-1)**k,.7,.9),.16*(1-.6*u),.012,'#f0e2b8' if k%3 else '#1f1712')
    for u in np.linspace(.1,.95,7): meche(c.n,lerp3(c.N,u)+V([0,c.nr[1]*.6,.05]),(0,.7,.8),.13,.013,'#f0e2b8')
def x_leael(c):
    for i in range(4):   # longue queue en panache
        for k,z in enumerate(np.arange(c.pz[i]+.02,c.pz[i+1]-.01,.065)):
            u=c.tz(z)
            for a in(-1.9,0,1.9): meche(c.t[i],(math.sin(a)*c.rr(u)*.7,c.cy(u)+math.cos(a)*c.rr(u)*.7,z),(math.sin(a)*.6,math.cos(a)*.6,1),.10+.05*u,.020,'#ffffff' if (k+i)%2 else '#8fc7c0')
    collerette(c,'#ffffff','#b9ded8',13,.09,.25,5,.018);huppe(c,'#ffffff',5,.16,.10,'#8fc7c0',.022)
    for s in(-1,1): c.h.dab((s*c.ex,c.ey-.01*c.f,c.ez),(c.ex*.6,.13*c.f,.14*c.f),'#ffffff')
    c.oeil()
def x_caudi(c):
    S=c.S;ze=c.pz[4]-.10;o=V([0,c.cy(1),ze])
    def oc(P,h):   # ocelles de paon
        d=(P/S-o);r=np.hypot(d[:,0],np.hypot(d[:,1],d[:,2]));a=np.arctan2(d[:,0],np.hypot(d[:,1],d[:,2]));t=np.mod(a/.262+.5,1)-.5;q=np.hypot(t*.262*r,r-.44);col=np.where((np.abs(t)>.40)[:,None],A('#1f4a3a'),A('#2f8a5a'));col=np.where((r<.24)[:,None],A('#a8763a'),col);col=np.where((q<.056)[:,None],A('#f0b83a'),col);return np.where((q<.032)[:,None],A('#1f3fa8'),col)
    oc.aux=1;pts=[(-.03,0)]
    for i,a in enumerate(np.linspace(-1.44,1.44,23)): r=.53 if i%2 else .47;pts.append((math.sin(a)*r,math.cos(a)*r))
    c.t[3].poly(o,(1,0,0),(0,1,.55),pts+[(.03,0)],.014,oc);ailes(c,(.12,.22),7,.030,('#a8763a','#f0e2c0','#3a2416'),bars=4,tip='#f0e2c0');huppe(c,'#1f5fa8',4,.24,.12,'#2f8a5a',.020,1.1)
# --------------------------------------------------------------------------------------------- hadrosaures et iguanodons
def hadro(S,base,belly,dark,pat='bandes',ps=1.,seed=1,ac=None,zone=(),eye='#ffd23a',L=1.,B=1.,haut=1.,dos=None,nl=1.,ny=0.,hs=1.,bw=1.,bl=1.,becc='#4a4036',tl=1.,tr=1.,av=1.,avh=1.,nail='#4a4036',lo=-.30,cret=None,poly=True,gorge=None,masque=None):
    """quadrupede a bec : bw largeur et bl longueur du museau, av epaisseur des bras, avh hauteur des epaules ; cret(c) ajoute la crete"""
    P,new=rig(S,.05);c=Ctx();sk=peau(base,belly,dark,S,pat,seed,ps,lo=lo,ac=ac,zone=zone);lg=peau(base,mix(base,belly,.3),dark,S,pat,seed+1,ps,lo=-2.,ac=ac)
    st=[(.56,.80,.08*B,.12,.13),(.40,.80,.15*B,.19,.19),(.18,.79,.20*B,.215,.23*haut),(-.08*L,.76*(.5+.5*avh),.215*B,.20,.26*haut),(-.32*L,.72*avh,.19*B,.17,.23*haut),(-.50*L,.69*avh,.13*B,.13,.15),(-.62*L,.68*avh,.08*B,.09,.10)]
    if dos: z2=np.linspace(.56,-.62*L,14);I=lambda k:np.interp(z2,[q[0] for q in st][::-1],[q[k] for q in st][::-1]);st=[(z,a,b_,u+np.interp(z,[q[0] for q in dos],[q[1] for q in dos]),d) for z,a,b_,u,d in zip(z2,I(1),I(2),I(3),I(4))]
    b=new('body',(0,.78,0));b.loft(st,sk);zf=-.38*L;sy=.68*avh
    for s in(-1,1): b.ell((s*.13*B,sy,zf),(.07*B,.13,.10),lg).ell((s*.13*B,.80,.26),(.09*B,.20,.17),lg)
    top=lambda z:np.interp(z,[q[0] for q in st][::-1],[q[1]+q[3] for q in st][::-1])
    zb=-.52*L;yb=.70*avh;N=[V([0,yb,zb+.06]),V([0,yb+.10*nl,zb-.14]),V([0,yb+(.27+.6*ny)*nl,zb-.14-.10*nl]),V([0,yb+(.42+ny)*nl,zb-.14-.16*nl])]
    n=new('neck',(0,yb,zb),'body');tube_cou(n,N,[.130*B,.104,.084,.076*hs**.5],sk,sx=.85);y,z=N[3][1]+.01,N[3][2]+.01
    q=hs;h=new('head',(0,y,z),'neck');h.fin=FIN[0];h.k=.02*S;hc=peau(masque or base,belly,dark,S*.6,'marbre',seed+2,1.,lo=-.35,ac=ac);X=lambda t:z-t*q
    h.loft([(X(-.05),y,.06*q,.07*q,.06*q),(X(.05),y+.02*q,.098*q,.10*q,.09*q),(X(.16),y,.082*q,.085*q,.065*q),(X(.16+.12*bl),y-.03*q,.056*q,.058*q,.036*q),(X(.16+.22*bl),y-.05*q,.064*q*bw,.036*q,.028*q),(X(.16+.28*bl),y-.06*q,.060*q*bw,.020*q,.02*q)],hc,p=2.5)
    h.loft([(X(.16+.18*bl),y-.045*q,.064*q*bw,.038*q,.024*q),(X(.16+.25*bl),y-.055*q,.080*q*bw,.030*q,.030*q),(X(.16+.31*bl),y-.075*q,.056*q*bw,.018*q,.024*q)],becc,hard=True)
    for s in(-1,1):
        o1,z0_,z1_=oeil(h,s,.090*q,y+.040*q,X(.10),.021*q,eye,dark,False);h.cap((s*.080*q,o1+.018*q,z1_+.02),(s*.082*q,o1+.010*q,z0_-.02),.018*q,.012*q,mix(dark,base,.2),hard=True)
    for s in(-1,1): h.box((s*.042*q*bw,y-.022*q,X(.16+.22*bl)),(.018*q,.012*q,.028*q),BLACK)
    j=new('jaw',(0,y-.045*q,X(.03)),'head');j.fin=FIN[0];je=.16+.27*bl
    j.loft([(X(0),y-.075*q,.062*q,.03*q,.035*q),(X(.16),y-.085*q,.060*q,.025*q,.035*q),(X(.16+.16*bl),y-.095*q,.050*q,.018*q,.025*q),(X(je),y-.105*q,.058*q*bw,.015*q,.018*q)],gorge or mix(belly,base,.40));j.loft([(X(je-.07),y-.100*q,.058*q*bw,.018*q,.020*q),(X(je+.005),y-.105*q,.060*q*bw,.016*q,.020*q)],mix(becc,'#000000',.2),hard=True);j.loft([(X(.08),y-.055*q,.03*q,.01,.01),(X(je-.08),y-.080*q,.03*q,.01,.01)],GUM,mode='paint')
    cy=lambda u:(.80-.05*math.sin(u*3),max(1-u,0)**1.05*.165*tr+.014);pz=[.47,.47+.29*tl,.47+.58*tl,.47+.87*tl,.47+1.21*tl];ts=tailq(new,pz,cy,sk,S,sx=.66)
    for s,l in((-1,'L'),(1,'R')):
        pillar(new,'leg_f'+l,'low_f'+l,(s*.145*B,sy-.04,zf-.02),(s*.165*B,sy*.52,zf+.02),(s*.155*B,zf-.03),.074*av,.048*av,.044*av,lg,nail,s)
        pillar(new,'leg_b'+l,'low_b'+l,(s*.135*B,.78,.25),(s*.16*B,.42,.13),(s*.15*B,.24),.158,.084,.068,lg,nail,s,foot_l=1.3)
    c.__dict__.update(S=S,b=b,n=n,h=h,j=j,t=ts,X=X,y=y,z=z,q=q,top=top,st=st,N=N,pz=pz,cy=cy,L=L,B=B,dark=dark,base=base,zf=zf,sy=sy,P={p.name:p for p in P},bl=bl,wid=lambda z:np.interp(z,[q[0] for q in st][::-1],[q[2] for q in st][::-1]))
    if poly: b.poly((0,0,0),(0,0,1),(0,1,0),[(v,top(v)+(.035 if i%2 else .015)) for i,v in enumerate(np.linspace(-.5*L,.52,24))]+[(.52,.8),(-.5*L,.7)],.012,mix(dark,'#000000',.15))
    if cret: cret(c)
    return P
def x_iguano(c):
    for s,l in((-1,'L'),(1,'R')):   # pouce en eperon
        x,z=s*.155*c.B,c.zf-.03;c.P['low_f'+l].tube([(x+s*.0-s*.03,.10,z-.02),(x-s*.075,.13,z-.075),(x-s*.09,.20,z-.125),(x-s*.09,.25,z-.13)],[.036,.032,.020,.006],'#efe2c2',hard=True)
    for i,z in enumerate(np.linspace(-.52*c.L,.52,22)): c.b.cap((0,c.top(z)-.02,z),(0,c.top(z)+.05,z+.035),.022,.007,'#3f4a2a',hard=True)
    for i in range(3):
        for z in np.arange(c.pz[i]+.02,c.pz[i+1]-.02,.06): y,r=c.cy((z-c.pz[0])/(c.pz[-1]-c.pz[0]));c.t[i].cap((0,y+r*.85,z),(0,y+r+.035,z+.03),.018,.006,'#3f4a2a',hard=True)
def x_cory(c):
    q,X,y=c.q,c.X,c.y
    c.h.loft([(X(.33),y-.005*q,.020*q,.03*q,.03*q),(X(.26),y+.02*q,.034*q,.11*q,.04*q),(X(.17),y+.05*q,.040*q,.20*q,.05*q),(X(.06),y+.06*q,.040*q,.245*q,.05*q),(X(-.05),y+.05*q,.036*q,.22*q,.05*q),(X(-.13),y+.05*q,.026*q,.12*q,.05*q),(X(-.17),y+.05*q,.016*q,.05*q,.03*q)],degrade(['#23405a','#e07b28','#f4a53a','#e07b28','#ffd98a'],y+.03*q,y+.30*q,c.S),hard=True,p=2.4)
def x_lambeo(c):
    q,X,y=c.q,c.X,c.y;co=degrade(['#1f4f52','#2f8f8a','#2f8f8a','#8fe0c8'],y+.04*q,y+.36*q,c.S)
    lame(c.h,[(X(.30),y-.0*q),(X(.34),y+.16*q),(X(.33),y+.32*q),(X(.22),y+.38*q),(X(.09),y+.35*q),(X(.05),y+.22*q),(X(.02),y+.10*q),(X(.0),y+.04*q)],.042*q,co,th2=.024*q)
    c.h.tube([(0,y+.10*q,X(.04)),(0,y+.17*q,X(-.10)),(0,y+.25*q,X(-.26))],[.042*q,.032*q,.012*q],'#1f4f52',hard=True)
def x_maia(c):
    q,X,y=c.q,c.X,c.y;c.h.poly((0,y+.055*q,0),(0,0,1),(0,1,0),[(X(.27),-.02*q),(X(.20),.075*q),(X(.14),.095*q),(X(.09),.02*q)],.070*q,'#e8c23a')
    for i,z in enumerate(np.linspace(-.54*c.L,.54,24)): c.b.cap((0,c.top(z)-.02,z),(0,c.top(z)+.075*(1 if i%2 else .7),z+.05),.024,.008,'#e8c23a' if i%2 else c.dark,hard=True)
    for u in np.linspace(.05,.95,9): p=lerp3(c.N,u);c.n.cap(p+V([0,.05,.05]),p+V([0,.12,.12]),.022,.008,'#e8c23a' if int(u*10)%2 else c.dark,hard=True)
    for i in range(3):
        for k,z in enumerate(np.arange(c.pz[i]+.02,c.pz[i+1]-.02,.06)): yy,r=c.cy((z-c.pz[0])/(c.pz[-1]-c.pz[0]));c.t[i].cap((0,yy+r*.85,z),(0,yy+r+.05*(1-.25*i),z+.04),.018,.006,'#e8c23a' if k%2 else c.dark,hard=True)
def x_edmon(c):
    q,X,y=c.q,c.X,c.y
    c.h.loft([(X(.12),y+.075*q,.022*q,.035*q,.03*q),(X(.05),y+.10*q,.036*q,.075*q,.04*q),(X(-.03),y+.09*q,.030*q,.065*q,.04*q),(X(-.08),y+.06*q,.018*q,.03*q,.03*q)],tone('#c8412e',c.S,.12,3,.015),hard=True)
    for i,z in enumerate(np.linspace(-.50*c.L,.54,19)): c.b.ell((0,c.top(z)+.004,z),(.022,.034,.030),mix(c.dark,'#000000',.1),hard=True)
    for i in range(4):
        for z in np.arange(c.pz[i]+.03,c.pz[i+1]-.02,.062): u=(z-c.pz[0])/(c.pz[-1]-c.pz[0]);yy,r=c.cy(u);c.t[i].ell((0,yy+r,z),(.018*(1.1-u)+.004,.028*(1.1-u)+.006,.024),mix(c.dark,'#000000',.1),hard=True)
def x_ourano(c):
    S=c.S;q=np.linspace(-.52*c.L,.50,16);col=voilec('#1f9aa0','#5a2a12','#ffe0a0',S,c.top,.44)
    c.b.poly((0,0,0),(0,0,1),(0,1,0),[(v,c.top(v)-.02+.46*math.sin((v+.60*c.L)/(.62+.60*c.L)*math.pi)**.6*(1 if k%2 else .95)) for k,v in enumerate(q)]+[(.50,.85),(-.52*c.L,.72)],.018,col)
    for i in range(2): z=np.linspace(c.pz[i]-.01,c.pz[i+1]+.01,6);r=[c.cy(max(v-c.pz[0],0)/(c.pz[-1]-c.pz[0])) for v in z];lame(c.t[i],[(v,a+b_+[.24,.10][i]*(1-.8*(k/5))+.02) for k,(v,(a,b_)) in enumerate(zip(z,r))]+[(z[-1],r[-1][0]),(z[0],r[0][0])],.014,raies('#1f9aa0','#5a2a12',S,.085,k=.70))
    for s in(-1,1): c.h.ell((s*.028*c.q,c.y+.045*c.q,c.X(.20)),(.026*c.q,.035*c.q,.045*c.q),'#1f9aa0',hard=True)
def x_tsin(c):
    q,X,y=c.q,c.X,c.y;c.h.tube([(0,y+.05*q,X(.17)),(0,y+.20*q,X(.15)),(0,y+.36*q,X(.16)),(0,y+.47*q,X(.20))],[.046*q,.038*q,.036*q,.040*q],degrade(['#6a1f5a','#d83f9a','#ff8ac4','#d83f9a','#fff0f6'],y+.05*q,y+.50*q,c.S),hard=True,sx=.7)
    lame(c.h,[(X(.30),y-.0*q),(X(.20),y+.13*q),(X(.13),y+.17*q),(X(.02),y+.12*q),(X(-.02),y+.05*q)],.016*q,'#6a1f5a')
def x_oloro(c):
    q,X,y=c.q,c.X,c.y;o=V([0,y+.06*q,X(.08)]);pts=[(X(.28),y+.0*q),(X(.26),y+.13*q),(X(.16),y+.25*q)]
    for i,a in enumerate(np.linspace(1.75,.10,11)): r=(.44 if i%2==0 else .385)*q;pts.append((o[2]+math.cos(a)*r,o[1]+math.sin(a)*r))
    def cf(P):
        d=(P/c.S-o)/q;r=np.hypot(d[:,1],d[:,2]);a=np.arctan2(d[:,1],d[:,2]);k=np.where((np.mod(a*4.6,1)<.5)[:,None],A('#d8283a'),A('#8f1626'));return np.where((r>.375)[:,None],A('#ffcf5a'),np.where((np.abs(r-.27)<.022)[:,None],A('#17181c'),k))
    lame(c.h,pts+[(X(-.03),y+.04*q)],.026*q,cf,th2=.016*q)
    for i,z in enumerate(np.linspace(-.48*c.L,.50,16)): c.b.cap((0,c.top(z)-.02,z),(0,c.top(z)+.045,z+.03),.020,.007,'#17181c',hard=True)
# --------------------------------------------------------------------------------------------- catalogue
bout=lambda z0,col:(lambda Q,h,n:Q[:,2]+.10*n>z0,col)
cou=lambda z0,col,y=1.05:(lambda Q,h,n:(Q[:,2]-.08*n<z0)&(Q[:,1]>y),col)
anneaux=lambda z0,w,col,k=.5:(lambda Q,h,n:(Q[:,2]>z0)&(np.mod(Q[:,2]/w+.2*n,1)<k),col)
ESPECES={
'ceratosaure':(lambda:bip(2.1,'#c9a02c','#f1e2ae','#1d1712','cerato',.56,'tigre',.9,41,na=50,nl=.44,D=1.05,tl=1.12,tr=1.18,tsx=.70,arm=.62,fing=4,claw=.06,lg=(.56,-.12,.20,.15),scars=1,eye='#ff4a1f',gorge='#c8602c',extra=x_cerato),.0465),
'megalosaure':(lambda:bip(2.2,'#7b5638','#dcc49a','#33211a','megalo',.70,'selle',1.1,42,ac='#c08a56',na=30,nl=0.42,B=1.14,D=1.02,arm=1.05,ar=1.3,claw=.12,tl=1.,tr=1.12,lr=1.05,lg=(.54,-.12,.19,.15),scars=2,eye='#ffd23a',tc=(-.02,.12),extra=x_megalo),.0508),
'cryolophosaure':(lambda:bip(1.9,'#86aec6','#f1f6f7','#222c3a','allo',.52,'flammes',.9,43,ac='#4f7690',na=54,nl=.50,B=.90,arm=.92,tl=1.2,lg=(.57,-.13,.225,.16),eye='#ffb52e',extra=x_cryo),.0425),
'carcharodontosaure':(lambda:bip(3.3,'#d9b56c','#f5e8c4','#6e4326','carcha',.80,'selle',1.25,44,ac='#e6c184',na=40,nl=.44,L=1.12,B=1.06,D=1.06,arm=.55,tl=1.10,tr=1.10,lr=1.05,scars=2,eye='#ff7a1a',tc=(-.08,.10),extra=x_carcha),.0742),
'tarbosaure':(lambda:bip(2.9,'#4b4e44','#a79c80','#1d1f1b','rex',.73,'croco',1.2,45,na=42,nl=0.34,B=1.24,D=1.06,arm=.32,fing=2,claw=.07,tl=0.94,lr=1.08,ot=1.1,hbase='#565044',scars=3,eye='#ff3b1f',tr=1.12,L=0.96,tc=(-.10,.0),extra=x_tarbo),.0700),
'albertosaure':(lambda:bip(2.6,'#5d8a7c','#e6ead8','#21382f','rex',.52,'flammes',1.1,46,ac='#8fb8a2',na=56,nl=0.48,B=0.8,D=0.92,arm=.38,fing=2,claw=.07,tl=1.3,lg=(.61,-.16,.285,.175),lr=1.02,cu=1.05,eye='#ffe14d',tc=(-.02,.14),gorge='#d8c25a',extra=x_alberto),.0560),
'gorgosaure':(lambda:bip(2.5,'#a4583a','#ecd5ae','#3a1c14','yuty',.52,'tachete',1.,47,na=50,nl=.42,B=.94,D=.98,arm=.42,fing=2,claw=.07,tl=1.12,lg=(.58,-.14,.235,.165),cu=1.08,scars=1,eye='#d7ff3a',zone=((lambda Q,h,n:Q[:,2]+.45*n+.12*h>1.42,'#3a1c14'),),gorge='#d98a3a',extra=x_gorgo),.0560),
'majungasaure':(lambda:bip(1.75,'#b79566','#eadbb6','#5e241d','majunga',.50,'serpent',1.,48,ac='#e2cb98',na=30,nl=.42,nr=(.170,.140),L=1.42,B=1.2,D=1.0,arm=.24,ar=.55,fing=2,claw=.05,tl=1.4,tr=1.22,lr=1.12,scars=2,eye='#ffee55',tc=(-.10,.06),extra=x_majunga),.0430),
'suchomimus':(lambda:bip(2.5,'#7d8640','#e4dfae','#343d1c','sucho',.82,'croco',1.,49,na=40,nl=.52,L=1.14,B=.96,arm=1.12,claw=.11,feat=('pouce',),tl=1.18,tr=1.06,tsx=.72,eye='#ffc21a',extra=x_sucho),.0530),
'irritator':(lambda:bip(1.7,'#2f9488','#efe9c4','#12423f','spino',.70,'bandes',.8,50,na=48,nl=.52,B=.84,arm=1.08,claw=.12,feat=('pouce',),tl=1.12,lg=(.57,-.13,.215,.155),eye='#ffe14d',extra=x_irrit),.0375),
'deinonychus':(lambda:bip(1.25,'#8c2f24','#e4c7a4','#1c1716','raptor',.50,'plumes',1.,51,ac='#b04a32',na=56,nl=.44,B=.84,L=.92,arm=1.3,claw=.14,feat=('faucille','grandefaucille'),tl=1.22,tr=.86,lg=(.58,-.14,.23,.155),poil=.012,hbase='#5a1e18',eye='#ffe14d',extra=x_deino),.0315),
'troodon':(lambda:bip(.95,'#7a808c','#efece2','#3a3f4a','troo',.50,'plumes',.8,52,ac='#c9c6bc',na=66,nl=.48,B=.76,L=.84,D=.96,arm=1.05,ar=.7,claw=.10,feat=('faucille',),tl=1.05,tr=.72,lg=(.62,-.17,.29,.165),lr=.92,poil=.022,sock='#4a4038',tarse='#4a4038',brow=.0,eye='#ffc21a',extra=x_troo),.0255),
'oviraptor':(lambda:bip(1.05,'#2aa39a','#f1e6c0','#123f5e','ovi',.40,'plumes',1.,53,ac='#57c4ae',na=68,nl=.62,B=.88,L=.82,D=1.04,arm=1.15,claw=.13,tl=.66,tr=.9,lg=(.60,-.15,.26,.16),poil=.018,bec=(.60,'#3a3230'),hbase='#2f86a0',sock='#d8963a',tarse='#d8963a',brow=.0,eye='#ffefa0',extra=x_ovi),.0275),
'gigantoraptor':(lambda:bip(2.9,'#2b2e38','#5a5e6a','#14151a','ovi',.30,'plumes',1.2,54,ac='#454a5a',na=72,nl=.86,nr=(.140,.072),B=.90,L=.90,D=1.05,rise=.10,arm=1.2,claw=.14,tl=.66,tr=.95,lg=(.60,-.16,.27,.17),lr=.96,cu=1.1,poil=.018,bec=(.58,'#d9c48a'),hbase='#3f8fb8',ncol=None,zone=(cou(-.86,'#3f8fb8',1.34),),sock='#8b8578',tarse='#8b8578',brow=.6,eye='#ff7a1a',extra=x_giganto),.0625),
'gallimimus':(lambda:bip(1.9,'#cfae74','#f5e9cc','#6e4526','orni',.32,'dos',1.,55,na=66,nl=.86,nr=(.105,.055),B=.78,L=.90,arm=1.35,ar=.72,claw=.09,tl=1.12,tr=.86,lg=(.63,-.17,.31,.175),lr=.90,cu=1.15,bec=(.62,'#54463a'),sock='#a8855a',brow=.0,eye='#ff9a3c',zone=((lambda Q,h,n:(h>.10)&(h<.75)&(np.sin(Q[:,2]*26+n*3)>.45)&(Q[:,2]>-.5),'#8f5f34'),),extra=x_galli),.0440),
'struthiomimus':(lambda:bip(1.6,'#1a1b20','#33353e','#0c0c0f','orni',.33,'plumes',1.,56,ac='#33353e',na=76,nl=.86,nr=(.095,.050),B=.92,L=.80,D=1.06,rise=.05,arm=1.2,ar=.65,claw=.09,tl=0.42,tr=0.8,lg=(.62,-.17,.31,.175),lr=.86,cu=1.15,poil=.024,bec=(.62,'#c98a4a'),hbase='#e8a08e',zone=(cou(-.72,'#e8a08e',1.36),),sock='#e8a08e',tarse='#e8a08e',brow=.0,eye='#ffe9a0',tc=(.0,.16),extra=x_struthio),.0395),
'coelophysis':(lambda:bip(.85,'#d9772e','#f7e6bd','#5a2416','coelo',.50,'lignes',1.,57,ac='#f2b25c',na=52,nl=.72,nr=(.095,.062),B=.64,L=1.04,arm=.95,ar=.62,claw=.09,tl=1.42,tr=.86,lg=(.59,-.15,.25,.165),lr=1.,eye='#e8ff5a',gorge='#2f7f8c',extra=x_coelo),.0235),
'microraptor':(lambda:bip(.48,'#1b2745','#4f6f9a','#0e1428','raptor',.50,'plumes',1.,58,ac='#1f5f8a',na=60,nl=.42,B=.82,L=.86,arm=1.45,ar=.75,claw=.10,feat=('faucille',),tl=1.25,tr=.62,lg=(.59,-.15,.25,.16),poil=.018,sock='#2b2f3c',tarse='#1b2745',hbase='#1f3f66',brow=.8,eye='#ff9a2e',extra=x_micro),.0155),
'archaeopteryx':(lambda:bip(.50,'#a8763a','#f3e4bc','#3b2a1c','raptor',.46,'plumes',.9,59,ac='#d9a552',na=66,nl=.48,B=.80,L=.80,arm=1.40,ar=.72,claw=.10,tl=.98,tr=.62,lg=(.60,-.15,.27,.16),lr=.88,poil=.016,sock='#d9a03a',tarse='#d9a03a',hbase='#2f7f74',brow=.0,eye='#ffefa0',extra=x_archeo),.0155),
'yutyrannus':(lambda:bip(2.6,'#edf1f3','#fdfdfd','#cdd8df','yuty',.58,'plumes',1.6,60,ac='#ffffff',na=46,nl=.42,B=1.12,D=1.04,arm=.80,claw=.12,tl=1.02,tr=1.3,lr=1.08,ot=1.15,poil=0.022,sock='#5d6b76',tarse='#8f9ca6',hbase='#8fa8b8',scars=1,eye='#4fd8ff',zone=((lambda Q,h,n:(h>.52+.5*np.sin(Q[:,2]*9+n*3)*.5)&(Q[:,2]>-.75),'#8ea2b2'),),tc=(-.02,.10),extra=x_yuty),.0672),
'monolophosaure':(lambda:bip(1.7,'#3f5fa8','#e9e3c4','#16224a','allo',.54,'perles',1.,61,ac='#a9c6ee',na=48,nl=.44,B=.90,arm=.86,tl=1.12,lg=(.57,-.13,.22,.16),eye='#ff5a2a',gorge='#d9a03a',extra=x_mono),.0375),
'concavenator':(lambda:bip(2.0,'#c0705a','#f1dcc0','#4a2430','allo',.54,'bandes',1.,62,na=44,nl=.42,B=.96,arm=.92,tl=1.14,tr=1.08,lg=(.57,-.13,.215,.155),eye='#c9ff5a',gorge='#2f7f9c',extra=x_conca),.0430),
'masiakasaure':(lambda:bip(.95,'#8a3f74','#f2d6c0','#3a1636','masia',.50,'tachete',.8,63,na=52,nl=.60,nr=(.105,.074),B=.74,L=1.,arm=.62,ar=.62,fing=4,claw=.05,tl=1.32,tr=.92,lg=(.59,-.15,.245,.165),eye='#ffd23a',ac='#f0c53a',zone=((lambda Q,h,n:(h>-.2)&(noise3(Q,.05,77)>.80),'#f0c53a'),),gorge='#e0b43a',extra=x_masia),.0250),
'deinocheirus':(lambda:bip(2.9,'#a98f5e','#e9dcb8','#5a4128','canard',.60,'plumes',1.5,64,ac='#a08a5c',na=58,nl=.80,nr=(.165,.085),L=1.04,B=1.14,D=1.04,vent=.08,rise=.03,arm=1.60,ar=1.1,claw=.17,tl=.94,tr=1.10,lr=1.12,ot=.95,poil=0.016,dos=[(-.85,0),(-.55,.03),(-.25,.20),(.05,.46),(.28,.44),(.50,.20),(.75,.05),(1.1,0)],bec=(.66,'#c9a45a'),hbase='#3f86a8',zone=(cou(-1.02,'#3f86a8',1.55),(lambda Q,h,n:(Q[:,1]>1.36+.10*n)&(np.abs(Q[:,2]-.1)<.62)&(np.sin(Q[:,2]*24+n*2)>-.15),'#4a2f1c'),(lambda Q,h,n:(Q[:,1]>1.36+.10*n)&(np.abs(Q[:,2]-.1)<.62)&(np.sin(Q[:,2]*24+n*2)<-.45),'#e9b75a')),sock='#5a4a38',tarse='#5a4a38',brow=.8,eye='#ffdc4a',extra=x_cheirus),.0770),
'stygimoloch':(lambda:bip(1.35,'#5c7a3e','#e6e2b4','#26351c','pachy',.44,'marbre',.9,65,ac='#8fa858',na=60,nl=.46,B=.94,arm=.80,ar=.7,fing=4,claw=.05,tl=1.05,tr=1.,lg=(.57,-.13,.22,.155),bec=(.86,'#2f2a22'),eye='#ffe14d',gorge='#d8803a',extra=x_stygi),.0315),
'dracorex':(lambda:bip(1.4,'#4a4654','#d8cdbb','#211d2a','drac',.52,'marbre',1.1,66,ac='#8f2f2a',na=56,nl=.46,B=.88,arm=.84,ar=.7,fing=4,claw=.05,tl=1.08,tr=.95,lg=(.58,-.14,.225,.155),bec=(.88,'#1d1a1c'),hbase='#a63a30',brow=1.2,eye='#7dff6a',gorge='#8f2f2a',extra=x_draco),.0325),
'acrocanthosaure':(lambda:bip(3.2,'#36563f','#c9c79a','#141d16','carcha',.66,'marbre',1.3,67,ac='#56794f',na=42,nl=.44,L=1.06,B=1.08,D=1.04,arm=.72,claw=.13,tl=1.08,tr=1.10,lr=1.08,scars=1,eye='#ffb000',gorge='#a8501f',extra=x_acro),.0720),
'guanlong':(lambda:bip(1.15,'#e0bd72','#fbf2d8','#6e4c22','allo',.52,'plumes',1.,68,ac='#f3dca4',na=58,nl=.48,B=.80,L=.94,arm=1.18,ar=.72,claw=.12,tl=1.28,tr=.80,lg=(.59,-.15,.245,.16),poil=.016,hbase='#b98a44',sock='#5c4020',eye='#4fe0ff',extra=x_guan),.0295),
'mononykus':(lambda:bip(.62,'#ecd9d6','#ffffff','#a87886','orni',.40,'plumes',.8,69,ac='#ffffff',na=74,nl=.66,nr=(.100,.062),B=.80,L=.74,D=1.04,arm=.55,ar=.75,fing=1,claw=.02,tl=1.05,tr=.62,lg=(.64,-.18,.33,.175),lr=.80,poil=.024,bec=(.80,'#5a4048'),sock='#7a4a58',tarse='#7a4a58',brow=.0,eye='#ff7ab0',extra=x_monony),.0190),
'dryosaure':(lambda:bip(.95,'#8fb04a','#f4f2c8','#3f5a24','dryo',.36,'lignes',1.1,70,ac='#d2dd84',na=60,nl=.52,B=.84,L=.92,D=1.04,arm=.80,ar=.66,fing=4,claw=.04,tl=1.28,tr=1.,lg=(.60,-.15,.27,.165),bec=(.74,'#4a4030'),brow=.5,eye='#ffb52e',extra=x_dryo),.0245),
'austroraptor':(lambda:bip(1.9,'#dfe6ea','#ffffff','#3f6fa8','sucho',.62,'plumes',1.2,71,ac='#b9cbd8',na=58,nl=.66,nr=(.125,.075),B=.80,L=1.,arm=.62,ar=.7,claw=.12,feat=('faucille','grandefaucille'),tl=1.20,tr=.86,lg=(.60,-.15,.26,.165),poil=.016,hbase='#6f8fb0',sock='#2c3340',tarse='#d9a03a',eye='#ffd23a',extra=x_austro),.0440),
'sinosauropteryx':(lambda:bip(.42,'#cf6a2c','#fbeed2','#7a2f14','coelo',.50,'plumes',1.,72,ac='#e58f4a',na=56,nl=.46,B=.80,L=.94,arm=.62,ar=.66,claw=.10,tl=1.50,tr=.95,lg=(.58,-.14,.24,.16),poil=.022,zone=(anneaux(.55,.20,'#fbeed2',.46),),sock='#7a4a2a',eye='#ffe14d',extra=x_sino),.0135),
'yi':(lambda:bip(.40,'#6a5650','#d9c8b2','#33262a','troo',.52,'plumes',.9,81,ac='#a89080',na=62,nl=.46,B=.84,L=.82,arm=1.75,ar=.75,claw=.08,aw=(-.10,.16,-.20,-.10),tl=.62,tr=.60,lg=(.59,-.15,.26,.16),poil=.020,hbase='#c9b6a0',sock='#3a2a2a',eye='#ffb52e',brow=.0,extra=x_yi),.0125),
'halszkaraptor':(lambda:bip(.45,'#7a5238','#e9e2d2','#3f2a20','sucho',.46,'plumes',1.,82,ac='#a8805a',na=82,nl=1.12,nr=(.105,.052),B=1.02,L=.86,D=1.,rise=.04,arm=.85,ar=.75,claw=.05,tl=.72,tr=.72,lg=(.56,-.13,.22,.155),poil=.014,hbase='#1f7a55',zone=(cou(-.60,'#1f7a55',1.42),),sock='#e08a2c',tarse='#e08a2c',brow=.0,eye='#ffe14d',extra=x_halszka),.0140),
'heterodontosaure':(lambda:bip(.48,'#9a5f33','#efd9a8','#3a2216','dryo',.44,'tachete',.8,83,ac='#c98a4a',na=54,nl=.40,B=.92,L=.94,arm=1.,ar=.75,claw=.08,tl=1.20,tr=.90,lg=(.58,-.14,.24,.16),bec=(.84,'#2a211c'),hbase='#3f8f9c',brow=1.1,eye='#ff5a2a',extra=x_hetero),.0140),
'leaellynasaure':(lambda:bip(.55,'#a9d6cf','#ffffff','#4f8f8c','dryo',.40,'plumes',1.,84,ac='#dff2ee',na=62,nl=.42,B=.90,L=.86,D=1.05,arm=.70,ar=.66,fing=4,claw=.03,tl=2.10,tr=.85,tc=(.26,-.02),lg=(.59,-.15,.25,.16),poil=.022,bec=(.78,'#3a4a4c'),sock='#3a5a5c',brow=.0,eye='#5a3a1a',extra=x_leael),.0165),
'caudipteryx':(lambda:bip(.75,'#a8763a','#f0e2c0','#4a2c18','ovi',.34,'plumes',.8,85,ac='#d9b06a',na=74,nl=.68,nr=(.100,.060),B=.86,L=.80,D=1.04,arm=.80,ar=.7,claw=.06,tl=.50,tr=.85,tc=(-.0,.10),lg=(.61,-.16,.29,.165),lr=.90,poil=.016,bec=(.66,'#d9a03a'),hbase='#1f5fa8',zone=(cou(-.70,'#1f5fa8',1.30),),sock='#d9803a',tarse='#d9803a',brow=.0,eye='#fff0b0',extra=x_caudi),.0205),
'maiasaure':(lambda:hadro(2.3,'#8a83b5','#efe8d6','#463f73','tachete',1.2,86,ac='#b3acd6',L=1.06,B=1.12,haut=1.06,nl=.92,ny=-.05,hs=1.14,bw=1.15,av=1.1,cret=x_maia,poly=False,masque='#a59fcb',eye='#ffb52e'),.0490),
'iguanodon':(lambda:hadro(2.4,'#8a9158','#e2dbb0','#4c5a34','girafe',1.7,73,ac='#c2c07c',L=1.02,B=1.10,haut=1.05,nl=1.08,ny=.02,hs=1.12,bw=.80,bl=1.12,becc='#38312a',tl=1.05,tr=1.12,av=1.30,avh=1.04,cret=x_iguano,poly=False,eye='#ffb52e'),.0530),
'corythosaure':(lambda:hadro(2.2,'#4a7f96','#eadfc0','#23405a','bandes',.9,74,nl=1.12,hs=1.10,cret=x_cory,eye='#ffe14d',masque='#5f97ab'),.0470),
'lambeosaure':(lambda:hadro(2.4,'#c9787a','#f6e4d2','#6e2f3f','selle',1.,75,ac='#eab0a4',nl=1.0,hs=1.08,B=1.04,tr=1.1,cret=x_lambeo,eye='#c9ff5a'),.0520),
'edmontosaure':(lambda:hadro(2.7,'#8f7a5c','#e6d8b4','#4a3528','serpent',1.5,76,ac='#b39a72',L=1.12,B=1.08,haut=1.04,nl=1.,ny=-.10,hs=1.16,bw=1.35,bl=1.25,becc='#2c2622',tl=1.15,av=1.1,cret=x_edmon,poly=False,eye='#ff9a3c'),.0590),
'ouranosaure':(lambda:hadro(2.2,'#dc9440','#f8e6bc','#7a3d1a','tigre',1.2,77,B=.98,nl=1.10,ny=.02,hs=1.04,bw=1.05,bl=1.15,av=1.05,avh=1.02,cret=x_ourano,poly=False,eye='#5fe0ff'),.0480),
'tsintaosaure':(lambda:hadro(2.3,'#3f8f62','#eef0cc','#1a4a34','flammes',.9,78,ac='#8fcf96',nl=1.14,hs=1.04,B=.94,tl=1.08,cret=x_tsin,eye='#ffd23a'),.0490),
'olorotitan':(lambda:hadro(2.6,'#e4e1d4','#faf8f0','#23242a','pie',1.5,79,nl=1.34,ny=.06,hs=1.0,B=.98,tl=1.1,becc='#d8963a',cret=x_oloro,poly=False,eye='#ff5a2a'),.0550),
}
FINES={}
for _k,(_fab,_vs) in ESPECES.items(): _vs*=_cr.GROS;VOX[0]=_vs;FIN[0]=FINES.get(_k,.72);_cr.CREA[_k]=(_fab(),_vs)
