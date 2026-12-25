"""Creatures voxel : anatomie par espece. Unites normalisees par S (hauteur de hanche, demi-envergure ou longueur)."""
from vox import *
T='#efe6cf';T2='#cfc09a';CLAW='#2a2521';GUM='#8c2f39';MOUTH='#5e1a24';BLACK='#0a0805'
A=lambda c:np.array(hexc(c) if isinstance(c,str) else c,float)
def mix(a,b,t): return A(a)*(1-t)+A(b)*t
class SP(Part):
    """Part a l'echelle S"""
    def __init__(s,name,pivot,parent,S): super().__init__(name,np.array(pivot,float)*S,parent);s.S=S
    def cap(s,a,b,ra,rb,col,code=0,sx=1,hard=False): return super().cap(np.array(a)*s.S,np.array(b)*s.S,ra*s.S,rb*s.S,col,code,sx,hard)
    def ell(s,c,r,col,code=0,rough=0,hard=False): return super().ell(np.array(c)*s.S,np.array(r)*s.S,col,code,rough,hard)
    def box(s,c,h,col,code=0,hard=True): return super().box(np.array(c)*s.S,np.array(h)*s.S,col,code,hard)
    def loft(s,st,col,code=0,p=2.2,hard=False,mode='add',grow=0.,sm=.05,cx=0.): return super().loft(np.array(st,float)*s.S,col,code,p,hard,mode,grow*s.S,sm,cx*s.S)
    def tube(s,pts,r,col,code=0,sx=1.,hard=False,n=6,mode='add'): return super().tube(np.array(pts,float)*s.S,np.array(r,float)*s.S,col,code,sx,hard,n,mode)
    def poly(s,o,u,v,pts,th,col,code=0,hard=True,mode='add',th2=None): return super().poly(np.array(o,float)*s.S,u,v,np.array(pts,float)*s.S,th*s.S,col,code,hard,mode,None if th2 is None else th2*s.S)
    def dab(s,c,r,col,code=0):
        """recolore la surface dans un ellipsoide"""
        c=np.array(c,float)*s.S;r=np.array(r,float)*s.S
        return s.fn(c-r,c+r,lambda G:((np.linalg.norm((G-c)/r,axis=-1)-1)*r.min(),G[...,1]),col,code,False,'paint')
    def scar(s,a,b,w,col='#d8b7a0'):
        return Part.tube(s,[np.array(a)*s.S,(np.array(a)+b)/2*s.S+np.array([0,.3*w*s.S,0]),np.array(b)*s.S],[w*.4*s.S,w*s.S,w*.4*s.S],col,mode='paint')
def rig(S,k=0.):
    P=[]
    def new(n,pv,par=None): p=SP(n,pv,par,S);p.k=k*S;P.append(p);return p
    return P,new
def hide(base,belly,dark,S,pat='stripes',seed=1,ps=1.,lo=-.38,accent=None,fine=1.):
    """peau : ventre clair, dos fonce, motif, grain quantifie (peu de teintes = maillage leger)"""
    b,w,k=A(base),A(belly),A(dark);ac=A(accent) if accent else k
    def f(P,h):
        Q=P/S;n=noise3(Q,.12*ps,seed);n2=noise3(Q,.030*fine,seed+3);n3=noise3(Q,.055*fine,seed+9);x,z=np.abs(Q[:,0]),Q[:,2]
        c=np.repeat(b[None],len(P),0);hh=h+(n2-.5)*.5
        c[hh>.62]=b*.80
        if pat=='stripes': m=np.sin(z*23/ps+n*6+x*4)>.30+.55*np.clip(-h+.2,0,1);e=np.sin(z*23/ps+n*6+x*4)>.05+.55*np.clip(-h+.2,0,1)
        elif pat=='bands': m=np.sin(z*12/ps+n*1.8)>.35-.3*h;e=np.sin(z*12/ps+n*1.8)>.1-.3*h
        elif pat=='spots': m=noise3(Q,.075*ps,seed+1)>.64;e=noise3(Q,.075*ps,seed+1)>.55
        elif pat=='rosettes': q=noise3(Q,.10*ps,seed+1);m=(q>.58)&(q<.68);e=q>=.68
        elif pat=='mottle': m=n>.60;e=n>.5
        elif pat=='back': m=hh>.35;e=hh>.12
        else: m=np.zeros(len(P),bool);e=m
        up=h>lo+.12
        c[e&up]=(b*.62+(ac if pat in('rosettes',) else k)*.38);c[m&up]=k
        c[(hh<lo+.16)&(h<.3)]=(b+w)*.5;c[hh<lo]=w
        g=np.select([n2>.66,n2<.34],[1.09,.90],1.);g=np.where(n3>.80,g*.88,g)      # grain + ecailles sombres
        return np.clip(c*g[:,None],0,1)
    f.aux=1;return f
def tone(col,S=1.,var=.10,seed=1,sc=.03):
    """matiere unie a grain leger"""
    b=A(col)
    def f(P,h=None):
        n=noise3(P/S,sc,seed);return np.clip(b*np.select([n>.62,n<.38],[1+var,1-var],1.)[:,None],0,1)
    return f
def ramp(cols,axis_h=True):
    """bandes de couleur selon h (0..1)"""
    C=np.stack([A(c) for c in cols])
    def f(P,h): return C[np.clip((h*len(C)).astype(int),0,len(C)-1)]
    f.aux=1;return f
