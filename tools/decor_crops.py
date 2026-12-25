"""10 cultures x 4 stades, emprise 1 m2, couleurs fixes (reconnaissables de loin)"""
from decor import *
G1,G2,G3,G4='#3d7a2c','#549a37','#76b84a','#a4d468'
def leafy(g,x,y,z,a,L,rise,fall,w,cols=(G2,G3),thick=.5,code=0):
    """feuille : lame en arc"""
    d=np.array([math.cos(a),0,math.sin(a)]);k=np.array([-d[2],0,d[0]]);p=np.array([x,y,z]);n=max(3,int(L/g.vs)+1)
    for i in range(n+1):
        t=i/n;q=p+d*L*t+(0,rise*t-fall*t*t,0);ww=w*math.sin(min(1,.22+t*.86)*math.pi)**.8;g.cap(q-k*ww,q+k*ww,g.vs*thick,g.vs*thick,cols[int(t>.55)],code)
def sprout(g,x,z,h=.1,c=G4):
    v=g.vs;h=h*1.35;g.ell((x,0,z),(.085,.04,.085),'#5b3f2a');g.box((x,h/2,z),(v*.5,h/2,v*.5),G3);g.ell((x+v*1.7,h+v*.4,z),(v*1.7,v*.6,v*1.1),c);g.ell((x-v*1.7,h+v*.9,z),(v*1.7,v*.6,v*1.1),G3 if c==G4 else c)
def spots(n,s=.27): 
    m={1:[(0,0)],4:[(-s,-s),(s,-s),(-s,s),(s,s)],5:[(-s,-s),(s,-s),(0,0),(-s,s),(s,s)],9:[(i*s*1.2,j*s*1.2) for i in(-1,0,1) for j in(-1,0,1)]}[n];return m
