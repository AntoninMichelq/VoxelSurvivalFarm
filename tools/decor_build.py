"""constructions (data/builds.json) : voxels de 5 cm, dimensions exactes, avant = -Z, origine au centre au sol"""
import os
RACINE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
from decor import *
D=json.load(open(RACINE+'/godot/data/builds.json'));VS=.05
W1=['#7a5533','#8d6540','#9c7249'];W2=['#5d4028','#6d4c30','#7b5838'];W3=['#a9804f','#b98f5c','#c69d69'];FE='#3b4047';FE2='#5a626b';ROPE='#cdb27a'
def planks(ax,w,cols=W1,seed=0,la=None,gap=True):
    """planches de w voxels selon l'axe ax, nervures allongees selon la, joints sombres"""
    A=np.array([rgb(c) for c in cols]);la=la if la is not None else (0 if ax==1 else 1)
    def f(P):
        i=np.floor(P[:,ax]/VS+1e-4).astype(int);k=np.floor(i/w).astype(int);h=(k*7919+seed*31)%len(A);c=A[h]*(.93+.07*((k*31+seed)%3))[:,None]
        st=np.full(3,.13);st[la]=.95;st[ax]=.06;q=P+k[:,None]*np.array([3.1,1.7,2.3]);n=noise3(q/st,1,seed+3);c=np.where((n>.72)[:,None],c*.8,c)
        if gap: c=np.where((i%w==0)[:,None],c*.55,c)
        return c
    return f
GS=['#74777b','#85898c','#969a9c','#7d7a74','#a3a5a4']
def stones(ax,seed=0,cols=GS,h=5,w=9,mortar='#4c4d4e'):
    """appareil de pierres irregulier : rangees decalees, joints creuses"""
    A=np.array([rgb(c) for c in cols])
    def cell(P):
        y=np.floor(P[...,1]/VS+1e-4).astype(int);x=np.floor(P[...,ax]/VS+1e-4).astype(int)+400;r=y//h;o=(r*37+seed*11)%w;k=(x+o)//w;m=(x+o)%w
        s=3+((k*13+r*7+seed)%(w-5));sub=(m>=s).astype(int);j=(y%h==0)|(m==0)|(m==s);return j,(r*131+k*17+sub*53+seed)
    def col(P): j,i=cell(P);c=A[(i*7)%len(A)]*(.92+.04*(i%5))[:,None];n=noise3(P,.12,seed+2);c=np.where((n>.7)[:,None],c*.88,c);c=np.where(j[:,None],rgb(mortar),c);return c
    return col,lambda P:cell(P)[0]
