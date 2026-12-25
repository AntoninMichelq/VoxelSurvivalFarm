"""petite vegetation, rochers, filons, objets de decor, nuages : dessines par pieces (voir formes.py). m.q = 0 de pres, 2 pour la version _loin"""
from decor import *
from formes import *
from decor_trees import dirh,racines,prisme,F,PA
P={}
def prop(n):
    def d(f): P[n]=f;return f
    return d
BR=['#a9bd92','#d2e4b6','#f8fddc'];MINCES=('herbe','herbe_haute','fougere','roseau','algue','fleur_rouge','fleur_jaune','fleur_blanche','fleur_bleue')
def brin(m,b,a,h,l,w,cols=BR,code=.5,n=None,retombe=0.):
    """brin large et pointu, courbe vers a"""
    b=np.array(b,float);d=dirh(a);m.feuille([b-(0,.06,0),b+d*l*.28+(0,h*.55,0),b+d*l+(0,h*(1-retombe),0)],w,cols,code,n or m.k(5,3,2,2),ep=w*.35,creux=.25,haut=-d+(0,.15,0))
@prop('herbe')
def _(m):
    rs=np.random.default_rng(3)
    for i in range(m.k(10,8,5)): a=i*2.39996;brin(m,dirh(a)*.02*i,a,(.44-.016*i)*rs.uniform(.85,1.1),.10+.026*i,m.k(.034,.04,.06))
@prop('herbe_haute')
def _(m):
    rs=np.random.default_rng(5);k=m.k(11,9,6)
    for i in range(k): a=i*2.39996;x=i/k;brin(m,dirh(a)*.10*x,a,(1.12-.5*x)*rs.uniform(.9,1.08),.14+.40*x,m.k(.047,.05,.085),n=m.k(6,4,2),retombe=.05+.2*x)
    for i in range(m.k(3,2,1)): # epis
        d=dirh(i*2.1+.6);t=np.array(d*.16+(0,1.12+.08*i,0));m.tige([d*.02,d*.06+(0,.6,0),t],[.012,.012,.01],BR[1],.5,seg=3,n=m.k(3,2,1),bout=False);m.tige([t-d*.02-(0,.06,0),t+d*.03+(0,.09,0),t+d*.09+(0,.22,0)],[.018,.034,.006],['#d9c98c','#f3e6b0'],seg=m.k(6,4,3),n=m.k(4,2,1),bout=False)
@prop('fougere')
def _(m):
    rs=np.random.default_rng(6);k=m.k(8,7,5)
    for i in range(k):
        a=i*2*math.pi/k+rs.normal()*.15;d=dirh(a);L=rs.uniform(.52,.68);H=.30+.16*(i%2);Q=[d*.02,d*L*.35+(0,H*.85,0),d*L*.75+(0,H*1.0,0),d*L+(0,H*.62,0)]
        if m.q: m.feuille(Q,.15,PA,.5,3,ep=.015,creux=-.25);continue
        C=courbe(Q,10);m.tige(Q,[.013,.011,.006],PA[0],.5,seg=3,n=5,bout=False)
        for j in range(2,10):
            t=unit(C[min(10,j+1)]-C[j-1]);w=.155*math.sin(min(1,.25+j/11)*math.pi)**.7+.03
            for s in(-1,1): s_=np.cross(t,(0,1,0))*s;m.losange(C[j],s_+t*.55-(0,.12,0),w,.043,rampe(PA,np.array([.25+j/13]))[0],.5)
        m.losange(C[9],t,.10,.03,PA[2],.5)
def pied(m,x,z,h,a,l=.05,feuille=True):
    """tige de fleur et sa feuille ; rend le sommet"""
    b=np.array([x,0,z],float);t=b+dirh(a)*l+(0,h,0);m.tige([b-(0,.09,0),b+dirh(a)*l*.2+(0,h*.5,0),t],[.014,.012,.012],[BR[0],BR[1]],.5,seg=m.k(5,4,3),n=m.k(4,2,1),bout=False)
    if m.q==2: m.losange(b+(0,h*.1,0),dirh(a+2.2)*.13+(0,h*.42,0),h*.5,.04,BR[1],.5);return t
    if feuille: brin(m,b+(0,h*.12,0),a+2.2,h*.42,.13,.034,n=m.k(4,3,2));brin(m,b+(0,h*.05,0),a-1.2,h*.32,.11,.03,n=m.k(4,3,2)) if m.q<2 else 0
    return t
TROIS=((0,0,.44,.4),(.15,.10,.33,1.2),(-.12,.13,.26,2.9))
def petales(m,t,n,L,w,cols,monte,ph=0,code=0):
    for i in range(n): m.losange(t,dirh(ph+i*2*math.pi/n)+(0,monte,0),L,w,cols[i%len(cols)],code)