def ble(g,s,rs):
    if s==0:
        for i in range(16): x,z=(i%4-1.5)*.23,(i//4-1.5)*.23;g.box((x+rs.normal()*.03,.07,z),(.015,.06+.03*(i%2),.015),[G3,G4][i%2])
        return
    c={1:(G2,G3),2:('#7fa83e','#b4bf4e'),3:('#c9962f','#e6b83f')}[s];h=[0,.38,.68,.86][s]
    for i in range(36):
        x,z=(i%6-2.5)*.16+rs.normal()*.022,(i//6-2.5)*.16+rs.normal()*.022;H=h*rs.uniform(.86,1.08);g.box((x,H/2,z),(.015,H/2,.015),c[i%2]);v=g.vs
        if s==1 or i%3==0: a=rs.random()*6.3;g.cap((x,H*.45,z),(x+math.cos(a)*.1,H*.7,z+math.sin(a)*.1),.015,.015,c[1])
        if s==2: g.box((x,H,z),(v*.6,.05,v*.6),'#a9c04f')
        if s==3:
            g.box((x,H,z),(v*1.1,.095,v*.5),'#f2c84b');g.box((x,H-.01,z),(v*.5,.085,v*1.1),'#d99a26');g.box((x,H+.13,z),(v*.5,.04,v*.5),'#ffe08a')
def carotte(g,s,rs):
    for x,z in spots(9,.26):
        if s==0: sprout(g,x,z,.07);continue
        n,L,h=[0,(4,.09,.13),(6,.13,.24),(8,.17,.34)][s]
        if s==3: g.ell((x,.05,z),(.065,.09,.065),pal(['#e8741c','#ff9434'],.05));g.cyl((x,.12,z),.045,.03,'#c95a12')
        for i in range(n):
            a=i*2.4+x*9;q=np.array([x+math.cos(a)*L,h*rs.uniform(.8,1.1)+(.07 if s==3 else 0),z+math.sin(a)*L]);g.cap((x,.04 if s<3 else .13,z),q,.012,.012,G2);g.ell(q,(.045,.035,.045),[G3,G2,G4][i%3])
def pomme_terre(g,s,rs):
    for x,z in spots(4,.25):
        if s: g.ell((x,0,z),(.17+.02*s,.05+.02*s,.17+.02*s),'#644730')
        if s==0: sprout(g,x,z,.08,G3);continue
        n,R,h=[0,(5,.1,.15),(9,.16,.27),(13,.2,.36)][s]
        for i in range(n): a=i*2.4;r=R*math.sqrt((i+.4)/n);g.ell((x+math.cos(a)*r,h*(1-.35*r/R)+.02*(i%2),z+math.sin(a)*r),(.07,.035,.07),['#356e2b','#4a8c36','#5fa343'][i%3])
        g.cap((x,0,z),(x,h,z),.025,.02,G2)
        if s==3:
            for i in range(3): a=i*2.1+x*5;g.ell((x+math.cos(a)*.18,.06,z+math.sin(a)*.18),(.075,.06,.06),pal(['#c99a5c','#e2bb7c'],.04))
            for i in range(3): a=i*2.1;g.ell((x+math.cos(a)*.09,h+.06,z+math.sin(a)*.09),(.04,.025,.04),'#f3ecff');g.box((x+math.cos(a)*.09,h+.085,z+math.sin(a)*.09),(.013,.013,.013),'#ffcf3d')
def fraise(g,s,rs):
    for x,z in spots(4,.25):
        if s==0: sprout(g,x,z,.06);continue
        n,R=[0,(5,.12),(8,.17),(9,.2)][s]
        for i in range(n): a=i*2.4;r=R*(.45+.55*i/n);y=.1+.04*s-.05*i/n;g.cap((x,.02,z),(x+math.cos(a)*r,y,z+math.sin(a)*r),.012,.012,G3);g.ell((x+math.cos(a)*r,y,z+math.sin(a)*r),(.065,.022,.065),['#2f7a34','#46983f','#62b04a'][i%3])
        if s==2:
            for i in range(4): a=i*1.57+.4;p=(x+math.cos(a)*.14,.21,z+math.sin(a)*.14);g.ell(p,(.04,.015,.04),'#ffffff');g.box((p[0],.23,p[2]),(.013,.013,.013),'#ffcf3d')
        if s==3:
            for i in range(5): a=i*1.26+.4;p=np.array([x+math.cos(a)*.215,.085+.03*(i%2),z+math.sin(a)*.215]);g.ell(p,(.052,.068,.052),grain(['#e3202f','#e3202f','#f03a42','#e3202f','#ffd970']));g.ell(p+(0,.066,0),(.04,.014,.04),G3)
def tuteur(g,x,z,h): g.box((x,h/2,z),(.018,h/2,.018),'#9a7348')
def tomate(g,s,rs):
    for x,z in spots(4,.25):
        if s==0: sprout(g,x,z,.08);continue
        h=[0,.34,.68,.92][s]
        if s>1: tuteur(g,x+.04,z,h+.08)
        g.path([(x,0,z),(x+.03,h*.5,z+.02),(x,h,z)],.02,.015,G2)
        for i in range([0,6,12,16][s]): a=i*2.4;y=h*(.18+.85*i/[1,6,12,16][s]);r=.09+.05*math.sin(i/[1,6,12,16][s]*3);g.ell((x+math.cos(a)*r,y,z+math.sin(a)*r),(.07,.035,.07),['#2f6e2f','#44893a','#5aa045'][i%3])
        if s==2:
            for i in range(4): a=i*1.9;g.ell((x+math.cos(a)*.15,h*(.35+.15*i),z+math.sin(a)*.15),(.03,.03,.03),'#ffd83d' if i%2 else '#a8cf52')
        if s==3:
            for i in range(8): a=i*2.4+.8;p=np.array([x+math.cos(a)*.16,.2+.085*i,z+math.sin(a)*.16]);g.ell(p,(.06,.055,.06),'#e5301f' if i%4 else '#ff8a2a');g.box(p+(0,.055,0),(.025,.012,.025),G2);g.box(p+(math.cos(a)*.03,.03,math.sin(a)*.03),(.013,.013,.013),'#ff9c8a')
def mais(g,s,rs):
    for k,(x,z) in enumerate(spots(4,.25)):
        if s==0: sprout(g,x,z,.12);continue
        h=[0,.5,1.15,1.7][s]*(1+.06*(k%2));g.cap((x,0,z),(x,h,z),.026,.02,pal(['#5d9a3a','#7ab54a'],.15,k))
        for i in range([0,4,7,9][s]): a=i*2.7+k;y=h*(.12+.8*i/[1,4,7,9][s]);L=[0,.2,.3,.33][s];leafy(g,x,y,z,a,L,.2,.28,.042,(G2,G3) if s<3 else ('#5f9a38','#93b84a'))
        if s>1: 
            for i in range(4): a=i*1.57+k;g.cap((x,h,z),(x+math.cos(a)*.07,h+.13,z+math.sin(a)*.07),.012,.012,'#d9b25a')
        if s==3:
            for i in range(2): a=i*3.0+k*1.3+.6;p=np.array([x+math.cos(a)*.075,h*.45+.16*i,z+math.sin(a)*.075]);g.ell(p+(0,.02,0),(.065,.13,.065),G4);g.ell(p+(math.cos(a)*.02,.075,math.sin(a)*.02),(.062,.15,.062),grain(['#ffd23a','#ffc62c','#ffe06a']));g.ell(p+(math.cos(a)*.03,.22,math.sin(a)*.03),(.02,.03,.02),'#8a4a24')
def piment(g,s,rs):
    for x,z in spots(4,.25):
        if s==0: sprout(g,x,z,.07);continue
        h=[0,.24,.42,.55][s];g.cap((x,0,z),(x,h,z),.02,.015,'#5a7a35')
        for i in range([0,6,12,15][s]): a=i*2.4;r=[0,.08,.14,.17][s]*(.5+.5*(i%3)/2);g.ell((x+math.cos(a)*r,h*(.4+.65*i/[1,6,12,15][s]),z+math.sin(a)*r),(.055,.028,.055),['#2a6a35','#3b8442','#539c4a'][i%3])
        if s==2:
            for i in range(4): a=i*1.7;g.ell((x+math.cos(a)*.16,h*.8,z+math.sin(a)*.16),(.028,.022,.028),'#ffffff')
        if s==3:
            for i in range(9): a=i*2.4+.5;p=np.array([x+math.cos(a)*.19,.2+.04*i,z+math.sin(a)*.19]);c=['#e01b1b','#ff3b1f','#ffa51f'][i%3 if i%4 else 0];g.path([p+(0,.03,0),p-(0,.05,0),p+(math.cos(a)*.035,-.12,math.sin(a)*.035)],.026,.012,c);g.box(p+(0,.05,0),(.013,.02,.013),G3)
def vigne(g,s,rs,L=.4,cl=('#3b7a30','#4f9439','#6cae48')):
    if s==0: sprout(g,0,0,.12);sprout(g,.09,.06,.08);return
    m=[0,.5,.85,1.08][s];lo=.07 if s==3 else 0
    for i in range(5):
        a=i*1.257+.3;p=[(0,.03,0)]+[(math.cos(a+.25*math.sin(t*5))*L*t*m*1.12,.035,math.sin(a+.25*math.sin(t*5))*L*t*m*1.12) for t in(.35,.7,1)];g.path(p,.018,.015,G2)
        for k,q in enumerate(p[1:]):
            if s==3 and k==0: continue
            g.cap(q,(q[0],.11+.05*(k%2)+.03*s-lo*1.6,q[2]),.012,.012,G3);g.ell((q[0],.13+.05*(k%2)+.03*s-lo*1.6,q[2]),(.09*m+.02,.022,.09*m+.02),cl[(i+k)%3])
def citrouille(g,s,rs):
    vigne(g,s,rs,.42)
    if s==2: 
        for x,z in((.2,.1),(-.18,-.12)): g.ell((x,.07,z),(.075,.065,.075),'#8fae3a');g.ell((x+.08,.18,z+.08),(.05,.04,.05),'#ffb52e')
    if s==3:
        for x,z,r in((-.07,-.06,.31),(.31,.29,.16)):
            def f(P,x=x,z=z,r=r): a=np.arctan2(P[...,2]-z,P[...,0]-x);k=1-.1*np.abs(np.cos(a*4))**3;return (np.hypot(P[...,0]-x,P[...,2]-z)/(r*k))**2+((P[...,1]-r*.72)/(r*.76))**2<1
            def c(P,x=x,z=z): a=np.arctan2(P[:,2]-z,P[:,0]-x);return np.where((np.abs(np.cos(a*4))>.86)[:,None],rgb('#c9560f'),np.where((P[:,1]>r*1.1)[:,None],rgb('#ff9a2e'),rgb('#f07d18')))
            g.add((x-r,0,z-r),(x+r,r*1.6,z+r),f,c);g.path([(x,r*1.4,z),(x+.02,r*1.4+.07,z),(x+.07,r*1.4+.1,z)],.028,.022,'#5d7a35')
def melon(g,s,rs):
    vigne(g,s,rs,.42,cl=('#3f8048','#55995a','#79b567'))
    if s==2:
        for x,z in((.18,.12),(-.2,-.1)): g.ell((x,.07,z),(.08,.065,.065),'#7dbb5e');g.ell((x-.1,.17,z+.05),(.04,.03,.04),'#ffe04a')
    if s==3:
        for x,z,r,L in((-.05,-.13,.23,.32),(.17,.29,.15,.2)):
            def c(P,x=x,z=z,r=r): a=np.arctan2(P[:,1]-r*.9,P[:,2]-z);return np.where((np.sin(a*4+np.sin(P[:,0]*22)*.5)>.15)[:,None],rgb('#1f5a2a'),rgb('#93d860'))
            g.ell((x,r*.9,z),(L,r*.95,r),c);g.cap((x+L,r,z),(x+L+.05,r+.05,z),.018,.015,'#7a8a45')
def fruit_ambre(g,s,rs):
    if s==0: g.cap((0,0,0),(0,.16,0),.02,.015,'#8a5a3a');g.box((.05,.17,0),(.045,.015,.025),'#ffb63d',1);g.box((-.05,.15,0),(.045,.015,.025),'#ff9a1f',1);g.ell((0,.02,0),(.12,.04,.12),'#5b3f2a');return
    h=[0,.42,.8,1.05][s];b=pal(['#5a3522','#7a4a30'],.08);g.path([(0,0,0),(.05,h*.35,.03),(-.03,h*.65,-.02),(0,h,0)],.05,.03,b)
    for i in range([0,4,7,9][s]):
        a=i*2.4;R=[0,.18,.32,.38][s]*(1-.25*(i%2));e=np.array([math.cos(a)*R,h*(.62+.5*i/9)+.08,math.sin(a)*R]);g.path([(0,h*(.35+.06*i),0),e*.6+(0,h*.12,0),e],.022,.014,b)
        for k in range(3): am=a+(k-1)*.8;g.ell(e+(math.cos(am)*.06,.02+.02*k,math.sin(am)*.06),(.075,.032,.075),['#2f7d74','#3f9c8a','#6cc2a4'][(i+k)%3])
        if s==2 and i%2: g.ell(e-(0,.05,0),(.035,.035,.035),'#ffd890',1)
        if s==3: q=e-(0,.12,0);g.cap(e,q,.012,.012,'#7a4a30');g.ell(q-(0,.03,0),(.062,.075,.062),pal(['#e87808','#ffa41a','#ffd24a'],.05,i),1)
CROPS=['ble','carotte','pomme_terre','fraise','tomate','mais','piment','citrouille','melon','fruit_ambre']
VS=dict(carotte=.035,pomme_terre=.035,tomate=.035,mais=.035)
def make(n,s): v=VS.get(n,.03)*1.5;g=G(v);globals()[n](g,s,np.random.default_rng(7+s));return mesh(g.grid(),v,bottom=False,flatleaf='tout',cull=True),v
