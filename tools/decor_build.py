"""constructions (data/builds.json) : gros oeuvre dans les quatre materiaux. Avant = -Z, origine au centre au sol, dimensions exactes.
Chaque planche, pierre, brique ou tole est une forme a part (formes.py) posee sur une ame sombre pleine : les pieces voisines se touchent face contre face, sans jour ni surfaces confondues."""
import os,json
RACINE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
from formes_objets import *
D=json.load(open(RACINE+'/godot/data/builds.json'))
W1=['#8f6038','#9c6b40','#85582f'];W2=['#6d4527','#784d2c','#633e22'];W3=['#c4935a','#cf9f66','#b98850'];FE='#454d56';FE2='#6b7681';ROPE='#d8bd84'
GS=['#8e9399','#9da2a6','#abaeaf','#96928b','#868c94'];SM='#585b60';ST=['#c3c4bf','#b7b9b5','#cdcdc7']
BR=['#b8573b','#a94b33','#c46443','#b04f36'];JT='#d9c6ae'
IR=['#56616d','#606c79','#4c5661'];IL=['#76838f','#808d99','#6c7985'];IS='#343c45';RV='#a5b0ba';CU='#c98550';CU2='#e6ab7c';OR='#dcae3c'
GL='#d6f0f8'
B={}
def bd(f): B[f.__name__]=f;return f
def tn(cols,i): return shade(cols[i%len(cols)],1+.05*((i*7)%3-1)) # teinte d'un element, legerement variee
class P(F):
    """piece : dimensions X,Y,Z ; sub cree un enfant articule (pivot)"""
    def __init__(s,n): super().__init__(n);s.n=n;s.X,s.Y,s.Z=D[n]['size'];s.gs=[s]
    def sub(s,name,piv): g=F(name,piv,s.n);s.gs.append(g);return g
# ------------------------------------------------------------------ appareils
def planches(f,x0,y0,x1,y1,z0,z1,n,cols=W1,seed=0,r=.028,sans='-y+y',veine=True):
    """planches debout, larges et rondes, joints sombres"""
    w=(x1-x0)/n
    for i in range(n):
        c=tn(cols,i*2+seed);x=x0+i*w;f.pave((x,y0,z0),(x+w,y1,z1),c,r,'x',sans=sans)
        if veine and y1-y0>.8: # une ou deux longues veines
            for k in range(1+(i+seed)%2):
                h=(y1-y0)*(.16+.08*((i+k)%2));y=y0+(y1-y0)*((.22,.62)[(i+k+seed)%2]+.04*(i%3));u=x+w*(.34,.66)[(i+k)%2]
                for z,s in((z0,-1),(z1,1)): f.prisme([(u-.012,y-h*.2),(u,y-h*.5),(u+.012,y-h*.2),(u+.012,y+h*.2),(u,y+h*.5),(u-.012,y+h*.2)],z-(.004 if s<0 else .02),z+(.02 if s<0 else .004),shade(c,.74),0,bouts=(s<0,s>0),cote=False)
    return f
def appareil(f,x0,y0,x1,y1,w0,w1,m='pierre',seed=0,h=None,w=None,ax=2,creux=.045,flanc='gdbh',plat=False,reg=False):
    """pierres ou briques sur le plan ax, epaisses de w0 a w1, autour d'une ame de mortier. flanc : bords ou le chant se voit (gauche droite bas haut)"""
    P_=m=='pierre';h=h or(.5 if P_ else .3);w=w or(.68 if P_ else .75);cols,mo=(GS,SM) if P_ else (BR,JT);g,r=(.012,.04) if P_ else (.013,.032);rs=np.random.default_rng(abs(seed)+5);nr=max(1,round((y1-y0)/h));H=(y1-y0)/nr
    e=.003;pm={2:(0,1,2),1:(0,2,1),0:(2,1,0)}[ax];lo,hi=[0]*3,[0]*3
    for i,(a,b) in zip(pm,((x0+e*('g' in flanc),x1-e*('d' in flanc)),(y0+e*('b' in flanc),y1-e*('h' in flanc)),(w0+creux,w1-creux))): lo[i],hi[i]=a,b
    f.pave(lo,hi,mo,0);Y=[y0+H*i for i in range(nr+1)]
    if P_ and not reg: Y=[y0]+[y+rs.uniform(-.1,.1)*H for y in Y[1:-1]]+[y1]
    for j in range(nr):
        L=x1-x0;nc=max(1,round(L/w))
        if P_ and not reg: q=np.cumsum(rs.uniform(.72,1.3,nc+(j%2 if nc>1 else 0)));X=[x0]+[x0+L*k/q[-1] for k in q]
        else: W=L/nc;X=[x0+W*k for k in range(nc+1)] if j%2==0 or nc<2 and L<w*.8 else [x0]+[x0+W*(k+.5) for k in range(nc)]+[x1]
        for k in range(len(X)-1):
            G_,D_,B_,H_=k==0,k==len(X)-2,j==0,j==nr-1;a,b,c,d=X[k]+(0 if G_ else g),X[k+1]-(0 if D_ else g),Y[j]+(0 if B_ else g),Y[j+1]-(0 if H_ else g);s=min(b-a,d-c);t=(lambda:rs.uniform(.11,.26)*s) if P_ else (lambda:.13*s);p=[]
            for (x,y),(ux,uy),(vx,vy) in(((a,c),(0,1),(1,0)),((b,c),(-1,0),(0,1)),((b,d),(0,-1),(-1,0)),((a,d),(1,0),(0,-1))): p+=[(x+ux*t(),y+uy*t()),(x+vx*t()*1.2,y+vy*t()*1.2)]
            v=0 if plat else rs.uniform(0,.016);cc=G_ and 'g' in flanc or D_ and 'd' in flanc or B_ and 'b' in flanc or H_ and 'h' in flanc
            f.prisme(p,w0+v,w1-v,tn(cols,int(rs.integers(60))),r,ax=ax,cote=cc,lisse=70)
    return f
def rivets(f,L,z,r=.026,c=RV):
    """rivets ronds sur les deux faces d'une piece de demi-epaisseur z"""
    for x,y in L:
        for s in(-1,1): f.clou((x,y,s*(z-.014)),(0,0,s),r,c,.014)
    return f
def poutrelle(f,x0,y0,x1,y1,z,c=IR[1],pas=.5,r=.022,rv=True):
    f.pave((x0,y0,-z),(x1,y1,z),c,r)
    if rv: h=x1-x0>y1-y0;L=(x1-x0) if h else (y1-y0);n=max(1,round(L/pas));rivets(f,[((x0+L*(k+.5)/n,(y0+y1)/2) if h else ((x0+x1)/2,y0+L*(k+.5)/n)) for k in range(n)],z+.014-.003)
    return f