@prop('fleur_rouge')
def _(m): # coquelicots
    for x,z,h,a in TROIS:
        t=pied(m,x,z,h,a);g=.78+h*.5
        for k in range(2) if m.q<2 else ():
            for i in range(4 if k==0 else 3):
                b=i*2*math.pi/(4 if k==0 else 3)+k*.6;d=dirh(b);r=.088*g*(1-.25*k);m.pastille(t+d*r*.62+(0,.02+.012*k,0),unit((0,1,0)-d*(.55+.25*k)),r*.92,r*.8,['#e8372f','#f4584a'][k],h=.18,seg=m.k(7,5,4),haut=d);m.pastille(t+d*r*.62+(0,.012+.012*k,0),-unit((0,1,0)-d*(.55+.25*k)),r*.9,r*.78,'#bf2028',h=.1,seg=m.k(7,5,4),haut=d) if m.q<2 else 0
        if m.q==2: m.tour([(.012,-.02),(.115*g,.05),(.02,.02)],t,['#c9262c','#f04438','#c9262c'],seg=6)
        m.boule(t+(0,.03,0),(.026*g,.024*g,.026*g),'#2b1712',f=m.k(1,0,0))
@prop('fleur_jaune')
def _(m): # tournesols
    for x,z,h,a in TROIS:
        t=pied(m,x,z,h,a);g=.8+h*.5;petales(m,t,11,.125*g,.03*g,['#ffc928','#ffb41c'],.28) if m.q<2 else m.tour([(.01,-.015),(.115*g,.03),(.01,.02)],t,'#ffc021',seg=7);petales(m,t+(0,.008,0),8,.10*g,.028*g,['#ffdc58'],.55,.3) if m.q==0 else 0;m.pastille(t+(0,.012,0),(0,1,0),.05*g,.05*g,'#7a4a16',h=.6,seg=m.k(9,6,4))
@prop('fleur_blanche')
def _(m): # marguerites
    for x,z,h,a in TROIS:
        t=pied(m,x,z,h*.95,a);g=.8+h*.4;petales(m,t,10,.115*g,.03*g,['#ffffff','#f1f3fa'],.22) if m.q<2 else m.tour([(.01,-.015),(.105*g,.022),(.01,.015)],t,'#fafbff',seg=7);m.pastille(t+(0,.012,0),(0,1,0),.04*g,.04*g,'#f6c02c',h=.75,seg=m.k(9,6,4))
@prop('fleur_bleue')
def _(m): # lavandes
    for x,z,h,a in((0,0,.46,.4),(.13,.10,.38,1.2),(-.12,.12,.32,2.9),(.05,-.14,.35,5)):
        t=pied(m,x,z,h*.72,a,.03,x!=.05);k=m.k(5,4,2);H=h*.55
        for j in range(k):
            u=j/k;y=H*u
            if m.q==2: m.boule(t+(0,y+H*.2,0),(.045*(1-.35*u),H*.36,.045*(1-.35*u)),['#5a78ea','#8aa6ff'][j%2],f=0);continue
            for i in range(m.k(5,4)): m.losange(t+(0,y,0),dirh(i*2*math.pi/m.k(5,4)+j*.6)+(0,.75,0),.068*(1.1-.5*u),.026*(1.15-.4*u),['#4f6fe0','#7f9cff','#6a86f2'][(i+j)%3])
        if m.q<2: m.boule(t+(0,H*.42,0),(.02,H*.5,.02),'#4a62cc',f=1);m.losange(t+(0,H*.88,0),(0,1,.05),.05,.018,'#a9bcff')
def buisson(m,baies=False):
    B=[(np.array([0,.46,0]),(.52,.44,.52))]+[(dirh(i*1.257+.2)*.47+(0,.29+.05*(i%2),0),(.37,.31,.37)) for i in range(5)]+[(dirh(i*2.1+.7)*.24+(0,.68,0),(.29,.25,.29)) for i in range(3)]
    if m.q==2: B=B[:6]
    m.touffes(B,F,f=m.k(3,2,1),eparse=True)
    if baies:
        k=m.k(17,12,7);i=np.arange(k)+.5;h=.02+.93*i/k
        for j in range(k):
            a=j*2.39996;d=np.array([math.cos(a)*math.sqrt(1-h[j]**2),h[j],math.sin(a)*math.sqrt(1-h[j]**2)]);o=np.array([0,.34,0]);t=0
            for c,r in B: # sortie du rayon de l'union
                e=d/r;w=(o-c)/r;A=e@e;b=e@w;D=b*b-A*(w@w-1)
                if D>0: t=max(t,(-b+math.sqrt(D))/A)
            p=o+d*t*.995;m.boule(p,.052*m.k(1,1,1.4),['#e0274a','#c0183f','#f04a5e'][j%3],f=m.k(1,1,0));m.boule(p+np.array([-.02,.035,.02]),.014,'#ffd7dc',f=0) if m.q==0 else 0
