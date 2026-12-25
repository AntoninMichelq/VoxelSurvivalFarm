"""Harnachement des montures et collier des compagnons, ajustes a chaque espece d'apres son modele.
python3 sieges.py [especes...]   -> data/sieges.json (place de l'assise, posture du cavalier, ancres des renes) et data/harnais.json (maillages comprimes)
Repere : celui du modele au repos, en metres ; -Z = avant. Les selles gardent la taille d'un cavalier de 1,80 m ; tapis et sangles epousent le corps."""
import os,sys,json,zlib,base64
from multiprocessing import Pool
from scipy.ndimage import distance_transform_edt as edt,binary_opening,binary_dilation,binary_erosion,label,gaussian_filter,map_coordinates
from decor import *
import creatures as CR, peau
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/godot/data/'
C=json.load(open(R+'creatures.json'))
FESSES=.53 # hauteur de l'assise au-dessus des pieds du modele joueur, posture « sit »
## postures : [cuisse vers l'avant, ecart, genou] en radians (voir rig.gd, « assise »)
BANC=(1.42,.12,-1.46);SIEGE=(1.42,.17,-.88);GENOUX=(1.30,.20,-2.55)
## corrections a la main : z = place le long du corps (0 avant, 1 arriere), f = forme (cheval, siege, nacelle, genoux), y = hauteur du dos,
## h = rehausse au-dessus du dos, j = posture, avec = autres pieces sur lesquelles la selle repose (devant une voile, on s'assoit a la base du cou)
MAIN=dict(
    spinosaure=dict(z=.07,f='cheval',avec=('neck',)),edaphosaure=dict(z=.02,y=.70,h=0,f='cheval',avec=('neck',)),dimetrodon=dict(z=.05,y=.70,h=0,f='cheval',avec=('neck',)),
    tuojiangosaure=dict(z=.22,h=.12),stegosaure=dict(z=.25),megaloceros=dict(z=.30,f='cheval'),titanis=dict(z=.40,f='cheval'),
    acrocanthosaure=dict(z=.05,f='cheval',avec=('neck',)),amargasaure=dict(z=.70),einiosaure=dict(z=.70),styracosaure=dict(z=.70),centrosaure=dict(z=.55),
    kosmoceratops=dict(z=.50),nasutoceratops=dict(z=.52),torosaure=dict(z=.66),pachyrhinosaure=dict(z=.68),pteranodon=dict(z=.52),tapejara=dict(z=.50),parasaurolophus=dict(z=.48),lambeosaure=dict(z=.44))
W1,W2,W3=['#4a3020','#5d4028','#6b4a30'],['#7a5230','#8f6540','#a87c50'],['#a87c4a','#b98a55','#c99a62'] # bois
CU,CF,CO=['#7a4a2a','#8a5632','#94603a'],['#4e2f1c','#5a3822'],'#d6bd86' # cuir, cuir fonce, corde
MER,MF,NA=['#2f6d6a','#3a8580','#4a9a92'],['#1d4a4c','#255a5a'],'#e8e0cc' # cuir marin, sa bordure, nacre
VOL,VF=['#b98a5a','#c99c6c','#d6ad80'],['#7a4c2c','#8a5a36']
OR,FE,BL='#d8a93a','#7f8a94','#f1ead9'
def pieces(k):
    P,vs=CR.CREA[k];d={}
    for p in P: w=vs*getattr(p,'fin',1.);o,_,org=p.grid(w,align=True);d[p.name]=(o,org,w,p.pivot,p.parent)
    return d
def dans(d,noms,P):
    m=np.zeros(P.shape[:-1],bool)
    for n in noms:
        o,org,w=d[n][:3];i=np.floor((P-org)/w+1e-6).astype(int);k=((i>=0)&(i<o.shape)).all(-1);i=np.where(k[...,None],i,0);m|=k&o[i[...,0],i[...,1],i[...,2]]
    return m
