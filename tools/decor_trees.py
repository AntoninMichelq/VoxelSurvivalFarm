"""22 arbres : une seule forme par arbre, 3 LOD. Feuillage code .5 (clair, multiplie par la teinte du biome)."""
from decor import *
F=['#94a884','#bccda4','#deeac2','#fbffde'] # ombre -> lumiere, teintable
def leaf(c,r,cols=F,seed=0,s=.42):
    """teinte selon la hauteur dans la touffe + taches"""
    A=np.array([rgb(x) for x in cols]);c=np.array(c,float);r=np.array(r if np.ndim(r) else (r,r,r),float)
    def f(P):
        h=((P[:,1]-c[1])/r[1]+1)/2;n=noise3(P,s,seed+3);return A[np.clip(((h*.72+(n-.5)*.75+.12)*len(A)).astype(int),0,len(A)-1)]
    return f
def clump(g,c,r,cols=F,rough=.26,flatb=.65,holes=.24,seed=0,code=.5): return g.ell(c,r,leaf(c,r,cols,seed),code,rough=rough,flatb=flatb,holes=holes)
def bark(a,b,c,s=.16,seed=0): return pal([a,b,b,c],s,seed,(1,3.2,1))
def sph(rs,n,el=(-.2,1)):
    i=np.arange(n)+.5;h=el[0]+(el[1]-el[0])*i/n;p=i*2.39996+rs.random()*6;k=np.sqrt(np.maximum(0,1-h*h));return np.stack([np.cos(p)*k,h,np.sin(p)*k],1)
def bend(a,b,k,rs,n=4,up=0):
    """courbe de a vers b, tordue"""
    a=np.array(a,float);b=np.array(b,float);L=np.linalg.norm(b-a);t=np.linspace(0,1,n+1)[:,None];o=rs.normal(size=3)*k*L;o[1]=o[1]*.3+up*L
    return a+(b-a)*t+o*np.sin(t*math.pi)+rs.normal(size=(n+1,3))*k*.12*L*(t*(1-t)*4)
def roots(g,n,R,r,col,rs,h=.5,L=1.):
    for i in range(n):
        a=i*2*math.pi/n+rs.random()*.7;d=np.array([math.cos(a),0,math.sin(a)]);l=L*(.75+rs.random()*.5)
        g.path([d*R*.45+(0,h,0),d*(R*.9)+(0,h*.42,0),d*(R+l*.45)+(0,r*.55,0),d*(R+l)+(0,-r*.4,0)],r,r*.45,col)
def broad(vs,H,R,tr,barkc,cols=F,seed=1,nb=7,nc=16,cr=1.25,trunk=.42,lean=.05,flat=.72,holes=.24,rough=.26,code=.5,rootn=6,core=True,hang=0,ycan=None):
    """feuillu : tronc, charpentieres, touffes au bout des branches"""
    g=G(vs);rs=np.random.default_rng(seed);top=np.array([rs.normal()*lean*H,H*trunk,rs.normal()*lean*H]);cy=(ycan or (H-R*flat*.95));cen=np.array([top[0]*1.2,cy,top[2]*1.2])
    g.path(bend((0,-.1,0),top,lean*1.6,rs),tr,tr*.72,barkc);g.path(bend(top,cen+(0,R*flat*.35,0),.06,rs),tr*.72,tr*.3,barkc);roots(g,rootn,tr*.8,tr*.42,barkc,rs,h=tr*1.7,L=tr*1.9)
    D=sph(rs,nc,(-.35,.97));C=[]
    for i,d in enumerate(D):
        q=.70+rs.random()*.2;c=cen+d*np.array([R,R*flat,R])*q*(1-cr/R*.35);C.append(c)
    for i in range(nb):
        c=C[int(i*nc/nb*.8)%nc];s=top+(cen-top)*rs.uniform(-.25,.6) if i%3 else top;pts=bend(s,c,.13,rs,5,.05);g.path(pts,tr*.42,.07,barkc)
        e=pts[3];e2=e+(rs.normal(size=3)*.35+(c-s)/np.linalg.norm(c-s)*.6)*R*.5;g.path(bend(e,e2,.12,rs,3),tr*.18,.05,barkc);C.append(e2)
    if core: C.append(cen+(0,R*flat*.2,0));C.append(cen-(0,R*flat*.1,0))
    for i,c in enumerate(C):
        r=cr*rs.uniform(.75,1.2)*(1.25 if core and i>=len(C)-2 else 1);clump(g,c,(r,r*.78,r),cols,rough,.6,holes,seed*31+i,code)
    return g,C,rs
def chene(vs):
    b=bark('#4a3524','#6b4e34','#87684a');g,C,rs=broad(vs,8,3.5,.46,b,seed=4,nb=9,nc=19,cr=1.3,trunk=.36)
    a=rs.random()*6
    for i in range(5): g.ell((math.cos(a+i)*.42,.5+i*.28,math.sin(a+i)*.42),(.12,.1,.12),pal(['#5f7a34','#7d9a45'],.1)) # mousse
    return g
