"""Quadrupedes : ceratopsiens, sauropodes, stegosauriens, ankylosauriens, synapsides, crocodiliens et autres reptiles.
Complete CREA de creatures.py (memes outils, memes noms d'os). Unites normalisees par S (hauteur du dos ou de la hanche), avant = -Z."""
from creatures import *
from creatures import CREA,GROS
# --------------------------------------------------------------------------------------------- outils
_hide=hide
def hide(*a,fine=1.,**k): return _hide(*a,fine=fine*1.35,**k)      # grain un peu plus large : maillages plus legers
def prof(st):
    """lecture d'un profil de loft : I(z, colonne)"""
    Q=sorted(st);zs=[q[0] for q in Q];return lambda z,i:np.interp(z,zs,[q[i] for q in Q])
def peau(st,z,a,p=2.3,k=1.):
    """point de la peau : a = angle depuis le dos (0) vers le flanc (pi/2) ; k = enfoncement"""
    I=prof(st);c,s=math.cos(a),math.sin(a);e=2/p
    return np.array([np.sign(s)*abs(s)**e*I(z,2)*k,I(z,1)+np.sign(c)*abs(c)**e*I(z,3 if c>0 else 4)*k,z])
def corne(a,b,S,p0,p1,n=5):
    """degrade de la base a la pointe"""
    a,b=A(a),A(b);p0=np.array(p0,float);d=np.array(p1,float)-p0;L=max(d@d,1e-9)
    def f(P): t=np.clip(np.round(((P/S-p0)@d)/L*n)/n,0,1)[:,None]**1.4;return a*(1-t)+b*t
    return f
def pic(p,pts,r,c1,c2,S,sx=1.):
    """corne ou epine courbe, rayon r a la base, pointe fine"""
    n=len(pts);R=[r*(1-i/(n-1))**.8+.004 for i in range(n)];return p.tube(pts,R,corne(c1,c2,S,pts[0],pts[-1]),hard=True,sx=sx)
def sur(f,m,col):
    """peau f, plus une marque : m(Q,h)->masque, Q en unites S (la division est faite par l'appelant)"""
    k=A(col)
    def g(P,h):
        c=f(P,h);q=m(P,h);c[q]=np.clip(c[q]*.18+k*.82,0,1);return c
    g.aux=1;return g
def ecaille(o,k,c1,c2,c3,S,seed=7):
    """plaque dorsale : coeur clair, bord fonce, base sombre"""
    o=np.array(o,float)*S;a,b,d=A(c1),A(c2),A(c3)
    def f(P,h):
        q=np.linalg.norm((P-o-np.array([0,.42*k*S,0]))*np.array([0,.8,1.25]),axis=1)/(k*S);n=noise3(P/S,.04,seed);r=np.repeat(a[None],len(P),0);r[q<.44+.14*(n-.5)]=b;r[q<.24+.1*(n-.5)]=d;r[h<.10]=a*.55;return r
    f.aux=1;return f
def nez(h,x,y,z,r): 
    for s in(-1,1): h.dab((s*x,y,z),(r*1.1,r*1.2,r*1.3),BLACK)
def dents(p,pts,L,r,down=True,col=T):
    """rangee de dents : pts [(x,y,z)] cote droit, symetrie automatique"""
    for i,(x,y,z) in enumerate(pts):
        l=L*(1. if i%2==0 else .62)*(1 if down else 1)
        for s in(-1,1): p.cap((s*x,y+(.3*l if down else -.3*l),z),(s*x*.98,y+(-l if down else l),z+.1*l),r,r*.35,col if i%3 else T2,hard=True)
# --------------------------------------------------------------------------------------------- ceratopsiens
def motif(kind,*cols):
    """dessin de collerette : r 0..1 du centre au bord, t angle depuis le haut, n bruit"""
    C=[A(c) for c in cols]
    def f(r,t,n):
        o=np.repeat(C[0][None],len(r),0)
        if kind=='yeux':
            o[(r>.80)]=C[1];q=np.hypot((r-.52)*1.25,(t-.72)*.55);o[q<.27]=C[1];o[q<.19]=C[2];o[q<.09]=C[3]
        elif kind=='rayons': o[(np.sin(t*11)>.05)&(r>.30)]=C[1];o[r>.86]=C[2];o[(r>.30)&(r<.38)]=C[3]
        elif kind=='anneaux': o[(r>.36)&(r<.52)]=C[1];o[(r>.62)&(r<.78)]=C[2];o[r>.86]=C[3]
        elif kind=='flammes': k=.46+.30*np.abs(np.sin(t*4.5))+.10*n;o[r>k]=C[1];o[r>k+.14]=C[2];o[r>.90]=C[3]
        elif kind=='fenetres': q=np.hypot((r-.60)*1.5,(t-.52)*.80);o[r>.84]=C[1];o[(q<.34)]=C[1];o[q<.25]=C[2];o[(q<.12)&(n>.4)]=C[3]
        elif kind=='coeur': o[(r+.25*np.cos(t*3)>.75)]=C[1];o[(r+.25*np.cos(t*3)>.95)]=C[2];o[(np.abs(t)<.10)&(r>.2)]=C[3]
        return o*np.where(n>.60,1.09,np.where(n<.36,.92,1.))[:,None]
    return f
def ceratops(S,base,belly,dark,frill,pat='mottle',seed=1,ps=1.2,bulk=1.,tl=1.,legr=1.,f=1.,hw=1.,deep=1.,eye='#ff8a1f',horn='#eadfc2',tip='#3b2b20',beak='#4a4036',nose=(),brow=(),pics=(),noser=.045,browr=.052,cheek=.10,scal=9,scall=.05,bosse=None,dos=None,mark=None,scars=0,ty=0.,taild=1.,nails=None):
    P,new=rig(S,.05);B=bulk;c=hide(base,belly,dark,S,pat,seed,ps);lg=hide(base,mix(base,belly,.3),dark,S,'mottle' if pat=='bands' else pat,seed+1,ps,lo=-2.);nails=nails or horn
    if mark: c=sur(c,lambda P_,h:mark(P_/S,h),dos or dark)
    st=[(.62,.68,.10*B,.11,.12),(.48,.70,.21*B,.20,.20),(.26,.70,.285*B,.255,.27),(0,.67,.315*B,.27,.30),(-.28,.645,.290*B,.265,.29),(-.50,.63,.225*B,.23,.24),(-.66,.63,.15*B,.17,.18)]
    b=new('body',(0,.66,0));b.loft(st,c,p=2.3);I=prof(st)
    for s in(-1,1): b.ell((s*.20*B,.62,-.40),(.12*B,.18,.14),c).ell((s*.20*B,.70,.36),(.12*B,.20,.18),c)
    for z in np.arange(-.42,.56,.10):
        for s in(-1,1): b.ell((s*.09,I(z,1)+I(z,3)-.022,z),(.028,.028,.030),dark,hard=True);q=peau(st,z+.05,s*.85);b.ell(q,(.020,.022,.024),mix(dark,base,.35),hard=True)
    for i in range(scars): s=1 if i%2 else -1;b.scar((s*.30*B,.80-.03*i,.05+.12*i),(s*.32*B,.58,-.10+.14*i),.013)
    n=new('neck',(0,.65,-.55),'body');n.tube([(0,.64,-.48),(0,.65,-.62),(0,.66,-.74)],[.20*B,.185*B,.165*B],c)
    y,z=.67,-.73;h=new('head',(0,y,z),'neck');h.k=.03*S*f;hc=hide(base,belly,dark,S*.6,pat if pat!='bands' else 'mottle',seed+3,1.,lo=-.5)
    X=lambda t:z-t*f;Y=lambda v:y+v*f
    hs=[(-.06,0,.10,.10,.10),(.04,.02,.175*hw,.150,.14),(.17,.02,.168*hw,.150,.12),(.31,-.005,.115*hw,.120*deep,.08),(.43,-.025,.082*hw,.105*deep,.065),(.51,-.045,.060*hw,.075*deep,.06)];H=prof(hs)
    h.loft([(X(t),Y(yy),w*f,u*f,d*f) for t,yy,w,u,d in hs],hc,p=2.5)
    # collerette : deux demi-plaques pliees le long du milieu
    F=dict(w=.44,h=.42,b0=.08,p=2.,lean=.50,fold=.22,th=.030,tm=2.05,w2=0.);F.update(frill);W,Hh,b0,pp=F['w'],F['h'],F['b0'],F['p'];o=np.array([0,Y(.02),z-.02*f])
    ax={}
    for s in(-1,1):
        u=np.array([s*math.cos(F['fold']),0,math.sin(F['fold'])]);v=np.array([0,math.cos(F['lean']),math.sin(F['lean'])]);v=v-u*(v@u);v/=np.linalg.norm(v);ax[s]=(u,v,np.cross(u,v)*-s)
    def E(t,k=1.):
        a=W*(1+F['w2']*math.cos(t))*abs(math.sin(t))**(2/pp);e=math.cos(t);return a*k,b0+Hh*np.sign(e)*abs(e)**(2/pp)*k
    def Fp(s,a,b,n_=0.): u,v,w=ax[s];return o+(a*u+b*v+n_*w)*f
    def fc(Pp,hh):
        d=Pp/S-o;r=np.zeros(len(d));t=np.zeros(len(d))
        for s in(-1,1):
            u,v,_=ax[s];m=(d[:,0]*s>=0);a=np.abs(d[m]@u)/f;e=(d[m]@v/f-b0)/Hh;a=a/W;r[m]=(a**pp+np.abs(e)**pp)**(1/pp);t[m]=np.arctan2(a,e)
        return F['col'](r,t,noise3(Pp/S,.045,seed+4))
    fc.aux=1;T_=np.linspace(0,F['tm'],22)
    for s in(-1,1):
        u,v,_=ax[s];pts=[(-.025,b0+Hh*.99-.0)]+[tuple(np.array(E(t))*(1+.022*(i%2))) for i,t in enumerate(T_)];pts+=[(-.025,pts[-1][1])];h.poly(o,u,v,[(a*f,b*f) for a,b in pts],F['th']*f,fc,th2=F['th']*.75*f)
    h.tube([Fp(1,0,.02,.0),Fp(1,0,b0+Hh*.5,.004),Fp(1,0,b0+Hh*.93,.0)],[.050*f,.036*f,.024*f],hc)       # arete centrale
    for i,t in enumerate(np.linspace(.12,F['tm']-.10,scal)):
        for s in(-1,1): a,e=E(t);u,v,w=ax[s];p=Fp(s,a*.97,e if abs(e-b0)<.02 else b0+(e-b0)*.97);d=math.sin(t)*u+math.cos(t)*v;h.cap(p,p+d*scall*f,.030*f,.012*f,horn,hard=True)
    for t,off,r in pics:
        for s in(-1,1): a,e=E(t);p=Fp(s,a*.93,b0+(e-b0)*.93);u,v,w=ax[s];pic(h,[p]+[p+(q[0]*u+q[1]*v+q[2]*w)*f for q in off],r*f,horn,tip,S)
    for s in(-1,1):
        for L in brow: pic(h,[(s*q[0]*f,Y(q[1]),X(q[2])) for q in L],browr*f,horn,tip,S)
        h.cap((s*.16*hw*f,Y(-.05),X(.08)),(s*(.16*hw+cheek)*f,Y(-.09),X(.04)),.045*f,.013*f,horn,hard=True);h.dab((s*.080*hw*f,Y(.015),X(.425)),(.030*f,.026*f,.032*f),BLACK)
    for L in nose: pic(h,[(0,Y(q[0]),X(q[1])) for q in L],noser*f,horn,tip,S)
    if bosse:
        rg=np.random.RandomState(seed)
        for i in range(26): t=.17+.26*rg.rand();a=rg.uniform(-1,1);h.ell((a*.085*hw*f,Y(H(t,1)+H(t,3)*(1-.35*a*a)+.012),X(t)),(.042*f,(.036+.022*rg.rand())*f,.040*f),tone(bosse if i%3 else mix(bosse,'#2a2018',.35),S,.12,i),hard=True)
    h.tube([(0,Y(0),X(.46)),(0,Y(-.03),X(.55)),(0,Y(-.13),X(.575))],[.070*f,.054*f,.013*f],tone(beak,S,.12),hard=True,sx=.8)
    eyes(h,H(.19,2)*f,Y(.055),X(.19),.020*f,eye,dark)
    j=new('jaw',(0,Y(-.08),X(.06)),'head');j.loft([(X(.04),Y(-.12),.11*hw*f,.05*f,.05*f),(X(.2),Y(-.13),.11*hw*f,.045*f,.05*f),(X(.36),Y(-.125),.07*hw*f,.035*f,.045*f),(X(.46),Y(-.12),.045*f,.03*f,.035*f)],hide(mix(belly,base,.25),belly,base,S,'mottle',seed+5),p=2.5);j.loft([(X(t),Y(-.09),.05*f,.015*f,.015*f) for t in(.12,.3,.4)],GUM,mode='paint');j.cap((0,Y(-.115),X(.44)),(0,Y(-.085),X(.53)),.045*f,.018*f,beak,hard=True)
    def cy(u): return .69-(.20-ty)*u**.8,max(1-u,0)**1.1*.175*taild+.014
    pz=[.54]+[.54+.88*tl*k for k in(.25,.5,.75,1.)];tailq(new,pz,cy,c,S,sx=.9/taild**1.2)
    for s,l in((-1,'L'),(1,'R')):
        q=legr;pillar(new,'leg_f'+l,'low_f'+l,(s*.225*B,.56,-.42),(s*.265*B,.32,-.40),(s*.235*B,-.43),.125*q,.095*q,.085*q,lg,nails,s,3);pillar(new,'leg_b'+l,'low_b'+l,(s*.215*B,.64,.36),(s*.235*B,.34,.28),(s*.225*B,.36),.165*q,.105*q,.090*q,lg,nails,s,3)
    return P
Q={}
Q['styracosaure']=(ceratops(1.95,'#a8623a','#ead2a6','#5a2c1a',dict(w=.36,h=.34,b0=.09,lean=.62,col=motif('yeux','#8a4526','#2b1a16','#f2c14e','#1c2f4a')),seed=101,pat='mottle',
    nose=[[(.07,.35),(.24,.40),(.42,.41),(.56,.38)]],noser=.058,brow=[[(.10,.13,.17),(.115,.19,.19)]],browr=.040,scal=4,scall=.03,
    pics=[(.22,[(.05,.22,.02),(.09,.45,.03),(.11,.66,.01)],.052),(.62,[(.14,.17,.0),(.27,.36,.0),(.35,.56,-.02)],.050),(1.02,[(.18,.10,-.02),(.35,.22,-.04),(.48,.38,-.06)],.044),(1.42,[(.15,.01,-.02),(.28,.05,-.05)],.036),(1.80,[(.10,-.05,-.02),(.18,-.06,-.04)],.030)],scars=2),0.0465)
