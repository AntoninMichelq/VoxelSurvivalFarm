"""objets tenus en main : voxels 1,5 a 2,5 cm, origine = poignee, dresses selon +Y, tranchant vers -Z ; sert aussi aux icones"""
import os
RACINE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
from decor import *
import decor_crops as DC
from decor_props import rock,BO
from decor_trees import sph
I=json.load(open(RACINE+'/godot/data/items.json'));OUTILS=['marteau_chantier'];IDS=[i for i in I if I[i]['k']!='build']+OUTILS # OUTILS : tenus en main sans etre des objets
ICO=[False] # vrai pendant le rendu des icones : manches raccourcis pour grossir la tete
WD=['#7a5230','#8f6540','#a87c50'];C='#d6bd86'
MT=dict(pierre=('#5f656b','#878d93','#b4babf'),cuivre=('#a8522a','#d97f45','#ffbd84'),fer=('#5f6b77','#9aa7b3','#e6eef4'),cristal=('#1f6fb0','#36b5dc','#a5f6ff'))
IT={}
def item(*ns,vs=.015,off=(0,0,0),v='mat'):
    def d(f):
        for n in ns: IT[n]=(f,vs,off,v)
        return f
    return d
def handle(g,y0,y1,r=.021,cols=WD):
    if ICO[0]: y0=max(y0,y1-.44)
    g.cap((0,y0,0),(0,y1,0),r,r,pal(cols,.09,2,(1,3,1)),flat=True)
def lash(g,y,h=.05,r=.035): g.cyl((0,y,0),r,h,lambda P:np.array([rgb(C),rgb('#b0935c')])[(np.floor((P[:,1]+P[:,0]*.5)/.03).astype(int)%2)])
O=(.5,.5,.5)
# tetes de haches, tranchant a gauche (-Z) : a sombre, b corps, c fil clair
AX=dict(pierre=["  .bbb","  cbbbbb"," cbbbbbbb","ccbbbabbb","cbbbbbbba","ccbbabbb"," cbbbbb ","  cbb"],
 cuivre=[" cb","ccbb   ","ccbbbbbbb","ccbbbbbbbb","ccbbbbbbbb","ccbbbbaaa","ccbb   "," cb"],
 fer=[" cc","ccbb","ccbbb  bb","ccbbbbbbbbb","ccbbbbbbbbb","ccbbbbbaaaa","ccbbb  aa","ccbb","ccb"," cc"],
 cristal=["  c","cccb     cc"," ccbbb  bbcc","  cbbbbbbbbcc"," ccbbbbbbbbbc","cccbbbbbbbbcc"," ccbbabbbbcc","  cbbb  bbcc"," ccb     cc","  c"])
def head(g,rows,m,z,y,thb=5):
    a,b,c=MT[m];k=dict(a=1,b=0,c=1) if m=='cristal' else {};g.pix(rows,dict(a=pal([a,shade(a,.9)],.05),b=pal([b,shade(b,.88)],.06),c=c),(0,y,z),'zy',codes=k,th=dict(a=thb,b=thb-2 if thb>3 else 3,c=1))
@item('hache_pierre','hache_cuivre','hache_fer','hache_cristal',vs=.02,off=O,v='outil')
def f(g,n):
    m=n.split('_')[1];v=g.vs;r=AX[m];L={'cristal':['#4a3a52','#5e4a68','#735c80'],'fer':['#5d4028','#70502f','#86623c']}.get(m,WD);W=max(map(len,r));handle(g,-.14,.48,cols=L);head(g,r,m,v*(3-W if m!='cristal' else -6),.48-v*(len(r)+1))
    lash(g,.24 if m!='cristal' else .2,.05);ICO[0] or lash(g,-.1,.03,.028)
