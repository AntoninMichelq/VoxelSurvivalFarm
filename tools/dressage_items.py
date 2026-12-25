"""objets du dressage (voir docs/APPRIVOISEMENT.md) : sifflet, bola, somnifere, fleche soporifique, rations, selles ; mangeoire vide, garnie, comble.
Importe par decor_items.py et decor_build2.py ; export : python3 dressage_items.py (modeles et icones de ces objets seulement)"""
from formes_objets import *
CU,CF,CO,OR=['#7a4a2a','#8f5832','#a66c42'],['#4e2f1c','#5f3c24'],'#d6bd86','#e0ae3a';OS_=['#d9c69a','#f0e6c8','#fbf4e2'];FEUILLE=['#2f8a48','#48a85a','#74c46a']
VI=['#7a4bd0','#a272f8','#d2b8ff'] # violet du somnifere
def pose(item,fleche):
    """inscrit les objets dans decor_items"""
    @item('sifflet',v='sifflet')
    def f(g,n): # os creuse : bec taille, trois trous, manchon de cuir rouge, cordon et plume
        g.tuyau([(0,-.1,.012),(0,-.03,0),(0,.05,-.004),(0,.13,.008)],[.034,.029,.03,.033],OS_[1],10,3,'plat');[g.boule((x,-.115,.014),(.03,.032,.03),OS_[2],8,5) for x in(-.022,.022)]
        g.tour((0,.125,.007),[(.033,0),(.024,.04),(.018,.045),(0,.045)],OS_[2],10,angle=80);g.pave((-.014,.085,-.036),(.014,.108,-.02),'#4a3428',.004)
        for y in(.052,.018,-.016): g.boule((0,y,-.03),(.009,.009,.005),'#4a3428',7,3)
        g.tour((0,-.075,.006),[(.03,0),(.039,.005),(.039,.018),(.036,.021),(.039,.024,OR),(.039,.034,OR),(.03,.038,OR)],'#d8443a',10,angle=80);g.tuyau([(.03,-.055,0),(.085,-.02,-.01),(.13,-.07,-.01),(.118,-.15,-.005)],.008,CO,6)
        g.boule((.117,-.155,-.005),.018,OR,8,5);g.feuille([(.118,-.165,-.005),(.13,-.215,-.004),(.14,-.27,0)],.026,'#3fb4e4',n=6,haut=(0,0,1))
    @item('bola',v='bola')
    def f(g,n): # trois pierres ceintes de cordes, reliees au meme noeud
        for i,q in enumerate(((0,-.155,.17),(0,-.17,-.15),(0,.185,.03))):
            q=np.array(q);u=q/np.linalg.norm(q);m=q*.5+np.array([0,-.035 if i<2 else 0,.03 if i==2 else 0]);g.tuyau([(0,0,0),m,q],.014,CO,5,2,'plat');g.caillou(q,.082,['#8f979e','#a08470','#7d95a0'][i],i+3,10,7,force=.06,angle=70)
            g.anneau(q,.081,.012,CO,12,4,(1,0,0));g.anneau(q,.081,.012,'#b59258',12,4,np.cross(u,[1,0,0]))
        g.boule((0,0,0),.034,'#d8443a',9,6)
    @item('somnifere',v='objet')
    def f(g,n): # fiole trapue, liquide violet lumineux, etiquette a la lune
        g.tour((0,-.14,0),[(.05,0),(.085,.025),(.108,.075),(.1,.12)],VI[0],14,code=1,angle=70);g.tour((0,-.145,0),[(0,0),(.066,0),(.066,.012),(.05,.018)],'#c3cad8',12);g.tour((0,-.14,0),[(.1,.12),(.075,.155),(.045,.175),(.042,.22),(.056,.226),(.056,.244),(.04,.248)],'#e2ebf5',14,angle=60);g.tour((0,.1,0),[(.036,0),(.041,.045),(.034,.055),(0,.055)],'#a3713f',10)
        g.tour((0,.035,0),[(.043,0),(.054,.006),(.054,.018),(.043,.024)],CO,12,angle=80);A=np.linspace(math.radians(70),math.radians(290),9)
        with g.a((0,-.07,-.106)): g.tour((0,0,.012),[(.052,0),(.05,.012),(0,.014)],'#fbf4e2',14,(0,0,-1));g.prisme([(math.cos(a)*.034,math.sin(a)*.034) for a in A]+[(math.cos(a)*.026+.014,math.sin(a)*.03) for a in A[::-1]],-.007,.0,'#5a3aa8',0)
        g.tuyau([(-.077,.0,-.045),(-.094,-.04,-.045),(-.092,-.075,-.045)],.008,'#ffffff',5);[g.boule((x,y,z),.011,VI[2],6,4,code=1) for x,y,z in((.08,-.03,-.06),(.088,-.075,-.055),(.07,-.1,-.062))]
    @item('fleche_sommeil',v='outil')
    def f(g,n): # la fleche de fer, une fiole violette derriere la pointe et l'empennage assorti
        from decor_items import ICO
        fleche(g,'fer',('#8a5ae0','#e6dcff'));k=1.4 if ICO[0] else 1;g.tour((0,.245,0),[(.01,0),(.024*k,.008),(.032*k,.045),(.024*k,.082),(.01,.09)],VI[1],10,code=1,angle=80);[g.tour((0,y,0),[(.014,0),(.024*k,.005),(.024*k,.014),(.014,.019)],CO,9,angle=80) for y in(.232,.328)]
    def paquet(g,fond):
        """ration : nourriture dans une large feuille, ficelee en croix"""
        g.tour((0,-.1,0),[(0,0),(.1,0),(.145,.03),(.155,.075),(.14,.1)],FEUILLE[1],14,e=(1.08,.8),angle=70);g.boule((0,0,0),(.148,.095,.108),fond,14,5,bas=-.3)
        for i in range(6): a=i*math.pi/3+.5;d=np.array([math.cos(a)*1.08,0,math.sin(a)*.8]);g.feuille([d*.13+(0,-.05,0),d*.16+(0,.015,0),d*.2+(0,.05,0)],.07,FEUILLE[i%2*2],n=6,haut=tuple(d),ep=.2,bouts='plat')
        g.tuyau([(-.166,-.03,0),(-.12,.065,0),(0,.102,0),(.12,.065,0),(.166,-.03,0)],.011,CO,4,2,'plat');g.tuyau([(0,-.03,-.124),(0,.065,-.088),(0,.102,0),(0,.065,.088),(0,-.03,.124)],.011,CO,4,2,'plat')
    def noeud(g): g.boule((0,.115,0),(.024,.018,.02),CO,8,5);[g.boule((s*.035,.122,0),(.024,.012,.015),CO,6,3) for s in(-1,1)]
    @item('ration_viande',v='ration')
    def f(g,n):
        paquet(g,'#a8452f');noeud(g)
        for x,z,c in((-.075,-.045,'#e2495a'),(.075,.03,'#d23a4a'),(.065,-.055,'#f0626c')): g.boule((x,.08,z),(.05,.032,.04),c,9,4);g.boule((x,.108,z),(.02,.008,.013),'#fbe0d4',7,4)
        g.tuyau([(-.06,.07,.05),(-.15,.165,.065)],.018,'#fbf4e2',7,0);[g.boule((-.157+a,.175+b,.068),.023,'#fbf4e2',7,5) for a,b in((-.014,-.004),(.01,.012))]
    @item('ration_verte',v='ration')
    def f(g,n):
        paquet(g,'#d8b050');noeud(g)
        for x,z,c in((-.085,-.035,'#ea3f62'),(-.05,-.075,'#5a78e0'),(-.06,.045,'#5a78e0'),(.045,-.07,'#ea3f62')): g.boule((x,.075,z),.034,c,8,5)
        g.tuyau([(.02,.09,.04),(.07,.12,.0),(.13,.155,-.045)],[.036,.026,.006],'#ff8a2a',8,2);[g.feuille([(.02,.09,.04),(-.03+a*.5,.15,.055),(-.06+a,.18,.07+b)],.02,FEUILLE[2],n=5) for a,b in((0,0),(.05,.025))]
    @item('ration_poisson',v='ration')
    def f(g,n):
        paquet(g,'#8fc0d0')
        for s,z,c in((1,-.045,'#3f8fd4'),(-1,.045,'#e8864a')):
            g.boule((s*.01,.095,z),(.115,.038,.036),lambda P,c=c:np.where((P[:,1]>.0)[:,None],rgb(c),rgb('#eef6f8')),12,6);g.prisme([(-s*.095,.095),(-s*.165,.14),(-s*.15,.095),(-s*.165,.05)],z-.008,z+.008,c,.006)
            for d in(-1,1): g.boule((s*.085,.105,z+d*.026),(.011,.011,.006),'#ffffff',6,4);g.boule((s*.087,.105,z+d*.031),(.006,.007,.003),'#20242a',5,3)
    # --- selles : la meme sellerie que sur le dos des betes (sieges.py), posee sur un arceau de tapis
    def arche(e,h,b=0.,n=7): A=np.linspace(0,math.pi,n);return [(e,-h)]+[(math.cos(a)*e,math.sin(a)*e+b) for a in A]+[(-e,-h)]
    def drap(g,e,h,z0,z1,c,ep=.012,n=7):
        """couverture en arche entre z0 et z1, epaisseur ep"""
        P=arche(e+ep,h,0,n)+arche(e,h,0,n)[::-1];g.prisme(P,z0,z1,c,0)
    def tapis(g,l,h,e,fond,motif,bord):
        drap(g,e,h,-l,l,fond);[drap(g,e-.004,h+.012,*sorted((s*(l+.006),s*(l-.03))),bord,.022) for s in(-1,1)];[drap(g,e,h-.03,*sorted((s*(l-.05),s*(l-.068))),motif,.017) for s in(-1,1)]
        for s in(-1,1): g.pave((s*(e-.004),-h-.014,-l),(s*(e+.018),-h+.018,l),bord,.006);[g.cap((s*(e+.007),-h-.01,z),(s*(e+.007),-h-.05,z),.012,.018,CO,5,bouts='plat') for z in np.linspace(-l+.04,l-.04,5)]
    def assise(g,cu,cf,met,y,l=.17,w=.10):
        g.prisme(courbe([(-w*.55,-l*.95),(w*.55,-l*.95),(w*.8,-l*.2),(w*1.2,l*.5),(w*1.05,l*.95),(-w*1.05,l*.95),(-w*1.2,l*.5),(-w*.8,-l*.2)],2,True),y-.065,y+.0,cu[2],.028,ax=1)
        with g.a((0,y-.04,l*.95),rx=14): g.prisme(courbe([(-w*1.15,0),(w*1.15,0),(w*1.05,.08),(w*.55,.135),(-w*.55,.135),(-w*1.05,.08)],2,True),-.03,.03,cf[1],.02);g.prisme(courbe([(-w*.85,.02),(w*.85,.02),(w*.8,.075),(w*.45,.11),(-w*.45,.11),(-w*.8,.075)],2,True),-.036,-.02,cu[1],.006)
        g.tuyau([(-w*.75,y-.02,-l*.85),(0,y+.045,-l*.95),(w*.75,y-.02,-l*.85)],.03,cf[1],7,2);g.cap((0,y+.03,-l*.95),(0,y+.11,-l*1.05),.022,.018,cf[1],7,bouts='plat');g.boule((0,y+.125,-l*1.07),(.04,.024,.04),met,9,5)
    def quartier(g,cu,cf,e,h,l,met,etr=True):
        D=rond([(-l,.02),(-l*.95,-h*.6),(-l*.4,-h*1.1),(l*.4,-h*1.1),(l*.95,-h*.6),(l,.02),(l*.6,e*.6),(-l*.6,e*.6)],.03,1)
        for s in(-1,1):
            B_=(s<0,s>0);g.prisme(D,*sorted((s*(e+.012),s*(e+.03))),cf[0],.006,ax=0,bouts=B_);g.prisme(D*.86,*sorted((s*(e+.024),s*(e+.04))),cu[1],.007,ax=0,bouts=B_)
            if etr: x=s*(e+.055);y=-h*1.0;g.pave((x-.006,y,-.028),(x+.006,.06,-.002),cf[0],.004);g.tuyau([(x,y,-.015),(x,y-.05,-.06),(x,y-.075,-.05),(x,y-.075,.02),(x,y-.05,.03)],.011,met,6,0,ferme=True)
    def rouleau(g,z,y,l,a,b):
        g.cap((-l,y,z),(l,y,z),.05,None,a,10,bouts='plat')
        for s in(-1,1): g.tour((s*l,y,z),[(.05,0),(.045,.006,b),(.03,.008,a),(.016,.009,b),(0,.009,b)],a,10,(s,0,0),angle=80);g.tour((s*l*.55-.018,y,z),[(.049,0),(.057,.004),(.057,.032),(.049,.036)],CF[0],10,(1,0,0),angle=80)
    @item('selle',v='selle')
    def f(g,n): tapis(g,.27,.05,.15,'#ecd298','#fbf0d0','#c8402f');quartier(g,CU,CF,.15,.13,.17,OR);assise(g,CU,CF,OR,.215,.19,.125);rouleau(g,.245,.215,.15,'#c8402f','#7f241c')
    @item('selle_grande',v='selle')
    def f(g,n): # nacelle : plancher, banc rouge, toiles, lanterne
        y=.30;tapis(g,.40,.06,.24,'#34789c','#f0c84a','#245a78');[drap(g,.246,.1,u-.03,u+.03,CF[1],.022) for u in(-.2,.2)];[g.pave((s*.262,-.05,u-.04),(s*.285,.02,u+.04),OR,.006) for u in(-.2,.2) for s in(-1,1)]
        for i in range(5): g.pave((-.28+.112*i,y-.03,-.38),(-.168+.112*i,y+.03,.38),['#b98a55','#cc9c66'][i%2],.012)
        for s in(-1,1):
            for u in(-.37,.37): g.cap((s*.26,y-.02,u),(s*.26,y+.35,u),.028,None,'#7f5434',7,bouts='plat');g.boule((s*.26,y+.365,u),.036,OR,7,4)
            g.pave((s*.248,y+.05,-.345),(s*.272,y+.28,.345),'#f6ecd8',.008);g.pave((s*.244,y+.235,-.345),(s*.277,y+.26,.345),'#f0c84a',.004);g.cap((s*.26,y+.31,-.37),(s*.26,y+.31,.37),.024,None,'#8f6040',7);x=s*.274
            g.prisme(rond([(-.05,y+.2),(-.02,y+.11),(0,y+.06),(.02,y+.11),(.05,y+.2),(0,y+.15)],.006,1),x-.006,x+.006,'#e0a02e',.004,ax=0)
        g.pave((-.19,y+.03,.02),(.19,y+.17,.25),'#8f6040',.015);g.pave((-.185,y+.16,.01),(.185,y+.22,.245),'#d8443a',.025);g.pave((-.19,y+.16,.235),(.19,y+.47,.285),'#8f6040',.02);g.pave((-.155,y+.22,.205),(.155,y+.43,.25),'#d8443a',.02)
        g.tour((-.27,y+.18,-.45),[(0,0),(.045,0),(.045,.015),(.036,.02),(.042,.05,'#ffc24a'),(.036,.085,'#ffc24a'),(.048,.09),(.02,.12),(0,.125)],'#3f4852',8);g.L[-1][2][(g.L[-1][1][:,0,0]>.8)]+=(0,1);g.tuyau([(-.27,y+.3,-.45),(-.27,y+.335,-.42),(-.26,y+.33,-.37)],.009,'#7f8a94',5)
    @item('selle_mer',v='selle')
    def f(g,n): # cuir marin, nacre, corail : guidon et poignees
        cu,cf,na=['#2f7d78','#3f9a92','#56b4a8'],['#1f5a5c','#2a6a6a'],'#fbf0d4';tapis(g,.27,.05,.15,'#eaf4ee','#ea7a4a','#ea7a4a');quartier(g,cu,cf,.15,.12,.16,na,False);assise(g,cu,cf,na,.215,.19,.125)
        for s in(-1,1): g.tuyau([(s*.10,.17,-.17),(s*.15,.27,-.21),(s*.15,.37,-.225)],.018,'#f0e6cc',6,2);g.cap((s*.10,.375,-.225),(s*.21,.375,-.225),.024,None,cf[0],8);[g.boule((s*.195,-.08,u),(.014,.026,.026),na,8,5) for u in(-.1,.1)]
        rouleau(g,.235,.225,.14,'#ea7a4a','#a8482a');g.tuyau([(.10,.27,.235),(.14,.32,.235),(.17,.39,.235)],[.022,.012],'#ff8a7a',7);g.tuyau([(.135,.315,.235),(.20,.335,.235)],[.015,.01],'#ff8a7a',6,0)
    @item('selle_vol',v='selle')
    def f(g,n): # cuir clair, tapis bleu et plumes : legere, hautes poignees
        cu,cf=['#c08f5a','#d4a266','#e2b67e'],['#8a5632','#9c663e'];tapis(g,.25,.03,.14,'#f6eed8','#3f7fd4','#3f7fd4');quartier(g,cu,cf,.14,.10,.14,OR,False);assise(g,cu,cf,OR,.20,.18,.115)
        for s in(-1,1): g.tuyau([(s*.09,.16,-.15),(s*.14,.28,-.20),(s*.14,.37,-.22)],.017,'#9c6a44',6,2);g.cap((s*.09,.375,-.22),(s*.19,.375,-.22),.023,None,cf[0],8)
        for a,c in((-1.,'#3fb4e4'),(-.5,'#f2b03a'),(0,'#fbf4e2'),(.5,'#ea4f3e'),(1.,'#3fc8a4')): d=np.array([math.sin(a),math.cos(a)]);g.feuille([(d[0]*.04,.25+d[1]*.03,.215),(d[0]*.12,.25+d[1]*.12,.235),(d[0]*.2,.25+d[1]*.22,.26)],.036,c,n=6,haut=(0,0,1))
        g.boule((0,.28,.2),(.036,.036,.022),OR,9,5)