Q['centrosaure']=(ceratops(1.90,'#6f7f3e','#e0d9a0','#33401d',dict(w=.41,h=.36,b0=.08,lean=.42,p=2.2,col=motif('flammes','#5d6d33','#c7a93a','#e36b2c','#3a2a18')),seed=111,pat='stripes',ps=1.3,
    nose=[[(.06,.33),(.23,.40),(.38,.50),(.47,.64)]],noser=.060,brow=[[(.10,.13,.17),(.12,.20,.20)]],browr=.042,scal=9,scall=.05,
    pics=[(.16,[(.02,.10,.06),(.03,.13,.17),(.04,.03,.26),(.05,-.10,.27)],.048),(.52,[(.05,.10,-.03),(.02,.20,-.05),(-.10,.25,-.05)],.040)],eye='#ffd23a',tip='#241b14',scars=1),0.0440)
Q['pachyrhinosaure']=(ceratops(2.35,'#4b5a6e','#c9d2d6','#232c3a',dict(w=.42,h=.38,b0=.08,lean=.46,col=motif('anneaux','#4b5a6e','#8fb4c4','#232c3a','#d9e4e8')),seed=121,pat='back',f=1.04,deep=1.18,hw=1.08,
    brow=[],bosse='#a88a66',scal=8,scall=.055,pics=[(.34,[(.10,.12,.05),(.24,.18,.05),(.38,.13,.0),(.46,.02,-.05)],.056),(.04,[(.02,.10,.10),(.03,.16,.22)],.045)],eye='#aef0ff',bulk=1.08,legr=1.06,horn='#dcd3bd',beak='#2f2a26',scars=2),0.0565)
Q['kosmoceratops']=(ceratops(1.80,'#6b4a86','#e7c9d6','#321f45',dict(w=.50,h=.33,b0=.12,lean=.34,p=3.0,fold=.16,col=motif('rayons','#6b4a86','#ff9a3c','#ffd76a','#321f45')),seed=131,pat='spots',ps=.9,
    nose=[[(.07,.34),(.15,.37),(.20,.37)]],noser=.045,brow=[[(.12,.12,.16),(.26,.21,.19),(.42,.20,.24),(.53,.08,.30)]],browr=.052,scal=6,scall=.04,
    pics=[(t,[(.01,.07,.06),(.015,.05,.15),(.02,-.07,.21),(.02,-.15,.20)],.040) for t in(.10,.33,.56,.79,.98)],horn='#f3e6c8',tip='#6a2f1f',eye='#7dffb0'),0.0430)
Q['torosaure']=(ceratops(2.75,'#7a3f2b','#dfc39a','#35190f',dict(w=.43,h=.62,b0=.16,lean=.62,p=2.3,fold=.20,w2=.16,col=motif('fenetres','#6a3423','#e0b45a','#25466b','#0f1e33')),seed=141,pat='bands',ps=1.4,f=1.03,
    nose=[[(.07,.38),(.15,.42),(.19,.45)]],noser=.042,brow=[[(.09,.11,.15),(.15,.27,.22),(.19,.40,.38),(.17,.45,.60),(.13,.42,.74)]],browr=.060,scal=11,scall=.030,eye='#ffb52e',bulk=1.02,scars=3),0.0660)
Q['einiosaure']=(ceratops(1.95,'#c2a25c','#f3e8c4','#6d5426',dict(w=.36,h=.33,b0=.09,lean=.52,col=motif('coeur','#b7954f','#b03a2a','#7a1f1a','#f3e8c4')),seed=151,pat='back',ps=1.,deep=1.10,
    nose=[[(.05,.34),(.21,.40),(.27,.54),(.20,.67),(.08,.72)]],noser=.066,brow=[[(.10,.13,.17),(.11,.16,.18)]],browr=.045,scal=8,scall=.04,
    pics=[(.26,[(.04,.24,-.05),(.07,.50,-.12),(.08,.74,-.22)],.056)],eye='#ff5a2a',horn='#e9dcc0'),0.0445)
Q['protoceratops']=(ceratops(.78,'#d6ab63','#f7ebc8','#8a5a2c',dict(w=.40,h=.42,b0=.14,lean=.70,p=2.6,fold=.34,w2=.20,th=.026,col=motif('rayons','#c98f49','#a8432c','#f0d28c','#5a2f1a')),seed=161,pat='spots',ps=1.2,f=1.16,bulk=.86,legr=.92,tl=1.15,taild=1.25,deep=1.05,
    nose=[],brow=[],scal=2,scall=.01,cheek=.13,eye='#ffcc33',beak='#6b563c',ty=.04),0.0205)
# --------------------------------------------------------------------------------------------- charpente commune
def jambe(new,name,low,hip,knee,foot,rt,rk,rf,col,claw,s,toes=4,tl=.16,ex=.35):
    """patte etalee de reptile : cuisse vers l'exterieur, avant-bras vertical, doigts griffus en eventail"""
    hip,knee=np.array(hip,float),np.array(knee,float);t=new(name,hip,'body');t.k*=1.1
    t.ell(hip,(rt*1.1,rt*1.15,rt*1.25),col).tube([hip,(hip+knee)/2+[0,rt*.25,0],knee],[rt,rt*.86,rk],col);u=new(low,knee,name);fx,fz=foot;an=np.array([fx,rf*.75,fz])
    u.ell(knee,(rk*.98,)*3,col).tube([knee,(knee+an)/2+[s*rk*.12,0,0],an],[rk*.94,rf*.82,rf*.80],col).ell((fx,rf*.45,fz-rf*.3),(rf*1.12,rf*.52,rf*1.3),col)
    for d in np.linspace(-1,1,toes):
        a=d*.75+s*ex;L=tl*(1-.18*abs(d));p=np.array([fx+math.sin(a)*rf*.6,rf*.42,fz-rf*.5-math.cos(a)*rf*.4]);v=np.array([math.sin(a),0,-math.cos(a)]);e=p+v*L;e[1]=rf*.26
        u.tube([p,(p+e)/2+[0,rf*.16,0],e],[rf*.36,rf*.32,rf*.25],col).tube([e-v*.01,e+v*L*.22+[0,rf*.10,0],e+v*L*.45+[0,-rf*.16,0]],[rf*.24,rf*.18,.005],claw,hard=True)
def corps(S,base,belly,dark,st,cou,rc,av,ar,queue=None,pat='mottle',seed=1,ps=1.,lo=-.38,cut=None,sxn=.9,ongle='#e6dcc0',k=.05,etale=False,mark=None,markc=None,fine=1.,p=2.3,lomb=(),muscles=True):
    """tronc, cou (cut = indice ou commence neck2), queue (pz, cy, sx), pattes. av/ar = (hanche, genou, pied(x,z), rt, rk, rf, doigts, options)"""
    P,new=rig(S,k);c=hide(base,belly,dark,S,pat,seed,ps,lo=lo,fine=fine);lg=hide(base,mix(base,belly,.3),dark,S,'mottle' if pat=='bands' else pat,seed+1,ps,lo=-2.,fine=fine)
    if mark: c=sur(c,lambda P_,h:mark(P_/S,h),markc or dark)
    m=st[len(st)//2];b=new('body',(0,m[1],0));b.loft(st,c,p=p);I=prof(st)
    if muscles:
        for s in(-1,1):
            for (hx,hy,hz),r in((av[0],av[3]),(ar[0],ar[3])): b.ell((s*hx*.82,hy+r*.35,hz),(r*.95,r*1.35,r*1.25),c)
    cou=[np.array(q,float) for q in cou];n=new('neck',cou[1] if len(cou)>2 else cou[0],'body');N=[n]
    if cut: n.tube(cou[:cut+1]+[cou[cut]*.6+cou[cut+1]*.4],list(rc[:cut+1])+[rc[cut]*.6+rc[cut+1]*.4],c,sx=sxn);m2=new('neck2',cou[cut],'neck');m2.tube(cou[cut:],rc[cut:],c,sx=sxn);N.append(m2)
    else: n.tube(cou,rc,c,sx=sxn)
    pz,cy,sx=queue;Ts=tailq(new,pz,cy,c,S,sx=sx)
    for s,l in((-1,'L'),(1,'R')):
        for nm,(h,kn,ft,rt,rk,rf,to,op) in(('f',av),('b',ar)):
            f=jambe if etale else pillar;f(new,'leg_%s%s'%(nm,l),'low_%s%s'%(nm,l),(s*h[0],h[1],h[2]),(s*kn[0],kn[1],kn[2]),(s*ft[0],ft[1]),rt,rk,rf,lg,ongle,s,to,**op)
    return P,new,b,N,Ts,c,lg,I
def hote(b,N,Ts,I,pz,cy,nk=None):
    """piece et hauteur du dos en z : corps, cou ou queue"""
    def f(z):
        if nk and z<nk[0][2]:
            zs=[q[2] for q in nk][::-1];return N[0],np.interp(z,zs,[q[1] for q in nk][::-1])
        if z>pz[0]+.02:
            i=min(int(np.searchsorted(pz,z))-1,len(Ts)-1);y,r=cy((z-pz[0])/(pz[-1]-pz[0]));return Ts[i],y+r*.92
        return b,I(z,1)+I(z,3)*.97
    return f
# --------------------------------------------------------------------------------------------- stegosauriens
FORMES={'feuille':[(-.26,-.12),(-.42,.40),(-.24,.82),(.04,1.10),(.30,.74),(.42,.34),(.24,-.12)],'pointe':[(-.30,-.12),(-.30,.30),(-.10,.85),(.06,1.42),(.18,.85),(.32,.30),(.28,-.12)],'lance':[(-.22,-.12),(-.30,.35),(-.20,.85),(.10,1.30),(.20,.80),(.28,.35),(.20,-.12)]}
def stego(S,base,belly,dark,pl,arm,pat='stripes',seed=1,ps=1.1,ep=0.,bulk=1.,horn='#eadfc2',tip='#2c2118',epaule=None,bout=(),eye='#ffb52e',flancs=.4,f=1.,av=1.,mark=None):
    B=bulk;w=lambda z:np.clip((.15-z)/.65,0,1)*ep
    st=[(q[0],q[1]+w(q[0]),q[2]*B,q[3],q[4]*(1+w(q[0])*.5)) for q in [(.60,.70,.09,.11,.11),(.44,.72,.17,.20,.18),(.24,.71,.225,.26,.24),(0,.65,.245,.27,.26),(-.26,.56,.215,.23,.24),(-.46,.49,.155,.18,.18),(-.60,.45,.10,.12,.12)]]
    pz=[.52,.76,1.0,1.24,1.50];cy=lambda u:(.72-.12*math.sin(u*2.6),max(1-u,0)**1.05*.155+.018);e=ep;cou=[(0,.47+e,-.46),(0,.455+e,-.62),(0,.42+e,-.80)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.115*B,.085,.068],((.165*B,.46+e*.8,-.38),(.20*B,.25+e*.4,-.36),(.18*B,-.39),.095*av,.068*av,.062*av,3,{}),((.155*B,.68,.30),(.17*B,.36,.22),(.165*B,.30),.155,.085,.068,3,{}),(pz,cy,.9),pat=pat,seed=seed,ps=ps,mark=mark,ongle=horn)
    H=hote(b,N,Ts,I,pz,cy,[(0,.555+e,-.50),(0,.53+e,-.62),(0,.475+e,-.80)])
    for i,(z,k,kind,x,ti,alt) in enumerate(arm):
        p,y=H(z)
        for s in((-1,1) if not alt else ((1 if i%2 else -1),)):
            o=np.array((s*x,y-.02,z))
            if kind=='epine': d=np.array([s*(ti+.10),.80,.50]);pic(p,[o,o+d*k*.5,o+d*k+[0,-.02,.10*k]],.040 if k>.2 else .030,horn,tip,S)
            else: p.poly(o,(0,0,1),(s*ti,1,0),[(a*k,q*k) for a,q in FORMES[kind]],.019,ecaille(o,k,*pl,S),th2=.011)
    for z,d,r in bout:
        p,y=H(z)
        for s in(-1,1): o=np.array((s*.012,y-.022,z));d_=np.array(d)*[s,1,1];pic(p,[o,o+d_*.5+[0,.02,0],o+d_],r,horn,tip,S)
    if epaule:
        for s in(-1,1): o=np.array([s*.17*B,.50+e*.8,-.40]);pic(b,[o]+[o+np.array(q)*[s,1,1] for q in epaule[0]],epaule[1],horn,tip,S);b.ell(o+[0,0,.01],(.05,.075,.075),mix(pl[0],dark,.4),hard=True)
    for i in range(12):
        for s in(-1,1): z=-.42+i*.08;b.ell(peau(st,z,s*(1.05+.30*(i%2))),(.022,.024,.024),mix(belly,base,flancs),hard=True)
    y,z=.41+e,-.78;h=new('head',(0,y,z),'neck');h.k=.02*S;hc=hide(base,belly,dark,S*.5,'mottle',seed+3,.8,lo=-.4);Z=lambda t:z-t*f
    h.loft([(Z(-.03),y,.055,.055,.055),(Z(.06),y,.075*f,.066*f,.055*f),(Z(.15),y-.012,.060*f,.050*f,.035*f),(Z(.23),y-.025,.042*f,.034*f,.025*f)],hc,p=2.5);h.tube([(0,y-.012,Z(.20)),(0,y-.03,Z(.265)),(0,y-.065*f,Z(.285))],[.038*f,.029*f,.008],'#3d3529',hard=True);nez(h,.026*f,y+.004,Z(.225),.011)
    eyes(h,.073*f,y+.018*f,Z(.09),.0125*f,eye,dark)
    j=new('jaw',(0,y-.035,Z(.03)),'head');j.loft([(Z(.02),y-.055*f,.05*f,.02,.022),(Z(.14),y-.058*f,.044*f,.016,.02),(Z(.22),y-.062*f,.030*f,.013,.016)],belly);j.loft([(Z(.08),y-.043*f,.02,.008,.008),(Z(.2),y-.048*f,.014,.008,.008)],GUM,mode='paint')
    return P