# --------------------------------------------------------------------------------------------- tete de theropode
# lignes (t, haut, bas, demi-largeur) en fraction de la longueur du crane ; origine = occiput
HEADS={
'rex':dict(up=[(-.10,.08,-.10,.10),(0,.19,-.14,.185),(.14,.245,-.12,.225),(.26,.25,-.085,.215),(.38,.225,-.055,.155),(.6,.20,-.05,.125),(.82,.175,-.05,.112),(.94,.12,-.045,.092),(1,.04,-.03,.05)],
 lo=[(.0,-.05,-.17,.13),(.16,-.08,-.245,.185),(.4,-.055,-.20,.14),(.7,-.05,-.17,.108),(.9,-.05,-.155,.088),(.97,-.06,-.11,.05)],eye=(.27,.135),teeth=(9,.090,.021),es=.028),
'giga':dict(up=[(-.10,.07,-.10,.08),(0,.16,-.13,.14),(.15,.215,-.11,.165),(.28,.235,-.075,.155),(.42,.20,-.05,.12),(.65,.165,-.045,.10),(.85,.145,-.045,.09),(.95,.10,-.04,.075),(1,.03,-.03,.04)],
 lo=[(.0,-.05,-.16,.10),(.16,-.08,-.22,.14),(.4,-.05,-.17,.11),(.7,-.045,-.15,.09),(.9,-.045,-.16,.08),(.96,-.06,-.12,.05)],eye=(.27,.125),teeth=(11,.075,.017),es=.026),
'carno':dict(up=[(-.12,.10,-.14,.12),(0,.27,-.19,.20),(.16,.36,-.17,.245),(.34,.345,-.11,.205),(.55,.31,-.07,.155),(.78,.26,-.06,.14),(.93,.18,-.055,.115),(1,.06,-.04,.06)],
 lo=[(.0,-.07,-.20,.14),(.18,-.12,-.265,.19),(.45,-.07,-.20,.135),(.75,-.06,-.165,.11),(.93,-.06,-.14,.08)],eye=(.31,.185),teeth=(10,.065,.017),es=.034),
'allo':dict(up=[(-.10,.07,-.10,.08),(0,.165,-.13,.135),(.16,.21,-.11,.155),(.32,.235,-.07,.135),(.48,.18,-.05,.105),(.7,.135,-.045,.085),(.88,.115,-.045,.075),(1,.03,-.025,.04)],
 lo=[(.0,-.05,-.15,.10),(.16,-.08,-.20,.135),(.42,-.05,-.15,.10),(.7,-.045,-.125,.078),(.93,-.045,-.11,.055)],eye=(.30,.13),teeth=(10,.07,.016),es=.034),
'spino':dict(up=[(-.07,.05,-.07,.06),(0,.105,-.09,.09),(.13,.135,-.085,.105),(.26,.135,-.055,.085),(.42,.09,-.035,.058),(.62,.066,-.025,.045),(.77,.058,-.012,.040),(.88,.066,-.045,.058),(.96,.05,-.055,.055),(1,.015,-.04,.03)],
 lo=[(.0,-.04,-.115,.075),(.12,-.065,-.15,.10),(.35,-.035,-.105,.065),(.65,-.025,-.085,.045),(.80,-.025,-.095,.055),(.90,-.05,-.10,.058),(.96,-.06,-.085,.035)],eye=(.205,.095),teeth=(16,.05,.011),es=.025),
'raptor':dict(up=[(-.08,.07,-.09,.08),(0,.16,-.12,.13),(.16,.185,-.10,.15),(.30,.165,-.065,.12),(.48,.115,-.045,.085),(.7,.10,-.04,.068),(.88,.105,-.04,.062),(1,.035,-.02,.035)],
 lo=[(.0,-.05,-.14,.095),(.16,-.075,-.175,.125),(.42,-.045,-.125,.085),(.75,-.04,-.105,.06),(.94,-.04,-.085,.04)],eye=(.24,.085),teeth=(10,.05,.013),es=.044),
'pachy':dict(up=[(-.12,.10,-.13,.12),(0,.22,-.17,.195),(.2,.25,-.15,.215),(.42,.19,-.09,.165),(.65,.13,-.06,.115),(.88,.09,-.05,.085),(1,.02,-.04,.045)],
 lo=[(.0,-.07,-.17,.12),(.2,-.11,-.22,.165),(.5,-.075,-.17,.12),(.8,-.055,-.13,.08),(.95,-.055,-.10,.05)],eye=(.32,.055),teeth=(6,.03,.012),es=.052),
'theri':dict(up=[(-.10,.07,-.10,.09),(0,.16,-.14,.135),(.2,.18,-.13,.15),(.42,.14,-.08,.115),(.68,.09,-.05,.08),(.88,.05,-.045,.06),(1,0,-.06,.03)],
 lo=[(.0,-.06,-.15,.10),(.2,-.10,-.19,.12),(.5,-.065,-.14,.09),(.8,-.05,-.105,.06),(.95,-.05,-.09,.035)],eye=(.27,.06),teeth=(0,0,0),es=.050),
}
HEADS['compy']=dict(HEADS['raptor'],es=.080,teeth=(7,.05,.013))
FINTETE=.72 # voxels plus fins pour la tete et la machoire
def theropod(H,base,belly,dark,pat='stripes',eye='#ffcc22',kind='rex',hl=.60,neck=1.,arm=1.,bulk=1.,tail=1.,feat=(),seed=1,horn='#d9cba8',crestc='#c0392b',ps=1.,legr=1.,fing=3,chest=1.,scars=0,long=1.,sock=None):
    S=H;P,new=rig(S,.05);B=bulk;Z=long
    sk=lambda **k:hide(base,belly,dark,S,pat,seed,ps,**k)
    c=sk();leg=hide(base,mix(base,belly,.25),dark,S,pat,seed,ps,lo=-2.);sock=sock or mix(base,dark,.75)
    feath='feathers' in feat
    # tronc : bassin, taille creusee, cage thoracique profonde, epaules
    b=new('body',(0,1,.05))
    st=[(.46,1.03,.09,.09,.10),(.32,1.03,.15*B,.16*B,.15*B),(.12,1.03,.195*B,.20*B,.19*B),(-.10*Z,1.02,.178*B,.195*B,.185*B),(-.36*Z,1.02,.215*B*chest,.205*B,.27*B*chest),(-.56*Z,1.05,.20*B*chest,.19*B,.245*B*chest),(-.72*Z,1.10,.145*B,.15*B,.17*B),(-.84*Z,1.15,.09*B,.10*B,.11*B)]
    b.loft(st,c,p=2.25)
    b.ell((0,.80,.16),(.07*B,.10,.10),c);z0=-.68*Z
    for s in(-1,1): b.ell((s*.155*B*chest,1.0,-.60*Z),(.075*B,.12*B,.12),c).ell((s*.12*B,1.08,.10),(.10*B,.14*B,.20),c)
    # cou en S
    ny,nz=1.14+.34*neck,z0-.02-.25*neck
    N=[(0,1.10,z0+.08),(0,1.14+.10*neck,z0-.10-.05*neck),(0,ny-.10*neck,nz+.055),(0,ny+.01,nz-.02)]
    hw=hl/.6
    n=new('neck',(0,1.12,z0+.02),'body');n.tube(N,[.165*B,.145*B*max(.75,hw**.5),.115*B*hw**.5,.10*B*hw**.5],c,sx=.88)
    # tete
    hd=HEADS[kind];f=hl;h=new('head',(0,ny,nz),'neck');X=lambda t:nz+.02*f-t*f;y0=ny+.01
    U=[(X(t),y0+(a+d)/2*f,w*f,(a-d)/2*f,(a-d)/2*f) for t,a,d,w in hd['up']];wu=lambda t:np.interp(t,[q[0] for q in hd['up']],[q[3] for q in hd['up']])*f
    yb=lambda t:y0+np.interp(t,[q[0] for q in hd['up']],[q[2] for q in hd['up']])*f;yt=lambda t:y0+np.interp(t,[q[0] for q in hd['up']],[q[1] for q in hd['up']])*f
    hc=hide(base,mix(base,belly,.6),dark,S*.62,pat,seed+1,ps*.9,lo=-.62)
    h.k=.03*S;h.loft(U,hc,p=2.7,sm=.03)
    h.loft([(X(t),yb(t)+.012*f,wu(t)*.72,.022*f,.03*f) for t in(.30,.45,.6,.75,.9)],MOUTH,p=3,mode='paint')
    et,ey=hd['eye'];es=hd['es']*f;ex=wu(et);eyy=y0+ey*f;ez=X(et)
    for s in(-1,1):
        h.ell((s*ex*.70,yb(.13)+.05*f,X(.12)),(.35*ex,.11*f,.12*f),hc)            # masseter
        h.dab((s*ex,eyy,ez),(ex*.5,es*2.3,es*2.7),mix(dark,'#000000',.45))         # orbite sombre
        h.dab((s*ex*.8,(yb(.5)+yt(.5))/2+.01*f,X(.52)),(ex*.6,.035*f,.09*f),mix(base,dark,.6)) # fenetre du crane
        h.cap((s*ex*.80,eyy+es*2.5,X(et-.10)),(s*ex*.84,eyy+es*1.35,X(et+.15)),es*1.15,es*.75,mix(dark,base,.25),hard=True) # arcade froncee
        h.box((s*ex*.95,eyy,ez),(es*.70,es,es*1.45),eye,1);h.box((s*ex*1.02,eyy,ez-es*.75),(es*.72,es*1.02,es*.36),BLACK)
        h.box((s*wu(.93)*.70,yt(.93)-.040*f,X(.935)),(wu(.93)*.28,.013*f,.020*f),BLACK)                                     # narine
    nt,tl,tr=hd['teeth'];h.fin=FINTETE
    if nt: h.rang=(lambda z:wu((nz+.02*f-z)/f)*.97,lambda z:yb((nz+.02*f-z)/f),X(.96 if kind!='carno' else .90),X(.31),tl*f,-1,nt*1.7,(1,2,6))
    # reliefs
    if 'boss' in feat:
        for i in range(5): h.ell((0,yt(.45+.1*i)+.004*f,X(.45+.1*i)),(.035*f,.022*f,.028*f),dark,hard=True)
    if 'horns' in feat:
        for s in(-1,1): h.tube([(s*wu(.2)*.6,yt(.2)-.03*f,X(.22)),(s*wu(.2)*1.05,yt(.2)+.12*f,X(.24)),(s*wu(.2)*1.45,yt(.2)+.27*f,X(.30))],[.075*f,.055*f,.015*f],ramp([horn,horn,mix(horn,'#3a2a1c',.6)]) if 0 else horn,hard=True)
    if 'lacri' in feat:
        for s in(-1,1): h.ell((s*wu(.33)*.55,yt(.33)+.02*f,X(.34)),(.028*f,.075*f,.10*f),crestc,hard=True)
    if 'ridge' in feat: h.ell((0,yt(.42),X(.42)),(.02*f,.06*f,.18*f),crestc,hard=True)
    if 'crests' in feat:
        for s in(-1,1): h.poly((s*.055*f,yt(.4)-.05*f,0),(0,0,-1),(s*.22,1,0),[(-X(-.05),.06*f),(-X(.05),.26*f),(-X(.25),.36*f),(-X(.5),.33*f),(-X(.7),.16*f),(-X(.8),0),(-X(.1),0)],.014*f,ramp([dark,crestc,crestc,crestc,'#ffd257']))
    if 'dome' in feat:
        h.ell((0,yt(.2)-.03*f,X(.18)),(.19*f,.20*f,.24*f),tone(horn,S,.08,seed),hard=True)
        for i in range(9):
            a=(i-4)*.40;h.cap((math.sin(a)*.20*f,yt(.1)-.10*f,X(.12)+math.cos(a)*.17*f),(math.sin(a)*.27*f,yt(.1)-.07*f,X(.10)+math.cos(a)*.25*f),.030*f,.010*f,'#e9dcc0' if i%2 else dark,hard=True)
        for s in(-1,1):
            for t in(.62,.72,.8): h.cap((s*wu(t)*.7,yt(t)-.01*f,X(t)),(s*wu(t)*.9,yt(t)+.05*f,X(t)),.02*f,.008*f,'#e9dcc0',hard=True)
    if 'frill' in feat:
        n.k=.02*S
        for s in(-1,1):
            pts=[(0,-.22*f)]+[(math.sin(a)*(.52-.05*(i%2))*f,math.cos(a)*(.52-.05*(i%2))*f) for i,a in enumerate(np.linspace(.12,2.35,14))]
            n.poly((s*.02*f,ny-.02*f,nz+.05*f),(s,0,.32),(0,1,.10),pts,.012*f,frillcol(crestc,'#f7b733','#2b1c50',f*S,(s*.02*f*S,(ny-.02*f)*S,(nz+.05*f)*S)))
    if 'beak' in feat:
        h.loft([(X(t),y0+(np.interp(t,[.6,1],[.115,-.0])-.055)*f/1,wu(t)*1.05+.006,.055*f*(1.25-t*.5),.035*f) for t in(.72,.84,.95,1.01)],'#3c3128',hard=True)
    # machoire
    j=new('jaw',(0,yb(.06)-.02*f,X(.05)),'head');jl=hd['lo'];JW=lambda t:np.interp(t,[q[0] for q in jl],[q[3] for q in jl])*f;JT=lambda t:y0+np.interp(t,[q[0] for q in jl],[q[1] for q in jl])*f
    jc=hide(mix(base,belly,.45),belly,mix(dark,base,.3),S*.62,pat if pat!='stripes' else 'mottle',seed+2,ps,lo=-.1)
    j.loft([(X(t),y0+(a+d)/2*f,w*f*.93,(a-d)/2*f,(a-d)/2*f) for t,a,d,w in jl],jc,p=2.6,sm=.03)
    j.loft([(X(t),JT(t)-.008*f,JW(t)*.70,.02*f,.022*f) for t in(.14,.3,.5,.7,.86)],MOUTH,p=3,mode='paint')
    j.loft([(X(t),JT(t)+.006*f,JW(t)*.42*w,.018*f,.02*f) for t,w in((.16,1),(.4,1.05),(.62,.95),(.76,.4))],GUM,p=2,hard=True)
    j.fin=FINTETE
    if nt: j.rang=(lambda z:JW((nz+.02*f-z)/f)*.82,lambda z:JT((nz+.02*f-z)/f),X(.90),X(.34),tl*f*.62,1,nt*1.4,())
    if 'wattle' in feat: j.ell((0,JT(.3)-.20*f,X(.25)),(.025*f,.09*f,.16*f),crestc,hard=True)
    # cicatrices
    for i in range(scars):
        s=1 if i%2 else -1;h.scar((s*ex*.9,yt(.5+.1*i)-.03*f,X(.42+.12*i)),(s*ex*.9,yb(.5)+.03*f,X(.55+.10*i)),.013*f)
        b.scar((s*.2*B,1.12-.05*i,-.30-.12*i),(s*.22*B,.92,-.42-.12*i),.012);b.scar((s*.2*B,1.12-.05*i,-.25-.12*i),(s*.22*B,.95,-.36-.12*i),.012)
    # queue en 4 segments
    TL=1.62*tail;pz=[.36,.36+.24*TL,.36+.50*TL,.36+.76*TL,.36+TL];tz=lambda z:(z-.36)/TL
    rr=lambda u:max(1-u,0)**1.15*.172*B+.012;cy=lambda u:1.03-.05*math.sin(min(u,1)*2.6)+.03*u
    for i in range(4):
        t=new('tail%d'%(i+1),(0,cy(tz(pz[i])),pz[i]),'body' if i==0 else 'tail%d'%i);q=[]
        for z in np.linspace(pz[i]-(.09 if i==0 else .035),pz[i+1],6): u=max(tz(z),0);q.append((z,cy(u),rr(u)*.86,rr(u)*1.04,rr(u)*1.04))
        t.loft(q,c)
        if i: r=rr(tz(pz[i]));t.ell((0,cy(tz(pz[i])),pz[i]),(r*.86,r,r),c)
        if 'spines' in feat or 'bristle' in feat:
            for z in np.arange(pz[i],pz[i+1]-.02,.055): u=tz(z);t.cap((0,cy(u)+rr(u)*.8,z),(0,cy(u)+rr(u)+.05*(1.1-u),z+.035),.016,.006,crestc if 'bristle' in feat else dark,hard=True)
        if 'plates' in feat:
            for z in np.arange(pz[i]+.03,pz[i+1]-.02,.085):
                u=tz(z)
                for s in(-1,1): t.ell((s*rr(u)*.45,cy(u)+rr(u)*.93,z),(.020+.012*(1-u),.022,.028),mix(dark,'#000000',.2),hard=True)
        if 'paddle' in feat and i>0:
            pts=[(z,cy(tz(z))+.02+.20*math.sin(max(0,(z-pz[1]))/(pz[4]-pz[1])*3.0)**.8) for z in np.linspace(pz[i]-.02,pz[i+1]+.02,6)]+[(z,cy(tz(z))-.02-.07*math.sin(max(0,(z-pz[1]))/(pz[4]-pz[1])*3.0)) for z in np.linspace(pz[i+1]+.02,pz[i]-.02,6)]
            t.poly((0,0,0),(0,0,1),(0,1,0),pts,.012,rays(crestc,dark,S,.05))
        if feath and i>=1:
            for s in(-1,1):
                m=.05+.05*(i-1);a=pz[i];e=pz[i+1]
                pts=[(0,0),(.02,m+.02),(e-a+.02,m+.07),(e-a+(.14 if i==3 else .04),(m+.02) if i<3 else .05),(e-a+(.16 if i==3 else 0),0)]
                t.poly((0,cy(tz(a)),a),(0,(cy(tz(e))-cy(tz(a)))/(e-a),1),(s,.05,0),pts,.008,barbs(crestc,dark,S,.05))
    # dos
    top=lambda z:np.interp(z,[q[0] for q in st][::-1],[q[1]+q[3] for q in st][::-1])
    if 'spines' in feat or 'bristle' in feat:
        for z in np.arange(-.74*Z,.36,.055): a=(.05+.05*math.sin((z+.75)*2.6))*(1.4 if 'spines' in feat else .9);b.cap((0,top(z)-.03,z),(0,top(z)+a,z+.045),.018,.006,crestc if 'bristle' in feat else dark,hard=True)
    if 'sail' in feat:
        zs=np.linspace(-.70*Z,.46,18);pts=[(z,top(min(z,.3))-.08+(.78*math.sin((z+.70*Z)/(.46+.70*Z)*math.pi)**.62*(1+.10*math.sin(z*7)))) for z in zs]+[(.46,.95),(-.70*Z,.95)]
        b.poly((0,0,0),(0,0,1),(0,1,0),pts,.016,sailcol(crestc,dark,'#f0b45a',S,top))
    if 'plates' in feat:
        for z in np.arange(-.66*Z,.40,.085):
            for s in(-1,1): b.ell((s*.075*B,top(z)-.02,z),(.036,.034,.032),mix(dark,'#000000',.2),hard=True).ell((s*.150*B,top(z)-.075*B,z+.04),(.024,.026,.024),dark,hard=True)
    if feath:
        for k,z in enumerate(np.arange(-.66*Z,.34,.10)):
            for s in(-1,1): b.poly((s*.02,top(z)-.035,z),(s*.7,-.42,.35),(s*.1,.35,1),[(-.03,0),(.10,0),(.08,.12),(.02,.15),(-.03,.12)],.008,mix(crestc,dark,.35) if k%2 else mix(base,dark,.5))
    if 'plume' in feat:
        for i in range(7): h.cap((0,yt(.1)-.04*f,X(.20-.045*i)),(0,yt(.1)+(.19-.018*i)*f,X(.02-.075*i)),.026*f,.010*f,crestc if i%2 else mix(crestc,'#ffffff',.25),hard=True)
        for i in range(5):
            u=i/5;q=np.array(N[2])*(1-u)+np.array(N[1])*u;n.cap(q+[0,.05*B,.05*B],q+[0,.13*B,.14*B],.02,.008,crestc,hard=True)
    # pattes
    for s,l in((-1,'L'),(1,'R')):
        x=.165*B*s;xk=.185*B*s;r=B*legr
        t=new('thigh_'+l,(x,1.0,.07),'body');t.k=.06*S
        t.ell((x*1.02,.99,.05),(.115*r,.20*r,.20*r),leg).tube([(x*1.02,.95,.04),(xk,.74,-.04),(xk,.57,-.13)],[.15*r,.125*r,.078*r],leg,sx=.78).tube([(x,.95,.16),(xk,.72,.06),(xk,.58,-.09)],[.12*r,.085*r,.05*r],leg,sx=.75)
        q=new('shin_'+l,(xk,.56,-.12),'thigh_'+l);q.ell((xk,.565,-.13),(.066*r,.078*r,.078*r),leg).tube([(xk,.55,-.10),(xk,.42,.03),(xk,.21,.16)],[.082*r,.082*r,.042*r],leg,sx=.85).tube([(xk,.52,-.13),(xk,.21,.15)],[.055*r,.036*r],leg)
        ft=new('foot_'+l,(xk,.21,.155),'shin_'+l);fc=hide(sock,sock,mix(sock,'#000000',.4),S,'mottle',seed+4,.5,lo=-2.)
        ft.ell((xk,.215,.158),(.044*r,.05*r,.05*r),fc).tube([(xk,.21,.155),(xk,.11,.06),(xk,.055,-.02)],[.042*r,.040*r,.048*r],fc)
        for d in(-1,0,1):
            a=d*.42;L=.20-.03*abs(d);e=(xk+math.sin(a)*L*B**.5,.030,-.02-math.cos(a)*L);ft.tube([(xk+d*.02*B,.05,-.01),((xk+e[0])/2+d*.012,.052,-.02-L*.45),e],[.040*r,.034*r,.026*r],fc)
            if 'sickle' in feat and d==-s:
                ft.tube([(e[0],.06,e[2]+.03),(e[0],.14,e[2]-.01),(e[0],.12,e[2]-.09)],[.030,.024,.006],CLAW,hard=True)
            else: ft.tube([(e[0],.038,e[2]+.01),(e[0]+math.sin(a)*.04,.035,e[2]-.045),(e[0]+math.sin(a)*.06,.010,e[2]-.085)],[.022*r,.017*r,.006],CLAW,hard=True)
        ft.cap((xk-s*.03,.10,.06),(xk-s*.05,.04,.10),.016*r,.010*r,CLAW,hard=True)
        # bras
        a=arm;x=.175*B*chest*s;zz=-.60*Z;e=(x+s*.045*a,.96-.17*a,zz+.06*a);w=(x+s*.02*a,.96-.235*a,zz-.13*a);m=new('arm_'+l,(x,.97,zz),'body');m.k=.02*S;ar=max(a,.62)
        m.ell((x,.97,zz),(.062*ar,.075*ar,.075*ar),leg).tube([(x,.97,zz),e],[.062*ar,.044*ar],leg).tube([e,w],[.046*ar,.032*ar],leg)
        for d in ((-1,0,1) if fing==3 else(-.6,.6)):
            k=(w[0]+d*.032*a,w[1]-.035*a,w[2]-.055*a);m.cap(w,k,.021*ar,.016*ar,fc)
            cl=(.62 if 'bigclaws' in feat else (.20 if 'thumb' in feat and d==-1*-s else .09)*a)
            if 'bigclaws' in feat: m.tube([k,(k[0]+d*.03,k[1]-.24,k[2]-.17),(k[0]+d*.05,k[1]-.50,k[2]-.20)],[.028,.024,.007],ramp2('#6b5a48','#1d1815',S,k[1],.5),hard=True)
            else: m.tube([k,(k[0],k[1]-cl*.45,k[2]-cl*.55),(k[0],k[1]-cl*1.0,k[2]-cl*.45)],[.018*ar,.014*ar,.005],CLAW,hard=True)
        if feath:
            m.poly(e,(0,(w[1]-e[1]),(w[2]-e[2])),(s*.35,-.35,1),[(-.03,-.01),(-.01,.17*a),(.06*a,.22*a),(.14*a,.22*a),(.20*a,.15*a),(.23*a,.05*a),(.20*a,-.01)],.008,ramp([base,mix(base,crestc,.5),crestc,crestc,dark]))
    return P
def ramp2(a,b,S,y,L):
    a,b=A(a),A(b)
    def f(P): t=np.clip(np.round((y-P[:,1]/S)/L*4)/4,0,1)[:,None];return a*(1-t)+b*t
    return f
def rays(c1,c2,S,w,ax=2):
    a,b=A(c1),A(c2)
    def f(P): return np.where((np.floor(P[:,ax]/S/w).astype(int)%2==0)[:,None],a,b)
    return f
barbs=rays
def sailcol(c1,dark,edge,S,top):
    a,b,e=A(c1),A(dark),A(edge)
    def f(P,h):
        z=P[:,2]/S;c=np.where((np.sin(z*2*math.pi/.075)>.55)[:,None],b,a);u=P[:,1]/S-1.2
        n=noise3(P/S,.09,3);c=np.where(((n>.60)&(u>.12))[:,None],mix(c1,edge,.6),c);c=np.where((u<.06+.05*n)[:,None],b,c);return c
    f.aux=1;return f
def frillcol(a,b,k,f,o):
    a,b,k=A(a),A(b),A(k);o=np.array(o)
    def g(P,h):
        d=P-o;r=np.linalg.norm(d,axis=1)/f;t=np.arctan2(np.abs(d[:,0]),d[:,1]);c=np.where((np.sin(t*14)>0)[:,None],a,b);c=np.where((r>.44)[:,None],a*.75,c);return np.where((np.abs(r-.33)<.035)[:,None],k,c)
    g.aux=1;return g
