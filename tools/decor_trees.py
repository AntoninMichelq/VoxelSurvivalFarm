"""22 arbres dessines par pieces (voir formes.py), 4 niveaux de detail. Feuillage code .5 (clair, multiplie par la teinte du biome)."""
from decor import *
from formes import *
F=['#8fa47c','#c6d8aa','#ebf8cc','#fbffde'] # ombre -> lumiere, teintable
CF=['#76917a','#a3bd9b','#cfe2ba','#eef7d0']
SEC=['#a5a878','#d0d29a','#ece9ba','#fbf6d2']
def sph(rs,n,el=(-.2,1)):
    i=np.arange(n)+.5;h=el[0]+(el[1]-el[0])*i/n;p=i*2.39996+rs.random()*6;k=np.sqrt(np.maximum(0,1-h*h));return np.stack([np.cos(p)*k,h,np.sin(p)*k],1)
def dirh(a): return np.array([math.cos(a),0,math.sin(a)])
def racines(m,k,R,r,col,seed=0,h=.5,L=1.):
    """pattes d'elephant au pied du tronc"""
    if m.q>1: return
    rs=np.random.default_rng(seed)
    for i in range(k): d=dirh(i*2*math.pi/k+rs.random()*.6);l=L*(.8+rs.random()*.4);m.tige([d*R*.3+(0,h,0),d*R*1.05+(0,h*.38,0),d*(R+l*.55)+(0,r*.35,0),d*(R+l)+(0,-r*.7,0)],[r*.9,r,r*.72,r*.3],col,seg=m.k(6,4),n=m.k(6,3),bout=False)
def couronne(cen,R,Ry,n,r,rs,el=(-.35,.92),coeur=.62,j=.12):
    """boules sur un oeuf, autour d'un coeur"""
    cen=np.array(cen,float);B=[(cen,(R*coeur,Ry*coeur*1.1,R*coeur))]
    for d in sph(rs,n,el): q=r*rs.uniform(.86,1.16);B.append((cen+d*np.array([R-q*.8,Ry-q*.62,R-q*.8])*rs.uniform(1-j,1),(q,q*.88,q)))
    return B
def branches(m,de,vers,r,col,k=.18,seed=0,sub=0):
    rs=np.random.default_rng(seed)
    for i,(a,b) in enumerate(zip(de,vers)):
        a=np.array(a,float);b=np.array(b,float);L=np.linalg.norm(b-a);c=(a+b)/2+np.array([0,-k*L*.6,0])+rs.normal(size=3)*k*L*.3;m.tige([a,c,b],[r,r*.7,r*.38],col,seg=m.k(6,5,3,3),n=m.k(5,3,2,1))
def chene(m):
    b=['#5a3f2a','#7a573a','#6a4a32'];rs=np.random.default_rng(4);m.tige([(0,-.15,0),(.12,1.0,.05),(-.05,2.1,.1),(.1,4.7,0)],[.66,.46,.42,.27],b);racines(m,6,.42,.24,b[0],1,.6,.75)
    if m.q<3: branches(m,[(0,1.9+.12*i,.08) for i in range(5)],[dirh(i*1.257+.4)*2.0+(0,3.9+.35*(i%2),0) for i in range(5)],.26,b[1],.14,3)
    m.touffes(couronne((.05,5.25,0),3.55,2.35,13,1.42,rs,(-.42,.95)),F,f=m.k(4,3,1,1))
    if m.q==0:
        for i in range(4): a=i*1.9;m.pastille((math.cos(a)*.45,.55+i*.3,math.sin(a)*.45),dirh(a)+(0,.2,0),.17,.12,'#7d9a45')
def bouleau(m):
    rs=np.random.default_rng(8);w=['#d8d3c6','#f4f1e8','#fbfaf4'];f=['#9cab7c','#ccd8a4','#ecf2c6','#fbfddc'];B=[]
    for t,(x,z,H,r) in enumerate(((0,0,9,.2),(.5,.3,7,.15))):
        P=[(x,-.1,z),(x*1.3+.05,H*.3,z*1.2),(x*1.9-.05,H*.6,z*1.8),(x*2.3+.15,H*.9,z*2.4)];m.tige(P,[r*1.35,r,r*.75,r*.3],w,seg=m.k(8,6,4,3))
        if m.q<2:
            Q=courbe(P,40)
            for i in range(m.k(11,5)): j=2+i*m.k(3,6);u=j/40;a=i*2.4+t;R=r*(1.2-u*.75);m.pastille(Q[j]+dirh(a)*R*.97,dirh(a),R*.62,.045,'#3a3431',h=.3,seg=6,haut=(-math.sin(a),0,math.cos(a)))
        c=courbe(P,20);k=(8,6)[t]
        for i in range(k): u=.4+.52*i/(k-1);q=c[int(round(u*20))];a=i*2.4+t*1.2;L=1.0*math.sin(min(1,(1.06-u)*2.0)*1.57)+.05;g=1.12-.62*max(0,u-.45)/.5;B.append((q+dirh(a)*L+(0,.25,0),(g*.95,g*.86,g*.95)))
        B.append((c[-1]+(0,.05,0),(.62,.85,.62)))
        if m.q<2: branches(m,[c[7+i] for i in range(4)],[c[7+i]+dirh(i*2.4)*.8+(0,.6,0) for i in range(4)],.06,w[1],.1,t)
    m.touffes(B,f)
