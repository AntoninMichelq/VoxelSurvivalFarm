"""constructions : ateliers, rangement, mobilier, eclairage, decor, ferme et defenses. Memes conventions que decor_build.py ; les pieces s'inscrivent dans B."""
from decor_build import *
BRAISE=['#ff8a24','#ffb636','#f2590f'];TOIT=['#b0583a','#bd6644','#a34e32'];PAILLE=['#e2bb58','#f0d077','#d3a948'];VERT=['#5fb046','#7cc65a','#4a9a3c'];TERRE='#6a4a33';BLANC='#f5eeda'
def plateau(f,x0,x1,y0,y1,z0,z1,n,cols=W3,axe='x',r=.024,seed=0,**k):
    """planches couchees cote a cote, dans la longueur de axe"""
    for i in range(n):
        if axe=='x': w=(z1-z0)/n;f.pave((x0,y0,z0+w*i),(x1,y1,z0+w*(i+1)),tn(cols,i*2+seed),r,'z',**k)
        else: w=(x1-x0)/n;f.pave((x0+w*i,y0,z0),(x0+w*(i+1),y1,z1),tn(cols,i*2+seed),r,'x',**k)
    return f
def pan_bois(f,x0,x1,y0,y1,z0,z1,n,cols=W1,r=.022,seed=0,**k):
    """planches couchees empilees : cote de caisse"""
    h=(y1-y0)/n
    for i in range(n): f.pave((x0,y0+h*i,z0),(x1,y0+h*(i+1),z1),tn(cols,i*2+seed),r,'y',**k)
    return f
def pieds(f,x,z,y1,l,c=W2[1],y0=0,r=.03):
    for a in(-1,1):
        for b in(-1,1): f.pave((a*x,y0,b*z),(a*(x-l),y1,b*(z-l)),c,r)
    return f
def foyer(f,c,r,n=7,seed=0,h=.3):
    """lit de braises et langues de feu"""
    c=np.array(c,float)
    for i in range(n): a=i*2.4+seed;q=r*.8*math.sqrt(i/n);f.caillou(c+(math.cos(a)*q,.02,math.sin(a)*q),(r*.3,r*.18,r*.3),BRAISE[i%3],i,6,4,code=1)
    f.flamme(c+(0,.02,0),r*.55,h,seed)
    for i in range(4): a=i*math.pi/2+.5+seed;f.flamme(c+(math.cos(a)*r*.5,.01,math.sin(a)*r*.5),r*.34,h*(.5+.12*(i%3)),i+seed+1,6)
    return f
def toiture(f,x,z,y0,y1,nr,nc,c=TOIT,ep=.09,bord=W2[1],seed=0,fait=True):
    """petit toit a deux pentes : rangs de tuiles larges, faitage, lambris dessous"""
    for s in(-1,1):
        S=lambda a,b,a0,b0,a1,b1:[(s*z*(1-a),y0+(y1-y0)*a+a0),(s*z*(1-b),y0+(y1-y0)*b+a1),(s*z*(1-b),y0+(y1-y0)*b+b1),(s*z*(1-a),y0+(y1-y0)*a+b0)]
        f.prisme(S(0,1,-.05,.004,-.05,.004),-x+.004,x-.004,bord,.01,ax=0)
        for i in range(nr):
            k0=len(f.L);w=2*x/nc;o=(i%2)*w/2;X=sorted({-x,x}|{round(-x+o+w*k,4) for k in range(nc+1) if -x+.01<-x+o+w*k<x-.01})
            for k,(a,b) in enumerate(zip(X,X[1:])): f.prisme(S(i/nr,(i+1)/nr,0,ep,0,ep*.45),a,b,tn(c,i*5+k*3+seed),min(.025,ep*.3),ax=0)
            f.filtre(k0,lambda P_,N:(N[:,1]<-.3)&(N[:,2]*s<.1)|(N[:,2]*s<-.8))
    if fait: h=y1+ep;f.prisme(rond([(-.09,y1-.03),(.09,y1-.03),(.075,h),(-.075,h)],.03,1),-x,x,bord,.02,ax=0)
    return f
def tonnelet(f,c,r0,r1,h,cols,cercle=FE2,n=12,cv=None):
    """tonneau bombe a larges douelles et cercles de fer"""
    R=lambda t:r0+(r1-r0)*(1-(2*t-1)**2);T=np.linspace(0,1,7);k=len(f.L);f.tour(c,[(R(t),h*t) for t in T],cols[0],n,angle=60);V,C,U,N=f.L[k];a=np.arctan2(V.mean(1)[:,2]-c[2],V.mean(1)[:,0]-c[0]);i=np.floor((a/(2*math.pi)+1)*n+1e-6).astype(int);Q=np.array([rgb(tn(cols,j)) for j in range(n)]);f.L[k]=(V,np.repeat(Q[i%n][:,None],3,1),U,N)
    for t in(.12,.34,.66,.88): r=R(t);f.tour((c[0],c[1]+h*t,c[2]),[(r-.01,-.04),(r+.016,-.03),(r+.016,.03),(r-.01,.04)],cercle,n,angle=80)
    f.tour((c[0],c[1]+h,c[2]),[(R(1),0),(R(1)-.045,.0),(R(1)-.045,-.05),(0,-.05,cv or W3[0])],cols[1],n);return f
def bol(f,c,r,h,col,dedans=None,n=12): # vasque ouverte : paroi, bord, contenu
    f.tour(c,[(0,0),(r*.55,0),(r*.86,h*.45),(r,h*.94),(r*.97,h),(r*.86,h),(r*.8,h*.72),(0,h*.72,dedans or col)],col,n);return f
# ------------------------------------------------------------------ ateliers
@bd
def feu_camp(f):
    f.tour((0,0,0),[(.46,0),(.4,.05),(0,.06)],'#4a413b',12)
    for i in range(10): a=i*2*math.pi/10;f.caillou((math.cos(a)*.47,.08,math.sin(a)*.47),(.135,.12+.02*(i%2),.12),tn(GS,i*3),i,8,5)
    for i in range(5): a=i*2*math.pi/5+.3;f.tuyau([(math.cos(a)*.36,.07,math.sin(a)*.36),(-math.cos(a)*.03,.3,-math.sin(a)*.03)],.055,tn(W2,i),7,0,'plat');f.clou((math.cos(a)*.363,.067,math.sin(a)*.363),(math.cos(a),-.55,math.sin(a)),.042,W3[1],.004,7)
    foyer(f,(0,.08,0),.3,6,0,.5)
@bd
def etabli(f):
    pieds(f,.9,.42,.86,.17);f.pave((-.8,.22,-.3),(.8,.3,.3),W2[0],.02);plateau(f,-.8,.8,.3,.34,-.32,.32,3,W1);f.pave((-.92,.76,-.44),(.92,.87,.44),W2[2],.02);plateau(f,-1,1,.86,1,-.5,.5,4)
    for x in(-.9,.9): [f.clou((x,.998,z),(0,1,0),.028,FE,.01) for z in(-.38,-.13,.13,.38)]
    with f.a((-.55,1,.12),ry=28): f.cap((0,.035,.0),(0,.035,.34),.026,None,W1[1],7,bouts='plat');f.pave((-.11,0,-.09),(.11,.09,.03),FE2,.025) # marteau
    with f.a((.42,1,-.22),ry=-6): f.prisme(rond([(-.34,-.02),(.3,-.09),(.3,.09),(-.34,.05)],.02,1),0,.02,'#c3ccd4',.006,ax=1);f.prisme(rond([(.28,-.1),(.46,-.08),(.46,.1),(.28,.1)],.05),0,.045,'#c4533a',.015,ax=1) # scie
    with f.a((.25,1,.24),ry=12): f.pave((-.24,0,-.13),(.24,.012,.13),'#f2e6c8',.004);[f.pave((-.18,.01,z),(.1+.06*k,.016,z+.02),'#5a86b4',.002) for k,z in enumerate((-.08,-.02,.05))]
    f.cap((-.5,.42,-.05),(.3,.42,-.05),.075,None,W1[0],8,bouts='plat');f.cap((-.4,.42,.12),(.45,.42,.12),.075,None,W2[1],8,bouts='plat');f.cap((-.45,.54,.03),(.38,.54,.03),.07,None,W1[1],8,bouts='plat')
    for y in(.62,): f.pave((-.62,.5,-.45),(.62,.76,-.4),W1[1],.02);f.boule((0,.63,-.46),(.05,.035,.03),OR,8,4)