ligne=lambda a,b,n,k,kind,x,ti,alt=False:[(z,k(i/(n-1)) if callable(k) else k,kind,x,ti,alt) for i,z in enumerate(np.linspace(a,b,n))]
Q['kentrosaure']=(stego(1.55,'#bd8d34','#efe0b4','#4b3113',('#5c2f1a','#d07a26','#ffd36a'),ligne(-.74,-.10,5,lambda u:.10+.13*u,'pointe',.045,.24)+ligne(.06,.46,3,lambda u:.36+.08*u,'epine',.05,.12)+ligne(.62,1.14,4,lambda u:.42-.10*u,'epine',.03,.20),seed=201,ps=1.,
    epaule=([(.22,.04,.06),(.42,.07,.20),(.58,.12,.40)],.064),bout=[(1.28,(.24,.16,.14),.036),(1.42,(.20,.06,.26),.030)]),.0345)
Q['tuojiangosaure']=(stego(2.15,'#3c7474','#d6dfc6','#143438',('#6d1826','#c2343a','#ffa070'),ligne(-.76,-.56,2,lambda u:.10+.05*u,'pointe',.03,.12)+ligne(-.40,.44,6,lambda u:.17+.20*math.sin(.35+u*2.3)**2,'pointe',.060,.20)+ligne(.61,1.10,4,lambda u:.21-.11*u,'pointe',.03,.14),seed=211,pat='bands',ps=1.1,
    bout=[(1.24,(.16,.26,.10),.038),(1.34,(.20,.22,.18),.036),(1.44,(.16,.14,.26),.030)],eye='#ffe14a'),.046)
Q['huayangosaure']=(stego(1.40,'#7c8494','#e4e6e2','#3a4152',('#1f4f86','#3f9bd0','#dff6ff'),ligne(-.74,-.54,2,lambda u:.11+.04*u,'feuille',.03,.12)+ligne(-.36,.42,5,lambda u:.17+.09*math.sin(.4+u*2.4),'feuille',.06,.26)+ligne(.62,1.08,3,lambda u:.17-.06*u,'feuille',.03,.18),seed=221,pat='spots',ps=1.2,ep=.12,bulk=1.12,f=1.18,av=1.12,
    epaule=([(.18,.12,.03),(.32,.24,.10),(.40,.36,.22)],.066),bout=[(1.30,(.17,.20,.10),.036),(1.42,(.16,.12,.22),.030)],eye='#ff8a1f'),.031)
# --------------------------------------------------------------------------------------------- ankylosauriens
def anky(S,base,belly,dark,dos,lat,cl='#6a5338',horn='#e6d6b0',tip='#4a3a28',pat='mottle',seed=1,larg=1.,haut=1.,massue=None,large=True,nuque=(),qlat=(),ql=1.,eye='#ffcf3a',qk=1.,f=1.,mark=None,cornes=1.,demi=True):
    W=larg;st=[(.66,.56,.14*W,.12,.12),(.48,.58,.30*W,.20*haut,.20),(.22,.58,.42*W,.26*haut,.28),(-.05,.57,.45*W,.27*haut,.29),(-.32,.55,.40*W,.24*haut,.26),(-.54,.52,.28*W,.19*haut,.19),(-.68,.50,.17*W,.14,.14)]
    cy=lambda u:(.56-.06*u,max(1-u,0)**1.2*.17*qk+(.048 if massue else .020));pz=[.58]+[.58+.86*ql*k for k in(.26,.51,.77,1.)];w_=1 if large else .84
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,[(0,.52,-.54),(0,.50,-.66),(0,.49,-.78)],[.17*w_,.15*w_,.13*w_],((.27*W,.46,-.38),(.32*W,.26,-.36),(.29*W,-.39),.125,.095,.085,3,{}),((.27*W,.50,.36),(.31*W,.28,.28),(.285*W,.36),.150,.10,.088,3,{}),(pz,cy,1.05),pat=pat,seed=seed,sxn=1.15,p=2.4,ongle=horn,mark=mark,muscles=False)
    n=N[0];cq=tone(cl,S,.12,seed);cq2=tone(mix(cl,horn,.35),S,.10,seed+1)
    def plaque(p,q,r,h_,pt=0.,alt=0): p.ell(q,(r,h_,r*1.05),cq if alt else cq2,hard=True);(p.cap(q,np.array(q)+[q[0]*.10,h_+pt,pt*.6],r*.55,.008,horn,hard=True) if pt else None)
    if dos=='domes':
        for i,z in enumerate(np.linspace(-.54,.54,7)):
            for a in((-.95,-.36,.36,.95) if i%2 else (-1.15,-.62,0,.62,1.15)): plaque(b,peau(st,z,a,2.4,.985),.072 if abs(a)<1 else .058,.050,.062,int(a*10)%2)
        rg=np.random.RandomState(seed)
        for i in range(90): z,a=rg.uniform(-.56,.56),rg.uniform(-1.3,1.3);b.ell(peau(st,z,a,2.4,.995),(.017,.017,.017),cq2,hard=True)
    elif dos=='bouclier':
        rg=np.random.RandomState(seed)
        for i in range(8):
            for k in range(-3,4): z=.10+.062*i;a=(k+.5*(i%2))*.30;b.ell(peau(st,z,a,2.4,.99),(.050,.034,.036),cq if (i+k)%2 else cq2,hard=True)
        for z in(-.44,-.28,-.12):
            for a in(-.70,-.25,.25,.70): plaque(b,peau(st,z,a,2.4,.985),.052,.034,.05,int(abs(a)*10)%2)
    elif dos=='bandes':
        for i,z in enumerate(np.linspace(-.54,.56,11)):
            for k in range(-4,5):
                a=k*.285;q=peau(st,z,a,2.4,.99);b.ell(q,(.050,.026,.034),cq if i%2 else cq2,hard=True)
                if k%2==0 and i%2==0: b.cap(q,q+[0,.040,.012],.022,.007,horn,hard=True)
    for z,y,L,r in lat:
        for s in(-1,1): o=np.array([s*(I(z,2)-.05),y,z]);pic(b,[o]+[o+np.array(q)*[s,1,1] for q in L],r,horn,tip,S,1.)
    for zz in((-.64,-.74) if demi else ()):
        for x in(-.13,-.045,.045,.13): n.ell((x*w_,.51+.155*w_-abs(x)*.40,zz),(.046,.036,.036),cq,hard=True)
    for z,y,x,L,r in nuque:
        for s in(-1,1): o=np.array([s*x,y,z]);pic(n if z<-.58 else b,[o]+[o+np.array(q)*[s,1,1] for q in L],r,horn,tip,S)
    y,z=.49,-.76;h=new('head',(0,y,z),'neck');h.k=.03*S;hc=hide(base,belly,dark,S*.6,'mottle',seed+3,.8,lo=-.5);X=lambda t:z-t*f
    hs=[(-.05,0,.12,.09,.09),(.04,.01,.195,.125,.10),(.18,0,.185,.115,.085),(.32,-.02,.135,.09,.06),(.41,-.03,.09,.06,.05)] if large else [(-.05,0,.10,.09,.09),(.04,.01,.145,.115,.10),(.18,0,.130,.105,.085),(.32,-.02,.088,.078,.055),(.42,-.035,.058,.05,.045)]
    hs=[(t,a*f,q*f,u*f,d*f) for t,a,q,u,d in hs];Hh=prof(hs);h.loft([(X(t),y+a,q,u,d) for t,a,q,u,d in hs],hc,p=2.8 if large else 2.4)
    for a in range(5):
        t=.02+.075*a
        for x in((-.6,-.2,.2,.6) if a%2 else(-.45,0,.45)): h.ell((x*Hh(t,2),y+Hh(t,1)+Hh(t,3)*(1-.22*x*x)-.004,X(t)),(.040*f,.022,.036*f),cq if a%2 else cq2,hard=True)
    bw=1.35 if large else .95;h.tube([(0,y,X(.38)),(0,y-.03*f,X(.46)),(0,y-.09*f,X(.475))],[.072*f,.055*f,.015],'#3d3226',hard=True,sx=bw)
    if cornes:
        for s in(-1,1): q=Hh(.0,2);h.cap((s*q*.75,y+.07*f,X(.01)),(s*(q*.75+.14*cornes),y+(.07+.06*cornes)*f,X(-.09)),.055*f,.012,horn,hard=True).cap((s*q*.8,y-.05*f,X(.04)),(s*(q*.8+.12*cornes),y-.09*f,X(-.04)),.05*f,.012,horn,hard=True)
    nez(h,.05*f*(1 if large else .7),y-.01*f,X(.425),.022*f);eyes(h,Hh(.17,2),y+.025*f,X(.17),.021*f,eye,dark)
    jw=1 if large else .70;j=new('jaw',(0,y-.07*f,X(.05)),'head');j.loft([(X(.03),y-.10*f,.13*jw*f,.03,.04),(X(.2),y-.105*f,.13*jw*f,.028,.04),(X(.38),y-.10*f,.075*jw*f,.022,.03)],mix(belly,base,.2),p=2.6);j.loft([(X(.12),y-.077*f,.06*jw,.012,.012),(X(.34),y-.08*f,.04*jw,.012,.012)],GUM,mode='paint')
    L_=pz[-1]-pz[0]
    for i,t in enumerate(Ts):
        for k in(.22,.70):
            zz=pz[i]+(pz[i+1]-pz[i])*k;yy,r=cy((zz-pz[0])/L_);u=(zz-pz[0])/L_
            if not(massue and i==3): t.ell((0,yy+r*.9,zz),(.045*(1.1-u*.6),.028,.04),cq,hard=True)
            if callable(qlat):
                for s in(-1,1):
                    q=qlat(u)
                    if q: pic(t,[(s*r*.75,yy,zz),(s*(r+q[0]*.55),yy+q[1]*.5,zz+q[2]*.4),(s*(r+q[0]),yy+q[1],zz+q[2])],q[3],horn,tip,S)
    if massue:
        zc,yc,k=pz[-1]+.03,cy(1)[0],massue;ts=Ts[3];ts.ell((0,yc,zc),(.10*k,.085*k,.115*k),tone(cl,S,.14,5),hard=True)
        for s in(-1,1): ts.ell((s*.115*k,yc,zc-.02),(.115*k,.095*k,.13*k),tone(cl,S,.14,6),hard=True).ell((s*.15*k,yc+.03*k,zc-.02),(.07*k,.075*k,.08*k),cq2,hard=True)
        ts.ell((0,yc,zc+.09*k),(.085*k,.07*k,.06*k),cq2,hard=True)
    return P
Q['euoplocephale']=(anky(1.55,'#8a4a38','#e3c4a0','#41201a','domes',[(z,.55,[(.10,.005,.02),(.17-.06*abs(z),.03,.06)],.055) for z in np.linspace(-.46,.50,7)],cl='#c0a27c',horn='#f0e2c4',tip='#8a6a48',seed=301,larg=1.08,massue=1.28,qk=.92,eye='#ffe04a'),.0370)
Q['gastonia']=(anky(1.30,'#cda54c','#f4e6bd','#5e4522','bouclier',[(-.42,.62,[(.16,.13,.01),(.30,.30,.08),(.36,.46,.20)],.075),(-.26,.60,[(.20,.08,.03),(.38,.18,.12),(.47,.28,.26)],.072),(-.08,.58,[(.17,.03,.05),(.32,.07,.14)],.060),(.10,.57,[(.13,.0,.05),(.24,.01,.13)],.052),(.28,.57,[(.11,.0,.04),(.20,.01,.11)],.046),(.44,.57,[(.10,.0,.04),(.17,.0,.10)],.040)],
    cl='#39424f',horn='#3a4656',tip='#f2ecd8',seed=311,larg=1.0,nuque=[(-.60,.60,.10,[(.05,.12,.02),(.10,.26,.10)],.050),(-.72,.56,.10,[(.10,.08,.01),(.20,.15,.08)],.042)],qlat=lambda u:(.24-.16*u,.02,.10,.046-.018*u),ql=1.18,eye='#ff6a2a',cornes=.8),.0310)
Q['sauropelta']=(anky(1.65,'#34503f','#cfd3ae','#15261d','bandes',[(z,.56,[(.08,.0,.03),(.13,.01,.08)],.042) for z in np.linspace(-.20,.52,6)],cl='#7d7a62',horn='#efe6cc',tip='#6d6248',seed=321,larg=.94,haut=1.04,large=False,cornes=0,
    nuque=[(-.44,.60,.24,[(.20,.05,.0),(.36,.12,.05),(.46,.24,.13)],.070),(-.46,.52,.24,[(.18,-.03,.0),(.32,-.05,.06),(.42,-.03,.16)],.062),(-.60,.60,.13,[(.14,.10,-.02),(.24,.24,.02),(.29,.40,.10)],.056),(-.72,.58,.10,[(.08,.09,-.01),(.14,.20,.05)],.042)],qlat=lambda u:(.12-.08*u,.0,.06,.034-.014*u),ql=1.75,qk=.95,eye='#9dff6a'),.0385)