# --------------------------------------------------------------------------------------------- quadrupedes
def pillar(new,name,low,pv,knee,foot,rt,rk,rf,col,nail,s,toes=3,flat=.82,foot_l=1.):
    """patte en deux segments : pv hanche, knee, foot (x,z) au sol"""
    x,y,z=pv;t=new(name,pv,'body');t.k*=1.2
    t.ell((x,y,z),(rt*.86,rt*1.25,rt*1.25),col).tube([(x,y-.02,z),((x+knee[0])/2,(y+knee[1])/2,(z+knee[2])/2+(.02 if knee[2]<z else -.02)),knee],[rt,rt*.80,rk],col,sx=flat+.1)
    u=new(low,knee,name);fx,fz=foot;an=(fx,rf*1.0+.015,fz)
    u.ell(knee,(rk*.95,rk*1.05,rk*1.08),col).tube([knee,((knee[0]+fx)/2,(knee[1]+an[1])/2,(knee[2]+fz)/2),an],[rk*.96,rf*.86,rf*.95],col).cap((fx,rf*.55,fz+.01),(fx,rf*.50,fz-rf*.45*foot_l),rf*1.08,rf*.95,col)
    for d in np.linspace(-1,1,toes): u.ell((fx+d*rf*.72,rf*.34,fz-rf*(1.25-.32*abs(d))*foot_l),(rf*.33,rf*.36,rf*.36),nail,hard=True)
def eyes(h,x,y,z,r,eye,dark,brow=True,slit=True):
    for s in(-1,1):
        h.dab((s*x,y,z),(x*.4,r*2.1,r*2.3),mix(dark,'#000000',.4));h.box((s*x*.95,y,z),(r*.8,r,r*1.4),eye,1);h.box((s*(x*.95+r*.25),y,z-r*.7),(r*.8,r*1.02,r*.40),BLACK)
        if brow: h.cap((s*x*.88,y+r*2.3,z+r*2.6),(s*x*.92,y+r*1.35,z-r*2.4),r*1.05,r*.7,dark,hard=True)
def tailq(new,pz,cyr,col,S,k=1.,sx=.9,extra=None):
    """queue : pz bornes, cyr(u)->(y,r)"""
    n=len(pz)-1;L=pz[-1]-pz[0];Ts=[]
    for i in range(n):
        y,r=cyr((pz[i]-pz[0])/L);t=new('tail%d'%(i+1),(0,y,pz[i]),'body' if i==0 else 'tail%d'%i);q=[]
        for z in np.linspace(pz[i]-(.08 if i==0 else .03),pz[i+1]+.005,6): yy,rr=cyr(max((z-pz[0])/L,0));q.append((z,yy,rr*sx,rr,rr))
        t.loft(q,col)
        if i:t.ell((0,y,pz[i]),(r*sx,r,r),col)
        Ts.append(t)
    return Ts
def triceratops():
    S=2.6;base,belly,dark='#7f7650','#d2c49a','#453f28';P,new=rig(S,.05);c=hide(base,belly,dark,S,'mottle',27,1.2);lg=hide(base,mix(base,belly,.4),dark,S,'mottle',28,1.,lo=-2.);horn='#eadfc2';pl='#c2502e'
    b=new('body',(0,.66,0));st=[(.62,.68,.10,.11,.12),(.48,.70,.21,.20,.20),(.26,.70,.29,.26,.27),(0,.66,.325,.285,.30),(-.28,.64,.295,.27,.29),(-.50,.63,.225,.23,.24),(-.66,.63,.15,.17,.18)]
    b.loft(st,c,p=2.3)
    for s in(-1,1): b.ell((s*.20,.62,-.40),(.12,.18,.14),c).ell((s*.20,.70,.36),(.12,.20,.18),c)
    b.scar((.30,.78,.05),(.32,.58,-.10),.014);b.scar((-.30,.80,-.05),(-.31,.60,.12),.014);b.scar((-.31,.78,.02),(-.32,.60,.18),.014)
    for z in np.arange(-.40,.56,.09):
        for s in(-1,1): b.ell((s*.10,np.interp(z,[q[0] for q in st][::-1],[q[1]+q[3] for q in st][::-1])-.02,z),(.03,.03,.03),dark,hard=True)
    n=new('neck',(0,.65,-.55),'body');n.tube([(0,.64,-.48),(0,.65,-.62),(0,.66,-.74)],[.20,.185,.16],c)
    y,z=.66,-.72;h=new('head',(0,y,z),'neck');h.k=.03*S;hc=hide(base,belly,dark,S*.6,'mottle',30,1.,lo=-.5)
    X=lambda t:z-t
    h.loft([(X(-.06),y,.10,.10,.10),(X(.04),y+.02,.175,.155,.14),(X(.18),y+.02,.165,.15,.12),(X(.32),y-.01,.115,.12,.08),(X(.44),y-.03,.08,.10,.065),(X(.52),y-.05,.06,.07,.06)],hc,p=2.5)
    # collerette inclinee, bord festonne
    F=[(math.sin(a)*(.44+.012*(i%2)),.10+math.cos(a)*(.40+.012*(i%2))) for i,a in enumerate(np.linspace(-2.05,2.05,33))]
    def fc(Pp,hh):
        q=(Pp/S-np.array([0,y+.02,z-.02]));r=np.hypot(q[:,0]/.44,(np.hypot(q[:,1],q[:,2])-.10)/.40);nn=noise3(Pp/S,.05,4);cc=np.repeat(A(base)[None],len(Pp),0);cc[r>.80]=A(pl);cc[(r>.55)&(r<.70)]=A(dark)
        e=np.hypot(np.abs(q[:,0])-.20,q[:,1]-.26);cc[e<.095]=A(pl);cc[e<.055]=A('#f0b24a');return cc*np.where(nn>.6,1.1,1.)[:,None]
    fc.aux=1
    h.poly((0,y+.02,z-.02),(1,0,0),(0,1,.55),F,.030,fc,th2=.022)
    for i,a in enumerate(np.linspace(-1.95,1.95,17)):
        u,w=math.sin(a)*.44,.10+math.cos(a)*.40;k=1/math.hypot(1,.55);p=np.array([u,y+.02+w*k,z-.02+w*.55*k]);d=np.array([math.sin(a),math.cos(a)*k,math.cos(a)*.55*k]);h.cap(p,p+d*.055,.030,.010,horn,hard=True)
    for s in(-1,1):
        h.tube([(s*.085,y+.12,X(.15)),(s*.12,y+.24,X(.25)),(s*.145,y+.32,X(.42)),(s*.12,y+.35,X(.60))],[.052,.044,.030,.007],hornc(horn,S,X(.35),X(.62)),hard=True)
        h.cap((s*.16,y-.05,X(.08)),(s*.25,y-.08,X(.05)),.045,.012,horn,hard=True)
        h.box((s*.07,y+.02,X(.43)),(.025,.020,.028),BLACK)
    h.tube([(0,y+.08,X(.36)),(0,y+.17,X(.41)),(0,y+.23,X(.46))],[.045,.032,.008],horn,hard=True)
    h.tube([(0,y+.0,X(.47)),(0,y-.03,X(.56)),(0,y-.13,X(.585))],[.068,.052,.012],tone('#4a4036',S,.12),hard=True,sx=.8)
    eyes(h,.165,y+.055,X(.20),.019,'#ff8a1f',dark)
    j=new('jaw',(0,y-.08,X(.06)),'head');j.loft([(X(.04),y-.12,.11,.05,.05),(X(.2),y-.13,.11,.045,.05),(X(.36),y-.125,.07,.035,.045),(X(.46),y-.12,.045,.03,.035)],hide(belly,belly,base,S,'mottle',3),p=2.5);j.loft([(X(t),y-.09,.05,.015,.015) for t in(.12,.3,.4)],GUM,mode='paint');j.cap((0,y-.115,X(.44)),(0,y-.085,X(.535)),.045,.018,'#4a4036',hard=True)
    def cy(u): return .69-.20*u**.8,max(1-u,0)**1.1*.175+.014
    tailq(new,[.54,.76,.98,1.20,1.42],cy,c,S)
    for s,l in((-1,'L'),(1,'R')):
        pillar(new,'leg_f'+l,'low_f'+l,(s*.225,.56,-.42),(s*.26,.32,-.40),(s*.235,-.43),.125,.095,.085,lg,horn,s,3)
        pillar(new,'leg_b'+l,'low_b'+l,(s*.215,.64,.36),(s*.235,.34,.28),(s*.225,.36),.165,.105,.090,lg,horn,s,3)
    return P
def hornc(c,S,z0,z1):
    a,b=A(c),A('#3b2b20')
    def f(P): t=np.clip(np.round((P[:,2]/S-z0)/(z1-z0)*5)/5,0,1)[:,None];return a*(1-t)+b*t
    return f
def stegosaure():
    S=2.7;base,belly,dark='#55703f','#cfc98f','#2a3a20';P,new=rig(S,.05);c=hide(base,belly,dark,S,'stripes',29,1.1);lg=hide(base,mix(base,belly,.3),dark,S,'mottle',28,1.,lo=-2.);horn='#eadfc2'
    st=[(.60,.70,.09,.11,.11),(.44,.72,.17,.20,.18),(.24,.71,.225,.26,.24),(0,.65,.245,.27,.26),(-.26,.56,.215,.23,.24),(-.46,.49,.155,.18,.18),(-.60,.45,.10,.12,.12)]
    b=new('body',(0,.66,0));b.loft(st,c,p=2.2);top=lambda z:np.interp(z,[q[0] for q in st][::-1],[q[1]+q[3] for q in st][::-1])
    for s in(-1,1): b.ell((s*.15,.50,-.40),(.09,.15,.12),c).ell((s*.15,.70,.32),(.10,.20,.18),c)
    PL=lambda k:[(-.32*k,0),(-.50*k,.42*k),(-.30*k,.80*k),(.05*k,1.12*k),(.36*k,.70*k),(.50*k,.36*k),(.30*k,0)]
    def pc(o,k):
        o=np.array(o)*S
        def f(Pp,h):
            d=np.linalg.norm((Pp-o-np.array([0,.45*k*S,.02*S]))*np.array([0,.8,1.25]),axis=1)/(k*S);n=noise3(Pp/S,.04,7);r=np.repeat(A('#8e3a1e')[None],len(Pp),0);r[d<.42+.12*(n-.5)]=A('#c8642c');r[d<.25+.1*(n-.5)]=A('#eaa24a');r[h<.10]=A(dark);return r
        f.aux=1;return f
    for i,z in enumerate(np.linspace(-.50,.46,9)):
        k=.17+.17*math.sin((i+.8)/9.2*math.pi)**1.2;s=1 if i%2 else -1;o=(s*.05,top(z)-.04,z);b.poly(o,(0,0,1),(s*.22,1,0),PL(k),.020,pc(o,k),th2=.012)
    for i in range(14):
        for s in(-1,1): z=-.45+i*.07;b.ell((s*min(.20,np.interp(z,[q[0] for q in st][::-1],[q[2] for q in st][::-1])*.93),.60+.10*math.sin((z+.5)*2.8)+(i%2)*.06,z),(.022,.022,.022),mix(belly,base,.4),hard=True)
    n=new('neck',(0,.46,-.52),'body');n.tube([(0,.47,-.46),(0,.45,-.62),(0,.40,-.78)],[.115,.085,.068],c)
    for i in range(3): n.poly((.025*(1 if i%2 else -1),.52-.015*i,-.55-.075*i),(0,0,1),(0,1,0),PL(.10-.015*i),.012,'#a34a24')
    y,z=.39,-.76;h=new('head',(0,y,z),'neck');h.k=.02*S;hc=hide(base,belly,dark,S*.5,'mottle',31,.8,lo=-.4)
    h.loft([(z+.03,y,.055,.055,.055),(z-.06,y,.075,.066,.055),(z-.15,y-.012,.058,.050,.035),(z-.23,y-.025,.040,.034,.025)],hc,p=2.5);h.tube([(0,y-.012,z-.20),(0,y-.03,z-.265),(0,y-.065,z-.285)],[.036,.028,.008],'#3d3529',hard=True)
    eyes(h,.072,y+.018,z-.09,.012,'#ffb52e',dark)
    j=new('jaw',(0,y-.035,z-.03),'head');j.loft([(z-.02,y-.055,.05,.02,.022),(z-.14,y-.058,.042,.016,.02),(z-.22,y-.062,.028,.013,.016)],belly);j.loft([(z-.08,y-.043,.02,.008,.008),(z-.2,y-.048,.014,.008,.008)],GUM,mode='paint')
    cy=lambda u:(.72-.12*math.sin(u*2.6),max(1-u,0)**1.05*.155+.018);pz=[.52,.76,1.0,1.24,1.50];ts=tailq(new,pz,cy,c,S)
    for i,t in enumerate(ts):
        for u in((.25,.7) if i<3 else ()):
            zz=pz[i]+(pz[i+1]-pz[i])*u;yy,r=cy((zz-pz[0])/(pz[-1]-pz[0]));k=.20-.045*(i+u);s=1 if (i*2+(u>.5))%2 else -1;o=(s*.025,yy+r-.03,zz);t.poly(o,(0,0,1),(s*.2,1,0),PL(k),.014,pc(o,k))
        if i==3:
            for s in(-1,1):
                for zz in(1.32,1.44): t.tube([(s*.01,.63,zz),(s*.13,.71,zz+.05),(s*.25,.76,zz+.16)],[.034,.026,.006],horn,hard=True)
    for s,l in((-1,'L'),(1,'R')):
        pillar(new,'leg_f'+l,'low_f'+l,(s*.165,.46,-.38),(s*.20,.25,-.36),(s*.18,-.39),.095,.066,.060,lg,horn,s)
        pillar(new,'leg_b'+l,'low_b'+l,(s*.155,.68,.30),(s*.17,.36,.22),(s*.165,.30),.155,.085,.068,lg,horn,s)
    return P
