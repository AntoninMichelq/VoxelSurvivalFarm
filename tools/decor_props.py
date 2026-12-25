"""petite vegetation, rochers, filons, objets de decor, nuages"""
from decor import *
from decor_trees import sph,F
import decor_trees as T
P={}
def prop(n,vs,**k):
    def d(f): P[n]=(f,vs,k);return f
    return d
TF=dict(ao=0,bottom=False) # touffes : pas d'ombre de coin, fusion maximale
def blade(g,x,z,h,a,lean,cols,code=.5,w=1,seg=3):
    """brin : troncons verticaux decales d'un voxel, clair en haut ; tres peu de quads"""
    v=g.vs;H=max(seg,int(round(h/v)));cx,cz=round(x/v),round(z/v);dx,dz=math.cos(a),math.sin(a)
    for i in range(seg):
        t0,t1=i/seg,(i+1)/seg;o=lean/v*(t0**1.6);px,pz=cx+round(dx*o),cz+round(dz*o);y0,y1=round(H*t0),round(H*t1)
        g.ib(px,y0-(i>0),pz,px+(w if i<seg-1 else 1),y1,pz+1,cols[min(i,len(cols)-1)],code)
def tuft(vs,n,h,R,lean,cols=('#8fa37c','#c3d6a8','#f2fbd2'),seg=3,seed=1,code=.5):
    g=G(vs);rs=np.random.default_rng(seed)
    for i in range(n):
        a=i*2.39996+rs.normal()*.3;r=R*math.sqrt((i+.3)/n);blade(g,math.cos(a)*r,math.sin(a)*r,h*rs.uniform(.55,1.1)*(1.1-.35*r/R),a,lean*rs.uniform(.4,1.2),cols,code,seg=seg)
    return g
@prop('herbe',.035,**TF)
def _(vs):
    g=G(vs);rs=np.random.default_rng(3)
    for i in range(19):
        a=i*2.39996;r=.27*math.sqrt((i+.2)/19);x,z=math.cos(a)*r,math.sin(a)*r;h=(.42-.6*r)*rs.uniform(.75,1.15)
        if i<9: blade(g,x,z,h,a,.09,('#a9bd92','#f0fad0'),seg=2)
        else: blade(g,x,z,h*.72,a,0,('#c6d8aa','#d6e6b8')[i%2:],seg=1)
    return g
@prop('herbe_haute',.045,**TF)
def _(vs):
    g=G(vs);rs=np.random.default_rng(5)
    for i in range(12):
        a=i*2.39996;r=.22*math.sqrt((i+.2)/13);x,z=math.cos(a)*r,math.sin(a)*r;h=(1.05-1.6*r)*rs.uniform(.8,1.1)
        if i<5: blade(g,x,z,h,a,.16,('#93a87e','#c6d9aa','#f4fcd4'),seg=3)
        else: blade(g,x,z,h*.7,a,.06,('#93a87e','#cfe0b0'),seg=2)
    return g