def biais(f,a,b,w,z0,z1,c,r=.02,ax=2):
    """barre en biais de largeur w, bouts coupes d'equerre"""
    a,b=np.array(a,float),np.array(b,float);d=(b-a)/np.linalg.norm(b-a);n=np.array([-d[1],d[0]])*w/2;return f.prisme([a-n,b-n,b+n,a+n],z0,z1,c,r,ax=ax)
# ------------------------------------------------------------------ murs
def bati(f,H,z=.125,mil=True,x=1.5,l=.2,bas=True):
    """cadre de poutres : montants, sabliere, seuil, traverse"""
    for s in(-1,1): f.pave((s*x,0,-z),(s*(x-l),H,z),tn(W2,s+1),.035)
    q=x-l
    if bas: f.pave((-q,0,-z+.01),(q,.2,z-.01),W2[1],.035,sans='-x+x')
    f.pave((-q,H-.2,-z+.01),(q,H,z-.01),W2[1],.035,sans='-x+x')
    if mil: f.pave((-q,H/2-.09,-z+.02),(q,H/2+.09,z-.02),W2[0],.03,sans='-x+x')
    for sx in(-1,1):
        for y in(.1,H-.1)+((H/2,) if mil else ()): rivets(f,[(sx*(x-l/2),y)],z+.011-.003,.03,FE)
    return f
def tole(f,x0,y0,x1,y1,z,i=0,c=IR): return f.pave((x0,y0,-z),(x1,y1,z),tn(c,i),.03,'xy',IS)
def blindage(f,x0,y0,x1,y1,nx,ny,z=.085,c=IR,seed=0):
    w,h=(x1-x0)/nx,(y1-y0)/ny
    for i in range(nx):
        for j in range(ny): tole(f,x0+w*i,y0+h*j,x0+w*(i+1),y0+h*(j+1),z,i*2+j*3+seed,c)
    return f
def croix(f,x0,y0,x1,y1,z,w=.11):
    for a,b,k in(((x0,y0),(x1,y1),0),((x0,y1),(x1,y0),1)): biais(f,a,b,w,-z+.006*k,z-.006*k,IL[k],.02)
    m=((x0+x1)/2,(y0+y1)/2);f.prisme(disque(.13,8,m,a0=.39),-z-.012,z+.012,IL[1],.02);return rivets(f,[m],z+.02,.035)
def mur(f,m,H=3,cap=False):
    e=f.Z/2
    if m=='bois': bati(f,H);planches(f,-1.34,.13,1.34,H-.13,-.075,.075,6)
    elif m=='fer':
        bati_fer(f,H);blindage(f,-1.36,.13,1.36,H-.13,2,2 if H>2 else 1)
        if H>2: f.pave((-1.3,H/2-.09,-.115),(1.3,H/2+.09,.115),IR[1],.022,sans='-x+x');rivets(f,[(x,H/2) for x in(-.98,-.33,.33,.98)],.125)
        for s in(-1,1): croix(f,s*.65-.6,(1.62 if H>2 else .22),s*.65+.6,(2.78 if H>2 else 1.28),.105)
        if H>2: rivets(f,[(s*.65+a,b) for s in(-1,1) for a in(-.55,.55) for b in(.28,1.3)],.096,.03)
    else:
        t=.22 if cap else 0;appareil(f,-1.5,0,1.5,H-t,-e+(.03 if cap else 0),e-(.03 if cap else 0),m,seed=len(m)*3+int(H*2),flanc='gdb' if cap else 'gdbh')
        if cap: couronne(f,-1.5,1.5,H-t,H,e,3)
    return f
def bati_fer(f,H,z=.125,l=.16,bas=True):
    for s in(-1,1): poutrelle(f,*sorted((s*1.5,s*(1.5-l)))[:1],0,sorted((s*1.5,s*(1.5-l)))[1],H,z,IR[1],.75)
    for y in((0,H-l) if bas else (H-l,)): poutrelle(f,-1.5+l,y,1.5-l,y+l,z-.008,IR[1],.65)
    return f
def couronne(f,x0,x1,y0,y1,e,n,c=ST,seed=0):
    """rang de grandes pierres claires"""
    w=(x1-x0)/n;f.pave((x0+.003,y0-.02,-e+.05),(x1-.003,y1-.045,e-.05),SM,0)
    for i in range(n): f.pave((x0+w*i,y0,-e),(x0+w*(i+1),y1,e),tn(c,i+seed),.035,'x',SM)
    return f
for _m in('bois','pierre','brique','fer'): B['mur_'+_m]=lambda f,m=_m:mur(f,m);B['mur_bas_'+_m]=lambda f,m=_m:mur(f,m,1.5,m in('pierre','brique'))
# ------------------------------------------------------------------ murs perces : baie x0..x1, y0..y1
def perce(f,m,x,y0,y1,seed=0,li=.3,ja=.2):
    """mur autour d'une baie de demi-largeur x ; ja, li : largeur du chainage clair et du linteau (pierre, brique)"""
    e=f.Z/2
    if m=='bois':
        bati(f,3,mil=False,bas=y0>0)
        if y0>.5: planches(f,-1.34,.13,1.34,y0,-.075,.075,6)
        n=2 if x<.9 else 1
        for s in(-1,1): a,b=sorted((s*x,s*1.34));planches(f,a,max(y0,.0) if y0<.5 else y0,b,2.87,-.075,.075,n,seed=s+1)
        if y1<2.75: planches(f,-x,y1,x,2.87,-.075,.075,3 if x<.9 else 5,seed=1,veine=False)
    elif m=='fer':
        bati_fer(f,3,bas=y0>0)
        if y0>.5: blindage(f,-1.35,.15,1.35,y0,2,1)
        for s in(-1,1): a,b=sorted((s*x,s*1.35));blindage(f,a,y0,b,2.85,1,3 if y0<.5 else 2,seed=s+1)
        if y1<2.8: blindage(f,-x,y1,x,2.85,1 if x<.9 else 2,1,seed=2)
    else:
        X=x+ja;k=-.02 if y0>.5 else .004;c=SM if m=='pierre' else JT;z=e-.05 # ame de mortier du chainage : elle mord derriere le cadre d'une fenetre
        for s in(-1,1): p,q=sorted((s*(x+k),s*(X+.02)));f.pave((p,y0 if y0>.5 else 0,-z),(q,y1+.02,z),c,0)
        f.pave((-X,y1+k,-z),(X,min(2.95,y1+li-.05),z),c,0)
        if y0>.5: appareil(f,-1.5,0,1.5,y0,-e,e,m,seed+3)
        b=y0 if y0>.5 else 0
        for s in(-1,1):
            a,c=sorted((s*X,s*1.5))
            if c-a>.05: appareil(f,a,b,c,y1,-e,e,m,seed+s+7,w=.42 if m=='pierre' else .5,flanc='gdbh' if b==0 else 'gd')
            n=max(2,round((y1-b)/.42));h=(y1-b)/n
            for i in range(n): k=.06*(i%2)*(1 if c-a>.05 else 0);t=.007 if k else 0;p,q=sorted((s*x,s*(X+k)));f.pave((p,b+h*i,-e-t),(q,b+h*(i+1),e+t),tn(ST,i+s),.035,'y',SM)
        if y1+li<2.95: appareil(f,-1.5,y1+li,1.5,3,-e,e,m,seed+11)
        for s in(-1,1):
            a,c=sorted((s*(X+.08),s*1.5))
            if c-a>.05: appareil(f,a,y1,c,min(3,y1+li),-e,e,m,seed+s+17,w=.42 if m=='pierre' else .5,flanc='gdh')
        voussoirs(f,min(1.5,X+.08),y1,min(3,y1+li),e)
    if m in('bois','fer') and y0>.5: # couvre-joints noyes derriere l'encadrement
        c=W2[2] if m=='bois' else IR[2];z=.055
        for y in(y0,y1): f.pave((-1.31,y-.03,-z),(1.31,y+.03,z),c,0,sans='-x+x')
        for s in(-1,1): f.pave((s*x-.03,y0,-z),(s*x+.03,2.85,z),c,0,sans='-y+y')
    return f