def erable(m):
    b=['#5e4e42','#83705f','#75645a'];rs=np.random.default_rng(12);c=['#a8341c','#d6531f','#ef7f2c','#fbb347'];m.tige([(0,-.15,0),(-.08,1.2,0),(.08,2.6,.05),(0,4.7,0)],[.5,.34,.29,.17],b);racines(m,5,.32,.18,b[0],2,.5,.6)
    if m.q<3: branches(m,[(0,2.1+.13*i,.02) for i in range(5)],[dirh(i*1.257)*1.8+(0,4.0+.3*(i%2),0) for i in range(5)],.19,b[1],.12,5)
    B=couronne((0,5.15,0),3.1,2.75,12,1.25,rs,(-.45,.8));B.append((np.array([.1,7.2,0]),(1.15,.95,1.15)));m.touffes(B,c,0,f=m.k(4,3,1,1))
    if m.q==0:
        for i in range(22): a=rs.random()*6.3;r=rs.uniform(.9,3);y=rs.random()*6;m.losange((math.cos(a)*r,.05,math.sin(a)*r),(math.cos(y),.12,math.sin(y)),.26,.11,c[1+i%3])
def cerisier(m):
    b=['#442c27','#6a4840','#5a3b35'];rs=np.random.default_rng(5);P=['#dc7fa2','#f3a3c0','#fcc8d9','#fff0f5'];m.tige([(0,-.12,0),(.16,.6,.05),(-.08,1.25,.1),(.08,3.5,0)],[.46,.32,.28,.15],b);racines(m,5,.3,.17,b[0],3,.42,.55);B=[]
    E=[(dirh(a)*L+(0,y,0),r) for a,L,y,r in((.3,1.75,3.5,1.12),(1.5,1.9,3.25,1.0),(2.6,1.7,3.75,1.15),(3.8,1.95,3.3,1.05),(5.0,1.75,3.6,1.1))]
    if m.q<3: branches(m,[(.02,1.3+.12*i,.05) for i in range(5)],[e-(0,.2,0) for e,_ in E],.18,b[1],.16,2)
    for i,(e,r) in enumerate(E):
        B.append((e,(r,r*.72,r)));d=dirh(i*1.25+.9);B.append((e+d*r*.72-(0,.12,0),(r*.62,r*.48,r*.62)));B.append((e*np.array([.55,1,.55])+(0,.55,0),(r*.9,r*.7,r*.9)))
    B.append((np.array([0,4.55,0]),(1.25,.8,1.25)));m.touffes(B,P,0,.38)
    if m.q==0:
        for i in range(24): a=rs.random()*6.3;r=rs.uniform(.6,2.9);y=rs.random()*6;m.losange((math.cos(a)*r,.04,math.sin(a)*r),(math.cos(y),.1,math.sin(y)),.14,.07,P[1+i%3])
