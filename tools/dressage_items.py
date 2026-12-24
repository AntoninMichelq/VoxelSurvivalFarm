"""objets du dressage (voir docs/APPRIVOISEMENT.md) : sifflet, bola, somnifere, fleche soporifique, rations, selles ; mangeoire vide, garnie, comble.
Importe par decor_items.py et decor_build2.py ; export : python3 dressage_items.py (modeles et icones de ces objets seulement)"""
from decor import *
CU,CF,CO,OR=['#7a4a2a','#8a5632','#94603a'],['#4e2f1c','#5a3822'],'#d6bd86','#d8a93a';OS_=['#cdbd98','#e6dabc','#f4ecd6'];FEUILLE=['#2f7a44','#3f9a54','#64b85c']
W=['#5d4028','#6b4a30','#7a5230'];VIF=['#7a4bd0','#9a6cf0','#c3a2ff'] # bois ; violet du somnifere
def raies(cols,ax,pas,seed=0): A=np.array([rgb(c) for c in cols]);return lambda P:A[(np.floor(P[:,ax]/pas+.01).astype(int)+seed)%len(A)]
def noeud(g,c,r,col=CO): g.box(c,(r,r*.55,r*.55),col);g.box(c,(r*.55,r,r*.55),shade(col,.85))
def pose(item,arrow,mt):
    """inscrit les objets dans decor_items"""
    @item('sifflet',vs=.012,off=(.5,.5,.5),v='sifflet')
    def f(g,n): # os creuse : bec taille, trois trous, manchon de cuir rouge, cordon et plume
        g.path([(0,-.095,.012),(0,-.03,0),(0,.05,-.004),(0,.12,.008)],.031,.027,pal(OS_,.045,2,(1,2,1)));[g.ell((x,-.115,.014),(.028,.03,.03),pal(OS_[1:],.04)) for x in(-.022,.022)]
        g.box((0,.135,.034),(.05,.026,.016),None);g.box((0,.147,-.004),(.012,.006,.012),'#5a4a34');g.box((0,.088,-.03),(.018,.012,.012),'#4a3a28') # bec et lumiere
        for y in(.045,.012,-.021): g.box((0,y,-.03),(.008,.008,.012),'#4a3a28')
        g.cyl((0,-.066,.006),.036,.03,raies(['#c23a2e','#e8a02e'],1,.012));g.path([(.03,-.055,0),(.085,-.02,-.01),(.13,-.07,-.01),(.115,-.15,-.005),(.05,-.17,0),(.02,-.08,.0)],.009,.009,CO)
        g.box((.115,-.155,-.005),(.017,.017,.017),'#e8a02e');g.path([(.118,-.175,-.005),(.135,-.25,-.0)],.019,.006,raies(['#2f9fc8','#8fd6ee'],1,.012))
    @item('bola',vs=.018,off=(.5,.5,.5),v='bola')
    def f(g,n): # trois pierres ceintes de cordes, reliees au meme noeud
        P=[(0,-.155,.17),(0,-.17,-.15),(0,.185,.03)]
        for i,(x,y,z) in enumerate(P):
            q=np.array([x,y,z]);u=q/np.linalg.norm(q);m=q*.5+np.array([0,-.035 if i<2 else 0,.03 if i==2 else 0]);g.path([(0,0,0),tuple(m),tuple(q)],.013,.013,raies([CO,'#a98a55'],1 if i==2 else 2,.03));c=['#878d93','#7a6a5a','#6d7f86'][i]
            g.ell(q,(.082,.082,.082),pal([shade(c,.82),c,shade(c,1.18)],.06,i+3),rough=.05);t=np.cross(u,[1,0,0])
            g.add(q-.1,q+.1,lambda R,q=q,t=t:(np.abs((R-q)@t)<.011)&(np.linalg.norm(R-q,axis=-1)<.094),CO);g.add(q-.1,q+.1,lambda R,q=q:(np.abs((R-q)[...,0])<.011)&(np.linalg.norm(R-q,axis=-1)<.094),'#a98a55');g.box(q-u*.088,(.02,.02,.02),'#a98a55')
        g.ell((0,0,0),(.036,.036,.036),raies(['#c23a2e','#8f2a22'],1,.018))
    @item('somnifere',vs=.016,v='objet')
    def f(g,n): # fiole trapue, liquide violet lumineux, etiquette a la lune
        g.ell((0,-.05,0),(.105,.088,.105),'#dfe6f2');g.ell((0,-.066,0),(.106,.075,.106),pal(VIF,.05),1);g.cyl((0,.02,0),.045,.075,'#dfe6f2');g.cyl((0,.085,0),.056,.022,'#c3cad8');g.cyl((0,.10,0),.04,.05,pal(W,.03));g.cyl((0,.035,0),.05,.02,CO);g.path([(.045,.045,-.02),(.085,.01,-.04),(.075,-.04,-.075)],.009,.009,CO)
        g.box((.055,-.06,-.095),(.05,.045,.02),'#f3ead6');g.pix([" cc","cc ","c  ","cc "," cc"],dict(c='#5a3aa8'),(.035,-.09,-.118),'xy',thick=2);g.cyl((0,-.137,0),.066,.018,'#c3cad8');g.box((-.045,.0,-.088),(.012,.03,.01),'#ffffff')
        for x,y,z in((-.05,-.02,-.10),(-.075,-.07,-.075),(-.02,-.10,-.1)): g.box((x,y,z),(.009,.009,.009),'#f0e6ff',1)
    @item('fleche_sommeil',v='outil')
    def f(g,n): # la fleche de fer, une fiole violette derriere la pointe et l'empennage assorti
        arrow(g,'fer');v=g.vs
        g.ell((0,.325,0),(.036,.052,.036),pal(VIF,.03),1);g.cyl((0,.265,0),.03,.016,CO);g.cyl((0,.372,0),.026,.016,CO)
        for k in(1,2,3):
            for s in(-1,1): c=['#8a5ae0','#e6dcff'][k%2];g.ib(0,-14-k//2,s*k,1,-5-k,s*k+1,c);g.ib(s*k,-14-k//2,0,s*k+1,-5-k,1,['#8a5ae0','#e6dcff'][(k+1)%2])
    def paquet(g,fond,bord,deco):
        """ration : pain de nourriture dans une large feuille, ficele en croix"""
        g.box((0,-.075,0),(.165,.022,.125),pal(FEUILLE,.05,3));g.ell((0,-.02,0),(.165,.10,.12),pal(FEUILLE,.045,1,(1,1,3)),flatb=.7);g.ell((0,.035,0),(.145,.085,.10),pal(fond,.035,2));g.ell((0,.012,0),(.158,.05,.112),pal(FEUILLE[1:],.04,5));deco(g)
        for s in(-1,1): g.cap((s*.15,-.02,0),(s*.205,.03,.0),.05,.018,pal(FEUILLE[1:],.04,s+2),sy=.6)
        g.add((-.012,-.1,-.2),(.012,.2,.2),lambda P:(((P[...,2]/.132)**2+((P[...,1]-.005)/.128)**2)<1)&(P[...,1]>-.1)&(np.abs(P[...,0])<.012),CO);noeud(g,(0,.133,0),.028)
    @item('ration_viande',vs=.018,v='ration')
    def f(g,n):
        def d(g):
            for x,z,c in((-.075,-.03,'#c9483a'),(.07,.02,'#b23a30'),(.02,-.06,'#d9604e')): g.ell((x,.095,z),(.055,.038,.045),pal([shade(c,.85),c],.03));g.box((x+.01,.128,z),(.02,.008,.009),'#f3e3d6')
            g.cap((-.10,.10,.05),(-.165,.175,.07),.018,.018,'#efe6cf');[g.ell((-.17+a,.185,.07+b),(.022,.022,.022),'#fbf5e6') for a,b in((-.012,0),(.014,.004))]
        paquet(g,['#7a2f26','#9a4030','#b5523c'],None,d)
    @item('ration_verte',vs=.018,v='ration')
    def f(g,n):
        def d(g):
            for i,(x,z) in enumerate(((-.09,-.02),(-.055,.045),(.09,.03),(.045,-.055))): g.ell((x,.10,z),(.034,.034,.034),pal([['#c8324a','#e4506a'],['#4a63c8','#6f8ae6']][i%2],.03))
            g.cap((-.02,.10,.03),(.115,.155,-.045),.032,.012,pal(['#e8741c','#ff9434'],.03));[g.cap((-.03,.105,.035),(-.075+a,.17,.05+b),.012,.008,FEUILLE[1]) for a,b in((0,0),(.03,.03),(-.02,-.03))]
        paquet(g,['#a98a3e','#c9a852','#dcc070'],None,d)
    @item('ration_poisson',vs=.018,v='ration')
    def f(g,n):
        def d(g):
            for s,z in((1,-.045),(-1,.045)):
                B=['#5f8fb0','#86b4cc'] if s>0 else ['#c98a5a','#e2aa78'];g.ell((s*.01,.105,z),(.115,.036,.036),lambda P,B=B:np.where((P[:,1]>.105)[:,None],rgb(B[0]),rgb('#dfe9ee')));[g.cap((-s*.105,.105,z),(-s*.165,.105+q*.04,z),.014,.016,B[0]) for q in(-1,1)];g.box((s*.09,.118,z-.028),(.009,.009,.012),'#1c2228');g.box((s*.045,.105,z),(.008,.03,.04),shade(B[0],.75))
        paquet(g,['#6f8f9a','#8fb0ba','#b0ccd2'],None,d)
    # --- selles : la meme sellerie que sur le dos des betes (sieges.py), posee sur un arceau de tapis
    def tapis(g,l,h,e,fond,motif,bord):
        """couverture en arche : l demi-longueur (z), h hauteur des pans, e demi-largeur"""
        v=g.vs;R=lambda P:np.where(P[...,1]>0,np.hypot(P[...,0],P[...,1]),np.abs(P[...,0]));A=lambda P:np.where(P[...,1]>0,np.abs(np.arctan2(P[...,0],np.maximum(P[...,1],1e-6)))*e,e*math.pi/2-P[...,1]);M=e*math.pi/2+h
        lo,hi=(-e-2*v,-h-2*v,-l),(e+2*v,e+2*v,l);g.add(lo,hi,lambda P:(np.abs(R(P)-e)<v)&(A(P)<M),fond);g.add(lo,hi,lambda P:(np.abs(R(P)-e)<v)&(A(P)<M)&((A(P)>M-2*v)|(np.abs(P[...,2])>l-2*v)),bord)
        g.add(lo,hi,lambda P:(np.abs(R(P)-e-.3*v)<v*.8)&(A(P)<M-3*v)&(np.abs(P[...,2])<l-3*v)&((A(P)>M-4*v)|(np.abs(P[...,2])>l-4*v)),motif);g.add((-e-2*v,-h-3*v,-l),(e+2*v,-h+v,l),lambda P:(np.abs(np.abs(P[...,0])-e)<v)&(P[...,1]<-h+v)&(np.floor(P[...,2]/v+.01).astype(int)%2==0),CO)
    def assise(g,cu,cf,met,y,l=.17,w=.10):
        s=lambda P:y-.6*w*(P[...,0]/.17)**2+np.where(P[...,2]>l*.45,.13*np.clip((P[...,2]-l*.45)/(l*.4),0,1)*(1-.45*(P[...,0]/.16)**2),0)+np.where(P[...,2]<-l*.6,.10*np.clip((-P[...,2]-l*.6)/(l*.3),0,1)*(1-(P[...,0]/.14)**2),0)
        L=lambda P:w*(.75+.5*np.clip((P[...,2]+l*.3)/(l),0,1));g.add((-.2,-.05,-l),(.2,y+.2,l),lambda P:(np.abs(P[...,0])<L(P))&(P[...,1]<s(P))&(np.abs(P[...,2])<l),pal(cu,.05,5));g.add((-.2,y-.03,-l*.55),(.2,y+.2,l*.5),lambda P:(np.abs(P[...,0])<L(P)*.6)&(P[...,1]<s(P)+g.vs*.2)&(P[...,1]>s(P)-g.vs*1.3),shade(cu[2],1.12))
        g.box((0,y+.12,-l+.02),(.018,.045,.018),cf[0]);g.ell((0,y+.165,-l+.02),(.036,.018,.036),met)
    def quartier(g,cu,cf,e,h,l,met,etr=True):
        v=g.vs
        for s in(-1,1):
            g.add((s*(e+v)-v,-h,-l),(s*(e+v)+v,e*.7,l),lambda P:((P[...,2]/l)**4+((P[...,1]+h*.25)/(h*.72+e*.3))**4<1),cf[0]);g.add((s*(e+v)-v,-h,-l),(s*(e+v)+v,e*.7,l),lambda P:((P[...,2]/l)**4+((P[...,1]+h*.25)/(h*.72+e*.3))**4<.62),pal(cu,.05,3))
            if etr: x=s*(e+2.4*v);g.box((x,-h*.55,-.015),(v*.6,h*.5,.014),cf[0]);y=-h*1.12;g.box((x,y,-.015),(v*.7,v*.5,.045),met);[g.box((x,y+.035,-.015+q*.04),(v*.7,.04,v*.5),met) for q in(-1,1)]
    def rouleau(g,z,y,l,a,b): g.cyl((-l,y,z),.05,2*l,a,ax=0);g.cyl((-l-g.vs,y,z),.045,2*l+2*g.vs,lambda P:np.array([rgb(a),rgb(b)])[(np.hypot(P[:,1]-y,P[:,2]-z)/g.vs/1.1).astype(int)%2],ax=0);[g.cyl((s*l*.55-g.vs,y,z),.058,2*g.vs,CF[0],ax=0) for s in(-1,1)]
    @item('selle',vs=.02,v='selle')
    def f(g,n): tapis(g,.27,.05,.15,'#d9c08a','#f0e2bd','#a8362c');quartier(g,CU,CF,.15,.13,.17,OR);assise(g,CU,CF,OR,.215,.19,.125);rouleau(g,.245,.215,.15,'#a8362c','#7a2620')
    @item('selle_grande',vs=.026,v='selle')
    def f(g,n): # nacelle : plancher, banc rouge, toiles, lanterne
        v=g.vs;tapis(g,.40,.06,.24,'#2f5f7a','#e8c45a','#234a60');[g.box((0,-.05,u),(.29,.13,.03),CF[1]) for u in(-.2,.2)];tapis(g,.40,.06,.24,'#2f5f7a','#e8c45a','#234a60');[g.box((s*.27,-.02,u),(.02,.16,.03),CF[1]) for u in(-.2,.2) for s in(-1,1)];[g.box((s*.29,-.02,u),(.012,.035,.045),OR) for u in(-.2,.2) for s in(-1,1)]
        y=.30;g.box((0,y,0),(.27,.03,.38),raies(['#a87c4a','#b98a55','#c99a62'],0,.078));[g.box((s*.26,y+.0,0),(.02,.04,.39),W[1]) for s in(-1,1)]
        for s in(-1,1):
            for u in(-.37,.37): g.box((s*.26,y+.17,u),(.026,.18,.026),W[2]);g.box((s*.26,y+.36,u),(.034,.02,.034),OR)
            g.box((s*.27,y+.17,0),(.014,.115,.34),'#efe6d4');g.box((s*.274,y+.25,0),(.016,.014,.34),'#e8c45a');g.pix(["c c c","c c c"," ccc ","  c  ","  c  "],dict(c='#e8c45a'),(s*.284,y+.08,-2*v),'zy',thick=1);g.box((s*.26,y+.31,0),(.022,.018,.37),W[1])
        g.box((0,y+.09,.13),(.19,.09,.12),raies(W,0,.08));g.box((0,y+.19,.13),(.18,.025,.115),pal(['#a8362c','#bd4a3c'],.05));g.box((0,y+.32,.26),(.19,.16,.022),raies(W,0,.08));g.box((0,y+.33,.235),(.15,.11,.014),'#a8362c');g.box((-.27,y+.24,-.45),(.04,.055,.04),'#3a4048');g.box((-.27,y+.235,-.45),(.045,.034,.045),'#ffc24a',1);g.box((-.27,y+.31,-.43),(.012,.02,.05),'#7f8a94')
    @item('selle_mer',vs=.02,v='selle')
    def f(g,n): # cuir marin, nacre, corail : guidon et poignees
        cu,cf,na=['#2f6d6a','#3a8580','#4a9a92'],['#1d4a4c','#255a5a'],'#efe6cc';tapis(g,.27,.05,.15,'#dfe9e4','#c8643c','#c8643c');quartier(g,cu,cf,.15,.12,.16,na,False);assise(g,cu,cf,na,.215,.19,.125)
        for s in(-1,1): g.path([(s*.12,.17,-.19),(s*.15,.27,-.21),(s*.15,.36,-.225)],.018,.018,'#e8e0cc');g.cyl((s*.15-.04,.37,-.225),.022,.08,cf[0],ax=0);[g.box((s*.19,-.10,u),(.02,.025,.025),na) for u in(-.17,.17)]
        rouleau(g,.235,.225,.14,'#c8643c','#9a4526');g.cap((.10,.27,.235),(.17,.37,.235),.02,.012,'#ff8a5c');g.cap((.14,.32,.235),(.20,.33,.235),.014,.01,'#ff8a5c')
    @item('selle_vol',vs=.02,v='selle')
    def f(g,n): # cuir clair, tapis bleu et plumes : legere, hautes poignees
        cu,cf=['#b98a5a','#c99c6c','#d6ad80'],['#7a4c2c','#8a5a36'];tapis(g,.25,.03,.14,'#efe6d2','#3a6fb0','#3a6fb0');quartier(g,cu,cf,.14,.10,.14,OR,False);assise(g,cu,cf,OR,.20,.18,.115)
        for s in(-1,1): g.path([(s*.11,.16,-.17),(s*.14,.28,-.20),(s*.14,.36,-.22)],.016,.016,'#8f6540');g.cyl((s*.14-.04,.37,-.22),.022,.08,cf[0],ax=0)
        for i,(a,c) in enumerate(((-.9,'#2f9fc8'),(-.3,'#e8a02e'),(.3,'#d8443a'),(.9,'#37b89a'))): d=np.array([math.sin(a),math.cos(a)]);g.cap((d[0]*.05,.23+d[1]*.03,.20),(d[0]*.15,.23+d[1]*.15,.23),.018,.03,c);g.cap((d[0]*.15,.23+d[1]*.15,.23),(d[0]*.17,.23+d[1]*.18,.235),.026,.012,'#f4efe2')
        g.box((0,.24,.20),(.07,.03,.02),cf[0]);g.ell((0,.245,.175),(.025,.025,.015),OR)
VUES=dict(sifflet=(165,14,-30),bola=(72,14,0),ration=(150,30,0),selle=(142,20,0))
def mangeoire(b,planks,W1,W2,W3,FE):
    """auge de planches sur treteaux, lien de corde ; « garni » puis « comble » se montrent selon le contenu"""
    X,Y,Z=b.N # 36 16 16
    for x in(3,X-6):
        b.b(x,0,1,x+3,5,Z-1,W2[1]).b(x,0,0,x+3,3,3,W2[0]).b(x,0,Z-3,x+3,3,Z,W2[0]).b(x,4,0,x+3,14,1,W2[2]).b(x,4,Z-1,x+3,14,Z,W2[2])
        for y in(6,11): b.b(x+1,y,0,x+2,y+1,1,FE).b(x+1,y,Z-1,x+2,y+1,Z,FE)
    b.b(1,5,2,X-1,7,Z-2,planks(2,4,W1,3,0))
    for i,y in enumerate((5,9)): b.b(0,y,1,X,y+4,2,planks(1,4,W1,i+1,0)).b(0,y,Z-2,X,y+4,Z-1,planks(1,4,W1,i+3,0)).b(0,y,2,1,y+4,Z-2,W1[(i+1)%3]).b(X-1,y,2,X,y+4,Z-2,W1[i%3])
    b.b(0,13,1,X,14,2,W3[1]).b(0,13,Z-2,X,14,Z-1,W3[1]).b(0,13,2,1,14,Z-2,W3[0]).b(X-1,13,2,X,14,Z-2,W3[0])
    for y in(7,8,9): b.b(16,y,0,20,y+1,1,CO if y%2 else '#b0935c').b(16,y,Z-1,20,y+1,Z,CO if y%2 else '#b0935c')
    b.b(17,6,0,19,10,1,'#b0935c')
    rs=np.random.default_rng(5);P_=pal(['#d9b25a','#efcf7a','#c4973f'],.09,2,(2,1,1));q=b.sub('garni',(18,7,8));b.b(1,7,2,X-1,11,Z-2,P_,g=q)
    for i in range(44): x,z=rs.integers(1,X-4),rs.integers(2,Z-3);b.b(x,11,z,x+rs.integers(2,4),12,z+1,['#efcf7a','#d9b25a','#8fb84a'][i%3],g=q)
    for x in(6,15,27): b.b(x,10,1,x+1,15,2,'#efcf7a',g=q) if x!=15 else None
    for x,z,c in((5,5,'#ff9434'),(24,9,'#e4572e'),(14,6,'#76b84a'),(29,5,'#c8324a')): b.b(x,11,z,x+3,13,z+2,c,g=q)
    q=b.sub('comble',(18,11,8));q.ell(b.p(18,12,8),(.78,.21,.26),P_,rough=.12);D=[(5,12,4,'#c8324a'),(9,13,9,'#ff9434'),(13,15,5,'#4a63c8'),(17,15,9,'#e4572e'),(21,15,4,'#76b84a'),(25,14,9,'#c8324a'),(30,12,6,'#ff9434')]
    for x,y,z,c in D: q.ell(b.p(x,y,z),(.085,.08,.085),pal([shade(c,.86),c],.05))
    q.ell(b.p(21,16,8),(.17,.10,.11),pal(['#9a4030','#b5523c'],.06));q.cap(b.p(24,16,8),b.p(28,18,8),.045,.035,'#efe6cf');[q.ell(b.p(28.6,18+a,8),(.05,.05,.05),'#fbf5e6') for a in(0,1)] # un gigot sur la paille
    q.ell(b.p(9,15,6),(.18,.06,.07),lambda P:np.where((P[:,1]>.75)[:,None],rgb('#5f8fb0'),rgb('#dfe9ee')));q.cap(b.p(5.6,15,6),b.p(4,16,6),.02,.07,'#5f8fb0')
if __name__=='__main__':
    import sys;from multiprocessing import Pool;import export_decor as X
    L=sys.argv[1:] or 'sifflet bola somnifere fleche_sommeil ration_viande ration_verte ration_poisson selle selle_grande selle_mer selle_vol mangeoire'.split()
    with Pool(3) as p: print(p.map(X.job,[(k,n) for n in L for k in((('build',) if n=='mangeoire' else ('items',))+('icones',))],chunksize=1))