def voussoirs(f,x,y0,y1,e,n=5,fl=0,xb=None):
    """linteau de claveaux clairs, clef au milieu ; fl : fleche du dessous"""
    if x>1: n=7
    xb=x if xb is None else xb;b=np.linspace(-1,1,n+1);h=lambda t:y0+fl*math.sqrt(max(0,1-min(1,abs(t)*x/xb)**2))
    for i in range(n):
        k=abs(i-n//2);a,c=b[i],b[i+1];d=.05*x/1.2;f.prisme([(a*(x-d) if i else -x,h(a)),(c*(x-d) if i<n-1 else x,h(c)),(c*x,y1),(a*x,y1)],-e,e,shade(ST[2],1.06) if k==0 else tn(ST,k),.035)
    return f
ICO=[False] # vrai pendant le rendu des icones
def vitre(f,x0,y0,x1,y1,z,nx,ny,c,l=.05,e=.03,r=.012):
    """petits bois et reflets en biais"""
    if ICO[0]: f.pave((x0,y0,z-.002),(x1,y1,z+.002),'#7cc4e4',0) # sans vitre pleine, la baie d'une icone laisserait voir la case
    for i in range(1,nx): x=x0+(x1-x0)*i/nx;f.pave((x-l/2,y0,z-e),(x+l/2,y1,z+e),c,r,sans='-y+y')
    for i in range(1,ny): y=y0+(y1-y0)*i/ny;f.pave((x0,y-l/2,z-e*.8),(x1,y+l/2,z+e*.8),c,r,sans='-x+x')
    w,h=(x1-x0)/nx,(y1-y0)/ny
    for i in range(nx):
        for j in range(ny):
            if (i+j)%2==0: continue
            u,v=x0+w*i,y0+h*j;m=min(w,h)
            for k,(o,g) in enumerate(((.18,.13),(.42,.07))): f.prisme([(u+m*o,v+m*.12),(u+m*(o+g),v+m*.12),(u+m*(o+g+.42),v+m*.9),(u+m*(o+.42),v+m*.9)],z-.004,z+.004,[GL,'#b4dfee'][k],0)
    return f
def cadre(f,x,y0,y1,l,z0,z1,c,r=.025,bas=True,cb=None):
    """encadrement : montants a l'exterieur de la baie x, y0..y1"""
    for s in(-1,1): a,b=sorted((s*x,s*(x+l)));f.pave((a,y0,z0),(b,y1,z1),c,r)
    f.pave((-x-l,y1,z0),(x+l,y1+l,z1),c,r)
    if bas: f.pave((-x-l-.05,y0-l,z0-.0),(x+l+.05,y0,z1),cb or c,r)
    return f
def fenetre(f,m):
    e=f.Z/2;x,y0,y1=.6,1.1,2.2
    if m=='bois': perce(f,m,.68,1.0,2.3);cadre(f,x,y0,y1,.12,-.125,.125,W3[0]);vitre(f,-x,y0,x,y1,0,2,2,W3[1])
    elif m=='fer': perce(f,m,.7,1.0,2.3);cadre(f,x,y0,y1,.12,-.12,.12,IL[0]);vitre(f,-x,y0,x,y1,0,3,2,IL[1]);rivets(f,[(s*.66,y) for s in(-1,1) for y in(1.05,1.65,2.26)]+[(s*.95,.55) for s in(-1,1)],.13)
    else:
        perce(f,m,x,1.1,y1,seed=2,li=.32);f.pave((-.86,.96,-e-.012),(.86,1.112,e+.012),ST[2],.035);c=W3[1] if m=='pierre' else '#e8dfc8';cadre(f,x-.09,1.19,y1-.09,.09,-.07,.07,c,.02,cb=c);vitre(f,-x+.09,1.19,x-.09,y1-.09,0,2,2,c)
    return f
B['mur_fenetre']=lambda f:fenetre(f,'bois')
for _m in('pierre','brique','fer'): B['fenetre_'+_m]=lambda f,m=_m:fenetre(f,m)
def battant(g,x0,x1,y0,y1,z,cols,n,fer=FE,bar=W2[1],s=1,echarpe=True,ph=()):
    """vantail de planches, barres et ecarpe de bois, pentures de fer du cote de la charniere (s=1 : a gauche)"""
    planches(g,x0,y0,x1,y1,-z,z,n,cols,2,.028,sans='',veine=False);t=.035;H=y1-y0;B_=[y0+.16,y1-.34]
    for y in B_:
        g.pave((x0+.03,y,-z-t),(x1-.03,y+.18,z+t),bar,.02);a,b=sorted(((x0 if s>0 else x1),(x0+(x1-x0)*.72 if s>0 else x1-(x1-x0)*.72)));g.pave((a,y+.055,-z-t-.012),(b,y+.125,z+t+.012),fer,.012);rivets(g,[(a+(b-a)*k,y+.09) for k in(.2,.5,.8)],z+t+.022,.022,RV)
    if echarpe: a,b=((x0+.12,B_[0]+.17),(x1-.12,B_[1]+.02)) if s>0 else ((x1-.12,B_[0]+.17),(x0+.12,B_[1]+.02));biais(g,a,b,.15,-z-t+.006,z+t-.006,bar,.02)
    return g
def anneau_porte(g,x,y,z,c=OR):
    for s in(-1,1): g.clou((x,y,s*z),(0,0,s),.045,c,.03,8);g.anneau((x,y-.06,s*(z+.025)),.055,.014,c,10,5,(0,0,1))
def porte(f,m):
    e=f.Z/2;x,y1=.6,2.15
    if m=='bois': perce(f,m,.68,0,2.25);cadre(f,x,0,y1,.12,-.125,.125,W2[2],.03,False)
    elif m=='fer': perce(f,m,.7,0,2.25);cadre(f,x,0,y1,.12,-.125,.125,IL[0],.022,False);rivets(f,[(s*.66,y) for s in(-1,1) for y in(.2,.8,1.4,2.0)]+[(s*x,2.21) for s in(-1,1) for x in(.2,)],.135)
    else: perce(f,m,x,0,y1,seed=4,li=.36)
    f.pave((-x,0,-e+.01),(x,.05,e-.01),dict(bois=W2[0],fer=IR[2]).get(m,ST[1]),.015,sans='-x+x');g=f.sub('porte',(-x,0,0))
    if m=='fer':
        g.pave((-x+.005,.055,-.07),(x-.005,y1-.005,.07),IL[1],.03)
        for y in(.2,1.05,1.86): g.pave((-x+.02,y,-.095),(x-.02,y+.13,.095),IR[2],.02);rivets(g,[(a,y+.065) for a in(-.42,0,.42)],.105)
        for s in(-1,1): g.prisme(rond(rect(-.24,1.36,.24,1.68),.05),s*.066,s*.082,IS,.01);[g.pave((a-.022,1.36,s*.08),(a+.022,1.68,s*.1),RV,.01) for a in(-.12,0,.12)]
        anneau_porte(g,.42,.92,.07,CU)
    else:
        battant(g,-x+.005,x-.005,.055,y1-.005,.06,W3 if m=='bois' else W1,3,echarpe=False);anneau_porte(g,.42,1.12,.06)
        for s in(-1,1): g.prisme(rond(rect(-.16,1.42,.16,1.68),.05),s*.056,s*.075,W2[2],.012);[g.pave((a-.02,1.43,s*.07),(a+.02,1.67,s*.09),FE2,.01) for a in(-.06,.06)]
    return f
B['mur_porte']=lambda f:porte(f,'bois');B['mur_pierre_porte']=lambda f:porte(f,'pierre');B['porte_brique']=lambda f:porte(f,'brique');B['porte_fer']=lambda f:porte(f,'fer')
def portique(f,m,fl=0):
    """baie de 2,2 x 2,6 m : piliers de 0,4 m et linteau"""
    e=f.Z/2;x=1.1
    if m=='bois':
        for s in(-1,1): f.pave((s*1.5,0,-e),(s*x,3,e),W1[1],.05)
        f.pave((-x,2.6,-e+.01),(x,3,e-.01),W2[1],.05,sans='-x+x');rivets(f,[(s*1.3,y) for s in(-1,1) for y in(2.72,2.88)]+[(a,2.8) for a in(-.7,0,.7)],e+.009,.035,FE)
    elif m=='fer':
        for s in(-1,1):
            for a in(1.5,1.2): poutrelle(f,*sorted((s*a,s*(a-.1)))[:1],0,sorted((s*a,s*(a-.1)))[1],3,e,IR[1],1.,rv=False)
            f.pave((s*1.41,0,-.03),(s*1.19,3,.03),IR[2],0);
            for i in range(5): y=.12+i*.5;p=((s*1.4,y),(s*1.2,y+.42));p=p if i%2 else ((p[0][0],p[1][1]),(p[1][0],p[0][1]));biais(f,*p,.07,-e+.02,e-.02,IL[1],.015)
            f.pave((s*1.5,0,-e),(s*x,.1,e),IL[0],.02)
        f.pave((-x,2.6,-e),(x,2.7,e),IR[1],.022,sans='-x+x');f.pave((-x,2.9,-e),(x,3,e),IR[1],.022,sans='-x+x');f.pave((-x,2.68,-.03),(x,2.92,.03),IR[2],0)
        for i in range(6): a=-x+i*x/3;biais(f,*(((a+.04,2.69),(a+x/3-.04,2.91)) if i%2 else ((a+.04,2.91),(a+x/3-.04,2.69))),.06,-e+.02,e-.02,IL[1],.015)
        rivets(f,[(s*a,y) for s in(-1,1) for a in(1.45,1.15) for y in(.05,2.8)],e+.011,.026)
    else:
        for s in(-1,1): a,b=sorted((s*x,s*1.5));appareil(f,a,0,b,2.6,-e,e,m,3+s,h=.43 if m=='pierre' else .26,w=.44 if m=='pierre' else .4,reg=True) if m=='brique' else [f.pave((a,i*.52,-e),(b,(i+1)*.52,e),tn(ST if i%2 else GS,i+s),.045,'y',SM) for i in range(5)]
        voussoirs(f,1.5,2.6,3,e,7,fl,x)
    return f
def portail(f,m):
    portique(f,m);x=1.1;y0,y1=.05,2.595
    for nm,s in(('porte_g',1),('porte_d',-1)):
        g=f.sub(nm,(-s*x,0,0));a,b=sorted((-s*(x-.005),-s*.004));u=-s*.17
        if m=='fer':
            blindage(g,a,y0,b,y1,1,2,.05,IL,s)
            for y in(y0,1.24,y1-.17): g.pave((a+.01,y,-.09),(b-.01,y+.17,.09),IR[2],.02);rivets(g,[(a+(b-a)*k,y+.085) for k in(.2,.8)],.1)
            croix(g,a+.14,.3,b-.14,1.16,.07,.09)
            for q in range(4): xx=a+(b-a)*(q+1)/5;g.pave((xx-.03,1.55,-.075),(xx+.03,2.3,.075),IS,.012)
            anneau_porte(g,u,1.33,.09,CU)
        else: battant(g,a,b,y0,y1,.055,W3 if m=='bois' else W1,3,bar=W2[1] if m=='bois' else W2[0],s=s);anneau_porte(g,u,1.25,.055)
    return f
for _m in('bois','pierre','brique','fer'): B['arche_'+_m]=lambda f,m=_m:portique(f,m,.13);B['portail_'+_m]=lambda f,m=_m:portail(f,m)
# ------------------------------------------------------------------ piliers et garde-corps
@bd
def pilier_bois(f):
    f.prisme(rond(rect(-.15,-.15,.15,.15),.05,1),.1,2.9,W1[1],0,ax=1,bouts=(0,0),lisse=50)
    for y0,y1 in((0,.28),(2.72,3)): f.pave((-.2,y0,-.2),(.2,y1,.2),W2[1],.035)
    for y in(.42,2.5): f.prisme(rond(rect(-.165,-.165,.165,.165),.05,1),y,y+.09,FE,.012,ax=1)
@bd
def pilier_pierre(f):
    f.pave((-.15,.05,-.15),(.15,2.95,.15),SM,0);n=6;h=2.5/n
    for i in range(n): a=.012*(i%2);f.pave((-.18+a,.25+h*i,-.18+a),(.18-a,.25+h*(i+1),.18-a),tn(GS,i*3),.045)
    for y0,y1 in((0,.25),(2.75,3)): f.pave((-.2,y0,-.2),(.2,y1,.2),ST[2],.04)
@bd
def pilier_brique(f):
    f.pave((-.145,.05,-.145),(.145,2.95,.145),JT,0);n=10;h=2.5/n
    for i in range(n):
        y=.25+h*i;g=.01
        for s in(-1,1): f.pave(*(((s*.17,y+g,-.17),(s*g*.5,y+h-g,.17)) if i%2 else ((-.17,y+g,s*.17),(.17,y+h-g,s*g*.5))),tn(BR,i*2+s),.028)
    for y0,y1 in((0,.25),(2.75,3)): f.pave((-.2,y0,-.2),(.2,y1,.2),ST[2],.04)
@bd
def pilier_fer(f):
    for s in(-1,1): f.pave((-.18,.05,s*.18),(.18,2.95,s*.1),IR[1],.02)
    f.pave((-.05,.05,-.12),(.05,2.95,.12),IR[2],0,sans='-y+y-z+z')
    for y0,y1 in((0,.14),(2.86,3)): f.pave((-.2,y0,-.2),(.2,y1,.2),IL[0],.025)
    for y in(.98,1.92): f.pave((-.165,y,-.12),(.165,y+.1,.12),IL[1],.015)
    rivets(f,[(s*.12,y) for s in(-1,1) for y in(.3,1.03,1.97,2.7)],.19,.028)
def balustre(f,x,y0,y1,r,c,n=8): h=y1-y0;return f.tour((x,y0,0),[(.62*r,0),(.7*r,.1*h),(r,.3*h),(.8*r,.48*h),(.45*r,.62*h),(.5*r,.74*h),(.72*r,.86*h),(.62*r,h)],c,n,angle=70)
def garde(f,m):
    Y,e=1.1,f.Z/2
    if m=='bois':
        for x0 in(-1.5,-.1,1.3): f.pave((x0,0,-e),(x0+.2,Y,e),W2[1],.035)
        for a,b in((-1.3,-.1),(.1,1.3)):
            f.pave((a,.12,-.075),(b,.26,.075),W1[0],.025,sans='-x+x');f.pave((a,.92,-.11),(b,1.08,.11),W3[1],.035,sans='-x+x')
            for i in range(4): balustre(f,a+(b-a)*(i+.5)/4,.25,.93,.07,W3[(i*2)%3])
    elif m=='pierre':
        f.pave((-1.5,0,-e),(1.5,.16,e),ST[1],.03);couronne(f,-1.5,1.5,.92,Y,e,2)
        for x0 in(-1.5,-.12,1.26): f.pave((x0,.15,-e+.02),(x0+.24,.93,e-.02),ST[0],.03,sans='-y+y')
        for a,b in((-1.26,-.12),(.12,1.26)): [balustre(f,a+(b-a)*(i+.5)/3,.15,.93,.115,ST[2],9) for i in range(3)]
    elif m=='brique':
        couronne(f,-1.5,1.5,.9,Y,e,3);f.pave((-1.5,0,-e),(1.5,.14,e),ST[1],.03)
        for x0 in(-1.5,-.18,1.14): appareil(f,x0,.14,x0+.36,.9,-e+.02,e-.02,'brique',int(x0*9)+20,h=.19,w=.36,flanc='gd')
        for a,b in((-1.14,-.18),(.18,1.14)): # claustra de briques en quinconce
            w=(b-a)/4;h=.76/3
            for j in range(3):
                for i in range(4 if j%2 else 3): x=a+w*(i+(.5 if j%2 else 1));f.pave((max(a,x-w*.36),.14+h*j,-.1),(min(b,x+w*.36),.14+h*(j+1),.1),tn(BR,i+j*3),.028,'y',shade(BR[1],.6))
    else:
        for x0 in(-1.5,-.08,1.34): poutrelle(f,x0,0,x0+.16,Y,e,IR[1],.55)
        for a,b in((-1.34,-.08),(.08,1.34)):
            f.pave((a,.95,-.1),(b,1.08,.1),IL[0],.022,sans='-x+x');f.pave((a,.1,-.07),(b,.2,.07),IR[1],.02,sans='-x+x');f.pave((a,.74,-.045),(b,.81,.045),IR[1],.012,sans='-x+x')
            for i in range(6): x=a+(b-a)*(i+.5)/6;f.cap((x,.18,0),(x,.96,0),.026,None,IL[1],6,bouts='plat')
            for i in range(3): x=a+(b-a)*(i+.5)/3;f.prisme([(x-.085,.88),(x,.81),(x+.085,.88),(x,.95)],-.05,.05,CU,.012)
    return f
for _m in('bois','pierre','brique','fer'): B['garde_'+_m]=lambda f,m=_m:garde(f,m)
# ------------------------------------------------------------------ sols et trappes
T_=.6 # demi-ouverture d'une trappe
def solives(f,c,z=(-1.38,0,1.38),x=1.5,h=.055,l=.1,trou=False):
    for q in z:
        for a,b in(((-x,-T_),(T_,x)) if trou and abs(q)<T_+l else ((-x,x),)): f.pave((a,0,q-l),(b,h,q+l),c,.015,sans='+y')
def lames(f,R,trou=None):
    """rangs de planches le long de x, joints de bout decales"""
    for i,(a,b) in enumerate(zip(R,R[1:])):
        L=[-1.5,(.55,-.6,.1,-.35,.7)[i%5],1.5]
        S=list(zip(L,L[1:])) if trou is None or a>=trou-1e-6 or b<=-trou+1e-6 else [(-1.5,-trou),(trou,1.5)]
        for k,(u,v) in enumerate(S):
            c=tn(W3,i*3+k*2);f.pave((u,.05,a),(v,.2,b),c,.026,'xz')
            if v-u>1: x=u+(v-u)*(.3+.4*((i+k)%2));z=a+(b-a)*(.35+.3*(i%2));f.prisme(rond([(x-.22,z),(x,z-.018),(x+.22,z),(x,z+.018)],.03,1),.19,.2035,shade(c,.78),0,ax=1,bouts=(0,1),cote=False)
            for x in(u+.09,v-.09): f.clou((x,.197,(a+b)/2),(0,1,0),.026,FE,.008)
def sol(f,m,trou=False):
    e=1.5;t=T_+.14;c={'bois':shade(W3[2],.8),'pierre':SM,'brique':JT,'fer':IR[2]}[m];l=.055
    for s in(-1,1): # lisiere pleine sous le pied des murs : les creux entre lames ou dalles n'y laissent pas passer le jour
        for a,b in(((-e+.003,s*(e-l)),(e-.003,s*(e-.003))),((s*(e-l),-e+l),(s*(e-.003),e-l))): f.pave((a[0],.06,min(a[1],b[1])),(b[0],.1985,max(a[1],b[1])),c,0) if a[0]<b[0] else f.pave((b[0],.06,a[1]),(a[0],.1985,b[1]),c,0)
    if m=='bois':
        f.pave((-e+.003,.06,-e+.003),(e-.003,.13,e-.003),W2[2],0) if not trou else None;solives(f,W2[1],trou=trou);lames(f,[-1.5,-.9,-.3,.3,.9,1.5] if not trou else [-1.5,-1.12,-t,-T_+.6,t,1.12,1.5],t if trou else None)
    elif m in('pierre','brique'):
        c=.04
        if not trou:
            if m=='pierre': appareil(f,-e,-e,e,e,0,.2,'pierre',3,.75,.8,1,c,plat=True)
            else:
                f.pave((-e+.003,c,-e+.003),(e-.003,.2-c,e-.003),JT,0)
                for i in range(4):
                    for j in range(4):
                        for k in(0,1): x,z=-e+i*.75,-e+j*.75;a=(x,z+.375*k,x+.75,z+.375*(k+1)) if (i+j)%2 else (x+.375*k,z,x+.375*(k+1),z+.75);dalle(f,a,tn(BR,i*5+j*3+k*2))
        else:
            for x0,z0,x1,z1 in((-e,-e,e,-t),(-e,t,e,e),(-e,-t,-t,t),(t,-t,e,t)):
                if m=='pierre': appareil(f,x0,z0,x1,z1,0,.2,m,int(9+x0*3+z0*7),.75,.76,1,c,plat=True)
                else:
                    f.pave((x0+.003,c,z0+.003),(x1-.003,.2-c,z1-.003),JT,0);n,l=round((x1-x0)/.375),round((z1-z0)/.75) if x1-x0<1 else 1
                    if x1-x0<1: n,l=1,4
                    else: n,l=8,1
                    for i in range(n):
                        for j in range(l): dalle(f,(x0+(x1-x0)*i/n,z0+(z1-z0)*j/l,x0+(x1-x0)*(i+1)/n,z0+(z1-z0)*(j+1)/l),tn(BR,i*3+j*5))
    else:
        solives(f,IR[2],trou=trou);R=[(-e,-e,0,0),(0,-e,e,0),(-e,0,0,e),(0,0,e,e)] if not trou else [(-e,-e,0,-t),(0,-e,e,-t),(-e,t,0,e),(0,t,e,e),(-e,-t,-t,t),(t,-t,e,t)]
        for i,(x0,z0,x1,z1) in enumerate(R):
            f.pave((x0,.05,z0),(x1,.2,z1),tn(IR,i*2+1),.026,'xz',IS);w,l=x1-x0,z1-z0;larmes(f,x0+.12,z0+.12,x1-.12,z1-.12,.2,max(2,round(w/.36)),max(2,round(l/.36)));[f.clou((x,.197,z),(0,1,0),.026,RV,.008) for x in(x0+.08,x1-.08) for z in(z0+.08,z1-.08)]
    if trou:
        c={'bois':W2[0],'fer':IL[0]}.get(m,ST[1])
        for s in(-1,1): f.pave((-t,0,s*T_),(t,.2,s*t),c,.022);f.pave((s*T_,0,-T_),(s*t,.2,T_),c,.022,sans='-z+z')
    return f
def dalle(f,a,c): x0,z0,x1,z1=a;g=.012;return f.prisme(rond(rect(x0+g*(x0>-1.5),z0+g*(z0>-1.5),x1-g*(x1<1.5),z1-g*(z1<1.5)),.035,1),0,.2,c,.03,ax=1,lisse=70)
def larmes(f,x0,z0,x1,z1,y,nx,nz,c=IL[1]):
    """tole larmee : grosses larmes croisees"""
    for i in range(nx):
        for j in range(nz):
            x,z=x0+(x1-x0)*(i+.5)/nx,z0+(z1-z0)*(j+.5)/nz;s=1 if (i+j)%2 else -1;d=np.array([.075,.075*s]);n=np.array([-d[1],d[0]])*.3;m=np.array([x,z]);f.prisme([m-d,m+n,m+d,m-n],y-.02,y+.006,c,.006,ri=.012,ax=1,bouts=(0,1),cote=False)
def trappe(f,m):
    """vantail « porte » articule sur l'arete arriere haute (y=0,2 z=+0,6 ; s'ouvre par rotation.x positive)"""
    sol(f,m,True);g=f.sub('porte',(0,.2,T_));q=T_-.008
    if m=='fer': g.pave((-q,.08,-q),(q,.2,q),IL[1],.026);larmes(g,-.42,-.3,.42,.45,.2,3,3,RV);[g.pave((s*.5,.04,-.5),(s*.38,.09,.5),IR[2],.015) for s in(-1,1)]
    elif m=='pierre': g.pave((-q,.05,-q),(q,.14,q),W1[2],.02);[g.pave((-q+.05,.01,z),(q-.05,.06,z+.12),FE2,.015) for z in(-.4,.3)];[g.prisme(rond(rect(*a),.06,1),.12,.2,tn(GS,i*2+1),.028,ax=1,bouts=(0,1)) for i,a in enumerate(((-.55,-.55,.1,-.02),(.12,-.55,.55,-.02),(-.55,.0,-.12,.55),(-.1,.0,.55,.55)))]
    else:
        for i in range(3): w=2*q/3;g.pave((-q+w*i,.09,-q),(-q+w*(i+1),.185,q),tn(W3 if m=='bois' else W1,i),.024,'x')
        for z in(-.42,.3): g.pave((-q+.01,.17,z),(q-.01,.2,z+.13),FE,.012);[g.clou((x,.197,z+.065),(0,1,0),.026,RV,.006) for x in(-.4,0,.4)]
        for z in(-.4,.3): g.pave((-q+.05,.04,z),(q-.05,.1,z+.12),W2[1],.015)
    for x in(-.35,.35): g.cap((x-.09,.17,q-.03),(x+.09,.17,q-.03),.028,None,FE2,6)
    g.anneau((0,.2,-.42 if m!='bois' else -.2),.07,.016,CU if m=='fer' else OR,10,5,(0,1,0))
for _m in('bois','pierre','brique','fer'): B['sol_'+_m]=lambda f,m=_m:sol(f,m);B['trappe_'+_m]=lambda f,m=_m:trappe(f,m)
# ------------------------------------------------------------------ escaliers : 12 marches de 25 cm, montee de -Z vers +Z
def escalier(f,m):
    N=12;h=.25;Q=[(-1.5,0),(-1.05,0),(1.5,2.55),(1.5,3),(1.25,3),(-1.5,.25)];cz=lambda i:(-1.5+h*i,min(1.5,-1.5+h*(i+1)+.04))
    if m in('bois','fer'):
        W=m=='bois';c,l=(W2[1],.2) if W else (IR[1],.16)
        for s in(-1,1):
            f.prisme(Q,*sorted((s*1.5,s*(1.5-l))),c,.035 if W else .02,ax=0)
            for z,y in((1.28,2.4),(-.12,1.0)): f.pave((s*1.48,0,z),(s*(1.52-l),y,z+.2),W2[0] if W else IR[2],.03)
            if not W: [f.clou((s*1.488,h*k+.28,-1.5+h*k+.24),(s,0,0),.03,RV,.012) for k in range(0,11,2)]
        for i in range(N):
            z0,z1=cz(i);y=h*(i+1);x=1.5-l+.01;f.pave((-x,y-.085,z0),(x,y,z1),tn(W3,i*2) if W else tn(IL,i),.026 if W else .018,sans='-x+x');f.pave((-x,y-h+.0,z0+.07),(x,y-.08,z0+.11),tn(W1,i) if W else IR[2],0,sans='-x+x-y+y')
            if not W: larmes(f,-x+.1,z0+.05,x-.1,z1-.06,y,5,1,RV)
        f.pave((-1.3,2.25,1.3),(1.3,2.42,1.46),W2[2] if W else IR[2],.02,sans='-x+x')
    else:
        S=m=='pierre';f.prisme([(-1.5+.02,.0),(-.75,0),(1.47,2.22),(1.47,2.7),(1.2,2.7)],-1.4,1.4,SM if S else shade(JT,.8),0,ax=0)
        for i in range(N):
            z0,z1=cz(i);y=h*(i+1);b=[-1.5]+([-.45,.6] if i%2 else [-.6,.45])+[1.5]
            if S: [f.pave((u,y-h,z0),(v,y,z1),tn(['#b3b6b6','#a6aaad','#bdbeba','#adaaa3'],i*3+k*5),.04,'x',SM,sans='-y+z') for k,(u,v) in enumerate(zip(b,b[1:]))]
            else: f.pave((-1.5,y-.08,z0),(1.5,y,z1),tn(ST,i),.028);b=np.linspace(-1.5,1.5,5);[f.pave((u,y-h,z0+.025),(v,y-.078,z0+.12),tn(BR,i*3+k),.028,'x',JT,sans='-y+y+z') for k,(u,v) in enumerate(zip(b,b[1:]))]
        for s in(-1,1): # flancs : gros blocs le long de la pente
            n=6
            for k in range(n):
                a,b=-1.25+2.72*k/n,-1.25+2.72*(k+1)/n;g=.008;L=lambda z,d:max(0,z+1.5-d);p=[(a+g,L(a+g,.72)),(b-g,L(b-g,.72)),(b-g,L(b-g,.08)),(a+g,L(a+g,.08))];f.prisme(p,*sorted((s*1.49,s*1.3)),tn(GS if S else BR,k*3+s),.035,ax=0)
            for k in range(4): f.pave((s*1.49,.56*k,1.16),(s*1.16,.56*(k+1),1.49),tn(GS if S else BR,k*5+s+2),.04,'y',SM if S else JT)
    return f
for _m in('bois','pierre','brique','fer'): B['escalier_'+_m]=lambda f,m=_m:escalier(f,m)
# ------------------------------------------------------------------ toits : deux pans a 45 degres, le faitage est un enfant (fabrique.gd l'omet en plein pan)
def pan(f,s,m):
    """un pan, de l'egout (z=s*1,5 y=0) au faite (z=0 y=1,5) ; u = avancee horizontale ; tout s'arrete net a z=0. Six rangs : le motif se raccorde d'un pan au suivant"""
    z=lambda u:s*(1.5-u);S=lambda u0,u1,a0,b0,a1,b1:[(z(u0),u0+a0),(z(u1),u1+a1),(z(u1),u1+b1),(z(u0),u0+b0)]
    Vb,Vc=(IR,IR[2]) if m=='fer' else ([shade(c,.72) for c in W1],W2[2]) if m=='pierre' else (W1,W2[0]) # sous l'ardoise, un lambris sombre : il se devine entre les plaques
    for i in range(3): f.prisme(S(i*.5,(i+1)*.5,0,.05,0,.05),-1.5,1.5,tn(Vb,i),0,ax=0) # sans arrondi : aux jonctions de cases, un coin creux laisserait passer un point de ciel
    for x in(-.75,.75): f.prisme(S(0,1.5,-.12,.0,-.12,.0),x-.07,x+.07,Vc,.02,ax=0,bouts=(1,1))
    f.prisme(S(1.36,1.5,-.1,0,-.1,0),-1.5,1.5,Vc,0,ax=0,bouts=(1,1)) if m!='fer' else None
    n=6 if m!='fer' else 2;p=1.5/n;k0=len(f.L);cach=lambda P_,N:(N[:,1]<-.3)&(N[:,2]*s<.1)|(N[:,2]*s<-.85) # dessous et dos des tuiles
    for i in range(n):
        u0,u1=i*p,(i+1)*p
        if m=='bois' or m=='pierre':
            w=.5 if m=='bois' else .6;c=['#b0583a','#bd6644','#a34e32'] if m=='bois' else ['#5b6b7c','#66788a','#536171'];o=(i%2)*w/2;X=sorted({-1.5,1.5}|{round(-1.5+o+w*k,4) for k in range(7) if -1.5<-1.5+o+w*k<1.5})
            for k,(a,b) in enumerate(zip(X,X[1:])): v=.012*((i*3+k*5)%3);f.prisme(S(u0,u1,.05,.135-v,.05,.07-v*.5),a,b,tn(c,i*5+k*3),.028,ax=0,cb=None)
        elif m=='brique':
            c=['#c65f3e','#b95236','#d06c48'];w=.5
            for k in range(6): canal(f,-1.5+w*k,w,u0,u1,z,s,tn(c,i*5+k*3))
        else:
            for k in range(4): f.prisme(S(u0,u1,.05,.115,.05,.07),-1.5+.75*k,-.75+.75*k,IS,.02,ax=0,cc=tn(IR,i*3+k*2));a=-1.125+.75*k;f.prisme(S(u0,u1,.05,.15,.05,.1),a-.045,a+.045,IL[(k+i)%3],.02,ax=0)
            q=math.sqrt(.5)
            for k in range(4):
                for d in(-.24,.24): u=u0+.09;f.clou((-1.125+.75*k+d,u+.105,z(u)),(0,q,s*q),.03,RV,.014)
    return f.filtre(k0,cach)
def canal(f,x,w,u0,u1,z,s,c):
    """tuile ronde : demi-tonneau sur un courant plat"""
    A=[(0,.02),(.09,.02),(.13,.06),(.29,.115),(.45,.06),(.5,.02)];A=[(.0,.0),(.08,.0)]+[(.29-.21*math.cos(t),.095*math.sin(t)) for t in np.linspace(0,math.pi,6)[1:-1]]+[(.5,.0)];n=len(A);V=[]
    for u,h,d in((u0,1.,.028),(u1,.72,.0)): V+=[(x+a*w/.5,u+.052+b*h+d,z(u)) for a,b in A]
    b0=len(V);V+=[(x+a*w/.5,u0+.05,z(u0)) for a,b in A];Fa=[]
    for i in range(n-1): Fa+=[(i,i+1,n+i+1),(i,n+i+1,n+i)];Fa+=[(b0+i,b0+i+1,i+1),(b0+i,i+1,i)]
    Fa=np.array(Fa);Fa=Fa if s>0 else Fa[:,::-1];C=np.array([rgb(c) if i%4<2 else shade(c,.72) for i in range(len(Fa))]);return f.maille(V,Fa,C,0,50)
def toit(f,m):
    for s in(-1,1): pan(f,s,m)
    g=f.sub('faitage',(0,0,0));c=dict(bois=W2[1],pierre=ST[0],brique='#d06c48',fer=IL[0])[m]
    P_=lambda e:[(-.19*e,1.38),(-.19*e,1.44),(-.075*e,1.6),(.075*e,1.6),(.19*e,1.44),(.19*e,1.38),(0,1.52)]
    n=dict(bois=2,pierre=5,brique=6,fer=2)[m]
    for i in range(n): a,b=-1.5+3*i/n,-1.5+3*(i+1)/n;g.prisme(P_(1),a,b,tn([c],i),.022,ax=0)
    return f
for _m in('bois','pierre','brique','fer'): B['toit_'+_m]=lambda f,m=_m:toit(f,m)
# ------------------------------------------------------------------ echelles : dos contre le mur (+Z)
@bd
def echelle_bois(f):
    for s in(-1,1): f.pave((s*.4,0,-.09),(s*.27,3,.04),W2[1],.03);[f.pave((s*.38,y,.03),(s*.29,y+.14,.1),W2[2],.012) for y in(.1,1.43,2.75)]
    for i in range(10): y=.2+i*.29;f.cap((-.28,y,-.03),(.28,y,-.03),.042,None,tn(W3,i),7,bouts='plat')
    for y in(.2,1.36,2.81): [f.tour((s*.335,y-.045,-.025),[(.075,0),(.09,.02),(.09,.07),(.075,.09)],ROPE,8,e=(.72,1),angle=80,a0=.39) for s in(-1,1)]
@bd
def echelle_fer(f):
    for s in(-1,1): f.pave((s*.4,0,-.09),(s*.31,3,.03),IR[1],.02);[f.pave((s*.39,y,.02),(s*.32,y+.14,.1),IR[2],.012) for y in(.1,1.43,2.75)]
    for i in range(10): y=.2+i*.29;f.cap((-.32,y,-.03),(.32,y,-.03),.032,None,IL[1],7,bouts='plat');[f.clou((s*.355,y,-.088),(0,0,-1),.026,RV,.01) for s in(-1,1)] if i%2==0 else None
# ------------------------------------------------------------------ soubassement sous le premier plancher : le dessus a y=0, 1,9 m de haut
def fondation(f,m):
    e=1.49;h=1.9;c=dict(bois=('#5d4a38',W2),pierre=(SM,GS),brique=(SM,GS),fer=(IS,IR))[m]
    f.pave((-e+.05,-h,-e+.05),(e-.05,0,e-.05),shade(c[0],.8),0,sans='-y+y')
    for q in range(4):
        with f.a((0,0,0),ry=90*q):
            if m in('bois','fer'):
                f.pave((-e,-h,-e),(-e+.24,0,-e+.24),c[1][1],.03,sans='-y');f.pave((-e+.23,-.2,-e+.01),(e-.23,0,-e+.1),c[1][0],.025,sans='-x+x+z')
                for i in range(4): f.pave((-e+.23,-.2-.42*(i+1),-e+.03),(e-.23,-.2-.42*i,-e+.1),shade(tn(c[1],i),.88),.03,'y',sans='-x+x+z')
            else:
                rs=np.random.default_rng(q+3)
                for j in range(3):
                    X=np.r_[-e,np.sort(np.array([-.5,.5]) if j%2 else np.array([-.85,.05,.85]))+rs.uniform(-.1,.1,2+(j%2==0)),e]
                    for k in range(len(X)-1): f.prisme(rond(rect(X[k]+.01,-h+.633*j+.01,X[k+1]-.01,-h+.633*(j+1)-.01),.12,1),-e,-e+.2,shade(tn(GS,int(rs.integers(50))),.9),.045,bouts=(1,0),cote=False,lisse=70)
    return f
YAW={'lit':150}
YAW.update({n:155 for n in D if D[n]['snap']=='wall'});YAW.update({f'escalier_{m}':140 for m in('bois','pierre','brique','fer')})
def make(n):
    """[(nom, pivot, parent, triangles)] ; fondation_<materiau> : soubassements, hors du catalogue"""
    if n.startswith('fondation_'): f=F(n);fondation(f,n[10:]);return [(n,(0,0,0),None,f.q())]
    f=P(n);B[n](f)
    if D[n]['snap']!='roof': # rien sous le sol
        for g in f.gs: g.L=[(np.maximum(l[0],(-9,0,-9)),*l[1:]) for l in g.L]
    return [(n if g is f else g.name,(0,0,0) if g is f else tuple(g.pivot),None if g is f else n,g.q()) for g in f.gs]
FONDS=['fondation_'+m for m in('bois','pierre','brique','fer')]
import decor_build2 # mobilier, ateliers, defenses : inscrits dans B
if __name__=='__main__':
    from decor_build import B,make
    for n in D:
        if n not in B: print('MANQUE',n);continue
        Q=make(n);V=np.concatenate([p[3][0].reshape(-1,3) for p in Q]);lo,hi=V.min(0),V.max(0);s=np.array(D[n]['size']);b=np.array([s[0]/2,0,s[2]/2]);k=sum(len(p[3][0]) for p in Q)
        e=abs(lo+b).max()>.02 or abs(hi-np.array([s[0]/2,s[1],s[2]/2])).max()>.02
        print(f'{n:18}',k,lo.round(3),hi.round(3),'  <<< dimensions' if e else '','  <<< triangles' if k>4000 else '')