def macon(f,x,z0,z1,y0,y1,seed=0,h=.26,w=.42,trou=None,dos=True):
    """bloc de maconnerie : quatre faces de pierres sur une ame ; trou=(x,y1) : bouche ouverte devant ; dos=False : arriere en gros blocs"""
    e=.06
    if trou is None: f.pave((-x+e,y0,z0+e),(x-e,y1,z1-e),SM,0)
    n=max(1,round((y1-y0)/h));H=(y1-y0)/n
    for j in range(n):
        y=y0+H*j;g=.008;o=j%2
        def rang(a,b,fn,m,s):
            X=[a+(b-a)*(k+(.0 if not o else .5))/m for k in range(m+(0 if o else 1))];X=([a]+X+[b]) if o else X
            for k,(u,v) in enumerate(zip(X,X[1:])): fn(u+g,v-g,tn(GS,seed+j*7+k*3+s))
        mx,mz=max(1,round(2*x/w)),max(1,round((z1-z0)/w))
        if trou and y+H*.5<trou[1]:
            for s in(-1,1): f.pave((s*trou[0],y+g,z0),(s*x,y+H-g,z0+.2),tn(GS,seed+j*5+s),.03)
        else: rang(-x,x,lambda u,v,c:f.pave((u,y+g,z0),(v,y+H-g,z0+.12),c,.032),mx,0)
        rang(-x,x,lambda u,v,c:f.pave((u,y+g,z1-.12),(v,y+H-g,z1),c,.032),mx if dos else 1,3)
        for s in(-1,1): rang(z0+.1,z1-.1,lambda u,v,c:f.pave((s*(x-.12),y+g,u),(s*x,y+H-g,v),c,.032),mz,5+s)
    if trou:
        tx,ty=trou;f.pave((-x+e,y0,z0+.35),(x-e,y1,z1-e),'#39302d',0);f.pave((-x+e,ty,z0+e),(x-e,y1,z0+.36),SM,0);[f.pave((s*(tx+.012),y0,z0+.03),(s*(x-e),ty+.01,z0+.36),'#4d4744',0) for s in(-1,1)];f.pave((-tx,y0,z0+.04),(tx,y0+.05,z0+.36),'#4d4744',0)
    return f