@prop('fougere',.035,**TF)
def _(vs):
    """frondes en arc : nervure en 2 marches le long de x ou z, folioles d'un voxel espacees"""
    g=G(vs)
    for f,(ax,sg,o,L,H) in enumerate(((0,1,1,16,9),(0,-1,-1,15,8),(2,1,-1,15,8),(2,-1,1,16,10))):
        def b(u0,u1,y,w0,w1,c):
            a,z=(u0,u1) if sg>0 else (-u1,-u0)
            if ax==0: g.ib(a,y,o+w0,z,y+1,o+w1,c,.5)
            else: g.ib(o+w0,y,a,o+w1,y+1,z,c,.5)
        b(1,L//2+1,H,0,1,'#b9ce9e');b(L//2,L,H-1,0,1,'#dcebbe')
        for u,w,k in((4,3,0),(7,4,1),(L//2+3,3,2)): b(u-(k==1),u+1,H-(k==2),-w,w+1,['#b0c698','#cfe2b0','#f2fbd2'][k])
    g.ib(0,0,0,1,9,1,'#93a87e',.5);return g
def flower(vs,pet,core,kind,seed):
    g=G(vs);rs=np.random.default_rng(seed)
    for i in range(3):
        a=i*2.1+.5;r=[.03,.13,.15][i];x,z=round(math.cos(a)*r/vs),round(math.sin(a)*r/vs);h=[12,9,7][i];g.ib(x,0,z,x+1,h,z+1,'#b9cf9a',.5);i or g.ib(x+1,h//3,z,x+3,h//3+1,z+1,'#dcecb8',.5)
        if kind=='coquelicot': g.ib(x-1,h,z-1,x+2,h+2,z+2,pet[0]);g.ib(x-2,h+1,z,x+3,h+2,z+1,pet[0]);g.ib(x,h+1,z-2,x+1,h+2,z+3,pet[0]);g.ib(x,h+2,z,x+1,h+3,z+1,core)
        elif kind=='marguerite': g.ib(x-2,h,z,x+3,h+1,z+1,pet[0]);g.ib(x,h,z-2,x+1,h+1,z+3,pet[0]);g.ib(x-1,h,z-1,x+2,h+1,z+2,pet[1]);g.ib(x,h+1,z,x+1,h+2,z+1,core)
        elif kind=='tournesol': g.ib(x-2,h,z-1,x+3,h+1,z+2,pet[0]);g.ib(x-1,h,z-2,x+2,h+1,z+3,pet[0]);g.ib(x-1,h+1,z-1,x+2,h+2,z+2,core)
        else:
            for k in range(4): g.ib(x-(k<3),h-2+k*2,z-(k<3),x+1+(k<3 and k%2),h-1+k*2,z+1+(k<3 and (k+1)%2),pet[k%2]);
            g.ib(x,h-2,z,x+1,h+6,z+1,pet[1])
    blade(g,.1,-.1,.18,1,0,('#c6d8aa',),seg=1);return g
for n,p,c,k in(('rouge',('#e0342f','#b51f28'),'#2b1712','coquelicot'),('jaune',('#ffc928','#f09a14'),'#7a4a16','tournesol'),('bleue',('#4f6fe0','#8aa6ff'),'#ffffff','lavande'),('blanche',('#ffffff','#e6eaf2'),'#f6c02c','marguerite')):
    P['fleur_'+n]=((lambda p,c,k:lambda vs:flower(vs,p,c,k,4))(p,c,k),.035,TF)
def bush(vs,berries=False):
    g=G(vs);rs=np.random.default_rng(6);D=[(0,.42,0,.46)]+[(math.cos(i*1.26)*.42,.3+.05*(i%2),math.sin(i*1.26)*.42,.33) for i in range(5)]
    for i,(x,y,z,r) in enumerate(D): g.path([(0,0,0),(x,y,z)],.03,.03,'#6b4f36');T.clump(g,(x,y,z),(r,r*.85,r),rough=.24,flatb=.95,holes=.2,seed=i)
    if berries:
        occ,_,_,org=g.grid();I=np.argwhere(occ&~np.roll(occ,-1,1));I=I[I[:,1]*vs+org[1]>.2];S=np.argwhere(occ)
        for i in range(34):
            d=sph(rs,34)[i];c=np.array([0,.38,0])+d*np.array([.95,.6,.95]);j=np.argmin((((S+.5)*vs+org-c)**2).sum(1));p=(S[j]+.5)*vs+org+d*vs*.7;g.box(p,(vs,vs,vs)*np.array(.5),['#d3203f','#a5123a','#ee4a5c'][i%3]);g.box(p+(0,vs,0),(vs*.5,)*3,'#ffd7dc') if i%5==0 else 0
    return g
P['buisson']=(bush,.06,dict(bottom=False,flatleaf=True,cull=True));P['buisson_baies']=(lambda v:bush(v,True),.06,dict(bottom=False,flatleaf=True,cull=True))
def shroom(vs,c,spot,glow=0):
    g=G(vs)
    for x,z,h,r in((0,0,.2,.13),(.17,.07,.12,.08),(-.13,.1,.09,.065)):
        g.cap((x,0,z),(x,h,z),r*.3,r*.24,'#efe6d0' if not glow else '#9fd8d0',0 if not glow else .0);g.add((x-r,h-.02,z-r),(x+r,h+r,z+r),lambda P,x=x,z=z,h=h,r=r:(((P-np.array([x,h-.02,z]))/np.array([r,r*.85,r]))**2).sum(-1)<=1,c,glow)
        for a in(.4,2.5,4.6): g.box((x+math.cos(a)*r*.55,h+r*.62,z+math.sin(a)*r*.55),(vs*.7,vs*.6,vs*.7),spot,glow)
        g.box((x,h+r*.8,z),(vs*.5,vs*.5,vs*.5),spot,glow)
    return g
P['champignon']=(lambda v:shroom(v,'#c23a2e','#fff3e0'),.025,dict(bottom=False));P['champi_lumineux']=(lambda v:shroom(v,'#1f8f9c','#8ffcff',1),.025,dict(bottom=False))
@prop('roseau',.04,**TF)
def _(vs):
    g=tuft(vs,9,1.35,.22,.16,seed=8,seg=2)
    for i in range(4):
        a=i*2.4;x,z=round(math.cos(a)*.12/vs),round(math.sin(a)*.12/vs);h=34+i*4;g.ib(x,0,z,x+1,h,z+1,'#c3d6a8',.5);g.ib(x-1,h-8,z,x+2,h,z+1,'#6b4022');g.ib(x,h-8,z-1,x+1,h,z+2,'#7d4d2a');g.ib(x,h,z,x+1,h+3,z+1,'#d8c79a')
    return g
@prop('nenuphar',.05)
def _(vs):
    g=G(vs)
    for x,z,r,a in((0,0,.42,.5),(.55,.35,.26,2.2),(-.45,.5,.22,4)):
        g.add((x-r,0,z-r),(x+r,.05,z+r),lambda P,x=x,z=z,r=r,a=a:(np.hypot(P[...,0]-x,P[...,2]-z)<r)&(np.abs(np.angle(np.exp(1j*(np.arctan2(P[...,2]-z,P[...,0]-x)-a))))>.28),pal(['#a9c48c','#cfe4ac'],.2),.5)
    for k,(r,y,c) in enumerate(((.15,.07,'#f7a6c4'),(.11,.12,'#ffd3e2'),(.05,.17,'#ffd34d'))): g.ell((-.08,y,-.06),(r,.035,r),c)
    return g
@prop('algue',.05,**TF)
def _(vs):
    g=G(vs);rs=np.random.default_rng(3)
    for i in range(6):
        a=i*2.4;r=.06+.05*i;x,z=math.cos(a)*r,math.sin(a)*r;n=4+i%3
        for k in range(n): X,Z=round((x+.07*math.sin(k*1.3+i))/vs),round((z+.05*math.cos(k*1.1+i))/vs);g.ib(X,k*5-(k>0),Z,X+(2 if 0<k<n-1 else 1),k*5+5,Z+1,['#2f6b46','#3f8a52','#63b061','#8fd07a'][min(3,k*4//n)])
    return g
@prop('corail_a',.05,bottom=False)
def _(vs):
    g=G(vs);rs=np.random.default_rng(3)
    for i in range(9):
        a=i*2.4;r=.08+.035*i;p=np.array([math.cos(a)*r,0,math.sin(a)*r]);h=rs.uniform(.35,.8);e=p*1.5+(0,h,0);g.path([p,p*1.1+(0,h*.5,0),e],.06,.055,pal(['#e8603c','#ff8a4d'],.15));g.ell(e,(.075,.075,.075),'#ffd08a')
        if i%2: g.cap(p*1.1+(0,h*.5,0),p*1.1+(math.sin(a)*.16,h*.78,math.cos(a)*.16),.045,.045,'#ff8a4d')
    return g
@prop('corail_b',.05,bottom=False)
def _(vs):
    g=G(vs);v=vs
    def fan(P): r=np.hypot(P[...,0],P[...,1]-.08);a=np.arctan2(P[...,0],P[...,1]-.08);return (r<.72+.08*np.sin(a*5))&(np.abs(a)<1.5)&((np.sin(a*13)>-.15)|(np.sin(r*26)>.35))&(np.abs(P[...,2]-.05*np.sin(a*3))<.045)&(P[...,1]>0)
    g.add((-.8,0,-.15),(.8,.9,.15),fan,lambda P:np.where((np.hypot(P[:,0],P[:,1])>.6)[:,None],rgb('#e59bf0'),np.where((np.hypot(P[:,0],P[:,1])>.3)[:,None],rgb('#b154cf'),rgb('#7f35a0'))))
    for x,z,r in((.25,.25,.17),(-.3,.2,.13),(-.1,-.27,.15)): g.ell((x,r*.6,z),(r,r,r),pal(['#2fa79b','#59d0bd'],.08))
    return g
@prop('coquillage',.02)
def _(vs):
    g=G(vs)
    def f(P): r=np.hypot(P[...,0],P[...,2]+.09);a=np.arctan2(P[...,0],P[...,2]+.09);return (r<.2+.012*np.cos(a*9))&(np.abs(a)<1.15)&(P[...,1]<.02+.075*np.sin(np.clip(r/.2,0,1)*math.pi)**.7*np.cos(a))&(P[...,1]>0)
    def c(P): a=np.arctan2(P[:,0],P[:,2]+.09);r=np.hypot(P[:,0],P[:,2]+.09);k=((np.cos(a*9)>.1).astype(int)+2*(np.sin(r*60)>.55));return np.array([rgb('#e79a86'),rgb('#ffe3d3'),rgb('#d67c6c'),rgb('#f6bfa8')])[k]
    g.add((-.22,0,-.1),(.22,.12,.13),f,c);g.box((0,.03,-.1),(.05,.02,.025),'#d67c6c');return g
def rock(vs,seed,r,cols,rough=.22,crack=True,n=3,flat=.0):
    """roche : union d'ellipsoides coupes par des plans (facettes)"""
    g=G(vs);rs=np.random.default_rng(seed);C=[(np.array([rs.normal()*r[0]*.35,r[1]*.45,rs.normal()*r[2]*.35]) if i else np.array([0,r[1]*.5,0]),np.array(r)*(1 if i==0 else rs.uniform(.45,.7))) for i in range(n)];D=[(d/np.linalg.norm(d),rs.uniform(.68,.86)) for d in rs.normal(size=(11,3))]
    def f(P):
        m=np.zeros(P.shape[:-1],bool)
        for c,q in C:
            p=(P-c)/q;k=np.linalg.norm(p,axis=-1)+(noise3(P,max(vs*3,min(r)*.4),seed)-.5)*rough
            for d,t in D: k=np.maximum(k,p@d/t)
            m|=k<1
        return m&(P[...,1]>-.02)
    pc=pal(cols,max(vs*3,min(r)*.5),seed)
    def c(P):
        o=pc(P)
        if crack: m=np.abs(noise3(P,min(r)*.75,seed+4)-.5)<.028;o[m]*=.62
        return o
    R=np.array(r)*1.5;g.add((-R[0],0,-R[2]),(R[0],R[1]*1.3,R[2]),f,c);return g
GR=['#6f7276','#85888b','#9a9d9f','#adb0af']
RK=dict(bottom=False,flatleaf=False)
P['rocher_a']=(lambda v:rock(v,21,(.9,.72,.75),GR,n=4),.075,RK);P['rocher_b']=(lambda v:rock(v,8,(.62,1.05,.55),['#7a746c','#918a80','#a8a096'],n=4),.075,RK)
def top(g,vs,cols,code,thr,ymin,seed=1,drip=0):
    """couvre le dessus (mousse, neige)"""
    b=G(vs);b.sh=list(g.sh);occ,_,_,org=b.grid();oc=np.pad(occ,1)
    def f(P):
        j=np.floor((P-org)/vs+1e-6).astype(int)+1;sh=np.array(oc.shape);ok=((j>=0)&(j<sh)).all(-1);j=np.clip(j,0,sh-1);a=lambda dy:oc[j[...,0],np.clip(j[...,1]-dy,0,sh[1]-1),j[...,2]]
        n=noise3(P*np.array([1,.3,1]),.3,seed)>thr
        return ok&(P[...,1]>ymin)&n&((~a(0)&a(1))|(a(0)&~a(-1))|(a(0)&~a(-2)&(noise3(P,.12,seed+2)>.45) if drip else False))
    g.add(org,org+np.array(occ.shape)*vs+vs,f,cols,code)
@prop('rocher_mousse',.075,**RK)
def _(vs): g=rock(vs,5,(.85,.68,.8),['#6a6d68','#7f827a','#94978c'],n=4);top(g,vs,pal(['#a9bd88','#cfe0a4','#e6f2bd'],.2),.5,.42,.2,3,1);return g
@prop('rocher_neige',.075,**RK)
def _(vs): g=rock(vs,11,(.85,.8,.75),['#66707c','#7c8794','#94a0ad'],n=3);top(g,vs,pal(['#e4edf6','#ffffff'],.4),0,.3,.25,5,1);return g
@prop('rocher_lave',.075,**RK)
def _(vs):
    g=rock(vs,14,(.85,.75,.8),['#1f1a1a','#2d2626','#3d3433'],n=4,crack=False);b=G(vs);f=g.sh[0][2]
    g.add(g.sh[0][0],g.sh[0][1],lambda P:f(P)&(np.abs(noise3(P,.42,21)-.5)<.05),pal(['#d1300a','#ff7a18','#ffc23a'],.2,1),1);return g
@prop('galet',.035,bottom=False)
def _(vs):
    g=G(vs)
    for i,(x,z,r) in enumerate(((0,0,.13),(.2,.09,.09),(-.16,.13,.08),(.05,-.2,.1),(-.2,-.1,.06))): g.ell((x,r*.35,z),(r,r*.6,r*.85),[GR[1],'#a89a88',GR[3],'#7d7468',GR[2]][i])
    return g
@prop('branche',.04,bottom=False)
def _(vs):
    b=pal(['#5a4030','#775741','#8f6c50'],.1,1);g=G(vs);g.path([(-.55,.04,.05),(-.1,.06,-.04),(.25,.05,.05),(.6,.08,-.02)],.045,.03,b);g.path([(-.1,.06,-.04),(.1,.1,-.3)],.03,.02,b);g.path([(.25,.05,.05),(.42,.12,.28)],.03,.02,b);g.ell((.12,.12,-.34),(.07,.03,.06),F[2],.5);g.ell((.46,.15,.32),(.06,.03,.07),F[1],.5);return g
def ore(vs,seed,vein,code=0,stone=GR,chunks=16,size=.13,crystal=False):
    g=rock(vs,seed,(.8,.85,.72),stone,n=4);rs=np.random.default_rng(seed);b=G(vs);b.sh=list(g.sh);occ,_,_,org=b.grid();S=(np.argwhere(occ)+.5)*vs+org;f=g.sh[0][2]
    if crystal:
        for i in range(11):
            d=sph(rs,11,(.1,1))[i];k=S@d;p=S[np.argmax(k-.6*np.linalg.norm(np.cross(S-(0,.4,0),d),axis=1))]-d*.12;e=p+(d+(0,.35,0))*rs.uniform(.3,.6);g.cap(p,e,.1,.03,pal(vein,.2,i),code);g.cap(p,p+(e-p)*.5,.11,.1,vein[0],code)
        return g
    g.add(g.sh[0][0],g.sh[0][1],lambda P:f(P)&(np.abs(noise3(P,.5,seed+30)-.5)<.03),vein[0],code)
    for i in range(chunks):
        d=sph(rs,chunks,(-.1,1))[i];k=S@d;p=S[np.argmax(k-.8*np.linalg.norm(np.cross(S-(0,.45,0),d),axis=1))];s=size*rs.uniform(.6,1.2);g.ell(p,(s,s*.85,s),pal(vein,.09,i),code,rough=.35)
    return g
P['filon_charbon']=(lambda v:ore(v,3,['#17171c','#26262d','#3b3b45'],size=.17),.075,RK)
P['filon_cuivre']=(lambda v:ore(v,4,['#a8512a','#d87840','#f5a868'],stone=['#6f7276','#7f8a84','#98a09a']),.075,RK)
P['filon_fer']=(lambda v:ore(v,6,['#8a4a34','#c08a6c','#e9d3c2'],stone=['#5c5f66','#70747c','#888d94']),.075,RK)
P['filon_cristal']=(lambda v:ore(v,7,['#2478b8','#35b4d8','#8af0f6'],1,['#4a4a5c','#5e5e74','#75758e'],crystal=True),.075,RK)
P['filon_ambre']=(lambda v:ore(v,9,['#c25a06','#f0920e','#ffc944'],1,['#6b5a48','#826e58','#9a856b'],chunks=13,size=.15),.075,RK)
BO=['#cbbd9c','#e0d5b8','#f0e8d2']
@prop('os_geant',.08,bottom=False)
def _(vs):
    g=G(vs);b=pal(BO,.3,1)
    g.path([(0,.3,-1.7),(0,.38,-.6),(0,.36,.6),(0,.2,1.9)],.16,.1,b)
    for i in range(9): g.ell((0,.38,-1.6+i*.4),(.14,.22,.1),b)
    for i in range(6):
        z=-1.35+i*.45;h=1.5-.12*abs(i-1.5);w=.85-.07*abs(i-2)
        for s in(-1,1): g.path([(0,.38,z),(s*w*.7,h*.55+.2,z),(s*w,h*.9,z+.05),(s*w*.75,h*1.28,z+.1),(s*w*.22,h*1.42,z+.12)],.085,.05,b)
    return g
@prop('crane',.06,bottom=False)
def _(vs):
    g=G(vs);b=pal(BO,.25,2)
    g.ell((0,.52,.25),(.38,.36,.42),b).cap((0,.45,.1),(0,.36,-.72),.32,.2,b);g.box((0,.12,-.3),(.24,.09,.42),b).box((0,.12,.18),(.3,.12,.1),b)
    for s in(-1,1):
        g.ell((s*.33,.6,.05),(.15,.13,.14),None);g.ell((s*.24,.6,.06),(.1,.1,.1),'#2a211a');g.ell((s*.12,.5,-.82),(.05,.05,.06),'#2a211a');g.ell((s*.3,.78,.0),(.1,.06,.2),b)
        for i in range(6): g.cap((s*(.27-.02*i),.33,.0-.13*i),(s*(.27-.02*i),.17,-.02-.13*i),.04,.015,'#fbf7ea');
        for i in range(5): g.cap((s*(.22-.015*i),.2,-.08-.13*i),(s*(.22-.015*i),.32,-.08-.13*i),.03,.015,'#fbf7ea')
    return g
@prop('nid',.05,bottom=False)
def _(vs):
    g=G(vs);rs=np.random.default_rng(3);g.add((-.7,0,-.7),(.7,.3,.7),lambda P:(((np.hypot(P[...,0],P[...,2])-.45)/.2)**2+((P[...,1]-.09)/.17)**2+(noise3(P,.1,2)-.5)*.6<1)|((np.hypot(P[...,0],P[...,2])<.5)&(P[...,1]<.07)),pal(['#6e5232','#947146','#b8935c'],.12,1,(1,.6,1)))
    for i in range(16): a=i*2.4;g.cap((math.cos(a)*.42,.2,math.sin(a)*.42),(math.cos(a+.5)*.68,.2+rs.random()*.12,math.sin(a+.5)*.68),.022,.02,['#5e452a','#c9a467'][i%2])
    for x,z in((0,-.1),(.17,.1),(-.17,.12)): g.ell((x,.22,z),(.12,.17,.12),grain(['#efe6cf','#efe6cf','#f7f1e0','#a98a62']))
    return g
@prop('cocotier_fruit',.03)
def _(vs):
    g=G(vs);g.ell((0,.17,0),(.15,.17,.15),pal(['#5f3d22','#7b5230','#936840'],.06,2,(1,3,1)))
    for a in(0,2.1,4.2): g.ell((math.cos(a)*.05,.32,math.sin(a)*.05),(.02,.02,.02),'#2a190d')
    return g
@prop('souche',.06,bottom=False)
def _(vs):
    g=G(vs);rs=np.random.default_rng(2);b=T.bark('#4a3524','#6b4e34','#87684a',.12);g.cyl((0,0,0),.4,.42,b,r2=.34);T.roots(g,6,.33,.13,b,rs,.25,.35)
    def ring(P): r=np.hypot(P[:,0]+.03,P[:,2]);return np.where(((r/.06).astype(int)%2==0)[:,None],rgb('#d9b27c'),rgb('#b98b56'))
    g.cyl((0,.40,0),.29,.07,ring);g.ell((.34,.2,-.2),(.12,.04,.1),'#d8894a');g.ell((.3,.32,-.24),(.09,.035,.08),'#e8a563');g.ell((-.25,.16,-.28),(.16,.14,.12),pal(['#a9bd88','#cfe0a4'],.1),.5);return g
def cloud(vs,seed,n,L):
    g=G(vs);rs=np.random.default_rng(seed)
    for i in range(n):
        t=(i+.5)/n*2-1;r=L*.3*(1-.55*abs(t))*rs.uniform(.8,1.15);g.ell((t*L*.72,r*.42,rs.normal()*L*.14),(r*1.25,r*.8,r),'#ffffff',rough=.12,flatb=.45)
    return g
for i,(n,s,k,L) in enumerate((('a',2,6,18),('b',5,8,26),('c',9,4,12))): P['nuage_'+n]=((lambda s,k,L:lambda v:cloud(v,s,k,L))(s,k,L),2.2,dict(ao=.16))
@prop('fleche',.015)
def _(vs):
    """projectile : pointe vers -Z, origine au milieu"""
    g=G(vs,(.5,.5,.5));v=vs
    g.ib(0,0,-22,1,1,24,'#a97c4e');g.ib(-1,0,-25,2,1,-22,'#5d646c');g.ib(0,-1,-25,1,2,-22,'#5d646c');g.ib(0,0,-29,1,1,-24,'#8b949e');g.ib(-1,0,-26,0,1,-25,'#8b949e');g.ib(0,0,-22,1,1,-20,'#d9c79a')
    for a in(1,2): 
        c=['#d8443a','#f2ede2'][a-1]
        g.ib(-a,0,15+a,-a+1,1,23,c);g.ib(a,0,15+a,a+1,1,23,c);g.ib(0,a,15+a,1,a+1,23,c);g.ib(0,-a,15+a,1,-a+1,23,c)
    return g
GROS=1.5;FINS=('fougere','roseau','algue','fleche') # dessines voxel par voxel : gardent leur taille
def make(n,loin=False):
    """loin : version legere pour la distance"""
    f,vs,k=P[n];vs*=1 if n in FINS or n.startswith(('fleur','nuage')) else GROS;return mesh(f(vs).grid(),vs,**({**k,'cible':70,'flou':.9} if loin else k)),vs