def bouleau(vs):
    def b(P):
        c=pal(['#d9d4c8','#efece2','#f8f6ef'],.2,3,(1,2,1))(P);n=noise3(P/np.array([1,.35,1]),.2,9);m=(n>.71)|((P[:,1]<.45)&(noise3(P,.12,8)>.45));c[m]=rgb('#2d2a28');return c
    g=G(vs);rs=np.random.default_rng(8)
    for (x,z,H,t) in((0,0,9,.17),(.42,.25,7.2,.13)):
        p=bend((x,-.1,z),(x*2.4+.3,H*.93,z*2.6),.035,rs,6);g.path(p,t,.055,b);roots(g,4,t*.6,.07,b,rs,.2,.28)
        for i in range(17 if H>8 else 11):
            u=.33+.66*i/(17 if H>8 else 11);q=p[0]+(p[-1]-p[0])*u;a=i*2.4;L=(1.55*math.sin(min(1,(1.08-u)*1.7)*1.5)+.15);c=q+np.array([math.cos(a)*L,.45,math.sin(a)*L]);g.path(bend(q,c,.08,rs,3),.05,.04,b)
            r=.52+.38*(1-u);clump(g,c,(r,r*.85,r),['#b5bd92','#d6dcae','#ecefc4','#fbfbdc'],.3,.9,.3,i);clump(g,c-(0,r*.75,0),(r*.5,r*.6,r*.5),F,.35,1,.3,i+50)
        clump(g,p[-1],(.5,.75,.5),F,.3,1,.3,77)
    return g
def erable(vs):
    b=bark('#54463a','#75645a','#93837a');g,C,rs=broad(vs,8,3.1,.34,b,cols=['#a8341c','#cf4e1f','#e8762a','#f7a53c'],seed=12,nb=8,nc=19,cr=1.15,trunk=.33,flat=.86,code=0,holes=.27)
    for i in range(26): a=rs.random()*6.3;r=rs.uniform(.5,3);g.box((math.cos(a)*r,vs*.5,math.sin(a)*r),(vs*.6,vs*.4,vs*.6),['#cf4e1f','#f7a53c','#a8341c'][i%3])
    return g
def cerisier(vs):
    b=bark('#3a2622','#573a34','#75534b');g=G(vs);rs=np.random.default_rng(5);P=['#d9789c','#f09cba','#fabfd2','#ffe3ec']
    p=[(0,-.1,0),(.15,.6,.05),(-.12,1.2,.1),(.1,1.8,0)];g.path(p,.32,.24,b);roots(g,6,.28,.13,b,rs,.45,.55)
    for i in range(9):
        a=i*2.4+.4;L=1.7+rs.random()*1.0;e=np.array([math.cos(a)*L,3.2+rs.random()*1.4+(i%3==0)*.7,math.sin(a)*L]);q=bend(p[2+i%2],e,.12,rs,5,.12);g.path(q,.16,.05,b)
        for k,(t,r) in enumerate(((5,.85),(4,.72),(3,.5))):
            c=q[t]+rs.normal(size=3)*.18+(0,.15,0);clump(g,c,(r*1.1,r*.66,r*1.1),P,.28,.6,.26,i*3+k,0)
        f=q[4]+rs.normal(size=3)*.6;g.path(bend(q[3],f,.1,rs,2),.05,.04,b);clump(g,f,.5,P,.3,.7,.3,i+90,0)
    clump(g,(0,4.9,0),(1.3,.8,1.3),P,.28,.6,.26,200,0)
    for i in range(36): a=rs.random()*6.3;r=rs.uniform(.4,3)**1;g.box((math.cos(a)*r,vs*.5,math.sin(a)*r),(vs*.4,vs*.4,vs*.4),P[1+i%3])
    return g