# --------------------------------------------------------------------------------------------- sauropodes
def tete_sauro(n,new,S,y,z,f,kind,base,belly,dark,eye,seed,par,pat='mottle',beco=None):
    """petite tete : 'long' (diplodocides, museau carre, naseaux hauts), 'boite' (camarasaure, court et haut), 'fine' (prosauropode)"""
    h=new('head',(0,y,z),par);h.k=.012*S;hc=hide(base,belly,dark,S*.35,pat,seed+3,.8,lo=-.3);hd_=hide(base,base,dark,S*.35,pat,seed+3,.8,lo=-3.);Z=lambda t:z-t*f;Y=lambda v:y+v*f
    hs={'long':[(-.04,.0,.040,.040,.040),(.04,.018,.056,.052,.045),(.12,.006,.046,.038,.034),(.20,-.010,.046,.027,.026),(.245,-.016,.040,.017,.018)],
        'boite':[(-.04,.0,.046,.046,.046),(.05,.020,.068,.074,.052),(.12,.022,.060,.066,.044),(.18,.006,.054,.040,.036),(.215,-.004,.040,.024,.024)],
        'fine':[(-.04,.0,.036,.036,.036),(.04,.012,.050,.050,.040),(.12,.002,.038,.036,.028),(.20,-.010,.026,.024,.018),(.235,-.016,.016,.014,.012)]}[kind];H=prof(hs)
    h.loft([(Z(t),Y(a),w*f,u*f,d*f) for t,a,w,u,d in hs],hc,p=2.5)
    if kind=='long': h.ell((0,Y(.060),Z(.072)),(.028*f,.028*f,.050*f),hd_);nz=(.015,.078,.095)
    elif kind=='boite': h.ell((0,Y(.078),Z(.112)),(.032*f,.030*f,.046*f),hd_);nz=(.034,.070,.155)
    else: nz=(.016,.004,.212)
    for s in(-1,1): h.dab((s*nz[0]*f,Y(nz[1]),Z(nz[2])),(.012*f,.013*f,.014*f),BLACK)
    et=.07 if kind!='fine' else .065;eyes(h,H(et,2)*f,Y(H(et,1)+.012),Z(et),.0105*f,eye,dark)
    L=.235 if kind!='boite' else .205;j=new('jaw',(0,Y(-.020),Z(.02)),'head');jw=lambda t:H(t,2)*.90*f
    j.loft([(Z(.01),Y(-.040),jw(.02),.014*f,.017*f),(Z(L*.55),Y(-.046),jw(L*.55),.013*f,.018*f),(Z(L*.95),Y(-.040),jw(L*.9),.010*f,.012*f)],mix(belly,base,.2));j.loft([(Z(.06),Y(-.028),.020*f,.006*f,.006*f),(Z(L*.85),Y(-.031),.018*f,.006*f,.006*f)],GUM,mode='paint')
    if kind!='fine': dents(h,[(H(L*.92-.018*i,2)*.80*f,Y(H(L*.92-.018*i,1)-H(L*.92-.018*i,4)+.004),Z(L*.92-.018*i)) for i in range(5)],.016*f,.0062*f)
    return h
def echine(H,zs,L,r,col,x=0.,lean=.5):
    """rangee d'epines ou de tubercules le long du dos"""
    for i,z in enumerate(zs):
        p,y=H(z);l=L(i/(len(zs)-1)) if callable(L) else L
        for s in((-1,1) if x else (0,)): p.cap((s*x,y-.02,z),(s*x*1.1,y+l,z+l*lean),r,r*.35,col,hard=True)
def queue_f(z0,z1,y0,dy,r0,pw,r1,pm=.8): return lambda u:(y0-dy*u**pm,max(1-u,0)**pw*r0+r1)
def pzs(z0,z1,q=(.18,.40,.68)): L=z1-z0;return [z0]+[z0+L*k for k in q]+[z1]
_J=lambda x,y,z,rt,rk,rf,kx=.02,kz=.0,fz=0.,t=3,**o:((x,y,z),(x+kx,y*.52,z+kz),(x+kx*.5,z+fz),rt,rk,rf,t,o)
def diplodocus():
    S=3.6;st=[(.58,.90,.08,.11,.11),(.42,.92,.155,.17,.17),(.20,.92,.205,.20,.22),(-.06,.88,.215,.19,.24),(-.30,.83,.180,.175,.215),(-.48,.81,.125,.14,.155),(-.60,.81,.085,.10,.11)]
    cou=[(0,.82,-.48),(0,.86,-.80),(0,.96,-1.20),(0,1.08,-1.62),(0,1.17,-2.04),(0,1.18,-2.36)];pz=pzs(.48,3.05,(.15,.36,.64));cy=lambda u:(.92-.30*min(u*2.2,1)**.8+.10*max(u-.45,0),max(1-u*1.06,0)**2.1*.155+.0165)
    P,new,b,N,Ts,c,lg,I=corps(S,'#8f9f60','#ebe6c4','#46562e',st,cou,[.125,.092,.072,.060,.052,.046],_J(.135,.76,-.34,.090,.058,.054,kz=.02),_J(.130,.86,.28,.115,.068,.060,kz=-.06),(pz,cy,.88),pat='stripes',seed=401,ps=1.7,cut=2,ongle='#d9d2bd')
    H=hote(b,N,Ts,I,pz,cy);cc='#d0702f';echine(H,np.arange(-.54,2.3,.058),lambda u:.058-.030*u,.017,cc)
    for w,a,q in((N[0],0,2),(N[1],2,5)):
        for i in range(7 if a else 5):
            t=a+(q-a)*(i+.7)/(7.6 if a else 5.6);k=int(t);e=cou[k][1]*(1-t+k)+cou[k+1][1]*(t-k),cou[k][2]*(1-t+k)+cou[k+1][2]*(t-k);r=np.interp(t,range(6),[.125,.092,.072,.060,.052,.046]);w.cap((0,e[0]+r*.80,e[1]),(0,e[0]+r+.040,e[1]+.035),.015,.006,cc,hard=True)
    tete_sauro(N[1],new,S,1.18,-2.33,1.12,'long','#8f9f60','#ebe6c4','#46562e','#ffcf3a',401,'neck2');return P
def apatosaure():
    S=3.9;st=[(.56,.86,.09,.12,.12),(.42,.88,.18,.18,.19),(.18,.88,.250,.215,.26),(-.08,.86,.265,.21,.28),(-.32,.84,.225,.20,.25),(-.50,.83,.165,.165,.19),(-.64,.84,.12,.13,.14)]
    cou=[(0,.84,-.48),(0,.92,-.78),(0,1.07,-1.06),(0,1.24,-1.34),(0,1.36,-1.62),(0,1.38,-1.80)];rc=[.170,.150,.128,.104,.078,.056];pz=pzs(.46,2.35,(.17,.40,.68));cy=lambda u:(.88-.34*min(u*1.9,1)**.8+.06*max(u-.5,0),max(1-u,0)**1.7*.185+.0135)
    P,new,b,N,Ts,c,lg,I=corps(S,'#87644f','#dcc6ab','#3f2a20',st,cou,rc,_J(.165,.74,-.36,.115,.076,.068,kz=.02),_J(.155,.80,.27,.145,.086,.074,kz=-.05),(pz,cy,.92),pat='back',seed=411,ps=1.4,cut=2,sxn=1.16,ongle='#d9d2bd',mark=lambda Q_,h:(np.sin(Q_[:,2]*26+noise3(Q_,.12,3)*4)>.55)&(h>.05)&(h<.75)&(np.abs(Q_[:,2])<.5),markc='#c79a6a')
    for w,rg in((N[0],(.72,.90,1.02)),(N[1],(1.16,1.28,1.42,1.54))):       # plis epais du cou
        for q in rg:
            y=np.interp(q,[-c_[2] for c_ in cou],[c_[1] for c_ in cou]);r=np.interp(q,[-c_[2] for c_ in cou],rc)
            for s in(-1,1): w.ell((s*r*1.02,y-r*.55,-q),(r*.30,r*.34,.055),c)
    echine(hote(b,N,Ts,I,pz,cy),np.arange(-.50,1.5,.075),.026,.020,'#3f2a20')
    tete_sauro(N[1],new,S,1.385,-1.78,1.22,'long','#87644f','#dcc6ab','#3f2a20','#ff8a3a',411,'neck2');return P
def argentinosaure():
    S=6.8;st=[(.54,.74,.09,.11,.11),(.40,.77,.185,.18,.19),(.18,.80,.265,.215,.27),(-.08,.83,.285,.22,.29),(-.32,.86,.245,.21,.27),(-.50,.90,.170,.175,.20),(-.62,.93,.115,.13,.14)]
    cou=[(0,.92,-.50),(0,1.08,-.78),(0,1.27,-1.05),(0,1.46,-1.34),(0,1.61,-1.62),(0,1.66,-1.84)];rc=[.155,.112,.090,.074,.062,.052];pz=pzs(.44,2.05,(.19,.42,.70));cy=lambda u:(.76-.26*min(u*1.7,1)**.8,max(1-u,0)**1.45*.165+.011)
    P,new,b,N,Ts,c,lg,I=corps(S,'#575058','#c4aa94','#221c24',st,cou,rc,_J(.175,.76,-.34,.115,.078,.070,kz=.02),_J(.165,.70,.27,.135,.084,.074,kz=-.05),(pz,cy,.92),pat='mottle',seed=421,ps=1.5,cut=2,ongle='#cfc6b2',fine=.62,mark=lambda Q_,h:(np.sin(Q_[:,2]*15+noise3(Q_,.16,5)*2.6)>.50)&(h>.02),markc='#a4502a')
    rg=np.random.RandomState(4);H=hote(b,N,Ts,I,pz,cy)
    for i in range(46): z,a=rg.uniform(-.48,.48),rg.uniform(-1.25,1.25);b.ell(peau(st,z,a,2.3,.995),(.020,.018,.022),'#8f7f78' if i%3 else '#c4aa94',hard=True)
    echine(H,np.arange(-.52,1.55,.066),lambda u:.036-.016*u,.017,'#221c24')
    tete_sauro(N[1],new,S,1.665,-1.82,.98,'long','#575058','#c4aa94','#221c24','#ff5a2a',421,'neck2');return P
def amargasaure():
    S=2.3;st=[(.56,.84,.08,.11,.11),(.40,.86,.155,.18,.18),(.18,.86,.205,.215,.23),(-.08,.83,.215,.21,.25),(-.30,.80,.185,.19,.225),(-.48,.79,.130,.15,.165),(-.60,.79,.09,.11,.12)]
    cou=[(0,.80,-.48),(0,.90,-.72),(0,1.04,-.94),(0,1.17,-1.17),(0,1.23,-1.40)];rc=[.125,.092,.074,.062,.054];pz=pzs(.46,2.05,(.17,.40,.68));cy=lambda u:(.86-.30*min(u*1.9,1)**.8+.04*u,max(1-u,0)**1.6*.155+.018)
    base,belly,dark='#c9602c','#f5d8a8','#40160f';P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,rc,_J(.140,.72,-.34,.092,.062,.056,kz=.02),_J(.135,.78,.26,.118,.070,.060,kz=-.05),(pz,cy,.88),pat='bands',seed=431,ps=1.2,cut=2,ongle='#e6dcc0')
    # deux rangees d'epines reliees par une voile basse, du cou au bassin
    zc=[-q[2] for q in cou]
    def dos(z): return (np.interp(-z,zc,[q[1] for q in cou])+np.interp(-z,zc,rc)*.88) if z<-.52 else I(z,1)+I(z,3)*.95
    L=lambda z:np.interp(z,[-1.36,-1.0,-.62,-.30,.10,.50],[.10,.44,.56,.34,.18,.05])
    zs=np.linspace(-1.30,.44,17);
    for s in(-1,1):
        for w,a,q in((N[1],-1.27,-.93),(N[0],-.96,-.50),(b,-.53,.47)):
            zz=np.linspace(a,q,12);up=[(z,dos(z)+L(z)*.40*(1+.10*math.sin(z*77))) for z in zz];lo=[(z,dos(z)-.035) for z in zz[::-1]];w.poly((s*.030,0,0),(0,0,1),(s*.10,1,0),up+lo,.010,flamme(S,dos,L,'#4a1418','#a92a30','#ffb84a'))
        for z in zs:
            w=N[1] if z<-.945 else (N[0] if z<-.52 else b);y=dos(z);l=L(z);x=s*(.030+.10*0);pic(w,[(x,y-.03,z),(s*(.030+l*.10),y+l*.55,z+l*.14),(s*(.030+l*.20),y+l,z+l*.42)],.024,'#2a1712','#f0d9b0',S)
    echine(hote(b,N,Ts,I,pz,cy),np.arange(.52,1.7,.075),lambda u:.05-.03*u,.016,dark)
    tete_sauro(N[1],new,S,1.235,-1.38,1.18,'long',base,belly,dark,'#ffe14a',431,'neck2');return P
def flamme(S,dos,L,a,b,e):
    a,b,e=A(a),A(b),A(e)
    def f(P,h):
        z=P[:,2]/S;y=P[:,1]/S;d=np.array([dos(q) for q in np.round(z,2)]);l=np.array([L(q) for q in np.round(z,2)])*.40;u=(y-d)/l+.25*(noise3(P/S,.06,5)-.5);c=np.repeat(a[None],len(P),0);c[u>.30]=b;c[u>.72]=e;return c
    f.aux=1;return f
def camarasaure():
    S=3.5;st=[(.52,.76,.09,.11,.11),(.38,.79,.17,.18,.18),(.16,.81,.235,.21,.245),(-.10,.83,.250,.21,.265),(-.32,.85,.215,.20,.245),(-.48,.88,.155,.165,.18),(-.60,.91,.110,.12,.13)]
    cou=[(0,.90,-.48),(0,1.08,-.66),(0,1.30,-.80),(0,1.52,-.92),(0,1.70,-1.04)];rc=[.150,.120,.102,.088,.076];pz=pzs(.42,1.62,(.22,.46,.73));cy=lambda u:(.78-.30*min(u*1.4,1)**.85,max(1-u,0)**1.3*.155+.014)
    base,belly,dark='#c08443','#f4e4bf','#6b3a1c';P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,rc,_J(.160,.78,-.33,.105,.070,.064,kz=.02),_J(.150,.74,.26,.125,.076,.066,kz=-.05),(pz,cy,.92),pat='rosettes',seed=441,ps=1.7,cut=2,ongle='#e6dcc0')
    echine(hote(b,N,Ts,I,pz,cy),np.arange(-.50,1.3,.06),.030,.016,dark)
    for i in range(9): q=i/8.;t=q*3.9;k=min(int(t),3);e=np.array(cou[k])*(1-t+k)+np.array(cou[k+1])*(t-k);r=np.interp(t,range(5),rc);w=N[0] if t<2 else N[1];w.cap(e+[0,r*.55,r*.70],e+[0,r*.80+.02,r*1.0+.03],.018,.007,dark,hard=True)
    tete_sauro(N[1],new,S,1.715,-1.03,1.55,'boite',base,belly,dark,'#7ad0ff',441,'neck2');return P