def ankylosaure():
    S=1.7;base,belly,dark='#8b6b46','#d8c39a','#4d3822';P,new=rig(S,.05);c=hide(base,belly,dark,S,'mottle',31,1.);lg=hide(base,mix(base,belly,.35),dark,S,'mottle',28,1.,lo=-2.);horn='#e6d6b0';pl='#6a5338'
    st=[(.66,.56,.14,.12,.12),(.48,.58,.30,.20,.20),(.22,.58,.42,.26,.28),(-.05,.57,.45,.27,.29),(-.32,.55,.40,.24,.26),(-.54,.52,.28,.19,.19),(-.68,.50,.17,.14,.14)]
    b=new('body',(0,.57,0));b.loft(st,c,p=2.4);g=lambda z,i:np.interp(z,[q[0] for q in st][::-1],[q[i] for q in st][::-1])
    for r,z in enumerate(np.linspace(-.56,.56,9)):
        w=g(z,2)
        for xx in(-.80,-.5,-.18,.18,.5,.80):
            y=g(z,1)+g(z,3)*(1-abs(xx)**2.4)**(1/2.4);k=.052+.016*(abs(xx)<.6);zz=z+(.03 if r%2 else 0)
            b.ell((xx*w,y-.012,zz),(k*w/.36,.030,.052),tone(pl if (r+int(abs(xx)*10))%2 else mix(pl,horn,.25),S,.1,r),hard=True);b.cap((xx*w,y,zz),(xx*w*1.03,y+.055,zz+.03),.026,.008,horn if abs(xx)>.7 else mix(horn,pl,.35),hard=True)
        for s in(-1,1): L=.17-.05*abs(z)*1.2;b.tube([(s*(w-.04),.57,z),(s*(w+L*.55),.575,z+.01),(s*(w+L),.60,z+.06)],[.052,.036,.008],horn,hard=True)
    n=new('neck',(0,.51,-.60),'body');n.tube([(0,.52,-.54),(0,.50,-.66),(0,.49,-.76)],[.17,.15,.13],c,sx=1.15)
    for zz in(-.64,-.73):
        for x in(-.12,0,.12): n.ell((x,.51+.14-abs(x)*.35,zz),(.05,.035,.035),pl,hard=True)
    y,z=.49,-.74;h=new('head',(0,y,z),'neck');h.k=.03*S;hc=hide(base,belly,dark,S*.6,'mottle',33,.8,lo=-.5)
    h.loft([(z+.05,y,.12,.09,.09),(z-.04,y+.01,.195,.125,.10),(z-.18,y,.185,.115,.085),(z-.32,y-.02,.135,.09,.06),(z-.41,y-.03,.09,.06,.05)],hc,p=2.8)
    for a in range(5):
        for x in(-.6,-.2,.2,.6): h.ell((x*(.19-.018*a),y+.115-.018*a-abs(x)*.03,z-.0-.075*a),(.036,.024,.034),pl if (a+int(x*5))%2 else mix(pl,horn,.3),hard=True)
    h.tube([(0,y+0,z-.38),(0,y-.03,z-.46),(0,y-.09,z-.475)],[.075,.055,.015],'#3d3226',hard=True,sx=1.3)
    for s in(-1,1): h.cap((s*.14,y+.07,z-.01),(s*.28,y+.13,z+.09),.055,.012,horn,hard=True).cap((s*.15,y-.05,z-.04),(s*.27,y-.09,z+.04),.05,.012,horn,hard=True).box((s*.05,y-.01,z-.43),(.02,.018,.03),BLACK)
    eyes(h,.185,y+.025,z-.17,.021,'#ffcf3a',dark)
    j=new('jaw',(0,y-.07,z-.05),'head');j.loft([(z-.03,y-.10,.13,.03,.04),(z-.2,y-.105,.13,.028,.04),(z-.38,y-.10,.075,.022,.03)],belly,p=2.6);j.loft([(z-.12,y-.077,.06,.012,.012),(z-.34,y-.08,.04,.012,.012)],GUM,mode='paint')
    cy=lambda u:(.56-.06*u,max(1-u,0)**1.2*.17+.048);pz=[.58,.80,1.02,1.24,1.44];ts=tailq(new,pz,cy,c,S,sx=1.05)
    for i,t in enumerate(ts):
        for zz in(pz[i]+.05,pz[i]+.15):
            yy,r=cy((zz-pz[0])/(pz[-1]-pz[0]));t.ell((0,yy+r*.9,zz),(.045,.028,.04),pl,hard=True)
            if i<3:
                for s in(-1,1): t.cap((s*r*.8,yy,zz),(s*(r+.10-.02*i),yy+.01,zz+.045),.034,.008,horn,hard=True)
    cl=tone(pl,S,.14,5);ts[3].ell((0,.50,1.47),(.10,.085,.11),cl,hard=True)
    for s in(-1,1): ts[3].ell((s*.115,.50,1.45),(.115,.10,.13),cl,hard=True).cap((s*.18,.51,1.45),(s*.26,.52,1.47),.05,.02,horn,hard=True)
    for s,l in((-1,'L'),(1,'R')):
        pillar(new,'leg_f'+l,'low_f'+l,(s*.27,.46,-.38),(s*.32,.26,-.36),(s*.29,-.39),.125,.095,.085,lg,horn,s)
        pillar(new,'leg_b'+l,'low_b'+l,(s*.27,.50,.36),(s*.31,.28,.28),(s*.285,.36),.150,.10,.088,lg,horn,s)
    return P
def brachiosaure():
    S=5.2;base,belly,dark='#6d8091','#cfd4cc','#3d4c5a';P,new=rig(S,.05);c=hide(base,belly,dark,S,'mottle',33,1.3,fine=.75);lg=hide(base,mix(base,belly,.3),dark,S,'mottle',28,1.,lo=-2.,fine=.75);horn='#d9d2bd'
    st=[(.50,.64,.08,.09,.09),(.38,.66,.15,.15,.15),(.18,.69,.215,.20,.23),(-.08,.73,.235,.21,.25),(-.30,.78,.205,.20,.24),(-.46,.84,.145,.16,.18),(-.56,.88,.10,.12,.13)]
    b=new('body',(0,.72,0));b.loft(st,c,p=2.2)
    for s in(-1,1): b.ell((s*.15,.76,-.32),(.09,.17,.12),c).ell((s*.14,.66,.28),(.09,.15,.13),c)
    # cou en deux segments
    N=[(0,.86,-.46),(0,1.10,-.62),(0,1.38,-.70),(0,1.66,-.77),(0,1.90,-.86)]
    n=new('neck',(0,.88,-.48),'body');n.tube(N[:3]+[(0,1.42,-.71)],[.135,.095,.076,.074],c,sx=.92);m=new('neck2',(0,1.38,-.70),'neck');m.tube(N[2:],[.076,.062,.052],c,sx=.92)
    for i in range(26):
        z=.42-i*.036;y=np.interp(z,[q[0] for q in st][::-1],[q[1]+q[3] for q in st][::-1]);b.cap((0,y-.01,z),(0,y+.022,z+.012),.012,.005,dark,hard=True)
    y,z=1.90,-.85;h=new('head',(0,y,z),'neck2');h.k=.01*S;hc=hide(base,belly,dark,S*.35,'mottle',35,.8,lo=-.3)
    h.loft([(z+.03,y+.01,.040,.040,.040),(z-.05,y+.022,.056,.058,.045),(z-.12,y+.008,.050,.040,.035),(z-.20,y-.004,.046,.028,.026),(z-.235,y-.008,.030,.018,.018)],hc,p=2.5);h.ell((0,y+.072,z-.075),(.026,.034,.045),hc)
    eyes(h,.054,y+.026,z-.075,.009,'#ff9a3c',dark)
    for s in(-1,1): h.box((s*.016,y+.10,z-.09),(.008,.008,.010),BLACK)
    j=new('jaw',(0,y-.018,z-.03),'head');j.loft([(z-.02,y-.035,.038,.014,.016),(z-.13,y-.04,.044,.012,.016),(z-.225,y-.038,.030,.010,.012)],belly);j.loft([(z-.07,y-.026,.02,.006,.006),(z-.2,y-.030,.018,.006,.006)],GUM,mode='paint')
    for s in(-1,1):
        for i in range(5): h.box((s*(.043-.004*i*(i>3)),y-.030,z-.13-.022*i),(.005,.009,.006),T)
    cy=lambda u:(.65-.16*u**.7,max(1-u,0)**1.25*.125+.008);tailq(new,[.43,.70,.97,1.24,1.55],cy,c,S)
    for s,l in((-1,'L'),(1,'R')):
        pillar(new,'leg_f'+l,'low_f'+l,(s*.155,.68,-.32),(s*.175,.36,-.30),(s*.165,-.33),.098,.066,.062,lg,horn,s,3)
        pillar(new,'leg_b'+l,'low_b'+l,(s*.145,.62,.27),(s*.165,.33,.21),(s*.155,.27),.110,.070,.064,lg,horn,s,3)
    return P
def parasaurolophus():
    S=2.2;base,belly,dark='#c98a3e','#f0dfb0','#7a3d1f';P,new=rig(S,.05);c=hide(base,belly,dark,S,'stripes',35,1.1);lg=hide(base,mix(base,belly,.3),dark,S,'stripes',28,1.,lo=-2.);pl='#d1432f'
    st=[(.56,.80,.08,.12,.13),(.40,.80,.15,.19,.19),(.18,.79,.20,.215,.23),(-.08,.76,.21,.20,.25),(-.32,.72,.185,.17,.22),(-.50,.69,.13,.13,.15),(-.62,.68,.08,.09,.10)]
    b=new('body',(0,.78,0));b.loft(st,c)
    for s in(-1,1): b.ell((s*.13,.68,-.38),(.07,.13,.10),c).ell((s*.13,.80,.26),(.09,.20,.17),c)
    top=lambda z:np.interp(z,[q[0] for q in st][::-1],[q[1]+q[3] for q in st][::-1])
    b.poly((0,0,0),(0,0,1),(0,1,0),[(z,top(z)+(.035 if i%2 else .015)) for i,z in enumerate(np.linspace(-.5,.52,24))]+[(.52,.8),(-.5,.7)],.012,mix(dark,'#000000',.15))
    n=new('neck',(0,.70,-.52),'body');n.tube([(0,.70,-.46),(0,.80,-.66),(0,.98,-.76),(0,1.12,-.82)],[.125,.100,.080,.072],c,sx=.85)
    y,z=1.13,-.81;h=new('head',(0,y,z),'neck');h.k=.02*S;hc=hide(base,belly,dark,S*.6,'mottle',37,1.,lo=-.35)
    h.loft([(z+.05,y,.06,.07,.06),(z-.05,y+.02,.095,.10,.085),(z-.16,y,.08,.085,.06),(z-.28,y-.03,.055,.055,.035),(z-.38,y-.05,.07,.035,.028),(z-.44,y-.06,.06,.018,.02)],hc,p=2.5)
    h.loft([(z-.34,y-.045,.068,.036,.022),(z-.41,y-.055,.078,.028,.028),(z-.46,y-.07,.055,.018,.022)],'#4a4036',hard=True)
    def cr(Pp): q=Pp[:,2]/S;return np.where((np.sin((q+Pp[:,1]/S)*30)>.35)[:,None],A('#f2c14e'),A(pl))
    h.tube([(0,y+.03,z-.24),(0,y+.12,z-.10),(0,y+.27,z+.10),(0,y+.37,z+.30),(0,y+.38,z+.42)],[.045,.062,.058,.050,.034],cr,hard=True,sx=.75)
    h.poly((0,0,0),(0,0,1),(0,1,0),[(z+.0,y+.05),(z+.12,y+.27),(z+.30,y+.36),(z+.10,y-.02),(z+.04,y-.05)],.010,mix(pl,dark,.45))
    eyes(h,.092,y+.035,z-.10,.017,'#ffd23a',dark)
    for s in(-1,1): h.box((s*.045,y-.025,z-.40),(.02,.012,.025),BLACK)
    j=new('jaw',(0,y-.045,z-.03),'head');j.loft([(z-.0,y-.075,.06,.03,.035),(z-.16,y-.085,.058,.025,.035),(z-.32,y-.095,.05,.018,.025),(z-.42,y-.105,.055,.015,.018)],belly);j.loft([(z-.08,y-.055,.03,.01,.01),(z-.38,y-.082,.03,.01,.01)],GUM,mode='paint')
    cy=lambda u:(.80-.05*math.sin(u*3),max(1-u,0)**1.05*.165+.014);tailq(new,[.47,.76,1.05,1.34,1.68],cy,c,S,sx=.66)
    for s,l in((-1,'L'),(1,'R')):
        pillar(new,'leg_f'+l,'low_f'+l,(s*.145,.64,-.40),(s*.165,.35,-.36),(s*.155,-.41),.070,.045,.042,lg,'#4a4036',s)
        pillar(new,'leg_b'+l,'low_b'+l,(s*.135,.78,.25),(s*.16,.42,.13),(s*.15,.24),.155,.080,.064,lg,'#4a4036',s,foot_l=1.3)
    return P
# --------------------------------------------------------------------------------------------- volants
def ptero(W,base,belly,dark,wingc,crest,beak,kind,seed,eye):
    """pterosaure : membrane tendue du 4e doigt a la cuisse, long cou"""
    S=W/2;P,new=rig(S,.02);q=1 if kind=='pteranodon' else .92;c=hide(base,belly,dark,S,'stripes' if q<1 else 'mottle',seed,.6,fine=.6)
    b=new('body',(0,0,0));b.loft([(.17,0,.022,.022,.022),(.10,0,.045,.045,.045),(-.02,0,.065,.065,.070),(-.12,.01,.080,.072,.085),(-.19,.02,.055,.055,.06),(-.23,.03,.035,.035,.035)],c)
    L=1. if q==1 else 1.75;nk=[(0,.03,-.19),(0,.055*L,-.19-.06*L),(0,.085*L,-.19-.115*L)]
    n=new('neck',nk[0],'body');n.tube([(0,.02,-.15)]+nk,[.045,.038,.030,.030],c);y,z=nk[2][1],nk[2][2]
    h=new('head',nk[2],'neck');hl=.40 if q==1 else .44
    h.loft([(z+.03,y,.025,.025,.025),(z-.03,y+.008,.036,.038,.030),(z-.09,y+.004,.028,.030,.018),(z-.12,y+.0,.022,.024,.014)],c,p=2.3)
    h.loft([(z-.09,y+.003,.024,.028,.012),(z-.09-hl*.45,y-.012,.015,.018,.008),(z-.09-hl*.85,y-.028,.008,.008,.006),(z-.09-hl,y-.034,.004,.004,.004)],hornc(beak,S,z-.2,z-.09-hl*1.4),hard=True,p=2.4)
    if q==1: h.poly((0,0,0),(0,0,1),(0,1,0),[(z-.12,y+.02),(z-.05,y+.065),(z+.10,y+.135),(z+.25,y+.175),(z+.27,y+.165),(z+.14,y+.07),(z+.03,y-.005)],.010,ramp([crest,crest,crest,crest,crest,mix(crest,'#ffd36a',.6)]),th2=.007)
    else: h.poly((0,0,0),(0,0,1),(0,1,0),[(z-.20,y+.01),(z-.13,y+.075),(z-.04,y+.10),(z+.02,y+.07),(z+.02,y+.02)],.008,crest)
    for s in(-1,1): h.dab((s*.034,y+.014,z-.04),(.02,.016,.018),mix(dark,'#000000',.3));h.box((s*.034,y+.014,z-.042),(.007,.008,.009),eye,1);h.box((s*.037,y+.014,z-.044),(.007,.008,.003),BLACK);h.cap((s*.030,y+.034,z-.02),(s*.030,y+.026,z-.07),.008,.006,dark,hard=True)
    j=new('jaw',(0,y-.014,z-.03),'head');j.loft([(z-.02,y-.026,.022,.010,.010),(z-.10,y-.026,.020,.010,.011),(z-.09-hl*.5,y-.034,.011,.008,.010),(z-.09-hl*.93,y-.044,.004,.005,.004)],hornc(mix(beak,belly,.4),S,z-.2,z-.09-hl*1.4),hard=True)
    j.loft([(z-.10,y-.017,.012,.006,.006),(z-.3,y-.027,.007,.005,.005)],GUM,mode='paint')
    t=new('tail1',(0,0,.14),'body');t.cap((0,0,.13),(0,.0,.24),.018,.006,c)
    wd=mix(wingc,dark,.55)
    def mem(Pp,h):
        x=np.abs(Pp[:,0])/S;zz=Pp[:,2]/S;k=noise3(Pp/S,.06,seed);cc=np.repeat(A(wingc)[None],len(Pp),0);cc[np.sin((zz*1.0-x*.55)*85)>.86]=A(wd);cc[k>.66]=mix(wingc,belly,.35);cc[x>.86-.10*k]=wd;return cc
    mem.aux=1;wy=.035
    for s,l in((-1,'L'),(1,'R')):
        x0=.055;w=new('wing_'+l,(s*x0,wy,-.12),'body');w.poly((0,wy,0),(s,0,0),(0,0,1),[(.03,-.13),(.15,-.10),(.30,-.185),(.43,-.215),(.45,.02),(.30,.045),(.16,.085),(.05,.15),(.02,.10)],.006,mem)
        w.tube([(s*.05,wy,-.12),(s*.17,wy+.012,-.075),(s*.30,wy,-.165),(s*.43,wy,-.195)],[.026,.022,.017,.016],c,hard=True)
        w.poly((0,wy,0),(s,0,0),(0,0,1),[(.05,-.17),(.10,-.10),(.17,-.085),(.29,-.175)],.006,mem)
        o=new('wtip_'+l,(s*.43,wy,-.195),'wing_'+l);o.poly((0,wy,0),(s,0,0),(0,0,1),[(.425,-.21),(.62,-.17),(.82,-.09),(.99,.03),(1.0,.05),(.86,.03),(.70,.0),(.55,.005),(.425,.02)],.006,mem)
        o.tube([(s*.43,wy,-.195),(s*.62,wy,-.165),(s*.82,wy,-.085),(s*.995,wy,.04)],[.017,.013,.009,.004],c,hard=True)
        for d in range(3): o.tube([(s*(.435+.012*d),wy,-.205),(s*(.445+.018*d),wy-.005,-.245),(s*(.45+.02*d),wy-.03,-.262)],[.009,.007,.003],CLAW,hard=True)
        g=new('thigh_'+l,(s*.035,-.02,.09),'body');g.tube([(s*.035,-.02,.09),(s*.050,-.10,.06)],[.026,.016],c);k=new('shin_'+l,(s*.050,-.10,.06),'thigh_'+l);k.tube([(s*.050,-.10,.06),(s*.052,-.215,.11)],[.016,.009],c)
        for d in(-1,0,1): k.cap((s*.052,-.215,.11),(s*.052+d*.020,-.225,.045),.009,.004,CLAW,hard=True)
    return P