P['buisson']=buisson;P['buisson_baies']=lambda m:buisson(m,True)
def champignon(m,cols,pois,pied_,code=0,sous='#ead8b8'):
    for n,(x,z,h,r) in enumerate(((0,0,.25,.15),(.19,.08,.15,.095),(-.15,.12,.11,.075))):
        t=np.array([x*1.08,h,z*1.08]);m.tige([(x,-.10,z),(x,h*.4,z),t],[r*.46,r*.32,r*.28],pied_,bout=False,seg=m.k(9,6,4),n=m.k(4,2,1));s=m.k(16,10,6) if n==0 else m.k(12,8,5);pr=[(max(.001,r*math.sin(a)),r*.8*(math.cos(a)*.9+.1)) for a in np.linspace(0,1.75,m.k(7,5,3))][::-1];m.tour(pr,t,cols,code,seg=s);m.tour([(r*.2,pr[0][1]+.004),(r*.55,pr[0][1]+r*.05),(pr[0][0],pr[0][1])],t,sous,code,seg=s)
        for i in range(m.k(7,5,0) if n==0 else m.k(4,3,0)): a=i*2.4+.5;e=.05+1.15*(i/(7 if n==0 else 4))**.8;d=np.array([math.sin(e)*math.cos(a),math.cos(e)*.9,math.sin(e)*math.sin(a)]);g=r*(.17+.05*(i%2));m.pastille(t+d*(r,r*.8,r)+(0,r*.08,0),d,g,g,pois,code,seg=m.k(7,5),h=.35)
P['champignon']=lambda m:champignon(m,['#b52a24','#dc3e30','#f0594a'],'#fff3e0',['#dccdb0','#f7efdc'])
P['champi_lumineux']=lambda m:champignon(m,['#1a7f90','#23a5b4','#38cbd2'],'#b4feff',['#7fc4c0','#b4ece4'],1,'#7ff0ea')
@prop('roseau')
def _(m):
    """vraies tiges, longues feuilles arquees, massettes brunes"""
    rs=np.random.default_rng(8);k=m.k(8,7,5)
    for i in range(k): a=i*2.39996+.5;x=i/k;brin(m,dirh(a)*(.05+.10*x),a,(1.32-.45*x)*rs.uniform(.92,1.05),.16+.34*x,m.k(.034,.038,.06),n=m.k(6,4,2),retombe=.03+.22*x)
    for i in range(m.k(4,4,2)):
        a=i*2.4;b=dirh(a)*.10;d=dirh(a+.4);h=1.28+.14*i;t=b+d*.07+(0,h,0);m.tige([b,b+d*.015+(0,h*.5,0),t],[.014,.012,.01],[BR[0],BR[1]],.5,seg=m.k(5,4,3),n=m.k(3,2,1),bout=False);u=unit(d*.07+(0,h*.7,0));m.tige([t-u*.02,t+u*.13,t+u*.27],[.036,.04,.034],['#5f381c','#7d4d2a'],seg=m.k(8,6,4),n=m.k(2,1,1));m.boule(t-u*.02,(.034,.02,.034),'#5f381c',f=m.k(1,0,0));m.tige([t+u*.28,t+u*.40],[.009,.004],'#d8c79a',seg=3,bout=False)
@prop('nenuphar')
def _(m):
    for x,z,r,a,y in((0,0,.44,.5,.03),(.60,.36,.28,2.2,.025),(-.48,.50,.24,4,.035)):
        k=m.k(18,12,7);t=a+.22+np.arange(k+1)/k*(2*math.pi-.44);rr=np.array([(.02,0),(.55,.004),(.93,.012),(1.,.05)] if m.q==0 else [(.02,0),(.9,.01),(1.,.05)] if m.q==1 else [(.02,0),(1.,.03)]);V=np.concatenate([np.stack([x+np.cos(t)*r*q,np.full(k+1,y+h*r*1.2),z+np.sin(t)*r*q],1) for q,h in rr]);Fa=bande(len(rr),k+1,False);N=normales(V,Fa);N=N if N[:,1].sum()>0 else -N;m.add(V,Fa,N,np.repeat(rampe(['#d8ecb2','#b4d094','#cbe2a6'],rr[:,0]),k+1,0)*np.tile(np.where(np.arange(k+1)%3==1,1.07,1.),len(rr))[:,None],.5);B=V[-k-1:]*1.;D=B-(0,.05,0);W=np.concatenate([B,D]);Fb=bande(2,k+1,False);n=np.concatenate([np.stack([np.cos(t),t*0,np.sin(t)],1)]*2);m.add(W,Fb,n,'#8fae78',.5)
    c=np.array([-.10,.06,-.07])
    for n,L,w,mo,co in((m.k(8,8,6),.17,.05,.38,'#f590b6'),(m.k(7,6,0),.14,.042,.95,'#fbb6cf'),(m.k(5,0,0),.10,.032,2.2,'#ffdbe7')): petales(m,c,n,L,w,[co],mo,n*.3)
    m.boule(c+(0,.045,0),(.03,.035,.03),'#ffd34d',f=m.k(1,0,0))