def plateosaure():
    S=1.95;st=[(.54,.90,.08,.10,.10),(.40,.91,.135,.145,.15),(.18,.89,.170,.170,.20),(-.08,.83,.180,.165,.225),(-.32,.76,.150,.150,.185),(-.48,.73,.105,.115,.125),(-.58,.73,.075,.085,.09)]
    cou=[(0,.74,-.46),(0,.84,-.66),(0,1.02,-.82),(0,1.22,-.94),(0,1.38,-1.06)];rc=[.100,.076,.062,.054,.048];pz=pzs(.44,1.95,(.20,.44,.72));cy=lambda u:(.91-.26*min(u*1.6,1)**.9+.06*u,max(1-u,0)**1.35*.135+.014)
    base,belly,dark='#3f9468','#f1ecb4','#174a3a';P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,rc,((.135,.66,-.38),(.165,.36,-.34),(.150,-.39),.070,.048,.044,4,dict(foot_l=1.2)),((.125,.84,.24),(.150,.44,.10),(.140,.20),.130,.070,.056,4,dict(foot_l=1.45)),(pz,cy,.84),pat='stripes',seed=451,ps=1.,ongle='#2a2521',mark=lambda Q_,h:(np.abs(h-.22-.10*np.sin(Q_[:,2]*22))<.12)&(np.abs(Q_[:,2])<.62),markc='#ffd84a')
    for q in P:
        if q.name.startswith('low_f'):
            s=-1 if q.name[-1]=='L' else 1;q.tube([(s*.120,.065,-.41),(s*.100,.070,-.45),(s*.095,.030,-.485)],[.024,.018,.006],CLAW,hard=True)      # pouce griffu
    echine(hote(b,N,Ts,I,pz,cy),np.arange(-.50,1.6,.055),lambda u:.050-.028*u,.013,'#ffb52e')
    for i in range(12): t=i/11*3.85;k=min(int(t),3);e=np.array(cou[k])*(1-t+k)+np.array(cou[k+1])*(t-k);r=np.interp(t,range(5),rc);N[0].cap(e+[0,r*.55,r*.70],e+[0,r*.7+.035,r*1.0+.045],.013,.006,'#ffb52e',hard=True)
    tete_sauro(N[0],new,S,1.39,-1.045,1.25,'fine',base,belly,dark,'#ff8a1f',451,'neck');return P
Q['diplodocus']=(diplodocus(),.074)
Q['apatosaure']=(apatosaure(),.086)
Q['argentinosaure']=(argentinosaure(),.142)
Q['amargasaure']=(amargasaure(),.047)
Q['camarasaure']=(camarasaure(),.072)
Q['plateosaure']=(plateosaure(),.036)
# --------------------------------------------------------------------------------------------- tetes de chasseurs
GUEULE={
# lignes (t, haut, bas, demi-largeur) en longueurs de crane, comme HEADS
'dimetro':dict(up=[(-.12,.10,-.12,.12),(0,.25,-.17,.19),(.16,.31,-.13,.20),(.34,.29,-.07,.165),(.55,.24,-.05,.135),(.78,.19,-.06,.115),(.93,.12,-.05,.095),(1,.03,-.03,.05)],lo=[(0,-.07,-.20,.13),(.16,-.11,-.24,.175),(.45,-.06,-.19,.13),(.78,-.055,-.17,.10),(.95,-.055,-.13,.065)],eye=(.24,.20),teeth=(9,.085,.018),es=.036),
'posto':dict(up=[(-.10,.09,-.10,.10),(0,.21,-.14,.165),(.14,.26,-.12,.195),(.30,.265,-.08,.170),(.48,.22,-.05,.125),(.72,.18,-.05,.105),(.90,.14,-.045,.088),(1,.04,-.03,.045)],lo=[(0,-.05,-.17,.12),(.16,-.09,-.235,.165),(.42,-.055,-.18,.125),(.72,-.05,-.155,.10),(.93,-.05,-.14,.070)],eye=(.27,.165),teeth=(9,.095,.021),es=.031),
'varan':dict(up=[(-.12,.10,-.10,.12),(0,.155,-.12,.175),(.16,.165,-.10,.185),(.34,.135,-.06,.140),(.58,.10,-.045,.105),(.82,.085,-.04,.090),(.94,.06,-.04,.075),(1,.02,-.03,.045)],lo=[(0,-.05,-.15,.12),(.16,-.08,-.17,.165),(.45,-.05,-.13,.115),(.75,-.045,-.115,.088),(.95,-.045,-.095,.055)],eye=(.27,.085),teeth=(7,.042,.0100),es=.030),
'sarco':dict(up=[(-.06,.05,-.07,.09),(.02,.10,-.09,.145),(.12,.125,-.085,.155),(.24,.105,-.055,.115),(.36,.060,-.035,.068),(.60,.048,-.025,.050),(.80,.045,-.022,.048),(.88,.058,-.035,.064),(.95,.085,-.050,.078),(1,.040,-.040,.045)],lo=[(0,-.05,-.12,.10),(.12,-.07,-.135,.145),(.30,-.045,-.095,.080),(.60,-.030,-.075,.045),(.84,-.028,-.075,.050),(.93,-.045,-.085,.052),(.965,-.05,-.075,.030)],eye=(.155,.120),teeth=(13,.045,.0080),es=.018),
'deino':dict(up=[(-.08,.08,-.10,.14),(.02,.15,-.12,.215),(.14,.165,-.11,.230),(.28,.120,-.07,.185),(.45,.085,-.05,.160),(.68,.080,-.05,.168),(.84,.090,-.055,.160),(.94,.085,-.055,.125),(1,.035,-.04,.070)],lo=[(0,-.06,-.17,.15),(.14,-.09,-.195,.215),(.40,-.055,-.14,.155),(.70,-.050,-.13,.150),(.88,-.050,-.125,.125),(.96,-.055,-.10,.075)],eye=(.19,.155),teeth=(10,.066,.0125),es=.022),
'gorgo':dict(up=[(-.10,.10,-.12,.13),(0,.21,-.17,.185),(.16,.245,-.14,.205),(.34,.225,-.08,.165),(.55,.195,-.06,.140),(.76,.19,-.07,.135),(.92,.15,-.06,.115),(1,.05,-.04,.065)],lo=[(0,-.07,-.20,.14),(.16,-.11,-.23,.175),(.45,-.07,-.18,.125),(.78,-.07,-.21,.105),(.95,-.07,-.19,.075)],eye=(.27,.145),teeth=(8,.045,.014),es=.034),
'kapro':dict(up=[(-.08,.08,-.10,.12),(.02,.16,-.13,.185),(.15,.185,-.12,.200),(.30,.150,-.075,.150),(.48,.125,-.055,.115),(.70,.125,-.055,.110),(.86,.145,-.060,.115),(.95,.120,-.055,.090),(1,.04,-.04,.050)],lo=[(0,-.06,-.17,.13),(.14,-.09,-.20,.180),(.40,-.055,-.155,.120),(.70,-.055,-.145,.100),(.90,-.055,-.140,.090),(.97,-.06,-.11,.050)],eye=(.20,.135),teeth=(9,.060,.0150),es=.026)}
def gueule(new,S,kind,f,ny,nz,par,base,belly,dark,pat='mottle',seed=1,ps=1.,eye='#ffcc22',sourcil=True,hbase=None,sm=.03,langue=None,dehors=False,crocs=(),pente=0.):
    """tete de chasseur ; rend (tete, machoire, fonctions). crocs = (indices longs, facteur). dehors = dents visibles hors des levres (crocodiles)"""
    hd=GUEULE[kind];h=new('head',(0,ny,nz),par);X=lambda t:nz+.02*f-t*f;y0=ny+.01;up=hd['up'];lo=hd['lo'];hb=hbase or base;dy=lambda t:-pente*t*f
    I=lambda L,i:(lambda t:np.interp(t,[q[0] for q in L],[q[i] for q in L])*f);wu,JW,_t,_b,_j,_jb=I(up,3),I(lo,3),I(up,1),I(up,2),I(lo,1),I(lo,2);yt=lambda t:y0+_t(t)+dy(t);yb=lambda t:y0+_b(t)+dy(t);JT=lambda t:y0+_j(t)+dy(t)
    hc=hide(hb,mix(hb,belly,.6),dark,S*.62,pat,seed+1,ps*.9,lo=-.62);h.k=.03*S*min(f/.6,1.);h.loft([(X(t),y0+(a+d)/2*f+dy(t),w*f,(a-d)/2*f,(a-d)/2*f) for t,a,d,w in up],hc,p=2.7,sm=sm)
    h.loft([(X(t),yb(t)+.012*f,wu(t)*.72,.022*f,.03*f) for t in(.26,.45,.6,.75,.9)],MOUTH,p=3,mode='paint')
    et,ey=hd['eye'];es=hd['es']*f;ex=wu(et)*(1. if sourcil else .74);eyy=y0+ey*f+dy(et);ez=X(et)
    for s in(-1,1):
        h.ell((s*wu(.12)*.72,yb(.13)+.05*f,X(.10)),(.35*wu(.12),.10*f,.12*f),hc)
        if sourcil:
            h.dab((s*ex,eyy,ez),(ex*.5,es*2.2,es*2.6),mix(dark,'#000000',.45));h.cap((s*ex*.80,min(eyy+es*2.5,yt(et-.10)-es*.35),X(et-.10)),(s*ex*.84,min(eyy+es*1.35,yt(et+.15)-es*.1),X(et+.15)),es*1.15,es*.75,mix(dark,base,.25),hard=True)
        else: h.ell((s*ex*.92,eyy-es*.3,ez),(es*1.7,es*1.9,es*2.3),mix(hb,dark,.55),hard=True)      # oeil sureleve des crocodiles
        k=1.02 if sourcil else 1.30;h.box((s*ex*k*.95+(0 if sourcil else s*es*.6),eyy,ez-(0 if sourcil else es*.5)),(es*.75,es,es*1.45),eye,1);h.box((s*ex*k*1.0+(0 if sourcil else s*es*.8),eyy,ez-es*.75-(0 if sourcil else es*.5)),(es*.80,es*1.02,es*.36),BLACK)
        h.box((s*wu(.93)*(.70 if sourcil else .34),yt(.94)-(.045*f if sourcil else -.004),X(.945)),(max(wu(.93)*.24,.008),.014*f,.022*f),BLACK)
        nt,tl,tr=hd['teeth'];o=1.02 if dehors else .87
        for i in range(nt):
            t=.29+.67*i/(nt-1);L=tl*f*(1.25 if i%4==1 else (.55 if i%2 else 1));L=L*crocs[1] if crocs and i in crocs[0] else L;r=tr*f*(1.5 if crocs and i in crocs[0] else 1);x=s*wu(t)*o;h.tube([(x*.97,yb(t)+.03*f,X(t)),(x,yb(t)+.0*f-L*.5,X(t)-.0*f),(x*.97,yb(t)-L,X(t)+L*.22)],[r,r*.8,r*.35],T if i%3 else T2,hard=True)
    j=new('jaw',(0,yb(.06)-.02*f,X(.05)),'head');jc=hide(mix(hb,belly,.45),belly,mix(dark,base,.3),S*.62,'mottle',seed+2,ps,lo=-.1);j.loft([(X(t),y0+(a+d)/2*f+dy(t),w*f*.93,(a-d)/2*f,(a-d)/2*f) for t,a,d,w in lo],jc,p=2.6,sm=sm)
    j.loft([(X(t),JT(t)-.008*f,JW(t)*.70,.02*f,.022*f) for t in(.14,.3,.5,.7,.86)],MOUTH,p=3,mode='paint');j.loft([(X(t),JT(t)+.006*f,JW(t)*.42*w,.018*f,.02*f) for t,w in((.16,1),(.4,1.05),(.62,.95),(.76,.4))],GUM,p=2,hard=True)
    if langue:
        j.tube([(0,JT(.7)+.010*f,X(.70)),(0,JT(.95)+.012*f,X(.98)),(0,JT(.95)-.02*f,X(1.16))],[.020*f,.017*f,.014*f],langue,hard=True)
        for s in(-1,1): j.tube([(0,JT(.95)-.02*f,X(1.15)),(s*.030*f,JT(.95)-.03*f,X(1.24)),(s*.060*f,JT(.95)-.0*f,X(1.32))],[.012*f,.010*f,.008*f],langue,hard=True)
    for s in(-1,1):
        nt,tl,tr=hd['teeth']
        for i in range(nt-1):
            t=.29+.67*(i+.5)/(nt-1);x=s*JW(t)*(.80 if dehors else .76);j.cap((x,JT(t)-.01*f,X(t)),(x*.98,JT(t)+tl*f*(.45 if i%2 else .70),X(t)+.01*f),tr*f*.8,tr*f*.35,T,hard=True)
    return h,j,X,yt,yb,wu
# --------------------------------------------------------------------------------------------- synapsides et pareiasaure
def voile_dos(b,S,I,z0,z1,haut,cols,n,ep=.013,barres=False,seed=3):
    """voile portee par de longues epines : cols = (membrane, bande, liseré, epine)"""
    m,bd,li,rc=[A(q) for q in cols];top=lambda z:I(z,1)+I(z,3)*.92;zs=np.linspace(z0,z1,n);H=lambda z:haut((z-z0)/(z1-z0))
    def f(P,h):
        z=np.clip(P[:,2]/S,z0,z1);u=(P[:,1]/S-np.interp(z,zs,[top(q) for q in zs]))/np.maximum(np.interp(z,zs,[H(q) for q in zs]),.02);n_=noise3(P/S,.07,seed);u=u+.16*(n_-.5);c=np.repeat(m[None],len(P),0);c[(u>.34)&(u<.50)]=bd;c[(u>.64)&(u<.76)]=bd;c[u>.88]=li;c[u<.12]=bd*.8;return c*np.where(n_>.60,1.08,1.)[:,None]
    f.aux=1;zz=np.linspace(z0,z1,n*2-1);b.poly((0,0,0),(0,0,1),(0,1,0),[(z,top(z)+H(z)*(1. if i%2==0 else .955)) for i,z in enumerate(zz)]+[(z1,top(z1)-.08),(z0,top(z0)-.08)],ep,f)
    for i,z in enumerate(zs):
        y,h=top(z),H(z)
        if h<.05: continue
        b.tube([(0,y-.03,z),(0,y+h*.55,z+(z-(z0+z1)/2)*.05),(0,y+h+.045,z+(z-(z0+z1)/2)*.12)],[ep*2.0,ep*1.6,ep*.9],cols[3],hard=True)
        if barres:
            for k in range(1,5):
                q=k/5.+(.05 if i%2 else -.04)
                if h*q>.05: L=.075*(1.15-q);b.cap((-L,y+h*q,z+(z-(z0+z1)/2)*.07*q),(L,y+h*q,z+(z-(z0+z1)/2)*.07*q),.018,.018,cols[3],hard=True)