def bird(W,body,belly,dark,wing,tipc,beakc,legc,L=.42,fat=1.,head=.085,bk=(.10,.028,0),neckl=0.,legl=.16,tl=.16,tw=.07,fan='rond',shape='large',tailc=None,crest=None,eye='#111111',eyec=None,seed=1,mask=None,bands=None,chord=.24):
    """oiseau : L longueur du corps, bk=(longueur, epaisseur, crochet) du bec, en demi-envergures"""
    S=W/2;P,new=rig(S,.015);c=hide(body,belly,mix(body,dark,.4),S,'plain',seed,1.,lo=-.15,fine=.8);r=L*.215*fat;z0=-L*.42
    b=new('body',(0,0,0));b.loft([(L*.50,.012,r*.22,r*.22,r*.22),(L*.32,.004,r*.55,r*.5,r*.6),(L*.10,0,r*.92,r*.82,r*1.0),(-L*.16,0,r*1.0,r*.92,r*1.05),(-L*.34,.012,r*.78,r*.82,r*.80),(-L*.47,.03,r*.45,r*.55,r*.45)],c,sm=.09)
    if neckl:
        n=new('neck',(0,.02,z0),'body');k=neckl;n.tube([(0,.01,z0+.04),(0,.06*1,z0-.08*k/.3),(0,.45*k,z0-.02),(0,.80*k,z0-.02),(0,k,z0-.06)],[r*.42,.036,.026,.024,.028],c);hy,hz,par=k+.005,z0-.06,'neck'
    else: hy,hz,par=.035+r*.50,z0-.01,'body'
    h=new('head',(0,hy-(.0 if neckl else r*.2),hz+(.0 if neckl else .02)),par);q=head;hc=c if not mask else hide(mask,mask if mask!='#f7f0d8' else mask,dark,S,'plain',seed,1.,fine=.8)
    h.loft([(hz+q*.95,hy-.01,q*.5,q*.55,q*.6),(hz+q*.3,hy+.004,q*.92,q*.92,q*.95),(hz-q*.35,hy+.004,q*.88,q*.92,q*.85),(hz-q*.95,hy-q*.05,q*.45,q*.5,q*.45)],hc)
    bl,bt,hk=bk;zb=hz-q*.75;h.tube([(0,hy-q*.05,zb+.01),(0,hy-q*.05+bt*(.35 if hk else 0),zb-bl*.55),(0,hy-q*.10-bt*hk,zb-bl)],[bt,bt*(.95 if hk else .62),bt*.22],hornc(beakc,S,zb-bl*.35,zb-bl*1.15) if hk else beakc,hard=True,sx=.72)
    j=new('jaw',(0,hy-q*.05-bt*.6,zb+.01),'head');j.cap((0,hy-q*.05-bt*.72,zb+.012),(0,hy-q*.10-bt*.75,zb-bl*(.82 if not hk else .6)),bt*.55,bt*.22,mix(beakc,'#000000',.22),hard=True)
    ea=max(.012,q*.19)
    for s in(-1,1):
        if eyec and hk==2.0: h.ell((s*q*.42,hy+q*.12,hz-q*.72),(q*.46,q*.52,q*.24),eyec,hard=True).box((s*q*.42,hy+q*.16,hz-q*.95),(ea*1.05,ea*1.05,ea*.7),eye,1).box((s*q*.42,hy+q*.16,hz-q*.95-ea*.45),(ea*.5,ea*.5,ea*.7),BLACK);continue
        if eyec: h.ell((s*q*.78,hy+q*.16,hz-q*.34),(q*.22,q*.40,q*.40),eyec,hard=True)
        h.box((s*q*.90,hy+q*.18,hz-q*.36),(ea*.8,ea,ea),eye,1 if eye in('#ffc21a',) else 0);h.box((s*(q*.90+ea*.35),hy+q*.18,hz-q*.36),(ea*.8,ea*.55,ea*.55),BLACK)
        if hk and shape!='perroquet': h.cap((s*q*.80,hy+q*.52,hz-q*.05),(s*q*.80,hy+q*.36,hz-q*.70),ea*.7,ea*.5,mix(dark,'#000000',.2),hard=True)
    if crest:
        for i in range(5): h.cap((0,hy+q*.7,hz-q*.3+i*q*.28),(0,hy+q*(1.35-.16*i),hz+q*(.25+.42*i)),q*.17,q*.07,crest,hard=True)
    # queue
    tc=tailc or dark;t=new('tail1',(0,.010,L*.42),'body');T0=L*.42
    if fan=='fourche': pt=[(-r*.3,-.03),(-tw,tl),(-tw*.4,tl*.8),(0,tl*.66),(tw*.4,tl*.8),(tw,tl),(r*.3,-.03)]
    elif fan=='pointe': pt=[(-r*.3,-.03),(-tw*.8,tl*.35),(-tw*.45,tl*.7),(0,tl),(tw*.45,tl*.7),(tw*.8,tl*.35),(r*.3,-.03)]
    else: pt=[(-r*.3,-.03),(-tw,tl*.80),(-tw*.7,tl*.95),(0,tl),(tw*.7,tl*.95),(tw,tl*.80),(r*.3,-.03)]
    t.poly((0,.010,T0),(1,0,0),(0,-.12,1),pt,.010,feathers(tc,mix(tc,dark,.6),S,ax=0,w=.034,end=bands))
    # ailes : couvertures + remiges, primaires digitees pour les planeurs
    wy=r*.55;C=chord;f1=feathers2(wing,body,tipc,S,C);a=-L*.27
    for s,l in((-1,'L'),(1,'R')):
        x0=r*.72;w=new('wing_'+l,(s*x0,wy,a+.03),'body');m=.46
        w.poly((0,wy,0),(s,0,0),(0,0,1),[(x0-.03,a),(.20,a-.03),(m+.015,a-.055),(m+.015,a+C*.86),(.30,a+C*.98),(.14,a+C*1.05),(x0-.03,a+C*.95)],.009,f1)
        w.tube([(s*(x0-.02),wy+.004,a+.03),(s*.22,wy+.006,a-.005),(s*m,wy+.004,a-.035)],[.026,.022,.016],c,hard=True)
        o=new('wtip_'+l,(s*m,wy,a-.03),'wing_'+l)
        if shape=='doigts':
            o.poly((0,wy,0),(s,0,0),(0,0,1),[(m-.01,a-.055),(.70,a-.045),(.74,a+C*.55),(m-.01,a+C*.86)],.009,f1)
            for i in range(6): e=(.985-.035*i,a-.03+.058*i+.012*i*i*.4);d=(.70,a-.035+.030*i);v=(e[1]-d[1])/(e[0]-d[0]);o.poly((0,wy,0),(s,0,0),(0,0,1),[(d[0]-.04,d[1]-.012-.04*v),(e[0]-.03,e[1]-.014),(e[0],e[1]),(e[0]-.03,e[1]+.012),(d[0]-.04,d[1]+.018-.04*v)],.008,tipc)
        elif shape=='pointu': o.poly((0,wy,0),(s,0,0),(0,0,1),[(m-.01,a-.055),(.66,a-.03),(.86,a+.05),(1.,a+.13),(.90,a+.12),(.72,a+C*.60),(.58,a+C*.78),(m-.01,a+C*.86)],.009,f1)
        else: o.poly((0,wy,0),(s,0,0),(0,0,1),[(m-.01,a-.055),(.70,a-.045),(.88,a+.0),(.985,a+.07),(.97,a+.13),(.88,a+C*.66),(.70,a+C*.84),(m-.01,a+C*.86)],.009,f1)
        o.cap((s*m,wy+.004,a-.035),(s*.72,wy+.002,a-.02),.016,.008,c,hard=True)
        lx=r*.45;k=legl;g=new('thigh_'+l,(s*lx,-r*.55,L*.04),'body');g.ell((s*lx,-r*.72,L*.04),(r*.30,r*.42,r*.36),c);ky=-r*.80-k*.42
        g.cap((s*lx,-r*.8,L*.04),(s*lx,ky,L*.04+.02),.014,.012,legc);u=new('shin_'+l,(s*lx,ky,L*.04+.02),'thigh_'+l);fy=-r*.80-k;u.cap((s*lx,ky,L*.04+.02),(s*lx,fy,L*.04),.012,.011,legc)
        for d in(-1,0,1): u.cap((s*lx,fy,L*.04),(s*lx+d*.035,fy-.006,L*.04-.062),.011,.007,legc)
        u.cap((s*lx,fy,L*.04),(s*lx,fy-.006,L*.04+.04),.011,.007,legc)
    return P
def feathers(a,b,S,ax=0,w=.03,end=None):
    a,b=A(a),A(b)
    def f(P,h):
        c=np.where((np.floor(P[:,ax]/S/w+.5).astype(int)%2==0)[:,None],a,mix(a,b,.45))
        if end: c=np.where((h>.72)[:,None],A(end),c)
        return c
    f.aux=1;return f
def feathers2(wing,body,tip,S,C):
    w,b,t=A(wing),A(body),A(tip)
    def f(P,h):
        x=np.abs(P[:,0])/S;k=(np.floor(x/.030).astype(int)%2==0);c=np.where(k[:,None],w,w*.84);z=P[:,2]/S
        lead=noise3(P/S,.05,3)*.05;zm=z.min();c=np.where((z<zm+.07+lead)[:,None],b*.92,c);c=np.where((x>.70+lead)[:,None],t,c);c=np.where((h>.86)[:,None]&(x<.7)[:,None],t*.6+w*.4,c);return c
    f.aux=1;return f
# --------------------------------------------------------------------------------------------- poissons
def fish(L,prof,base,belly,dark,fin,pat='back',seed=1,eye='#f3d34a',dors=(),anal=(),caud=('fourche',.13,.14),pect=(.12,.05,-.03),snout=None,feat=(),lo=-.35,ps=1.,er=.016,paint=None,ez=None,p=2.1,fr=None):
    """prof : (t 0 museau..1 pedoncule, y, demi-largeur, haut, bas) en longueurs ; nageoires en polygones (t,h)"""
    S=L;P,new=rig(S,.01);Z=lambda t:-.42+t*.72;c=hide(base,belly,dark,S,pat,seed,ps,lo=lo,fine=.9) if paint is None else paint(S,Z)
    st=sorted([(Z(t),y,w,u,d) for t,y,w,u,d in prof]);I=lambda z,i:np.interp(z,[q[0] for q in st],[q[i] for q in st]);zt=Z(.68);fr=fr or mix(fin,dark,.4);fc=rays(fin,fr,S,.024)
    b=new('body',(0,0,0));cut=[q for q in st if q[0]<zt]+[(zt+.02,)+tuple(I(zt+.02,i) for i in range(1,5))]
    b.loft(cut,c,p=p,sm=.03)
    t=new('tail1',(0,I(zt,1),zt),'body');t.loft([(zt-.03,)+tuple(I(zt-.03,i)*(.96 if i>1 else 1) for i in range(1,5))]+[(zt+.001,)+tuple(I(zt+.001,i) for i in range(1,5))]+[q for q in st if q[0]>zt]+[(Z(1)+.02,I(9,1),I(9,2),I(9,3),I(9,4))],c,p=p,sm=.03)
    ze=Z(1);u=new('tail2',(0,I(ze,1),ze),'tail1');k,cl,ch=caud[:3];cb=caud[3] if len(caud)>3 else ch;y=I(ze,1);r=I(ze,3)
    u.loft([(ze-.02,y,I(ze,2)*.8,r*.9,r*.9),(ze+.03,y,I(ze,2)*.5,r*.9,r*.9)],c)
    V={'fourche':[(-.01,-r),(-.01,r),(cl*.35,ch*.55),(cl,ch),(cl*.80,ch*.45),(cl*.52,0),(cl*.80,-cb*.45),(cl,-cb),(cl*.35,-cb*.55)],'lune':[(-.01,-r),(-.01,r),(cl*.30,ch*.55),(cl*.95,ch),(cl*.55,ch*.42),(cl*.36,0),(cl*.55,-cb*.42),(cl*.95,-cb),(cl*.30,-cb*.55)],
       'carre':[(-.01,-r),(-.01,r),(cl*.5,ch*.85),(cl*.95,ch),(cl*.9,0),(cl*.95,-cb),(cl*.5,-cb*.85)],'rond':[(-.01,-r),(-.01,r),(cl*.4,ch*.9),(cl*.8,ch*.85),(cl,ch*.35),(cl,-cb*.35),(cl*.8,-cb*.85),(cl*.4,-cb*.9)]}[k]
    u.poly((0,y,ze),(0,0,1),(0,1,0),V,.008,fc if 'cernee' not in feat else ramp([dark,fin,fin,fin]))
    def ribbon(F,sg):
        zs=[Z(a) for a,_ in F];lo_=[(zz,(I(zz,1)+sg*I(zz,3 if sg>0 else 4)*.8)) for zz in zs[::-1]]
        for part,m in((b,lambda zz:zz<=zt+.01),(t,lambda zz:zz>=zt-.01)):
            up=[(zz,I(zz,1)+sg*(I(zz,3 if sg>0 else 4)*.98+hh)) for zz,(_,hh) in zip(zs,F)]
            if all(m(q[0]) for q in up): part.poly((0,0,0),(0,0,1),(0,1,0),up+lo_,.007,fc);return
        b.poly((0,0,0),(0,0,1),(0,1,0),up+lo_,.007,fc)
    for F in dors: ribbon(F,1)
    for F in anal: ribbon(F,-1)
    pl,pw,py=pect;zp=Z(.34);wx=I(zp,2)
    for s,l in((-1,'L'),(1,'R')):
        f=new('fin_f'+l,(s*wx*.8,py,zp),'body');f.poly((s*wx*.75,py,zp),(0,.25,1),(s,-.45,.35),[(-.01,0),(.0,pl*.7),(pw*.6,pl),(pw*1.1,pl*.8),(pw*1.0,0)],.007,fc)
        g=I(Z(.60),4);b.poly((s*.012,I(Z(.55),1)-g*.85,Z(.52)),(0,0,1),(s*.45,-1,.3),[(0,0),(.015,pl*.45),(.045,pl*.5),(.05,0)],.006,fc)
        ze_=Z(ez or .13);ex=I(ze_,2);yy=I(ze_,1)+I(ze_,3)*.30
        b.dab((s*ex,yy,ze_),(ex*.5,er*1.9,er*1.9),mix(dark,base,.3));b.ell((s*ex*.90,yy,ze_),(max(er*.7,ex*.22),er,er),eye,1 if 'lure' in feat else 0,hard=True);b.box((s*(ex*.90+er*.45),yy,ze_),(er*.6,er*.5,er*.5),BLACK)
        zz=Z(.27);b.poly((s*I(zz,2)*.9,I(zz,1),zz),(0,1,0),(s*.05,0,1),[(-I(zz,4)*.55,-.004),(-I(zz,4)*.4,.012),(0,.02),(I(zz,3)*.4,.012),(I(zz,3)*.55,-.004)],.009,mix(base,dark,.45),mode='paint',hard=False)
        b.dab((s*I(Z(.05),2),I(Z(.05),1)-I(Z(.05),4)*.42,Z(.06)),(.05,.006,.035),MOUTH)
    if snout: b.cap((0,I(Z(0),1),Z(.04)),(0,I(Z(0),1)+.005,Z(0)-snout),.018,.004,dark,hard=True)
    if 'teeth' in feat:
        for i in range(5):
            for s in(-1,1): zz=Z(.03+.03*i);b.cap((s*I(zz,2)*.75,I(zz,1)-I(zz,4)*.35,zz),(s*I(zz,2)*.75,I(zz,1)-I(zz,4)*.35-(-.028 if i%2 else .034),zz),.0065,.003,T,hard=True)
    if 'lure' in feat: b.tube([(0,I(Z(.16),3)*.9,Z(.16)),(0,.20,Z(.02)),(0,.21,Z(-.12)),(0,.15,Z(-.17))],[.010,.008,.007,.007],dark,hard=True);b.ell((0,.14,Z(-.175)),(.026,.026,.026),'#8ff7ff',1,hard=True)
    return P