@prop('algue')
def _(m):
    """longs rubans ondules"""
    rs=np.random.default_rng(3);k=m.k(8,7,5)
    for i in range(k):
        a=i*2.39996;x=i/k;b=dirh(a)*(.05+.20*x);h=(1.62-.75*x)*rs.uniform(.92,1.06);c=dirh(a+1.57);o=dirh(a)*.10;s=(1 if i%2 else -1)*m.k(1,1,.45);Q=[b,b+c*.09*s+(0,h*.25,0)+o*.3,b-c*.08*s+(0,h*.5,0)+o*.7,b+c*.08*s+(0,h*.76,0)+o,b-c*.05*s+(0,h,0)+o*1.4];m.feuille(Q,m.k(.062,.068,.1),['#2f6b46','#4a9a58','#8fd07a'],0,m.k(10,6,3),ep=.014,creux=.12,haut=dirh(a)+(0,.05,0))
    m.boule((0,-.02,0),(.15,.06,.15),'#4b5a4c',f=m.k(2,1,0))
@prop('corail_a')
def _(m):
    rs=np.random.default_rng(3);c=['#dc5236','#f4754a','#ff9a62']
    for i in range(m.k(8,7,5)):
        a=i*2.4;b=dirh(a)*(.05+.035*i);h=rs.uniform(.42,.82);e=b*1.75+(0,h,0);q=b*1.15+(0,h*.5,0);m.tige([b-(0,.04,0),q,e],[.075,.066,.06],deg(c,0,.7),seg=m.k(7,5,4),n=m.k(3,2,1),bout=False);m.boule(e,.082,'#ffc97a',f=m.k(2,1,0))
        if i%2 and m.q<2: f=q+dirh(a+1.3)*.17+(0,h*.3,0);m.tige([q-(0,.04,0),(q+f)/2-(0,.02,0),f],[.055,.05,.048],deg(c,0,.7),seg=m.k(6,4),n=2,bout=False);m.boule(f,.062,'#ffc97a',f=m.k(1,0))
@prop('corail_b')
def _(m):
    """eventail en rameaux plats et boules cerveau"""
    c=['#8a3cb0','#b75cd6','#e6a0f2'];L=[]
    def br(p,a,l,r,n):
        e=p+np.array([math.sin(a),math.cos(a),0])*l;e[2]=.05*math.sin(e[0]*4);m.tige([p,(p+e)/2+(math.cos(a)*l*.06,0,0),e],[r,r*.9,r*.82],deg(c,0,.85),seg=m.k(5,4,3),n=m.k(2,1,1) if n else 1,bout=n==0 and m.q<2,aplati=.7,axe=(math.cos(a),-math.sin(a),0))
        if n==0: return
        for s in(-.42,.36) if n!=2 else(-.55,0,.5): br(e,a+s,l*.76,r*.78,n-1)
    br(np.array([0,-.04,0.]),0,.30,.062,m.k(3,3,2))
    for x,z,r in((.27,.25,.18),(-.32,.2,.14),(-.1,-.29,.16)): # sillons sinueux
        V,Fa=geo(m.k(4,3,1));g=.5+.5*np.sin(V[:,0]*9+2.2*np.sin(V[:,2]*5+x*9));m.add(V*(r*(.93+.07*g))[:,None]+(x,r*.62,z),Fa,V,rampe(['#2f9d93','#45bcae','#7ee0cc'],g) if m.q<2 else '#45bcae')