def dimetrodon():
    S=1.05;base,belly,dark='#94402c','#ecc99a','#3a1610';st=[(.62,.44,.10,.10,.10),(.44,.47,.17,.15,.17),(.18,.48,.215,.165,.21),(-.12,.49,.225,.165,.22),(-.38,.50,.200,.155,.19),(-.58,.50,.145,.135,.15)]
    pz=pzs(.52,2.35,(.20,.44,.72));cy=lambda u:(.45-.30*min(u*1.3,1)**.8,max(1-u,0)**1.3*.125+.018);cou=[(0,.50,-.50),(0,.53,-.68),(0,.55,-.84)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.150,.130,.115],((.17,.42,-.44),(.40,.36,-.40),(.42,-.46),.085,.062,.060,5,dict(tl=.15)),((.16,.40,.36),(.40,.35,.32),(.42,.26),.095,.066,.062,5,dict(tl=.16)),(pz,cy,.9),pat='bands',seed=501,ps=1.3,etale=True,ongle=CLAW)
    voile_dos(b,S,I,-.58,.56,lambda u:.98*max(math.sin(min(max(u*.94+.05,0),1)*math.pi),0)**.62,('#e0702c','#5a1c16','#ffd25a','#3a1610'),15)
    h,j,*_=gueule(new,S,'dimetro',.60,.57,-.80,'neck',base,belly,dark,'mottle',503,1.,'#ffe14a',crocs=((1,2,6),1.7));return P
def edaphosaure():
    S=1.0;base,belly,dark='#5c8a4c','#e8e6b0','#25442a';st=[(.60,.44,.10,.10,.10),(.42,.47,.20,.16,.19),(.14,.49,.285,.185,.25),(-.14,.49,.290,.185,.25),(-.38,.49,.220,.160,.20),(-.56,.49,.130,.120,.13)]
    pz=pzs(.50,1.95,(.22,.46,.74));cy=lambda u:(.45-.28*min(u*1.3,1)**.8,max(1-u,0)**1.2*.125+.020);cou=[(0,.48,-.48),(0,.49,-.64),(0,.50,-.76)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.120,.092,.080],((.20,.40,-.38),(.42,.34,-.34),(.44,-.40),.085,.062,.062,5,dict(tl=.13)),((.18,.40,.34),(.42,.34,.30),(.44,.24),.095,.066,.064,5,dict(tl=.13)),(pz,cy,.9),pat='spots',seed=511,ps=1.1,etale=True,ongle='#d8cfb2')
    voile_dos(b,S,I,-.62,.60,lambda u:.92*max(math.sin(min(max(u*.90+.08,0),1)*math.pi),0)**.50,('#2f9f9a','#ffcf4a','#d8553a','#7a5a34'),13,ep=.014,barres=True)
    y,z=.505,-.74;h=new('head',(0,y,z),'neck');h.k=.015*S;hc=hide(base,belly,dark,S*.5,'mottle',513,.8,lo=-.4);h.loft([(z+.03,y,.060,.060,.055),(z-.05,y+.008,.080,.068,.055),(z-.13,y,.070,.055,.042),(z-.20,y-.012,.050,.038,.030),(z-.235,y-.018,.032,.022,.020)],hc,p=2.6)
    eyes(h,.078,y+.024,z-.08,.013,'#ffb52e',dark);nez(h,.020,y+.004,z-.225,.010)
    j=new('jaw',(0,y-.035,z-.01),'head');j.loft([(z-.0,y-.055,.060,.020,.022),(z-.12,y-.058,.060,.018,.024),(z-.215,y-.052,.036,.013,.016)],belly);j.loft([(z-.06,y-.042,.03,.008,.008),(z-.18,y-.043,.022,.008,.008)],GUM,mode='paint')
    dents(h,[(.052-.004*i,y-.034,z-.13-.022*i) for i in range(4)],.016,.008);return P
def scutosaure():
    S=1.35;base,belly,dark='#75654e','#c9b998','#382d22';os_='#a8987a';st=[(.62,.62,.13,.13,.13),(.44,.66,.27,.21,.23),(.16,.68,.355,.255,.30),(-.14,.68,.365,.26,.31),(-.42,.67,.305,.24,.26),(-.60,.64,.21,.18,.19)]
    pz=pzs(.54,1.22,(.25,.50,.76));cy=lambda u:(.62-.20*u,max(1-u,0)**1.05*.135+.030);cou=[(0,.64,-.52),(0,.63,-.70),(0,.61,-.84)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.215,.185,.160],((.26,.52,-.42),(.37,.32,-.40),(.33,-.44),.140,.105,.095,4,dict(foot_l=1.1)),((.26,.54,.36),(.36,.31,.27),(.32,.36),.155,.110,.098,4,dict(foot_l=1.1)),(pz,cy,1.05),pat='mottle',seed=521,ps=1.1,ongle='#d9cbaa',p=2.5)
    rg=np.random.RandomState(7);co,co2=tone(os_,S,.12,5),tone(mix(os_,dark,.45),S,.12,6)
    for i in range(130):
        z,a=rg.uniform(-.56,.56),rg.uniform(-1.45,1.45);r=rg.uniform(.022,.046)*(1.15-abs(a)*.25);q=peau(st,z,a,2.5,.992);b.ell(q,(r,r*.72,r),co if i%3 else co2,hard=True)
        if i%4==0: b.cap(q,q+[math.sin(a)*.045,math.cos(a)*.045,.02],r*.55,.008,os_,hard=True)
    for i in range(14): z,a=-.60-.016*i,(i*.9)%2.4-1.2;q=np.array([math.sin(a)*.19,.63+math.cos(a)*.18,z]);N[0].ell(q,(.030,.026,.030),co,hard=True)
    y,z=.60,-.82;h=new('head',(0,y,z),'neck');h.k=.02*S;hc=hide(mix(base,'#a08a68',.35),belly,dark,S*.6,'mottle',523,.9,lo=-.55)
    h.loft([(z+.05,y,.13,.12,.11),(z-.04,y+.02,.205,.150,.13),(z-.16,y+.01,.190,.135,.11),(z-.28,y-.02,.140,.105,.085),(z-.36,y-.035,.095,.075,.065)],hc,p=2.8)
    for s in(-1,1):       # collerettes des joues et cornes du crane
        h.poly((s*.165,y-.02,z-.02),(0,-.25,1),(s*.75,-.75,.05),[(-.14,-.04),(-.17,.09),(-.10,.17),(-.02,.13),(.04,.19),(.12,.12),(.13,-.04)],.026,tone(mix(base,os_,.55),S,.12,7),th2=.018)
        for q in((-.12,.12,.0),(-.03,.17,.03),(.07,.15,.02)): h.cap((s*(.175+q[1]*.70),y-.03-q[1]*.68,z-.02+q[0]),(s*(.175+q[1]*.70+.055),y-.03-q[1]*.68-.045,z+q[0]+.0),.026,.009,os_,hard=True)
        for q in((.12,.145,-.02,.075),(.075,.155,-.13,.055)): h.cap((s*q[0],y+q[1]-.03,z+q[2]),(s*(q[0]+.03),y+q[1]+q[3]-.02,z+q[2]+.03),.034,.010,os_,hard=True)
        h.cap((s*.040,y+.045,z-.32),(s*.052,y+.105,z-.345),.030,.010,os_,hard=True);h.ell((s*.12,y+.05,z-.24),(.035,.030,.040),co,hard=True)
    h.cap((0,y+.11,z-.20),(0,y+.17,z-.19),.036,.012,os_,hard=True);eyes(h,.188,y+.045,z-.15,.018,'#ffb02e',dark);nez(h,.040,y-.010,z-.362,.016)
    j=new('jaw',(0,y-.085,z-.02),'head');j.loft([(z-.0,y-.120,.145,.035,.045),(z-.16,y-.120,.140,.030,.045),(z-.32,y-.105,.090,.024,.032)],mix(belly,base,.35),p=2.6);j.loft([(z-.08,y-.092,.07,.012,.012),(z-.28,y-.085,.05,.012,.012)],GUM,mode='paint')
    for s in(-1,1): j.cap((s*.085,y-.14,z-.10),(s*.10,y-.205,z-.09),.032,.010,os_,hard=True);j.cap((s*.055,y-.13,z-.23),(s*.062,y-.180,z-.225),.026,.009,os_,hard=True)
    return P
def lystrosaure():
    S=.62;base,belly,dark='#b08a70','#f0dcc6','#5b3f35';st=[(.56,.50,.13,.14,.14),(.38,.54,.265,.225,.23),(.10,.55,.330,.255,.28),(-.18,.55,.330,.250,.28),(-.42,.55,.260,.220,.23),(-.56,.55,.17,.17,.17)]
    pz=pzs(.48,.86,(.28,.54,.78));cy=lambda u:(.55-.16*u,max(1-u,0)**.9*.095+.026);cou=[(0,.55,-.46),(0,.57,-.62),(0,.58,-.74)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.205,.185,.165],((.22,.42,-.38),(.34,.26,-.34),(.31,-.38),.120,.088,.080,5,dict(foot_l=1.05)),((.21,.42,.30),(.32,.25,.22),(.29,.30),.125,.090,.082,5,dict(foot_l=1.05)),(pz,cy,1.05),pat='back',seed=531,ps=1.1,ongle='#3a2c26',p=2.4)
    rg=np.random.RandomState(9)
    for i in range(60): z,a=rg.uniform(-.50,.46),rg.uniform(-.75,.75);q=peau(st,z,a,2.4,.99);b.cap(q,q+[a*.02,.022,.055],.016,.007,dark if i%3 else mix(dark,base,.5),hard=True)       # poil rase
    y,z=.58,-.70;h=new('head',(0,y,z),'neck');h.k=.03*S;hc=hide(base,belly,dark,S*.7,'back',533,.9,lo=-.6)
    h.loft([(z+.05,y,.14,.13,.12),(z-.05,y+.03,.205,.175,.14),(z-.17,y+.03,.190,.170,.13),(z-.28,y-.02,.145,.145,.12),(z-.36,y-.07,.105,.115,.11)],hc,p=2.7)
    bc=tone('#57483a',S,.12,4);h.loft([(z-.26,y-.075,.150,.120,.085),(z-.35,y-.105,.115,.105,.085),(z-.40,y-.135,.080,.080,.065),(z-.425,y-.165,.050,.045,.045)],bc,p=2.6,hard=True)
    for s in(-1,1): pic(h,[(s*.120,y-.10,z-.27),(s*.140,y-.24,z-.30),(s*.135,y-.36,z-.27)],.044,'#f7efd8','#d8c194',S);h.ell((s*.125,y-.10,z-.27),(.050,.060,.050),mix(base,dark,.3),hard=True)
    eyes(h,.188,y+.085,z-.17,.024,'#ff9a2e',dark);nez(h,.055,y-.02,z-.375,.018)
    j=new('jaw',(0,y-.12,z-.02),'head');j.loft([(z+.0,y-.150,.130,.040,.045),(z-.16,y-.170,.120,.038,.050),(z-.30,y-.185,.075,.034,.038),(z-.37,y-.190,.045,.026,.028)],mix(belly,base,.25),p=2.5);j.loft([(z-.08,y-.125,.06,.012,.012),(z-.27,y-.145,.04,.012,.012)],GUM,mode='paint');j.cap((0,y-.185,z-.33),(0,y-.165,z-.395),.045,.022,'#57483a',hard=True)
    return P
def moschops():
    S=1.45;base,belly,dark='#4a6470','#c3cfca','#1f2f38';dome='#96523c';st=[(.58,.52,.12,.12,.12),(.42,.56,.245,.19,.20),(.14,.62,.330,.245,.285),(-.14,.69,.355,.265,.325),(-.40,.75,.315,.255,.295),(-.58,.77,.225,.21,.22)]
    pz=pzs(.50,1.12,(.26,.52,.77));cy=lambda u:(.53-.22*u,max(1-u,0)*.125+.022);cou=[(0,.79,-.50),(0,.84,-.68),(0,.86,-.80)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.225,.195,.170],((.26,.62,-.42),(.36,.34,-.40),(.31,-.44),.135,.098,.088,4,dict(foot_l=1.1)),((.22,.46,.34),(.31,.27,.26),(.28,.34),.140,.100,.088,4,dict(foot_l=1.1)),(pz,cy,1.),pat='mottle',seed=541,ps=1.4,ongle='#cfc3a4',mark=lambda Q_,h:(h>.52+.10*np.sin(Q_[:,2]*40)),markc=dark)
    y,z=.87,-.78;h=new('head',(0,y,z),'neck');h.k=.03*S;hc=hide(base,belly,dark,S*.7,'mottle',543,1.,lo=-.5)
    h.loft([(z+.05,y,.13,.13,.12),(z-.05,y+.02,.185,.175,.14),(z-.16,y+.00,.170,.150,.12),(z-.28,y-.05,.120,.100,.085),(z-.37,y-.075,.085,.065,.060)],hc,p=2.5)
    h.ell((0,y+.115,z-.06),(.160,.120,.175),hc)
    dm,dm2=A(dome),mix(dome,'#3a1c14',.45)
    def dc(P,hh): n_=noise3(P/S,.035,5);return np.where((n_>.60)[:,None],dm2,np.where((n_<.34)[:,None],mix(dome,'#f0c890',.35),dm))
    dc.aux=1;C0=np.array([0,y+.20,z-.085])*S;h.fn(C0-.26*S,C0+.26*S,lambda G:(np.linalg.norm((G-C0)/np.array([.150,.125,.165]),axis=-1)-S+.22*S*(noise3(G/S,.05,8)-.5),G[...,1]),dc,0,False,'paint')
    for i in range(9): a=(i-4)*.40;h.ell((math.sin(a)*.142,y+.105,z-.06-math.cos(a)*.150),(.036,.030,.036),tone(mix(dome,base,.45),S,.10,i),hard=True)       # bourrelet osseux
    eyes(h,.168,y+.030,z-.17,.018,'#ffe04a',dark);nez(h,.036,y-.035,z-.368,.015)
    j=new('jaw',(0,y-.09,z-.02),'head');j.loft([(z-.0,y-.125,.130,.038,.045),(z-.16,y-.135,.115,.034,.045),(z-.33,y-.130,.072,.026,.032)],mix(belly,base,.3),p=2.5);j.loft([(z-.08,y-.098,.06,.012,.012),(z-.29,y-.110,.04,.012,.012)],GUM,mode='paint');dents(h,[(.066-.012*i,y-.115,z-.30-.022*i) for i in range(4)],.030,.013)
    return P