def shark():
    L=3.2;S=L;base,belly,dark='#66757f','#e9edee','#39454e';P,new=rig(S,.012);c=hide(base,belly,dark,S,'plain',5,1.,lo=-.18,fine=.7)
    st=[(-.46,.012,.012,.010,.010),(-.42,.010,.038,.026,.028),(-.34,.004,.066,.048,.052),(-.22,0,.080,.070,.074),(-.08,0,.082,.078,.082),(.06,0,.066,.064,.066),(.20,0,.042,.044,.044),(.32,.002,.024,.026,.026),(.38,.004,.016,.020,.020)]
    b=new('body',(0,0,0));b.loft([q for q in st if q[0]<.1]+[(.12,0,.055,.056,.057)],c)
    b.poly((0,0,0),(0,0,1),(0,1,0),[(-.12,.06),(-.03,.13),(.03,.185),(.055,.185),(.04,.13),(.05,.05)],.012,tone(mix(base,dark,.4),S),th2=.006)
    t=new('tail1',(0,0,.10),'body');t.loft([(.06,0,.064,.062,.064)]+[q for q in st if q[0]>.1 and q[0]<.25]+[(.24,0,.035,.038,.038)],c);t.poly((0,0,0),(0,0,1),(0,1,0),[(.17,.03),(.215,.065),(.225,.06),(.22,.03)],.007,dark);t.poly((0,0,0),(0,0,1),(0,1,0),[(.16,-.03),(.205,-.07),(.215,-.06),(.21,-.03)],.007,dark)
    t2=new('tail2',(0,0,.23),'tail1');t2.loft([(.20,0,.040,.042,.042)]+[q for q in st if q[0]>.25],c);t2.poly((0,0,0),(0,0,1),(0,1,0),[(.34,-.02),(.33,.02),(.40,.08),(.50,.175),(.53,.18),(.47,.08),(.43,.01),(.465,-.075),(.455,-.085),(.39,-.05)],.008,tone(mix(base,dark,.4),S))
    for s,l in((-1,'L'),(1,'R')):
        f=new('fin_f'+l,(s*.065,-.035,-.14),'body');f.poly((s*.055,-.032,-.16),(0,0,1),(s,-.38,.0),[(-.01,0),(.06,.12),(.115,.21),(.13,.21),(.115,.10),(.105,0)],.009,ramp([base,base,base,dark]),th2=.006)
        b.poly((s*.03,-.055,.05),(0,0,1),(s*.6,-1,0),[(0,0),(.03,.05),(.05,.055),(.05,0)],.006,dark)
        for i in range(5): b.scar((s*.080,.030,-.235+i*.020),(s*.080,-.030,-.228+i*.020),.0045,'#27313a')
        b.box((s*.060,.020,-.345),(.014,.014,.014),'#c8d4da',1);b.box((s*.066,.020,-.350),(.008,.008,.008),BLACK);b.box((s*.022,-.012,-.435),(.006,.005,.008),BLACK)
        b.scar((s*.07,.045,-.29),(s*.08,.01,-.25),.005)
        for i in range(8): x=s*(.012+.0055*i);z=-.415+.0105*i;b.cap((x,-.034-.0012*i,z),(x,-.056-.0012*i,z+.003),.006,.002,T,hard=True)
    b.dab((0,-.045,-.385),(.042,.022,.045),MOUTH)
    j=new('jaw',(0,-.040,-.315),'body');j.loft([(-.31,-.052,.052,.010,.014),(-.36,-.054,.044,.010,.012),(-.40,-.050,.022,.008,.008)],belly);j.loft([(-.32,-.045,.035,.006,.006),(-.385,-.045,.02,.006,.006)],MOUTH,mode='paint')
    for s in(-1,1):
        for i in range(6): j.cap((s*(.016+.0055*i),-.046,-.395+.012*i),(s*(.016+.0055*i),-.030,-.393+.012*i),.005,.002,T,hard=True)
    return P
def marine(L,base,belly,dark,neck=False,seed=1):
    S=L;P,new=rig(S,.012);c=hide(base,belly,dark,S*.55,'mottle' if neck else 'stripes',seed,.9,lo=-.25,fine=.55);b=new('body',(0,0,0))
    if neck: st=[(-.20,.006,.028,.030,.030),(-.15,.004,.055,.045,.050),(-.06,0,.095,.062,.068),(.05,0,.098,.062,.066),(.14,0,.066,.045,.048),(.20,0,.036,.030,.030)]
    else: st=[(-.24,.004,.050,.046,.050),(-.18,.004,.064,.058,.064),(-.06,0,.080,.070,.078),(.06,0,.070,.064,.068),(.14,0,.054,.054,.054),(.19,0,.044,.046,.046)]
    b.loft(st,c);top=lambda z:np.interp(z,[q[0] for q in st],[q[1]+q[3] for q in st])
    for z in np.arange(-.20,.17,.022): b.cap((0,top(z)-.008,z),(0,top(z)+.009,z+.010),.006,.003,dark,hard=True)
    for i in range(3): s=1 if i%2 else -1;b.scar((s*.075,.03,-.10+.05*i),(s*.08,-.02,-.07+.05*i),.0035)
    par='body'
    if neck:
        n=new('neck',(0,.006,-.18),'body');n.tube([(0,.004,-.15),(0,.012,-.22),(0,.032,-.29),(0,.036,-.30)],[.040,.029,.022,.0215],c);n2=new('neck2',(0,.032,-.285),'neck');n2.tube([(0,.030,-.28),(0,.055,-.35),(0,.085,-.415)],[.022,.019,.017],c);par,z,y,f='neck2',-.415,.087,.135
        U=[(-.12,.10,-.10,.10),(.05,.17,-.13,.155),(.25,.18,-.10,.165),(.5,.11,-.06,.12),(.8,.07,-.05,.085),(1,.01,-.03,.03)];Lw=[(.05,-.08,-.17,.12),(.3,-.08,-.18,.14),(.6,-.055,-.13,.10),(.93,-.05,-.10,.05)];et,ey,nt=.24,.10,11
    else:
        z,y,f=-.225,.004,.235;U=[(-.10,.19,-.18,.20),(.05,.22,-.17,.235),(.22,.215,-.12,.235),(.4,.165,-.07,.185),(.7,.11,-.055,.125),(.92,.075,-.05,.085),(1,.02,-.03,.035)];Lw=[(.02,-.09,-.22,.18),(.2,-.11,-.235,.20),(.5,-.065,-.17,.15),(.8,-.05,-.13,.10),(.95,-.05,-.10,.05)];et,ey,nt=.24,.125,11
    X=lambda t:z-t*f;up=lambda t,i:np.interp(t,[q[0] for q in U],[q[i] for q in U])*f;lw=lambda t,i:np.interp(t,[q[0] for q in Lw],[q[i] for q in Lw])*f
    h=new('head',(0,y,z),par);h.loft([(X(t),y+(a+d)/2*f,w*f,(a-d)/2*f,(a-d)/2*f) for t,a,d,w in U],hide(base,mix(base,belly,.6),dark,S*.3,'mottle',seed+1,.9,lo=-.6,fine=1.),p=2.5,sm=.03);h.loft([(X(t),y+up(t,2)+.003,up(t,3)*.72,.004,.006) for t in(.3,.6,.9)],MOUTH,p=3,mode='paint')
    j=new('jaw',(0,y+up(.05,2),X(.03)),'head');j.loft([(X(t),y+(a+d)/2*f,w*f*.94,(a-d)/2*f,(a-d)/2*f) for t,a,d,w in Lw],hide(belly,belly,base,S*.3,'mottle',seed),p=2.5,sm=.03);j.loft([(X(t),y+lw(t,1)-.001,lw(t,3)*.66,.004,.005) for t in(.12,.5,.85)],MOUTH,p=3,mode='paint');j.loft([(X(t),y+lw(t,1)+.001,lw(t,3)*.35,.004,.005) for t in(.15,.4,.68)],GUM,hard=True)
    r=.030*f
    for s in(-1,1):
        ex=up(et,3);yy=y+ey*f;h.dab((s*ex,yy,X(et)),(ex*.4,r*2.4,r*2.6),mix(dark,'#000000',.4));h.box((s*ex*.94,yy,X(et)),(r*.8,r,r*1.2),'#ff4422' if not neck else '#ffe04a',1);h.box((s*ex*1.0,yy,X(et)),(r*.8,r*1.02,r*.36),BLACK);h.cap((s*ex*.86,yy+r*2.5,X(et-.08)),(s*ex*.86,yy+r*1.4,X(et+.12)),r*1.1,r*.7,dark,hard=True);h.box((s*up(.9,3)*.5,y+up(.9,1)-.004,X(.88)),(r*.6,r*.5,r*.9),BLACK)
        for i in range(nt):
            t=.32+.62*i/(nt-1);k=(.085 if not neck else .11)*f*(1 if i%2 else .65);h.cap((s*up(t,3)*.87,y+up(t,2)+.003,X(t)),(s*up(t,3)*.9,y+up(t,2)-k,X(t)+.002),.016*f,.006*f,T,hard=True)
            if i<nt-1: j.cap((s*lw(t+.03,3)*.80,y+lw(t+.03,1)-.002,X(t+.03)),(s*lw(t+.03,3)*.82,y+lw(t+.03,1)+k*.85,X(t+.03)+.002),.015*f,.006*f,T,hard=True)
    # palettes
    for s,l in((-1,'L'),(1,'R')):
        for zz,q,k in((-.115,'f',1.),(.105,'b',.82 if not neck else .95)):
            K=k*(.17 if not neck else .20);x=np.interp(zz,[a[0] for a in st],[a[2] for a in st])*.8;w=new('fin_%s%s'%(q,l),(s*x,-.022,zz),'body')
            w.poly((s*(x-.015),-.020,zz-.02),(0,0,1),(s,-.30,.42),[(-.006,0),(.0,K*.55),(.016,K*.95),(.026,K),(.040,K*.86),(.056,K*.45),(.052,0)],.010,ramp([base,mix(base,dark,.5),dark,dark]),th2=.004);w.ell((s*x,-.022,zz+.003),(.026,.020,.030),c)
    # queue
    if neck: pz=[.17,.25,.33,.41,.50];R=lambda u:max(1-u,0)**1.0*.034+.004
    else: pz=[.16,.26,.36,.46,.60];R=lambda u:max(1-u,0)**.9*.045+.006
    for i in range(4):
        t=new('tail%d'%(i+1),(0,0,pz[i]),'body' if i==0 else 'tail%d'%i);tu=lambda zz:(zz-pz[0])/(pz[4]-pz[0]);t.loft([(zz,0,R(max(tu(zz),0))*(.8 if not neck else .95),R(max(tu(zz),0)),R(max(tu(zz),0))) for zz in np.linspace(pz[i]-.018,pz[i+1]+.002,5)],c);r=R(tu(pz[i]))
        if i: t.ell((0,0,pz[i]),(r*.85,r,r),c)
        for zz in np.arange(pz[i],pz[i+1]-.01,.022): t.cap((0,R(tu(zz))*.8,zz),(0,R(tu(zz))+.008,zz+.010),.005,.003,dark,hard=True)
        if i==3:
            if neck: t.poly((0,0,0),(0,0,1),(0,1,0),[(.41,0),(.46,.035),(.50,.03),(.52,0),(.49,-.022),(.45,-.02)],.004,dark)
            else: t.poly((0,0,0),(0,0,1),(0,1,0),[(.44,.0),(.49,.045),(.545,.115),(.565,.115),(.555,.045),(.60,-.03),(.625,-.075),(.61,-.08),(.55,-.055),(.48,-.025)],.005,rays(mix(base,dark,.5),dark,S,.012))
    return P
# --------------------------------------------------------------------------------------------- dodo, joueur
def dodo():
    P,new=rig(1.,.03);c=hide('#8f8a86','#d6d0c6','#5f5a58',.8,'plain',2,1.,lo=-.45,fine=1.1)
    b=new('body',(0,.42,0));b.loft([(.27,.46,.05,.05,.05),(.18,.45,.13,.11,.13),(.03,.43,.19,.155,.18),(-.12,.43,.18,.15,.175),(-.22,.46,.11,.11,.12),(-.27,.48,.05,.06,.06)],c)
    rng=np.random.RandomState(3)
    for i in range(70):
        a,z=rng.uniform(-1.9,1.9),rng.uniform(-.18,.2);r=.95*(1-(z/.30)**2)**.5;p=np.array([math.sin(a)*.19*r,.43+math.cos(a)*.155*r,z]);b.cap(p,p+[math.sin(a)*.006,-.012,.032],.013,.007,'#a39e98' if i%3 else '#77726e',hard=True)
    n=new('neck',(0,.52,-.19),'body');n.tube([(0,.48,-.16),(0,.58,-.235),(0,.70,-.245)],[.09,.062,.054],c)
    h=new('head',(0,.70,-.245),'neck');h.k=.015;h.loft([(-.17,.755,.04,.045,.05),(-.24,.765,.075,.075,.075),(-.31,.755,.066,.062,.06),(-.36,.745,.04,.045,.04)],tone('#c2b8aa',1,.07));h.dab((0,.80,-.18),(.09,.09,.05),'#8f8a86')
    h.tube([(0,.745,-.33),(0,.755,-.42),(0,.735,-.50),(0,.685,-.525)],[.042,.036,.036,.012],hornc('#dcae48',1,-.44,-.56),hard=True,sx=.8)
    for s in(-1,1): h.ell((s*.066,.785,-.295),(.012,.022,.022),'#e8d9b8',hard=True).box((s*.076,.785,-.297),(.010,.012,.012),'#141210').box((s*.024,.765,-.405),(.010,.007,.016),BLACK).cap((s*.062,.812,-.275),(s*.060,.806,-.33),.010,.007,'#8a7c6c',hard=True)
    j=new('jaw',(0,.715,-.32),'head');j.cap((0,.712,-.325),(0,.706,-.475),.026,.017,'#b58c34',hard=True)
    t=new('tail1',(0,.52,.23),'body')
    for d in range(-2,3):
        for k in(0,1): t.tube([(d*.012,.50,.20),(d*.030,.60+.02*k,.27+.03*k),(d*.055,.62+.02*k-.02*abs(d),.35+.03*k),(d*.065,.57,.38+.03*k)],[.022,.022,.018,.010],'#f1ede4' if (d+k)%2 else '#d9d3c6',hard=True)
    for s,l in((-1,'L'),(1,'R')):
        w=new('wing_'+l,(s*.17,.50,-.06),'body');w.ell((s*.185,.47,-.02),(.032,.075,.08),'#6d6866')
        for i in range(5): w.cap((s*.195,.48-.02*i,.0),(s*.205,.45-.025*i,.115-.012*i),.018,.009,'#e9e3d6' if i>2 else '#7d7875',hard=True)
        lg=tone('#d9a441',1,.10);g=new('thigh_'+l,(s*.09,.32,0),'body');g.ell((s*.09,.30,0),(.052,.075,.065),c).cap((s*.09,.27,0),(s*.09,.16,.02),.030,.024,lg);u=new('shin_'+l,(s*.09,.16,.02),'thigh_'+l);u.cap((s*.09,.16,.02),(s*.09,.035,0),.025,.022,lg)
        for d in(-1,0,1): u.tube([(s*.09,.03,0),(s*.09+d*.035,.028,-.06),(s*.09+d*.055,.014,-.11)],[.020,.017,.012],lg).cap((s*.09+d*.055,.014,-.11),(s*.09+d*.060,.008,-.128),.009,.005,CLAW,hard=True)
        u.cap((s*.09,.025,0),(s*.09,.014,.055),.016,.010,lg)
    return P