@prop('coquillage')
def _(m):
    """coquille saint-jacques posee, cotes en eventail"""
    k=m.k(20,14,8);t=np.linspace(-1.2,1.2,k+1);rr=(0.02,.35,.7,.92,1.) if m.q==0 else (.02,.5,1.);V=[];C=[]
    for q in rr: r=.21*q*(1+.05*np.cos(t*10)*q)*(1-.10*np.abs(t));V.append(np.stack([np.sin(t)*r,.012+.085*np.sin(np.clip(q*.92+.02,0,1)*math.pi)**.75*(1-.35*np.abs(t)/1.2)*(1+.12*np.cos(t*10)*q),np.cos(t)*r-.10],1));C.append(rampe(['#e58f7b','#f7bca6','#ffe6d8'],(.5+.5*np.cos(t*10))*.75+.25*(q>.6)))
    V=np.concatenate(V);Fa=bande(len(rr),k+1,False);N=normales(V,Fa);N=N if N[:,1].sum()>0 else -N;m.add(V,Fa,N,np.concatenate(C))
    for s in(-1,1): m.boule((s*.035,.02,-.10),(.045,.018,.028),'#dd806c',f=m.k(1,0,0))
GR=['#5f6267','#8f9396','#b9bdbe']
RO=dict(rocher_a=(21,GR,[((0,.40,0),(.92,.58,.74)),((.62,.22,.36),(.42,.34,.38)),((-.62,.2,-.32),(.40,.30,.40))]),
    rocher_b=(8,['#6b655e','#9a9288','#c2bab0'],[((0,.60,0),(.60,.88,.54)),((.40,.26,.30),(.36,.40,.34))]),
    rocher_mousse=(5,['#5f625d','#8a8d84','#aeb1a6'],[((0,.40,0),(.86,.60,.80)),((.56,.22,-.42),(.40,.34,.38))]),
    rocher_neige=(11,['#5f6b79','#8b98a8','#b6c2cf'],[((0,.42,0),(.86,.66,.76)),((-.58,.24,.36),(.42,.36,.40))]),
    rocher_lave=(14,['#1c1717','#332a2a','#4c403f'],[((0,.40,0),(.86,.62,.80)),((.55,.2,.42),(.42,.36,.38))]))
def pierres(m,seed,cols,L,n=420):
    """un gros bloc et ses eclats ; rend les blocs"""
    o=[]
    for i,(c,r) in enumerate(L):
        h=c[1]+r[1];y=c[1]*.3;b=Bloc((c[0],y,c[2]),(r[0],h-y,r[2]),seed+i,m.k(15,15,12));m.bloc(b,cols,n=m.k(n,170,46) if i==0 else m.k(170,70,20),f=m.k(9,6,3) if i==0 else m.k(6,4,2),sol=-.3);o.append(b)
    return o
P['rocher_a']=lambda m:pierres(m,*RO['rocher_a']);P['rocher_b']=lambda m:pierres(m,*RO['rocher_b'])
@prop('rocher_mousse')
def _(m):
    for i,b in enumerate(pierres(m,*RO['rocher_mousse'])): m.calotte(b,deg(['#a4ba84','#d3e6a8','#ecf6c6'],.1,1.),.5,1.02-.12*i,m.k(.055,.06,.09),ox=.34,seed=3+i)
@prop('rocher_neige')
def _(m):
    for i,b in enumerate(pierres(m,*RO['rocher_neige'])): m.calotte(b,deg(['#d6e4f2','#ffffff'],.1,.9),0,1.12-.1*i,m.k(.085,.09,.17),ox=.28,seed=5+i)
def fissure(m,b,d0,dirs,w,cols,code=1,saille=.012):
    """bandeau colle au bloc le long de directions : veine nette, sans tache"""
    D=courbe([d0]+dirs,m.k(10,6,3));P_,N,_=b.peau(D);P_=P_+N*saille;t=np.gradient(P_,axis=0);k=np.cross(t,N);k/=np.linalg.norm(k,axis=1)[:,None]+1e-9;u=np.linspace(0,1,len(D));W=w*(np.sin((.06+.88*u)*math.pi)**.6)*(1+.35*np.sin(u*17))
    E=[]
    for s in(-1,1): Q,M_,_=b.peau((P_+k*(s*W)[:,None]-b.c));E.append(Q-M_*saille)
    V=np.stack([E[0],P_+N*w*.12,E[1]],1).reshape(-1,3);m.add(V,bande(len(D),3,False),np.repeat(N,3,0),np.tile(np.array([rgb(cols[0]),rgb(cols[1]),rgb(cols[0])]),(len(D),1)),code)
@prop('rocher_lave')
def _(m):
    B=pierres(m,*RO['rocher_lave'])
    for L in(([-.9,.35,.9],[[-.2,.75,.9],[.5,.6,.8],[.95,.1,.5]]),([-.2,.75,.9],[[-.1,1,.2],[-.5,.8,-.5]]),([.3,.2,-1],[[.7,.7,-.6],[.95,.5,.1]]),([-1,.2,-.3],[[-.8,.8,-.3],[-.5,.8,-.5]]))[:m.k(4,4,2)]: fissure(m,B[0],L[0],L[1],m.k(.065,.07,.11),['#ff6414','#ffb63a'])
    fissure(m,B[1],[.9,.2,.6],[[.5,.7,.9],[-.1,.4,1]],m.k(.045,.05,.08),['#ff6414','#ffb63a'])