def arc(f,x,y0,h,z0,z1,c=ST,n=5,l=.13):
    """arc de claveaux en plein cintre aplati au-dessus d'une bouche"""
    A=np.linspace(math.pi,0,n+1);q=lambda a,k:(math.cos(a)*(x+k),y0+math.sin(a)*(h+k))
    for i in range(n): a,b=A[i],A[i+1];f.prisme([q(a,0),q(b,0),q(b,l),q(a,l)],z0,z1,shade(ST[2],1.05) if i==n//2 else tn(c,i),.025)
    return f
@bd
def fourneau(f):
    f.pave((-.7,0,-.7),(.7,.14,.7),ST[1],.035);macon(f,.64,-.64,.64,.14,.96,2,.27,.43,trou=(.32,.72));arc(f,.32,.46,.26,-.69,-.5)
    for i,(w,y0,y1) in enumerate(((.68,.95,1.05),(.52,1.05,1.2),(.4,1.2,1.33))): f.pave((-w,y0,-w),(w,y1,w),tn(ST if i==0 else GS,i),.04)
    f.pave((-.25,1.3,-.25),(.25,1.68,.25),GS[1],.04);f.pave((-.32,1.66,-.32),(.32,1.76,.32),ST[1],.03);f.pave((-.2,1.74,-.2),(.2,1.8,.2),'#3a3330',.01)
    foyer(f,(0,.18,-.42),.26,7,3,.4)
    for x in(-.22,-.075,.075,.22): f.cap((x,.15,-.64),(x,.34,-.64),.018,None,FE,6)
    f.cap((-.3,.33,-.64),(.3,.33,-.64),.02,None,FE,6)
@bd
def enclume(f):
    with f.a((-.35,0,0)):
        f.prisme(rond(rect(-.42,-.4,.42,.4),.12),0,.48,W2[1],.03,ax=1);f.prisme(rond(rect(-.36,-.34,.36,.34),.1),.46,.5,W3[0],.012,ax=1)
        for y in(.09,.33): f.prisme(rond(rect(-.435,-.415,.435,.415),.12),y,y+.07,FE,.012,ax=1)
        k='#4d5863';f.prisme(rond(rect(-.26,-.2,.26,.2),.05,1),.5,.6,k,.025,ax=1);f.tour((0,.58,0),[(.2,0),(.13,.08),(.14,.16),(.24,.24)],k,10,e=(1,.7))
        f.pave((-.3,.8,-.17),(.3,.98,.17),'#65717d',.03,y='#a3afba');f.tour((-.29,.9,0),[(.12,0),(.1,.05),(.045,.14),(0,.155)],'#65717d',9,(-1,.05,0),e=(.75,1.));f.pave((.28,.86,-.12),(.44,.97,.12),'#65717d',.025,y='#a3afba')
        f.cap((-.02,1.02,.02),(.2,1.05,-.32),.026,None,W1[1],7);f.bloc((-.03,1.02,.03),(.13,.12,.2),FE2,.025);f.pave((-.24,.98,-.1),(-.08,1.02,.02),'#ff9a2a',.014,code=1)
    with f.a((.46,0,0)): # bac a braises
        for s in(-1,1): f.pave((s*.34,0,-.5),(s*.22,.6,.5),tn(GS,s+1),.04);f.pave((-.23,0,s*.5),(.23,.6,s*.38),tn(GS,s+3),.04)
        f.pave((-.24,.04,-.4),(.24,.42,.4),'#39302d',0)
        for i in range(12): f.caillou((-.14+.14*(i%3)+.03*(i%2),.44,-.3+.2*(i//3)),(.095,.07,.1),(BRAISE+['#4b3631'])[i*3%4],i,6,4,code=1 if i*3%4<3 else 0)
        f.cap((-.05,.5,.1),(.02,.66,.62-.16),.022,None,FE2,6)
@bd
def cuisine(f):
    with f.a((-.6,0,0)): macon(f,.4,-.46,.46,0,.85,4,.28,.4,trou=(.22,.5));f.pave((-.42,.85,-.5),(.42,.95,.5),ST[0],.03);arc(f,.22,.32,.18,-.5,-.34,n=5,l=.1);foyer(f,(0,.06,-.27),.19,5,2,.3)
    f.pave((-.18,.06,-.42),(.96,.82,.42),W2[0],.02);f.pave((-.14,0,-.36),(.92,.08,.38),W2[2],.01);plateau(f,-.2,1,.82,.95,-.5,.5,4)
    for x in(-.12,.44): planches(f,x,.12,x+.48,.76,-.47,-.4,2,W1,seed=int(x*9)+2,r=.02,sans='',veine=False);f.pave((x+.02,.6,-.485),(x+.46,.67,-.45),W2[1],.012);f.pave((x+.02,.2,-.485),(x+.46,.27,-.45),W2[1],.012);f.boule((x+(.4 if x<0 else .08),.44,-.49),.032,OR,8,4)
    bol(f,(-.6,.95,0),.26,.2,FE,'#e08a30',12);[f.boule((-.6+a,1.1,b),(.055,.035,.05),c,7,4) for a,b,c in((-.08,.03,'#e4572e'),(.07,.08,'#7ab54a'),(.03,-.09,'#ffd23a'))];[f.anneau((-.6+s*.27,1.09,0),.05,.017,FE2,8,5,(0,0,1)) for s in(-1,1)]
    with f.a((.18,.95,0),ry=8): f.pave((-.26,0,-.24),(.26,.045,.24),W3[1],.018);f.tour((-.1,.09,-.09),[(0,-.17),(.03,-.1),(.05,.07),(0,.09)],'#ff8f2a',8,(1,0,.2));f.boule((.07,.08,-.12),(.05,.05,.04),VERT[1],7,4);f.prisme(rond([(-.2,.03),(.08,.03),(.08,.12),(-.12,.12)],.03),.045,.06,'#cfd6dc',.005,ax=1);f.cap((.08,.06,.075),(.2,.06,.075),.022,None,W2[0],6)
    f.tour((.78,.95,-.2),[(0,0),(.09,0),(.13,.12),(.1,.2),(.12,.22),(0,.22,VERT[1])],'#c86a42',10);f.boule((.78,1.17,-.2),(.09,.05,.09),VERT[0],8,4);f.tour((.78,.95,.2),[(0,0),(.09,0),(.1,.12),(.055,.2),(.06,.245),(0,.245,W3[0])],'#e5dfd0',10)
@bd
def coffre(f):
    with f.a(e=(1,1,.93)): _coffre(f)
def _coffre(f):
    pan_bois(f,-.53,.53,.03,.44,-.32,.32,3,W1,.03,1)
    n=8;R=(.33,.33);A=np.linspace(0,math.pi,n+1);q=[(-math.cos(a)*R[0],.47+math.sin(a)*R[1]) for a in A] # couvercle bombe
    for i in range(n): a,b=q[i],q[i+1];f.prisme([(a[0],a[1]),(b[0],b[1]),(b[0]*.8,.47+(b[1]-.47)*.8),(a[0]*.8,.47+(a[1]-.47)*.8)],-.53,.53,tn(W3,i*2),.02,ax=0)
    f.prisme(np.array([(z*.82,.47+(y-.47)*.82) for z,y in q]),-.515,.515,W1[2],0,ax=0)
    for s in(-1,1):
        x0,x1=sorted((s*.44,s*.32));f.pave((x0,0,-.35),(x1,.45,.35),FE2,.018);A=np.linspace(0,math.pi,7);o=[(-math.cos(a)*.35,.47+math.sin(a)*.33) for a in A];f.prisme(np.array(o),x0,x1,FE2,.018,ax=0);rivets(f,[((x0+x1)/2,y) for y in(.12,.34)],.362,.024)
    f.pave((-.55,.4,-.345),(.55,.5,.345),FE,.02);f.pave((-.55,0,-.335),(.55,.06,.335),FE,.02)
    f.prisme(rond(rect(-.11,.3,.11,.58),.05),-.375,-.32,OR,.018);f.prisme(disque(.028,8,(0,.45)),-.385,-.35,'#5a3a12',.004);f.prisme([(-.012,.44),(.012,.44),(.022,.36),(-.022,.36)],-.383,-.35,'#5a3a12',.003)
@bd
def tonneau(f): tonnelet(f,(0,0,0),.31,.384,1.1,[W1[1],W3[2],W1[0]]);f.cap((0,.3,-.34),(0,.3,-.37),.035,None,CU,7);f.pave((-.05,.31,-.4),(.05,.35,-.375),CU2,.01)
@bd
def etagere(f):
    f.pave((-.7,.15,-.175),(.7,.21,.175),W3[1],.02);f.pave((-.68,0,.12),(.68,.15,.175),W2[1],.015)
    for s in(-1,1): f.prisme([(.13,.16),(-.12,.16),(.13,.0)],*sorted((s*.5,s*.42)),W2[0],.015,ax=0)
    f.tour((-.52,.21,0),[(0,0),(.09,0),(.12,.1),(.075,.18),(.085,.2),(0,.2,'#5a2d1c')],'#c8693f',10);f.tour((-.24,.21,0),[(0,0),(.08,0),(.09,.12),(.06,.15),(.06,.18,W3[0]),(0,.18,W3[0])],'#e5dfd0',9)
    for i,(h,c) in enumerate(((.24,'#b5382f'),(.2,'#3d79a0'),(.23,'#5f9a47'),(.19,'#dcae4a'))): f.pave((-.08+i*.062,.21,-.1),(-.02+i*.062,.21+h,.1),c,.012);f.pave((-.081+i*.062,.21+h*.68,-.103),(-.019+i*.062,.21+h*.8,-.08),BLANC,.003)
    f.pave((.2,.21,-.11),(.42,.33,.11),W1[1],.02);f.boule((.31,.33,0),(.1,.05,.09),VERT[1],8,4);f.boule((.29,.37,-.03),.042,'#ea5a3a',7,5);f.tour((.56,.21,0),[(0,0),(.075,0),(.075,.14),(.05,.18),(.05,.21,W2[1]),(0,.21,W2[1])],'#8cc7d8',9)
@bd
def armoire(f):
    f.pave((-.64,.12,-.24),(.64,1.84,.3),W1[0],.03);f.pave((-.7,1.82,-.3),(.7,2,.3),W2[1],.04);f.pave((-.7,.04,-.29),(.7,.17,.3),W2[1],.03);[f.pave((s*.68,0,-.27),(s*.52,.08,.28),W2[0],.02) for s in(-1,1)]
    for s in(-1,1):
        a,b=sorted((s*.012,s*.6));f.pave((a,.2,-.275),(b,1.79,-.22),W3[0],.02,'x')
        for y0,y1 in((.29,.88),(.98,1.7)): f.pave((a+.08,y0,-.281),(b-.08,y1,-.26),W2[1],.006);f.pave((a+.105,y0+.025,-.297),(b-.105,y1-.025,-.265),W3[1],.02)
        f.boule((s*.05,.94,-.29),(.026,.05,.02),OR,8,5);[f.pave((s*.6,y,-.285),(s*.57,y+.1,-.25),CU,.006) for y in(.35,1.55)]
    f.prisme(rond([(-.16,1.89),(0,1.85),(.16,1.89),(0,1.96)],.03),-.31+.012,-.28,OR,.006)
@bd
def lit(f):
    for x in(-1,1):
        for z,h in((-1,.45),(1,.66)): f.pave((x*.55,0,z*1.05),(x*.42,h,z*.92),W2[1],.03);f.boule((x*.485,h-.005,z*.985),(.06,.045,.06),W2[2],8,4)
    f.pave((-.5,.16,-.95),(.5,.3,.98),W1[0],.025);pan_bois(f,-.44,.44,.22,.62,.95,1.02,2,W1,.025,sans='-x+x');f.pave((-.44,.2,-1.02),(.44,.38,-.95),W1[1],.025)
    f.pave((-.48,.28,-.94),(.48,.42,.94),BLANC,.05);f.pave((-.36,.4,.52),(.36,.54,.9),'#fffaf0',.06)
    N_=6;c=['#c4452f','#e58a44','#dcb352','#93352f'] # courtepointe a grands carres
    for i in range(3):
        for k in range(N_): w=1.04/3;l=1.32/N_;f.pave((-.52+w*i,.24 if i!=1 else .3,-.96+l*k),(-.52+w*(i+1),.46,-.96+l*(k+1)),c[(i*2+k*3)%4],.022)
    f.pave((-.53,.25,.34),(.53,.475,.47),'#f6e8c6',.03)
@bd
def table(f): pieds(f,.72,.37,.7,.13);f.pave((-.68,.56,-.33),(.68,.7,.33),W2[2],.02);plateau(f,-.8,.8,.68,.8,-.45,.45,4);[f.pave((s*.69,.17,-.3),(s*.62,.26,.3),W1[1],.02) for s in(-1,1)];f.pave((-.66,.18,-.045),(.66,.25,.045),W1[1],.02);[f.clou((s*.72,.798,z),(0,1,0),.024,FE,.008) for s in(-1,1) for z in(-.34,-.11,.11,.34)]
@bd
def chaise(f):
    for s in(-1,1): f.pave((s*.25,0,-.25),(s*.16,.43,-.16),W2[1],.022);f.pave((s*.25,0,.16),(s*.16,1,.25),W2[1],.025);f.pave((s*.235,.16,-.18),(s*.18,.22,.18),W1[1],.014)
    f.pave((-.25,.42,-.25),(.25,.49,.25),W3[1],.022);f.pave((-.2,.48,-.2),(.2,.525,.13),'#cf4a38',.022);f.pave((-.18,.17,-.225),(.18,.23,-.18),W1[1],.014)
    f.pave((-.17,.8,.175),(.17,.95,.235),W3[0],.025);f.pave((-.17,.6,.18),(.17,.7,.23),W3[2],.02)
@bd
def banc(f):
    plateau(f,-.8,.8,.39,.5,-.225,.225,2);f.pave((-.66,.16,-.04),(.66,.24,.04),W1[1],.02)
    for s in(-1,1): f.prisme([(-.2,0),(-.08,0),(-.05,.08),(.05,.08),(.08,0),(.2,0),(.16,.4),(-.16,.4)],*sorted((s*.66,s*.52)),W2[1],.025,ax=0);[f.clou((s*.59,.498,z),(0,1,0),.024,FE,.008) for z in(-.11,.11)]
LV=['#b5382f','#3d79a0','#5f9a47','#dcae4a','#8a4f8e','#cf7238','#35567c','#efe2c0','#9a3c58','#4f988e']
@bd
def bibliotheque(f):
    rs=np.random.default_rng(8);f.pave((-.66,.1,.1),(.66,1.9,.2),W2[2],.01)
    for s in(-1,1): f.pave((s*.7,0,-.2),(s*.59,1.96,.2),W1[0],.028)
    for y0,y1 in((0,.13),(1.87,2)): f.pave((-.7,y0,-.2),(.7,y1,.2),W2[1],.028)
    H=1.74/4
    for k in range(4):
        y=.13+H*k
        if k: f.pave((-.6,y-.045,-.17),(.6,y,.15),W3[k%3],.014,sans='-x+x')
        x=-.575;j=0;ob={1:.2,2:-.5,3:.25}.get(k)
        while x<.52:
            if ob is not None and x>=ob:
                m=x+.12
                if k==1: f.boule((m,y+.1,-.02),(.1,.09,.1),'#f0e6c8',9,6);[f.boule((m+q*.038,y+.105,-.105),(.024,.028,.02),'#3a2c22',6,4) for q in(-1,1)];f.pave((m-.05,y,-.1),(m+.05,y+.04,0),'#e0d4b0',.012)
                elif k==2: f.pave((m-.07,y,-.07),(m+.07,y+.03,.07),OR,.01);f.boule((m,y+.12,0),(.075,.1,.07),'#ffa52a',9,6,code=1)
                else: f.tour((m,y,0),[(0,0),(.06,0),(.09,.1),(.05,.18),(.07,.22),(0,.2,'#24485a')],'#4d92a6',9)
                x+=.25;ob=None;continue
            w=float(rs.uniform(.07,.112));h=float(rs.uniform(.62,.86))*H;c=LV[int(rs.integers(len(LV)))];d=float(rs.uniform(-.17,-.13))
            if x+w>.585: break
            f.pave((x+.002,y,d),(x+w-.002,y+h,.1),c,.012,sans='-x+x-y+z');f.pave((x+.002,y+h*.7,d-.004),(x+w-.002,y+h*.8,d+.02),OR if j%2 else BLANC,.003,sans='-y+z-x+x');x+=w;j+=1
@bd
def tapis(f):
    q=lambda x,z,y0,y1,c,r=.004,p=None:f.prisme(p if p is not None else rect(-x,-z,x,z),y0,y1,c,r,ax=1,bouts=(0,1))
    q(1,1.42,0,.03,'#93312c',.01);q(.93,1.35,.02,.034,'#e2ad4e');q(.88,1.3,.02,.037,'#32557e');q(.74,1.16,.02,.04,'#e2ad4e');q(.7,1.12,.02,.043,'#b83c33')
    for s in(-1,1):
        for z in np.linspace(-1.1,1.1,8): f.prisme(disque(.045,4,(s*.81,z)),.03,.0425,BLANC,.002,ax=1,bouts=(0,1),cote=False)
        for x in np.linspace(-.6,.6,5): f.prisme(disque(.045,4,(x,s*1.23)),.03,.0425,BLANC,.002,ax=1,bouts=(0,1),cote=False)
        for x in np.linspace(-.94,.94,14): f.pave((x-.04,0,s*1.41),(x+.04,.022,s*1.5),BLANC,.008)
        for z in(-1,1): f.prisme(disque(.13,8,(s*.48,z*.86)),.03,.047,'#e2ad4e',.003,ax=1,bouts=(0,1),cote=False);f.prisme(disque(.07,8,(s*.48,z*.86)),.03,.05,'#32557e',.002,ax=1,bouts=(0,1),cote=False)
    for a,b,y,c in((.56,.86,.046,'#32557e'),(.48,.75,.0475,'#e2ad4e'),(.4,.63,.0485,'#93312c'),(.2,.32,.0495,BLANC),(.12,.2,.05,'#32557e')): f.prisme([(-a,0),(0,-b),(a,0),(0,b)],.03,y,c,.0015,ax=1,bouts=(0,1),cote=False)
@bd
def cheminee(f):
    f.pave((-.8,0,-.4),(.8,.13,.4),ST[1],.035)
    with f.a((0,0,.06)): macon(f,.74,-.32,.34,.13,1.18,5,.35,.6,trou=(.44,.86),dos=False)
    arc(f,.44,.62,.24,-.32,-.15,n=7,l=.13);[f.pave((s*.57,.13,-.33),(s*.44,.63,-.18),tn(ST,s),.03) for s in(-1,1)]
    f.pave((-.8,1.18,-.4),(.8,1.34,.4),W2[1],.035);[f.pave((s*.68,1.0,-.36),(s*.56,1.2,-.24),W2[0],.02) for s in(-1,1)]
    macon(f,.52,-.06,.4,1.34,2.55,7,.41,.55,dos=False);f.pave((-.62,2.53,-.12),(.62,2.68,.4),ST[0],.035);f.pave((-.55,2.66,-.06),(.55,2.8,.4),ST[1],.03)
    for z,y in((-.2,.24),(-.04,.24),(-.12,.36)): f.cap((-.34,y,z),(.34,y,z),.065,None,tn(W1,int(y*10)),8,bouts='plat');[f.clou((s*.342,y,z),(s,0,0),.05,W3[1],.004,7) for s in(-1,1)]
    foyer(f,(0,.36,-.13),.25,6,4,.42)
    f.tour((-.52,1.34,-.12),[(0,0),(.055,0),(.055,.16),(0,.16)],BLANC,8);f.flamme((-.52,1.5,-.12),.028,.09,1,6);f.tour((.48,1.34,-.12),[(0,0),(.08,0),(.11,.13),(0,.13,TERRE)],'#c8693f',9);[f.feuille([(.48,1.46,-.12),(.48+.07*math.cos(a),1.58,-.12+.07*math.sin(a)),(.48+.15*math.cos(a),1.6,-.12+.13*math.sin(a))],.04,VERT[i%3]) for i,a in enumerate(np.arange(5)*1.257)]
    f.boule((0,1.46,-.12),(.13,.11,.12),'#f0e6c8',10,6);[f.boule((s*.05,1.46,-.225),(.032,.036,.025),'#3a2c22',7,4) for s in(-1,1)];f.pave((-.065,1.34,-.23),(.065,1.4,-.08),'#e0d4b0',.02)
# ------------------------------------------------------------------ eclairage
@bd
def torche_pied(f):
    for i in range(5): a=i*1.257;f.caillou((math.cos(a)*.085,.055,math.sin(a)*.085),(.065,.06,.06),tn(GS,i),i,7,4)
    f.tuyau([(0,.02,0),(.012,.5,0),(0,1.12,0)],[.048,.042],W1[0],8);f.tour((0,1.02,0),[(.05,0),(.075,.03),(.13,.2),(.14,.23),(.11,.23),(.1,.18),(0,.18,'#ff8a24')],FE,9);f.anneau((0,1.0,0),.05,.02,ROPE,9,5);f.flamme((0,1.2,0),.1,.4,1);f.flamme((.05,1.2,.03),.055,.22,2,6);f.flamme((-.05,1.2,-.02),.055,.25,4,6)
@bd
def torche_murale(f):
    f.prisme(rond(rect(-.1,.05,.1,.36),.05),.15,.2,FE,.014);[f.clou((0,y,.152),(0,0,-1),.02,RV) for y in(.1,.31)];f.tuyau([(0,.2,.15),(0,.16,.03),(0,.2,-.06)],.024,FE2,6)
    f.tuyau([(0,.02,-.02),(0,.27,-.09)],[.03,.042],W1[0],8,0);f.tour((0,.24,-.085),[(.045,0),(.085,.08),(.095,.1),(.07,.1),(0,.08,'#ff8a24')],FE,9,(0,1,-.2));f.flamme((0,.33,-.1),.07,.26,1);f.flamme((.03,.33,-.1),.04,.15,2,6)
@bd
def lanterne(f):
    f.prisme(rond(rect(-.08,.12,.08,.48),.04),.155,.2,FE,.012);f.tuyau([(0,.42,.16),(0,.47,.06),(0,.46,-.05),(0,.4,-.05)],.018,FE2,6)
    c=(0,0,-.05);f.tour(c,[(0,0),(.09,0),(.13,.03),(.13,.06),(0,.06)],CU,8,a0=.39);f.tour((0,.06,-.05),[(.095,0),(.1,.02),(.1,.2),(.09,.22)],'#ffc64a',8,code=1,a0=.39);f.tour((0,.27,-.05),[(0,0),(.14,0),(.14,.025),(.05,.1),(.03,.11),(0,.115)],CU,8,a0=.39)
    for i in range(4): a=i*math.pi/2+math.pi/4;f.cap((math.cos(a)*.112,.05,-.05+math.sin(a)*.112),(math.cos(a)*.112,.28,-.05+math.sin(a)*.112),.014,None,CU2,5,bouts='plat')
@bd
def lustre(f):
    f.tour((0,.84,0),[(0,0),(.05,0),(.1,.04),(.1,.06),(0,.06)],FE,10);f.cap((0,.5,0),(0,.86,0),.016,None,FE2,6);f.tour((0,.04,0),[(0,0),(.05,.02),(.075,.1),(.045,.2),(.08,.3),(.045,.42),(.06,.5),(0,.54)],CU,9,angle=80)
    f.anneau((0,.26,0),.41,.035,CU,20,6);[f.cap((math.cos(a)*.05,.2,math.sin(a)*.05),(math.cos(a)*.41,.26,math.sin(a)*.41),.022,None,CU2,6) for a in np.arange(4)*math.pi/2+.39]
    for i in range(8):
        a=i*math.pi/4;x,z=math.cos(a)*.45,math.sin(a)*.45;f.tour((x,.28,z),[(0,0),(.035,0),(.085,.04),(.07,.05),(.045,.05),(.042,.17,BLANC),(0,.17,BLANC)],CU2,8);f.flamme((x,.45,z),.028,.11,i,6)
        if i%2==0: f.cap((x*.9,.29,z*.9),(x*.06,.74,z*.06),.01,None,FE,5)
@bd
def brasero(f):
    f.pave((-.36,0,-.36),(.36,.11,.36),ST[1],.03);f.pave((-.28,.1,-.28),(.28,.17,.28),ST[0],.025)
    for i in range(3): [f.pave((s*.2,.16+.115*i,-.2),(s*(.01 if i%2 else .01),.275+.115*i,.2),tn(GS,i*3+s),.028) for s in(-1,1)]
    f.tour((0,.48,0),[(0,0),(.2,0),(.33,.1),(.395,.25),(.395,.3),(.34,.3),(.32,.22),(0,.2,'#4b3631')],FE,14);[f.clou((math.cos(a)*.39,.75,math.sin(a)*.39),(math.cos(a),0,math.sin(a)),.03,CU,.01) for a in np.arange(8)*math.pi/4]
    foyer(f,(0,.68,0),.29,8,2,.5)
@bd
def lampe_cristal(f):
    f.pave((-.25,0,-.25),(.25,.1,.25),GS[0],.03);f.pave((-.17,.09,-.17),(.17,.16,.17),ST[1],.025);f.tour((0,.15,0),[(.08,0),(.045,.08),(.04,.8),(.09,.95),(.2,1.0),(.2,1.04),(0,1.04)],CU,9)
    for i in range(4): a=i*math.pi/2+.785;f.cap((math.cos(a)*.18,1.17,math.sin(a)*.18),(math.cos(a)*.18,1.64,math.sin(a)*.18),.018,None,CU2,6,bouts='plat')
    f.tour((0,1.62,0),[(0,0),(.22,0),(.22,.03),(.08,.12),(.05,.15),(.03,.18),(0,.18)],CU,9);f.tour((0,1.21,0),[(0,0),(.05,.03),(.1,.17),(.085,.29),(0,.4)],'#5fe0f4',6,code=1,angle=20);f.tour((.07,1.2,-.05),[(0,0),(.035,.05),(.03,.13),(0,.19)],'#b4f6ff',5,(.35,1,-.25),code=1,angle=20)
# ------------------------------------------------------------------ decor
@bd
def panneau(f):
    """planche vierge 0,9 x 0,45 m, centre a 1,075 m, face avant a z=-0,025"""
    for s in(-1,1): f.pave((s*.45,0,-.02),(s*.31,1.4,.075),W2[1],.025)
    f.pave((-.5,.82,-.02),(.5,1.33,.03),W1[0],.01);f.pave((-.45,.85,-.025),(.45,1.3,.0),W3[1],.004)
    for y0,y1 in((.76,.85),(1.3,1.38)): f.pave((-.6,y0,-.07),(.6,y1,.035),W1[1],.025)
    for s in(-1,1): f.pave((s*.59,.83,-.065),(s*.45,1.32,.03),W1[2],.025);[f.clou((s*.52,y,-.066),(0,0,-1),.024,FE) for y in(.9,1.25)]
    for x,z in((-.45,-.05),(-.29,.06),(.3,-.05),(.46,.05)): f.feuille([(x,0,z*.8),(x*1.03,.09,z*.9),(x*1.08,.15,z)],.03,VERT[0],n=5)
@bd
def tableau(f):
    """couchant sur la lagune : soleil, volcan, palmier"""
    f.pave((-.44,.06,0),(.44,.74,.05),'#ffd98a',.0);z=lambda k:(-.012-.003*k,.02);D=lambda p,k,c:f.prisme(p,*z(k),c,0,bouts=(1,0),cote=False)
    D(rect(-.44,.3,.44,.5),0,'#f7a55a');D(disque(.13,14,(-.2,.36)),1,'#fff0b0');D(rect(-.44,.06,.44,.32),3,'#3f93c0');D([(-.05,.32),(.12,.58),(.2,.58),(.4,.32)],2,'#8a5a9c');D([(.12,.58),(.2,.58),(.19,.52),(.16,.55),(.13,.5)],3,'#ff6a3a');D(rond([(.13,.6),(.17,.72),(.26,.71),(.21,.6)],.03),2,'#c9a0b8')
    for i,(x,y,w) in enumerate(((-.2,.27,.1),(-.17,.2,.14),(-.22,.13,.08))): D(rond(rect(x-w,y-.012,x+w,y+.012),.012),4,'#ffe9a8')
    D(rond([(-.44,.06),(-.1,.06),(-.2,.13),(-.44,.17)],.03),5,'#e8cf94')
    with f.a((-.33,.12,-.03)): f.tuyau([(0,0,0),(.03,.2,0),(.0,.42,0)],.018,'#3a2c3e',5,plat=((0,0,1),.4));[f.feuille([(0,.42,0),(.09*math.cos(a),.42+.08*math.sin(a),0),(.17*math.cos(a),.36+.1*math.sin(a),0)],.03,'#3a2c3e',n=5,haut=(0,0,1),ep=.4) for a in(-.2,.7,1.6,2.5,3.4)]
    for s in(-1,1): f.pave((s*.5,0,-.05),(s*.42,.8,.05),OR,.02);f.pave((-.43,.4+s*.4,-.048),(.43,.4+s*.32,.048),shade(OR,1.12) if s>0 else shade(OR,.85),.02)
@bd
def banniere(f):
    c='#c23b30';f.cap((-.37,1.7,0),(.37,1.7,0),.028,None,W2[1],7);[f.boule((s*.37,1.7,0),.04,OR,8,5) for s in(-1,1)];f.prisme(rond(rect(-.05,1.72,.05,1.8),.02),-.03,.05,FE,.01)
    P0=[(-.33,1.7),(-.33,.0),(0,.3),(.33,.0),(.33,1.7)];f.prisme(P0,-.02,.02,c,.008);f.prisme([(-.33,.0),(0,.3),(.33,.0),(.33,.1),(0,.4),(-.33,.1)],-.03,.028,OR,.006);[f.pave((s*.33,.1,-.028),(s*.285,1.69,.026),OR,.006) for s in(-1,1)];f.pave((-.33,1.5,-.034),(.33,1.56,.034),OR,.006)
    with f.a((0,.98,-.03)): # empreinte de theropode
        f.boule((0,-.13,0),(.09,.1,.012),BLANC,10,4)
        for a,l in((-35,.3),(0,.36),(35,.3)): R=rot(0,0,a);p=lambda y:tuple(R@np.array([0,y-.12,0]));f.tuyau([p(0),p(l*.6),p(l)],[.045,.05,.03],BLANC,6,0,plat=((0,0,1),.25));f.tuyau([p(l),p(l+.1)],[.03,.004],OR,6,0,plat=((0,0,1),.3))
def fleur(f,x,y0,z,h,c,c2='#ffd24a',r=.075,n=6,s=0):
    """tige, deux feuilles, corolle ronde tournee vers le haut"""
    t=(.03*math.sin(s*2.1),h,.03*math.cos(s*1.7)-.02);p=np.array((x,y0,z),float);d=np.array((t[0]*2,1,-.55));f.tuyau([p,p+np.array(t)*(.6,.55,.6),p+np.array(t)],.011,VERT[2],5,2);d/=np.linalg.norm(d)
    with f.a(p+np.array(t),R=vers(d)):
        for i in range(n): a=i*2*math.pi/n;f.boule((math.cos(a)*r*.62,.008,math.sin(a)*r*.62),(r*.44,r*.2,r*.44),c,6,3)
        f.boule((0,.016,0),(r*.36,r*.26,r*.36),c2,7,4)
    a=s*1.9;f.feuille([p+(0,h*.25,0),p+(math.cos(a)*.05,h*.45,math.sin(a)*.05),p+(math.cos(a)*.1,h*.42,math.sin(a)*.1)],.025,VERT[1],n=5);return f
@bd
def pot_fleurs(f):
    f.tour((0,0,0),[(0,0),(.125,0),(.17,.25),(.2,.26),(.2,.34),(.165,.34),(.155,.3),(0,.31,TERRE)],'#cf6e44',12);f.tour((0,.12,0),[(.146,-.02),(.156,-.015),(.163,.025),(.155,.03)],'#f0c890',12)
    for i,(x,z,h,c) in enumerate(((-.07,.05,.3,'#ea4f3e'),(.08,-.03,.24,BLANC),(0,.02,.42,'#f29ac0'),(-.06,-.08,.17,'#7f8fe8'),(.08,.08,.15,'#ff9f3a'))): fleur(f,x,.3,z,h,c,s=i,r=.07)
@bd
def jardiniere(f):
    pan_bois(f,-.7,.7,.04,.32,-.19,-.14,2,W1);pan_bois(f,-.7,.7,.04,.32,.14,.19,2,W1,seed=1);[f.pave((s*.7,.04,-.15),(s*.64,.32,.15),W1[2],.02) for s in(-1,1)];f.pave((-.65,.05,-.15),(.65,.27,.15),TERRE,.0)
    for x in(-.62,0,.62): [f.pave((x-.06,0,s*.2),(x+.06,.33,s*.125),W2[1],.018) for s in(-1,1)]
    for i in range(9): f.boule((-.56+i*.14,.28,.05*(-1)**i),(.085,.06,.07),VERT[i%3],7,4)
    for i,(x,c,h) in enumerate(((-.52,'#ea4f3e',.22),(-.32,'#ffd23a',.28),(-.15,'#7f8fe8',.18),(.04,BLANC,.27),(.2,'#f29ac0',.18),(.37,'#ff9f3a',.27),(.54,'#ea4f3e',.2))): fleur(f,x,.27,.06*(-1)**i-.02,h,c,'#8a4a20' if c in('#ffd23a','#ff9f3a') else '#ffd24a',.068,s=i)
@bd
def mangeoire(b): import dressage_items;dressage_items.mangeoire(b)
# ------------------------------------------------------------------ dinosaures : pieces des creatures du jeu, remises a l'echelle et posees
def dino(f,nom,noms,T,s,rots={},teinte=None,part=.5):
    """T : place du pivot de la premiere piece ; s : echelle ; rots {piece:(rx,ry,rz)} ; part : fraction des triangles gardee"""
    import creatures as c;from vox import peau_lisse
    Q,vs=c.CREA[nom];Q={p.name:p for p in Q};P0=Q[noms[0]].pivot;M={}
    def mat(n):
        if n in M: return M[n]
        p=Q[n];r=rot(*rots.get(n,(0,0,0)));a,t=(np.eye(3),np.zeros(3)) if n==noms[0] or p.parent not in noms else mat(p.parent);M[n]=(a@r,t+a@(p.pivot-r@p.pivot));return M[n]
    for n in noms: q=peau_lisse(Q[n],vs*.6);A,t=mat(n);q=peau_lisse(Q[n],vs*.6,cible=int(len(q[0])*part));f.pose(q,A,(t-P0)*s+np.array(T),s,teinte)
    return f
def ecu(f,x,y0,y1,z0,z1,c=W1[0],bord=W2[1]):
    """plaque murale en ecu"""
    h=y1-y0;p=courbe([(-x*.92,y1),(-x,y0+h*.45),(-x*.62,y0+h*.13),(0,y0),(x*.62,y0+h*.13),(x,y0+h*.45),(x*.92,y1)],3);f.prisme(p,z0+.02,z1,bord,.025);m=np.array([0,(y0+y1)/2]);return f.prisme((p-m)*.84+m,z0,z1,c,.02)
@bd
def trophee_raptor(f):
    ecu(f,.35,0,.8,.38,.45);f.prisme(rond(rect(-.13,.06,.13,.14),.03,1),.36,.4,OR,.01);f.tour((0,.42,.4),[(.2,0),(.19,.05),(.15,.12)],W2[1],10,(0,0,-1));dino(f,'utahraptor',['head','jaw'],(0,.5,.12),.62,{'jaw':(-16,0,0)},part=.55);f.cap((0,.45,.38),(0,.5,.14),.15,.12,'#a8713c',9,bouts='plat')
@bd
def trophee_trex(f):
    ecu(f,.8,0,1.6,.84,.95);f.prisme(rond(rect(-.3,.1,.3,.25),.05,1),.82,.88,OR,.015);f.tour((0,.85,.88),[(.42,0),(.4,.08),(.34,.16)],W2[1],12,(0,0,-1));dino(f,'tyrannosaure',['head','jaw'],(0,.98,.42),.66,{'jaw':(-18,0,0),'head':(4,0,0)},part=.85);f.cap((0,.88,.86),(0,.94,.4),.34,.3,'#8a5a3a',10,bouts='plat')
@bd
def statue_raptor(f):
    f.pave((-.6,0,-.8),(.6,.16,.8),ST[1],.04);f.pave((-.52,.15,-.72),(.52,.4,.72),ST[2],.04);f.pave((-.6,.39,-.8),(.6,.52,.8),ST[0],.035);f.prisme(rond(rect(-.3,.2,.3,.34),.04,1),-.74,-.7,CU,.012)
    def pierre(C): l=(C@np.array([.3,.59,.11]))[...,None];return np.clip(rgb('#b4b9b7')*(.8+.5*np.clip(l,0,.7)),0,1)
    N_=['body','neck','head','jaw','tail1','tail2','tail3','tail4','thigh_L','shin_L','foot_L','arm_L','thigh_R','shin_R','foot_R','arm_R']
    dino(f,'velociraptor',N_,(0,1.15,.0),.6,{'body':(28,0,0),'thigh_L':(-28,0,0),'thigh_R':(-2,0,0),'shin_R':(-52,0,0),'foot_R':(26,0,0),'neck':(-16,0,0),'head':(-14,0,0),'jaw':(-20,0,0),'tail1':(-50,0,0),'tail2':(-34,0,0),'tail3':(-26,0,0),'tail4':(-14,0,0)},pierre,.32)
# ------------------------------------------------------------------ ferme
@bd
def epouvantail(f):
    f.cap((0,0,0),(0,1.4,0),.045,None,W2[1],7,bouts='plat');f.cap((-.48,1.24,0),(.48,1.24,0),.035,None,W2[1],7,bouts='plat');R=['#cf4a38','#e8703f']
    f.tour((0,.7,0),[(.0,0),(.2,.0),(.22,.12),(.2,.3,R[0]),(.19,.5),(.12,.64),(0,.66)],R[0],10,e=(1,.72));f.tour((0,.82,0),[(.215,0),(.225,.01),(.222,.09),(.208,.1)],R[1],10,e=(1,.72));f.tour((0,.68,0),[(.21,0),(.225,.02),(.225,.06),(.2,.08)],ROPE,10,e=(1,.72))
    for s in(-1,1):
        f.cap((s*.12,1.26,0),(s*.38,1.23,0),.095,.085,R[0],8);[f.feuille([(s*.37,1.23,0),(s*.44,1.23+.05*k,.03*k),(s*.5,1.23+.09*k,.05*k)],.03,PAILLE[k%3],n=5) for k in(-1,0,1)]
        for k in range(3): f.feuille([(s*(.05+.05*k),.72,0),(s*(.06+.06*k),.6,-.04+.04*k),(s*(.07+.07*k),.52,-.06+.05*k)],.035,PAILLE[k],n=5)
    f.prisme(rond(rect(-.1,.9,.02,1.02),.02,1),-.17,-.14,'#f0c45a',.008);f.boule((0,1.56,0),(.185,.19,.17),'#f0dcae',12,7)
    for s in(-1,1): f.boule((s*.07,1.59,-.155),(.03,.036,.02),'#33241a',8,4)
    f.tour((0,1.54,-.16),[(.035,0),(.02,.03),(0,.05)],'#f08a2e',7,(0,-.1,-1));f.tuyau([(-.07,1.48,-.148),(0,1.455,-.165),(.07,1.48,-.148)],.01,'#5a4030',5)
    f.tour((0,1.68,0),[(0,0),(.3,-.02),(.31,0),(.17,.05),(.17,.09,'#c23b30'),(.165,.11),(.13,.28),(.07,.32),(0,.3)],'#9a6a38',12,e=(1,.64),angle=70)
@bd
def arroseur(f):
    f.pave((-.3,0,-.3),(.3,.08,.3),GS[0],.025);f.tour((0,.07,0),[(.19,0),(.17,.04),(.06,.12),(.045,.3),(.07,.33),(.07,.38),(.045,.41),(.045,.64),(0,.64)],CU,10)
    t=f.sub('tete',(0,.7,0));t.tour((0,.68,0),[(0,0),(.08,0),(.1,.05),(.1,.14),(.06,.2),(0,.2)],CU2,10);t.boule((0,.9,0),(.055,.1,.055),'#5fc8f0',8,5,code=1)
    for s in(-1,1): t.tuyau([(0,.78,0),(s*.16,.79,0),(s*.215,.84,0)],[.045,.035],CU,7);t.tour((s*.2,.83,0),[(0,0),(.045,0),(.075,.06),(.07,.075),(0,.07,'#8adcf8')],FE2,8,(s,.45,0))
@bd
def composteur(f):
    pieds(f,.6,.6,1.1,.15,W2[1])
    for k in range(4): y=.08+k*.235;[(f.pave((-.5,y,s*.56),(.5,y+.17,s*.49),tn(W1,k+s),.024),f.pave((s*.56,y,-.5),(s*.49,y+.17,.5),tn(W1,k+s+2),.024)) for s in(-1,1)]
    f.pave((-.49,.0,-.49),(.49,.8,.49),'#4a3324',0);f.tour((0,.78,0),[(.62,0),(.55,.08),(.3,.17),(0,.2)],TERRE,9,e=(.78,.78),a0=.3)
    for i,(x,z,c) in enumerate(((-.22,-.2,VERT[1]),(.18,-.25,'#ea4f3e'),(-.05,.16,PAILLE[0]),(.26,.12,VERT[0]),(-.28,.15,'#ff9434'),(.02,-.06,'#b7e07a'))): f.boule((x,.94-.35*(x*x+z*z),z),(.085,.045,.065),c,7,4)
@bd
def nichoir(f):
    for x in(-1,1): [f.pave((x*.9,0,z),(x*.74,.62,z+.15),W2[1],.03) for z in(-.62,.47)]
    plateau(f,-.95,.95,.22,.32,-.66,.62,3);pan_bois(f,-.93,.93,.3,.86,.52,.6,2,W1);[f.prisme([(-.5,.3),(.6,.3),(.6,.9),(0,1.36),(-.5,.98)],*sorted((s*.95,s*.87)),W1[1],.02,ax=0) for s in(-1,1)];f.pave((-.05,.3,-.5),(.05,.95,.52),W1[2],.02);f.pave((-.93,.3,-.64),(.93,.44,-.56),W3[1],.025)
    toiture(f,1,.8,.7,1.42,3,5,ep=.08)
    for x in(-.47,.47):
        f.tour((x,.32,-.03),[(.38,0),(.4,.08),(.3,.16),(.2,.12),(0,.09)],PAILLE[0],10);[f.feuille([(x+.33*math.cos(a),.42,-.03+.33*math.sin(a)),(x+.4*math.cos(a+.4),.48,-.03+.4*math.sin(a+.4)),(x+.36*math.cos(a+.8),.44,-.03+.36*math.sin(a+.8))],.03,PAILLE[i%3],n=5) for i,a in enumerate(np.arange(5)*1.257)]
        for a,b in((-.09,-.03),(.09,.02)): f.boule((x+a,.5,-.03+b),(.085,.11,.085),BLANC,9,6)
    with f.a((0,0,-.63)): [f.cap((s*.12,.04,-.13),(s*.12,.32,.02),.022,None,W2[1],6) for s in(-1,1)];[f.cap((-.17,y,z),(.17,y,z),.02,None,W3[1],6) for y,z in((.1,-.1),(.21,-.04))]
@bd
def comptoir(f):
    planches(f,-1.15,.06,1.15,.72,-.38,.48,6,W1,seed=1,r=.03,sans='');f.pave((-1.2,0,-.44),(1.2,.12,.52),W2[0],.03);plateau(f,-1.2,1.2,.7,.85,-.5,.55,4)
    for s in(-1,1): f.pave((s*1.17,0,.4),(s*1.03,2.02,.54),W2[1],.03);f.pave((s*1.17,.84,-.46),(s*1.03,1.74,-.32),W2[1],.03)
    n=8;w=2.4/n;P0=[(-.6,1.68),(-.3,1.82),(0,1.95),(.3,2.06),(.6,2.13)] # auvent raye, bord en festons
    for i in range(n):
        c=['#e04a38','#fff4de'][i%2];x=-1.2+w*i;f.prisme(P0+[(z,y+.06) for z,y in P0[::-1]],x,x+w,c,.012,ax=0,lisse=60);f.prisme(np.array([(x,1.72),(x+w,1.72)]+[(x+w/2+w/2*math.cos(a),1.58-.1*math.sin(a)) for a in np.linspace(0,math.pi,6)]),-.6,-.56,c,.01)
    for x,c,k in((-.72,'#ea3a3a',0),(-.2,'#ff9434',1),(.32,'#7cc65a',2)):
        f.pave((x-.24,.84,-.32),(x+.24,.96,.14),W2[2],.02);f.pave((x-.2,.95,-.28),(x+.2,.965,.1),TERRE,0)
        for i in range(8): f.boule((x-.12+.12*(i%3)+.05*(i//3%2),.99+(.06 if i==4 else 0),-.19+.14*(i//3)),.072,tn([c],i),7,4)
    f.pave((.66,.84,-.18),(1.0,.92,.14),FE2,.02);[f.boule((.83+a,.94,b-.02),(.1,.03,.09),'#ffcf4a',9,4) for a,b in((0,0),(-.05,.05),(.06,.03))]
    with f.a((.82,.85,.34)): f.tour((0,0,0),[(0,0),(.12,0),(.1,.03),(.03,.06),(.025,.42),(0,.44)],OR,9);f.cap((-.26,.36,0),(.26,.36,0),.018,None,OR,6);[(f.tour((s*.24,.12,0),[(0,.0),(.07,.01),(.11,.05),(.1,.055),(0,.03)],'#ffd768',9),[f.cap((s*.24,.36,0),(s*.24+a,.17,0),.006,None,FE,4,bouts='plat') for a in(-.09,.09)]) for s in(-1,1)]
    f.prisme(rond(rect(-.36,.2,.36,.58),.06),-.42,-.37,W3[1],.018);f.prisme(disque(.13,12,(0,.39)),-.44,-.4,OR,.015);f.prisme(disque(.085,12,(0,.39)),-.45,-.42,'#ffe07a',.008)
@bd
def puits(f):
    n=11
    for r in range(3):
        for i in range(n):
            a,b=[(i+k+.5*(r%2))*2*math.pi/n for k in(.015,.985)];q=lambda t,R:(math.cos(t)*R,math.sin(t)*R);f.prisme([q(a,.6),q(a,.86),q((a+b)/2,.88),q(b,.86),q(b,.6)],.235*r+.004,.235*(r+1)-.004,tn(GS,i*7+r*3),.035,ax=1)
    for i in range(9): a,b=[(i+k)*2*math.pi/9 for k in(0,1)];q=lambda t,R:(math.cos(t)*R,math.sin(t)*R);f.prisme([q(a,.56),q(a,.9),q((a+b)/2,.9),q(b,.9),q(b,.56),q((a+b)/2,.57)],.7,.82,tn(ST,i),.03,ax=1)
    f.tour((0,0,0),[(.78,0),(.78,.7),(.61,.7),(.61,.42),(0,.42,'#58bfe6')],SM,14);[f.anneau((0,.425,0),R,.012,'#c4ecfa',14,4) for R in(.2,.42)]
    for s in(-1,1): f.pave((s*.8,.72,-.08),(s*.64,1.98,.08),W2[1],.03)
    f.cap((-.72,1.52,0),(.72,1.52,0),.045,None,W1[1],8);f.tour((-.24,1.52,0),[(.07,0),(.1,.04),(.09,.24),(.1,.44),(.07,.48)],ROPE,9,(1,0,0),angle=70);f.tuyau([(.72,1.52,0),(.84,1.52,0),(.84,1.36,0),(.89,1.36,0)],.022,FE2,6,0)
    f.cap((0,1.5,-.09),(0,1.14,-.05),.014,None,ROPE,5);bol(f,(0,.86,-.05),.15,.2,W1[1],'#58bfe6',10);f.anneau((0,1.04,-.05),.13,.013,FE2,10,5,(0,0,1),arc=.5);f.tour((0,.93,-.05),[(.13,0),(.145,.005),(.15,.035),(.14,.04)],FE2,10)
    toiture(f,.9,.8,1.8,2.32,3,4,ep=.08)
@bd
def serre(f):
    X=3;F_='#eef3ee';F2='#cbd8d0';L=np.linspace;rs=np.random.default_rng(2)
    f.pave((-2.95,0,-2.95),(2.95,.04,2.95),TERRE,0)
    for s in(-1,1):
        for k in range(6): a,b=-3+k,-2+k;f.pave((s*3,0,a),(s*2.84,.4,b),tn(GS,k*3+s),.04,'z',SM);(f.pave((a,0,s*3),(b,.4,s*2.84),tn(GS,k*5+s+1),.04,'x',SM) if s>0 or k not in(2,3) else None)
        # parois : poteaux, lisse, panneton haut
        for z in L(-2.93,2.93,4): f.pave((s*3,.4,z-.07),(s*2.86,2.02,z+.07),F_,.02);f.prisme([(s*3.0,1.98),(s*2.86,1.98),(0,3.23),(0,3.38)][::1],z-.06,z+.06,F_,.02)
        for y,h in((.4,.1),(1.2,.07),(1.94,.12)): f.pave((s*2.99,y,-2.98),(s*2.88,y+h,2.98),F2,.015,sans='-z+z')
        for t in(.33,.67): x=s*2.93*(1-t);y=2.03+1.27*t;f.pave((x-.05,y-.06,-2.98),(x+.05,y+.02,2.98),F2,.015,sans='-z+z')
        for z0 in((-1.95,.0) if s>0 else (0,1.95)): # vitres : reflets
            for k,(o,w) in enumerate(((-.3,.16),(.02,.08))): f.prisme([(z0+o,.6),(z0+o+w,.6),(z0+o+w+.4,1.85),(z0+o+.4,1.85)],s*2.93-.006,s*2.93+.006,[GL,'#b4dfee'][k],0,ax=0)
            with f.a((s*1.47,2.66,z0),rz=-s*math.degrees(math.atan2(1.27,2.93))): [f.prisme([(-.9,o),(-.9,o+w),(.9,o+w+.4),(.9,o+.4)],-.006,.006,[GL,'#b4dfee'][k],0,ax=1) for k,(o,w) in enumerate(((-.5,.16),(-.2,.08)))]
    f.pave((-.12,3.24,-3),(.12,3.4,3),F_,.03)
    for s in(-1,1):
        for x in((-1.95,0,1.95) if s>0 else (-1.95,1.95)):
            f.pave((x-.06,.4,s*2.99),(x+.06,2.0+1.27*(1-abs(x)/2.93),s*2.88),F_,.015)
            for k,(o,w) in enumerate(((.2,.16),(.5,.08))): f.prisme([(x+o-.0,.6),(x+o+w,.6),(x+o+w+.3,1.8),(x+o+.3,1.8)] if abs(x)<2.5 and x+o+w+.3<2.85 else [(x-.75+o,.6),(x-.75+o+w,.6),(x-.6+o+w,1.8),(x-.6+o,1.8)],s*2.93-.006,s*2.93+.006,[GL,'#b4dfee'][k],0)
        for y,h in((1.2,.07),(1.94,.12)):
            for a,b in(((-2.9,2.9),) if s>0 else ((-2.9,-.85),(.85,2.9))): f.pave((a,y,s*2.98),(b,y+h,s*2.89),F2,.015,sans='-x+x')
    for s in(-1,1): f.pave((s*1,0,-3),(s*.85,.4,-2.84),GS[s],.03);f.pave((s*.88,0,-3),(s*.74,2.45,-2.84),W3[1],.03) # entree
    f.pave((-.88,2.36,-3),(.88,2.52,-2.84),W3[1],.03);f.pave((-.74,0,-3),(.74,.05,-2.8),ST[1],.015)
@bd
def cloture(f):
    for x0 in(-1.5,-.1,1.3): f.pave((x0,0,-.1),(x0+.2,1.14,.1),W2[1],.035);f.pave((x0+.03,1.1,-.07),(x0+.17,1.2,.07),W2[2],.03)
    for i,y in enumerate((.3,.76)): [(f.pave((a,y,-.055),(b,y+.2,.055),tn(W1,i+k),.03,sans='-x+x')) for k,(a,b) in enumerate(((-1.3,-.1),(.1,1.3)))]
    rivets(f,[(x,y) for x in(-1.4,0,1.4) for y in(.4,.86)],.106,.026,FE)
def pieu(f,x,z,r,y0,y1,c,pointe=.34,n=8,seed=0):
    """rondin a pointe taillee claire"""
    f.tour((x,0,z),[(0,y0),(r*.96,y0),(r,y0+.05),(r*.97,(y0+y1)/2),(r,y1-pointe),(r*.5,y1-pointe*.42,W3[1]),(0,y1,W3[1])],c,n,a0=seed*.7,angle=50);return f
def corde(f,x,z,r,y,n=2,c=ROPE):
    for k in range(n): f.tour((x,y+k*.075,z),[(r*.93,-.035),(r+.018,-.02),(r+.018,.02),(r*.93,.035)],c if k%2==0 else shade(c,.88),9,angle=80)
    return f
@bd
def palissade(f):
    n=8;w=3/n
    f.pave((-1.499,0,-.05),(1.499,2.85,.1),W2[0],0)
    for i in range(n): pieu(f,-1.5+w*(i+.5),-.01,w*.5,0,(3.4,3.25,3.33,3.2,3.4,3.28,3.36,3.22)[i],tn(['#9a6a3e','#8c5d36','#a87646'],i*2))
    for y in(.7,2.3): f.pave((-1.5,y,.1),(1.5,y+.2,.2),W2[1],.025);[f.pave((x-.035,y-.03,.09),(x+.035,y+.23,.2),ROPE,.012) for x in(-1.12,-.37,.37,1.12)]
@bd
def palissade_porte(f):
    for s in(-1,1): pieu(f,s*1.3,0,.198,0,3.4,W1[0],seed=1);corde(f,s*1.3,0,.198,.35);corde(f,s*1.3,0,.198,2.72,3)
    f.pave((-1.15,2.66,-.13),(1.15,2.9,.13),W2[1],.04)
    for i in range(6): pieu(f,-.92+.368*i,0,.13,2.86,(3.3,3.4,3.28,3.36,3.25,3.34)[i],tn(W1,i*2),.28,7,i)
    for nm,s in(('porte_g',1),('porte_d',-1)):
        g=f.sub(nm,(-s*1.1,0,0))
        for i in range(3): w=1.09/3;x=-s*(1.098-w*(i+.5));h=(2.5,2.6,2.55)[i];g.prisme([(x-w/2+.004,.05),(x+w/2-.004,.05),(x+w/2-.004,h-.14),(x,h),(x-w/2+.004,h-.14)],-.07,.05,tn(W1 if i%2 else W2[2:]+W1,i),.03)
        a,b=sorted((-s*1.09,-s*.02))
        for y in(.4,1.85): g.pave((a,y,.045),(b,y+.2,.12),W2[1],.025);p,q=sorted((-s*1.09,-s*.4));g.pave((p,y+.05,-.095),(q,y+.13,-.06),FE2,.012);[g.clou((p+(q-p)*k,y+.09,-.094),(0,0,-1),.026,RV) for k in(.2,.5,.8)]
        biais(g,(-s*1.02,.6),(-s*.12,1.86),.17,.05,.105,W2[2]);u=-s*.17;[g.clou((u,1.2,-.07 if d<0 else .05),(0,0,d),.05,OR,.03,8) for d in(-1,1)];[g.anneau((u,1.13,z),.06,.016,OR,10,5,(0,0,1)) for z in(-.1,.085)]
@bd
def portillon(f):
    for x0 in(-1.5,-.9,.7,1.3): f.pave((x0,0,-.1),(x0+.2,1.14,.1),W2[1],.035);f.pave((x0+.03,1.1,-.07),(x0+.17,1.2,.07),W2[2],.03)
    for y in(.3,.76): [f.pave((s*1.3,y,-.055),(s*.9,y+.2,.055),tn(W1,s+1),.03,sans='-x+x') for s in(-1,1)]
    g=f.sub('porte',(-.7,0,0));w=1.38/5
    for i in range(5): x=-.69+w*i;h=(1.0,1.05,1.08,1.05,1.0)[i];g.prisme(rond([(x+.02,.08),(x+w-.02,.08),(x+w-.02,h-.05),(x+w/2,h+.03),(x+.02,h-.05)],.02,1),-.07,-.01,tn(W3,i*2),.02)
    for y in(.2,.78): g.pave((-.69,y,-.02),(.69,y+.14,.06),W1[1],.022);g.pave((-.69,y+.04,-.085),(-.2,y+.1,-.055),FE,.01)
    biais(g,(-.6,.34),(.6,.78),.12,-.005,.05,W1[0]);[g.boule((.58,.62,z),(.035,.05,.025),OR,8,5) for z in(-.085,.075)]
@bd
def pieux(f):
    f.cap((-1,.27,0),(1,.27,0),.085,None,W2[1],8,bouts='plat')
    for i in range(6):
        x=-.82+i*.328;h=(1.38,1.24,1.34,1.22,1.38,1.26)[i];a=np.array([x,.02,.42]);b=np.array([x,h,-.48]);m=a+(b-a)*.78;f.tuyau([a,m],[.085,.08],tn(W1,i*2),8,0);f.tuyau([m,b],[.08,.004],W3[1],8,0,'plat')
        if i%2: f.cap((x+.1,.03,-.3),(x+.02,.42,.14),.06,.05,W2[2],7)
        with f.a(tuple(a+(b-a)*.2),R=vers(b-a)): corde(f,0,0,.085,-.03,2)
@bd
def piege_machoire(f):
    """arme : machoires a plat, dents dressees ; refermer en tournant a de +80 deg et b de -80 deg autour de x"""
    f.pave((-.45,0,-.045),(.45,.05,.045),IR[0],.015);f.pave((-.045,0,-.48),(.045,.045,.48),IR[2],.015);f.tour((0,.03,0),[(.2,0),(.21,.04),(.18,.06),(.12,.065),(.12,.08,CU),(.1,.09,CU),(0,.095,CU)],IL[1],12)
    for s in(-1,1): f.tour((s*.4,.0,0),[(0,0),(.09,0),(.095,.06),(.07,.11),(0,.115)],IR[1],9,e=(1,1.5));f.tuyau([(s*.32,.04,0),(s*.46,.1,-.1*s),(s*.44,.05,.12)],.018,IL[0],5)
    for s,nm in((-1,'machoire_a'),(1,'machoire_b')):
        h=f.sub(nm,(0,.1,0));A=np.linspace(0,math.pi,13);h.tuyau([(math.cos(a)*.42,.11,s*(.03+math.sin(a)*.4)) for a in A],.032,IL[1],6,0)
        for k in range(8): a=math.pi*(k+.5)/8;h.tour((math.cos(a)*.42,.12,s*(.03+math.sin(a)*.4)),[(.042,0),(.03,.05),(0,.13)],'#e2e9ee',6,(-.12*math.cos(a),1,-.12*s*math.sin(a)))
@bd
def cloche_alarme(f):
    for s in(-1,1): f.pave((s*.38,0,-.08),(s*.24,1.9,.08),W2[1],.03);f.pave((s*.42,0,-.36),(s*.22,.13,.36),W1[0],.03);[biais(f,(d*.31,.12),(d*.05,.7),.1,*sorted((s*.36,s*.26)),W1[1],.02,0) for d in(-1,1)]
    f.pave((-.42,1.74,-.09),(.42,1.92,.09),W1[1],.03);f.pave((-.25,.42,-.05),(.25,.54,.05),W1[1],.022);toiture(f,.45,.45,1.82,2.22,2,3,ep=.08);f.pave((-.05,1.62,-.05),(.05,1.76,.05),FE,.012)
    c=f.sub('cloche',(0,1.65,0));c.tour((0,1.08,0),[(.2,0,shade(CU,.6)),(.27,0),(.275,.05),(.21,.14),(.175,.3),(.16,.42),(.1,.5),(.05,.52),(.05,.57),(0,.57)],CU,12);c.tour((0,1.19,0),[(.19,-.01),(.205,0),(.2,.04),(.18,.05)],CU2,12)
    c.cap((0,1.4,0),(0,1.06,0),.02,None,FE2,6);c.boule((0,1.04,0),.06,FE,8,5);c.cap((0,.99,0),(0,.7,0),.018,None,ROPE,6);c.boule((0,.68,0),(.035,.05,.035),shade(ROPE,.8),7,4)
@bd
def baliste(f):
    for s in(-1,1): f.pave((s*.85,0,-1.1),(s*.6,.2,1.1),W2[1],.04);[f.cap((s*.66,.15,d*.5),(s*.08,.86,0),.075,.065,W1[(s+d)%3],8) for d in(-1,1)]
    for z in(-.62,.62): f.pave((-.66,.03,z-.11),(.66,.17,z+.11),W1[1],.03)
    f.tour((0,.6,0),[(.1,0),(.14,.1),(.13,.32),(.18,.34),(.18,.4),(0,.4)],W2[2],10)
    t=f.sub('tete',(0,1.025,0));t.pave((-.13,1.02,-.98),(.13,1.24,.92),W1[1],.04);t.pave((-.035,1.23,-.96),(.035,1.255,.6),W2[0],.008);t.pave((-.3,1.0,-.78),(.3,1.3,-.58),FE2,.035)
    for s in(-1,1):
        t.tour((s*.28,1.0,-.68),[(.09,0),(.1,.03),(.09,.2),(.1,.37),(.09,.4)],ROPE,9);t.tuyau([(s*.28,1.2,-.68),(s*.56,1.24,-.62),(s*.86,1.24,-.32)],[.075,.045],W2[1],8);t.clou((s*.87,1.24,-.31),(s,0,.6),.045,FE2,.02);t.cap((s*.85,1.24,-.32),(0,1.3,.42),.014,None,BLANC,5);t.cap((s*.2,1.0,.72),(s*.36,.98,.72),.035,None,FE,7);[t.cap((s*.36,.98,.72),(s*.36,.98+.26*math.cos(a),.72+.26*math.sin(a)),.022,None,W1[0],6) for a in np.arange(4)*math.pi/2+.5]
    t.cap((-.3,1.02,.72),(.3,1.02,.72),.06,None,W2[1],8);t.cap((0,1.3,.42),(0,1.3,-.9),.03,None,W3[0],7,bouts='plat');t.tour((0,1.3,-.88),[(.07,0),(.06,.04),(0,.2)],'#dbe3ea',6,(0,0,-1),angle=30)
    for a in(0,120,240):
        with t.a((0,1.3,.24),rz=a): t.prisme([(-.12,.02),(.12,.02),(.12,.09),(-.04,.12)],-.008,.008,'#ea4f3e',.004,ax=0)
@bd
def radeau(f):
    n=7;w=2.4/n
    for i in range(n): x=-1.2+w*(i+.5);L=1.7-.05*(i%3);f.cap((x,.16,-L),(x,.16,L),.168,.165,tn(['#9a7350','#8a6545','#a9805a'],i*2),9,bouts='plat');[f.clou((x,.16,s*L),(0,0,s),.13,W3[1],.004,9) for s in(-1,1)]
    for z in(-1.15,0,1.15): f.pave((-1.2,.3,z-.12),(1.2,.4,z+.12),tn(W3,int(z*3)+4),.028);[f.pave((x-.03,.28,z-.135),(x+.03,.405-.005,z+.135),ROPE,.012) for x in(-.86,-.17,.51,1.03)]
YAW.update(trophee_trex=135,trophee_raptor=138,cheminee=155,bibliotheque=158,armoire=158,tableau=160,banniere=158,statue_raptor=118)