def conif(vs,H,R,tr,barkc,y0,tiers,cols,seed=1,snow=False,droop=.32,pw=.95,thick=.2,nper=9,taper=.12):
    """conifere : etages de branches en eventail retombant, aiguilles en touffes"""
    g=G(vs);rs=np.random.default_rng(seed);g.path(bend((0,-.1,0),(0,H*.97,0),.006,rs,5),tr,.05,barkc);roots(g,6,tr*.75,tr*.45,barkc,rs,tr*1.6,tr*1.8);A=np.array([rgb(c) for c in cols])
    for t in range(tiers):
        u=t/(tiers-1);y=y0+(H-.55-y0)*u**.92;r=R*(1-u)**pw+taper*R*(1-u*.5);n=max(4,round(nper*(1-u*.45)));a0=t*1.1+rs.random()
        for i in range(n):
            a=a0+i*2*math.pi/n+rs.normal()*.1;l=r*rs.uniform(.82,1.12);d=np.array([math.cos(a),0,math.sin(a)]);y1=y+rs.normal()*.08
            p0=np.array([0,y1+l*.12,0]);p1=d*l*.55+(0,y1,0);p2=d*l+(0,y1-l*droop+.02,0);w=l*math.pi/n*.95
            def f(P,d=d,l=l,w=w,p0=p0,y1=y1,s=t*20+i):
                x=P@d;k=np.abs(P[...,0]*-d[2]+P[...,2]*d[0]);q=np.clip(x/l,0,1);yy=p0[1]-l*.12*q*1.2-l*droop*q**2.2;th=thick*(1-q*.45)+.03
                wd=w*np.sin(np.clip(q*.8+.2,0,1)*math.pi)**.8*(1.05)+vs*.3;nz=noise3(P,vs*2,s)
                return (x>0)&(x<l*(.88+.24*nz))&(k<wd*(.6+.8*nz))&(P[...,1]<yy+th*.55-k*.25)&(P[...,1]>yy-th*(1.0+1.1*(nz-.4))-k*.35)
            def c(P,d=d,l=l,y=y1,s=t*20+i):
                q=np.clip((P@d)/l,0,1);n=noise3(P,vs*3,s);return A[np.clip(((q*.75+(n-.5)*.7+.1)*len(A)).astype(int),0,len(A)-1)]
            m=w+.2;lo=np.minimum(p0,p2)-(m,thick*2.5,m);hi=np.maximum(p0,p2)+(m,thick*2,m);g.add(lo,hi,f,c,.5)
            if snow:
                def fs(P,f=f,d=d,l=l,s=t*20+i): return f(P-np.array([0,vs,0]))&~f(P)&(noise3(P,.5,4)>.40)&((P@d)>l*.18)
                g.add(lo,hi+(0,vs,0),fs,pal(['#e4edf6','#ffffff'],.6),0)
    g.cap((0,H-.9,0),(0,H,0),.2,.05,A[-1],.5)
    if snow: g.cap((0,H-.35,0),(0,H+.05,0),.14,.08,'#ffffff')
    return g
CF=['#7f977f','#a5bb9b','#cadbb6','#f0f8d4']
def sapin(vs): return conif(vs,11,2.75,.24,bark('#3f2d22','#5a4231','#735843'),1.0,11,CF,3,droop=.36,thick=.2,nper=8)
def sapin_neige(vs): return conif(vs,11,2.5,.24,bark('#3f3029','#5b473b','#76604f'),.9,11,['#87a09a','#a5bcb2','#c5d8cc','#e0ece0'],6,True,.38,nper=8)
def pin(vs):
    b=bark('#6a3f28','#94593a','#b87a52',.2);g=G(vs);rs=np.random.default_rng(15);p=bend((0,-.1,0),(.5,11.2,.3),.03,rs,7);g.path(p,.3,.1,b);roots(g,5,.22,.14,b,rs,.5,.6)
    for i in range(5): a=i*2.1;y=2.6+i*.65;q=p[0]+(p[-1]-p[0])*(y/11.3);g.cap(q,q+(math.cos(a)*.7,.1,math.sin(a)*.7),.06,.04,b)
    for i in range(17):
        u=.52+.48*i/16;q=p[0]+(p[-1]-p[0])*u;a=i*2.4;L=2.35*(1-u)**.55+.35;c=q+np.array([math.cos(a)*L,.35+L*.1,math.sin(a)*L]);w=bend(q,c,.08,rs,3);g.path(w,.09,.05,b);r=.62+.5*(1-u)
        clump(g,c,(r*1.15,r*.5,r*1.15),CF,.3,.45,.3,i);clump(g,w[2]+rs.normal(size=3)*.25,(r*.75,r*.36,r*.75),CF,.3,.5,.3,i+40)
    clump(g,p[-1]+(0,.2,0),(.7,.6,.7),CF,.3,.5,.25,99);return g
def sequoia(vs):
    b=bark('#5e2f1e','#8a4a2e','#ab6540',.3);g=G(vs);rs=np.random.default_rng(21);H=22;y=np.array([-.1,.5,1.3,3,7,13,18,21.4]);r=[1.25,1.02,.86,.74,.6,.42,.24,.09]
    def tr(P):
        a=np.arctan2(P[...,2],P[...,0]);R=np.interp(P[...,1],y,r);return np.hypot(P[...,0],P[...,2])<R*(1+.09*np.sin(a*9+noise3(P/np.array([1,4,1]),.8,3)*3)*(P[...,1]<14))
    g.add((-1.5,-.1,-1.5),(1.5,21.4,1.5),tr,b);roots(g,9,.95,.3,b,rs,1.0,.9)
    g.ell((0,.75,-1.05),(.3,.75,.35),pal(['#2a1712','#3a211a'],.2)) # cicatrice de feu
    for i in range(34):
        u=(i+.5)/34;yy=8.2+13*u**.95;a=i*2.4;L=(2.7*(1-u)**.6+.5)*rs.uniform(.8,1.1);q=np.array([0,yy,0]);c=np.array([math.cos(a)*L,yy+.1-L*.08,math.sin(a)*L]);w=bend(q,c,.05,rs,3);g.path(w,.14*(1-u)+.05,.05,b);R=.62+.55*(1-u)
        clump(g,c,(R*1.05,R*.72,R*1.05),CF,.3,.6,.24,i);clump(g,w[2],(R*.8,R*.55,R*.8),CF,.3,.6,.24,i+60)
    clump(g,(0,21.2,0),(.55,1.0,.55),CF,.28,1,.2,130);return g