VUES=dict(sifflet=(165,14,-30),bola=(72,14,0),ration=(150,30,0),selle=(142,20,0))
def mangeoire(f):
    """auge de planches sur treteaux, lien de corde ; « garni » puis « comble » se montrent selon le contenu"""
    from decor_build2 import W1,W2,W3,ROPE,FE,PAILLE,BLANC,pan_bois,tn
    for s in(-1,1): f.pave((s*.75,0,-.36),(s*.6,.25,.36),W2[1],.03);[f.pave((s*.75,.12,d*.4),(s*.6,.7,d*.32),W2[2],.025) for d in(-1,1)];[f.clou((s*.675,y,d*.398),(0,0,d),.026,FE) for d in(-1,1) for y in(.32,.58)]
    f.pave((-.84,.24,-.3),(.84,.34,.3),W1[0],.02)
    for s in(-1,1): pan_bois(f,-.9,.9,.26,.7,s*.35,s*.27,2,W1,.026,s+1);f.pave((s*.9,.26,-.28),(s*.82,.7,.28),W1[2],.025);f.prisme(rond([(-.12,.48),(0,.4),(.12,.48),(0,.56)],.03),s*.36,s*.34,ROPE,.008)
    q=f.sub('garni',(0,.35,0));q.pave((-.83,.33,-.28),(.83,.52,.28),PAILLE[0],.05)
    for i in range(16): x,z=-.7+1.4*((i*.618)%1),-.18+.36*((i*.37)%1);a=i*1.3;d=np.array([math.cos(a)*.13,.02,math.sin(a)*.08]);p=np.array([x,.525,z]);q.feuille([p-d,p+(0,.03,0),p+d],.03,PAILLE[i%3],n=5)
    for x,z,c in((-.6,-.1,'#ff9434'),(.32,.1,'#ea5a3a'),(-.15,-.08,'#76b84a'),(.62,-.08,'#d23a52')): q.boule((x,.56,z),.07,c,8,5)
    q=f.sub('comble',(0,.55,0));q.boule((0,.54,0),(.78,.16,.27),PAILLE[1],14,6)
    for x,y,z,c in((-.64,.62,-.1,'#d23a52'),(-.44,.67,.1,'#ff9434'),(-.24,.72,-.12,'#5a74d8'),(.34,.7,.1,'#76b84a'),(.5,.66,-.08,'#d23a52'),(.68,.6,.06,'#ff9434')): q.boule((x,y,z),.075,c,8,5)
    q.boule((.12,.7,0),(.16,.09,.1),'#b5523c',10,6);q.cap((.24,.7,0),(.36,.74,0),.03,None,BLANC,6);[q.boule((.38,.74+a,0),.035,BLANC,7,4) for a in(-.025,.025)]
    q.boule((-.42,.75,-.06),(.17,.045,.06),lambda P:np.where((P[:,1]>.0)[:,None],rgb('#5f9fd0'),rgb('#e6eff3')),10,5);q.prisme([(-.58,.75),(-.67,.8),(-.65,.75),(-.67,.7)],-.07,-.05,'#5f9fd0',.006)
if __name__=='__main__':
    import sys;from multiprocessing import Pool;import export_decor as X
    L=sys.argv[1:] or 'sifflet bola somnifere fleche_sommeil ration_viande ration_verte ration_poisson selle selle_grande selle_mer selle_vol mangeoire'.split()
    with Pool(3) as p: print(p.map(X.job,[(k,n) for n in L for k in((('build',) if n=='mangeoire' else ('items',))+('icones',))],chunksize=1))