class Bd:
    """constructeur en indices depuis le coin (-x/2,0,-z/2)"""
    def __init__(s,n):
        s.n=n;s.size=D[n]['size'];s.N=[int(round(a/VS)) for a in s.size];s.o=[-(s.N[0]//2),0,-(s.N[2]//2)];s.off=(-.5*(s.N[0]%2),0,-.5*(s.N[2]%2));s.g=G(VS,s.off);s.gs=[s.g];s.k={}
    def sub(s,name,piv,parent=None): g=G(VS,s.off,name=name,pivot=s.p(*piv),parent=parent or s.n);s.gs.append(g);return g
    def p(s,x,y,z): return np.array([(x+s.o[0]+s.off[0])*VS,y*VS,(z+s.o[2]+s.off[2])*VS])
    def b(s,x0,y0,z0,x1,y1,z1,c,code=0,g=None): (g or s.g).ib(x0+s.o[0],y0,z0+s.o[2],x1+s.o[0],y1,z1+s.o[2],c,code);return s
    def nails(s,L,z0,z1,g=None):
        for x,y in L: s.b(x,y,z0,x+1,y+1,z0+1,FE,g=g);s.b(x,y,z1-1,x+1,y+1,z1,FE,g=g)
B={}
def bd(f): B[f.__name__]=f;return f
def flames(g,c,r,h,n=9,seed=1):
    rs=np.random.default_rng(seed)
    for i in range(n): a=i*2.4;q=r*math.sqrt(i/n);x,z=c[0]+math.cos(a)*q,c[2]+math.sin(a)*q;H=h*(1-.75*q/r)*rs.uniform(.75,1.1);g.cap((x,c[1],z),(x+rs.normal()*.02,c[1]+H,z),r*.34,.02,['#e8450c','#ff8a1c'][i%2],1);g.cap((x,c[1],z),(x,c[1]+H*.55,z),r*.2,.02,'#ffd24a',1)
@bd
def feu_camp(b):
    g=b.g;rs=np.random.default_rng(4);g.cyl((0,0,0),.42,.05,'#2a2522')
    for i in range(11): a=i*2*math.pi/11;g.ell((math.cos(a)*.48,.07,math.sin(a)*.48),(.12,.11+.02*(i%2),.11),GS[i%4])
    for i in range(6): a=i*math.pi/3+.2;g.cap((math.cos(a)*.36,.06,math.sin(a)*.36),(math.cos(a)*-.04,.32,math.sin(a)*-.04),.055,.045,pal(W2,.1,i))
    for i in range(12): a=i*2.4;g.box((math.cos(a)*.2,.06,math.sin(a)*.2),(.03,.03,.03),'#ff6a14',1)
    flames(g,(0,.12,0),.24,.46)
@bd
def etabli(b):
    X,Y,Z=b.N # 40 22 20
    for x in(2,X-6):
        for z in(2,Z-6): b.b(x,0,z,x+4,17,z+4,planks(0,4,W2,x))
    b.b(3,4,4,X-3,6,Z-4,planks(2,4,W2,2,0));b.b(2,14,3,X-2,17,Z-3,planks(1,3,W2,3));b.b(0,17,0,X,20,Z,planks(2,5,W3,1,0))
    for x in(3,X-4):
        for z in(2,7,12,17): b.b(x,20-1,z,x+1,20,z+1,FE)
    b.b(1,14,-0,2,14,1,FE)
    b.b(5,20,11,16,21,13,'#8d6540').b(15,20,9,19,22,15,FE2) # marteau
    b.b(22,20,5,35,21,8,'#aeb6bd');[b.b(x,20,4,x+1,21,5,'#aeb6bd') for x in range(22,35,2)];b.b(35,20,4,39,21,9,'#a8432e') # scie
    b.b(24,20,13,34,21,17,'#e8dcc0').b(26,20,14,32,21,15,'#5a7fa8') # plan
    b.b(6,6,6,14,11,14,planks(1,3,W1,5)).b(20,6,6,34,8,9,'#a9804f').b(21,8,6,33,10,8,'#c69d69').b(22,6,10,33,9,13,'#8d6540')
    b.b(0,15,8,-0+1,17,12,FE)
@bd
def fourneau(b):
    X,Y,Z=b.N;c,j=stones(0,3);c2,_=stones(2,5);f=lambda P:np.where((np.abs(P[:,2])>=np.abs(P[:,0])*.98)[:,None],c(P),c2(P)) # 28 36 28
    b.b(0,0,0,X,3,Z,f).b(1,3,1,X-1,20,Z-1,f)
    for i in range(6): b.b(2+i,20+i,2+i,X-2-i,21+i,Z-2-i,f)
    b.b(9,26,9,19,36,19,f).b(8,33,8,20,35,20,'#5d6064').b(11,30,11,17,36,17,None).b(11,29,11,17,31,17,'#1d1a19')
    b.b(7,4,0,21,16,11,None);b.b(8,16,0,20,17,11,None);b.b(10,17,0,18,18,11,None)
    for y in range(4,17): b.b(5,y,0,7,y+1,2,['#8d9194','#6b6e71'][y//3%2]).b(21,y,0,23,y+1,2,['#6b6e71','#8d9194'][y//3%2])
    b.b(6,16,0,8,18,2,'#a3a5a4').b(20,16,0,22,18,2,'#a3a5a4').b(8,17,0,10,19,2,'#85898c').b(18,17,0,20,19,2,'#85898c').b(10,18,0,18,20,2,'#a3a5a4')
    b.b(7,4,2,21,5,11,'#2a2220').b(8,5,3,20,6,10,pal(['#c2330a','#ff7a18','#ffbe3a'],.1),1)
    q=b.p(14,5,7);flames(b.g,q,.22,.4,8,3)
    for x in(8,11,14,17,19): b.b(x,4,1,x+1,8,2,FE)
    b.b(7,7,1,21,8,2,FE)
@bd
def enclume(b):
    X,Y,Z=b.N # 32 22 20
    b.b(0,0,0,18,9,20,planks(1,4,W2,1));b.b(1,9,1,17,10,19,W2[0]);b.b(0,2,0,18,3,20,FE).b(0,7,0,18,8,20,FE)
    b.b(4,10,6,14,12,14,FE).b(6,12,7,12,15,13,'#33373d').b(2,15,6,16,19,14,'#4a5058').b(1,17,6,2,19,14,'#4a5058').b(2,19,6,16,20,14,'#79828c').b(16,16,7,19,19,13,'#4a5058').b(19,17,8,20+1,19,12,'#5a626b')
    b.b(8,20,8,10,21,16,'#8d6540').b(6,20,6,12,22,9,FE2).b(3,20,10,6,21,12,'#ff7a18',1)
    c,_=stones(0,7) # bac de trempe et braises
    b.b(20,0,0,32,12,20,c).b(22,8,2,30,12,18,None).b(22,8,2,30,10,18,pal(['#c2330a','#ff7a18','#3a2420','#ffbe3a'],.09),1)
    b.b(25,10,7,27,11,21-2,FE2)
@bd
def cuisine(b):
    X,Y,Z=b.N # 40 24 20
    c,_=stones(0,9);b.b(0,0,1,16,17,Z-1,c).b(0,17,0,16,19,Z,'#8f9396').b(4,3,0,12,10,8,None).b(4,3,2,12,4,8,pal(['#c2330a','#ff7a18','#ffbe3a'],.1),1);flames(b.g,b.p(8,3,5),.15,.28,6,2)
    b.b(16,0,1,X,16,Z-1,planks(0,6,W1,3)).b(16,16,0,X,19,Z,planks(2,5,W3,4,0)).b(18,3,0,27,13,1,planks(1,5,W2,1)).b(29,3,0,38,13,1,planks(1,5,W2,2)).b(25,8,0,26,9,1,FE).b(30,8,0,31,9,1,FE)
    g=b.g;q=b.p(8,19,10);g.cyl(q,.24,.22,'#33373d',r2=.27);g.cyl(q+(0,.17,0),.22,.06,None);g.cyl(q+(0,.13,0),.23,.05,'#c8782a')
    for x,z,cc in((6,9,'#e4572e'),(9,12,'#7ab54a'),(9,8,'#ffd23a')): b.b(x,21,z,x+2,23,z+2,cc)
    b.b(2,22,9,3,23,12,FE2).b(13,22,9,14,23,12,FE2)
    b.b(19,19,4,31,20,14,'#c69d69').b(20,20,6,24,22,8,'#ff9434').b(24,20,6,25,22,8,'#ff9434').b(18+1,20,6,20,22,8,'#5fa343').b(27,20,5,28,21,12,'#c9d0d6').b(27,20,12,28,21,14,'#4a3524')
    q=b.p(35,19,6);g.cyl(q,.1,.15,'#b9603a',r2=.12);g.ell(q+(0,.17,0),(.09,.04,.09),'#76b84a');q=b.p(35,19,14);g.cyl(q,.09,.2,'#d9d4c8')
@bd
def coffre(b):
    X,Y,Z=b.N # 22 16 14
    b.b(0,0,1,X,9,Z-1,planks(1,3,W1,2));b.b(1,9,2,X-1,10,Z-2,'#2b1d12')
    for i,y in enumerate(range(10,16)): d=[0,0,0,1,2,4][i];b.b(0,y,1+d,X,y+1,Z-1-d,planks(2,3,W3,3,0))
    for x in(2,X-4):
        b.b(x,0,0,x+2,9,Z,FE2);b.b(x,10,0,x+2,13,Z,FE2);b.b(x,13,1,x+2,15,Z-1,FE2);b.b(x,15,4,x+2,16,Z-4,FE2)
    b.b(0,8,0,X,9,Z,FE).b(0,10,0,X,11,Z,FE).b(9,6,0,13,12,1,'#d8a93a').b(10,7,0,12,9,1,'#5a3d14').b(0,0,0,X,1,Z,FE)
def floor(b,stone):
    X,Y,Z=b.N # 60 4 60
    if stone:
        A=np.array([rgb(c) for c in GS])
        def cell(P): z=np.floor(P[...,2]/VS+1e-4).astype(int)+30;x=np.floor(P[...,0]/VS+1e-4).astype(int)+30;r=z//10;o=(r%2)*7;k=(x+o)//15;return (z%10==0)|((x+o)%15==0),r*31+k*17
        def c(P): j,i=cell(P);q=A[i%len(A)]*(.95+.03*(i%3))[:,None];q=np.where((noise3(P,.16,3)>.7)[:,None],q*.9,q);return np.where(j[:,None],rgb('#4c4d4e'),q)
        b.b(0,0,0,X,3,Z,c);b.g.add((-1.5,.15,-1.5),(1.5,.2,1.5),lambda P:(np.abs(P[...,0])<1.5)&(np.abs(P[...,2])<1.5)&(P[...,1]>.15)&(P[...,1]<.2)&~cell(P)[0],c)
    else:
        for z in(4,28,52): b.b(0,0,z,X,2,z+4,W2[0])
        b.b(0,1,0,X,4,Z,planks(2,6,W3,2,0))
        for i in range(10):
            for x in((1,28,31,58) if i%2 else (1,43,46,58)): b.b(x,3,i*6+3,x+1,4,i*6+4,FE)
            x=30 if i%2 else 45;b.b(x,3,i*6,x+1,4,i*6+6,shade(W3[0],.55))
@bd
def sol_bois(b): floor(b,0)
@bd
def sol_pierre(b): floor(b,1)
def wall(b,hole=None):
    X,Y,Z=b.N # 60 60 5
    b.b(0,0,1,X,Y,4,planks(0,6,W1,4))
    for y in(0,28,56): b.b(0,y,0,X,y+4,5,planks(1,4,W2,y,0))
    for x in(0,56): b.b(x,0,0,x+4,Y,5,planks(0,4,W2,x))
    b.nails([(x,y) for x in(1,57) for y in(2,29,57)]+[(x,y) for x in range(9,52,6) for y in(29,57,2)],0,5)
@bd
def mur_bois(b): wall(b)
@bd
def mur_fenetre(b):
    wall(b);b.b(16,20,0,44,46,5,planks(1,3,W3,7,0));b.b(18,22,0,42,44,5,None)
    b.b(29,22,2,31,44,3,W3[1]).b(18,32,2,42,34,3,W3[1]);b.b(14,18,0,46,20,5,W2[2])
    for x0,y0 in((18,22),(31,22),(18,34),(31,34)): # vitres : bordure givree et reflets en diagonale
        for k in range(10):
            if k in(2,3,4,7): 
                for i in range(6): 
                    u=k+i-3
                    if 0<=u<11 and 2+i<9: b.b(x0+u,y0+2+i,2,x0+u+1,y0+3+i,3,['#cfeaf2','#a9d5e4'][k==7])
def door(b,stone):
    X,Y,Z=b.N;z0=(Z-3)//2;g=b.sub('porte',(18,0,z0+1.5))
    for y0,y1 in((1,43),): b.b(18,y0,z0,42,y1,z0+3,planks(0,6,W3 if not stone else W2,3),g=g)
    b.b(18,42,z0,20,43,z0+3,None,g=g).b(40,42,z0,42,43,z0+3,None,g=g)
    for y in(6,34): b.b(18,y,z0-1 if Z>5 else z0,42,y+3,z0+3+(Z>5),FE2,g=g)
    b.nails([(x,y) for x in(21,27,33,39) for y in(7,35)],z0-(Z>5),z0+3+(Z>5),g=g);b.b(37,20,z0-1,39,24,z0+4,'#d8a93a',g=g);b.b(27,28,z0,33,34,z0+3,None,g=g);b.b(29,28,z0+1,31,34,z0+2,FE,g=g)
@bd
def mur_porte(b):
    wall(b);b.b(15,0,0,45,46,5,planks(0,3,W2,9));b.b(18,0,0,42,43,5,None);b.b(18,0,0,42,1,5,W2[0]);door(b,0)
def swall(b):
    X,Y,Z=b.N;c,j=stones(0,2);c2,j2=stones(2,2);f=lambda P:np.where((np.abs(P[:,0])>1.45)[:,None],np.where(j2(P)[:,None],rgb('#4c4d4e'),c(P)),c(P));b.b(0,0,0,X,Y,Z,f)
    h=np.array([1.5,3,.175]);b.g.add((-1.5,0,-.2),(1.5,3,.2),lambda P:(np.abs(P[...,2])>.125)&(np.abs(P[...,2])<.176)&(np.abs(P[...,0])<1.5)&j(P)&(P[...,1]>.05)&(P[...,1]<2.95),None)
@bd
def mur_pierre(b): swall(b)
@bd
def mur_pierre_porte(b):
    swall(b);b.b(14,0,0,46,47,7,lambda P:np.array([rgb('#a3a5a4'),rgb('#8f9294')])[((P[:,1]/.2).astype(int)+(P[:,0]/.35+9).astype(int))%2]);b.b(18,0,0,42,43,7,None).b(18,0,0,42,1,7,'#74777b').b(27,43,0,33,49,7,'#b4b6b4');door(b,1)
@bd
def toit_bois(b):
    X,Y,Z=b.N # 60 32 60 : pente montant vers +Z, un pan complet a deux versants
    for i in range(30):
        y=i;c=['#8a4a32','#a05a3c','#7a3f2b'];t=i//4
        for z,s in((i,1),(Z-1-i,-1)):
            f=lambda P,t=t,i=i:np.array([rgb(q) for q in c])[((np.floor((P[:,0]+1.5)/VS/5+.5*(t%2)).astype(int))*7+t*5)%3]*np.where(((np.floor((P[:,0]+1.5)/VS+2.5*(t%2)+1e-4).astype(int)%5)==0)|(i%4==0),.68,1)[:,None]
            b.b(0,y,z,X,y+2+(i%4<2),z+1,f)
    b.b(0,30,28,X,32,32,W2[1])
    for x in(1,X-3):
        for i in range(28): b.b(x,max(0,i-2),i,x+2,i,i+1,W2[1]).b(x,max(0,i-2),Z-1-i,x+2,i,Z-i,W2[1])
    for x in(1,X-3): b.b(x,0,0,x+2,2,Z,W2[0])
@bd
def escalier_bois(b):
    X,Y,Z=b.N;n=12 # monte de -Z vers +Z
    for i in range(n):
        y=(i+1)*5;z=i*5;b.b(2,y-2,z,X-2,y,z+6 if i<n-1 else Z,planks(2,5,W3,i,0)).b(4,y-5,z+4,X-4,y-2,z+5,W1[i%3])
        for x in(0,X-4): b.b(x,max(0,y-9),z,x+4,y-1,z+5,W2[1])
        b.b(5,y-1,z+2,6,y,z+3,FE).b(X-6,y-1,z+2,X-5,y,z+3,FE)
    for x in(0,X-4): b.b(x,0,Z-5,x+4,Y-3,Z,planks(0,4,W2,x)).b(x,0,28,x+4,24,32,W2[0])
@bd
def cloture(b):
    X,Y,Z=b.N # 60 24 4
    for x in(0,28,56): b.b(x,0,0,x+4,23,4,planks(0,4,W2,x)).b(x+1,23,1,x+3,24,3,W2[2])
    for y in(6,15): b.b(0,y,1,X,y+4,3,planks(1,4,W1,y,0));[b.b(x+1,y+1,0,x+2,y+2,4,FE) or b.b(x+2,y+2,0,x+3,y+3,4,FE) for x in(0,28,56)]
@bd
def pieux(b):
    g=b.g;b.b(0,3,8,40,7,12,planks(1,4,W2,1,0))
    for i in range(7):
        x=-.84+i*.28;s=1 if i%2 else -1;y1=1.34 if i%2==0 else 1.2;g.cap((x,.03,.42),(x,y1*.8,-.32),.075,.065,pal(W1,.12,i));g.cap((x,y1*.8,-.32),(x,y1,-.455),.06,.01,'#e0c090')
        g.cap((x,.03,-.18),(x,.5,.2),.06,.05,pal(W2,.12,i));g.cyl((x,.15,-.1),.09,.12,ROPE) if i%2 else 0
    for x in(-.7,.7): g.box((x,.25,.12),(.05,.05,.14),ROPE)
@bd
def lit(b):
    X,Y,Z=b.N # 22 14 42 : tete vers +Z
    for x in(0,X-3):
        for z in(0,Z-3): b.b(x,0,z,x+3,14 if z else 9,z+3,W2[1])
    b.b(1,3,1,X-1,6,Z-1,planks(0,4,W1,3)).b(1,5,Z-3,X-1,13,Z-1,planks(1,4,W1,2)).b(1,5,1,X-1,8,2,W1[1])
    b.b(1,6,3,X-1,8,Z-3,'#e6dcc4').b(4,8,Z-10,X-4,10,Z-4,'#f7f1e2').b(5,10,Z-9,X-5,11,Z-5,'#fffaf0')
    def q(P): i=np.floor((P[:,0]+.55)/.2).astype(int);k=np.floor((P[:,2]+1.05)/.2).astype(int);return np.array([rgb('#b5432f'),rgb('#d9793a'),rgb('#c9a24a'),rgb('#7f2f2a')])[(i*2+k*3)%4]
    b.b(0,5,4,X,9,29,q).b(0,8,27,X,10,30,'#f0e2c0')
@bd
def torche_pied(b):
    g=b.g;g.cap((0,0,0),(0,1.12,0),.05,.05,pal(W2,.12));
    for a in range(4): g.box((math.cos(a*1.57)*.09,.05,math.sin(a*1.57)*.09),(.05,.05,.05),GS[a])
    g.cyl((0,1.05,0),.09,.15,FE,r2=.14);g.cyl((0,1.0,0),.075,.06,ROPE);flames(g,(0,1.2,0),.12,.33,6,5)
@bd
def lampe_cristal(b):
    g=b.g;g.box((0,.05,0),(.25,.05,.25),'#6b6e71');g.box((0,.12,0),(.17,.03,.17),'#8d9194');g.box((0,.65,0),(.05,.5,.05),'#b0683a');g.cyl((0,1.1,0),.1,.08,'#d8905a',r2=.2)
    b.b(1,22,1,9,24,9,'#b0683a')
    for x in(1,8):
        for z in(1,8): b.b(x,24,z,x+1,33,z+1,'#d8905a')
    b.b(1,32,1,9,34,9,'#b0683a').b(3,34,3,7,35,7,'#d8905a').b(4,35,4,6,36,6,'#ffd9a0')
    g.cap((0,1.2,0),(0,1.4,0),.06,.12,'#2f9fd0',1);g.cap((0,1.4,0),(0,1.58,0),.12,.03,'#7fe6f2',1)
@bd
def epouvantail(b):
    g=b.g;w=pal(W2,.1);S=pal(['#d9b25a','#efcf7a','#c4973f'],.08,1);b.b(9,0,3,11,24,5,w).b(0,25,3,20,27,5,w)
    sh=lambda P:np.where((np.floor((P[:,0]+.5)/.1).astype(int)%3==0)[:,None]|(np.floor(P[:,1]/.1).astype(int)%3==0)[:,None],rgb('#8f2f2a'),rgb('#b8443a'))
    b.b(5,15,1,15,28,7,sh).b(2,23,2,18,28,6,sh).b(6,13,2,14,15,6,S).b(0,23,2,2,28,6,S).b(18,23,2,20,28,6,S).b(5,15,1,15,16,7,ROPE).b(9,18,0,12,21,1,'#e0b04a')
    b.b(6,28,1,14,35,7,'#e3cfa0').b(7,31,0,9,33,1,'#1d1712').b(11,31,0,13,33,1,'#1d1712').b(9,30,0,11,31,1,'#e8741c').b(7,29,0,13,30,1,'#4a3524')
    b.b(3,35,0,17,36,8,'#6b4a2a').b(6,36,1,14,39,7,'#7d5834').b(6,36,1,14,37,7,'#b5432f').b(8,39,2,13,40,6,'#7d5834').b(5,28,2,6,32,6,S).b(14,28,2,15,32,6,S)
@bd
def arroseur(b):
    g=b.g;g.box((0,.03,0),(.3,.03,.3),'#6b6e71');g.cyl((0,.05,0),.2,.12,'#b0683a',r2=.14);g.box((0,.4,0),(.05,.3,.05),'#d8905a');g.cyl((0,.35,0),.09,.05,'#b0683a')
    t=b.sub('tete',(6,14,6));t.cyl((0,.7,0),.1,.15,'#b0683a')
    b.b(0,15,5,12,17,7,'#d8905a',g=t).b(0,15,4,2,18,8,'#5a626b',g=t).b(10,15,4,12,18,8,'#5a626b',g=t).b(4,17,4,8,19,8,'#b0683a',g=t).b(5,19,5,7,20,7,'#4fb6e0',1,g=t).b(0,17,5,1,18,7,'#7fd2f0',1,g=t).b(11,17,5,12,18,7,'#7fd2f0',1,g=t)
@bd
def composteur(b):
    X,Y,Z=b.N # 24 22 24
    for x in(0,X-3):
        for z in(0,Z-3): b.b(x,0,z,x+3,Y,z+3,W2[1])
    for k in range(5):
        y=1+k*4;b.b(3,y,1,X-3,y+3,2,planks(1,3,W1,k,0)).b(3,y,Z-2,X-3,y+3,Z-1,planks(1,3,W1,k+3,0)).b(1,y,3,2,y+3,Z-3,W1[k%3]).b(X-2,y,3,X-1,y+3,Z-3,W1[(k+1)%3])
    b.b(3,0,3,X-3,17,Z-3,pal(['#3b291c','#4d3624','#5e432c'],.12));b.g.ell((0,.84,0),(.42,.14,.42),pal(['#3b291c','#4d3624','#6a4c31'],.1),rough=.2)
    for i,(x,z,c) in enumerate(((7,8,'#76b84a'),(14,6,'#e4572e'),(11,14,'#d9b25a'),(16,14,'#549a37'),(6,15,'#ff9434'),(12,10,'#a4d468'))): b.b(x,18,z,x+3,20,z+2,c)
@bd
def nichoir(b):
    X,Y,Z=b.N;S=pal(['#d9b25a','#efcf7a','#c4973f'],.1,2,(2,1,1)) # 40 30 32
    for x in(1,X-4):
        for z in(3,Z-6): b.b(x,0,z,x+3,18,z+3,W2[1])
    b.b(1,4,3,X-1,6,Z-3,planks(2,4,W3,1,0)).b(1,6,Z-5,X-1,20,Z-4,planks(1,4,W1,2)).b(1,6,4,3,20,Z-4,planks(1,4,W1,3,2)).b(X-3,6,4,X-1,20,Z-4,planks(1,4,W1,4,2)).b(19,6,5,21,20,Z-4,planks(1,4,W1,5,2)).b(3,6,3,X-3,9,5,W3[1])
    for i in range(16): b.b(0,14+i,max(0,i-0),X,16+i if i<15 else 30,i+2,planks(0,5,['#a05a3c','#8a4a32'],i//4,2)).b(0,14+i,Z-2-i,X,16+i if i<15 else 30,Z-i,planks(0,5,['#a05a3c','#8a4a32'],i//4,2))
    for i in range(14):
        for x in(1,X-3): b.b(x,18,4+0,x+2,19,Z-4,W1[0]).b(x,14+i,i+2,x+2,15+i,Z-2-i,W1[i//4%3])
    for x in(11,29): 
        q=b.p(x,6,14);b.g.ell(q+(0,.06,0),(.36,.13,.4),S,rough=.15);b.g.ell(q+(0,.17,0),(.22,.08,.24),'#a8823c')
        for dx,dz in((-.09,-.05),(.09,.04)): b.g.ell(q+(dx,.22,dz),(.075,.1,.075),'#f7f0dc')
    b.b(14,0,0,18,1,3,W1[0]);[b.b(15,i,i//2*0+1,25,i+1,3,W3[i%3]) for i in(1,3)]
@bd
def comptoir(b):
    X,Y,Z=b.N # 48 44 24
    b.b(1,0,4,X-1,14,Z-2,planks(0,6,W1,1)).b(0,14,2,X,17,Z-1,planks(2,5,W3,2,0)).b(0,0,3,X,2,Z-1,W2[0])
    for x in(1,X-4): b.b(x,0,Z-4,x+3,40,Z-1,W2[1]).b(x,17,3,x+3,36,6,W2[1])
    for z in range(0,Z): 
        y=34+z*9//Z;b.b(0,y,z,X,y+2,z+1,lambda P:np.where((np.floor((P[:,0]+1.2)/.3).astype(int)%2==0)[:,None],rgb('#c8402f'),rgb('#f3ead6')))
    for x in range(0,X,6): b.b(x+1,31,0,x+5,34,1,['#c8402f','#f3ead6'][x//6%2]).b(x,32,0,x+6,34,1,['#c8402f','#f3ead6'][x//6%2])
    for x,c,c2 in((3,'#e3202f','#ff6a5a'),(14,'#ff9434','#e8741c'),(25,'#76b84a','#549a37')):
        b.b(x,17,4,x+9,20,13,W2[2]).b(x+1,19,5,x+8,20,12,None)
        for i in range(9): b.b(x+1+i%3*2+(i//3)%2,19,5+i//3*2,x+3+i%3*2+(i//3)%2,21+(i==4),7+i//3*2,[c,c2][i%2])
    b.b(37,17,6,45,18,12,FE2).b(38,18,7,44,19,11,'#d8a93a').b(39,19,8,42,20,10,'#ffd34d').b(40,17,14,42,25,16,'#d8a93a').b(36,24,14,46,25,16,'#d8a93a').b(35,21,13,39,22,17,'#ffd34d').b(43,21,13,47,22,17,'#ffd34d')
    b.b(17,4,3,31,11,4,W3[2]).b(22,6,3,26,9,4,'#ffd34d').b(23,5,3,25,10,4,'#ffd34d')
@bd
def puits(b):
    X,Y,Z=b.N;g=b.g;c,_=stones(0,3);A=np.array([rgb(q) for q in GS]) # 36 48 36
    def st(P): a=(np.arctan2(P[:,2],P[:,0])/math.pi+1)*9;y=np.floor(P[:,1]/VS+1e-4).astype(int);r=y//4;k=np.floor(a+.5*(r%2)).astype(int);j=(y%4==0)|((a+.5*(r%2))%1<.13);return np.where(j[:,None],rgb('#4c4d4e'),A[(k*7+r*3)%5])
    g.cyl((0,0,0),.88,.7,st);g.cyl((0,.7,0),.9,.1,lambda P:A[1+(np.floor((np.arctan2(P[:,2],P[:,0])/math.pi+1)*7).astype(int))%2]);g.cyl((0,.1,0),.62,.75,None);g.cyl((0,.05,0),.62,.4,pal(['#2b7fae','#3f9cc8','#6cc0de'],.2))
    for x in(2,X-5): b.b(x,14,16,x+3,40,20,planks(0,3,W2,x))
    b.b(5,30,17,X-5,32,19,W1[1]).b(13,29,16,23,33,20,ROPE).b(17,22,17,19,30,18,ROPE);b.b(X-2,30,17,X-1,32,19,FE).b(X-1,26,17,X,32,19,FE)
    g.cyl(b.p(18,17,18)-(0,0,0),.12,.25,planks(0,2,W1,2),r2=.15);g.cyl(b.p(18,20,18),.11,.12,None);b.b(14,18,14,22,19,22,None) if 0 else None;g.cyl(b.p(18,18,18),.15,.05,FE)
    for i in range(12): b.b(0,36+i,2+i,X,38+i if i<11 else 48,4+i+(i==11)*2,planks(0,5,['#a05a3c','#8a4a32'],i//3,2)).b(0,36+i,Z-4-i-(i==11)*2,X,38+i if i<11 else 48,Z-2-i,planks(0,5,['#a05a3c','#8a4a32'],i//3,2))
@bd
def serre(b):
    X,Y,Z=b.N;F='#dfe6e2';F2='#b9c6c0';gl=['#c4e6ee','#9fd0de'] # 120 68 120 ; entree cote -Z
    st,_=stones(0,4);s2,_=stones(2,4)
    b.b(0,0,0,X,8,3,st).b(0,0,Z-3,X,8,Z,st).b(0,0,0,3,8,Z,s2).b(X-3,0,0,X,8,Z,s2).b(3,0,3,X-3,1,Z-3,'#6a4d34')
    for x in range(0,X-2,39):
        x=min(x,X-3);b.b(x,8,0,x+3,40,3,F).b(x,8,Z-3,x+3,40,Z,F).b(0,8,x,3,40,x+3,F).b(X-3,8,x,X,40,x+3,F)
        for i in range(0,28,2): y=40+i;xx=i*60//28;b.b(xx,y-2,x,xx+5,y+1 if i<26 else 68,x+3,F).b(X-xx-5,y-2,x,X-xx,y+1 if i<26 else 68,x+3,F)
    for y in(8,22,38): b.b(0,y,0,X,y+2,2,F2).b(0,y,Z-2,X,y+2,Z,F2).b(0,y,0,2,y+2,Z,F2).b(X-2,y,0,X,y+2,Z,F2)
    b.b(56,65,0,64,68,Z,F);
    for i in(9,18): xx=i*60//28;b.b(xx,38+i,0,xx+2,40+i,Z,F2).b(X-xx-2,38+i,0,X-xx,40+i,Z,F2)
    for x in(19,58,97): # meneaux
        b.b(x,8,0,x+2,40,2,F2).b(x,8,Z-2,x+2,40,Z,F2).b(0,8,x,2,40,x+2,F2).b(X-2,8,x,X,40,x+2,F2)
    for u0 in range(3,116,20): # reflets sur le verre
        for y0 in((11,25)[(u0//20)%2],):
            for k,(L,c) in enumerate(((8,0),(4,1)) if (u0//20)%2==0 else ((5,1),)):
                for i in range(L):
                    u,y=u0+3+k*4+i,y0+i
                    if u<X-3: b.b(u,y,1,u+1,y+1,2,gl[c]).b(u,y,Z-2,u+1,y+1,Z-1,gl[c]).b(1,y,u,2,y+1,u+1,gl[c]).b(X-2,y,u,X-1,y+1,u+1,gl[c])
        for i0 in((2,20) if (u0//20)%2 else (11,)):
            for i in range(4): q=i0+i;xx=q*60//28+1;[b.b(a,38+q,u0+4+i,a+2,39+q,u0+6+i,gl[i0%2]) for a in(xx,X-xx-2)]
    b.b(44,1,0,76,48,3,None).b(42,0,0,45,48,3,W3[1]).b(75,0,0,78,48,3,W3[1]).b(42,46,0,78,49,3,W3[1]).b(45,0,0,75,1,3,'#8f9396')
@bd
def baliste(b):
    X,Y,Z=b.N;g=b.g # 36 36 44
    b.b(2,0,0,8,4,44,planks(0,6,W2,1,2)).b(28,0,0,34,4,44,planks(0,6,W2,2,2)).b(2,0,8,34,4,13,planks(2,5,W1,3,0)).b(2,0,31,34,4,36,planks(2,5,W1,4,0))
    for s in(-1,1): g.cap((s*.6,.15,.45),(s*.08,.95,0),.08,.07,W1[0]);g.cap((s*.6,.15,-.45),(s*.08,.95,0),.08,.07,W1[1])
    g.cyl((0,.6,0),.12,.4,W2[2]);g.cyl((0,.95,0),.16,.07,FE)
    t=b.sub('tete',(18,20.5,22));h=lambda *a,**k:b.b(*a,g=t,**k)
    h(14,21,2,22,25,40,planks(0,4,W3,5,2));h(17,25,2,19,26,40,'#3a2a1c');h(12,20,8,24,28,13,FE2);h(13,21,14,23,24,15,FE)
    for s in(-1,1):
        P0=[(s*.28,1.28,-.72),(s*.6,1.33,-.62),(s*.86,1.33,-.32)];t.path(P0,.07,.045,pal(W2,.1));t.cyl((s*.28,1.1,-.7),.09,.4,ROPE);t.cap((s*.86,1.33,-.32),(0,1.33,.42),.02,.02,'#efe6cf')
    t.cap((0,1.35,.42),(0,1.35,-.95),.03,.03,'#a97c4e');t.cap((0,1.35,-.95),(0,1.35,-1.08),.06,.02,'#aeb6bd');t.box((0,1.4,.3),(.02,.05,.1),'#d8443a')
    t.cyl((-.32,1.12,.72),.05,.64,FE,ax=0);
    for s in(-1,1): t.cap((s*.36,.98,.72),(s*.36,1.77,.86),.03,.03,W1[1]);0
@bd
def radeau(b):
    X,Y,Z=b.N;g=b.g # 48 8 68
    for i in range(8):
        x=(-3.5+i)*.3;L=1.7-.06*(i%3);g.cap((x,.15,-L+.0),(x,.15,L),.15,.145,pal(['#6e5038','#86634a','#9c785c'],.2,i,(1,1,4)),flat=True);[g.cap((x,.15,s*L-.03*s),(x,.15,s*L),.12,.12,['#d9b27c','#b98b56'][0],flat=True) for s in(-1,1)]
    for z in(9,31,55): b.b(0,6,z,X,8,z+4,planks(2,4,W3,z,0));[b.b(x,1,z+1,x+1,8,z+3,ROPE) for x in range(5,X-4,6)]
    b.b(38,6,40,46,8,48,W2[2])
YAW={'escalier_bois':140,'lit':150,'mur_porte':155,'mur_bois':155,'mur_fenetre':155,'mur_pierre':155,'mur_pierre_porte':155,'cloture':155}
def coupe(q):
    """toits : aucune face a cheval sur z=0, car fabrique.gd separe les deux demi-pans"""
    V,C,U,N=q;m=(V[...,2].min(1)<-1e-6)&(V[...,2].max(1)>1e-6);R=[[x[~m]] for x in q]
    for s in(-1,1):
        v,c=V[m].copy(),C[m].copy();j=np.arange(len(v))
        for k in range(4):
            for d in(1,3): # sommet voisin de l'autre cote de la coupe
                a,b=V[m][:,k],V[m][:,(k+d)%4];t=(a[:,2]*s<0)&(b[:,2]*s>0);w=(a[t,2]/(a[t,2]-b[t,2]))[:,None];v[t,k]=a[t]+(b[t]-a[t])*w;c[t,k]=C[m][t,k]+(C[m][t,(k+d)%4]-C[m][t,k])*w
        for r,x in zip(R,(v,c,U[m],N[m])): r.append(x)
    return [np.concatenate(r) for r in R]
AO={} # force de l'ombre cuite par piece (0 : aucune, deux fois moins de faces sur les toits)
def make(n):
    b=Bd(n);B[n](b);out=[]
    for g in b.gs:
        g.add((-4,-1,-4),(4,0,4),lambda P:P[...,1]<0,None);q=mesh(g.grid(),VS,AO.get(n,.42),flatleaf=False,cull=True);q=coupe(q) if n.startswith('toit') else q;out.append((n if g is b.g else g.name,(0,0,0) if g is b.g else g.pivot,None if g is b.g else n,q))
    return out
import decor_build2 # pieces de la version 0.2, inscrites dans B
if __name__=='__main__':
    from decor_build import B,make
    for n in D:
        if n not in B: print('MANQUE',n);continue
        P=make(n);V=np.concatenate([p[3][0].reshape(-1,3) for p in P]);d=np.round(V.max(0)-V.min(0),3);s=np.array(D[n]['size']);e='' if (abs(d-s)<.051).all() and abs(V.min(0)[1])<1e-6 else '  <<<'
        print(n,sum(len(p[3][0]) for p in P),d,s,V.min(0).round(2),e)