def boule(r): a=np.arange(-r,r+1);return sum(np.meshgrid(a**2,a**2,a**2,indexing='ij'))<=r*r+.5
class Corps:
    """corps echantillonne au pas v : volume d'origine, volume sans voiles ni piquants, distance a sa surface, dessus"""
    def __init__(s,k,v,marge=.35):
        s.d=d=pieces(k);s.k=k;s.v=v;s.piv=np.array(d['body'][3],float);o,org,w=d['body'][:3];lo=org-marge;hi=org+np.array(o.shape)*w+marge
        s.org=np.floor(lo/v)*v;s.n=np.ceil((hi-s.org)/v).astype(int);s.X=[s.org[i]+(np.arange(s.n[i])+.5)*v for i in range(3)]
        G=np.stack(np.meshgrid(*s.X,indexing='ij'),-1);s.brut=dans(d,['body',*MAIN.get(k,{}).get('avec',())],G);r=max(2,int(round(.085/v)))
        c=binary_opening(np.pad(s.brut,r+1),boule(r))[r+1:-r-1,r+1:-r-1,r+1:-r-1];lb,n=label(c);z=np.bincount(lb.ravel());z[0]=0;s.net=lb==z.argmax()
        s.D=(edt(~s.net)-.5)*v-np.maximum(edt(s.net)-.5,0)*v;Y=np.where(s.net,s.X[1][None,:,None],-1e9).max(1);s.T=Y+v/2 # dessus (x,z), -1e9 hors du corps
        s.z0,s.z1=org[2],org[2]+o.shape[2]*w;s.autres=[n for n in d if n!='body']
        a=np.where(s.net.any(1),np.abs(s.X[0])[:,None],0);s.demi=a.max(0) # demi-largeur par tranche
    def i(s,P): return tuple(np.clip(np.floor((P[...,j]-s.org[j])/s.v).astype(int),0,s.n[j]-1) for j in range(3))
    def dessus(s,x,z): i=np.clip(np.floor((np.asarray(x)-s.org[0])/s.v).astype(int),0,s.n[0]-1);j=np.clip(np.floor((np.asarray(z)-s.org[2])/s.v).astype(int),0,s.n[2]-1);return s.T[i,j]
    def dist(s,P): return s.D[s.i(P)]
    def fin(s,P):
        """distance a la peau, lissee et interpolee"""
        if not hasattr(s,'Dl'): s.Dl=gaussian_filter(s.D,.8)
        return map_coordinates(s.Dl,((P-s.org)/s.v-.5).reshape(-1,3).T,order=1,mode='nearest').reshape(P.shape[:-1])
    def arc(s,P):
        """longueur du dos au flanc, mesuree sur la peau"""
        i=s.i(P);t=s.T[s.n[0]//2][i[2]];return np.hypot(P[...,0],0)*.9+np.maximum(t-P[...,1],0)*.9
    def haut(s,xm,za,zb,brut=True):
        """point le plus haut du corps sur |x|<xm, z dans [za,zb]"""
        i=np.abs(s.X[0])<xm;k=(s.X[2]>za)&(s.X[2]<zb);A=(s.brut if brut else s.net)[i][:,:,k].any((0,2));j=np.flatnonzero(A);return s.X[1][j[-1]]+s.v/2 if len(j) else -1e9
# ------------------------------------------------------------------ cavalier
def rx(a): c,s_=math.cos(a),math.sin(a);return np.array([[1,0,0],[0,c,-s_],[0,s_,c]])
def rz(a): c,s_=math.cos(a),math.sin(a);return np.array([[c,-s_,0],[s_,c,0],[0,0,1]])
def jambe(S,pose,sd=1):
    """articulations de la jambe : hanche, genou, talon, pointe ; meme calcul que rig.gd"""
    a,e,g=pose;A=rx(a)@rz(sd*e);h=np.array(S)+np.array([sd*.09,.07,0]);k=h+A@np.array([0,-.40,0]);B=A@rx(g);return h,k,k+B@np.array([0,-.46,.02]),k+B@np.array([0,-.46,-.12]),B
def heurt(c,S,pose,marge=.0):
    """profondeur a laquelle les jambes entrent dans le corps"""
    h,k,t,p,_=jambe(S,pose);m=0
    for a,b,r in((h,k,.075),(k,t,.065),(t,p,.05)): u=np.linspace(.35 if a is h else 0,1,14)[:,None];m=max(m,(r+marge-c.dist(a+(b-a)*u)).max())
    return m
def buste(c,S):
    """part du buste et des bras prise dans la bete (cou, voile, piquants)"""
    G=np.stack(np.meshgrid(np.linspace(-.2,.2,7),np.linspace(.06,.95,16),np.linspace(-.15,.17,7),indexing='ij'),-1).reshape(-1,3);B=np.stack(np.meshgrid(np.linspace(-.24,.24,5),np.linspace(.12,.5,6),np.linspace(-.48,-.15,6),indexing='ij'),-1).reshape(-1,3)
    P=np.concatenate([G,B])+S;return dans(c.d,[n for n in c.d if n[:4] not in('wing','wtip')],P).mean()
def place(c,k):
    """cherche l'assise : dos plat, sans voile ni piquants, buste degage, plutot sur les epaules"""
    q=C[k];m=MAIN.get(k,{});L=c.z1-c.z0;pref={'biped':.34,'quad':.34,'swim':.38,'fly':.36}[q['k']];best=None;grand=q['selle']=='selle_grande'
    for f in([m['z']] if 'z' in m else np.arange(.04,.80,.02)):
        z=c.z0+f*L;av=.30 if not grand else .55;t=m.get('y',c.haut(.07,z-.1,z+.12,False))
        if t<-1e8: continue
        re=max(0,c.haut(.16,z-.24,z+.26)-t);pl=abs(c.haut(.07,z-.30,z-.12,False)-c.haut(.07,z+.12,z+.30,False)) if z-.3>c.z0 and z+.3<c.z1 else .25
        large=grand or np.interp(z,c.X[2],c.demi)>.5;hau=.6 if grand else .35 if large else .1;bu=buste(c,np.array([0,t+max(re+.08,hau),z]));co=re*2.2+pl*1.1+bu*9+abs(f-pref)*1.3+max(0,c.z0+av*.6-z)*1.5
        if large: G=np.stack(np.meshgrid(np.linspace(-.45,.45,7),np.linspace(.12,hau+.35,6),np.linspace(-1.05,.4,12),indexing='ij'),-1).reshape(-1,3)+[0,t,z];co+=dans(c.d,[n for n in c.d if n[:4] in('neck','head')],G).mean()*5
        if best is None or co<best[0]: best=(co,f,z,t,re,bu)
    return best
def forme(c,k,z,t):
    q=C[k];m=MAIN.get(k,{})
    if 'f' in m: return m['f']
    if q['selle']=='selle_grande': return 'nacelle'
    if q['k']=='fly': return 'genoux'
    S=np.array([0,t+.07,z]);ok=any(heurt(c,S,(a,e,g))<.03 for a in(.75,.95,1.15) for e in(.3,.45,.6,.75) for g in(-1.3,-1.05,-.8,-.55))
    return 'cheval' if ok else 'siege' if q['k']!='swim' else 'genoux'
def posture(c,S,f):
    if f=='nacelle': return BANC
    if f=='siege': return SIEGE
    if f=='genoux': return GENOUX
    L=[(max(heurt(c,S,p,.012),0)*30+abs(p[1]-.35)+abs(p[0]-.95)*.7+abs(p[0]+p[2]+.12)*.8,p) for p in((a,e,g) for a in np.arange(.65,1.26,.1) for e in np.arange(.2,.86,.05) for g in np.arange(-1.5,-.35,.1))]
    return tuple(round(float(x),3) for x in min(L)[1])
# ------------------------------------------------------------------ pieces du harnais (g : grille decor.G en repere modele)
def bois(cols,ax=2,pas=.11,seed=1):
    """planches : une teinte par planche, fil dans l'axe, joints sombres"""
    A=np.array([rgb(c) for c in cols]);o=0 if ax==2 else 2
    def f(P): i=np.floor(P[:,o]/pas+1e-3).astype(int);u=P[:,o]/pas-i;c=A[(i*7+seed)%len(A)];n=noise3(P/np.array([1,1,6] if ax==2 else [6,1,1]),.05,seed);return c*np.where(n>.6,.88,1.)[:,None]*np.where(u<.16,.78,1.)[:,None]
    return f
class H(G):
    def __init__(s,c,S): super().__init__(c.v);s.c=c;s.S=np.array(S,float);s.lo=c.org;s.hi=c.org+c.n*c.v
    def peau(s,cond,col,ep=1.05,code=0,z=(-9,9)):
        """couche posee sur la peau (ep en voxels) la ou cond(P,arc,u) est vrai ; u = distance a l'assise le long du corps"""
        c=s.c;v=s.vs;lo=s.lo.copy();hi=s.hi.copy();lo[2]=max(lo[2],s.S[2]+z[0]-v);hi[2]=min(hi[2],s.S[2]+z[1]+v)
        def f(P): D=c.fin(P);m=(D>-1.3*v)&(D<=ep*v);r=np.zeros(m.shape,bool);Q=P[m];r[m]=cond(Q,c.arc(Q),Q[:,2]-s.S[2]);return r
        return s.add(lo,hi,f,col,code)
    def pile(s,x0,x1,z0,z1,haut,col,code=0,bas=None):
        """remplit du dos jusqu'a haut (nombre ou fonction de x,u) ; x en valeur absolue si x0 >= 0 ; bas : dessous de la forme"""
        S=s.S;c=s.c;v=s.vs
        def f(P):
            x,u=P[...,0],P[...,2]-S[2];a=np.abs(x) if x0>=0 else x;y1=haut(x,u) if callable(haut) else haut;d=c.dessus(P[...,0],P[...,2]);d=np.where(d<-1e8,1e9,d)-2*v
            return (a>=x0-1e-6)&(a<=x1+1e-6)&(u>=z0)&(u<=z1)&(P[...,1]<=y1)&(P[...,1]>=(d if bas is None else bas))
        X=max(abs(x0),abs(x1));return s.add((-X if x0>=0 else x0,s.lo[1],S[2]+z0),(x1,S[1]+1.2,S[2]+z1),f,col,code)
    def bx(s,x0,y0,z0,x1,y1,z1,col,code=0,sym=False):
        """boite en repere de l'assise ; sym : aussi de l'autre cote"""
        S=s.S;s.box((S[0]+(x0+x1)/2,S[1]+(y0+y1)/2,S[2]+(z0+z1)/2),(abs(x1-x0)/2,abs(y1-y0)/2,abs(z1-z0)/2),col,code)
        if sym: s.bx(-x1,y0,z0,-x0,y1,z1,col,code)
        return s
    def tr(s,pts,r,col,code=0,sym=False,**k):
        P=[tuple(np.array(p,float)+s.S) for p in pts];s.path(P,r,r,col,code,**k)
        if sym: s.tr([(-p[0],p[1],p[2]) for p in pts],r,col,code,**k)
        return s
def tapis(g,L,z0,z1,fond,motif,frange=True):
    """couverture drapee : fond, galon a la couleur du maitre, motif en dents, franges"""
    v=g.vs;ds=lambda u:np.minimum(u-z0,z1-u);g.peau(lambda P,a,u:(ds(u)>0)&(a<L),fond,z=(z0,z1))
    g.peau(lambda P,a,u:(ds(u)>0)&(a<L)&((ds(u)<2*v)|(a>L-2*v)),'#f3ede0',1.05,.5,z=(z0,z1))
    if motif: g.peau(lambda P,a,u:(ds(u)>3*v)&(a<L-3*v)&((ds(u)<4*v)|(a>L-4*v)|((a>L-7*v)&(np.abs(np.mod((u-z0)/v,8)-3.5)<(a-L+7*v)/v))),motif,z=(z0,z1))
    if frange: g.peau(lambda P,a,u:(ds(u)>0)&(a>=L)&(a<L+1.7*v)&(np.floor(P[:,2]/v+.01).astype(int)%2==0),'#e2d4b4',z=(z0,z1))
def sangle(g,u0,l,col=CF,L=0,boucle=OR):
    """sangle fermee sous le ventre, boucle de chaque cote"""
    v=g.vs;g.peau(lambda P,a,u:np.abs(u-u0)<l,pal(col,.09,4),1.05,z=(u0-l,u0+l));k=max(L,.2)+.13
    if boucle: g.peau(lambda P,a,u:(np.abs(u-u0)<l+v*.6)&(np.abs(a-k)<1.6*v),boucle,1.9,z=(u0-l-2*v,u0+l+2*v)).peau(lambda P,a,u:(np.abs(u-u0)<l*.5)&(np.abs(a-k)<.6*v),col[0],1.95,z=(u0-l,u0+l))
def etrier(g,pose,col,met):
    v=g.vs;c=g.c
    for sd in(-1,1):
        h,k,t,p,B=jambe(g.S,pose,sd);m=t+(p-t)*.62;y=m[1]-.045;g.box((m[0],y,m[2]),(.062,v*.5,.05),met);[g.box((m[0]+q*.068,y+.055,m[2]),(v*.5,.06,.028),met) for q in(-1,1)];g.box((m[0],y+.118,m[2]),(.068,v*.5,.028),met)
        a=np.array([m[0],y+.12,m[2]]);b=np.array([sd*.18,g.S[1]-.02,g.S[2]-.04]);pts=[]
        for u in np.linspace(0,1,9):
            q=a+(b-a)*u
            for _ in range(30):
                if c.dist(q)>v*.9: break
                q[0]+=sd*v*.5
            pts.append(tuple(q))
        g.path(pts,v*.62,v*.62,col)
def rouleau(g,u,l,cols,r=.065,y=None):
    c=g.c;S=g.S;y=max(c.dessus(x,S[2]+w) for x in(-l*.8,0,l*.8) for w in(u-r,u,u+r))+r+c.v*.4 if y is None else y;t=lambda P:np.array([rgb(cols[0]),rgb(cols[1])])[np.floor(np.hypot(P[:,1]-y,P[:,2]-S[2]-u)/(g.vs*1.2)).astype(int)%2]
    g.cyl((-l,y,S[2]+u),r,2*l,cols[0],ax=0);g.cyl((-l-g.vs*.6,y,S[2]+u),r*.93,2*l+g.vs*1.2,t,ax=0);[g.cyl((x-g.vs,y,S[2]+u),r+g.vs*.8,g.vs*2,CF[0],ax=0) for x in(-l*.55,l*.55)]
def cheval(g,pose,st):
    """selle a califourchon : quartiers, siege creuse, pommeau et troussequin, etriers"""
    v=g.vs;S=g.S;c=g.c;cu,cf,fond,motif,met,rl,_=st;L=min(max(.34,np.interp(S[2],c.X[2],c.demi)*1.35),.62);tapis(g,L,-.40,.44,fond,motif);sangle(g,-.10,.036,cf,L,met);sangle(g,.17,.03,cf,L,met)
    g.peau(lambda P,a,u:((u+.03)/.235)**4+(a/(L*.80))**4<1,cf[0],1.9,z=(-.3,.3));g.peau(lambda P,a,u:((u+.03)/.235)**4+(a/(L*.80))**4<.74,pal(cu,.08,3),1.95,z=(-.3,.3))
    lar=lambda u:.115+.06*np.clip((u+.04)/.2,0,1)+.025*np.clip((-u-.14)/.1,0,1)
    def surf(x,u): return S[1]-.045*(x/.17)**2+np.where(u>.15,.135*np.clip((u-.15)/.07,0,1)*(1-.5*(x/.19)**2),0)+np.where(u<-.17,.10*np.clip((-u-.17)/.06,0,1)*(1-(x/.17)**2),0)
    g.pile(0,.2,-.27,.27,lambda x,u:np.where(np.abs(x)<lar(u),surf(x,u),-1e9),pal(cu,.07,5));g.pile(0,.2,-.27,.27,lambda x,u:np.where((np.abs(x)<lar(u))&(np.abs(x)>lar(u)-v*1.1),surf(x,u)-v*.6,-1e9),cf[0],bas=S[1]-.10)
    g.pile(0,.10,-.12,.13,lambda x,u:surf(x,u)+v*.05,pal([shade(cu[1],1.12),cu[2]],.05,8),bas=S[1]-v*1.6) # assise claire, polie
    g.bx(-.022,.06,-.245,.022,.17,-.20,cf[0]);g.ell(S+np.array([0,.185,-.225]),(.042,.022,.042),met);g.bx(.12,-.02,-.02,.17,.02,.02,met,sym=True)
    rouleau(g,.36,.25,rl,.06);etrier(g,pose,cf[0],met)
def marchepied(g,pose,hw,cols):
    """planche inclinee sous les semelles, portee par deux pieds jusqu'au dos"""
    S=g.S;v=g.vs;_,_,t,p,_=jambe(S,pose);a=pose[0]+pose[2];B=rx(a);m=(t+p)/2;m[0]=0;m=m+B@np.array([0,-.052,.0]);e=max(v*.8,.02)
    dess=lambda u:m[1]-S[1]+(m[2]-S[2]-u)*math.tan(a)
    for u0 in(.05,-.09): g.pile(hw-.09,hw-.03,m[2]-S[2]+u0-.03,m[2]-S[2]+u0+.03,lambda x,u:S[1]+dess(u)-e*.5,cols[0])
    f=lambda P:(lambda q:(np.abs(q[...,1])<e)&(np.abs(q[...,2])<.17)&(np.abs(q[...,0])<hw))((P-m)@B);g.add(m-(hw,.17,.18),m+(hw,.17,.18),f,bois(cols,0,.085,3))
    f=lambda P:(lambda q:(q[...,1]>-e)&(q[...,1]<e+v*1.2)&(q[...,2]>.12)&(q[...,2]<.17)&(np.abs(q[...,0])<hw))((P-m)@B);g.add(m-(hw,.2,.2),m+(hw,.2,.2),f,cols[0])
def siege(g,pose,st):
    """bat de bois a siege haut, pour les dos trop larges : marchepied devant, dossier, poignee"""
    v=g.vs;S=g.S;c=g.c;cu,cf,fond,motif,met,rl,w0=st;d=np.interp(S[2],c.X[2],c.demi);L=min(max(.42,d*1.3),1.05);tapis(g,L,-.80,.46,fond,motif);sangle(g,-.40,.04,cf,L,met);sangle(g,.20,.04,cf,L,met)
    for u in(-.15,.20): g.pile(0,.25,u-.03,u+.03,lambda x,q:S[1]-.075-.05*(np.abs(x)/.25)**2,bois(w0,0,9,2))
    g.pile(.19,.23,-.13,.20,S[1]-.08,pal(cu,.09,6));g.pile(.215,.24,-.13,.20,lambda x,u:c.dessus(x,S[2]+u)+v*2.2,cf[0]);g.pile(0,.2,.17,.21,S[1]-.08,pal(cu,.09,6));marchepied(g,pose,.27,w0)
    g.bx(-.23,-.09,-.19,.23,-.055,.25,bois(w0,0,.1,5));g.bx(-.21,-.06,-.19,.21,-.012,.22,pal(cu,.08,3));g.bx(-.18,-.03,-.16,.18,0,.19,pal([shade(cu[1],1.12),cu[2]],.05,8));g.bx(.19,-.05,-.18,.21,-.02,.21,cf[0],sym=True)
    g.bx(-.21,-.06,.22,.21,.26,.255,bois(w0,2,.105,4));g.bx(-.17,.03,.20,.17,.21,.235,'#f3ede0',.5);g.bx(-.23,.25,.215,.23,.285,.26,w0[2]);g.bx(-.235,-.06,.215,-.20,.31,.26,w0[0],sym=False);g.bx(.20,-.06,.215,.235,.31,.26,w0[0]);[g.bx(x-.02,.31,.22,x+.02,.335,.255,met) for x in(-.215,.215)]
    g.pile(0,.035,-.36,-.29,S[1]+.10,w0[0]);g.tr([(-.13,.12,-.33),(.13,.12,-.33)],.022,cf[0]);g.bx(-.03,.085,-.36,.03,.15,-.30,met);rouleau(g,.36,.24,rl,.06)
def nacelle(g,pose,st):
    """plateforme a garde-corps pour les grands dos : plancher, banc, toiles laterales, bagages, lanterne"""
    v=g.vs;S=g.S;c=g.c;cu,cf,fond,motif,met,rl,w0=st;d=np.interp(S[2],c.X[2],c.demi);hw=min(max(.33,d*.86),.50);z0,z1=(-.78,.50) if hw>.4 else (-.70,.44);y=-FESSES
    L=min(max(.55,d*1.32),1.75);tapis(g,L,z0-.14,z1+.14,fond,motif);sangle(g,-.44,.055,cf,L,met);sangle(g,.27,.055,cf,L,met)
    for s_ in(-1,1): a,b=sorted((s_*(hw-.15),s_*(hw-.03)));g.pile(a,b,z0+.04,z1-.04,S[1]+y-.075,pal(cf+[cu[0]],.12,3));g.bx(a+.02,y-.085,z0,b-.02,y-.03,z1,W1[1])
    for u in(z0+.09,-.12,z1-.09): g.pile(0,hw-.04,u-.035,u+.035,S[1]+y-.03,W1[0],bas=S[1]+y-.085)
    g.bx(-hw,y-.035,z0,hw,y,z1,bois(W3,2,.10,3));g.bx(hw-.02,y-.05,z0-.01,hw+.02,y+.015,z1+.01,W1[1],sym=True);g.bx(-hw,y-.05,z0-.015,hw,y+.015,z0+.02,W1[1]);g.bx(-hw,y-.05,z1-.02,hw,y+.015,z1+.015,W1[1])
    for u in(z0+.02,z1-.02):
        g.bx(hw-.028,y-.02,u-.028,hw+.028,y+.47,u+.028,W2[0],sym=True);g.bx(hw-.04,y+.46,u-.04,hw+.04,y+.50,u+.04,met,sym=True)
    g.tr([(hw,y+.40,z0),(hw,y+.40,z1)],.022,W2[1],sym=True);g.tr([(-hw,y+.40,z1-.02),(hw,y+.40,z1-.02)],.022,W2[1]);g.tr([(-hw,y+.36,z0+.02),(-hw*.5,y+.33,z0+.0),(hw*.5,y+.33,z0+.0),(hw,y+.36,z0+.02)],.017,CO)
    zz=lambda P:np.floor((P[:,2]-S[2])/v+.01).astype(int)
    g.bx(hw+.005,y+.02,z0+.06,hw+.005+v,y+.385,z1-.06,'#f3ede0',.5,sym=True);g.bx(hw+.004,y+.30,z0+.06,hw+.006+v,y+.34,z1-.06,motif,sym=True)
    k=(z0+z1)/2;f0=lambda sd:g.add((sd*(hw+.004)-(v if sd<0 else 0),S[1]+y+.05,S[2]+k-.16),(sd*(hw+.006)+(v if sd>0 else 0),S[1]+y+.29,S[2]+k+.16),lambda P:(np.abs(np.abs(P[...,0])-hw-v*.5)<v)&patte(P[...,2]-S[2]-k,P[...,1]-S[1]-y-.16),motif) # empreinte a trois doigts
    f0(1);f0(-1)
    b=min(.30,hw-.05);g.bx(-b,y,-.14,b,-.06,.21,bois(W2,0,.12,6));g.bx(-b-.02,-.075,-.18,b+.02,-.045,.23,W1[1]);g.bx(-b,-.05,-.17,b,-.008,.20,pal(['#8f2f2a','#a8362c'],.09,2));g.bx(-b+.04,-.03,-.13,b-.04,0,.16,pal(['#b5463a','#c1533c'],.07,4))
    g.bx(-b-.01,-.06,.21,b+.01,.30,.25,bois(W2,2,.12,4));g.bx(-b+.05,.02,.19,b-.05,.24,.225,'#a8362c');g.bx(-b-.03,.29,.20,b+.03,.325,.26,W3[2])
    rouleau(g,.345,min(.26,hw-.08),rl,.062,S[1]+y+.062);rouleau(g,.345,min(.22,hw-.10),('#5f7a4a','#48603a'),.05,S[1]+y+.17)
    g.tr([(-hw,y+.44,z0+.02),(-hw,y+.47,z0-.09),(-hw,y+.42,z0-.10)],.014,FE);g.bx(-hw-.045,y+.24,z0-.145,-hw+.045,y+.41,z0-.055,'#3a4048');g.bx(-hw-.03,y+.27,z0-.15,-hw+.03,y+.375,z0-.05,'#ffc24a',1);g.bx(-hw-.05,y+.27,z0-.13,-hw+.05,y+.375,z0-.07,'#ffc24a',1)
def patte(a,b):
    """empreinte de dinosaure dans un carre de 30 cm"""
    r=(a/.045)**2+((b+.055)/.05)**2<1
    for x,y in((-.10,.05),(0,.10),(.10,.05)): u=np.clip((a*x+(b+.05)*(y+.05))/(x*x+(y+.05)**2),0,1);r|=np.hypot(a-x*u,b+.05-(y+.05)*u)<.024*(1.15-u*.5)
    return r
def genoux(g,pose,st):
    """selle basse ou l'on se tient a genoux, mains sur un guidon : le corps reste au-dessus des ailes et des flancs larges"""
    v=g.vs;S=g.S;c=g.c;cu,cf,fond,motif,met,rl,w0=st;d=np.interp(S[2],c.X[2],c.demi);L=min(max(.24,d*1.15),.95);tapis(g,L,-.60,.34,fond,motif);sangle(g,-.42,.034,cf,L,met);sangle(g,.20,.034,cf,L,met);hl=min(.27,max(.19,d+.05))
    g.pile(0,hl,-.53,-.03,lambda x,u:S[1]-.205-.02*(np.abs(x)/hl)**2,pal(cf+cu[:1],.09,2));g.pile(.10,hl-.02,-.50,-.10,S[1]-.185,pal(cu,.08,3),bas=S[1]-.23) # appuis des genoux
    g.pile(0,.085,-.44,.24,lambda x,u:S[1]-.035*(x/.085)**2-np.where(u<-.22,(-u-.22)*.55,0),pal(cu,.07,5));g.pile(0,.13,-.02,.24,lambda x,u:S[1]-.05*(x/.13)**2,pal(cu,.07,5),bas=S[1]-.10);g.pile(0,.10,-.10,.19,lambda x,u:S[1]+.004-.03*(x/.1)**2,pal([shade(cu[1],1.12),cu[2]],.05,8),bas=S[1]-v*1.6)
    g.pile(0,.15,.22,.27,lambda x,u:S[1]+.12-.10*(x/.15)**2,cf[0])
    for s_ in(-1,1): g.tr([(s_*.21,-.21,-.36),(s_*.21,.02,-.42),(s_*.205,.27,-.455)],.022,w0[0]);g.tr([(s_*.19,.262,-.45),(s_*.29,.262,-.44)],.026,cf[0]);g.ell(S+np.array([s_*.205,.29,-.455]),(.03,.02,.03),met);g.bx(.17,-.24,-.42,.24,-.18,-.10,w0[1],sym=True) if s_>0 else None # deux poignees : le cou et la crete passent entre elles
FORMES=dict(cheval=cheval,siege=siege,nacelle=nacelle,genoux=genoux)
## matieres : cuir, bordure, fond du tapis, motif, metal, rouleau de bagage, montants
STYLE=dict(selle=(CU,CF,'#e2d6ba','#a8362c',OR,('#a8362c','#7a2620'),W2),selle_grande=(CU,CF,'#2f5f7a','#e8c45a',OR,('#c9a24a','#a07c30'),W2),
    selle_mer=(MER,MF,'#dfe9e4','#c8643c',NA,('#c8643c','#9a4526'),['#c9bfa4','#e8e0cc','#f4eee0']),selle_vol=(VOL,VF,'#efe6d2','#3a6fb0',OR,('#3a6fb0','#28508a'),W3))
def selle(k):
    """-> (fiche de siege, grille) d'une espece montable"""
    q=C[k];m=MAIN.get(k,{});c=Corps(k,.03);_,fr,z,t,re,_=place(c,k);f=forme(c,k,z,t+re)
    if f=='cheval' and posture(c,np.array([0,t+re+.07,z]),f)[2]>-.75 and 'f' not in m: f='siege' if q['k']!='swim' else 'genoux'
    v={'nacelle':.036,'siege':.031}.get(f,.027);c=Corps(k,v);t=m.get('y',c.haut(.07,z-.1,z+.12,False));re=m.get('h',max(0,c.haut(.16,z-.24,z+.24)-t))
    if f=='cheval': y=t+re+.075
    elif f=='genoux': y=max(t+.23,t+re+.05)
    elif f=='siege': _,_,a,b,_=jambe((0,0,0),SIEGE);y=max(t+.20,t+re+.09,c.haut(.25,z+b[2]-.03,z+a[2]+.05,False)+.10-min(a[1],b[1]))
    else: hw=min(max(.33,np.interp(z,c.X[2],c.demi)*.86),.50);y=max(c.haut(hw*.9,z-.74,z+.45,False)+.10+FESSES,t+re+.12)
    S=np.array([0,round(y/v)*v,round(z/v)*v]);p=tuple(m['j']) if 'j' in m else posture(c,S,f);g=H(c,S);FORMES[f](g,p,STYLE[q['selle']])
    return c,S,f,p,g
# ------------------------------------------------------------------ collier
## place imposee du collier : piece, axe, position 0..1 le long de cet axe
COLLIER=dict(meduse=('body',1,.45),meduse_lune=('body',1,.45),cyanee=('body',1,.45),hippocampe=('body',1,.72))
def collier(k):
    """anneau de tissu d'un voxel d'epaisseur, au voxel de l'espece, la ou le cou est fin et degage -> (piece, grille, ancre d'une rene)"""
    d=pieces(k);L=[n for n in('neck','neck2') if n in d] or [n for n in('body','tail1') if n in d];best=None;m=COLLIER.get(k)
    if m: L=[m[0]]
    for n in L:
        o,org,w,piv,_=d[n];o=np.pad(o,2);org=org-2*w;I=np.stack(np.meshgrid(*[org[i]+(np.arange(o.shape[i])+.5)*w for i in range(3)],indexing='ij'),-1);P=I[o]
        suite={'neck':'neck2' if 'neck2' in d else 'head','neck2':'head'}.get(n);ax=np.eye(3)[m[1]] if m else np.array([0,0,-1.]) if suite not in d else d[suite][3]-piv
        ax=ax/np.linalg.norm(ax);t=P@ax;t0,t1=np.percentile(t,[2,98]);u=I@ax;autres=[x for x in d if x!=n];out=~o&binary_dilation(o,boule(1));ep=max(1.05*w,min(.022,.0045+w*.7))
        for f in([m[2]] if m else np.arange(.18,.86,.06) if suite else np.arange(.16,.42,.05) if n=='body' else np.arange(.45,.9,.08)):
            c=t0+(t1-t0)*f;b=out&(np.abs(u-c)<ep);Q=I[b]
            if len(Q)<8: continue
            pris=dans(d,autres,Q).mean();co=pris*3+len(Q)*w*w/(ep*2)/(.6+(t1-t0))*.35+(0 if suite else abs(f-.3)*.5+(n=='tail1')*(.15 if C[k]['k']=='fish' else 2))+(n=='neck' and 'neck2' in d)*.12
            if best is None or co<best[0]: best=(co,n,c,ax,ep,b,o,org,w,piv,Q)
    co,n,c,ax,ep,b,o,org,w,piv,Q=best
    # bandeau lisse : rayon de la peau mesure tout autour du cou
    g=gaussian_filter(o.astype(np.float32),.9);m=Q.mean(0);m=m+ax*(c-m@ax)
    if n[:4]=='neck' and not C[k]['k']=='swim': # cou coude : le bandeau se met en travers du cou, pas de l'axe general
        Z=org+(np.argwhere(o)+.5)*w;q=np.median(np.linalg.norm(Q-m,axis=1));Z=Z[np.linalg.norm(Z-m,axis=1)<q*2.2]
        if len(Z)>20:
            m2=Z.mean(0);a2=np.linalg.eigh(np.cov((Z-m2).T))[1][:,-1];a2=a2*np.sign(a2@ax)
            if a2@ax>.35: ax=a2;pr=Z[np.abs((Z-m)@ax)<w*1.5];m=pr.mean(0) if len(pr) else m
    bas=-np.eye(3)[1] if abs(ax[1])<.8 else np.array([0,0,-1.]);x=bas-ax*(bas@ax);x/=np.linalg.norm(x);y=np.cross(ax,x);nu=28;e=max(.6*w,.004);l=ep*.95
    an_=np.arange(nu)*2*math.pi/nu;D=np.cos(an_)[:,None]*x+np.sin(an_)[:,None]*y;pas=np.arange(0,2*np.abs(Q-m).max()+4*w,w*.2);r=[]
    for h in(-l,l):
        k=map_coordinates(g,((m+ax*h+D[:,None]*pas[:,None]-org)/w-.5).reshape(-1,3).T,order=1).reshape(nu,-1)>.5;p=k.argmax(1);z=~k&(np.arange(k.shape[1])>=p[:,None]);k=np.where(k.any(1)&z.any(1),z.argmax(1),np.nan)*w*.2;k=np.where(np.isnan(k),np.nanmedian(k) if (~np.isnan(k)).any() else np.linalg.norm(Q-m,axis=1).mean(),k);k=np.median([np.roll(k,j) for j in(-1,0,1)],0);r.append((np.roll(k,1)+2*k+np.roll(k,-1))/4)
    A=np.concatenate([m+ax*h+D*(r[i]+q)[:,None] for i,h,q in((0,-l,-e),(0,-l*.9,e),(1,l*.9,e),(1,l,-e))]);F=[]
    for i in range(3):
        for j in range(nu): p,q=i*nu+j,i*nu+(j+1)%nu;F+=[(p,q,q+nu),(p,q+nu,p+nu)]
    F=np.array(F);N=peau.normales(A,F);
    if (N*np.tile(D,(4,1))).sum()<0: F=F[:,::-1];N=-N
    un=lambda V,N,F,c,k:(V[F],np.broadcast_to(rgb(c),(len(F),3,3)).copy(),np.broadcast_to([0,k],(len(F),3,2)).copy(),N[F]);t=max(l*1.15,e*1.6)
    M=peau.boule(np.zeros(3),np.array([1.,1,1]),10,6)[:3];bs=np.stack([ax,x,np.cross(ax,x)],1);X=m+x*((r[0][0]+r[1][0])/2+e+t*.35);T=[un(A,N,F,'#efe9dc',.5),un((M[0]*[t,t,t*.45])@np.stack([ax,x*.55+bas*.2,np.cross(ax,x)],1).T+X,M[1]@bs.T,M[2],OR,0)]
    T=[np.concatenate(z) for z in zip(*T)];G=np.cross(T[0][:,1]-T[0][:,0],T[0][:,2]-T[0][:,0]);k=(G*T[3].mean(1)).sum(1)<0;T=[np.where(k[:,None,None],z[:,::-1],z) for z in T]
    cote=Q[np.abs(Q[:,0]).argmax()];an=np.array([abs(cote[0])+w*.5,np.median(Q[:,1]),np.median(Q[:,2])]);an[0]=np.abs(Q[np.abs(Q-an).__getitem__((slice(None),1))<w*2][:,0]).max()+w*.4 if (np.abs(Q[:,1]-an[1])<w*2).any() else an[0]
    return n,T,piv,an
# ------------------------------------------------------------------ maillage
def mailler(g,c,cible=3400):
    """harnais -> triangles lisses en aplats, tenus juste au-dessus de la peau ; ce qui est noye dans le corps disparait"""
    v=g.vs;g.vs=w=v/2;occ,col,code,org=g.grid();X=np.stack(np.meshgrid(*[org[i]+(np.arange(occ.shape[i])+.5)*w for i in range(3)],indexing='ij'),-1);B=dans(c.d,['body'],X);occ&=~binary_erosion(B,iterations=3)
    lb,n=label(occ,np.ones((3,3,3)));z=np.bincount(lb.ravel());z[0]=0;occ=np.isin(lb,np.flatnonzero(z>=40));K=np.concatenate([col/255.,code[...,None]/2],-1);pl=peau.regroupe(K[occ],.10,20)
    V,N,F,M,f,o=peau.maille(occ,K,org,w,pl,7,.9,3);d=c.fin(V);e=np.stack([c.fin(V+v*.5*a)-c.fin(V-v*.5*a) for a in np.eye(3)],1);e/=np.linalg.norm(e,axis=1)[:,None]+1e-9
    k=(d<v*.55)&(d>-v*1.6)&((N*e).sum(1)>.3);V[k]+=e[k]*(v*.55-d[k])[:,None] # le cuir epouse la peau sans passer dessous
    return garde(peau.aplats(V,N,F,M,pl,peau.ombreur(np.pad(occ|B,3).astype(np.float32),o,w),cible,.05,.04),lambda P:c.fin(P)>-v*.35)
def garde(T,vu): k=vu(T[0]).any(1);return [z[k] for z in T]
def coder(T,piv):
    """triangles indexes : par point, position 12 bits (pas t), normale octaedrique 2 x 6 bits, couleur 8 bits (palette rgb + code), ombre 8 bits ; indices 16 bits en ecarts. Un champ apres l'autre, octets hauts puis bas"""
    V,C,U,N=[z.reshape(-1,z.shape[-1]) for z in T];lo=V.min(0);t=float(np.ptp(V,axis=0).max());q=np.round((V-lo)/t*4095).astype(np.int64)
    m=C.max(1);h=np.concatenate([np.round(C/np.maximum(m,1e-6)[:,None]*24)*255/24,np.round(U[:,1:]*2)],1).astype(np.uint8);pl,ic=np.unique(h,axis=0,return_inverse=True);ic=ic.ravel()
    if len(pl)>255: raise ValueError(len(pl))
    n=N/(np.abs(N).sum(1)[:,None]+1e-9);s=np.where(n[:,:2]>=0,1,-1);n=np.where(n[:,2:]<0,(1-np.abs(n[:,1::-1]))*s,n[:,:2]);O=np.clip(np.round(n*31)*4+128,0,255).astype(np.int64)
    P=np.concatenate([q,O,ic[:,None],(np.round(m*31)*255/31).astype(np.int64)[:,None]],1);u,i0,ix=np.unique(P,axis=0,return_index=True,return_inverse=True);ix=ix.ravel();ordre=np.full(len(u),-1);k=0
    for i in ix:
        if ordre[i]<0: ordre[i]=k;k+=1
    W=np.empty_like(u);W[ordre]=u;I=ordre[ix].reshape(-1,3);I=I[(I[:,0]!=I[:,1])&(I[:,1]!=I[:,2])&(I[:,0]!=I[:,2])].ravel();dI=np.diff(I,prepend=0)&65535
    d=np.concatenate([pl.ravel(),*[W[:,a]>>8 for a in range(3)],*[W[:,a]&255 for a in range(3)],*[W[:,a] for a in range(3,7)],dI>>8,dI&255]).astype(np.uint8).tobytes()
    return dict(t=round(t/4095,8),o=[round(float(x),4) for x in lo-piv],c=len(pl),n=len(W),i=len(I),d=base64.b64encode(zlib.compress(d,9)).decode())
def fiche(k):
    """-> (siege ou None, maillages)"""
    r={};s=None;pc,g,piv,an=collier(k);r['col']=dict(coder(g,piv),p=pc)
    if 'monte' in C[k]:
        c,S,f,p,G_=selle(k);r['selle']=coder(mailler(G_,c),c.piv);s=dict(p=[round(float(x),3) for x in S-c.piv],e=1,h=round(float(S[1]),3),f=f,j=[round(float(x),3) for x in p])
        if pc[:4]=='neck': s['r']=[pc,*[round(float(x),3) for x in an-piv]]
    return k,s,r
if __name__=='__main__':
    L=sys.argv[1:] or list(C);lire=lambda n:json.load(open(R+n)) if sys.argv[1:] and os.path.exists(R+n) else {};A,B=lire('sieges.json'),lire('harnais.json')
    with Pool(3) as po:
        for k,s,r in po.imap(fiche,L,chunksize=1):
            B[k]=r
            if s: A[k]=s
    for n,x in(('sieges.json',A),('harnais.json',B)): open(R+n,'w').write('{\n'+',\n'.join(json.dumps(k)+':'+json.dumps(x[k],separators=(',',':')) for k in C if k in x)+'\n}\n')
    q=[B[k]['selle']['i']//3 for k in B if 'selle' in B[k]];print(len(A),'montures,',len(B),'colliers ; triangles par selle',int(np.mean(q or [0])),'max',max(q or [0]),'; harnais.json',os.path.getsize(R+'harnais.json')//1024,'Ko')
