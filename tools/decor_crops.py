"""10 cultures x 4 stades, emprise 1 m2, couleurs fixes (reconnaissables de loin), dessinees par pieces (voir formes.py)"""
from decor import *
from formes import *
from decor_trees import dirh
G1,G2,G3,G4='#357027','#4b9434','#6db445','#a4d95f'
V1,V2=[G1,G2,G3],[G2,G3,G4]
def feuille(m,p,a,L,monte,tombe,w,cols=V1,n=4,creux=.16,**k):
    """feuille en arc ; monte, tombe : en fraction de la longueur"""
    d=dirh(a);p=np.array(p,float);m.feuille([p+d*L*t+(0,L*(monte*t-tombe*t*t),0) for t in(0,.33,.67,1)],w,cols,0,n,ep=w*.14,creux=creux,**k)
def pousse(m,x,z,h=.11,c=(G3,G4),a=0.,motte=True):
    """jeune pousse : motte, tige, deux cotyledons bien ronds"""
    if motte: m.pastille((x,-.012,z),(0,1,0),.085,.085,'#5b3f2a',h=.55,seg=8)
    t=np.array([x,h,z]);m.tige([(x,-.01,z),(x+.008,h*.5,z),t],[.014,.011],c[0],seg=5,n=2,bout=False)
    for s in(0,math.pi): feuille(m,t-(0,.005,0),a+s,.105,.75,.35,.033,[c[0],c[1]],4,.2)
    m.losange(t,dirh(a+1.2)*.3+(0,1,0),.05,.018,c[1])
def places(n,s=.27): return {1:[(0,0)],4:[(-s,-s),(s,-s),(-s,s),(s,s)],9:[(i*s*1.12,j*s*1.12) for i in(-1,0,1) for j in(-1,0,1)]}[n]
def fleurette(m,p,n,r,col,coeur='#ffcf3d',k=5):
    """petite fleur ouverte vers n"""
    n=unit(n);u,w=repere(n)
    for i in range(k): a=i*2*math.pi/k;m.losange(p,u*math.cos(a)+w*math.sin(a)+n*.3,r,r*.42,col,haut=n,dos=False)
    m.pastille(np.array(p)+n*.004,n,r*.3,r*.3,coeur,h=.6,seg=5)