# --------------------------------------------------------------------------------------------- crocodiliens et varan
def ecussons(b,S,I,z0,z1,n,rangs,c1,c2,horn,h=.030,x0=.20,larg=.105,seed=1,p=2.4):
    """rangees d'ecussons carenes sur le dos ; rangs = nombre de colonnes"""
    for i,z in enumerate(np.linspace(z0,z1,n)):
        for k in range(rangs):
            u=(k-(rangs-1)/2)/((rangs-1)/2);x=u*I(z,2)*x0*2;y=I(z,1)+I(z,3)*max(1-abs(u*x0*2)**p,0)**(1/p);w=I(z,2)*x0*2/(rangs-1)*.74;L=(z1-z0)/n*.36
            b.box((x,y+.002,z),(w,.018,L),c1 if (i+k)%2 else c2);b.cap((x,y+.012,z-L*.6),(x,y+h*(1.3-.5*abs(u)),z+L*.8),.018,.011,horn,hard=True)
def crete(Ts,pz,cy,c1,h0=.075,double=.45):
    """crete de queue de crocodile : deux rangees qui se rejoignent"""
    L=pz[-1]-pz[0];z=pz[0]+.03;i=0
    while z<pz[-1]-.05:
        k=min(max(int(np.searchsorted(pz,z))-1,0),len(Ts)-1);u=(z-pz[0])/L;y,r=cy(u);a=h0*(1-.45*u)
        for s in((-1,1) if u<double else (0,)): x=s*r*.45*(1-u/double) if u<double else 0;Ts[k].poly((x,y+r*.86,z),(0,0,1),(s*.12,1,0),[(-.045,-.03),(.0,a*.75),(.055,a),(.045,-.03)],.014,c1,th2=.009)
        z+=.105-.02*u;i+=1
def croco(S,base,belly,dark,kind,f,longq=3.1,long=1.,larg=1.,pat='mottle',seed=1,ps=1.6,eye='#ffd23a',os_='#6f6a4a',carene='#8d875f',rangs=4,hc_=.045,x0=.30,qh=1.,bosses=0,mark=None,markc=None,legr=1.):
    W=larg;Z=long;st=[(.98*Z,.42,.15*W,.15,.15),(.80*Z,.43,.24*W,.20,.20),(.45*Z,.44,.345*W,.235,.26),(0,.45,.385*W,.245,.285),(-.45*Z,.45,.350*W,.235,.26),(-.80*Z,.45,.255*W,.205,.21),(-1.0*Z,.45,.185*W,.17,.17)]
    pz=pzs(.90*Z,.90*Z+longq,(.24,.49,.75));cy=lambda u:(.43-.17*min(u*1.6,1)**.8+.02*u,max(1-u,0)**.85*.165+.024);cou=[(0,.45,-.90*Z),(0,.455,-1.08*Z),(0,.46,-1.24*Z)];q=legr
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.215*W,.195*W,.180*W],((.24*W,.38,-.70*Z),(.50*W,.33,-.66*Z),(.52*W,-.74*Z),.095*q,.070*q,.066*q,5,dict(tl=.15)),((.22*W,.37,.66*Z),(.50*W,.33,.58*Z),(.52*W,.62*Z),.120*q,.080*q,.070*q,4,dict(tl=.18)),(pz,cy,.74/ qh**.3),pat=pat,seed=seed,ps=ps,etale=True,ongle='#2a2620',p=2.5,sxn=1.08,lo=-.30,mark=mark,markc=markc)
    c1,c2=tone(os_,S,.12,seed),tone(mix(os_,dark,.4),S,.12,seed+1);ecussons(b,S,I,-.90*Z,.88*Z,int(13.5*Z),rangs,c1,c2,carene,h=hc_,x0=x0)
    for i in range(3):
        for x in(-.075,.075): N[0].ell((x*W,.45+.178,-.96*Z-.075*i),(.050,.034,.036),c1,hard=True).cap((x*W,.45+.20,-.97*Z-.075*i),(x*W,.45+.235,-.93*Z-.075*i),.018,.009,carene,hard=True)
    crete(Ts,pz,cy,tone(mix(os_,dark,.55),S,.10,3),.105*qh)
    h,j,X,yt,yb,wu=gueule(new,S,kind,f,.465,-1.20*Z,'neck',base,belly,dark,'mottle',seed+5,1.2,eye,sourcil=False,dehors=True)
    rg=np.random.RandomState(seed)
    for i in range(int(26+bosses)): t=rg.uniform(.02,.80);x=rg.uniform(-.75,.75);h.ell((x*wu(t),yt(t)-abs(x)**2.6*.030*f/.8-.004,X(t)),(.020*f,.013*f,.022*f),c2 if i%2 else c1,hard=True)
    return P,h,X,yt,wu
def sarcosuchus():
    P,h,X,yt,wu=croco(1.30,'#6f7a40','#e6dca6','#2f3a1c','sarco',1.72,longq=3.3,long=1.05,pat='bands',seed=601,ps=1.9,eye='#ffd23a',os_='#5c6236',carene='#83824c',rangs=5,hc_=.050);f=1.72
    h.ell((0,yt(.95)-.005,X(.945)),(.060*f,.032*f,.048*f),mix('#6f7a40','#2f3a1c',.35));return P
def deinosuchus():
    P,h,X,yt,wu=croco(1.55,'#39433e','#b5b092','#141a18','deino',1.22,longq=2.7,long=.98,larg=1.16,pat='mottle',seed=611,ps=2.2,eye='#ff7a1f',os_='#4c5046',carene='#6f6b54',rangs=4,hc_=.10,qh=1.25,bosses=22,legr=1.15,mark=lambda Q_,h:(noise3(Q_,.16,9)>.66)&(h>.0),markc='#5d6b34');return P
def postosuchus():
    S=1.65;base,belly,dark='#c4742c','#f3dfb2','#2a1a14';st=[(.56,.80,.075,.11,.12),(.40,.82,.135,.155,.16),(.16,.80,.170,.185,.215),(-.12,.77,.180,.185,.235),(-.38,.75,.165,.175,.21),(-.56,.75,.120,.145,.155)]
    pz=pzs(.46,2.15,(.20,.44,.72));cy=lambda u:(.80-.34*min(u*1.4,1)**.85+.05*u,max(1-u,0)**1.25*.135+.015);cou=[(0,.77,-.48),(0,.87,-.68),(0,.97,-.86)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.150,.128,.112],((.135,.64,-.40),(.160,.36,-.34),(.145,-.40),.085,.055,.052,5,dict(foot_l=1.25)),((.130,.76,.24),(.155,.42,.12),(.145,.22),.125,.072,.060,5,dict(foot_l=1.4)),(pz,cy,.84),pat='stripes',seed=621,ps=1.2,ongle=CLAW)
    H=hote(b,N,Ts,I,pz,cy);c1=tone('#4a3626',S,.12,4)
    for z in np.arange(-.54,1.80,.072):
        q,y=H(z);u=max((z-.46)/1.69,0);x=.045*(1-u)+.004
        for s in(-1,1): q.poly((s*x,y-.012,z),(0,0,1),(s*.35,1,0),[(-.030,-.02),(-.012,.040*(1.1-u*.6)),(.034,.060*(1.1-u*.6)),(.036,-.02)],.013,c1)
    for i in range(6): t=i/6.;q=np.array(cou[0])*(1-t)+np.array(cou[2])*t;r=.150-.04*t;[N[0].poly(q+[s*.045,r*.84,0],(0,-.4,1),(s*.35,1,0),[(-.030,-.02),(-.012,.045),(.034,.062),(.036,-.02)],.013,c1) for s in(-1,1)]
    h,j,X,yt,yb,wu=gueule(new,S,'posto',.60,.985,-.82,'neck',base,belly,dark,'stripes',623,1.,'#fff04a',hbase='#a8402a',crocs=((1,3),1.35));f=.60
    for s in(-1,1):
        for t in(.34,.42,.50,.58): h.ell((s*wu(t)*.55,yt(t)-.004,X(t)),(.022*f,.028*f,.036*f),'#4a1f16',hard=True)
    return P
def megalania():
    S=1.0;base,belly,dark='#6d5c3c','#d8c795','#2b2418';st=[(.86,.42,.12,.12,.12),(.66,.45,.20,.165,.18),(.30,.46,.265,.185,.235),(-.10,.47,.285,.190,.255),(-.48,.48,.255,.185,.22),(-.74,.49,.175,.160,.165)]
    pz=pzs(.78,3.35,(.21,.46,.73));cy=lambda u:(.43-.30*min(u*1.5,1)**.85,max(1-u,0)**1.05*.135+.016);cou=[(0,.49,-.66),(0,.56,-.92),(0,.64,-1.16),(0,.68,-1.30)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.165,.140,.118,.110],((.19,.42,-.54),(.44,.37,-.52),(.47,-.60),.090,.066,.060,5,dict(tl=.18)),((.18,.41,.52),(.44,.36,.46),(.47,.46),.105,.070,.062,5,dict(tl=.20)),(pz,cy,.82),pat='mottle',seed=631,ps=1.4,etale=True,ongle=CLAW,mark=lambda Q_,h:(np.sin(Q_[:,2]*17)>.35)&(noise3(Q_,.075,11)>.52)&(h>-.12)&(h<.95),markc='#e9c24c')
    H=hote(b,N,Ts,I,pz,cy)
    for z in np.arange(-.70,2.9,.070): q,y=H(z);u=max((z-.78)/2.57,0);q.cap((0,y-.015,z),(0,y+.036*(1.1-u*.7),z+.034),.016,.006,'#c9a23e' if int(z*14)%2 else dark,hard=True)
    for i in range(7): t=i/6.*2.9;k=min(int(t),2);q=np.array(cou[k])*(1-t+k)+np.array(cou[k+1])*(t-k);r=np.interp(t,range(4),[.165,.140,.118,.110]);N[0].cap(q+[0,r*.85,0],q+[0,r+.036,.03],.016,.006,'#c9a23e' if i%2 else dark,hard=True)
    for s in(-1,1): N[0].ell((s*.070,.50,-.92),(.070,.085,.17),c)       # fanon
    gueule(new,S,'varan',.60,.69,-1.27,'neck',base,belly,dark,'mottle',633,1.,'#ffb52e',langue='#d8455f',crocs=((1,5),1.3));return P
def inostrancevia():
    S=1.25;base,belly,dark='#57495a','#d8c6b4','#1f1822';st=[(.56,.62,.085,.11,.12),(.40,.65,.155,.165,.17),(.14,.66,.195,.185,.23),(-.14,.69,.215,.195,.25),(-.40,.71,.205,.195,.225),(-.58,.71,.145,.155,.165)]
    pz=pzs(.48,1.62,(.22,.48,.75));cy=lambda u:(.61-.26*min(u*1.3,1)**.9,max(1-u,0)**1.1*.125+.016);cou=[(0,.72,-.50),(0,.80,-.70),(0,.86,-.88)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.175,.150,.130],((.165,.58,-.42),(.245,.34,-.36),(.215,-.42),.105,.070,.064,5,dict(foot_l=1.25)),((.150,.58,.30),(.215,.33,.18),(.190,.28),.125,.078,.064,5,dict(foot_l=1.3)),(pz,cy,.88),pat='stripes',seed=641,ps=.9,ongle=CLAW,mark=lambda Q_,h:(h>.60),markc='#8c3a34')
    rg=np.random.RandomState(5)
    for i in range(34): z=-.86+.040*i;q=np.array([rg.uniform(-.025,.025),0,z]);q[1]=(I(z,1)+I(z,3)*.96) if z>-.52 else np.interp(-z,[.50,.70,.88],[.72,.80,.86])+np.interp(-z,[.50,.70,.88],[.175,.150,.130])*.90;(b if z>-.52 else N[0]).cap(q-[0,.02,0],q+[0,.060,.055],.018,.006,dark if i%2 else '#8c3a34',hard=True)      # criniere rase
    h,j,X,yt,yb,wu=gueule(new,S,'gorgo',.62,.875,-.84,'neck',base,belly,dark,'mottle',643,1.,'#ff5a1f');f=.62
    for s in(-1,1): pic(h,[(s*wu(.70)*.93,yb(.70)+.05*f,X(.70)),(s*wu(.70)*.99,yb(.70)-.14*f,X(.715)),(s*wu(.70)*.94,yb(.70)-.33*f,X(.67))],.040*f,'#fbf4e0','#d9c79c',S);h.ell((s*wu(.70)*.82,yb(.70)+.065*f,X(.70)),(.050*f,.055*f,.075*f),mix(base,dark,.4),hard=True)      # sabres
    return P
def kaprosuchus():
    S=1.35;base,belly,dark='#8d8a78','#e6dfc8','#2d2c2a';st=[(.60,.68,.095,.11,.12),(.42,.70,.185,.165,.18),(.14,.70,.225,.180,.22),(-.16,.70,.230,.180,.225),(-.42,.70,.195,.170,.20),(-.60,.70,.140,.145,.155)]
    pz=pzs(.52,2.15,(.22,.46,.73));cy=lambda u:(.67-.34*min(u*1.4,1)**.85+.03*u,max(1-u,0)**1.0*.130+.018);cou=[(0,.71,-.52),(0,.75,-.70),(0,.79,-.86)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.160,.142,.128],((.165,.60,-.42),(.200,.34,-.36),(.180,-.42),.090,.060,.054,5,dict(foot_l=1.3)),((.155,.62,.28),(.190,.36,.15),(.175,.25),.120,.072,.058,4,dict(foot_l=1.4)),(pz,cy,.80),pat='bands',seed=651,ps=1.,ongle=CLAW,p=2.4)
    c1,c2=tone('#5a5346',S,.12,3),tone('#3c3833',S,.12,4);ecussons(b,S,I,-.50,.50,10,3,c1,c2,'#b8a878',h=.055,x0=.24);crete(Ts,pz,cy,c2,.095)
    h,j,X,yt,yb,wu=gueule(new,S,'kapro',.74,.80,-.80,'neck',base,belly,dark,'mottle',653,1.,'#ffd23a',dehors=True,crocs=((),1));f=.74
    for s in(-1,1):
        for t,L,up in((.42,.150,-1),(.88,.140,-1),(.66,.170,1)):      # defenses de sanglier : deux paires en haut, une en bas
            y=yb(t)+.03*f;x=s*wu(t)*1.02;q=h if up<0 else j;pic(q,[(x*.88,y-(.0 if up<0 else .05*f),X(t)),(x*1.10,y+up*L*.55*f,X(t+.01)),(x*1.08,y+up*L*1.15*f,X(t-.03))],.030*f,'#fbf4e0','#cdb98a',S)
        h.ell((s*wu(.70)*.45,yt(.72),X(.74)),(.030*f,.030*f,.05*f),c1,hard=True)
    h.ell((0,yt(.84)+.002,X(.85)),(.045*f,.045*f,.065*f),c1,hard=True);return P