def human():
    """explorateur, 1,8 m. Tissu de la veste teintable (code .5, teinte par defaut posee par le rig)."""
    P,new=rig(1.,.02);sk='#eab084';cl='#dcdcdc';cloth=cl;pants='#6f5a3a';pd='#56452c';le='#7d4a24';ld='#3f2817';met='#d6b04a'
    b=new('body',(0,.95,0))
    # veste : buste en V, poches, col, coutures
    st=lambda y,w,d,z=0:(y,w,d,z)
    def torso(rows,col,code,p=3.2,grow=0):
        R=np.array(sorted(rows),float)
        def f(G):
            y=np.clip(G[...,1],R[0,0],R[-1,0]);w,d,z=[np.interp(y,R[:,0],R[:,i])+(grow if i<3 else 0) for i in(1,2,3)];q=(np.abs(G[...,0]/w)**p+np.abs((G[...,2]-z)/d)**p)**(1/p);return np.maximum((q-1)*np.minimum(w,d),np.abs(G[...,1]-y)*1e3-1e-4),G[...,1]
        m=R[:,1].max()+grow;return b.fn((-m,R[0,0],-m),(m,R[-1,0],m),f,col,code)
    torso([(.985,.150,.100,0),(1.0,.155,.105,0),(1.12,.165,.110,0),(1.28,.195,.122,0),(1.39,.200,.115,0),(1.44,.150,.095,.005),(1.475,.080,.070,.01)],cloth,.5)
    torso([(.86,.158,.112,0),(.93,.160,.110,0),(.975,.158,.108,0)],pants,0)
    torso([(.965,.166,.118,0),(1.005,.166,.118,0)],ld,0);b.box((0,.985,-.120),(.030,.024,.012),met).box((0,.985,-.128),(.016,.011,.010),ld)
    b.box((0,1.22,-.118),(.007,.20,.012),'#8f8f8f',.5)
    for i in range(5): b.box((.0,1.06+.075*i,-.130),(.009,.009,.006),met)
    for s in(-1,1):
        b.box((s*.095,1.285,-.118),(.044,.040,.014),'#c2c2c2',.5).box((s*.095,1.318,-.122),(.047,.011,.014),'#a9a9a9',.5).box((s*.095,1.310,-.136),(.007,.007,.005),met)
        b.box((s*.055,1.435,-.085),(.036,.020,.022),'#c2c2c2',.5)
        b.tube([(s*.115,1.05,.10),(s*.135,1.25,.125),(s*.12,1.435,.06),(s*.115,1.42,-.07),(s*.125,1.30,-.125),(s*.150,1.10,-.085),(s*.160,1.06,.05)],[.017]*7,ld,hard=True)   # bretelles
    # foulard
    b.tube([(-.075,1.455,.02),(0,1.462,-.085),(.075,1.455,.02),(0,1.462,.075),(-.075,1.455,.02)],[.026]*5,'#b8432f',hard=True);b.cap((.02,1.44,-.10),(.045,1.35,-.135),.022,.012,'#a23827',hard=True).cap((-.01,1.44,-.10),(-.005,1.37,-.135),.020,.011,'#c04d37',hard=True)
    # sac a dos, couverture roulee, gourde, couteau
    b.box((0,1.20,.185),(.135,.170,.066),le).box((0,1.345,.180),(.142,.032,.074),tone('#7d5432',1,.08)).box((0,1.115,.258),(.088,.062,.018),tone('#7d5432',1,.08)).box((0,1.170,.262),(.092,.012,.020),ld)
    for s in(-1,1): b.box((s*.070,1.255,.254),(.011,.11,.006),ld).box((s*.070,1.235,.261),(.015,.015,.006),met).box((s*.148,1.14,.185),(.018,.075,.045),ld)
    b.cap((-.155,1.425,.185),(.155,1.425,.185),.052,.052,tone('#7f8f56',1,.09,8),hard=True)
    for s in(-1,1): b.cap((s*.09,1.425,.185),(s*.105,1.425,.185),.057,.057,ld,hard=True);b.cap((s*.150,1.425,.185),(s*.160,1.425,.185),.030,.030,'#5f6d3e',hard=True)
    b.cap((-.178,.90,.03),(-.178,.99,.03),.040,.036,tone('#8d9aa0',1,.08),hard=True).cap((-.178,1.0,.03),(-.178,1.03,.03),.016,.016,ld,hard=True)
    b.box((.172,.90,.035),(.012,.075,.020),ld).box((.174,1.0,.035),(.013,.034,.014),'#c9b48a')
    # tete : bonne bouille ronde, grands yeux, sourire, tignasse
    h=new('head',(0,1.475,.0),'body');h.k=.02;h.soin=4.5;ck='#4a2c18';hr='#5a361d';hl='#6d4425'
    h.cap((0,1.44,.01),(0,1.56,.005),.052,.055,'#d99a6c').ell((0,1.672,.004),(.112,.118,.114),'#eab084').ell((0,1.606,-.020),(.090,.076,.090),'#eab084').ell((0,1.560,-.055),(.050,.034,.046),'#eab084')
    h.ell((0,1.632,-.122),(.021,.018,.022),'#e79a72',hard=True)                                     # nez
    h.tube([(-.044,1.594,-.106),(-.020,1.580,-.117),(.020,1.580,-.117),(.044,1.594,-.106)],[.006,.008,.008,.006],'#8c3f32',hard=True)
    for s in(-1,1):
        h.ell((s*.112,1.640,.012),(.016,.032,.024),'#eab084',hard=True).ell((s*.123,1.640,.006),(.008,.018,.013),'#cf8762',hard=True);h.dab((s*.066,1.610,-.088),(.022,.015,.03),'#ee9478')
        h.ell((s*.043,1.660,-.104),(.020,.024,.012),'#4d9ad0',hard=True).ell((s*.040,1.660,-.116),(.012,.014,.008),BLACK,hard=True)
        h.tube([(s*.020,1.709,-.110),(s*.045,1.717,-.105),(s*.072,1.705,-.090)],[.0085,.0105,.006],ck,hard=True)
        h.tube([(s*.108,1.735,.0),(s*.113,1.690,-.012),(s*.108,1.655,-.014)],[.022,.018,.008],hr,hard=True)
    h.ell((0,1.728,.022),(.120,.086,.116),hr,hard=True).ell((0,1.672,.066),(.110,.104,.066),hr,hard=True)
    for x,e,y,z,c in((-.075,-.098,1.716,-.074,hr),(-.045,-.066,1.730,-.106,hl),(-.010,-.022,1.734,-.118,hr),(.030,.034,1.738,-.116,hl),(.066,.092,1.722,-.086,hr)): h.tube([(x*.7+.02,1.788,-.030),(x+.01,1.792,-.082),(e,y,z)],[.034,.032,.009],c,hard=True)
    h.tube([(-.02,1.800,.020),(.012,1.838,.004),(.050,1.846,-.024)],[.030,.021,.006],hl,hard=True).tube([(-.05,1.795,.035),(-.045,1.828,.030),(-.066,1.846,.020)],[.026,.018,.005],hr,hard=True)
    for x in(-.06,0,.06): h.tube([(x*.8,1.66,.118),(x,1.605,.112),(x*1.15,1.560,.088)],[.034,.028,.010],hr if x else hl,hard=True)
    for s,l in((-1,'L'),(1,'R')):
        x=s*.232;a=new('arm_'+l,(s*.215,1.385,0),'body');a.ell((s*.222,1.385,0),(.062,.066,.070),cloth,.5).tube([(s*.225,1.38,0),(x,1.27,.004),(x,1.13,.006)],[.060,.054,.048],cloth,.5)
        a.box((x+s*.052,1.30,.0),(.006,.028,.024),'#b8432f')
        f=new('fore_'+l,(x,1.13,.006),'arm_'+l);f.ell((x,1.13,.006),(.049,.049,.049),cloth,.5).tube([(x,1.13,.006),(x,1.055,.002)],[.049,.050],cloth,.5).cap((x,1.050,.002),(x,1.035,.002),.055,.055,'#b5b5b5',.5,hard=True).tube([(x,1.04,.002),(x,.90,-.006)],[.040,.031],sk)
        gl=tone('#4b3322',1,.1,7);f.cap((x,.915,-.005),(x,.895,-.006),.037,.037,ld,hard=True).ell((x,.855,-.010),(.026,.046,.040),gl)
        for i in range(4): f.tube([(x,.825,-.040+.019*i),(x-s*.006,.790,-.042+.019*i),(x-s*.018,.768,-.040+.019*i)],[.0105,.010,.009],gl if i in(0,3) else sk)
        f.tube([(x-s*.008,.87,-.045),(x-s*.016,.835,-.062)],[.012,.010],gl)
        lx=s*.088;g=new('thigh_'+l,(lx,.90,0),'body');g.ell((lx,.895,0),(.082,.075,.092),pants).tube([(lx,.89,0),(lx,.70,-.004),(lx,.50,0)],[.086,.077,.062],pants);g.box((lx+s*.072,.70,.005),(.014,.055,.045),pd).box((lx+s*.074,.748,.005),(.016,.012,.048),'#6b5b42')
        q=new('shin_'+l,(lx,.50,0),'thigh_'+l);q.ell((lx,.50,0),(.063,.064,.064),pants).tube([(lx,.50,0),(lx,.38,.012),(lx,.28,.004)],[.062,.062,.052],pants);q.ell((lx,.505,-.052),(.040,.046,.018),pd,hard=True)
        q.tube([(lx,.31,.004),(lx,.18,.006),(lx,.09,.0)],[.062,.054,.054],le).cap((lx,.315,.004),(lx,.300,.004),.066,.066,ld,hard=True).loft([(.070,.070,.044,.045,.055),(.0,.075,.050,.050,.060),(-.08,.060,.052,.036,.045),(-.150,.050,.040,.022,.035)],le,p=2.6,cx=lx)
        q.box((lx,.013,-.035),(.052,.013,.112),'#241911')
        for i in range(4): q.box((lx,.13+.045*i,-.054-.0*i),(.026,.006,.008),'#c9b48a')
    return P
# --------------------------------------------------------------------------------------------- catalogue
def clownp(S,Z):
    def f(P,h):
        z=P[:,2]/S;w=.012*np.cos(h*2);c=np.repeat(A('#ff7a1a')[None],len(P),0);c[h>.55]=A('#e85f0c')
        for t,k in((.27,.050),(.55,.060),(.93,.035)):
            d=np.abs(z-w-Z(t));c[d<k+.014]=A('#17141a');c[d<k]=A('#fbf7ef')
        return c
    f.aux=1;return f
def chirp(S,Z):
    def f(P,h):
        z=P[:,2]/S;u=(z-Z(0))/.72;c=np.repeat(A('#1f55d8')[None],len(P),0);c[h<-.55]=A('#3f86ff');m=(np.abs(h-.25-.25*np.sin(u*4))<.30)&(u>.30)|((u>.12)&(u<.34)&(h>.35));c[m]=A('#0a1238');e=((u-.55)/.13)**2+((h-.28)/.22)**2<1;c[e]=A('#1f55d8');return c
    f.aux=1;return f
def papp(S,Z):
    def f(P,h):
        z=P[:,2]/S;u=(z-Z(0))/.72;c=np.repeat(A('#ffd93b')[None],len(P),0);c[(np.sin((u*1.0+h*.22)*26)>.55)&(u>.35)]=A('#f09a1a');c[h<-.6]=A('#fff3c0');c[np.abs(u-.15-.03*h)<.055]=A('#17141a');c[u<.05]=A('#fff3c0');c[u>.90]=A('#17141a');return c
    f.aux=1;return f
def angp(S,Z):
    def f(P,h):
        u=(P[:,2]/S-Z(0))/.72;c=np.repeat(A('#6b3fd6')[None],len(P),0);k=np.sin(u*30+np.abs(h)*3)>.1;c[k]=A('#58d6ff');c[u<.22]=A('#ffb03a');c[np.abs(u-.24)<.03]=A('#1c1240');c[u>.86]=A('#ffb03a');return c
    f.aux=1;return f