PK=dict(pierre=["     bbbbb","   bbbbbbbbb"," cbbbbbbbbbbbc","cbbb   a   bbbc","cb           bc"],cuivre=["      bbbbb","   bbbbbbbbbbb"," cbbbbbabbbbbbc","cbbb   aaa   bbbc","cb             bc","c               c"],fer=["       bbb","    bbbbbbbbb","  bbbbbbbbbbbbb"," cbbbbbaaabbbbbc","cbbb   aaa   bbbc","cb             bbb","c              bbb","               ccc"],cristal=["       c  c"," c    bbbbb    c","cc bbbbbbbbbbb cc"," cbbbbbbabbbbbbc","ccbbb  aaa  bbbcc"," cb           bc","cc             cc","c               c"])
@item('pioche_pierre','pioche_cuivre','pioche_fer','pioche_cristal',vs=.02,off=O,v='outil')
def f(g,n):
    m=n.split('_')[1];v=g.vs;r=PK[m];W=max(map(len,r));L=['#4a3a52','#5e4a68','#735c80'] if m=='cristal' else WD;handle(g,-.14,.5,cols=L);head(g,r,m,-v*((W-1)//2),.52-v*len(r));lash(g,.36,.04);ICO[0] or lash(g,-.1,.03,.028)
SP=dict(pierre=["  c","  c"," bbc"," bbb","cbbbc","cbbbb"," bab"," bab","  a"],cuivre=["  c","  c"," cbc"," cbc","cbbbc","cbbbc","cbbbc"," bbb","  a","  a"],fer=["  c"," cbc"," cbc","ccbcc","ccbcc","ccbcc"," cbc","  b","aabaa","a a a","  a"],cristal=["  c","  c"," ccc"," cbc","ccbcc","cbbbc","ccbcc"," cbc","ccbcc","c b c","  a","  a"])
@item('lance_pierre','lance_cuivre','lance_fer','lance_cristal',vs=.02,off=O,v='lance')
def f(g,n):
    m=n.split('_')[1];v=g.vs;r=SP[m];handle(g,-.62,.94,.021 if m!='x' else 0,['#4a3a52','#5e4a68','#735c80'] if m=='cristal' else WD);a,b,c=MT[m];k=dict(a=1,c=1) if m=='cristal' else {};g.pix(r,dict(a=a,b=b,c=c),(0,.93,-2*v),'zy',codes=k,th=dict(a=3,b=3,c=1));lash(g,.84,.1,.034);ICO[0] or lash(g,-.05,.12,.03)
    if m in('fer','cristal'): [g.cap((0,.83,s*.03),(0,.7,s*.07),.014,.012,['#c23a2e','#e8c45a'][s>0]) for s in(-1,1)]
@item('houe_pierre','houe_cuivre','houe_fer',vs=.02,off=O,v='outil')
def f(g,n):
    m=n.split('_')[1];v=g.vs;a,b,c=MT[m];handle(g,-.14,.56);N=dict(pierre=5,cuivre=6,fer=8)[m]
    g.box((0,.52,-.05),(.022,.022,.085),a)
    for i in range(N): w=(2+min(3,i))*v+v*.5;g.box((0,.51-i*v,-.13-i*v*.35),(w,v*.5,v*(1 if i<N-2 else .5)),c if i>=N-2 else pal([b,shade(b,.88)],.06))
    lash(g,.45,.05);ICO[0] or lash(g,-.1,.03,.028)
SW=dict(cuivre=("bronze",18,3),fer=('fer',22,3),cristal=('cristal',24,5))
@item('epee_cuivre','epee_fer','epee_cristal',off=O,v='outil')
def f(g,n):
    m=n.split('_')[1];v=g.vs;a,b,c=MT[m];L=SW[m][1];H=int(L*1.55);grip={'cuivre':'#6b4022','fer':'#7a2a2a','cristal':'#3a2f55'}[m];gd={'cuivre':'#c98a3a','fer':'#d8a93a','cristal':'#8a6fd8'}[m]
    g.ib(-1,-5,-1,2,3,2,lambda P:np.array([rgb(grip),rgb(shade(grip,.72))])[(np.floor(P[:,1]/v/1+.01).astype(int)%2)]);g.ib(-1,-7,-2,2,-5,3,gd)
    if m=='fer': g.ib(-1,3,-6,2,5,7,gd);g.ib(-1,5,-6,2,6,-4,gd);g.ib(-1,5,5,2,6,7,gd);g.ib(-1,3,-1,2,5,2,'#c23a2e')
    elif m=='cuivre': g.ib(-1,3,-4,2,5,5,gd)
    else: g.ib(-1,3,-5,2,5,6,gd);g.ib(-1,2,-7,2,4,-4,gd);g.ib(-1,2,5,2,4,8,gd);g.ib(-2,3,-1,3,5,2,c,1)
    for y in range(5,5+H):
        t=(y-5)/H;w={'cuivre':2.6+1.2*math.sin(t*2.6),'fer':3,'cristal':3.2+1.1*(1 if (y//5)%2 else 0)}[m];w=min(w,(1-t)*H/1.6+.4);w=int(round(w))
        if w<=0: g.ib(0,y,0,1,y+1,1,c,m=='cristal');continue
        g.ib(0,y,-w,1,y+1,w+1,c,1 if m=='cristal' else 0);g.ib(0,y,-w+1,1,y+1,w,b) if w>0 else 0
        if t<.8 and w>1: g.ib(-1,y,-w+2 if m=='cuivre' else -1,2,y+1,w-1 if m=='cuivre' else 2,b);g.ib(0,y,0,1,y+1,1,a);g.ib(-1,y,0,2,y+1,1,a if m!='cristal' else c,1 if m=='cristal' else 0)
@item('pelle',vs=.02,off=O,v='pelle')
def f(g,n):
    v=g.vs;handle(g,-.24,.36);g.ib(-4,-14 if not ICO[0] else -5,-1,5,-12 if not ICO[0] else -3,2,WD[0]);g.pix(["  ccc  "," cbbbc ","cbbbbbc","cbbabbc","cbbabbc","cbbabbc","bbbabbb"," bbabb ","  aaa  "],dict(a='#5f656b',b='#878d93',c='#c4cacf'),(-v*3,.34,0),'xy',th=dict(a=3,b=1,c=1));lash(g,.33,.03,.03)
@item('arrosoir','arrosoir_fer',off=(0,0,0),v='objet')
def f(g,n):
    F=n!='arrosoir';A,B_,Cc=('#5f6b77','#8d9aa6','#d3dde5') if F else ('#9a4f2e','#bd6a40','#d98a5c');y=-.27;g.cyl((0,y,0),.12,.2,pal([B_,shade(B_,.9)],.1),r2=.105);g.cyl((0,y+.03,0),.12,.025,A);g.cyl((0,y+.16,0),.115,.03,A);g.cyl((0,y+.17,0),.085,.05,None);g.cyl((0,y+.15,0),.085,.03,'#4fb0dc')
    g.path([(0,y+.05,-.1),(0,y+.12,-.2),(0,y+.23,-.28)],.024,.02,B_);g.cap((0,y+.22,-.27),(0,y+.27,-.32),.03,.055,Cc);g.path([(0,y+.2,-.07),(0,y+.29,-.03),(0,y+.29,.06),(0,y+.2,.11),(0,y+.09,.16),(0,y+.04,.12)],.016,.016,WD[1] if F else A)
    if F: g.box((0,y+.1,0),(.125,.012,.05),'#d8a93a')
@item('arc',off=O,v='cote')
def f(g,n):
    P=[(0,-.52,.10),(0,-.47,.03),(0,-.34,-.045),(0,-.16,-.03),(0,0,0),(0,.16,-.03),(0,.34,-.045),(0,.47,.03),(0,.52,.10)];g.path(P[4::-1],.026,.014,pal(['#6b4022','#8a5a34'],.1));g.path(P[4:],.026,.014,pal(['#6b4022','#8a5a34'],.1));g.path([P[0],(0,0,.115),P[-1]],.004,.004,'#efe6cf');g.cyl((0,-.06,0),.032,.12,lambda P:np.array([rgb('#b0432f'),rgb('#8f3324')])[np.floor(P[:,1]/.03).astype(int)%2]);[g.cyl((0,s*.3-.015,-.04),.028,.03,C) for s in(-1,1)]
@item('arbalete',off=O,v='arbalete')
def f(g,n):
    g.box((0,.05,-.12),(.026,.028,.34),pal(['#6b4022','#855632'],.1,1,(1,1,3)));g.box((0,-.01,.17),(.024,.055,.06),'#6b4022');g.box((0,-.04,0),(.02,.07,.025),'#5a3520');g.box((0,.02,-.05),(.008,.03,.05),'#9aa7b3');g.box((0,.085,-.14),(.01,.012,.32),'#3a2a1c')
    P=[(0,.06,-.42),(.16,.06,-.41),(.29,.06,-.33),(.35,.06,-.24)]
    for s in(-1,1): g.path([(s*x,y,z) for x,y,z in P],.028,.016,pal(['#5f6b77','#9aa7b3'],.1));g.cap((s*.35,.06,-.24),(0,.085,.0),.006,.006,'#efe6cf')
    g.cap((0,.10,0),(0,.10,-.44),.008,.008,'#a97c4e');g.cap((0,.10,-.44),(0,.10,-.5),.018,.006,'#d3dde5');g.box((0,.06,-.45),(.045,.03,.016),'#d8a93a')
@item('canne',off=O,v='outil')
def f(g,n):
    g.path([(0,-.2,0),(0,.35,-.0),(0,.78,-.07),(0,1.02,-.17)],.022,.009,pal(['#a87c40','#c99a58'],.1));g.cyl((0,-.2,0),.03,.18,'#5a3520');g.cyl((-.05,.02,.045),.045,.1,'#9aa7b3',ax=0);g.cyl((-.03,.02,.045),.036,.06,'#f0ead8',ax=0);g.box((.07,.02,.075),(.012,.012,.03),'#3b4047')
    g.cap((0,1.02,-.17),(0,.38,-.32),.003,.003,'#f4f4f4');g.ell((0,.36,-.32),(.034,.034,.034),'#e23a2e');g.ell((0,.33,-.32),(.03,.02,.03),'#ffffff');g.pix(["  a","  a","a a","aaa"],dict(a='#c4cacf'),(0,.22,-.335),'zy')
@item('torche',off=O,v='objet_h')
def f(g,n):
    handle(g,-.2,.24,.022);g.cyl((0,.2,0),.036,.1,'#3a2a20');lash(g,.2,.03,.04)
    for i,(x,z,h) in enumerate(((0,0,.24),(.03,.02,.15),(-.03,-.02,.17),(.0,.035,.12))): g.cap((x,.28,z),(x*.5,.28+h,z*.5),.042,.008,['#e8450c','#ff8a1c'][i%2],1)
    g.cap((0,.28,0),(0,.4,0),.036,.01,'#ffd24a',1);g.box((.03,.34,-.03),(.012,.03,.012),'#ffd24a',1)
@item('gourdin_croc',off=O,v='outil')
def f(g,n):
    g.path([(0,-.16,0),(0,.12,0),(0,.32,0),(0,.52,0)],.022,.085,pal(['#4a3020','#64432c','#7d5839'],.09));g.cyl((0,-.14,0),.032,.14,lambda P:np.array([rgb('#8a5a34'),rgb('#6b4022')])[np.floor(P[:,1]/.03).astype(int)%2]);g.cyl((0,.22,0),.075,.03,C)
    for i in range(11): a=i*2.4;y=.3+.023*i;r=.05+.003*i;d=np.array([math.cos(a),.25,math.sin(a)]);p=np.array([0,y,0])+d*r;g.cap(p,p+d*.075,.024,.006,'#f5ecd4')
def arrow(g,m):
    a,b,c=MT[m];g.ib(0,-14,0,1,26,1,'#b08552');g.pix(["  c","  c"," cbc"," cbc","cbbbc","cbbbc","c a c"] if m=='fer' else ["  c"," cb"," bbc","cbbb"," ba"],dict(a=a,b=b,c=c),(.0075,.38,-.0225),'zy',th=dict(b=3));lash(g,.36,.03,.022)
    f=['#d8443a','#f2ede2'] if m=='pierre' else ['#3a6fc8','#f2ede2']
    for k in(1,2,3): 
        for s in(-1,1): g.ib(0,-14-k//2,s*k,1,-5-k*1,s*k+1,f[k%2]);g.ib(s*k,-14-k//2,0,s*k+1,-5-k,1,f[(k+1)%2])
@item('fleche',off=(0,0,0),v='outil')
def f(g,n): arrow(g,'pierre')
@item('fleche_fer',off=(0,0,0),v='outil')
def f(g,n): arrow(g,'fer')
@item('gourde')
def f(g,n): g.ell((0,-.02,0),(.115,.13,.085),pal(['#7a4a2a','#94603a','#a87248'],.08));g.cyl((0,.09,0),.04,.05,'#7a4a2a');g.cyl((0,.14,0),.03,.04,'#e0c090');g.cyl((0,.095,0),.045,.02,C);g.path([(-.05,.1,0),(-.14,.12,0),(-.17,0,0),(-.1,-.1,0)],.013,.013,C);g.ell((0,-.02,-.08),(.045,.055,.025),'#4fb0dc');g.box((.05,-.1,-.075),(.02,.012,.012),C)
@item('bandage')
def f(g,n):
    g.cyl((-.08,0,0),.09,.16,lambda P:np.array([rgb('#f6efdf'),rgb('#dfd3bb')])[(np.hypot(P[:,1],P[:,2])/.022).astype(int)%2],ax=0);g.cyl((-.065,0,0),.091,.13,'#f3ecdc',ax=0);g.box((0,-.075,-.1),(.065,.015,.1),'#f3ecdc');g.box((.0,.09,0),(.045,.012,.015),'#d8303a');g.box((0,.09,0),(.015,.012,.045),'#d8303a');g.box((0,0,-.09),(.045,.015,.012),'#d8303a');g.box((0,0,-.09),(.015,.045,.012),'#d8303a')
@item('elixir')
def f(g,n): g.ell((0,-.02,0),(.1,.1,.1),'#e8f4f4');g.ell((0,-.035,0),(.101,.075,.101),pal(['#f08a0e','#ffb52a','#ffd860'],.05),1);g.cyl((0,.06,0),.035,.09,'#e8f4f4');g.cyl((0,.09,0),.045,.02,'#d8a93a');g.cyl((0,.15,0),.028,.04,'#8a5a34');g.cyl((0,-.125,0),.06,.02,'#d8a93a');g.box((-.045,.02,-.085),(.012,.03,.01),'#ffffff')
# --- materiaux
@item('bois')
def f(g,n):
    for x,y,s in((-.07,-.05,1),(.07,-.05,2),(0,.065,3)):
        g.cap((x,y,-.2),(x,y,.2),.066,.066,pal(['#5a3d26','#754f32','#8a6242'],.08,s,(1,1,4)),flat=True)
        def r(P,x=x,y=y): return np.where((((np.hypot(P[:,0]-x,P[:,1]-y)/.02).astype(int))%2==0)[:,None],rgb('#e3bf88'),rgb('#c79a62'))
        for z in(-.205,.185): g.cyl((x,y,z),.052,.02,r,ax=2)
@item('pierre')
def f(g,n):
    for c,r,k in(((0,-.02,0),(.13,.1,.11),'#8d9194'),((.12,-.06,-.06),(.07,.055,.07),'#a5a8a9'),((-.1,-.07,-.09),(.055,.045,.055),'#75797d')): g.ell(c,r,pal([shade(k,.85),k,shade(k,1.2)],.06),rough=.25)
@item('fibre')
def f(g,n):
    rs=np.random.default_rng(1)
    for i in range(16): a=i*2.4;r=.012*math.sqrt(i);x,z=math.cos(a)*r,math.sin(a)*r;g.path([(x*2.6,-.17,z*2.6),(x,0,z),(x*4.5,.2+rs.random()*.05,z*4.5)],.011,.009,['#6f9a3e','#9cc25a','#c4dd80'][i%3])
    g.cyl((0,-.02,0),.05,.045,C)
@item('silex')
def f(g,n):
    g.pix(["     c    ","    cbc   ","    cbbc  ","   cbbbc  ","   cabbbc ","  cbbabbc ","  cbabbbbc"," cbbbabbbc"," cbabbbabc"," cbbabbabc","  cbbbabc ","   cbbbc  ","    ccc   "],dict(a='#3b434d',b=pal(['#59646f','#6d7985'],.05),c='#a9b6c2'),(-.075,-.1,0),'xy',th=dict(a=3,b=4,c=1))
    g.ell((.11,-.09,.02),(.04,.025,.03),'#4a535e');g.ell((-.11,-.09,-.01),(.03,.02,.025),'#6d7985')
@item('cuir')
def f(g,n):
    g.pix([" bbb    bbb "," bbbb  bbbb ","  bbbbbbbb  ","  bbbccbbb  ","  bbccccbb  ","  bccccccb  ","  bccccccb  ","  bbccccbb  ","  bbbccbbb  "," bbbbbbbbbb ","bbbbbbbbbbbb","bbbb    bbbb"," bb      bb "],dict(b='#9a6238',c='#c48a58'),(-.09,-.1,0),'xy',thick=2);[g.box((x,y,-.018),(.008,.008,.008),'#5a3520') for x,y in((-.06,-.05),(.06,-.04),(-.05,.05),(.055,.045))]
@item('os')
def f(g,n):
    b=pal(BO,.05);g.cap((-.11,-.11,0),(.11,.11,0),.028,.028,b)
    for s in(-1,1): g.ell((s*.14,s*.095,0),(.04,.04,.035),b);g.ell((s*.095,s*.14,0),(.04,.04,.035),b)
def tooth(g,c1,c2,root,cv=.05): 
    for i in range(18): t=i/17;x=-.05+cv*2.2*t*t;y=.11-.25*t;r=.052*(1-t)**.75+.006;g.ell((x,y,0),(r,.016,r*.75),c1 if t>.3 else c2)
    g.ell((-.05,.12,0),(.06,.03,.045),root)
@item('croc')
def f(g,n): tooth(g,'#fdf7e6','#eadcb8','#c9a878')
@item('griffe')
def f(g,n):
    for i in range(24): t=i/23;a=-.3+t*2.2;x=-.02+math.cos(a)*.12;y=-.05+math.sin(a)*.13;r=.05*(1-t)**.7+.007;g.ell((x,y,0),(r,r,r*.8),['#2a2226','#3f343a','#6b5a60'][min(2,int(t*2)+(i%5==0))])
    g.ell((.1,-.1,0),(.06,.045,.05),'#a8623c')
@item('plume')
def f(g,n): g.pix(["         cc","       ccbb","      cbbab","    ccbbabb","   cbbbabbc","  ccbbabbbc","  cbbabbbc"," ccbabbbc "," cbabbbb ","  abbcc  "," abbc    ","a c      ","a        "],dict(a='#f7f2e4',b=pal(['#2f86c8','#3fa0dc'],.05),c='#7fd0f2'),(-.08,-.1,0),'xy',th=dict(a=2,b=1,c=1))
@item('ecaille')
def f(g,n):
    for (x,y,z,c) in((-.06,-.04,.01,'#3f7a55'),(.065,-.03,0,'#4f9468'),(0,.05,-.02,'#66b07e')): g.add((x-.09,y-.1,z-.02),(x+.09,y+.1,z+.03),lambda P,x=x,y=y,z=z:(np.abs(P[...,2]-z)<.017)&(((P[...,0]-x)/.075)**2+((P[...,1]-y)/np.where(P[...,1]<y,.1,.07))**2<1),lambda P,x=x,y=y,c=c:np.array([rgb(shade(c,.65)),rgb(c),rgb(shade(c,1.35))])[np.clip((np.hypot((P[:,0]-x)/.075,(P[:,1]-y)/.085)<.82).astype(int)+((np.abs(P[:,0]-x)<.012)),0,2)])
def lumps(g,cols,cs,code=0,rough=.3,seed=1):
    for i,(c,r) in enumerate((((0,-.02,0),(.11,.09,.1)),((.1,-.06,-.05),(.065,.055,.065)),((-.09,-.065,-.05),(.055,.05,.055)))): g.ell(c,r,pal(cols,.05,seed+i),code,rough=rough,seed=seed*5+i)
@item('charbon')
def f(g,n): lumps(g,['#17171b','#24242b','#3c3c48'],0,seed=3)
def oreitem(g,vein,stone,code=0,seed=4):
    lumps(g,stone,0,seed=seed);D=sph(np.random.default_rng(seed),10,(-.1,1))
    for i,d in enumerate(D): g.ell(np.array([0,-.02,0])+d*np.array([.1,.085,.092]),(.032,.028,.032),pal(vein,.03,i),code)
@item('minerai_cuivre')
def f(g,n): oreitem(g,['#c0602e','#e88a4c','#ffb27a'],['#666c6e','#7d8483','#959c99'])
@item('minerai_fer')
def f(g,n): oreitem(g,['#a5573c','#d09a78','#f3e0d0'],['#50545b','#656a72','#7d828a'],seed=6)
def crysts(g,cols,L,code=1):
    for i,(a,t,l) in enumerate(L):
        d=np.array([math.cos(a)*t,1,math.sin(a)*t*.6]);d/=np.linalg.norm(d);b=np.array([math.cos(a)*.03,-.1,math.sin(a)*.03]);g.cap(b,b+d*l*.72,.026,.038,cols[i%2],code);g.cap(b+d*l*.72,b+d*l,.036,.006,cols[2],code);g.cap(b+(-.012,0,-.02),b+d*l*.7+(-.014,0,-.026),.009,.009,cols[2],code)
@item('cristal')
def f(g,n): crysts(g,['#2f9fd8','#3a7fd0','#a8f4ff'],[(0,0,.3),(.3,.6,.2),(3.3,.65,.22),(4.6,.5,.15)]);g.ell((0,-.11,0),(.09,.03,.06),'#5e5e74')
def ingot(g,m):
    a,b,c=MT[m]
    for x,y,z in((-.065,-.05,0),(.065,-.05,0),(0,.03,0)):
        for k in range(5): w=.058-.005*k;g.box((x,y-.03+k*.015,z),(w,.0076,.14-.006*k),pal([b,shade(b,.92)],.1) if k<4 else c)
        g.box((x,y+.032,z),(.025,.005,.07),b)
@item('lingot_cuivre')
def f(g,n): ingot(g,'cuivre')
@item('lingot_fer')
def f(g,n): ingot(g,'fer')
@item('ambre')
def f(g,n): g.ell((0,0,0),(.1,.13,.08),pal(['#e07a08','#ff9c1a','#ffbe3a'],.07),1,rough=.12);g.box((0,.0,-.078),(.012,.035,.012),'#3a1a08');g.box((0,.012,-.078),(.035,.006,.01),'#3a1a08');g.box((0,-.02,-.078),(.03,.006,.01),'#3a1a08');g.box((-.045,.07,-.055),(.015,.02,.01),'#fff0b0',1)
@item('corde')
def f(g,n):
    st=lambda P:np.array([rgb('#e3cd98'),rgb('#c0a066'),rgb('#a5854e')])[(np.floor((np.arctan2(P[:,2],P[:,0])*4+P[:,1]*30)).astype(int))%3]
    for y,r in((-.065,.11),(-.02,.115),(.025,.105)): g.add((-.16,y-.03,-.16),(.16,y+.03,.16),lambda P,y=y,r=r:(np.hypot(P[...,0],P[...,2])-r)**2+(P[...,1]-y)**2<.026**2,st)
    g.path([(.1,.03,-.03),(.16,.0,-.09),(.17,-.08,-.12)],.018,.018,'#d6bd86');g.path([(-.1,.03,0),(0,.075,0),(.1,.03,0)],.02,.02,C)
@item('planche')
def f(g,n):
    for i,(y,a) in enumerate(((-.05,0),(-.01,.0),(.03,.0))): x=(i-1)*.035;g.box((x,y,(i-1)*-.02),(.075,.015,.21),lambda P,i=i:np.where((noise3(P/np.array([.02,1,.16]),1,i)>.62)[:,None],rgb(['#9a7040','#a87c4a','#b98a55'][i]),rgb(['#b98a55','#c99a62','#dcae74'][i])))
    [g.box((.035+x,.046,z),(.008,.006,.008),FE_) for x in(-.05,.05) for z in(-.19,.15)]
FE_='#4a5058'
@item('brique')
def f(g,n):
    A=['#8a3b29','#a04c35','#96452f','#7a3224']
    for i,(x,y,z,t) in enumerate(((-.062,-.075,0,0),(.062,-.075,0,0),(0,-.0,0,1),(.0,.075,.0,0))):
        h=(.052,.032,.115) if not t else (.115,.032,.052)
        if i==2: g.box((0,y,-.062),h,pal([A[2],shade(A[2],.88)],.05,5));g.box((0,y,.062),h,pal([A[3],shade(A[3],1.12)],.05,6));continue
        g.box((x,y,z),h,pal([A[i%2],shade(A[i%2],.88),shade(A[i%2],1.1)],.05,i));g.box((x,y+.026,z),(.024,.008,.075),None)
    for x,y,z in((0,-.0375,0),(0,.0375,0)): g.box((x,y,z),(.1,.007,.1),'#c2ad98') # lits de mortier
@item('tissu')
def f(g,n):
    L=['#e6dcc4','#d6c9ab'];R_='#a8362c';w=lambda P:np.where((np.abs(np.abs(P[:,0])-.09)<.012)[:,None],rgb(R_),np.where((np.floor(P[:,1]/.015+.01).astype(int)%2==0)[:,None],rgb(L[0]),rgb(L[1])))
    for i,(y,h) in enumerate(((-.095,.022),(-.05,.022),(-.005,.022))): g.box((0,y,.0),(.135-.006*i,h,.105-.004*i),w);g.box((0,y,-.105+.004*i),(.135-.006*i,h-.008,.012),w) # plis
    for y in(-.0725,-.0275): g.box((0,y,.01),(.13,.004,.1),'#a89a78')
    t=lambda P:np.array([rgb('#2f5f7a'),rgb('#3f7a98')])[(np.floor(np.hypot(P[:,1]-.075,P[:,2]-.01)/.017)).astype(int)%2]
    g.cyl((-.15,.075,.01),.058,.3,t,ax=0);g.cyl((-.151,.075,.01),.016,.305,'#c99a62',ax=0);g.cyl((-.135,.075,.01),.0595,.27,'#2f5f7a',ax=0);g.cyl((-.105,.075,.01),.062,.03,'#e8c45a',ax=0);g.cyl((.075,.075,.01),.062,.03,'#e8c45a',ax=0) # rouleau teint
@item('marteau_chantier',vs=.02,off=O,v='outil')
def f(g,n):
    """marteau de construction tenu en main : panne fendue a l'arriere, frappe vers -Z"""
    v=g.vs;handle(g,-.16,.42,.024,['#8f6540','#a87c50','#b98a5c']);g.cyl((0,-.17 if not ICO[0] else -.05,0),.034,.05,'#3a2a20')
    g.cyl((0,-.12 if not ICO[0] else .0,0),.031,.14,lambda P:np.array([rgb('#a8362c'),rgb('#7a2620')])[np.floor(P[:,1]/.04).astype(int)%2])
    a,b_,c=MT['fer'];y=.42
    g.box((0,y,0),(.045,.06,.055),b_);g.box((0,y+.055,0),(.03,.015,.03),'#a87c50');g.box((0,y-.055,0),(.05,.012,.06),a) # oeil et coin
    g.box((0,y,-.085),(.036,.042,.04),pal([b_,shade(b_,.9)],.06));g.box((0,y,-.15),(.056,.06,.035),pal([b_,shade(b_,1.12)],.06));g.box((0,y,-.19),(.048,.052,.01),c)
    for s in(-1,1): g.path([(s*.018,y+.015,.05),(s*.026,y+.01,.12),(s*.034,y-.02,.18),(s*.04,y-.07,.215)],.024,.012,b_)
    g.cap((0,y+.01,.05),(0,y+.01,.1),.034,.03,b_);g.box((0,y+.0,.045),(.05,.065,.012),'#d8a93a')
@item('verre')
def f(g,n):
    g.pix(["aaaaaaaaaaaa","abbbbbbbbbba","abbbcbbbbbba","abbcbbbbcbba","abcbbbbcbbba","abbbbbcbbbba","abbbbcbbbbba","abbbbbbbbcba","abbbbbbbcbba","abbbbbbcbbba","abbbbbbbbbba","aaaaaaaaaaaa"],dict(a='#7fc4d8',b='#bfe6f0',c='#ffffff'),(-.0825,-.08,0),'xy',th=dict(a=2,b=1,c=1))
def pile(g,cols,seed=1,gr=True): g.add((-.17,-.1,-.17),(.17,.14,.17),lambda P:(np.hypot(P[...,0],P[...,2])<.158)&(P[...,1]<-.1+.19*np.clip(1-(np.hypot(P[...,0],P[...,2])/(.16+.02*noise3(P,.05,seed)))**1.5,0,1)),grain(cols,seed) if gr else pal(cols,.05,seed))
@item('sable')
def f(g,n): pile(g,['#d9bd82','#e8d09a','#e8d09a','#f4e2b4'])
@item('terre')
def f(g,n): pile(g,['#5b3f2a','#6f4f36','#6f4f36','#84614a'],2);g.box((.05,.02,-.08),(.012,.03,.008),'#76b84a')
@item('compost')
def f(g,n):
    pile(g,['#2c2018','#3b2c20','#4a3828'],3)
    for i,c in enumerate(('#76b84a','#ff9434','#549a37','#e4572e','#d9b25a','#a4d468','#f0e6d0')): a=i*2.4;r=.03+.013*i;g.box((math.cos(a)*r,-.1+.19*(1-(r/.165)**1.5)+.005,math.sin(a)*r),(.022,.01,.012),c)
@item('argile')
def f(g,n): g.ell((0,-.02,0),(.13,.085,.11),pal(['#a9674a','#bd7a5a','#cf906e'],.08),rough=.12);g.box((0,.055,0),(.075,.02,.06),'#cf906e');[g.box((x,.07,0),(.008,.012,.05),'#9a5a40') for x in(-.04,0,.04)]
@item('coeur_alpha',v='face')
def f(g,n):
    g.pix([" aaa   aaa "," abbbaaabbba"," bbcbbbbbbba"," bccbbbbbbba"," bcbbbbbbbba","  bbbbbbbba ","   bbbbbba  ","    bbbba   ","     bba    ","      a     "],dict(a='#8a0f22',b=pal(['#d81e38','#f03a4a'],.05),c='#ffb0a8'),(-.09,-.08,0),'xy',codes=dict(b=1,c=1),th=dict(a=4,b=5,c=6));g.cap((-.02,.05,.0),(-.03,.1,0),.022,.02,'#8a0f22');g.cap((.02,.05,.01),(.05,.09,.01),.016,.014,'#f03a4a')
@item('farine')
def f(g,n): sack(g,'#e8dcc0','#d2c2a0');g.ell((0,.075,0),(.075,.035,.065),'#ffffff');g.pix(["  a  "," aaa ","  a  "," aaa ","  a  ","  a  "],dict(a='#d99a26'),(-.03,-.07,-.1),'xy',thick=3)
def sack(g,c,d,h=0): g.ell((0,-.03,0),(.105,.12,.09),pal([d,c,c],.08));g.box((0,-.13,0),(.075,.02,.065),d);g.cyl((0,.05,0),.08,.035,c,r2=.09)
@item('oeuf_dino')
def f(g,n): g.add((-.13,-.15,-.13),(.13,.18,.13),lambda P:(P[...,0]**2+P[...,2]**2)/(.105-.02*np.clip(P[...,1]/.15,0,1))**2+(P[...,1]/np.where(P[...,1]>0,.165,.125))**2<1,lambda P:np.where((noise3(P,.045,6)>.62)[:,None],rgb('#4f8a5a'),np.where((noise3(P,.045,6)>.56)[:,None],rgb('#8fb886'),rgb('#e3dcbc'))))
# --- nourriture
@item('baies')
def f(g,n):
    for i in range(9): a=i*2.4;r=.032*math.sqrt(i);p=np.array([math.cos(a)*r,-.03-.02*(i%3)+.04*(i<3),math.sin(a)*r]);g.ell(p,(.04,.04,.04),['#c91f45','#a3143c','#e23a5a'][i%3]);g.box(p+(-.015,.025,-.028),(.008,)*3,'#ffc0cc')
    g.ell((.05,.05,0),(.05,.015,.03),'#549a37');g.ell((-.045,.055,.01),(.045,.015,.03),'#76b84a');g.cap((0,.02,0),(0,.1,0),.01,.01,'#6b4f36')
@item('champignon')
def f(g,n):
    g.cap((0,-.13,0),(0,0,0),.04,.034,'#efe6d0');g.add((-.12,-.02,-.12),(.12,.12,.12),lambda P:(P[...,0]**2+P[...,2]**2)/.115**2+(P[...,1]+.01)**2/.1**2<1,'#c8402f');g.cyl((0,-.025,0),.095,.018,'#e0cfae')
    for a,h,r in((.4,.05,.09),(2.2,.045,.09),(3.9,.05,.09),(5.3,.03,.1),(1,.085,.03)): g.ell((math.cos(a)*r,h,math.sin(a)*r),(.022,.014,.022),'#fff6e4')
@item('noix_coco')
def f(g,n):
    b=pal(['#5a3a20','#74502e','#8c663e'],.03,1,(1,3,1));g.ell((.06,.03,.08),(.1,.1,.1),b);h=np.array([-.04,-.03,-.06]);g.add(h-.12,h+.12,lambda P:np.linalg.norm(P-h,axis=-1)<.115,None);g.ell(h,(.11,.1,.11),b)
    g.add(h-(.12,0,.12),h+(.12,.12,.12),lambda P:(np.linalg.norm(P-h,axis=-1)<.13)&(P[...,1]>h[1]),None);g.cyl(h-(0,.02,0),.095,.02,'#fffaf0');g.cyl(h-(0,.02,0),.06,.02,'#cfeaf2')
def meat(g,A,B_,Cc,grill=False):
    g.ell((.01,.02,0),(.12,.095,.06),pal([A,B_],.06),rough=.08);g.ell((.02,.02,-.03),(.085,.065,.045),pal([B_,Cc],.05));g.cap((-.07,-.05,0),(-.16,-.13,0),.022,.02,'#f3ead2');g.ell((-.17,-.12,0),(.026,.026,.024),'#f3ead2');g.ell((-.15,-.15,0),(.026,.026,.024),'#f3ead2')
    if grill: [g.add((-.12,-.1,-.09),(.14,.13,.09),lambda P,k=k:(np.abs(P[...,0]*.7+P[...,1]*.7-k)<.008)&(((P-np.array([.01,.02,0]))/np.array([.12,.095,.075])/1.0)**2).sum(-1).__lt__(1.05),'#43200e') for k in(-.05,0,.05,.1)]
@item('viande_crue')
def f(g,n): meat(g,'#b52e3a','#d94a52','#f29a96');g.path([(-.03,.07,-.055),(.04,.05,-.075),(.08,0,-.07)],.01,.01,'#ffe3dc')
@item('viande_cuite')
def f(g,n): meat(g,'#7a3e1c','#9c5526','#c47a3a',True)
def fish(g,A,B_,Cc,grill=False):
    g.ell((-.02,0,0),(.14,.07,.045),lambda P:np.where((P[:,1]>.02)[:,None],rgb(A),np.where((P[:,1]>-.025)[:,None],rgb(B_),rgb(Cc))));g.pix(["  aa"," aaa","aaa ","aa  ","aaa "," aaa","  aa"],dict(a=A),(.105,-.045,0),'xy',thick=1);g.path([(-.05,.06,0),(.0,.095,0),(.05,.06,0)],.012,.012,A);g.path([(-.02,-.06,0),(.02,-.085,0)],.012,.01,A)
    for s in(-1,1): g.box((-.11,.015,s*.03),(.01,.01,.012),'#16181c');g.path([(-.075,.04,s*.036),(-.065,0,s*.043),(-.075,-.035,s*.036)],.006,.006,shade(A,.7))
    if grill: [g.add((-.15,-.07,-.05),(.12,.07,.05),lambda P,k=k:(np.abs(P[...,0]+P[...,1]*.5-k)<.008)&((((P-np.array([-.02,0,0]))/np.array([.14,.07,.05]))**2).sum(-1)<1.02),'#4a240e') for k in(-.03,.02,.07)]
@item('poisson_cru')
def f(g,n): fish(g,'#3f7fae','#8fc0d8','#eef4f4')
@item('poisson_cuit')
def f(g,n): fish(g,'#8a4d1e','#c07c34','#e3aa5c',True)
@item('oeuf')
def f(g,n): g.add((-.1,-.12,-.1),(.1,.14,.1),lambda P:(P[...,0]**2+P[...,2]**2)/(.085-.015*np.clip(P[...,1]/.12,0,1))**2+(P[...,1]/np.where(P[...,1]>0,.125,.095))**2<1,grain(['#f5ecd6','#f5ecd6','#f5ecd6','#f5ecd6','#fdf8ea','#cfae82']))
def plate(g,c='#e6e2d8',d='#c4beb0'): g.cyl((0,-.08,0),.09,.02,d);g.cyl((0,-.065,0),.14,.02,c,r2=.17);g.cyl((0,-.05,0),.125,.02,d)
@item('omelette')
def f(g,n): plate(g);g.add((-.13,-.045,-.1),(.13,.03,.1),lambda P:(P[...,0]/.125)**2+((P[...,2]+.02)/.085)**2+((P[...,1]+.04)/.06)**2<1,pal(['#f2b52a','#ffd04a','#ffe07a'],.05));[g.box((x,.012,z),(.012,.008,.008),'#549a37') for x,z in((-.05,-.04),(.02,-.02),(.06,-.05),(-.01,.02))];g.path([(-.09,-.02,-.085),(0,-.015,-.1),(.09,-.02,-.085)],.012,.012,'#d98e1e')
@item('ble')
def f(g,n):
    for i in range(7): a=i*2.4;r=.012*i**.5;x,z=math.cos(a)*r,math.sin(a)*r;e=np.array([x*5.5,.09+.02*(i%3),z*5.5]);g.path([(x*2,-.18,z*2),(x,-.04,z),e],.009,.008,'#d9a93c');g.cap(e,e+(x*1.6,.09,z*1.6),.021,.012,grain(['#f2c84b','#ffdf7a','#d99a26'],i))
    g.cyl((0,-.06,0),.035,.03,'#b5432f')
@item('carotte')
def f(g,n):
    g.cap((0,-.16,0),(0,.05,0),.012,.052,pal(['#e8741c','#ff9434'],.06));[g.box((math.cos(a)*.035,y,math.sin(a)*.035),(.018,.006,.018),'#c95a12') for a,y in((3.6,-.02),(4.6,-.06),(5.4,.02),(4,-.1))]
    for i in range(6): a=i*1.05;g.path([(0,.05,0),(math.cos(a)*.03,.11,math.sin(a)*.03),(math.cos(a)*.065,.16+.02*(i%2),math.sin(a)*.065)],.012,.016,[G('x') if 0 else '#549a37','#76b84a'][i%2])
@item('mais')
def f(g,n):
    g.ell((0,.02,0),(.052,.16,.052),lambda P:np.array([rgb('#ffd23a'),rgb('#f0ae1e'),rgb('#ffe677')])[((np.round(P[:,1]/.015)+np.round(np.arctan2(P[:,2],P[:,0])*4)*2).astype(int))%3])
    for a in(0.6,2.7,4.4): g.cap((math.cos(a)*.03,-.15,math.sin(a)*.03),(math.cos(a)*.075,.0,math.sin(a)*.075),.03,.012,['#549a37','#76b84a'][a>2]);
    g.cap((0,-.2,0),(0,-.14,0),.018,.03,'#76b84a')
@item('tomate')
def f(g,n): g.ell((0,-.02,0),(.105,.09,.105),pal(['#c9201a','#e5331f','#f04a32'],.09));[g.cap((0,.065,0),(math.cos(a)*.06,.06,math.sin(a)*.06),.014,.01,'#3f8a34') for a in np.arange(5)*1.257];g.cap((0,.06,0),(.01,.11,0),.012,.012,'#549a37');g.box((-.05,.03,-.08),(.018,.012,.012),'#ffb0a0')
def pump(g,r,c1,c2,c3):
    k=lambda P:1-.12*np.abs(np.cos(np.arctan2(P[...,2],P[...,0])*4))**4
    g.add((-r,-r,-r),(r,r,r),lambda P:(np.hypot(P[...,0],P[...,2])/(r*k(P)))**2+(P[...,1]/(r*.78))**2<1,lambda P:np.where((np.abs(np.cos(np.arctan2(P[:,2],P[:,0])*4))>.88)[:,None],rgb(c1),np.where((P[:,1]>r*.3)[:,None],rgb(c3),rgb(c2))))
@item('citrouille')
def f(g,n): pump(g,.145,'#c9560f','#f07d18','#ff9a2e');g.path([(0,.09,0),(.01,.14,0),(.05,.165,0)],.022,.018,'#5d7a35');g.ell((.07,.1,-.02),(.04,.012,.03),'#76b84a')
@item('fraise')
def f(g,n): g.add((-.1,-.14,-.1),(.1,.08,.1),lambda P:np.hypot(P[...,0],P[...,2])<.088*np.sqrt(np.clip(1-((P[...,1]-.02)/np.where(P[...,1]>.02,.055,.15))**2,0,1)),lambda P:np.where((((np.round(P[:,1]/.015).astype(int)%3==0)&((np.round(np.arctan2(P[:,2],P[:,0])*3.2)+np.round(P[:,1]/.045)).astype(int)%2==0)))[:,None],rgb('#ffd970'),rgb('#e3202f')));[g.cap((0,.075,0),(math.cos(a)*.075,.062,math.sin(a)*.075),.018,.01,'#549a37') for a in np.arange(6)*1.047];g.cap((0,.07,0),(0,.115,0),.012,.012,'#76b84a')
@item('pomme_terre')
def f(g,n): g.ell((0,0,0),(.13,.09,.09),pal(['#b98a4c','#cf9f5e','#e0b878'],.08),rough=.12);[g.box(p,(.012,.008,.012),'#8a6234') for p in((-.05,.04,-.075),(.04,-.01,-.09),(.07,.05,-.05),(-.02,.085,-.02),(-.09,0,-.055))]
@item('piment')
def f(g,n): g.path([(-.07,.09,0),(-.03,.05,0),(.02,-.03,0),(.07,-.09,0),(.12,-.11,0)],.042,.008,'#e01b1b');g.path([(-.075,.095,-.03),(-.03,.045,-.036),(.01,-.03,-.03)],.008,.007,'#ff8a70');g.ell((-.075,.105,0),(.045,.02,.042),'#549a37');g.path([(-.08,.11,0),(-.1,.16,0),(-.08,.18,0)],.012,.012,'#3f7a2c')
@item('melon')
def f(g,n):
    g.ell((0,0,.03),(.15,.12,.12),lambda P:np.where((np.sin(np.arctan2(P[:,1],P[:,2]-.03)*5+np.sin(P[:,0]*45)*.5)>.1)[:,None],rgb('#23632b'),rgb('#86cc5c')))
    g.add((-.16,-.13,-.12),(.16,.13,.0),lambda P:(P[...,2]<-.045),None);g.add((-.16,-.13,-.05),(.16,.13,-.03),lambda P:(P[...,2]<-.03)&(P[...,2]>-.05)&((P[...,0]/.15)**2+(P[...,1]/.12)**2+(.07/.12)**2<1),lambda P:(lambda q:np.where((q>.92)[:,None],rgb('#86cc5c'),np.where((q>.78)[:,None],rgb('#f4f4d8'),rgb('#ee3f4c'))))(np.sqrt((P[:,0]/.15)**2+(P[:,1]/.12)**2)/math.sqrt(1-(.07/.12)**2)));[g.box((x,y,-.044),(.007,.012,.007),'#2a1712') for x,y in((-.05,.02),(0,-.03),(.05,.02),(0,.045),(-.045,-.035),(.05,-.04))]
@item('fruit_ambre')
def f(g,n): g.ell((0,-.02,0),(.09,.1,.09),pal(['#f08008','#ffa41a','#ffc83a'],.07),1);g.box((-.04,.02,-.075),(.012,.022,.01),'#fff4c0',1);g.path([(0,.07,0),(.01,.12,0),(.03,.14,0)],.012,.01,'#7a4a30');g.ell((.055,.11,0),(.045,.012,.026),'#3f9c8a');g.ell((-.04,.1,.01),(.04,.012,.025),'#6cc2a4')
@item('pain')
def f(g,n): g.ell((0,-.01,0),(.17,.075,.085),pal(['#b0702c','#c98a3e','#dca252'],.08));[g.cap((x-.02,.055,-.05),(x+.02,.06,.04),.012,.012,'#f5dca6') for x in(-.09,-.03,.03,.09)]
def bowl(g,c1,c2,broth): g.cyl((0,-.1,0),.055,.02,c2);g.cyl((0,-.085,0),.075,.085,c1,r2=.145);g.cyl((0,-.02,0),.15,.03,c2);g.cyl((0,-.01,0),.125,.03,None);g.cyl((0,-.02,0),.125,.015,broth)
def bits(g,L):
    for i,(c,s) in enumerate(L): a=i*2.4;r=.03*math.sqrt(i);g.box((math.cos(a)*r,.0,math.sin(a)*r),(s,.013,s*.8),c)
@item('soupe')
def f(g,n): bowl(g,'#8a5a34','#a87248',pal(['#d98a2a','#e8a23a'],.05));bits(g,[('#ff9434',.018),('#f5e6b0',.018),('#76b84a',.012),('#ff9434',.015),('#e8d8b8',.015),('#76b84a',.012),('#ff9434',.015),('#f5e6b0',.015),('#549a37',.012),('#ff9434',.012)])
@item('ragout')
def f(g,n): bowl(g,'#3b4047','#565e67',pal(['#6b3214','#83431c'],.05));bits(g,[('#a5582a',.028),('#e2bb7c',.022),('#ff9434',.018),('#93481f',.026),('#e2bb7c',.02),('#76b84a',.012),('#a5582a',.024),('#ff9434',.015),('#93481f',.02)])
@item('chili')
def f(g,n): bowl(g,'#2f5f7a','#47809e',pal(['#a81c12','#c92e18'],.05));bits(g,[('#7a2a14',.024),('#ff5a2a',.018),('#5a1c10',.02),('#ffd24a',.012),('#7a2a14',.02),('#e01b1b',.018),('#ffd24a',.012),('#5a1c10',.018),('#549a37',.012)]);g.path([(.03,.02,-.02),(.07,.05,-.02),(.12,.1,-.03)],.016,.008,'#e01b1b');g.box((.025,.02,-.02),(.018,.012,.018),'#549a37')
@item('salade')
def f(g,n):
    bowl(g,'#a87248','#c69062','#4f8f34')
    for i in range(9): a=i*2.4;r=.036*math.sqrt(i);g.ell((math.cos(a)*r,.02+.012*(i%3),math.sin(a)*r),(.045,.016,.036),['#5fae3c','#86c94e','#b4e07a'][i%3])
    for i in range(6): a=i*1.05+.3;g.box((math.cos(a)*.075,.045,math.sin(a)*.075),(.02,.012,.02),['#e5301f','#ff9434','#ffd23a'][i%3])
@item('tarte')
def f(g,n):
    cut=lambda P:(np.arctan2(P[...,2],P[...,0])>-2.1)&(np.arctan2(P[...,2],P[...,0])<-1.25)
    g.cyl((0,-.07,0),.15,.015,'#c4beb0');g.cyl((0,-.055,0),.13,.055,'#c98a3e',r2=.15);g.cyl((0,-.005,0),.125,.02,pal(['#e8741c','#f28c2a'],.06));
    for i in range(16): a=i*math.pi/8;g.ell((math.cos(a)*.14,.005,math.sin(a)*.14),(.026,.022,.026),['#dca252','#c98a3e'][i%2])
    g.add((-.17,-.054,-.17),(.17,.05,.17),cut,None);g.ell((.0,.02,.02),(.04,.02,.04),'#fffaf0');g.box((0,.045,.02),(.018,.012,.018),'#fffaf0')
@item('confiture')
def f(g,n): g.cyl((0,-.12,0),.085,.17,pal(['#b5142e','#d8243e'],.08));g.cyl((0,.05,0),.085,.02,'#e8f4f4');g.cyl((0,.07,0),.095,.035,lambda P:np.where(((np.floor(P[:,0]/.03).astype(int)+np.floor(P[:,2]/.03).astype(int))%2==0)[:,None],rgb('#f3ead6'),rgb('#c8402f')));g.cyl((0,.06,0),.09,.015,C);g.box((0,-.035,-.085),(.05,.04,.012),'#f7f1e2');g.ell((0,-.035,-.1),(.022,.026,.01),'#e3202f');g.box((0,-.008,-.1),(.014,.008,.01),'#549a37');g.box((-.065,.0,-.055),(.008,.04,.008),'#ffc0c8')
# --- graines : sachet avec dessin
SG=dict(ble=["  y  "," yyy ","  y  "," yyy ","  o  ","  o  "],carotte=[" g g ","  g  "," ooo "," ooo ","  o  ","  o  "],pomme_terre=["     "," pp  ","pppp ","pdppp"," pppp","  pp "],fraise=["  g  "," ggg ","rrrrr","rwrwr"," rrr ","  r  "],tomate=["  g  "," ggg ","rrrrr","rrrrr","rrrrr"," rrr "],mais=["  y  "," yoy ","gyyyg","gyoyg"," ggg ","  g  "],piment=["   g "," rgg "," rr  ","  rr ","  rrr","   rr"],citrouille=["  g  ","  g  "," ooo ","oOoOo","oOoOo"," ooo "],melon=["     "," gGg ","gGgGg","GgGgG","gGgGg"," gGg "],fruit_ambre=["  g  ","  b  "," aaa ","aaaaa","aaaaa"," aaa "])
SC=dict(y='#f2c02e',o='#f07d18',O='#c9560f',g='#4f9a37',G='#1f5a2a',r='#e3202f',w='#ffe08a',p='#c99a5c',d='#8a6234',a='#ffa41a',b='#7a4a30')
def seed(g,n):
    k=n[7:];v=g.vs;c1,c2=('#e9dcc0','#cdbb94') if k!='fruit_ambre' else ('#4a3a5c','#362a46')
    g.box((0,-.015,0),(.085,.115,.035),c1);g.box((0,.09,0),(.075,.02,.03),c2);g.box((0,.115,0),(.09,.015,.02),c1);g.box((0,-.12,0),(.075,.012,.03),c2);g.cyl((0,.085,0),.001,.001,c1)
    [g.box((x,.09,-.03),(.008,.008,.012),'#b5432f') for x in np.arange(-.06,.07,.03)];r=SG[k];W=5
    g.box((0,-.03,-.034),(.063,.068,.008),'#fffaf0' if k!='fruit_ambre' else '#1f1730')
    R=[''.join(ch*2 for ch in l) for l in r]
    g.pix(sum([[l] for l in r],[]),SC,(-2*.0225,-.03-2.5*.02,-.05),'xy',thick=1) if 0 else None
    for j,l in enumerate(r):
        for i,ch in enumerate(l):
            if ch!=' ': g.ib(int(-4+i*2-1),int(3-j*2-1)-1,-4,int(-4+i*2+1),int(3-j*2+1)-1,-3,SC[ch],1 if ch=='a' else 0)
for c in DC.CROPS: IT['graine_'+c]=(seed,.0125,(0,0,0),'face')
# --- armures
AM=dict(cuir=('#7a4a2a','#94603a','#d6bd86'),os=('#b5a47e','#e0d5b8','#7a4a2a'),ecaille=('#2f6447','#4f9468','#d8a93a'),cristal=('#5f6b77','#36b5dc','#a5f6ff'))
def tex(m):
    a,b,c=AM[m];A=[rgb(a),rgb(b),rgb(shade(b,1.3))]
    if m=='ecaille': return lambda P:np.array(A)[np.where(np.floor(P[:,1]/.03+.01).astype(int)%2==0,(np.floor((P[:,0]+P[:,2])/.02).astype(int)%3),(np.floor((P[:,0]+P[:,2])/.02+1.5).astype(int)%3))]
    if m=='cristal': return pal([shade(b,.7),b,shade(b,1.35)],.07,3)
    if m=='os': return pal([a,b,b,'#f0e8d2'],.05,1,(1,.6,1))
    return pal([a,b,b],.08,2)
@item(*['casque_'+m for m in AM],vs=.02,v='face')
def f(g,n):
    m=n[7:];a,b,c=AM[m];k=1 if m=='cristal' else 0;g.ell((0,0,0),(.17,.19,.185),tex(m));g.ell((0,-.02,0),(.135,.165,.15),None);g.add((-.3,-.3,-.3),(.3,.3,.3),lambda P:P[...,1]<-.12,None);g.box((0,-.06,-.15),(.095,.065,.09),None);g.add((-.2,-.02,-.2),(.2,.02,.2),lambda P:(np.abs(P[...,1]-.02)<.02)&(np.hypot(P[...,0]/.18,P[...,2]/.195)<1)&(np.hypot(P[...,0]/.145,P[...,2]/.16)>1),c if m!='cristal' else a)
    if m=='cuir': g.ell((0,.19,0),(.03,.02,.03),c);[g.box((s*.16,-.12,0),(.015,.06,.03),a) for s in(-1,1)]
    if m=='os': [g.path([(s*.14,.08,-.03),(s*.23,.13,-.03),(s*.25,.24,-.05)],.034,.01,'#f7f0dc') for s in(-1,1)];[g.cap((x,-.0,-.18),(x,-.06,-.19),.016,.008,'#fffaf0') for x in(-.06,-.02,.02,.06)]
    if m=='ecaille': [g.box((0,.17+.02*math.sin(i),-.13+i*.045),(.012,.035+.01*(i%2),.02),c) for i in range(7)]
    if m=='cristal': [g.cap((s*.03*i,.15,-.03),(s*.055*i,.28-.04*i,.02),.026,.008,c,1) for i in(0,1,2) for s in(-1,1)];g.box((0,.06,-.18),(.03,.03,.02),c,1)
@item(*['plastron_'+m for m in AM],vs=.02,v='face')
def f(g,n):
    m=n[9:];a,b,c=AM[m];t=tex(m);g.box((0,0,0),(.17,.2,.09),t);g.box((0,.19,0),(.07,.04,.1),None);g.box((0,-.17,0),(.18,.03,.1),a);g.box((0,-.17,-.1),(.03,.025,.02),'#d8a93a')
    for s in(-1,1): g.ell((s*.2,.16,0),(.075,.07,.095),t);g.box((s*.17,-.02,0),(.02,.1,.06),shade(a,.8)) 
    if m=='cuir': g.path([(-.13,.17,-.095),(.0,.0,-.1),(.13,-.13,-.095)],.02,.02,c);[g.box((s*.05,y,-.095),(.01,.01,.01),c) for s in(-1,1) for y in(.08,.02)]
    if m=='os': [g.path([(0,y,-.1),(s*.08,y+.015,-.105),(s*.15,y-.02,-.08)],.018,.014,'#f7f0dc') for s in(-1,1) for y in(-.09,-.03,.03,.09)];g.box((0,0,-.1),(.02,.13,.015),'#fffaf0')
    if m=='ecaille': g.box((0,.1,-.1),(.05,.02,.012),c);g.box((0,.06,-.1),(.02,.03,.012),c)
    if m=='cristal': g.pix(["  c  "," ccc ","ccccc"," ccc ","  c  "],dict(c=c),(-.04,.0,-.1),'xy',thick=2,codes=dict(c=1));[g.cap((s*.21,.2,0),(s*.27,.3,0),.03,.008,c,1) for s in(-1,1)];g.box((0,.17,-.09),(.12,.012,.015),a)
@item(*['jambieres_'+m for m in AM],vs=.02,v='face')
def f(g,n):
    m=n[10:];a,b,c=AM[m];t=tex(m);g.box((0,.17,0),(.15,.05,.085),t);g.box((0,.21,0),(.155,.02,.09),a);g.box((0,.21,-.09),(.03,.02,.015),'#d8a93a')
    for s in(-1,1): g.box((s*.08,-.05,0),(.065,.18,.075),t);g.box((s*.08,-.05,-.08),(.045,.04,.015),c if m!='cristal' else c,1 if m=='cristal' else 0);g.box((s*.08,-.22,0),(.07,.02,.08),a)
    if m=='os': [g.cap((s*.08,-.03,-.09),(s*.08,.02,-.13),.022,.008,'#fffaf0') for s in(-1,1)]
@item('manteau',vs=.02,v='face')
def f(g,n):
    F=pal(['#6b5040','#856650','#a08268'],.06,1,(1,2,1));W=pal(['#e6dccb','#fbf6ec'],.05)
    g.add((-.24,-.28,-.12),(.24,.22,.12),lambda P:(np.abs(P[...,0])<.15+.16*np.clip((.2-P[...,1])/.5,0,1)**1.2+.012*np.sin(P[...,1]*60))&(np.abs(P[...,2])<.08)&(P[...,1]>-.27),F);g.ell((0,.2,0),(.17,.06,.12),W,rough=.2);g.box((0,-.02,-.08),(.025,.24,.014),W);g.box((0,-.26,0),(.27,.025,.09),W);g.ell((0,.15,-.12),(.03,.03,.02),'#d8a93a')
@item('cape_plumes',vs=.02,v='face')
def f(g,n):
    A=['#1f6f9c','#2f9fc8','#37b89a','#e8a02e','#d8443a']
    for r in range(6):
        y=.17-r*.075;w=.11+r*.03
        for i in range(-3,4): x=i*w/3;g.ell((x+(r%2)*.015,y-.03,-.02-.008*(5-r)),(.03,.06,.022),A[min(4,(r+abs(i)%2))])
    g.box((0,.2,-.02),(.12,.025,.05),'#d8a93a');g.ell((0,.2,-.08),(.03,.03,.02),'#ffa41a',1);[g.cap((s*.1,.2,-.02),(s*.2,.27,-.0),.03,.012,'#2f9fc8') for s in(-1,1)]
@item('masque_plongee',vs=.02,v='face')
def f(g,n):
    g.add((-.18,-.12,-.12),(.18,.12,.05),lambda P:(np.abs(P[...,0]/.17)**3+np.abs(P[...,1]/.105)**3<1)&(np.abs(P[...,2]+.03)<.06),'#22282e');g.add((-.18,-.12,-.12),(.18,.12,.0),lambda P:(np.abs(P[...,0]/.135)**3+np.abs((P[...,1]-.01)/.07)**3<1)&(P[...,2]<-.07)&(P[...,2]>-.1),pal(['#4fb8dc','#7fd6ee'],.1));g.add((-.05,-.12,-.12),(.05,-.02,-.05),lambda P:np.abs(P[...,0])<.035+(-.02-P[...,1])*.1,'#22282e')
    [g.box((x,.02+x*.6+.06,-.092),(.012,.02,.012),'#ffffff') for x in(-.08,-.06)];g.path([(.17,-.1,-.02),(.2,.0,.0),(.2,.24,.0)],.026,.026,'#e8a02e');g.cyl((.2,.22,0),.03,.05,'#d8443a');g.path([(.17,-.1,-.02),(.1,-.13,-.07),(.04,-.12,-.08)],.022,.02,'#22282e');g.path([(-.16,.0,0),(-.1,.02,.14),(.1,.02,.14),(.16,0,0)],.02,.02,'#3f4850')
V=dict(pelle=(155,12,-42),mat=(150,24,0),outil=(72,12,-42),lance=(72,10,-45),cote=(80,8,-35),objet=(55,22,0),objet_h=(150,12,-28),arbalete=(140,38,0),face=(158,14,0))
import dressage_items;dressage_items.pose(item,arrow,MT);V.update(dressage_items.VUES) # objets du dressage
def VIEW(n): return V[IT[n][3]]
def make(n): f,vs,off,_=IT[n];g=G(vs,off);f(g,n);return mesh(g.grid(),vs,keepcav=True),vs
if __name__=='__main__': print('manquants',set(IDS)-set(IT),'en trop',set(IT)-set(IDS))