@prop('galet')
def _(m):
    for i,(x,z,r) in enumerate(((0,0,.13),(.21,.10,.09),(-.18,.14,.085),(.05,-.21,.10),(-.21,-.10,.065))): m.bloc(Bloc((x,r*.34,z),(r,r*.62,r*.86),30+i,9,7),[['#6f7378','#92979b','#b4b8ba'],['#8b7c6a','#ab9c88','#c8bca8']][i%2],n=m.k(110,60,14),f=m.k(5,4,1),sol=-9)
@prop('branche')
def _(m):
    b=['#5e4433','#83614a','#9c7a5e'];m.tige([(-.58,.05,.06),(-.12,.075,-.05),(.25,.06,.05),(.62,.09,-.03)],[.062,.056,.05,.03],b,seg=m.k(8,6,4),n=m.k(9,5,2));m.pastille((-.585,.05,.06),(-1,0,.2),.055,.055,'#d9b88a',h=.1,seg=m.k(8,6,4));m.tige([(-.12,.075,-.05),(0,.10,-.18),(.13,.13,-.33)],[.036,.03,.016],b,seg=m.k(6,4,3),n=m.k(4,2,1));m.tige([(.25,.06,.05),(.36,.11,.16),(.44,.15,.30)],[.034,.028,.014],b,seg=m.k(6,4,3),n=m.k(4,2,1))
    for p,d in(((.13,.13,-.33),(.5,.4,-1)),((.12,.12,-.30),(-1,.5,-.4)),((.44,.15,.30),(.6,.4,1)),((.43,.14,.27),(-1,.6,.5)),((.62,.09,-.03),(1,.5,-.3))): m.losange(p,d,.15,.05,F[2],.5)