def frond(g,p,a,L,rise,fall,cols,code=.5,w=.42,vs=.1,rib='#b9a568',nl=None):
    """palme : nervure en arc, folioles pendantes de chaque cote"""
    d=np.array([math.cos(a),0,math.sin(a)]);k=np.array([-d[2],0,d[0]]);n=max(8,int(L/(vs*.75)));t=np.linspace(0,1,n);Q=[p+d*L*x*(1-.12*x)+(0,rise*L*x*(1-x)*2.2-fall*L*x**2.1,0) for x in t]
    for i in range(1,n):
        x=t[i];ww=w*math.sin(min(1,.18+x*.95)*math.pi)**.7*1.0+.03
        if x>.1 and i%3!=2:
            for s in(-1,1): e=Q[i]+k*s*ww+d*ww*.35-(0,ww*(.45+.35*x),0);g.cap(Q[i],e,vs*.6,vs*.5,cols[1+(i//3)%(len(cols)-1)] if s>0 else cols[(i//3)%(len(cols)-1)],code)
    g.path(Q[::2]+[Q[-1]],vs*.7,vs*.5,rib if code==0 else cols[-1],code)
def palmier(vs):
    rs=np.random.default_rng(3);g=G(vs);H=7.2;p=np.array([[1.5*(t**1.7),-.1+H*t,.3*math.sin(t*3)] for t in np.linspace(0,1,14)])
    def b(P): n=(np.floor((P[:,1]+noise3(P,.4,2)*.12)/.26)%2).astype(int);return np.array([rgb('#8d6f4d'),rgb('#b0906a')])[n]
    g.path(p,.21,.14,b)
    for i in range(5): g.ell((0,.05+.05*i,0),(.42-.05*i,.12,.42-.05*i),b)
    t=p[-1];g.ell(t,(.26,.3,.26),'#7b5d3c')
    for i in range(6): frond(g,t+(0,.12,0),i*2*math.pi/6+.2,2.9+rs.random()*.4,.2,.42+rs.random()*.12,F,w=.6,vs=vs)
    for i in range(4): frond(g,t+(0,.2,0),i*2*math.pi/4+.6,2.3,.62,.12+rs.random()*.1,F,w=.5,vs=vs)
    for i in range(5): a=i*1.3;g.ell(t+(math.cos(a)*.3,-.16,math.sin(a)*.3),(.16,.18,.16),['#6b4527','#7d5532','#8fa04a'][i%3])
    return g
def jungle(vs):
    b=bark('#5a4a38','#7c6a50','#978568',.3);g=G(vs);rs=np.random.default_rng(31);H=16;top=np.array([.3,10.2,-.2]);g.path(bend((0,-.1,0),top,.02,rs,5),.62,.42,b)
    for i in range(7): # contreforts
        a=i*2*math.pi/7+rs.random()*.3;d=np.array([math.cos(a),0,math.sin(a)]);L=1.5+rs.random()*.7;hh=2.6+rs.random()*1.1
        def f(P,d=d,L=L,hh=hh): x=P@d;k=np.abs(P[...,2]*d[0]-P[...,0]*d[2]);return (x>0)&(k<.13)&(P[...,1]<hh*np.clip(1-x/L,0,1)**1.9)&(P[...,1]>-.1)&(x<L)
        g.add((-2.3,-.1,-2.3),(2.3,4,2.3),f,b)
    C=[]
    for i in range(13):
        a=i*2.4;L=rs.uniform(2.2,3.9);c=top+np.array([math.cos(a)*L,rs.uniform(.9,3.4)+(4.4-L)*.55,math.sin(a)*L]);w=bend(top-(0,rs.random()*1.4,0),c,.1,rs,5,.05);g.path(w,.26,.08,b);C.append((c,rs.uniform(1.25,1.7)));C.append((w[3]+rs.normal(size=3)*.4+(0,.35,0),1.15))
    C.append((top+(0,4.2,0),1.8));C.append((top+(0,2.7,0),1.8))
    for i,(c,r) in enumerate(C): clump(g,c,(r,r*.55,r),F,.24,.5,.2,i)
    for i in range(20): # lianes
        c,r=C[int(rs.random()*24)];a=rs.random()*6.3;q=c+np.array([math.cos(a)*r*.6,-r*.2,math.sin(a)*r*.6]);L=rs.uniform(2,min(7.5,q[1]-1));w=rs.normal(size=2)*.3;g.path([q,q+(w[0]*.6,-L*.4,w[1]*.6),q+(w[0],-L,w[1])],.135,.13,['#a9b58c','#c9d6a2'][i%2],.5)
        for k in range(int(L/.7)): g.ell(q+(w[0]*(k*.7/L)+rs.normal()*.08,-k*.7-.3,w[1]*(k*.7/L)+rs.normal()*.08),(.14,.1,.14),F[1+k%3],.5)
    a=0
    for i in range(60): # liane spirale sur le tronc
        a+=.21;y=1.0+i*.14;R=.62-.02*y+.02;g.ell((top[0]*y/10+math.cos(a)*R,y,top[2]*y/10+math.sin(a)*R),(.1,.1,.1),F[i%3],.5)
    return g
def fougere_arbo(vs):
    rs=np.random.default_rng(9);g=G(vs);H=3.6;b=lambda P:np.array([rgb('#3b2a1e'),rgb('#5a4230'),rgb('#6d533b')])[((P[:,1]/.18+noise3(P,.2,1)*2).astype(int))%3];p=bend((0,-.1,0),(.25,H,.1),.03,rs,5);g.path(p,.24,.17,b)
    for i in range(34): a=i*2.4;y=.3+i*.095;q=p[0]+(p[-1]-p[0])*(y/H);g.cap(q+(math.cos(a)*.17,0,math.sin(a)*.17),q+(math.cos(a)*.31,.09,math.sin(a)*.31),.05,.03,'#4a3524')
    t=p[-1]
    for i in range(9): frond(g,t,i*2*math.pi/9,2.5+rs.random()*.3,.4,.4+rs.random()*.1,F,w=.5,vs=vs)
    for i in range(6): frond(g,t+(0,.1,0),i*2*math.pi/6+.5,1.9,.75,.05,F,w=.42,vs=vs)
    for i in range(3): # crosses enroulees
        a=i*2.1;d=np.array([math.cos(a),0,math.sin(a)]);q=t+d*.2;Q=[q+(0,.35*k,0)+d*.05*k for k in range(4)]+[q+d*.35+(0,1.25,0),q+d*.42+(0,1.05,0),q+d*.3+(0,.98,0)];g.path(Q,.07,.05,F[3],.5)
    return g
def bambou(vs):
    rs=np.random.default_rng(14);g=G(vs)
    for i in range(12):
        a=i*2.4;r=.16+.2*math.sqrt(i);H=rs.uniform(5.2,8.4);x,z=math.cos(a)*r,math.sin(a)*r;e=np.array([x*3.2+rs.normal()*.25,H,z*3.2+rs.normal()*.25]);p=[np.array([x,-.1,z])+(e-np.array([x,-.1,z]))*np.array([t**2,t,t**2]) for t in np.linspace(0,1,9)]
        ph=rs.random();b=lambda P,ph=ph:np.where((((P[:,1]/.62+ph)%1)<.17)[:,None],rgb('#eef0c0'),rgb(['#aebd84','#c3d094','#b8c287'][i%3]));g.path(p,.075,.045,b,.5)
        for k in range(8):
            t=.42+.58*k/7;q=p[0]+(e-p[0])*np.array([t**2,t,t**2]);aa=k*2.4+i;L=.75*(1.15-t)+.35;c=q+np.array([math.cos(aa)*L,.1,math.sin(aa)*L]);g.cap(q,c,.03,.03,F[1],.5)
            for m in range(3): am=aa+(m-1)*.7;g.cap(c-(0,.02,0),c+(math.cos(am)*.38,-.2-.08*m,math.sin(am)*.38),.09,.04,F[1+(k+m)%3],.5,sy=.55)
    return g
def acacia(vs):
    b=bark('#4d3b2c','#6e5640','#8c7055');g=G(vs);rs=np.random.default_rng(6);g.path([(0,-.1,0),(.1,.9,0),(-.05,1.7,.1)],.3,.24,b);roots(g,5,.24,.12,b,rs,.4,.5)
    for i in range(7):
        a=i*2*math.pi/7+rs.random()*.4;L=rs.uniform(1.6,3.3);e=np.array([math.cos(a)*L,5.5+rs.random()*.7-(L-1.6)*.25,math.sin(a)*L]);q=bend((-.05,1.5+.06*i,.1),e,.08,rs,5,-.04);g.path(q,.19,.06,b)
        for k in range(3): m=e+rs.normal(size=3)*np.array([.8,.08,.8]);g.path(bend(q[3],m,.05,rs,2),.06,.04,b);R=rs.uniform(.95,1.35);clump(g,m+(0,.15,0),(R,R*.27,R),['#b3b588','#d3d3a0','#ebe8b8','#faf5cf'],.24,.45,.24,i*3+k)
    clump(g,(0,6.3,0),(1.5,.38,1.5),['#b3b588','#d3d3a0','#ebe8b8','#faf5cf'],.24,.45,.2,88);return g
def baobab(vs):
    b=pal(['#7d6657','#97806f','#b09a87'],.35,2,(1,2.6,1));g=G(vs);rs=np.random.default_rng(17);y=[-.1,.5,1.6,3.5,5.5,6.8,7.6];r=[1.75,1.5,1.45,1.5,1.25,.85,.35]
    g.add((-2,-.1,-2),(2,7.6,2),lambda P:np.hypot(P[...,0],P[...,2])<np.interp(P[...,1],y,r)*(1+.07*np.sin(np.arctan2(P[...,2],P[...,0])*7+P[...,1]*.4)),b);roots(g,9,1.3,.32,b,rs,.7,.8)
    for i in range(11):
        a=i*2.4;L=rs.uniform(1.7,3.4);e=np.array([math.cos(a)*L,8.2+rs.random()*1.9,math.sin(a)*L]);q=bend((math.cos(a)*.4,6.3+.1*(i%4),math.sin(a)*.4),e,.1,rs,5,-.03);g.path(q,.34,.09,b)
        for k in range(3): m=q[3+k%3]+rs.normal(size=3)*np.array([.6,.25,.6]);g.path(bend(q[3],m,.1,rs,2),.09,.05,b);R=rs.uniform(.6,.95);clump(g,m+(0,.12,0),(R,R*.52,R),F,.28,.5,.28,i*3+k)
    return g
def cactus(vs):
    rs=np.random.default_rng(2);g=G(vs)
    def b(P):
        s=(np.round(P[:,0]/vs)+np.round(P[:,2]/vs)).astype(int)%3;c=np.array([rgb('#9fb48a'),rgb('#d3e2b2'),rgb('#bccd9c')])[s];return c
    g.cap((0,-.1,0),(0,3.35,0),.31,.27,b,.5)
    for s,y,h,l in((-1,1.35,1.25,.72),(1,1.85,.95,.68)): g.path([(s*.1,y,0),(s*l*.8,y+.02,0),(s*l,y+.25,0),(s*l,y+h,0)],.19,.17,b,.5)
    g.path([(0,1.1,.1),(.05,1.15,.55),(.05,1.8,.62)],.16,.14,b,.5)
    for i in range(70): a=rs.random()*6.3;y=rs.uniform(.2,3.3);g.box((math.cos(a)*.33,y,math.sin(a)*.33),(vs*.4,vs*.4,vs*.4),'#f4efd8',under=True)
    for x,y,z in((0,3.66,0),(-.72,2.8,0),(.68,2.98,0)):
        g.ell((x,y,z),(.16,.07,.16),'#e2407c');g.box((x,y+.08,z),(.05,.05,.05),'#ffd34d')
    return g
def saule(vs):
    b=bark('#4b4030','#6b5c46','#867658');g=G(vs);rs=np.random.default_rng(23);g.path(bend((0,-.1,0),(.3,2.9,.1),.06,rs),.42,.32,b);roots(g,7,.36,.17,b,rs,.6,.8);T=[]
    for i in range(9):
        a=i*2.4;L=rs.uniform(1.4,2.7);e=np.array([.3+math.cos(a)*L,5.2+rs.random()*1.5,math.sin(a)*L]);q=bend((.3,2.8,.1),e,.08,rs,5,.12);g.path(q,.2,.06,b);clump(g,e,(1.15,.75,1.15),F,.25,.6,.2,i);T.append(e)
    clump(g,(.3,6.6,0),(1.8,.95,1.8),F,.25,.6,.18,50)
    for i in range(150): # rideaux de rameaux
        e=T[i%9];a=rs.random()*6.3;r=rs.uniform(.75,1.25);x,z=e[0]+math.cos(a)*r,e[2]+math.sin(a)*r;d=math.hypot(x-.3,z)
        if d<1.5: continue
        y=e[1]+rs.uniform(-.2,.15);y1=max(.55,y-rs.uniform(2.2,5.2));o=np.array([x-.3,0,z])/d*.35
        g.path([(x,y,z),np.array([x,(y+y1)/2,z])+o,np.array([x,y1,z])+o*1.15],.1,.096,F[i%4],.5)
    return g
def mangrove(vs):
    b=bark('#4e3a2e','#6f5443','#8a6d58');g=G(vs);rs=np.random.default_rng(25);t0=np.array([0,1.9,0]);g.path(bend(t0-(0,.2,0),(.3,3.8,.1),.06,rs),.26,.18,b)
    for i in range(12): # racines echasses
        a=i*2*math.pi/12+rs.random()*.35;L=rs.uniform(1.0,1.95);y=rs.uniform(1.4,2.3);d=np.array([math.cos(a),0,math.sin(a)]);g.path([(0,y,0),d*L*.45+(0,y*.9,0),d*L*.85+(0,y*.45,0),d*L+(0,-.15,0)],.12,.07,b)
        if i%2: g.path([d*L*.6+(0,y*.75,0),d*L*.75+np.array([-d[2],0,d[0]])*.5+(0,-.15,0)],.07,.06,b)
    for i in range(10):
        a=i*2.4;L=rs.uniform(1.0,2.0);e=np.array([.3+math.cos(a)*L,4.2+rs.random()*1.3,math.sin(a)*L]);q=bend((.25,3.2+.06*i,.1),e,.1,rs,4);g.path(q,.12,.05,b);clump(g,e,(.95,.62,.95),F,.26,.55,.24,i);clump(g,q[2],(.6,.42,.6),F,.28,.6,.26,i+20)
    clump(g,(.3,5.2,0),(1.3,.7,1.3),F,.25,.55,.2,60);return g
def dead(vs,b,seed,H,tr,n=9,sub=4):
    g=G(vs);rs=np.random.default_rng(seed);p=bend((0,-.1,0),(.3,H*.72,-.2),.05,rs,6);g.path(p,tr,tr*.4,b);roots(g,6,tr*.8,tr*.45,b,rs,tr*1.8,tr*2.4);T=[]
    for i in range(n):
        u=.38+.62*i/(n-1);q=p[0]+(p[-1]-p[0])*u;q=p[min(6,int(round(u*6)))];a=i*2.4;L=H*.34*(1.25-u*.7);e=q+np.array([math.cos(a)*L,L*rs.uniform(.45,1.1),math.sin(a)*L]);w=bend(q,e,.13,rs,5,-.05);g.path(w,tr*.42,.05,b);T.append(e)
        for k in range(sub): s=w[2+k%3];v=(e-q)*.38+rs.normal(size=3)*L*.24;v[1]=abs(v[1]);g.path(bend(s,s+v,.12,rs,2),tr*.17,.04,b)
    return g,p,T
def mort(vs):
    b=bark('#7b7066','#9d9184','#bdb2a3',.22);g,p,T=dead(vs,b,7,6.3,.3);g.ell(p[2]+(0,0,-.26),(.12,.2,.14),'#2b231d');return g
def brule(vs):
    b=pal(['#17130f','#241d18','#352b25'],.2,3,(1,2.5,1));g,p,T=dead(vs,b,19,7,.34,8,2);rs=np.random.default_rng(1)
    def f(P): return True
    # braises dans les fissures
    base=list(g.sh)
    occ=G(vs);occ.sh=base;o,c,k,org=occ.grid();I=np.argwhere(o);P=org+(I+.5)*vs;m=(np.abs(noise3(P/np.array([1,2.2,1]),.34,5)-.5)<.045)&(P[:,1]<5.2)&(P[:,1]>.1);S=set(map(tuple,I[m]))
    A=np.zeros(o.shape,bool);A[tuple(I[m].T)]=True
    def em(Q): j=np.floor((Q-org)/vs+1e-6).astype(int);ok=((j>=0)&(j<A.shape)).all(-1);j=np.clip(j,0,np.array(A.shape)-1);return ok&A[j[...,0],j[...,1],j[...,2]]
    g.add(org,org+np.array(o.shape)*vs,em,pal(['#c22d08','#ff6a14','#ffb02e'],.3,2),1)
    for i in range(9): a=i*2.4;r=.5+.09*i;g.ell((math.cos(a)*r,.03,math.sin(a)*r),(.16,.07,.14),'#1c1815')
    return g
def champi_geant(vs):
    g=G(vs);rs=np.random.default_rng(4)
    def one(x,z,H,R,sr,c1,c2,c3):
        e=np.array([x*1.15,H*.8,z*1.15]);g.path(bend((x,-.1,z),e,.05,rs,5),sr*1.25,sr*.85,pal(['#cfc0a4','#e9dfc8','#f6f0df'],.25,1,(1,3,1)));g.ell((x,.1,z),(sr*1.8,.3,sr*1.8),pal(['#cfc0a4','#e9dfc8'],.2))
        t=e;f=lambda P:(lambda q:(q<1)&(P[...,1]>t[1]-.02))(np.sqrt(((P-t)[...,0]/R)**2+((P-t)[...,2]/R)**2+((P-t)[...,1]/(R*.72))**2)+(noise3(P,.7,2)-.5)*.08)
        S=sph(rs,15,(.12,1))*np.array([R,R*.72,R])+t;sz=rs.uniform(.12,.26,15)*R/2
        def c(P):
            o=pal([c1,c2,c2,c3],.5,3)(P);d=np.linalg.norm(P[:,None]-S[None],axis=-1)<sz[None];o[d.any(1)]=rgb('#fbf3dc');return o
        g.add(t-(R,.1,R),t+(R,R*.8,R),f,c)
        def gl(P): r=np.hypot(P[...,0]-t[0],P[...,2]-t[2]);a=np.arctan2(P[...,2]-t[2],P[...,0]-t[0]);return (r<R*.93)&(r>sr)&(np.sin(a*26)>-.2)
        g.add(t-(R,.1*R,R),t+(R,-.02,R),gl,'#7fd6c4',1);g.add(t-(R,.02,R),t+(R,.05*R,R),lambda P:np.hypot(P[...,0]-t[0],P[...,2]-t[2])<R*.95,'#e6d2b4')
        g.cyl((t[0],H*.55,t[2]),sr*1.55,.1,'#e0d2b6',r2=sr*1.2)
    one(0,0,5.4,2.25,.42,'#8f2233','#bb3040','#d9525a');one(1.65,.7,2.7,1.05,.2,'#8f2233','#c23a48','#df6266');one(-1.3,-.9,1.7,.72,.15,'#97283a','#c23a48','#df6266')
    return g
def cristal_geant(vs):
    g=G(vs);rs=np.random.default_rng(11);A=[rgb(c) for c in('#2b7fb8','#3fb6d8','#7de3ee','#6a6be0')]
    def cr(b,d,L,R,i):
        d=np.array(d,float);d/=np.linalg.norm(d);u=np.cross(d,(0.3,.1,1));u/=np.linalg.norm(u);w=np.cross(d,u);b=np.array(b,float)
        def f(P): p=P-b;t=(p@d)/L;x,y=p@u,p@w;h=np.max([np.abs(x*math.cos(k)+y*math.sin(k)) for k in(0,1.047,2.094)],0);return (t>-.05)&(t<1)&(h<R*np.where(t<.72,.82+.25*t,np.clip((1-t)/.28,0,1)))
        def c(P): p=P-b;t=(p@d)/L;k=(np.floor((np.arctan2(p@w,p@u))/1.047).astype(int)+i)%4;o=np.array(A)[k];o=o*(.62+.45*np.clip(t,0,1))[:,None];return np.clip(np.round(o*14)/14,0,1)
        e=b+d*L;g.add(np.minimum(b,e)-R*1.4,np.maximum(b,e)+R*1.4,f,c,1)
    cr((0,-.2,0),(.12,1,.05),6,.72,0)
    for i in range(9): a=i*2.4;t=rs.uniform(.35,.95);cr((math.cos(a)*.45,-.15,math.sin(a)*.45),(math.cos(a)*t,1,math.sin(a)*t),rs.uniform(1.5,3.9),rs.uniform(.24,.46),i)
    for i in range(13): a=i*2.4;r=.7+rs.random()*.6;g.ell((math.cos(a)*r,.05,math.sin(a)*r),(.4,.26,.36),pal(['#4a4a5c','#62627a','#7a7a94'],.25),rough=.2)
    return g
def corail(vs):
    g=G(vs);rs=np.random.default_rng(13);c=pal(['#d8455f','#f0677a','#ff9a94'],.22,1);tips=[]
    def br(p,d,L,r,n):
        d=d/np.linalg.norm(d);e=p+d*L;g.cap(p,e,r,r*.8,c)
        if n==0: g.ell(e,(r*1.1,r*1.1,r*1.1),'#ffe0d2');return
        for k in range(3 if n>2 else 2): br(e,d+rs.normal(size=3)*.55+(0,.28,0),L*.76,r*.76,n-1)
    for i in range(3): a=i*2.1;br(np.array([math.cos(a)*.15,-.05,math.sin(a)*.15]),np.array([math.cos(a)*.5,1,math.sin(a)*.5]),.8,.17,3)
    g.ell((0,.05,0),(.6,.22,.55),pal(['#8a7f86','#a89aa0'],.2),rough=.2)
    for i,(x,z,h) in enumerate(((.75,.3,.6),(-.7,.4,.8),(.2,-.75,.5),(-.45,-.55,.65))): g.cyl((x,-.05,z),.13,h,'#f3b23c',r2=.17);g.cyl((x,h-.12,z),.09,.1,'#7a4a16')
    return g
# taille de voxel du LOD0 ; les LOD1/2 sont la meme grille reduite x2 et x4
V=.125;TREES={n:(globals()[n],v) for n,v in dict(chene=.145,bouleau=V,erable=.14,cerisier=V,pin=V,sapin=.145,sapin_neige=.14,sequoia=.195,palmier=.1,jungle=.18,fougere_arbo=.1,bambou=V,acacia=V,baobab=.135,cactus=.08,saule=.135,mangrove=V,mort=.1,brule=.1,champi_geant=V,cristal_geant=V,corail=.08).items()}
LODK=dict(bouleau=(7,1.12),bambou=(2,2.6),saule=(2,1.75),mort=(2,2.4),brule=(2,2.4),palmier=(2.5,1.6),fougere_arbo=(2,1.6),mangrove=(3.5,1.3),pin=(4,1.2),sapin=(3,1.2),sapin_neige=(2.2,1.2),sequoia=(2,1.2),jungle=(1.7,1.25),acacia=(3.5,1.25),corail=(1.6,1.5))
GROS=1.5 # version 0.4 : voxels plus gros
def make(n):
    """quatre niveaux tires de la meme forme : 0 de pres, 3 a l'horizon"""
    f,vs=TREES[n];vs*=GROS;g=f(vs).grid();g=(fill(g[0]),*g[1:]);g=macro(g,vs,codes=(0,1) if n in('erable','cerisier') else (1,))
    return [(mesh(g,vs,bottom=False,flou=1.2,err=.005,doux=3),vs)]+[(mesh(g,vs,bottom=False,flou=1.6,cible=k,tours=12,doux=5),vs) for k in(1500,520,170)]