sal=[(0,-.004,.012,.012,.012),(.06,0,.034,.036,.036),(.18,.002,.052,.060,.062),(.38,.002,.060,.082,.086),(.60,.002,.050,.070,.072),(.82,.002,.028,.040,.040),(1,.002,.014,.026,.026)]
GROS=1.45 # version 0.4 : voxels plus gros, a taille egale
CREA={
# id:(fabrique, voxel)
'tyrannosaure':(theropod(3.1,'#6e4d31','#c9ab7c','#3a2618',kind='rex',hl=.66,arm=.42,fing=2,bulk=1.14,legr=1.12,feat=('plates','boss'),seed=3,eye='#ffb000',scars=3,ps=1.1),.0585),
'giganotosaure':(theropod(3.4,'#4a5262','#b0afa2','#1c2028',kind='giga',hl=.66,arm=.6,bulk=1.02,tail=1.1,feat=('spines','lacri'),seed=5,eye='#ff3b1f',scars=2,crestc='#7a2a22',pat='bands',long=1.06),.061),
'spinosaure':(theropod(2.8,'#4c6a5c','#c3c79c','#22382f',kind='spino',hl=.74,arm=1.05,neck=.95,legr=.85,long=1.16,tail=1.15,feat=('sail','paddle','ridge'),seed=7,crestc='#c8553d',eye='#ffe14d',scars=1),.052),
'carnotaure':(theropod(2.3,'#a23b2a','#dcb48c','#54180f',kind='carno',hl=.46,neck=1.1,arm=.32,bulk=.98,tail=1.15,legr=1.05,feat=('horns','plates','boss'),seed=9,eye='#ffee55',pat='mottle',ps=.8,scars=2),.046),
'allosaure':(theropod(2.4,'#94803e','#e0d3a0','#47401f',kind='allo',hl=.58,arm=.9,pat='stripes',feat=('lacri','plates'),seed=11,crestc='#b5422c',scars=1,ps=1.3),.046),
'velociraptor':(theropod(1.05,'#b5702c','#ead2a2','#3b2415',kind='raptor',hl=.54,arm=1.25,bulk=.80,tail=1.2,legr=.95,feat=('sickle','feathers','plume'),seed=13,crestc='#2f6f8f',eye='#d7ff3a'),.026),
'utahraptor':(theropod(1.6,'#434e59','#d5d9dc','#14181d',kind='raptor',hl=.56,arm=1.25,bulk=.94,tail=1.1,feat=('sickle','feathers','plume'),seed=15,crestc='#c63d3d',eye='#ff5a1f',scars=1,pat='bands',ps=.8),.036),
'dilophosaure':(theropod(1.5,'#4f8a3c','#e5d889','#1f4a2a',kind='raptor',hl=.54,neck=1.15,arm=1.05,bulk=.82,tail=1.15,feat=('crests','frill'),seed=17,crestc='#e0452f',pat='spots',eye='#ffef5a'),.034),
'compsognathe':(theropod(.45,'#7fae3f','#ece8a8','#33611f',kind='compy',hl=.50,neck=1.35,arm=1.,fing=2,bulk=.74,tail=1.35,legr=.9,seed=19,eye='#ffb52e',feat=('bristle',),crestc='#d9632a'),.0145),
'pachycephalosaure':(theropod(1.5,'#8a6d9b','#e2d4dc','#43304f',kind='pachy',hl=.46,neck=1.05,arm=.85,bulk=.98,tail=.95,feat=('dome','beak'),seed=21,horn='#e8b45a',pat='spots',eye='#ff7a2a'),.034),
'therizinosaure':(theropod(2.6,'#7a5f8a','#d9c6a5','#3c2b4a',kind='theri',hl=.36,neck=2.3,arm=1.55,bulk=1.16,tail=.72,chest=1.1,feat=('bigclaws','feathers','plume','beak'),seed=23,crestc='#3fb0a0',eye='#ffdc4a'),.054),
'baryonyx':(theropod(2.1,'#5b8fa8','#e8eef0','#27465a',kind='spino',hl=.68,neck=1.05,arm=1.15,feat=('ridge','thumb','spines'),seed=25,crestc='#cfe9f2',pat='bands',eye='#aef4ff'),.042),
'triceratops':(triceratops(),.052),'stegosaure':(stegosaure(),.050),'ankylosaure':(ankylosaure(),.042),'brachiosaure':(brachiosaure(),.092),'parasaurolophus':(parasaurolophus(),.044),
'pteranodon':(ptero(5.5,'#8d6b57','#e6d3b8','#4b3227','#b98d6a','#d64a2a','#e3c16a','pteranodon',2,'#ffdd33'),.040),
'quetzalcoatlus':(ptero(9,'#4e5a78','#dfe3ea','#252c42','#7785a8','#e8a53a','#e0d3b0','quetzal',4,'#ff4d2e'),.062),
'mosasaure':(marine(10,'#35586f','#d5dfe0','#17293a',seed=6),.072),
'plesiosaure':(marine(7,'#3f7f7a','#dbe8d2','#1f4744',neck=True,seed=8),.050),
'requin':(shark(),.030),
'mouette':(bird(1.1,'#f4f4f0','#ffffff','#3c4148','#aeb8c0','#22252a','#f0b429','#e8a13a',L=.62,fat=.86,head=.085,bk=(.095,.026,.7),tl=.13,tw=.085,shape='pointu',tailc='#ffffff',eye='#f4e27a',chord=.22),.013),
'perroquet':(bird(.9,'#d8262c','#d8262c','#7a1216','#2a7fdc','#1d4fc4','#2b2b2b','#4a4540',L=.66,fat=.92,head=.115,bk=(.085,.055,1.5),tl=.46,tw=.075,fan='pointe',shape='perroquet',tailc='#d8262c',bands='#2a7fdc',eyec='#f6ece0',eye='#f5e08a',legl=.10,chord=.27),.0125),
'corbeau':(bird(1.0,'#23252e','#2b2e38','#111217','#1d1f28','#14151b','#1a1a1c','#1a1a1a',L=.60,fat=.92,head=.095,bk=(.12,.034,.6),tl=.20,tw=.10,fan='pointe',shape='doigts',eye='#c9c9d0',chord=.27),.013),
'flamant':(bird(1.4,'#f48fa8','#ffc4d0','#d94f74','#f58aa4','#2a2024','#30262a','#e8728f',L=.46,fat=.90,head=.058,bk=(.085,.026,2.6),neckl=.44,legl=.62,tl=.08,tw=.06,shape='large',eye='#ffe07a',chord=.22),.0165),
'toucan':(bird(1.0,'#18181d','#1f1f26','#0e0e11','#24242c','#121216','#ff9e1f','#4f8fb0',L=.58,fat=.95,head=.110,bk=(.30,.060,.55),tl=.24,tw=.07,shape='large',mask='#f7f0d8',eyec='#ff8a1f',eye='#3aa0ff',legl=.10,chord=.25),.013),
'aigle':(bird(2.0,'#5a3c22','#6f4b2c','#2f1e10','#65452a','#2c1c10','#f2b51d','#f2b51d',L=.46,fat=.96,head=.066,bk=(.078,.032,1.8),tl=.17,tw=.105,shape='doigts',tailc='#f2ede2',mask='#f7f3ea',eye='#ffd84a',legl=.12,chord=.27),.021),
'colibri':(bird(.45,'#1fae7a','#e9f5ea','#0c5f49','#3f8f86','#2a4f58','#222222','#333333',L=.66,fat=.86,head=.13,bk=(.34,.020,0),tl=.22,tw=.10,fan='fourche',shape='pointu',mask='#12a071',eyec='#e0457b',legl=.05,chord=.22),.0068),
'chouette':(bird(1.2,'#b7a284','#f3ead6','#6b563b','#c2ab88','#8a7250','#3d3326','#cbb796',L=.50,fat=1.22,head=.140,bk=(.045,.026,2.0),tl=.13,tw=.09,shape='large',eyec='#f7efdd',eye='#ffc21a',legl=.09,chord=.29),.0155),
'saumon':(fish(.75,sal,'#c9705f','#f2dcd0','#7a3a3a','#a8503f',pat='spots',ps=.45,dors=[[(.42,0),(.45,.055),(.56,.045),(.60,.01)],[(.80,0),(.83,.022),(.87,.005)]],anal=[[(.72,0),(.75,.045),(.82,.01)]],caud=('carre',.11,.095)),.0095),
'truite':(fish(.6,[(t,y,w,u*.94,d*.94) for t,y,w,u,d in sal],'#8f9a5a','#f1e3b8','#3f4628','#a88a45',pat='spots',ps=.35,seed=4,dors=[[(.42,0),(.45,.055),(.56,.045),(.60,.01)],[(.80,0),(.83,.024),(.87,.005)]],anal=[[(.72,0),(.75,.045),(.82,.01)]],caud=('carre',.10,.085)),.0078),
'clown':(fish(.4,[(0,-.005,.02,.02,.02),(.07,0,.050,.060,.058),(.2,.002,.072,.105,.10),(.42,.002,.076,.130,.128),(.65,.002,.058,.105,.105),(.85,.002,.034,.060,.060),(1,.002,.020,.045,.045)],'#ff7a1a','#ff9a4a','#17141a','#ff8a26',fr='#ff7010',paint=clownp,dors=[[(.30,0),(.36,.045),(.50,.028),(.62,.055),(.74,.035),(.78,0)]],anal=[[(.60,0),(.64,.055),(.74,.035),(.78,0)]],caud=('rond',.15,.085),pect=(.12,.075,-.03),er=.022,feat=('cernee',)),.0064),
'chirurgien':(fish(.45,[(0,-.02,.012,.015,.015),(.06,-.01,.030,.055,.045),(.2,0,.044,.130,.120),(.45,0,.048,.165,.160),(.7,0,.036,.125,.120),(.88,0,.018,.055,.055),(1,0,.010,.028,.028)],'#1f55d8','#3a78f0','#0a1238','#ffd21f',fr='#ffd21f',paint=chirp,dors=[[(.18,0),(.24,.035),(.5,.042),(.75,.045),(.84,.0)]],anal=[[(.38,0),(.45,.035),(.72,.040),(.84,0)]],caud=('carre',.12,.115),pect=(.11,.05,-.02),er=.018),.0066),
'thon':(fish(1.3,[(0,-.004,.014,.014,.014),(.08,0,.048,.045,.048),(.22,0,.080,.082,.088),(.40,0,.088,.096,.100),(.60,0,.066,.070,.074),(.80,0,.032,.034,.034),(.93,0,.014,.014,.014),(1,0,.011,.012,.012)],'#2b4d78','#dfe6ea','#152a45','#e8c43a',fr='#c79a20',pat='back',lo=-.05,dors=[[(.30,0),(.33,.070),(.40,.030),(.48,.008)],[(.52,0),(.57,.095),(.585,.095),(.58,.03),(.62,.004)],[(.66,0),(.68,.018),(.70,.0)],[(.73,0),(.75,.016),(.77,.0)],[(.80,0),(.82,.014),(.84,.0)],[(.87,0),(.885,.012),(.90,0)]],anal=[[(.56,0),(.61,.090),(.625,.09),(.62,.03),(.65,.004)],[(.70,0),(.72,.016),(.74,0)],[(.78,0),(.80,.014),(.82,0)]],caud=('lune',.12,.150),pect=(.15,.03,.0),er=.013,eye='#e9edf0'),.0168),
'espadon':(fish(1.9,[(0,.0,.014,.014,.014),(.06,0,.036,.040,.038),(.18,.004,.056,.066,.064),(.36,.002,.060,.074,.076),(.60,0,.044,.054,.054),(.82,0,.022,.026,.026),(.95,0,.011,.012,.012),(1,0,.010,.011,.011)],'#33508c','#dbe4ee','#1b2c52','#24407a',pat='bands',ps=.5,lo=-.12,dors=[[(.16,0),(.19,.090),(.24,.150),(.36,.125),(.50,.115),(.62,.075),(.70,.0)],[(.86,0),(.885,.018),(.90,0)]],anal=[[(.66,0),(.70,.050),(.75,.0)]],caud=('lune',.12,.155),pect=(.13,.03,-.02),snout=.27,er=.013,eye='#e9edf0'),.021),
'piranha':(fish(.4,[(0,-.03,.024,.030,.040),(.06,-.01,.050,.075,.075),(.2,0,.064,.125,.125),(.42,.002,.066,.150,.155),(.65,.002,.048,.110,.115),(.86,.002,.024,.050,.050),(1,.002,.013,.032,.032)],'#5a6470','#d8372c','#2c323a','#a3231b',pat='spots',ps=.35,lo=-.12,dors=[[(.46,0),(.50,.070),(.60,.050),(.66,0)],[(.80,0),(.83,.02),(.86,0)]],anal=[[(.60,0),(.64,.050),(.80,.022),(.86,0)]],caud=('fourche',.12,.110),pect=(.10,.05,-.05),feat=('teeth',),er=.021,eye='#ff5a2a'),.0066),
'lanterne':(fish(.6,[(0,-.03,.045,.035,.070),(.07,-.01,.085,.085,.110),(.2,0,.108,.130,.140),(.40,0,.105,.130,.135),(.62,0,.066,.085,.085),(.84,0,.030,.042,.042),(1,0,.016,.028,.028)],'#3a2b45','#5a4468','#1d1426','#6b4e80',pat='mottle',ps=.6,dors=[[(.62,0),(.66,.055),(.76,.040),(.80,0)]],anal=[[(.62,0),(.66,.050),(.76,.035),(.80,0)]],caud=('rond',.13,.085),pect=(.09,.06,-.04),feat=('lure','teeth'),eye='#d6fff8',er=.020),.0098),
'papillon':(fish(.38,[(-.10,-.02,.008,.010,.010),(0,-.018,.012,.022,.018),(.07,-.008,.026,.065,.055),(.2,0,.038,.140,.130),(.45,0,.042,.180,.175),(.70,0,.032,.145,.140),(.88,0,.016,.060,.060),(1,0,.010,.034,.034)],'#ffd93b','#fff3b0','#17141a','#fff3c0',fr='#ffd93b',paint=papp,dors=[[(.22,0),(.27,.045),(.45,.040),(.72,.060),(.86,.0)]],anal=[[(.42,0),(.50,.035),(.72,.060),(.86,0)]],caud=('carre',.10,.075),pect=(.09,.045,-.02),er=.018),.0058),
'poisson_ange':(fish(.42,[(0,-.012,.012,.018,.018),(.07,-.004,.028,.065,.060),(.2,0,.042,.135,.130),(.45,0,.046,.170,.165),(.70,0,.034,.130,.125),(.88,0,.018,.055,.055),(1,0,.011,.034,.034)],'#a45ee0','#e8c8ff','#1c1240','#ffb03a',fr='#ff9ad5',paint=angp,dors=[[(.24,0),(.32,.035),(.60,.060),(.90,.190),(.93,.180),(.80,.06),(.84,.0)]],anal=[[(.45,0),(.52,.030),(.66,.060),(.92,.170),(.94,.155),(.80,.05),(.84,0)]],caud=('rond',.12,.085),pect=(.10,.05,-.02),er=.018),.0062),
'dodo':(dodo(),.0135),
'joueur':(human(),.0135),
}
# --- complements : chaque creatures_*.py ajoute ses especes a CREA (un fichier en cours d'ecriture n'empeche pas les autres)
if __name__=='creatures':
    CREA.update({_k:(_p,_v*GROS) for _k,(_p,_v) in CREA.items()})
    import glob as _gl,os as _os,importlib as _il,sys as _sy
    for _f in sorted(_gl.glob(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)),'creatures_*.py'))):
        try: _il.import_module(_os.path.basename(_f)[:-3])
        except Exception as _e: print('creatures.py : fichier ignore',_os.path.basename(_f),repr(_e),file=_sy.stderr)
    _b=_sy.modules['creatures_bipedes'] # dents nettes, calees sur la grille : il faut connaitre la taille des voxels
    for _P,_v in CREA.values():
        _b.VOX[0]=_v
        for _p in _P:
            if hasattr(_p,'rang'): _b.dents(_p,*_p.rang)
    # regard : paupiere froncee des predateurs, bonne tete des autres
    for _k,_n in dict(tortue=1.1,glyptodon=1.1,meiolania=1.3,raie_pastenague=1.3,sinosauropteryx=1.3,ammonite=1.3,meganeura=1.2,joueur=1.3).items(): # motifs fins
        for _p in CREA.get(_k,((),))[0]: _p.flou=_n
    for _k in '''velociraptor dilophosaure utahraptor carnotaure allosaure baryonyx spinosaure tyrannosaure giganotosaure troodon coelophysis guanlong masiakasaure deinonychus
        cryolophosaure irritator monolophosaure ceratosaure megalosaure majungasaure suchomimus concavenator austroraptor albertosaure gorgosaure yutyrannus carcharodontosaure tarbosaure
        acrocanthosaure dimetrodon inostrancevia kaprosuchus postosuchus megalania sarcosuchus deinosuchus serpent_corail cobra araignee scorpion titanoboa loup smilodon titanis entelodonte
        ours_cavernes requin mosasaure requin_marteau helicoprion dunkleosteus tylosaure liopleurodon kronosaure basilosaure megalodon hatzegopteryx quetzalcoatlus aigle vautour piranha
        brochet murene lanterne'''.split():
        for _p in CREA.get(_k,((),))[0]: _p.mechant=True