def filon(m,seed,vein,pierre=GR,code=0,k=12,taille=.135,cristal=False):
    """roche garnie de pepites a facettes, bien detachees de la pierre"""
    B=pierres(m,seed,pierre,[((0,.44,0),(.80,.66,.70)),((.50,.24,.38),(.42,.38,.40)),((-.52,.2,-.36),(.38,.32,.36))][:m.k(3,3,2)],360);rs=np.random.default_rng(seed);k=m.k(k,k,max(5,k*2//3))
    for i in range(k):
        h=.02+.93*(i+.5)/k;a=i*2.39996+seed;d=np.array([math.cos(a)*math.sqrt(1-h*h),h,math.sin(a)*math.sqrt(1-h*h)]);p,n=B[0].point(d);g=taille*(.78+.5*((i*.618)%1))
        for b in B[1:]:
            q=(p-b.c)/b.r
            if q@q<1.0: p,n=b.point(p-b.c+n*.2);break
        if cristal:
            v=unit(n+(0,.55,0));L=g*(2.6+2.4*((i*.37)%1));prisme(m,p-v*.10,v,L+.1,g*.62,vein,code,i*.7,i,m.k(6,6,4),.34)
            if m.q<2: w=unit(v+rs.normal(size=3)*.45);prisme(m,p-v*.10+dirh(a+1.5)*g*.6,w,L*.55+.1,g*.4,vein,code,i,i+1,5,.36)
        else: m.bloc(Bloc(p-n*g*.12,(g*1.1,g*.92,g*1.05),seed*9+i,8,14),vein,code,n=m.k(46,28,12),f=m.k(3,2,1),sol=-9)
P['filon_charbon']=lambda m:filon(m,3,['#101014','#25252d','#4b4b58'],['#73767b','#9da1a4','#c0c4c5'],k=14,taille=.17)
P['filon_cuivre']=lambda m:filon(m,4,['#b4562a','#e58646','#ffc08a'],['#5f6b68','#8a9993','#b2c0b8'])
P['filon_fer']=lambda m:filon(m,6,['#8e4a34','#c9836a','#f0cdbb'],['#50535a','#757a83','#9ca2ab'])
P['filon_cristal']=lambda m:filon(m,7,['#2f8cc8','#46c0de','#8af0f6','#5fa4ec'],['#45455a','#66667e','#8c8ca6'],1,k=9,cristal=True)
P['filon_ambre']=lambda m:filon(m,9,['#d2690a','#f69a16','#ffce54'],['#66543f','#8f7a62','#b8a287'],1,k=11,taille=.15)
OS=['#cdbf9f','#ebe0c4','#f7f0dd'];BO=['#cbbd9c','#e0d5b8','#f0e8d2']
@prop('os_geant')
def _(m):
    P_=[(0,.26,-1.8),(0,.38,-.6),(0,.36,.6),(0,.16,2.0)];m.tige(P_,[.13,.15,.13,.05],OS,seg=m.k(7,5,4),n=m.k(9,5,2));c=courbe(P_,40)
    for i in range(m.k(9,9,0)): p=c[2+i*4];m.boule(p+(0,.03,0),(.17,.24-.012*i,.11),OS[1],f=m.k(2,1))
    for i in range(m.k(6,6,4)):
        z=-1.35+i*m.k(.45,.45,.75);h=1.5-.12*abs(i-1.5);w=.85-.07*abs(i-2)
        for s in(-1,1): m.tige([(0,.38,z),(s*w*.72,h*.55+.2,z),(s*w,h*.92,z+.05),(s*w*.72,h*1.3,z+.1),(s*w*.2,h*1.42,z+.13)],[.09,.095,.085,.07,.04],OS[1:],seg=m.k(5,4,3),n=m.k(7,5,3),bout=m.q<2)
@prop('crane')
def _(m):
    """crane de grand carnivore, tourne vers -Z"""
    m.tige([(0,.55,.62),(0,.58,.30),(0,.56,-.10),(0,.44,-.55),(0,.36,-.92)],[.24,.37,.35,.25,.17],OS,seg=m.k(14,9,6),n=m.k(10,6,3),aplati=.86,axe=(1,0,0));m.tige([(0,.17,.40),(0,.13,-.10),(0,.14,-.55),(0,.18,-.86)],[.20,.23,.18,.12],OS,seg=m.k(10,7,4),n=m.k(6,4,2),aplati=.42,axe=(1,0,0))
    for s in(-1,1):
        m.pastille((s*.345,.68,.02),(s*1,.42,-.16),.125,.105,'#2a211a',h=.12,seg=m.k(12,8,5));m.pastille((s*.315,.55,-.27),(s*1,.15,-.25),.085,.06,'#3a2f25',h=.12,seg=m.k(9,6,4)) if m.q<2 else 0;m.pastille((s*.075,.50,-.985+.0),(s*.35,.45,-1),.045,.035,'#2a211a',h=.15,seg=m.k(8,6,4));m.tige([(s*.24,.78,.30),(s*.30,.84,.02),(s*.24,.74,-.22)],[.05,.075,.04],OS[2],seg=m.k(6,4,3),n=m.k(4,2,1));m.boule((s*.30,.30,.36),(.10,.20,.12),OS[1],f=m.k(2,1,0))
        for i in range(m.k(7,6,3)): z=-.06-m.k(.12,.14,.28)*i;x=s*(.26-.017*i*m.k(1,1.2,2));m.tige([(x,.37-.012*i,z),(x*.98,.20+.004*i,z-.03)],[.04,.006],['#fbf7ea','#fffdf4'],seg=m.k(5,4,3),n=m.k(2,1,1),bout=False)
        for i in range(m.k(5,0,0)): z=-.12-.13*i;x=s*(.19-.012*i);m.tige([(x,.19,z),(x,.31,z)],[.03,.006],'#fbf7ea',seg=4,n=1,bout=False)
@prop('nid')
def _(m):
    rs=np.random.default_rng(3);s=m.k(22,14,8);m.tour([(.55,-.03),(.70,.10),(.66,.25),(.54,.30),(.44,.22),(.36,.08),(.001,.05)] if m.q<2 else [(.60,-.03),(.68,.2),(.5,.28),(.001,.06)],(0,0,0),['#6e5232','#8f6d43','#a8834f','#c09760','#8f6d43','#75572f','#75572f'],seg=s,relief=lambda t,i:1+.03*math.sin(t*7+i*2))
    for i in range(m.k(18,12,4)): # brindilles entrelacees
        a=i*2.39996;y=.06+.22*((i*.618)%1);R=.70-.35*abs(y-.13);d=dirh(a);k=dirh(a+1.57);t=rs.normal()*.06;m.tige([d*(R-.03)-k*.21+(0,y-t,0),d*(R+.045)+(0,y,0),d*(R-.03)+k*.21+(0,y+t,0)],[.012,.021,.012],['#5e452a','#c9a467','#a47c49'][i%3],seg=m.k(5,4,3),n=m.k(4,2,1),bout=False)
    for x,z,r in((0,-.13,0),(.17,.09,.3),(-.17,.11,-.3)):
        m.boule((x,.23,z),(.125,.165,.125),'#f3ead2',f=m.k(3,2,1))
        for i in range(m.k(5,0,0)): h=-.1+.95*i/5;a=i*2.4+x*9;d=np.array([math.cos(a)*math.sqrt(1-h*h),h,math.sin(a)*math.sqrt(1-h*h)]);m.pastille(np.array([x,.23,z])+d*(.125,.165,.125),d,.022+.006*(i%2),.018,'#b8956a',h=.1,seg=6)
@prop('cocotier_fruit')
def _(m):
    m.tour([(.001,0),(.10,.015),(.155,.09),(.165,.18),(.13,.27),(.06,.325),(.001,.335)] if m.q<2 else [(.001,0),(.15,.08),(.14,.25),(.001,.335)],(0,0,0),['#5a3a20','#77502f','#8e6540','#9c7048'],seg=m.k(16,10,6))
    for a in(0,2.1,4.2): m.pastille((math.cos(a)*.05,.333,math.sin(a)*.05),dirh(a)*.25+(0,1,0),.022,.022,'#2a190d',h=.2,seg=m.k(8,6,4))
@prop('souche')
def _(m):
    b=['#5a3f2a','#7a573a','#8a6543'];s=m.k(20,12,7);on=lambda t,i:1+.04*math.cos(t*6);m.tour([(.52,-.06),(.44,.10),(.385,.26),(.37,.42),(.35,.45)],(0,0,0),b,seg=s,relief=on);racines(m,6,.36,.15,b[0],2,.27,.42)
    for r,c,y in((.35,'#e6c493',.45),(.27,'#c99c64',.453),(.225,'#e6c493',.456),(.14,'#c99c64',.459),(.095,'#e6c493',.462))[:m.k(5,5,1)]: k=s;t=np.arange(k)*2*math.pi/k;q=r*(1+.04*np.cos(t*6));V=np.vstack([np.stack([np.cos(t)*q,np.full(k,y),np.sin(t)*q],1),(0,y+.004,0)]);m.add(V,np.array([(i,(i+1)%k,k) for i in range(k)]),np.tile((0,1.,0),(k+1,1)),c)
    for x,y,z,r in((.36,.22,-.16,.13),(.31,.33,-.24,.09)): m.boule((x,y,z),(r,r*.35,r),['#d8894a','#eca765'][y>.3],f=m.k(3,2,1))
    if m.q<2: m.pastille((-.30,.20,-.27),(-1,.35,-.85),.15,.12,'#c9dea0',.5,h=.45,seg=8);m.pastille((-.12,.12,-.43),(-.3,.4,-1),.10,.08,'#b4cc8c',.5,h=.45,seg=7)
def nuage(m,seed,n,L):
    """boules dodues sur un ventre plat"""
    rs=np.random.default_rng(seed);B=[]
    for i in range(n):
        t=(i+.5)/n*2-1;r=L*.36*(1-.52*abs(t)**1.4)*rs.uniform(.85,1.12);B.append((np.array([t*L*.66,r*.35,rs.normal()*L*.05]),(r*1.05,r*.92,r)))
        if i%2: B.append((np.array([t*L*.5,r*.25,(1 if i%4==1 else -1)*L*.24]),(r*.8,r*.6,r*.75)))
    m.touffes(B,['#d8d8d8','#ffffff','#ffffff'],0,.22,f=4,plat=.38)
for n,s,k,L in(('a',2,5,18),('b',5,7,26),('c',9,3,12)): P['nuage_'+n]=(lambda s,k,L:lambda m:nuage(m,s,k,L))(s,k,L)
@prop('fleche')
def _(m):
    """projectile : pointe vers -Z, origine au milieu"""
    m.tige([(0,0,-.345),(0,0,.36)],[.0085,.0085],'#b98a58',seg=6,n=1);prisme(m,(0,0,-.32),(0,0,-1),.115,.027,['#7d8791','#a3adb6'],0,0,0,4,.72);m.tige([(0,0,-.335),(0,0,-.30)],[.0125,.0125],'#ddcba0',seg=6,n=1)
    for i in range(3):
        a=i*2*math.pi/3+math.pi/2;d=np.array([math.cos(a),math.sin(a),0]);k=np.array([-math.sin(a),math.cos(a),0]);z=np.array([0,0,1.]);E=[d*.006+z*.19,d*.042+z*.25,d*.046+z*.345,d*.006+z*.325];c='#e0483c' if i==0 else '#f4eee0'
        for s in(-1,1): m.add(np.array(E)+k*s*.0022,np.array([(0,1,2),(0,2,3)]),np.tile(k*s,(4,1)),c)
def make(n,loin=False):
    """loin : version legere pour la distance"""
    m=M(2 if loin else 0);P[n](m);m.relever(.55 if n in MINCES else 0);return m.tri(),1.