def estemmenosuchus():
    S=1.60;base,belly,dark='#96615a','#e6cdb4','#43262a';os_='#e3d3ae';st=[(.60,.60,.13,.13,.13),(.44,.64,.265,.205,.22),(.14,.66,.340,.250,.29),(-.16,.68,.350,.260,.31),(-.42,.70,.300,.245,.27),(-.60,.70,.210,.19,.20)]
    pz=pzs(.52,1.24,(.26,.52,.77));cy=lambda u:(.61-.22*u,max(1-u,0)*.130+.026);cou=[(0,.70,-.52),(0,.72,-.70),(0,.73,-.82)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.215,.190,.172],((.26,.56,-.42),(.375,.33,-.39),(.33,-.44),.135,.098,.088,4,dict(foot_l=1.1)),((.24,.54,.34),(.335,.31,.25),(.30,.34),.145,.100,.088,4,dict(foot_l=1.1)),(pz,cy,1.),pat='spots',seed=661,ps=1.4,ongle='#d9cbaa',p=2.4)
    y,z=.73,-.80;h=new('head',(0,y,z),'neck');h.k=.03*S;hc=hide(base,belly,dark,S*.7,'mottle',663,1.,lo=-.55)
    h.loft([(z+.05,y,.14,.13,.13),(z-.05,y+.02,.200,.165,.15),(z-.18,y+.00,.185,.140,.125),(z-.32,y-.03,.150,.115,.100),(z-.44,y-.045,.130,.095,.080),(z-.51,y-.055,.085,.065,.060)],hc,p=2.6)
    for s in(-1,1):       # bois osseux du front, cornes des joues
        h.tube([(s*.120,y+.10,z-.07),(s*.185,y+.27,z-.04),(s*.235,y+.40,z-.06)],[.060,.050,.046],corne(mix(base,os_,.55),os_,S,(0,y+.1,z),(0,y+.38,z)),hard=True)
        for d in((.030,.12,-.07),(.125,.06,.01),(-.045,.10,.05)): h.cap((s*.235,y+.39,z-.06),(s*(.235+d[0]),y+.39+d[1],z-.06+d[2]),.040,.017,os_,hard=True)
        h.tube([(s*.165,y-.05,z-.06),(s*.285,y-.09,z-.05),(s*.355,y-.05,z-.08)],[.070,.056,.026],corne(mix(base,os_,.4),os_,S,(s*.16,y,z),(s*.35,y,z)),hard=True)
        h.cap((s*.060,y+.09,z-.30),(s*.085,y+.165,z-.31),.038,.020,mix(base,os_,.6),hard=True);pic(h,[(s*.100,y-.10,z-.43),(s*.112,y-.20,z-.455),(s*.105,y-.29,z-.43)],.030,'#f7efd8','#d8c194',S)
    h.ell((0,y+.075,z-.40),(.060,.050,.080),mix(base,os_,.45),hard=True);eyes(h,.186,y+.055,z-.17,.018,'#ffd23a',dark);nez(h,.048,y-.025,z-.505,.016)
    j=new('jaw',(0,y-.10,z-.02),'head');j.loft([(z-.0,y-.140,.145,.040,.050),(z-.18,y-.150,.135,.036,.050),(z-.38,y-.140,.105,.030,.040),(z-.47,y-.130,.070,.024,.028)],mix(belly,base,.35),p=2.6);j.loft([(z-.08,y-.112,.07,.012,.012),(z-.42,y-.118,.05,.012,.012)],GUM,mode='paint');dents(h,[(.110-.004*i,y-.118,z-.24-.034*i) for i in range(5)],.030,.012);return P
def meiolania():
    S=1.15;base,belly,dark='#8a8f52','#e3dbab','#3b4024';cara,cara2,joint='#6e4a2c','#a87a42','#2a1b12';st=[(.50,.40,.14,.12,.12),(.34,.42,.33,.20,.20),(.0,.43,.42,.25,.24),(-.32,.43,.34,.21,.21),(-.50,.42,.17,.14,.14)]
    pz=pzs(.44,1.40,(.24,.50,.76));cy=lambda u:(.38-.14*u,max(1-u,0)**.8*.095+.040);cou=[(0,.42,-.42),(0,.46,-.62),(0,.50,-.76)]
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,[.150,.125,.110],((.30,.34,-.34),(.40,.22,-.34),(.38,-.40),.120,.095,.088,4,dict(foot_l=1.)),((.29,.34,.32),(.39,.22,.26),(.37,.30),.125,.098,.090,4,dict(foot_l=1.)),(pz,cy,1.),pat='mottle',seed=671,ps=.8,ongle='#d9cbaa',p=2.4,muscles=False)
    # carapace : dome a ecailles, bord releve en pointes
    G0=[(x,z) for z in(-.42,-.21,0,.21,.42) for x in(0,)]+[(s*.28,z) for s in(-1,1) for z in(-.31,-.10,.11,.32)]+[(s*.47,z) for s in(-1,1) for z in(-.42,-.25,-.08,.09,.26,.43)];G0=np.array(G0)
    def cc(P,hh):
        q=P[:,[0,2]]/S;d=np.sqrt(((q[:,None]-G0[None])**2*np.array([1.,1.1])).sum(-1));d.sort(1);e=d[:,1]-d[:,0];n_=noise3(P/S,.05,4);o=np.where((d[:,0]<.055)[:,None],A('#d3a65c'),np.where((d[:,0]<.10+.03*n_)[:,None],A(cara2),A(cara)));o=o*np.where(n_>.6,1.1,np.where(n_<.36,.9,1.))[:,None];o[e<.026]=A(joint);return o
    C0,R0=np.array([0,.43,.01])*S,np.array([.500,.430,.585])*S;cc.aux=1;b.fn((-.52*S,.33*S,-.60*S),(.52*S,.88*S,.62*S),lambda G:(np.maximum((np.linalg.norm((G-C0)/R0,axis=-1)-1)*.4*S,.355*S-G[...,1]),G[...,1]),cc,hard=True)
    for a in np.linspace(0,2*math.pi,26,endpoint=False):
        q=np.array([math.sin(a)*.485,.400,.01+math.cos(a)*.565]);b.cap(q*[.97,1,.97],q*[1.12,1,1.11]+[0,.030,0],.050,.018,tone(mix(cara2,joint,.35),S,.1,3),hard=True)
    for x,z in G0[:13]:
        y=.43+.430*math.sqrt(max(1-(x/.5)**2-((z-.01)/.585)**2,0));b.cap((x,y-.03,z),(x*1.05,y+.035,z+.02),.050,.018,'#d3a65c',hard=True)
    y,z=.51,-.74;h=new('head',(0,y,z),'neck');h.k=.02*S;hc=hide(base,belly,dark,S*.6,'mottle',673,.8,lo=-.5)
    h.loft([(z+.04,y,.100,.095,.090),(z-.05,y+.01,.155,.120,.105),(z-.17,y-.0,.140,.110,.090),(z-.27,y-.03,.095,.080,.065)],hc,p=2.6);h.tube([(0,y-.0,z-.24),(0,y-.03,z-.32),(0,y-.095,z-.335)],[.075,.058,.015],tone('#4a4036',S,.12),hard=True)
    for s in(-1,1): pic(h,[(s*.120,y+.055,z-.02),(s*.230,y+.115,z+.02),(s*.320,y+.135,z+.12)],.066,'#efe2bd','#6d553a',S);h.cap((s*.115,y-.01,z+.0),(s*.195,y-.0,z+.08),.048,.014,'#e3d3ae',hard=True);h.cap((s*.075,y+.09,z-.10),(s*.095,y+.150,z-.085),.034,.012,'#e3d3ae',hard=True)
    eyes(h,.148,y+.025,z-.14,.017,'#ff9a2e',dark);nez(h,.026,y-.0,z-.312,.012)
    j=new('jaw',(0,y-.065,z-.02),'head');j.loft([(z-.0,y-.095,.105,.028,.035),(z-.16,y-.100,.100,.026,.035),(z-.28,y-.100,.055,.020,.025)],mix(belly,base,.25),p=2.5);j.loft([(z-.08,y-.074,.05,.010,.010),(z-.25,y-.082,.03,.010,.010)],GUM,mode='paint')
    for i,t in enumerate(Ts):       # anneaux de pointes, massue
        for k in(.35,.85):
            zz=pz[i]+(pz[i+1]-pz[i])*k;u=(zz-pz[0])/(pz[-1]-pz[0]);yy,r=cy(u);t.ell((0,yy,zz),(r*1.12,r*1.12,.030),tone(cara,S,.1,4),hard=True)
            for a in(-1.35,-.55,.55,1.35): t.cap((math.sin(a)*r,yy+math.cos(a)*r,zz),(math.sin(a)*(r+.085),yy+math.cos(a)*(r+.085),zz+.035),.032,.009,'#efe2bd',hard=True)
    yy=cy(1)[0];Ts[3].ell((0,yy,1.42),(.095,.080,.105),tone(cara,S,.12,5),hard=True)
    for a in(-1.9,-1.1,-.35,.35,1.1,1.9): Ts[3].cap((math.sin(a)*.06,yy+math.cos(a)*.05,1.43),(math.sin(a)*.175,yy+math.cos(a)*.155,1.47),.040,.010,'#efe2bd',hard=True)
    return P
def shunosaure():
    S=2.5;base,belly,dark='#c2b67c','#f3ecd0','#6d4a50';st=[(.54,.80,.09,.11,.11),(.40,.82,.17,.18,.18),(.18,.82,.225,.205,.24),(-.08,.81,.235,.20,.255),(-.32,.80,.200,.19,.23),(-.48,.81,.145,.155,.17),(-.60,.83,.10,.11,.12)]
    cou=[(0,.82,-.48),(0,.94,-.70),(0,1.10,-.88),(0,1.26,-1.02),(0,1.36,-1.16)];rc=[.140,.106,.088,.076,.066];pz=pzs(.44,1.85,(.20,.44,.72));cy=lambda u:(.82-.32*min(u*1.6,1)**.85+.16*max(u-.5,0),max(1-u,0)**1.4*.155+.026)
    P,new,b,N,Ts,c,lg,I=corps(S,base,belly,dark,st,cou,rc,_J(.155,.74,-.34,.105,.070,.062,kz=.02),_J(.145,.78,.26,.125,.076,.064,kz=-.05),(pz,cy,.90),pat='bands',seed=681,ps=.9,cut=2,ongle='#e6dcc0')
    echine(hote(b,N,Ts,I,pz,cy),np.arange(-.50,1.6,.065),.036,.017,dark)
    yy=cy(1)[0];t=Ts[3];cq=tone('#7a5a6a',S,.12,4);t.ell((0,yy,1.88),(.090,.080,.150),cq,hard=True);t.ell((0,yy+.01,1.80),(.075,.070,.10),cq,hard=True)      # massue a pointes
    for s in(-1,1):
        for zz,L in((1.80,.15),(1.92,.13)): pic(t,[(s*.03,yy+.04,zz),(s*.09,yy+.04+L*.6,zz+.01),(s*.12,yy+.04+L*1.15,zz+.04)],.040,'#f3e8cc','#4a2f3a',S);pic(t,[(s*.05,yy,zz),(s*(.05+L*.7),yy+.01,zz+.01),(s*(.05+L*1.2),yy+.02,zz+.05)],.038,'#f3e8cc','#4a2f3a',S)
    tete_sauro(N[1],new,S,1.37,-1.145,1.42,'boite',base,belly,dark,'#c77dff',681,'neck2');return P
Q['nasutoceratops']=(ceratops(1.90,'#8b8f95','#ece9df','#3b3f47',dict(w=.38,h=.33,b0=.09,lean=.40,p=2.3,col=motif('yeux','#7a7f87','#2c3038','#d8433a','#f6e3b0')),seed=171,pat='spots',ps=1.2,deep=1.28,hw=1.04,f=1.03,
    nose=[],brow=[[(.11,.11,.15),(.25,.17,.24),(.35,.17,.42),(.33,.22,.62),(.24,.30,.74)]],browr=.070,scal=12,scall=.045,eye='#ffe04a',horn='#efe4cb',tip='#1d1712',bulk=1.05,scars=2),.0440)
Q['shunosaure']=(shunosaure(),.0530)
Q['inostrancevia']=(inostrancevia(),.0265)
Q['kaprosuchus']=(kaprosuchus(),.0285)
Q['estemmenosuchus']=(estemmenosuchus(),.0385)
Q['meiolania']=(meiolania(),.0270)
Q['dimetrodon']=(dimetrodon(),.0250)
Q['edaphosaure']=(edaphosaure(),.0235)
Q['scutosaure']=(scutosaure(),.0330)
Q['lystrosaure']=(lystrosaure(),.0165)
Q['moschops']=(moschops(),.0350)
Q['sarcosuchus']=(sarcosuchus(),.0480)
Q['deinosuchus']=(deinosuchus(),.0540)
Q['postosuchus']=(postosuchus(),.0330)
Q['megalania']=(megalania(),.0300)
# tete et machoire en voxels plus fins que le corps (lu par export_creatures.py et sheet.py)
FIN=dict(kentrosaure=.60,tuojiangosaure=.58,huayangosaure=.62,euoplocephale=.75,gastonia=.75,sauropelta=.72,diplodocus=.44,apatosaure=.44,argentinosaure=.42,amargasaure=.46,camarasaure=.52,plateosaure=.52,dimetrodon=.72,edaphosaure=.55,scutosaure=.70,lystrosaure=.80,moschops=.75,sarcosuchus=.72,deinosuchus=.72,postosuchus=.72,megalania=.62,shunosaure=.52,inostrancevia=.72,kaprosuchus=.75,estemmenosuchus=.78,meiolania=.75)
for _i,(_P,_v) in Q.items():
    for _p in _P:
        if _p.name in('head','jaw'): _p.fin=FIN.get(_i,1.)
        if _p.name.startswith('low_'): _p.fn((-9,-3,-30),(9,-.2*_v,30),lambda G,v=_v:(G[...,1]+.2*v,G[...,1]),BLACK,mode='cut')      # semelle plate au niveau du sol
CREA.update({_k:(_p,_v*GROS) for _k,(_p,_v) in Q.items()})