def conifere(m,H,R,tr,b,y0,et,cols,seed=1,neige=False,creux=1.):
    """jupes empilees a bord festonne, pointe pleine"""
    rs=np.random.default_rng(seed);m.tige([(0,-.12,0),(0,y0+1.,0)] if m.q else [(0,-.12,0),(.02,.5,0),(0,y0+1.2,0)],[tr*1.45,tr] if m.q else [tr*1.6,tr,tr*.9],b,bout=False);racines(m,5,tr,tr*.55,b[0],seed,tr*1.6,tr*1.9)
    k=m.k(et,et,max(4,et-2),3);seg=m.k(28,14,9,6);y=y0;pas=(H-y0)/(k+.55);C=np.array([rgb(c) for c in cols])
    for i in range(k):
        u=i/k;r=R*(1-u)**.86+.12*R;h=pas*(1.95 if i<k-1 else 1.62);yb=y0+pas*i;ph=rs.random()*6;nf=max(5,7-i//2);th=np.arange(seg)*2*math.pi/seg;am=.12 if m.q<2 else 0
        on=1+am*np.abs(np.sin(nf*th/2+ph))-am*.6;tp=np.sqrt(np.clip(on-1+am*.6,0,1)/max(am,1e-6)) if am else np.ones(seg)
        prof=((.0,1.),(.2,.66),(.52,.32),(.86,.07),(1.,0.),(.84,.03),(.3,.22)) if m.q==0 else ((.0,1.),(.4,.42),(1.,0.),(.55,.12)) if m.q<3 else ((0.,1.),(1.,0.),(.2,.15));V=[];K=[]
        for j,(a,z) in enumerate(prof):
            q=r*a*(1+(on-1)*a*a);V.append(np.stack([np.cos(th)*q,np.full(seg,yb+h*z)-r*.20*a**3*(1-.5*tp*(a>.8))+(0.06*r if a==1 else 0),np.sin(th)*q],1));l=len(prof)-1;g=[1.,.8,.62,.72,.98,.18,.0] if m.q==0 else [1.,.66,.95,.05] if m.q<3 else [.9,.8,0]
            K.append(np.repeat(rampe(cols,np.array([g[j]*.86+.14*u])),seg,0))
        V=np.concatenate(V);K=np.concatenate(K);Fa=bande(len(prof),seg);N=normales(V,Fa);A=np.stack([V[:,0],np.zeros(len(V)),V[:,2]],1);N=N if (A*N)[:seg*2].sum()>0 else -N;m.add(V,Fa,N,K,.5)
        if neige:
            on2=.70+.16*np.sin(nf*th+ph)+.08*np.sin(3*th+ph) if m.q<2 else np.full(seg,.74);V=[];ep=m.k(.07,.07,.09,.12)*(R/2.5)
            Q=((.0,1.,1),(.35,.52,1),(.8,.13,1),(1.,.0,-.6)) if m.q==0 else ((0.,1.,1),(1.,.0,.3))
            for a,z,e in Q:
                q=r*a*on2;x=np.clip(q/r,0,1);yy=np.interp(x,[p[0] for p in ((.0,1.),(.2,.66),(.52,.32),(.86,.07),(1.,0.))],[1.,.66,.32,.07,0.]) if m.q==0 else np.interp(x,[0,.4,1],[1.,.42 if m.q<3 else .6,0.]);V.append(np.stack([np.cos(th)*(q+ep*e*.7),yb+h*yy-r*.20*x**3+ep*e,np.sin(th)*(q+ep*e*.7)],1))
            V=np.concatenate(V);Fa=bande(len(Q),seg);N=normales(V,Fa);A=np.stack([V[:,0],np.full(len(V),.5),V[:,2]],1);N=N if (A*N).sum()>0 else -N;m.add(V,Fa,N,deg(['#dbe8f4','#ffffff'],yb-r*.2,yb+h*.4))
    if neige: m.boule((0,H-.14,0),(.17,.24,.17),'#ffffff',f=m.k(2,1,0,0))
def sapin(m): conifere(m,11,2.75,.24,['#4c3627','#6b4e39'],1.15,7,CF,3)
def sapin_neige(m): conifere(m,11,2.55,.24,['#4c3a30','#6d5748'],1.0,7,['#7f9c95','#a2bdb2','#c4dacb','#dcebdc'],6,True)
def pin(m):
    b=['#7c4a30','#a4643f','#b87a52'];rs=np.random.default_rng(15);P=[(0,-.12,0),(-.06,3.6,.05),(.22,7.4,.1),(.45,10.6,.25)];m.tige(P,[.42,.3,.22,.1],b);racines(m,5,.28,.16,b[0],1,.5,.6);c=courbe(P,20);B=[];D=[];E=[]
    if m.q<2:
        for i in range(4): a=i*2.1;y=5+i*1.6;m.tige([c[int(y)],c[int(y)]+dirh(a)*.55+(0,.12,0)],[.08,.04],b[1],seg=4)
    for i in range(11):
        u=i/10;q=c[int(10+9.6*u)];a=i*2.4;L=(2.0*(1-u)**.6+.12)*rs.uniform(.9,1.1);e=q+dirh(a)*L+(0,.42,0);g=1.12-.36*u;D.append(q);E.append(e);B.append((e,(g*1.2,g*.5,g*1.2)));B.append((e*np.array([.6,1,.6])+q*np.array([.4,0,.4])+(0,.2,0),(g*.72,g*.42,g*.72))) if m.q==0 else 0
    if m.q<3: branches(m,D[:9],E[:9],.1,b[1],.1,1)
    B.append((c[-1]+(0,.15,0),(.72,.62,.72)));m.touffes(B,CF,eparse=True,f=m.k(3,2,1,0))
def sequoia(m):
    b=['#6b3522','#93502f','#a8603c'];rs=np.random.default_rng(21);cr=lambda u,t:1+(.30*max(0,1-u*9)**2*(.5+.5*math.cos(t*7)))+.055*math.cos(t*9)*(u<.75)
    m.tige([(0,-.2,0),(0,3,0),(0,7,0),(0,13,0),(.05,21.2,0)],[1.22,.86,.7,.46,.08],b,seg=m.k(27,10,6,4),n=m.k(12,6,3,2),prof=cr if m.q==0 else None)
    if m.q<2: m.pastille((0,1.0,-.98),(0,.18,-1),.95,.34,'#2f1a14',h=.12,seg=10,haut=(0,1,0))
    B=[];D=[];E=[]
    for i in range(17):
        u=i/16;y=8.2+12.0*u;a=i*2.4;L=(2.15*(1-u)**.7+.12)*rs.uniform(.92,1.08);g=1.5-.85*u;e=dirh(a)*L+(0,y,0);D.append((0,y-.3,0));E.append(e);B.append((e,(g*1.12,g*.66,g*1.12)));B.append((dirh(a+.7)*L*.35+(0,y+.45,0),(g*.8,g*.62,g*.8))) if m.q<2 else 0
    if m.q<2: branches(m,D[:9],E[:9],.17,b[1],.05,1)
    B.append((np.array([.05,21.0,0]),(.62,1.15,.62)));m.touffes(B,CF,eparse=True,f=m.k(3,1,1,0))
def palme(m,t,a,L,monte,tombe,w,cols,code=.5,n=None,tors=0):
    """palme large a encoches, epaisse"""
    d=dirh(a);k=dirh(a+1.57);P=[t+d*L*x*(1-.10*x)+k*tors*x*x+(0,L*(monte*x*(1-x)*2.4-tombe*x**2.1),0) for x in np.linspace(0,1,6)];n=n or m.k(16,8,4,3);m.feuille(P,w*m.k(1,1,.85,.85),cols,code,n,ep=w*.10,creux=-.30,dents=m.k(.42,.4,0,0))
PA=['#a9bd8c','#d3e6b0','#f0fccc']
def palmier(m):
    rs=np.random.default_rng(3);H=7.2;P=[(1.5*(t**1.7),-.12+H*t,.3*math.sin(t*3)) for t in np.linspace(0,1,7)];col=['#8d6f4d','#b0906a','#a5845e'];n=m.k(27,8,3,2);m.tige(P,[.34,.23,.2,.18,.17,.16,.17],col,n=n,seg=m.k(9,6,4,3),prof=(lambda u,t:1.12 if round(u*27)%2 else .93) if m.q==0 else None);t=np.array(P[-1])
    m.boule(t,(.27,.3,.27),'#7b5d3c',f=m.k(3,2,1,0));k=m.k(7,7,6,6)
    for i in range(k): palme(m,t+(0,.1,0),i*2*math.pi/k+.2,2.95+rs.random()*.35,.22,.46+rs.random()*.12,.52,PA,tors=rs.normal()*.3)
    for i in range(m.k(5,4,3,0)): palme(m,t+(0,.18,0),i*2*math.pi/m.k(5,4,3,1)+.55,2.35,.55,.12+rs.random()*.1,.44,PA)
    if m.q<3:
        for i in range(m.k(4,3,2)): m.boule(t+dirh(i*1.6)*.3-(0,.2,0),.19,['#6b4527','#7d5532','#8fa04a'][i%3],f=m.k(3,1,0))
def jungle(m):
    b=['#5f4e3b','#86745a','#978568'];rs=np.random.default_rng(31);cf=lambda u,t:1+max(0,1-u*3.6)**1.8*1.9*max(0,math.cos(t*2.5+.4))**1.3*1.2
    m.tige([(0,-.15,0),(.05,3,-.03),(.15,7,-.1),(.3,11.2,-.2)],[.72,.62,.52,.42],b,seg=m.k(25,10,6,4),n=m.k(12,6,2,1),prof=cf if m.q<2 else None);top=np.array([.3,10.4,-.2]);B=[];D=[];E=[]
    if m.q>1: m.tige([(0,-.15,0),(0,2.2,0)],[1.35,.6],b[0],seg=m.k(6,6,6,4),bout=False)
    for i in range(9):
        a=i*2.4;L=2.9 if i%3 else 2.1;e=top+dirh(a)*L+(0,1.7+.45*(i%3)+(3.4-L)*.5,0);B.append((e,(1.85,1.0,1.85)));D.append(top-(0,.9-.1*i,0));E.append(e-(0,.4,0))
    for i in range(4): B.append((top+dirh(i*1.57+.5)*1.35+(0,3.5,0),(1.55,1.0,1.55)))
    B.append((top+(0,4.1,0),(1.8,1.1,1.8)));B.append((top+(0,2.6,0),(2.6,1.2,2.6)))
    if m.q<3: branches(m,D[:m.k(9,7,4)],E[:m.k(9,7,4)],.27,b[1],.12,1)
    m.touffes(B,F)
    for i in range(m.k(12,8,4,0)): # lianes
        a=i*2.4+.3;q=top+dirh(a)*(1.6+1.7*((i*.37)%1))+(0,1.6,0);L=3.0+3.2*((i*.61)%1);w=dirh(i*1.7)*.35;Q=[q,q+w*.7-(0,L*.5,0),q+w*.3-(0,L,0)];m.tige(Q,[.09,.075,.05],[F[0],F[1]],.5,seg=m.k(5,3,3),n=m.k(6,3,2));C=courbe(Q,8)
        for j in range(m.k(7,3,0)): m.losange(C[1+j if m.q==0 else 2+j*2],dirh(j*2.4+i)-(0,.5,0),.42,.15,F[1+j%3],.5)
def fougere_arbo(m):
    rs=np.random.default_rng(9);H=3.6;b=['#4a3526','#6d5139','#5a4230'];m.tige([(0,-.12,0),(.1,H*.5,.02),(.25,H,.1)],[.32,.23,.2],b,seg=m.k(9,6,4,3),n=m.k(18,4,2,1),prof=(lambda u,t:1.16 if round(u*18)%2 else .9) if m.q==0 else None);t=np.array([.25,H,.1]);k=m.k(9,9,7,6)
    for i in range(k): palme(m,t,i*2*math.pi/k,2.6+rs.random()*.3,.42,.44+rs.random()*.12,.46,PA,n=m.k(20,8,4,2))
    for i in range(m.k(6,5,4,3)): palme(m,t+(0,.08,0),i*2*math.pi/m.k(6,5,4,3)+.5,1.9,.75,.05,.38,PA,n=m.k(16,8,4,2))
    if m.q==0:
        for i in range(3): d=dirh(i*2.1);q=t+d*.12;m.tige([q,q+(0,.5,0)+d*.05,q+(0,1.0,0)+d*.12,q+(0,1.28,0)+d*.32,q+(0,1.12,0)+d*.52,q+(0,.96,0)+d*.38],[.075,.07,.06,.055,.05,.05],[F[1],F[3]],.5,seg=6,n=14)
def bambou(m):
    rs=np.random.default_rng(14);k=m.k(11,10,7,5);v=['#aebd84','#c3d094','#b8c287'];B=[]
    for i in range(k):
        a=i*2.4;r=.16+.22*math.sqrt(i);H=rs.uniform(5.4,8.4);o=dirh(a)*r;e=o*3.0+rs.normal(size=3)*np.array([.25,0,.25])+(0,H,0);f=lambda t:o+(e-o)*np.array([t**2,t,t**2])-(0,.1*(1-t),0);nn=8;g=m.k(.088,.095,.12,.15)
        if m.q==0: # noeuds : bourrelet clair
            u=[];R=[]
            for j in range(nn): u+=[(j+.0)/nn,(j+.06)/nn,(j+.12)/nn];R+=[1.28,1.28,.95]
            u.append(1.);R.append(.6);P=np.array([f(t) for t in u]);d=np.gradient(P,axis=0);th=np.arange(6)*2*math.pi/6;V=np.concatenate([p+np.outer(np.cos(th),(1,0,0))*g*(1-.4*t)*w+np.outer(np.sin(th),(0,0,1))*g*(1-.4*t)*w for p,t,w in zip(P,u,R)]);Fa=bande(len(u),6);N=normales(V,Fa);A=V-np.repeat(P,6,0);N=N if (A*N).sum()>0 else -N;m.add(V,Fa,N,np.repeat(np.array([rgb('#eef0c0') if w>1 else rgb(v[i%3]) for w in R]),6,0),.5)
        else: m.tige([f(t) for t in(0,.5,1)],[g,g*.85,g*.5],v[i%3],.5,seg=m.k(5,4,3,3),n=m.k(4,4,2,1),bout=False)
        for j in range(m.k(6,5,4,3)):
            t=.42+.58*j/(m.k(6,5,4,3)-1);q=f(t);aa=j*2.4+i;L=.62*(1.2-t)+.22;c=q+dirh(aa)*L+(0,.12,0)
            if m.q==0: m.tige([q,c],[.03,.02],F[1],.5,seg=3)
            z=m.k(4,3,2,1)
            for l in range(z): am=aa+(l-(z-1)/2)*.8;m.losange(c-dirh(aa)*.06,dirh(am)-(0,.35+.1*l,0),m.k(.62,.78,1.1,1.6),m.k(.115,.16,.27,.42),F[1+(j+l)%3],.5)
def acacia(m):
    b=['#5a4635','#7d634a','#8c7055'];rs=np.random.default_rng(6);m.tige([(0,-.12,0),(.12,.8,0),(0,1.9,.08)],[.46,.31,.27],b);racines(m,5,.28,.15,b[0],1,.4,.5);D=[];E=[];B=[]
    for i in range(7): a=i*2*math.pi/7+rs.random()*.3;L=(2.55,1.75)[i%2];e=dirh(a)*L+(0,5.45-(L-1.6)*.2+.12*(i%3),0);D.append((.02,1.5+.05*i,.08));E.append(e);B.append((e+(0,.18,0),(1.3,.46,1.3)));B.append((e+dirh(a+.9)*.75+(0,.05,0),(.85,.34,.85)))
    if m.q<3: branches(m,D,E,.19,b[1],.13,2)
    else: branches(m,D[::3],E[::3],.2,b[1],.1,2)
    B.append((np.array([0,6.05,0]),(1.7,.5,1.7)));B.append((np.array([.6,6.35,.4]),(1.0,.38,1.0)));m.touffes(B,SEC,creux=.4)
def baobab(m):
    b=['#7d6657','#a08873','#b09a87'];rs=np.random.default_rng(17);pl=lambda u,t:1+.045*math.cos(t*7+u*3)+.22*max(0,1-u*8)**2*(.5+.5*math.cos(t*7))
    m.tige([(0,-.15,0),(0,1.2,0),(0,3.4,0),(0,5.4,0),(0,6.8,0),(0,7.7,0)],[1.72,1.46,1.5,1.25,.82,.42],b,seg=m.k(28,12,8,5),n=m.k(14,7,4,3),prof=pl if m.q<2 else None);D=[];E=[];B=[]
    for i in range(9): a=i*2.4;L=(2.9,2.1,1.4)[i%3];e=dirh(a)*L+(0,8.15+.35*(i%3)+(3-L)*.45,0);D.append(dirh(a)*.35+(0,6.2+.1*(i%4),0));E.append(e-(0,.15,0));B.append((e,(1.22,.74,1.22)));B.append((e+dirh(a+1.2)*.6+(0,.16,0),(.85,.6,.85))) if m.q<2 else 0
    branches(m,D[:m.k(9,9,6,4)],E[:m.k(9,9,6,4)],.36,b[1],.1,1);m.touffes(B,F,eparse=True,f=m.k(3,2,1,0))
def cactus(m):
    s=m.k(24,12,8,6)
    for P,r,j in(([(0,-.1,0),(0,1.7,0),(0,3.3,0)],[.31,.35,.29],1),([(-.12,1.4,0),(-.62,1.42,0),(-.74,1.75,0),(-.74,2.65,0)],[.17,.19,.2,.18],2),([(.12,1.9,0),(.58,1.92,0),(.7,2.2,0),(.7,2.85,0)],[.16,.18,.19,.16],2),([(0,1.05,.14),(.03,1.1,.5),(.04,1.35,.6),(.04,1.85,.6)],[.13,.15,.155,.13],2)):
        if m.q==3 and r[0]==.13: continue
        sg=s if j==1 else m.k(16,8,6,4);T=courbe(P,24)
        if m.q<2: p2=(lambda u,t,sg=sg:1.07 if round(t/(2*math.pi)*sg)%2==0 else .86)
        else: p2=None
        def col(V,T=T,sg=sg,r=r): return rampe(['#8fa87c','#bed3a0','#e2f0c0'],np.clip((np.linalg.norm(V[:,None]-T[None],axis=2).min(1)/np.interp(np.linalg.norm(V[:,None]-T[None],axis=2).argmin(1)/24,np.linspace(0,1,len(r)),r)-.84)/.24,0,1)) if m.q<2 else np.tile(rgb('#c6d9a8'),(len(V),1))
        m.tige(P,r,col,.5,seg=sg,n=m.k(4,2,2,1)*(len(P)-1),prof=p2)
        if m.q==0:
            for i in range(26 if j==1 else 9): # epines
                q=T[2+(i*7)%22];d=dirh(round((i*2.4)/(2*math.pi)*sg/2)*4*math.pi/sg);a=repere(T[min(24,3+(i*7)%22)]-q);v=a[0]*d[0]+a[1]*d[2];o=q+v*np.interp(.5,np.linspace(0,1,len(r)),r)*1.0;m.tige([o,o+v*.09+(0,.02,0)],[.016,.004],'#fbf4dc',seg=3,bout=False)
    for x,y,z,k in((0,3.6,0,1.),(-.74,2.86,0,.75),(.7,3.03,0,.7)):
        if m.q>1: m.boule((x,y,z),(.16*k,.09*k,.16*k),'#e2407c',f=m.k(1,1,0,0));continue
        for i in range(6): a=i*1.047;m.losange((x,y-.02,z),dirh(a)+(0,.75,0),.24*k,.09*k,'#ee5590' if i%2 else '#e2407c')
        m.boule((x,y+.05*k,z),.06*k,'#ffd34d',f=1)
def saule(m):
    b=['#55483a','#75654e','#867658'];rs=np.random.default_rng(23);m.tige([(0,-.15,0),(-.1,1.1,.05),(.15,2.4,.1),(.3,4.4,.1)],[.62,.44,.38,.26],b);racines(m,6,.42,.21,b[0],1,.55,.7);cen=np.array([.3,5.6,0]);B=[(cen+(0,.35,0),(2.0,1.15,2.0))]
    for i in range(7): a=i*2*math.pi/7;B.append((cen+dirh(a)*1.75+(0,-.1+.2*(i%2),0),(1.2,.85,1.2)))
    for i in range(3): B.append((cen+dirh(i*2.1+.4)*.9+(0,1.0,0),(1.1,.75,1.1)))
    if m.q<3: branches(m,[(.12,2.3+.1*i,.1) for i in range(5)],[cen+dirh(i*1.257)*1.4-(0,.4,0) for i in range(5)],.2,b[1],.1,2)
    m.touffes(B,F)
    for i in range(m.k(34,24,13,8)): # rideaux de rameaux en longues gouttes
        k=m.k(34,24,13,8);a=i*2*math.pi/k*(1 if m.q>1 else 1)+rs.normal()*.06;R=(2.75,2.2)[i%2] if m.q<2 else 2.55;y=5.35-.3*(i%2);L=rs.uniform(2.6,4.4);d=dirh(a);o=np.array([.3,0,0]);w=m.k(.30,.36,.55,.85)
        m.tige([o+d*(R-.25)+(0,y+.25,0),o+d*(R+.12)+(0,y-L*.35,0),o+d*(R+.2)+(0,y-L*.75,0),o+d*(R+.12)+(0,y-L,0)],[w*.8,w,w*.72,w*.06],[F[2],F[1],F[1],F[0]] if i%2 else [F[2],F[2],F[1],F[1]],.5,seg=m.k(6,4,4,3),n=m.k(6,4,2,2),bout=False,aplati=.42,axe=dirh(a+1.57))
def mangrove(m):
    b=['#5a4335','#7d604d','#8a6d58'];rs=np.random.default_rng(25);m.tige([(0,1.5,0),(.08,2.6,.02),(.3,4.2,.1)],[.32,.25,.18],b);k=m.k(11,9,6,5)
    for i in range(k): # racines echasses
        d=dirh(i*2*math.pi/k+rs.random()*.25);L=rs.uniform(1.15,1.95);y=rs.uniform(1.6,2.3);m.tige([(0,y,0),d*L*.42+(0,y*.93,0),d*L*.82+(0,y*.5,0),d*L+(0,-.2,0)],[.15,.12,.1,.085],[b[1],b[0]],seg=m.k(6,4,3,3),n=m.k(7,4,3,2),bout=False)
    D=[(.2,2.9+.1*i,.08) for i in range(5)];E=[np.array([.3,4.3,0])+dirh(i*1.257)*1.45 for i in range(5)]
    if m.q<3: branches(m,D,E,.13,b[1],.1,1)
    m.touffes(couronne((.3,4.95,0),2.5,1.25,10,1.05,rs,(-.25,.85)),F)
def mort_(m,b,seed,H,tr,braise=False):
    rs=np.random.default_rng(seed);P=[(0,-.15,0),(.12,H*.2,-.05),(-.05,H*.42,-.1),(.3,H*.72,-.2)];m.tige(P,[tr*1.5,tr,tr*.8,tr*.42],b,seg=m.k(9,6,4,4));racines(m,6,tr,tr*.55,b[0],seed,tr*1.8,tr*2.4);c=courbe(P,30);T=[]
    for i in range(m.k(8,8,6,5)):
        u=.4+.6*i/(m.k(8,8,6,5)-1);q=c[int(u*30)];a=i*2.4;L=H*.34*(1.2-u*.6);e=q+dirh(a)*L+(0,L*rs.uniform(.6,1.15),0);k=(q+e)/2+dirh(a)*L*.14-(0,L*.14,0);g=tr*(.52-.2*u);m.tige([q,k,e],[g,g*.72,g*.3],b,seg=m.k(6,4,3,3),n=m.k(5,3,2,1));T.append(e)
        for j in range(m.k(2,2,1,0)): s=q+(e-q)*(.5+.22*j)+(k-(q+e)/2)*.8;v=dirh(a+(.9,-1.)[j])*L*.36+(0,L*.32,0);m.tige([s,s+v*.5+(0,.02,0),s+v],[g*.5,g*.36,g*.16],b,seg=m.k(5,3,3),n=m.k(3,2,1))
    return c,T
def mort(m):
    c,_=mort_(m,['#877b70','#aa9e90','#c3b8a9'],7,6.3,.3)
    if m.q<2: m.pastille(c[12]+(0,0,-.27),(0,0,-1),.24,.14,'#2b231d',h=.1,haut=(0,1,0),seg=9)
def brule(m):
    c,T=mort_(m,['#17130f','#2a221d','#352b25'],19,7,.34);rs=np.random.default_rng(1)
    if m.q<2:
        for i in range(m.k(15,8)): j=2+i*m.k(1,2);a=i*2.4;u=j/30;r=float(np.interp(u,[0,.333,.667,1],[.51,.34,.272,.143]));m.pastille(c[j]+dirh(a)*r*.98,dirh(a),.24,.07,['#ff6a14','#ffa52a','#e2480e'][i%3],1,h=.35,seg=7,haut=(.3*math.sin(i),1,.2))
    for i,t in enumerate(T[:m.k(8,6,4,3)]): m.boule(t,m.k(.06,.07,.1,.14),'#ff7a18',1,f=m.k(1,0,0,0))
    if m.q==0:
        for i in range(6): a=i*2.4;m.pastille(dirh(a)*(.75+.08*i)+(0,.02,0),(0,1,0),.2,.15,'#241d1a',h=.5)
def champi_geant(m):
    rs=np.random.default_rng(4)
    for n_,(x,z,H,R,sr,c) in enumerate(((0,0,5.4,2.25,.42,('#a02638','#c93445','#e0525c')),(1.65,.7,2.7,1.05,.2,('#b03244','#d6485a','#e8707a')),(-1.3,-.9,1.7,.72,.15,('#b03244','#d6485a','#e8707a')))[:m.k(3,3,3,2)]):
        t=np.array([x*1.15,H*.74,z*1.15]);h=H-t[1];m.tige([(x,-.1,z),(x*1.0+sr*.3,H*.3,z),t+(0,.1,0)],[sr*1.75,sr*1.12,sr*.9],['#d9cbaf','#f2ead6','#e6d8bd'],bout=False,seg=m.k(12,8,5,4));q=(lambda k:k if n_==0 else [k[0]*2//3,k[1],k[2],k[3]])((26,14,9,7));s=q[min(m.q,3)]
        A=np.linspace(0,1.72,m.k(9,6,4,3));pr=[(max(.001,R*math.sin(a)),h*(math.cos(a)*.86+.14)) for a in A][::-1];m.tour(pr,t,[c[0],c[1],c[1],c[2]],seg=s);yb=pr[0][1]
        m.tour([(sr*.8,yb+h*.02),(R*.55,yb+h*.07),(pr[0][0],yb)],t,['#b39a78','#d9c39e','#f3e2c4'],seg=s)
        if m.q<2: # lamelles lumineuses
            for i in range(m.k(16,8) if n_==0 else m.k(9,5)): a=i*2*math.pi/(m.k(16,8) if n_==0 else m.k(9,5));d=dirh(a);m.losange(t+d*sr*.9+(0,yb+h*.005,0),d+(0,.02,0),R*.8,R*.055,'#7fd6c4',1,haut=(0,-1,0))
        for i in range(m.k(11,7,5,4) if n_==0 else m.k(6,4,3,0)): # pois
            a=i*2.4+.5;e=.16+1.05*((i+.5)/(m.k(11,7,5,4) if n_==0 else m.k(6,4,3,2)))**.75;p=t+(R*math.sin(e)*math.cos(a),h*(math.cos(e)*.86+.14),R*math.sin(e)*math.sin(a));nn=(math.sin(e)*math.cos(a)/R,math.cos(e)/(h*.86),math.sin(e)*math.sin(a)/R);g=R*(.13+.075*((i*.37)%1));m.pastille(p,nn,g,g,'#fbf3dc',seg=m.k(9,7,5,4),h=.3)
        if m.q<2: m.tour([(sr*.9,H*.53),(sr*1.6,H*.505),(sr*1.75,H*.5),(sr*1.0,H*.565)],(x*1.08+sr*.1,0,z*1.08),'#eadcc0',seg=m.k(12,8))
def prisme(m,b,d,L,R,cols,code=1,rot=0,i=0,k=6,pointe=.28):
    """cristal a pans plats"""
    d=unit(d);u,w=repere(d);b=np.array(b,float);t=np.arange(k)*2*math.pi/k+rot;E=[b+np.outer(np.cos(t),u)*r+np.outer(np.sin(t),w)*r+d*h for r,h in((R*.82,0),(R,L*(1-pointe)))];V=np.vstack([E[0],E[1],b+d*L+u*R*.12]);Fa=[];C=[];A=[rgb(c) for c in cols]
    for j in range(k): n=(j+1)%k;g=A[(j+i)%len(A)];Fa+=[(j,n,k+j),(n,k+n,k+j),(k+j,k+n,2*k)];C+=[g,g,np.clip(g*1.15+.06,0,1)]
    m.facettes(V,Fa,np.array(C),code)
def cristal_geant(m):
    rs=np.random.default_rng(11);A=['#2f8cc4','#46b8dc','#7ddcec','#6a78e4'];prisme(m,(0,-.2,0),(.12,1,.05),6,.74,A)
    for i in range(m.k(9,8,6,4)): a=i*2.4;t=.35+.6*((i*.618)%1);prisme(m,(math.cos(a)*.45,-.15,math.sin(a)*.45),(math.cos(a)*t,1,math.sin(a)*t),1.6+2.2*((i*.37+.6)%1),.26+.2*((i*.53)%1),A,1,.3*i,i)
    for i in range(m.k(7,6,4,3)): a=i*2*math.pi/m.k(7,6,4,3);m.bloc(Bloc(dirh(a)*.85+(0,.03,0),(.52,.34,.46),i+3,10),['#4a4a5c','#686880','#8686a2'],n=m.k(90,50,24,16),f=m.k(4,3,2,1),sol=-.1)
def corail(m):
    rs=np.random.default_rng(13);c=['#d8455f','#f0677a','#ff8f8c'];q=m.q
    def br(p,d,L,r,n):
        d=unit(d);e=p+d*L;m.tige([p,(p+e)/2+rs.normal(size=3)*L*.05,e],[r,r*.86,r*.8],deg(c,.2,2.3),seg=m.k(7,4,4,3),n=m.k(2,1,1,1),bout=False)
        if n==0: m.boule(e,r*1.25,'#ffa98c',f=m.k(2,0,0,0));return
        k=3 if n>2 and q<3 else 2
        for j in range(k):
            a=j*2*math.pi/k+n*1.1+rs.random()*.5;v=d+dirh(a)*.62+(0,.22,0)
            br(e,v,L*.78,r*.78,n-1)
    for i in range(3): a=i*2.1;br(dirh(a)*.2+(0,-.05,0),dirh(a)*.5+(0,1,0),.8,m.k(.19,.19,.22,.25),3 if q<2 else 2)
    m.bloc(Bloc((0,.02,0),(.66,.26,.6),4,12),['#857a82','#a3959c','#bdb0b4'],n=m.k(160,70,30,20),f=m.k(5,4,2,1),sol=-.15)
    for x,z,h in((.78,.3,.6),(-.74,.42,.8),(.2,-.8,.5),(-.45,-.6,.65))[:m.k(4,4,3,2)]: m.tour([(.11,-.05),(.14,h*.6),(.19,h*.97),(.185,h+.02),(.13,h),(.08,h-.14),(.001,h-.16)] if q<2 else [(.12,-.05),(.18,h),(.001,h-.1)],(x,0,z),['#d9901f','#f3b23c','#ffc860','#ffd37a','#c47a1c','#7a4a16','#5c3610'] if q<2 else ['#e09a28','#ffc04c','#7a4a16'],seg=m.k(11,7,5,4))
TREES={n:(globals()[n],1.) for n in('chene','bouleau','erable','cerisier','pin','sapin','sapin_neige','sequoia','palmier','jungle','fougere_arbo','bambou','acacia','baobab','cactus','saule','mangrove','mort','brule','champi_geant','cristal_geant','corail')}
def make(n):
    """quatre niveaux de la meme forme : 0 de pres, 3 a l'horizon"""
    o=[]
    for q in range(4): m=M(q);TREES[n][0](m);o.append((m.tri(),1.))
    return o