def ble(m,s,rs):
    k=4;T=[((i%k-(k-1)/2)*.225+rs.normal()*.02,(i//k-(k-1)/2)*.225+rs.normal()*.02) for i in range(k*k)]
    for i,(x,z) in enumerate(T):
        a=i*2.4;d=dirh(a)
        if s==0:
            for j in range(3): m.losange((x,-.01,z),dirh(a+j*2.1)*.35+(0,1,0),.15-.02*j,.02,[G3,G4,G2][j])
            continue
        if s==1:
            for j in range(4): b=a+j*1.57;feuille(m,(x,-.01,z),b,.20,1.9-.3*(j%2),.35,.021,V2,3)
            continue
        c=(['#5f9a38','#8db448','#b4c456'],['#b98a2c','#d9a838','#e8bf50'])[s-2];H=(.62,.80)[s-2]*rs.uniform(.92,1.08);t=np.array([x,H,z])+d*.05;m.tige([(x,-.01,z),(x,H*.55,z),t],[.016,.013,.011],c,seg=4,n=2,bout=False)
        feuille(m,(x,H*(.32 if i%2 else .48),z),a+2,.26,1.1,1.0,.024,c,3)
        if s==2: m.tige([t-(0,.03,0),t+d*.02+(0,.07,0),t+d*.05+(0,.17,0)],[.014,.03,.008],['#9dba4c','#c3cf66'],seg=5,n=3,bout=False)
        else: # epi : grains en chevrons, barbes
            e=unit(d*.16+(0,1,0));m.tige([t-e*.03+e*.27*q for q in np.linspace(0,1,8)],[.018,.046,.030,.044,.027,.038,.022,.008],['#e0a52a','#f2c13c','#ffd95e'],seg=5,n=7,bout=False)
            for j in range(3): m.losange(t+e*.17,e+dirh(a+j*2.1)*.28,.16,.011,'#ffe49a',dos=False)
def carotte(m,s,rs):
    for i,(x,z) in enumerate(places(9,.25)):
        if s==0: pousse(m,x,z,.07,(G3,G4),i*.7);continue
        L,k,h=((.11,4,.15),(.15,5,.26),(.17,5,.34))[s-1];y=.075 if s==3 else 0
        if s==3: m.tour([(.05,-.04),(.072,.03),(.052,.078),(.012,.085)],(x,0,z),['#ef7a1c','#ff9434','#f98a2a','#b8621a'],seg=9)
        for j in range(k): # fanes plumeuses
            a=j*2*math.pi/k+i;d=dirh(a);m.feuille([(x,y-.01,z),(x+d[0]*L*.35,y+h*.6,z+d[2]*L*.35),(x+d[0]*L,y+h*(.92 if j%2 else 1.1),z+d[2]*L)],(.034,.044,.05)[s-1],[G2,G3,G4],0,4,ep=.006,creux=.15,dents=.55,haut=-d+(0,.3,0))
def pomme_terre(m,s,rs):
    for i,(x,z) in enumerate(places(4,.25)):
        if s==0: pousse(m,x,z,.09,(G2,G3),i*.9);continue
        m.pastille((x,-.02,z),(0,1,0),.18+.014*s,.18+.014*s,'#6a4a32',h=.28+.07*s,seg=10);R,h,k=((.13,.17,6),(.18,.27,8),(.21,.33,9))[s-1]
        for j in range(k): a=j*2.39996+i;q=math.sqrt((j+.6)/k);b=np.array([x,.03+h*(1-q)*.75,z])+dirh(a)*.02;feuille(m,b,a,R*(.7+.45*q),1.15-.55*q,.65,.058+.012*s,['#2d6529','#43873a','#64a84a'],3,.14)
        if s==3:
            for j in range(2): fleurette(m,np.array([x,h*.98,z])+dirh(j*2.1+i)*.06,dirh(j*2.1+i)*.5+(0,1,0),.045,'#efe4ff')
            for j in range(3): a=j*2.1+i*1.3+.5;p=np.array([x,.055,z])+dirh(a)*.185;m.pastille(p-dirh(a)*.01-(0,.02,0),dirh(a)*.5+(0,1,0),.075,.062,deg(['#b9854a','#e6bd7e'],.02,.10),seg=8,h=1.15)
def fraise(m,s,rs):
    for i,(x,z) in enumerate(places(4,.25)):
        if s==0: pousse(m,x,z,.07,(G3,G4),i*.8);continue
        R,k,h=((.12,5,.10),(.16,6,.15),(.17,6,.17))[s-1]
        for j in range(k): # feuilles a trois lobes portees par une tige
            a=j*2*math.pi/k+i;t=np.array([x,h*(1.1 if j%2 else .8),z])+dirh(a)*R*.55;m.tige([(x,0,z),t],[.012,.009],G3,seg=3,n=1,bout=False)
            for v,L in((0,1.),(-1.,.85),(1.,.85)): m.losange(t,dirh(a+v)-(0,.12,0),R*.66*L,.05,['#469a3f','#3a8a3a','#59ab48'][(j+(v>0))%3])
        for j in range(3 if s==2 else 0): a=j*2.1+i+.5;p=np.array([x,h+.06,z])+dirh(a)*.09;m.tige([(x,.05,z),p],[.008,.007],G3,seg=3,bout=False);fleurette(m,p,dirh(a)*.4+(0,1,0),.05,'#ffffff')
        for j in range(3 if s==3 else 0):
            a=j*2*math.pi/3+i+.55;d=dirh(a);p=np.array([x,.125,z])+d*.205;m.tige([(x,.08,z),p-d*.03+(0,.045,0),p+(0,.012,0)],[.008,.007],G3,seg=3,n=2,bout=False);m.tour([(.001,-.125),(.036,-.09),(.061,-.03),(.042,.008),(.001,.012)],p,['#c9142a','#e3202f','#f03a45'],seg=8)
            for q in range(6): b=q*2.4;y=-.085+.013*q;r=float(np.interp(y,[-.09,-.03,.0],[.036,.061,.052]));m.losange(p+dirh(b)*r*1.02+(0,y,0),(0,-1,0),.015,.005,'#ffe27a',haut=dirh(b),dos=False)
            for q in range(5): m.losange(p+(0,.010,0),dirh(q*1.257)+(0,-.12,0),.056,.019,G3,dos=False)
def feuille_tomate(m,p,a,L,w=.05,cols=('#2f6e2f','#44893a','#66ab49')): feuille(m,p,a,L,.35,.7,w,list(cols),3,.14,dents=.4)
def tomate(m,s,rs):
    for i,(x,z) in enumerate(places(4,.25)):
        if s==0: pousse(m,x,z,.09,(G2,G3),i*.7);continue
        h=(.30,.62,.86)[s-1]
        if s>1: m.tige([(x+.035,-.02,z),(x+.03,h+.12,z)],[.017,.015],'#a27c50',seg=5,n=1);m.tige([(x-.02,h*.55,z),(x+.045,h*.56,z)],[.022,.022],'#d9c18c',seg=5,n=1)
        m.tige([(x,-.01,z),(x-.02,h*.5,z+.02),(x+.01,h,z)],[.022,.015],[G2,G3],seg=5,n=3,bout=False);k=(6,8,7)[s-1]
        for j in range(k): u=j/(k-1);feuille_tomate(m,(x,h*(.16+.84*u),z),j*2.39996+i,(.15,.20,.20)[s-1]*(1.1-.35*u),.055)
        for j in range(4 if s==2 else 0): a=j*1.7+i;p=np.array([x,h*(.4+.16*j),z])+dirh(a)*.12;fleurette(m,p,dirh(a)+(0,.2,0),.04,'#ffd83d','#f0a020')
        for j in range(4 if s==3 else 0):
            a=j*2.39996+i+.8;p=np.array([x,.17+.155*j,z])+dirh(a)*(.14-.006*j);g=.078-.004*j;c=('#e8321f','#f0402a') if j!=3 or i%2 else ('#ff9a35','#ffb04a');m.tour([(g*.35,-g*.8),(g*.95,-g*.25),(g*.93,g*.35),(g*.45,g*.80),(.001,g*.78)],p,list(c),seg=8);t=p+(0,g*.80,0)
            for q in range(5): m.losange(t,dirh(q*1.257)+(0,-.25,0),g*.8,g*.22,G2,dos=False)
def mais(m,s,rs):
    for i,(x,z) in enumerate(places(4,.25)):
        if s==0:
            for j in range(3): feuille(m,(x,-.01,z),j*2.1+i,.15,1.5,.5,.026,V2,3)
            continue
        h=(.42,1.05,1.55)[s-1]*(1+.05*(i%2));c=(['#4f8c33','#76b548'],['#5d9a3a','#8cbf50'],['#6a9a3c','#a4bd55'])[s-1];m.tige([(x,-.02,z),(x+.01,h*.5,z),(x,h,z)],[.034,.028,.016],c,seg=6,n=3);k=(5,7,7)[s-1];L=(.26,.36,.38)[s-1]
        for j in range(k): u=j/(k-1);feuille(m,(x,h*(.10+.80*u),z),j*2.7+i,L*(1.1-.35*u),1.05,1.25,.046,V1 if s<3 else ['#4f8c33','#7ab045','#b4c860'],4,.22)
        for j in range(5 if s>1 else 0): m.losange((x,h-.02,z),dirh(j*1.257+i)*.55+(0,1,0),.20,.02,'#dcb65e',dos=j%2==0)
        for j in range(2 if s==3 else 0): # epis dodus dans leurs feuilles
            a=j*3.0+i*1.3+.6;d=dirh(a);e=unit(d*.42+(0,1,0));p=np.array([x,h*.38+.20*j,z])+d*.045;m.tour([(.045,.03),(.058,.11),(.044,.21),(.006,.265)],p,['#f5b21f','#ffc92e','#ffd84a','#ffe88a'],seg=8,axe=e)
            u,w=repere(e)
            for q in range(2): b=q*3.1+1.2;v=u*math.cos(b)+w*math.sin(b);m.feuille([p-e*.02,p+v*.062+e*.07,p+v*.085+e*.19],.045,[G3,G4,'#cbe48a'],0,3,ep=.006,creux=-.3,haut=v)
            m.losange(p+e*.245,e+d*.5-(0,.1,0),.075,.02,'#9a5428',haut=d)
def piment(m,s,rs):
    for i,(x,z) in enumerate(places(4,.25)):
        if s==0: pousse(m,x,z,.08,(G2,G3),i*.8);continue
        h=(.20,.36,.46)[s-1];m.tige([(x,-.01,z),(x+.01,h*.6,z),(x,h,z)],[.02,.013],['#5a7a35',G3],seg=5,n=2,bout=False);k=(6,9,9)[s-1]
        for j in range(k): u=j/(k-1);feuille(m,(x,h*(.35+.65*u),z),j*2.39996+i,(.12,.16,.17)[s-1]*(1.1-.3*u),.75,.75,.040,['#28652f','#3b8442','#62ab52'],3,.18)
        for j in range(4 if s==2 else 0): a=j*1.6+i;fleurette(m,np.array([x,h*.9,z])+dirh(a)*.11,dirh(a)+(0,.4,0),.038,'#ffffff')
        for j in range(7 if s==3 else 0):
            a=j*2.39996+i+.5;d=dirh(a);p=np.array([x,.27+.026*j,z])+d*(.175-.006*j);c=[['#c91414','#ec2a20'],['#e01b1b','#ff4a2a'],['#f08a1a','#ffb52e']][(0,1,0,2,1,0,1)[j]];m.tige([p,p+d*.018-(0,.06,0),p+d*.012-(0,.12,0),p+d*.05-(0,.165,0)],[.027,.033,.024,.004],c,seg=5,n=3,bout=False);m.boule(p+(0,.004,0),(.032,.018,.032),G3,f=0);m.tige([p,p+(0,.035,0)-d*.02],[.008,.007],G3,seg=3,bout=False)
def feuille_ronde(m,p,r,cols,a=0.,pli=.12):
    """grande feuille lobee en ombrelle (courges)"""
    k=10;t=np.arange(k)*2*math.pi/k+a;q=r*(1+.13*np.where(np.arange(k)%2==0,1,-1));q[0]*=.55;p=np.array(p,float);E=p+np.stack([np.cos(t)*q,-pli*r*(1+.5*np.where(np.arange(k)%2==0,1,-1)),np.sin(t)*q],1);I=p+np.stack([np.cos(t)*r*.5,np.full(k,.05*r),np.sin(t)*r*.5],1);V=np.vstack([E,I,p]);Fa=np.array(sum([[(i,(i+1)%k,k+i),((i+1)%k,k+(i+1)%k,k+i),(k+i,k+(i+1)%k,2*k)] for i in range(k)],[]));N=normales(V,Fa);N=N if N[:,1].sum()>0 else -N;C=np.vstack([np.tile(rgb(cols[1]),(k,1)),np.tile(rgb(cols[0]),(k,1)),rgb(cols[2])]);m.add(V,Fa,N,C);m.add(V-(0,.004,0),Fa,-N,C*.75)
def coussin(m,s,rs,cl,L=.40):
    """vigne rampante : tiges au sol, grandes feuilles rondes"""
    if s==0: pousse(m,0,0,.13,(cl[1],cl[2]),.3);pousse(m,.10,.07,.08,(cl[1],cl[2]),1.4,False);return
    k=(4,5,5)[s-1];g=(.55,.85,1.)[s-1]
    for i in range(k):
        a=i*2*math.pi/k+.3;P_=[(0,.0,0)]+[(math.cos(a+.3*math.sin(t*5))*L*t*g*1.15,.03,math.sin(a+.3*math.sin(t*5))*L*t*g*1.15) for t in(.35,.7,1.)];m.tige(P_,[.02,.016,.012],cl[1],seg=4,n=5,bout=False)
        for j in(1,2,3) if s==2 else (2,3) if s==3 else(1,3): q=np.array(P_[j]);y=(.13,.17,.12)[s-1]+.045*((i+j)%2);r=(.105,.125,.125)[s-1]*(1.1-.1*j);m.tige([q,(q[0],y,q[2])],[.011,.009],cl[2],seg=3,bout=False);feuille_ronde(m,(q[0],y,q[2]),r,(cl[0],cl[1],cl[2]),a+j)
def citrouille(m,s,rs):
    coussin(m,s,rs,('#3b7a30','#4f9a3b','#7cbd52'))
    if s==2:
        for x,z,a in((.21,.10,.4),(-.19,-.13,3.6)): m.boule((x,.065,z),(.075,.062,.075),deg(['#7a9a34','#a8c24c'],0,.12),f=2);fleurette(m,(x+.07,.20,z+.09),(.2,1,.2),.085,'#ffb52e','#ff8f1a')
    if s==3:
        for x,z,r,q in((-.06,-.05,.30,18),(.31,.30,.15,14)): # cotes bien marquees
            k=q;m.tour([(.02,.02),(r*.72,.03),(r*.98,r*.42),(r*1.0,r*.82),(r*.80,r*1.24),(r*.42,r*1.42),(r*.10,r*1.34)],(x,0,z),lambda P,x=x,z=z,r=r,q=q:rampe(['#c9560f','#f58220','#ff9a30'],np.clip(abs(np.cos(np.arctan2(P[:,2]-z,P[:,0]-x)*(4.5 if q==18 else 3.5)))*.75+.25*P[:,1]/(r*1.4),0,1)),seg=k*2 if q==18 else k,relief=lambda t,i:.84+.18*abs(math.cos(t*(4.5 if q==18 else 3.5)))**.6);m.tige([(x,r*1.30,z),(x+.012,r*1.45+.02,z),(x+.06,r*1.5+.05,z+.01)],[r*.13,r*.10,r*.11],['#5d7a35','#86a04a'],seg=6,n=3)
def melon(m,s,rs):
    coussin(m,s,rs,('#3f8048','#58a05c','#86c274'))
    if s==2:
        for x,z in((.20,.13),(-.21,-.11)): m.boule((x,.065,z),(.085,.062,.066),'#8ccb68',f=2);fleurette(m,(x-.09,.19,z+.07),(0,1,.2),.06,'#ffe04a')
    if s==3:
        for x,z,r,L in((-.04,-.10,.21,.30),(.20,.31,.13,.17)): # rayures franches
            k=24 if r>.2 else 16;n=9;t=np.arange(k)*2*math.pi/k;V=[];C=[]
            for i in range(n+1): u=-1+2*i/n;u=math.sin(u*math.pi/2);q=math.sqrt(max(0,1-u*u))+.02;V.append(np.stack([np.full(k,u*L),np.cos(t)*q*r,np.sin(t)*q*r],1)+(x,r*.92,z));C.append(np.array([rgb('#1f6330') if j%4<2 else rgb('#8fdc60') for j in range(k)]))
            V=np.concatenate(V);Fa=bande(n+1,k);N=(V-(x,r*.92,z))/np.array([L*L,r*r,r*r]);N/=np.linalg.norm(N,axis=1)[:,None];m.add(V,Fa,N,np.concatenate(C));m.tige([(x+L*.97,r,z),(x+L+.05,r+.05,z)],[.017,.013],'#7a8a45',seg=5)
def fruit_ambre(m,s,rs):
    if s==0:
        m.pastille((0,-.012,0),(0,1,0),.12,.12,'#5b3f2a',h=.5,seg=9);m.tige([(0,0,0),(.01,.08,0),(0,.16,0)],[.02,.013],'#8a5a3a',seg=5,n=2,bout=False)
        for a in(0,3.14): feuille(m,(0,.155,0),a,.12,.8,.4,.04,['#f08a14','#ffc24a'],4,.2)
        m.boule((0,.18,0),.022,'#ffd86a',1,f=1);return
    h=(.40,.76,1.0)[s-1];b=['#5a3522','#80502f','#8f5f3a'];m.tige([(0,-.02,0),(.05,h*.33,.03),(-.03,h*.66,-.02),(.01,h*.95,0)],[.062,.045,.036,.022],b,seg=7,n=6)
    for a in(0,2.1,4.2): m.tige([(0,.07,0),dirh(a)*.08+(0,.025,0),dirh(a)*.15-(0,.02,0)],[.03,.028,.012],b[0],seg=4,n=2,bout=False)
    k=(3,6,7)[s-1];E=[(np.array([.01,h+.02,0]),.8)]
    for i in range(k): a=i*2.39996;R=(.17,.28,.33)[s-1]*(1-.2*(i%2));e=dirh(a)*R+(0,h*(.66+.30*i/k)+.05,0);m.tige([(0,h*(.35+.08*i*6/k*.8),0),e*.55+(0,h*.20,0),e],[.024,.018,.012],b[1:],seg=4,n=3,bout=False);E.append((e,1.))
    m.touffes([(e+(0,.035,0),(.15*g*(.85+.1*s),.105*g*(.85+.1*s),.15*g*(.85+.1*s))) for e,g in E],['#256d66','#3a9a88','#6fcbaa','#a4e6c8'],0,.35,f=2,eparse=True)
    for i,(e,g) in enumerate(E[1:]):
        if s==2 and i%2==0: fleurette(m,e+dirh(i*2.4)*.09,dirh(i*2.4)+(0,.4,0),.05,'#ffe3a0','#ffb52e')
        if s==3: p=e+dirh(i*2.4)*.05-(0,.13,0);m.tige([e,p+(0,.05,0)],[.009,.008],'#7a4a30',seg=3,bout=False);m.tour([(.001,-.085),(.04,-.065),(.062,-.02),(.05,.03),(.022,.062),(.001,.066)],p,['#e87808','#f89416','#ffb02a','#ffc848','#ffd96a','#c98a30'],1,seg=9)
CROPS=['ble','carotte','pomme_terre','fraise','tomate','mais','piment','citrouille','melon','fruit_ambre']
def make(n,s): m=M();globals()[n](m,s,np.random.default_rng(7+s));m.relever(.3);return m.tri(1.1),1.
