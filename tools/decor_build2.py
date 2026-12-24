"""constructions 0.2 : les quatre materiaux (bois, pierre, brique, fer), mobilier, eclairage, decor et defenses.
Memes conventions que decor_build.py ; les pieces s'inscrivent dans B. Viser moins de 4000 faces carrees (8000 triangles) par piece."""
from decor_build import *
ix=lambda a:np.floor(a/VS+1e-4).astype(int)+600
BR=['#8a3b29','#96452f','#7a3224','#a04c35','#83402f'];JT='#b09a86';ST=['#a3a5a4','#959897','#adaeab','#9b9c98'];SM='#6c6e6d'
IR=['#434a53','#4b535c','#3d444c','#505963'];IL=['#67717c','#707b86','#5f6974'];IS='#2b3037';RV='#8d98a3';CU='#c07a48';CU2='#e0a070'
def blocs(ax,ay,w,h,cols=ST,mortar=SM,seed=0,dec=None,j0=True):
    """blocs reguliers w x h (joint compris) sur le plan ax/ay, une rangee sur deux decalee"""
    A=np.array([rgb(c) for c in cols]);dec=w//2 if dec is None else dec
    def f(P): u,v=ix(P[...,ax]),ix(P[...,ay]);r=v//h;u=u+(r%2)*dec;k=u//w;c=A[(k*7+r*5+seed)%len(A)]*(.94+.04*((k*3+r+seed)%4))[...,None];j=(u%w==0)|((v%h==0) if j0 else False);return np.where(j[...,None],rgb(mortar),c)
    return f
bricks=lambda ax=0,seed=0:blocs(ax,1,6,3,BR,JT,seed,3)
def pst(ax,seed=2,cols=GS,h=5,w=9,mortar='#4c4d4e'):
    """meme appareil que stones() mais une seule teinte par pierre (deux fois moins de faces ; le nuanceur ajoute le grain)"""
    A=np.array([rgb(c) for c in cols])
    def cell(P): y,x=ix(P[...,1])-600,ix(P[...,ax])-200;r=y//h;o=(r*37+seed*11)%w;k=(x+o)//w;m=(x+o)%w;s=3+((k*13+r*7+seed)%(w-5));sub=(m>=s).astype(int);return (y%h==0)|(m==0)|(m==s),r*131+k*17+sub*53+seed
    def col(P): j,i=cell(P);return np.where(j[...,None],rgb(mortar),A[(i*7)%len(A)]*(.9+.045*(i%5))[...,None])
    return col,lambda P:cell(P)[0]
def two(cz,cx,lim=1.45): return lambda P:np.where((np.abs(P[:,0])>lim)[:,None],cx(P),cz(P)) # faces avant/arriere, puis tranches
def plates(ax,w,h,seed=0,ay=1,x0=0,y0=0,riv=4,cols=IR):
    """toles rivetees : joints sombres, rivets clairs le long des joints"""
    A=np.array([rgb(c) for c in cols])
    def f(P): u,v=ix(P[...,ax])-x0,ix(P[...,ay])-y0;r=v//h;k=(u+(r%2)*(w//2))//w;m,n=(u+(r%2)*(w//2))%w,v%h;c=A[(k*5+r*3+seed)%len(A)]*(1-.03*((k+r)%3))[...,None];s=(m==0)|(n==0);t=((m==2)|(m==w-2))&(n%riv==2);return np.where(s[...,None],rgb(IS),np.where(t[...,None],rgb(RV),c))
    return f
def diag(b,x0,y0,x1,y1,z0,z1,w,c,g=None,ax=(0,1),code=0):
    """barre en biais d'epaisseur w voxels dans le plan ax, profondeur z0..z1 sur le troisieme axe"""
    i,j=ax;k=3-i-j;q0=[0]*3;q1=[0]*3;q0[i],q0[j],q0[k]=x0,y0,z0;q1[i],q1[j],q1[k]=x1,y1,z1;A,E=b.p(*q0),b.p(*q1);d=np.array([E[i]-A[i],E[j]-A[j]]);n=np.array([-d[1],d[0]])/np.hypot(*d);lo,hi=np.minimum(A,E),np.maximum(A,E)
    (g or b.g).add(lo,hi,lambda P:(np.abs((P[...,i]-A[i])*n[0]+(P[...,j]-A[j])*n[1])<=w*VS/2)&(P>lo).all(-1)&(P<hi).all(-1),c,code)
def croix(b,x0,y0,x1,y1,z0,z1,w=2,c='#5a636d',g=None,ax=(0,1)): diag(b,x0,y0,x1,y1,z0,z1,w,c,g,ax);diag(b,x0,y1,x1,y0,z0,z1,w,shade(c,.86),g,ax)
def riv(b,L,z0,z1,g=None,c=RV): # rivets affleurants sur les deux faces
    for x,y in L: b.b(x,y,z0,x+1,y+1,z0+1,c,g=g);b.b(x,y,z1-1,x+1,y+1,z1,c,g=g)
def beam(b,x0,y0,x1,y1,z0=0,z1=5,c=IR[2],g=None,p=5):
    """poutrelle de fer avec sa file de rivets"""
    b.b(x0,y0,z0,x1,y1,z1,c,g=g);h=x1-x0>y1-y0
    riv(b,[(x,(y0+y1)//2-(0 if (y1-y0)%2 else 1)) for x in range(x0+2,x1-1,p)] if h else [((x0+x1)//2-(0 if (x1-x0)%2 else 1),y) for y in range(y0+2,y1-1,p)],z0,z1,g)
# ------------------------------------------------------------------ corps de murs
def mpierre(b,Y,cop=False):
    X,_,Z=b.N;c,j=pst(0);c2,j2=pst(2);b.b(0,0,0,X,Y,Z,two(c,c2));h=Z*VS/2
    b.g.add((-1.5,0,-h-.01),(1.5,Y*VS,h+.01),lambda P:(np.abs(P[...,2])>h-VS)&(np.abs(P[...,0])<1.5)&j(P)&(P[...,1]>.05)&(P[...,1]<(Y-1)*VS),None)
    if cop: b.b(0,Y-3,0,X,Y,Z,blocs(0,1,12,99,ST)).b(0,Y-4,0,X,Y-3,1,None).b(0,Y-4,Z-1,X,Y-3,Z,None)
def mbrique(b,Y,cop=False,saillie=True):
    X,_,Z=b.N;f=bricks(0);b.b(0,0,1,X,Y,Z-1,two(f,bricks(2)))
    if saillie: # quelques briques en relief
        for r in range(1,(Y-4)//3):
            for k in range(10):
                if (k*37+r*53+k*r*11)%9==0: x=k*6+1-(r%2)*3;x+=60*(x<0);[b.b(x,r*3+1,z,min(x+5,X),r*3+3,z+1,f) for z in(0,Z-1)]
    b.b(0,0,0,X,3,Z,blocs(0,1,15,99,ST,seed=1)).b(0,Y-3,0,X,Y,Z,blocs(0,1,12,99,ST) if cop else blocs(0,1,3,99,BR,JT))
def mfer(b,Y,mid=True):
    X,_,Z=b.N;b.b(0,0,1,X,Y,4,plates(0,13,12,x0=4,y0=4))
    for y in(0,Y-4): beam(b,0,y,X,y+4)
    for x in(0,56): beam(b,x,0,x+4,Y)
    if mid:
        beam(b,4,28,56,32);beam(b,28,32,32,Y-4)
        for x in(4,32): croix(b,x,32,x+24,56,0,5,2.2);b.b(x+10,42,0,x+14,46,5,IR[3]);riv(b,[(x+10,42),(x+13,42),(x+10,45),(x+13,45)],0,5)
def corps(b,m,Y=None,**k): Y=Y or b.N[1];dict(bois=lambda:wall(b),pierre=lambda:mpierre(b,Y,**k),brique=lambda:mbrique(b,Y,**k),fer=lambda:mfer(b,Y,**k))[m]()
@bd
def mur_brique(b): mbrique(b,60)
@bd
def mur_fer(b): mfer(b,60)
@bd
def mur_bas_bois(b):
    X,Y,Z=b.N;b.b(0,0,1,X,Y-3,4,planks(0,6,W1,4))
    for y in(0,14): b.b(0,y,0,X,y+3,5,planks(1,4,W2,y,0))
    for x in(0,28,56): b.b(x,0,0,x+4,Y-3,5,planks(0,4,W2,x))
    b.b(0,Y-3,0,X,Y,5,planks(1,3,W3,2,0));b.nails([(x,y) for x in(1,29,57) for y in(1,15)]+[(x,15) for x in range(9,52,6) if not 27<x<32],0,5)
@bd
def mur_bas_pierre(b): mpierre(b,30,True)
@bd
def mur_bas_brique(b): mbrique(b,30,True)
@bd
def mur_bas_fer(b):
    mfer(b,30,False);beam(b,28,4,32,26)
    for x in(4,32): croix(b,x,4,x+24,26,0,5,2.2);b.b(x+10,13,0,x+14,17,5,IR[3]);riv(b,[(x+10,13),(x+13,13),(x+10,16),(x+13,16)],0,5)
# ------------------------------------------------------------------ piliers
@bd
def pilier_bois(b):
    b.b(1,0,1,7,60,7,planks(0,3,W2,2)).b(0,0,0,8,5,8,planks(1,5,W1,1,0)).b(0,55,0,8,60,8,planks(1,5,W1,2,0)).b(0,52,2,8,55,6,W2[0]).b(2,52,0,6,55,8,W2[0])
    for y in(8,49): b.b(0,y,0,8,y+2,8,FE);riv(b,[(1,y),(6,y)],0,8,c=FE2)
@bd
def pilier_pierre(b):
    b.b(1,0,1,7,60,7,'#4c4d4e')
    for r in range(8): # assises de deux blocs, joints creux croises d'une rangee a l'autre
        y=6+r*6;c,d=[shade(GS[(r*3+k)%5],1.03-.04*(r%3)) for k in(0,2)];s=3 if r%4<2 else 5
        b.b(0,y,0,8,y+5,8,c);b.b(*((s,y,0,8,y+5,8) if r%2 else (0,y,s,8,y+5,8)),d);b.b(*((s,y,0,s+1,y+5,1) if r%2 else (0,y,s,1,y+5,s+1)),None).b(*((s,y,7,s+1,y+5,8) if r%2 else (7,y,s,8,y+5,s+1)),None)
    b.b(0,0,0,8,5,8,ST[1]).b(0,53,0,8,60,8,ST[0]).b(0,56,0,8,57,8,ST[3])
@bd
def pilier_brique(b):
    f=lambda P:np.where((np.abs(P[:,0])>=np.abs(P[:,2])+.01)[:,None],bricks(2)(P),bricks(0,2)(P));b.b(1,0,1,7,60,7,f);b.b(0,0,0,8,6,8,ST[1]).b(0,6,0,8,7,8,ST[0])
    for y,h in((27,6),): b.b(0,y,0,8,y+h,8,f)
    b.b(0,51,0,8,54,8,blocs(0,1,3,99,BR,JT)).b(0,54,0,8,60,8,ST[0]).b(0,56,0,8,57,8,ST[3])
@bd
def pilier_fer(b):
    b.b(0,0,0,8,60,2,plates(0,99,15,y0=0)).b(0,0,6,8,60,8,plates(0,99,15,y0=0)).b(3,0,2,5,60,6,IR[2])
    for y in range(5,60,10): riv(b,[(1,y),(6,y)],0,8)
    for y in(14,29,44): b.b(0,y,1,8,y+2,7,IR[3])
    b.b(0,0,0,8,3,8,IR[3]).b(0,57,0,8,60,8,IR[3]);riv(b,[(1,1),(6,1),(1,58),(6,58)],0,8)
# ------------------------------------------------------------------ garde-corps
@bd
def garde_bois(b):
    X,Y,Z=b.N
    b.b(0,3,1,X,5,4,planks(1,2,W1,1,0)).b(0,Y-3,0,X,Y,5,planks(1,3,W3,3,0)).b(0,Y-5,1,X,Y-3,4,W2[1])
    for x in(8,12,16,20,24,36,40,44,48,52): x-=(x<30);b.b(x,5,1+0,x+1,Y-5,4,W1[1]).b(x-1,9,1,x+2,13,4,W1[2])
    for x in(0,28,56): b.b(x,0,0,x+4,Y,5,planks(0,4,W2,x)).b(x,Y-1,0,x+4,Y,5,W2[2])
    b.nails([(x,y) for x in(1,30,57) for y in(4,18)],0,5)
@bd
def garde_pierre(b):
    X,Y,Z=b.N;b.b(0,0,0,X,3,Z,blocs(0,1,15,99,ST,seed=2)).b(0,Y-4,1,X,Y-3,Z-1,SM).b(0,Y-3,0,X,Y,Z,blocs(0,1,15,99,ST,seed=1))
    for x in(5,10.5,16,21.5,33.5,39,44.5,50): # balustres tournes
        q=b.p(x+2.5,0,3.5)
        for y,h,r in((3,1,.125),(4,2,.075),(6,4,.12),(10,3,.095),(13,3,.07),(16,2,.12)): b.g.cyl(q+(0,y*VS+.001,0),r,h*VS-.002,ST[int(x)%2*2])
    for x in(0,28,56): b.b(x,0,0,x+4,Y,Z,ST[1]).b(x,3,0,x+4,4,Z,SM).b(x,Y-4,0,x+4,Y-3,Z,SM).b(x+1,8,0,x+3,14,1,ST[2]).b(x+1,8,Z-1,x+3,14,Z,ST[2])
@bd
def garde_brique(b):
    X,Y,Z=b.N;f=bricks(0);g2=two(f,bricks(2));b.b(0,0,1,X,6,Z-1,g2).b(0,0,0,X,2,Z,blocs(0,1,15,99,ST,seed=1)).b(0,15,1,X,Y-3,Z-1,g2).b(0,Y-3,0,X,Y,Z,blocs(0,1,12,99,ST))
    for k in range(3): # claustra : briques en quinconce
        for x in range(4+(k%2)*3,56,6): b.b(x,6+k*3,1,min(x+4,57),9+k*3,Z-1,BR[(x+k*3)%5])
    for x in(0,27,54): b.b(x,0,0,x+6,Y-3,Z,two(bricks(0,3),bricks(2)))
    for x in(0,26,53): b.b(x,0,0,x+7+(x==26),2,Z,ST[1]).b(x,Y-3,0,x+7+(x==26),Y,Z,ST[0])
@bd
def garde_fer(b):
    X,Y,Z=b.N;b.b(0,Y-2,0,X,Y,5,IR[3]).b(0,15,1,X,16,4,IR[1]).b(0,3,1,X,4,4,IR[1])
    for x in range(6,56,3):
        if 27<x<32: continue
        b.b(x,1 if x%2 else 4,2,x+1,Y-2,3,IR[1])
    for x0 in(4,32): # frise de losanges
        for x in range(x0+1,x0+23,6): b.b(x+1,16,1,x+3,20,4,IR[3]).b(x,17,1,x+4,19,4,IR[3]).b(x+1,17,1,x+3,19,4,CU)
    for x in(0,28,56): beam(b,x,0,x+4,Y,p=6);b.b(x,Y-3,0,x+4,Y,5,IR[3])
# ------------------------------------------------------------------ ouvertures
def jambes(b,x0,x1,y1,Z,c=ST,h=5,rel=None):
    """chainage d'angle : blocs clairs longs et courts de part et d'autre d'une baie"""
    for i,y in enumerate(range(0,y1,h)):
        L=5 if i%2 else 3;e=min(y+h,y1);k=c[(i*3)%len(c)]
        b.b(x0-L,y,0,x0,e,Z,k).b(x1,y,0,x1+L,e,Z,c[(i*3+1)%len(c)]).b(x0-L,y,0,x0,y+1,Z,SM).b(x1,y,0,x1+L,y+1,Z,SM)
def linteau(b,x0,x1,y,h,Z,c=ST,cle=True):
    m=(x0+x1)//2;b.b(x0,y,0,x1,y+h,Z,blocs(0,1,10,99,c,seed=3)).b(x0,y,0,x0+1,y+h,Z,c[0]);
    if cle: b.b(m-3,y,0,m+3,y+h+1,Z,shade(c[2],1.12)).b(m-4,y+h-1,0,m+4,y+h+1,Z,shade(c[2],1.12)).b(m-4,y,0,m-3,y+h-1,Z,SM).b(m+3,y,0,m+4,y+h-1,Z,SM)
def vitres(b,x0,x1,y0,y1,z,nx=2,ny=2,c=W3[1],t=2,z2=None):
    """chassis a petits bois et reflets en diagonale ; x1-x0 et y1-y0 bord a bord"""
    W,H=x1-x0,y1-y0;b.b(x0,y0,z,x1,y0+1,z+1,c).b(x0,y1-1,z,x1,y1,z+1,c).b(x0,y0,z,x0+1,y1,z+1,c).b(x1-1,y0,z,x1,y1,z+1,c);X=[x0]+[x0+W*i//nx for i in range(1,nx)]+[x1];Y=[y0]+[y0+H*i//ny for i in range(1,ny)]+[y1]
    for i in range(nx):
        for j in range(ny):
            a,e,p,q=X[i]+1,X[i+1]-1,Y[j]+1,Y[j+1]-1
            if min(e-a,q-p)>7:
                for k in(2,3,6):
                    for u in range(1,e-a-1):
                        v=u+(q-p)-k-4
                        if 1<=v<q-p-1: b.b(a+u,p+v,z,a+u+1,p+v+1,z+1,'#a9d5e4' if k==6 else '#cfeaf2')
            else:
                for u in range(2+(i+j)%2): b.b(a+1+u,q-4+u-(i+j)%2,z,a+2+u,q-3+u-(i+j)%2,z+1,'#cfeaf2') # petit carreau : un seul reflet
    for x in X[1:-1]: b.b(x-t//2,y0,z,x-t//2+t,y1,z+1,c)
    for y in Y[1:-1]: b.b(x0,y-t//2,z,x1,y-t//2+t,z+1,c)
@bd
def fenetre_pierre(b):
    X,Y,Z=b.N;mpierre(b,60)
    for i,y in enumerate(range(19,45,5)): L=5 if i%2 else 3;b.b(18-L,y,0,18,min(y+5,46),Z,ST[i%4]).b(42,y,0,42+L,min(y+5,46),Z,ST[(i+1)%4]).b(18-L,y,0,18,y+1,Z,SM).b(42,y,0,42+L,y+1,Z,SM)
    linteau(b,13,47,44,5,Z);b.b(12,18,0,48,22,Z,ST[2]).b(12,18,0,48,19,Z,ST[1]);b.b(18,22,0,42,44,Z,None);b.b(18,22,2,42,44,5,W2[1]).b(19,23,2,41,43,5,None);vitres(b,19,41,23,43,3,2,2)
@bd
def fenetre_brique(b):
    X,Y,Z=b.N;mbrique(b,60);F='#d9d2c0';linteau(b,14,46,45,5,Z);b.b(13,18,0,47,22,Z,ST[0]).b(13,18,0,47,19,Z,ST[1]);b.b(18,22,0,42,45,Z,None)
    b.b(18,22,2,42,24,4,F).b(18,22,2,20,45,4,F).b(40,22,2,42,45,4,F).b(18,43,2,42,45,4,F);vitres(b,19,41,23,44,2,3,3,F,1)
@bd
def fenetre_fer(b):
    X,Y,Z=b.N;b.b(0,0,1,X,Y,4,plates(0,13,12,x0=4,y0=4))
    for y in(0,56): beam(b,0,y,X,y+4)
    for x in(0,56): beam(b,x,0,x+4,60)
    croix(b,4,4,56,19,0,5,2.2);b.b(27,9,0,33,14,5,IR[3]);riv(b,[(28,10),(31,10),(28,12),(31,12)],0,5)
    beam(b,12,19,48,22);beam(b,12,46,48,49);beam(b,13,22,16,46);beam(b,44,22,47,46);b.b(16,22,0,44,46,5,None);vitres(b,16,44,22,46,2,4,3,IR[3],1)
def poignee(b,g,x,y,z0,z1,c='#d8a93a'): b.b(x,y,z0,x+2,y+4,z1,c,g=g)
@bd
def porte_brique(b):
    X,Y,Z=b.N;mbrique(b,60);jambes(b,18,42,43,Z);linteau(b,13,47,43,5,Z);b.b(18,0,0,42,43,Z,None).b(18,0,0,42,1,Z,ST[1]);door(b,1)
@bd
def porte_fer(b):
    X,Y,Z=b.N;mfer(b,60,False);beam(b,14,4,18,47);beam(b,42,4,46,47);beam(b,14,43,46,47);beam(b,4,43,14,47);beam(b,46,43,56,47)
    for x in(4,46): beam(b,x,22,x+10,26);b.b(x+4,4,0,x+6,22,5,IR[1]).b(x+4,26,0,x+6,43,5,IR[1])
    b.b(18,0,0,42,43,5,None).b(18,0,0,42,1,5,IR[3]);z0=1;g=b.sub('porte',(18,0,z0+1.5));b.b(18,1,z0,42,43,z0+3,plates(0,24,14,x0=18,y0=1,riv=4,cols=IL),g=g)
    for y in(6,33): b.b(18,y,0,40,y+3,5,FE2,g=g);riv(b,[(x,y+1) for x in(20,25,31,37)],0,5,g)
    b.b(25,25,z0,35,31,z0+3,None,g=g);[b.b(x,25,z0+1,x+1,31,z0+2,FE,g=g) for x in(26,28,31,33)];b.b(24,24,0,36,25,5,FE2,g=g).b(24,31,0,36,32,5,FE2,g=g)
    b.b(35,14,0,40,22,5,IR[0],g=g).b(36,17,0,39,20,5,CU,g=g)
def arc(b,x0,x1,y,f,Z,c=ST):
    """linteau en anse de panier au-dessus d'une baie : claveaux clairs, clef saillante ; la baie reste libre jusqu'a y sur toute sa largeur"""
    m=(x0+x1)/2;w=(x1-x0)/2;top=lambda x:y+int(round(f*math.sqrt(max(0,1-((x+.5-m)/w)**2))))
    for x in range(x0-5,x1+5): i=x-x0+602;j=i%6==0 and x0<x<x1;b.b(x,y-1 if x<x0 or x>=x1 else 0,0,x+1,58,Z,SM if j else c[(i//6*3)%len(c)])
    for x in range(x0,x1): b.b(x,0,0,x+1,top(x),Z,None)
    m=int(m);b.b(m-3,y+f,0,m+3,60,Z,shade(c[2],1.12)).b(m-4,y+f+2,0,m+4,60,Z,shade(c[2],1.12))
@bd
def arche_bois(b):
    X,Y,Z=b.N;b.b(0,52,1,X,57,4,planks(1,5,W1,4,0))
    for x in(0,52): b.b(x,0,1,x+8,60,4,planks(0,4,W1,x)).b(x,0,0,x+8,4,5,planks(1,4,W2,x,0)).b(x,28,0,x+8,31,5,planks(1,4,W2,x+1,0))
    for x in(0,53): b.b(x+(0 if x else 3),0,0,x+(4 if x else 7),60,5,planks(0,4,W2,x))
    b.b(0,56,0,X,60,5,planks(1,4,W2,3,0)).b(8,52,0,52,56,5,None)
    for s in(0,1): # aisseliers cintres au-dessus de la baie
        for i,h in enumerate((4,4,3,3,2,2,1,1)): x=8+i if s==0 else 51-i;b.b(x,56-h,0,x+1,56,5,W3[1] if i<7 else W2[2])
    b.nails([(x,y) for x in(4,54) for y in(2,29,50)]+[(x,58) for x in range(3,58,6)],0,5)
@bd
def arche_pierre(b): mpierre(b,60);jambes(b,8,52,48,7);arc(b,8,52,52,3,7)
@bd
def arche_brique(b): mbrique(b,60);b.b(4,0,0,8,3,6,ST[1]).b(52,0,0,56,3,6,ST[1]);b.b(3,47,0,8,51,6,ST[3]).b(52,47,0,57,51,6,ST[3]);arc(b,8,52,52,3,6)
@bd
def arche_fer(b):
    X,Y,Z=b.N;b.b(0,0,2,8,60,3,IR[2]).b(52,0,2,60,60,3,IR[2]).b(8,54,2,52,60,3,None)
    for x in(0,6,52,58): b.b(x,0,0,x+2,60,5,IR[1])
    for x in(2,54):
        for k,y in enumerate(range(3,55,9)): diag(b,*((x,y,x+4,y+7) if k%2 else (x,y+7,x+4,y)),0,5,2,'#5a636d');b.b(x,y+7,0,x+4,y+9,5,IR[2]);riv(b,[(x-1,y+7),(x+4,y+7)],0,5)
        b.b(x-2,0,0,x+6,3,5,IR[3]);riv(b,[(x-1,1),(x+4,1)],0,5)
    b.b(8,53,0,52,54,5,IR[1]).b(0,58,0,X,60,5,IR[1])
    for k,x in enumerate(range(8,52,11)): diag(b,*((x,54,x+11,58) if k%2 else (x,58,x+11,54)),0,5,2,'#5a636d');b.b(x,53,0,x+1,60,5,IR[3])
    riv(b,[(x,58) for x in range(3,58,6)],0,5)
def vantaux(b,m,x0=8,x1=52,y1=52):
    """deux vantaux jusqu'au milieu : porte_g (charniere a -X) et porte_d (+X)"""
    X,Y,Z=b.N;z=(Z-3)//2;mid=(x0+x1)//2
    for nm,a,e,s in(('porte_g',x0,mid,1),('porte_d',mid,x1,-1)):
        g=b.sub(nm,(a if s>0 else e,0,z+1.5));B4=lambda x0,y0,z0,x1,y1,z1,c:b.b(x0,y0,z0,x1,y1,z1,c,g=g)
        if m!='fer':
            C=W3 if m=='bois' else W2;B4(a,1,z,e,y1,z+3,planks(0,5,C,3+s));F=W2[1] if m=='bois' else W1[1]
            for y in(3,25,y1-6): B4(a,y,z-1,e,y+4,z+4,planks(1,4,W2 if m=='bois' else W1,y,0))
            for y0,yy in((7,25),(29,y1-6)): diag(b,*((a,y0,e,yy) if s>0 else (e,y0,a,yy)),z-1,z+4,4,F,g)
            for y in(4,y1-5): x=a if s>0 else e-16;B4(x,y,z-1,x+16,y+2,z+4,FE2);riv(b,[(x+i,y) for i in(2,7,12)],z-1,z+4,g,FE)
            x=e-5 if s>0 else a+3;B4(x,24,z-1,x+2,31,z+4,FE).b(x,25,z,x+2,30,z+3,C[1],g=g);B4(x,24,z-1,x+2,25,z+4,'#d8a93a');B4(x,30,z-1,x+2,31,z+4,'#d8a93a')
        else:
            B4(a,1,z,e,y1,z+3,plates(0,22,13,x0=a,y0=1,cols=IL))
            for y in(1,25,y1-4): beam(b,a,y,e,y+4,0,5,IR[2],g)
            for x in(a,e-3): beam(b,x,1,x+3,y1,0,5,IR[1],g)
            croix(b,a+3,5,e-3,25,0,5,2.2,IR[3],g)
            for x in range(a+6,e-5,3): B4(x,32,z,x+1,45,z+3,None)
            x=e-7 if s>0 else a+4;B4(x,24,0,x+3,32,5,CU);B4(x+1,26,0,x+2,30,5,IR[2])
@bd
def portail_bois(b):
    X,Y,Z=b.N
    for x in(0,52): b.b(x,0,1,x+8,60,4,planks(0,4,W1,x)).b(x,0,0,x+8,4,5,planks(1,4,W2,x,0)).b(x,28,0,x+8,31,5,planks(1,4,W2,x+1,0))
    b.b(3,0,0,8,60,5,planks(0,5,W2,1)).b(52,0,0,57,60,5,planks(0,5,W2,2)).b(0,52,0,X,60,5,planks(1,4,W2,3,0)).b(8,0,0,52,52,5,None);b.nails([(x,y) for x in(4,54) for y in(2,29,50)]+[(x,58) for x in range(3,58,6)]+[(x,54) for x in range(3,58,6)],0,5);vantaux(b,'bois')
@bd
def portail_pierre(b): mpierre(b,60);jambes(b,8,52,52,7);linteau(b,3,57,52,6,7);b.b(8,0,0,52,52,7,None);vantaux(b,'pierre')
@bd
def portail_brique(b): mbrique(b,60);b.b(4,0,0,8,52,6,two(bricks(0,1),bricks(2)));b.b(52,0,0,56,52,6,bricks(0,1));[b.b(x,y,0,x+5,y+h,6,ST[(y+x)%3]) for x in(3,52) for y,h in((0,5),(24,5),(47,5))];linteau(b,3,57,52,6,6);b.b(8,0,0,52,52,6,None);vantaux(b,'brique')
@bd
def portail_fer(b):
    X,Y,Z=b.N;b.b(0,0,1,X,60,4,plates(0,13,12,x0=4,y0=4))
    for x in(0,52): beam(b,x,0,x+8,60,p=6);b.b(x,0,0,x+8,4,5,IR[3]).b(x,24,0,x+8,28,5,IR[3])
    beam(b,0,52,X,55,p=6);beam(b,0,57,X,60,p=6);b.b(8,0,0,52,52,5,None);vantaux(b,'fer')
# ------------------------------------------------------------------ sols et trappes
def vannerie(P):
    """briques posees en vannerie : carres de 6 voxels, deux briques couchees ou debout"""
    x,z=ix(P[:,0])%60,ix(P[:,2])%60;cx,cz=x//6,z//6;v=(cx+cz)%2==0;u=np.where(v,x%6,z%6);w=np.where(v,z%6,x%6);A=np.array([rgb(c) for c in BR]);i=cx*7+cz*3+u//3*2;return np.where(((u%3==2)|(w==5))[:,None],rgb(JT),A[i%5]*(.94+.04*(i%3))[:,None])
def larmes(P):
    """tole larmee : plaques de 1,5 m, joints sombres, rivets, larmes claires en quinconce"""
    x,z=ix(P[:,0])%30,ix(P[:,2])%30;k=(ix(P[:,0])%60//30+ix(P[:,2])%60//30)%2;c=np.array([rgb('#565f69'),rgb('#5e6772')])[k];s=(x==0)|(z==0);r=(((x==2)|(x==28))&(z%5==2))|(((z==2)|(z==28))&(x%5==2));a,e=(x-4)%6,(z-4)%6;q=((x-4)//6+(z-4)//6)%2==0;t=(x>3)&(x<27)&(z>3)&(z<27)&np.where(q,(a<3)&(e==2),(a==2)&(e<3));return np.where(s[:,None],rgb(IS),np.where(r[:,None],rgb(RV),np.where(t[:,None],rgb('#78838e'),c)))
def poutres(b,c,h=2,L=(0,28,56),w=4,**k):
    X=60
    for q in L: b.b(0,0,q,X,h,q+w,c,**k)
    for q in L: b.b(q,0,0,q+w,h,X,c,**k)
def dalle(b,m):
    if m=='brique': b.b(0,0,0,60,1,60,blocs(0,2,30,30,ST,SM,dec=0)).b(0,1,0,60,4,60,vannerie)
    elif m=='fer': b.b(0,2,0,60,4,60,larmes);b.b(0,2,0,60,3,60,IR[0]);poutres(b,IR[2])
    else: floor(b,m=='pierre')
@bd
def sol_brique(b): dalle(b,'brique')
@bd
def sol_fer(b): dalle(b,'fer')
def trappe(b,m):
    """sol perce au centre d'une baie de 1,2 m ; vantail « porte » articule sur l'arete arriere haute (pivot y=0,2 z=+0,6 ; ouvre par rotation.x positive)"""
    dalle(b,m);F=dict(bois=W2[0],pierre=ST[1],brique=ST[0],fer=IR[2])[m]
    for a in((15,0,15,45,4,18),(15,0,42,45,4,45),(15,0,18,18,4,42),(42,0,18,45,4,42)): b.b(*a,F if m!='bois' else planks(0 if a[3]-a[0]<5 else 2,3,W2,3,2 if a[3]-a[0]<5 else 0))
    if m in('pierre','brique'): [b.b(x,3,z,x+w,4,z+h,SM) for x,z,w,h in((18,15,1,3),(41,15,1,3),(18,42,1,3),(41,42,1,3),(15,18,3,1),(15,41,3,1),(42,18,3,1),(42,41,3,1),(30,15,1,3),(30,42,1,3),(15,30,3,1),(42,30,3,1))]
    if m=='fer': [b.b(x,3,z,x+1,4,z+1,RV) for x,z in[(x,z) for x in range(17,45,5) for z in(16,43)]+[(x,z) for x in(16,43) for z in range(21,42,5)]]
    b.b(18,0,18,42,4,42,None);g=b.sub('porte',(30,4,42));H=lambda *a:b.b(*a,g=g)
    if m=='pierre':
        H(18,1,18,42,4,42,blocs(0,2,12,12,GS,'#4c4d4e',dec=6));H(18,1,18,42,4,19,FE2);H(18,1,41,42,4,42,FE2);H(18,1,18,19,4,42,FE2);H(41,1,18,42,4,42,FE2)
    elif m=='fer': H(18,2,18,42,4,42,larmes);H(18,1,18,42,4,20,IR[2]);H(18,1,40,42,4,42,IR[2]);H(18,1,18,20,4,42,IR[2]);H(40,1,18,42,4,42,IR[2]);H(20,1,29,40,2,31,IR[2]);[H(x,3,z,x+1,4,z+1,RV) for x in range(20,42,5) for z in(18,41)]
    else:
        H(18,2,18,42,4,42,planks(0,4,W3 if m=='bois' else W2,6,2));H(19,1,21,41,2,25,planks(2,4,W2 if m=='bois' else W1,1,0));H(19,1,36,41,2,40,planks(2,4,W2 if m=='bois' else W1,2,0))
        for z in(21,36): H(18,3,z,42,4,z+2,FE2);[H(x,3,z,x+1,4,z+1,FE) for x in(20,25,34,39)]
    for x in(21,36): H(x,1,39,x+3,4,42,FE) # charnieres
    H(27,3,19 if m!='fer' else 21,33,4,24,None)
    q=19 if m!='fer' else 21;H(27,2,q,33,3,24,'#22262b');[H(*a,CU if m=='fer' else '#d8a93a' if m!='bois' else RV) for a in((28,3,q+1,32,4,q+2),(28,3,q+3,32,4,q+4),(28,3,q+1,29,4,q+4),(31,3,q+1,32,4,q+4))]
for _m in('bois','pierre','brique','fer'): B['trappe_'+_m]=lambda b,m=_m:trappe(b,m)
# ------------------------------------------------------------------ escaliers : 12 marches de 25 cm, montee de -Z vers +Z
def esc_masse(b,m):
    X,Y,Z=b.N;c0,c2=(pst(0)[0],pst(2)[0]) if m=='pierre' else (bricks(0),bricks(2));f=two(c0,c2,1.4)
    for i in range(12):
        y=(i+1)*5;z=i*5;e=min(z+5,60);b.b(1,max(0,y-11),z,X-1,y-1,e,f).b(0,y-1,max(0,z-1),X,y,e,blocs(0,2,15,99,ST,seed=i,j0=False,dec=0) if i%2 else blocs(0,2,20,99,ST,seed=i,j0=False,dec=0))
        for x in(0,X-3): b.b(x,max(0,y-13),z,x+3,y-1,e,f) # limons
    for x in(0,25,X-10) if m=='pierre' else (0,X-8): w=10 if m=='pierre' else 8;b.b(x,0,53,x+w,52,60,two(c0,c2,1.4) if x else f);b.b(x,0,53,x+w,3,60,ST[1])
    for x in(0,X-3): b.b(x,0,26,x+3,24,33,f).b(x,0,26,x+3,2,33,ST[1])
@bd
def escalier_pierre(b): esc_masse(b,'pierre')
@bd
def escalier_brique(b): esc_masse(b,'brique')
@bd
def escalier_fer(b):
    X,Y,Z=b.N
    for i in range(12):
        y=(i+1)*5;z=i*5;e=min(z+6,60);b.b(3,y-1,z,X-3,y,e,plates(0,54,99,x0=3,riv=99)).b(3,y-2,z,X-3,y,z+1,IR[3]).b(3,y-2,e-1,X-3,y,e,IR[0])
        for x in range(6+(i%2)*4,X-9,8): b.b(x,y-1,z+3,x+5,y,z+4,None)
        for x in(0,X-3): b.b(x,max(0,y-8),z,x+3,y-1,min(z+5,60),IR[2]).b(x,y-1,z,x+3,y,min(z+5,60),IR[3]);b.b(x if x else 0,y-4,z+2,x+3,y-3,z+3,RV)
    for x in(0,X-3):
        b.b(x,0,57,x+3,54,60,IR[1]).b(x,0,28,x+3,24,31,IR[1]).b(x,0,56,x+3,2,60,IR[3]).b(x,0,27,x+3,2,32,IR[3])
        diag(b,3,31,22,57,x+1,x+2,2.2,'#5a636d',ax=(1,2));diag(b,22,31,3,57,x+1,x+2,2.2,'#4d565f',ax=(1,2))
        diag(b,24,31,50,57,x+1,x+2,2.2,'#5a636d',ax=(1,2))
    b.b(3,48,57,X-3,51,60,IR[1]).b(3,20,28,X-3,22,31,IR[1])
# ------------------------------------------------------------------ toits : meme pente que toit_bois (coupe en deux demi-pans par fabrique.gd)
def charpente(b,c,c2):
    X=60
    for x in(1,X-3):
        for i in range(28): b.b(x,max(0,i-2),i,x+2,i,i+1,c).b(x,max(0,i-2),59-i,x+2,i,60-i,c)
        b.b(x,0,0,x+2,2,60,c2)
@bd
def toit_pierre(b):
    X=60;A=np.array([rgb(c) for c in('#4a5663','#53606e','#414c58','#5c6976','#4d5560')])
    for i in range(30):
        t=i//3;w=5;o=(t%2)*2
        def f(P,t=t,o=o): u=ix(P[:,0])+o;k=u//w;return np.where((u%w==0)[:,None],rgb('#2c343d'),A[(k*7+t*3)%5]*(1.05-.08*(i%3==0)))
        for z in(i,59-i): b.b(0,i,z,X,i+1,z+1,'#6b4a30').b(0,i+1,z,X,i+2+(i%3<1),z+1,f)
    b.b(0,30,28,X,32,32,blocs(0,2,10,99,ST,SM,dec=0,j0=False));charpente(b,W2[1],W2[0])
@bd
def toit_brique(b):
    X=60;C=['#a8492f','#b5573a','#9a4029','#bd6343','#a34f36']
    for k in range(15): # deux marches de profondeur pour garder des tuiles rondes et peu de faces
        y=k*2;t=k//3
        for z0,z1 in((y,y+2),(58-y,60-y)):
            b.b(0,y,z0,X,y+1,z1,'#6b4a30').b(0,y+1,z0,X,y+2,z1,'#5c2318')
            for r in range(10): c=C[(r*7+t*3)%5];b.b(r*6+1,y+1,z0,r*6+5,y+3,z1,shade(c,1.12) if k%3==0 else shade(c,.97 if k%3==1 else .9))
    b.b(0,29,28,X,31,32,C[2])
    for r in range(6): b.b(r*10,30,28,r*10+9,32,32,C[r%5]).b(r*10+9,30,28,r*10+10,32,32,shade(C[r%5],1.2))
    charpente(b,W2[1],W2[0])
@bd
def toit_fer(b):
    X=60
    for i in range(30):
        t=i//10;f=plates(0,12,99,seed=t*2,riv=99,cols=['#59636e','#515b65','#626d78','#4b545e'])
        def h(P,i=i,t=t): u=ix(P[:,0])%60;m=u%12;r=(i%10==1)&((u%4)==2);c=np.array([rgb(q) for q in('#59636e','#515b65','#626d78','#4d5761')])[(u//12*3+t*2)%4];return np.where((r&(m!=0))[:,None],rgb(RV),c*(.72 if i%10==0 else 1))
        for z in(i,59-i):
            b.b(0,i,z,X,i+1,z+1,IR[0]).b(0,i+1,z,X,i+2,z+1,h)
            for x in range(0,61,12): b.b(max(0,min(x-1,X-2)),i+1,z,max(2,min(x+1,X)),i+3,z+1,IR[2])
    b.b(0,30,28,X,32,32,IR[1]);[b.b(x,31,z,x+1,32,z+1,RV) for x in range(3,60,6) for z in(28,31)];charpente(b,IR[2],IR[2])
AO.update(toit_pierre=0,toit_brique=0,toit_fer=0)
# ------------------------------------------------------------------ echelles : dos contre le mur (+Z)
@bd
def echelle_bois(b):
    for x in(0,13): b.b(x,0,0,x+3,60,3,planks(0,3,W2,x+1)).b(x,1,3,x+3,4,4,W2[0]).b(x,29,3,x+3,32,4,W2[0]).b(x,56,3,x+3,59,4,W2[0])
    for y in range(4,60,6): b.b(2,y,0,14,y+2,2,W3[(y//6)%3]).b(1,y,0,2,y+1,1,FE).b(14,y,0,15,y+1,1,FE);b.b(0,y-1,1,3,y,3,ROPE) if y%12==4 else 0
@bd
def echelle_fer(b):
    for x in(0,14): b.b(x,0,0,x+2,60,3,IR[1]);[b.b(x,y,2,x+2,y+3,4,IR[2]) for y in(2,28,54)];riv(b,[(x+x//14,y) for y in range(1,60,6)],0,3)
    for y in range(4,60,6): b.b(2,y,1,14,y+1,2,'#78838e').b(2,y-1,1,3,y,2,IR[2]).b(13,y-1,1,14,y,2,IR[2])
# ------------------------------------------------------------------ rangement et meubles
def fut(g,c,r0,r1,h,cols,n=12,hoops=(),seed=0,rin=0,hc=FE2):
    """tonneau bombe a douelles : rayon r0 aux bouts, r1 au ventre"""
    A=np.array([rgb(q) for q in cols]);c=np.array(c,float);R=lambda y:r0+(r1-r0)*np.clip(1-((y-c[1])/h*2-1)**2,0,1)
    def f(P): d=np.hypot(P[...,0]-c[0],P[...,2]-c[2]);return (P[...,1]>c[1])&(P[...,1]<c[1]+h)&(d<=R(P[...,1]))&(d>=rin)
    def t(P):
        a=(np.arctan2(P[:,2]-c[2],P[:,0]-c[0])/math.pi+1)*n/2+.25;k=np.floor(a).astype(int)%n;q=A[(k*7+seed)%len(A)]*(1-.07*(k%2))[:,None]
        for y in hoops: q=np.where((np.abs(P[:,1]-y)<VS*.6)[:,None],rgb(hc),q)
        return q
    g.add(c-(r1,0,r1),c+(r1,h,r1),f,t)
@bd
def tonneau(b):
    g=b.g;fut(g,(0,0,0),.31,.375,1.1,W1+[W3[0]],14)
    for y,r in((.1,.35),(.35,.395),(.7,.395),(.95,.35)): g.cyl((0,y+.001,0),r,.048,FE2,rin=r-.09)
    g.cyl((0,1.05,0),.26,.06,None);g.cyl((0,1.0,0),.26,.05,planks(0,3,W3,2,2));b.b(7,21,7,9,22,9,None).b(7,20,6,10,21,8,W2[0]) # couvercle en retrait, bonde
    b.b(7,5,0,9,7,2,CU).b(7,7,0,9,8,1,CU2).b(6,8,0,10,9,1,CU)
def pot(b,x,z,y,w,h,c,lid=None,band=None): # petit recipient carre aux coins rabattus
    b.b(x,y,z+1,x+w,y+h,z+w-1,c).b(x+1,y,z,x+w-1,y+h,z+w,c)
    if band: b.b(x,y+h//2,z+1,x+w,y+h//2+1,z+w-1,band).b(x+1,y+h//2,z,x+w-1,y+h//2+1,z+w,band)
    if lid: b.b(x+1,y+h,z+1,x+w-1,y+h+1,z+w-1,lid)
@bd
def etagere(b):
    X,Y,Z=b.N;b.b(0,3,0,X,4,Z,planks(2,4,W3,1,0)).b(0,0,Z-1,X,3,Z,planks(1,3,W2,2,0))
    for x in(3,X-5): b.b(x,0,Z-2,x+2,3,Z-1,W2[2]).b(x,1,2,x+2,3,Z-1,W2[2]).b(x,1,2,x+2,2,3,None).b(x,0,Z-3,x+2,2,Z-2,W2[2])
    for x in(8,14,20): b.b(x,1,Z-2,x+1,2,Z-1,CU) # pateres
    pot(b,1,1,4,5,4,'#b9603a','#8a4527','#d98a5c');pot(b,7,2,4,4,3,'#d9d4c8','#8d6540')
    for i,(h,c) in enumerate(((5,'#8f2f2a'),(4,'#2f5f7a'),(5,'#4f7a3a'),(4,'#c9a24a'))): b.b(12+i,4,2,13+i,4+h,6,c)
    b.b(18,4,1,23,7,6,planks(1,3,W1,3)).b(18,5,1,23,6,2,W2[0]).b(19,7,2,22,8,5,'#76b84a').b(20,7,3,21,9,4,'#e4572e')
    b.b(25,4,2,27,7,5,'#7fb8c8').b(25,7,3,27,8,4,'#8d6540').b(25,4,2,27,5,5,'#c8782a')
@bd
def armoire(b):
    X,Y,Z=b.N # 28 40 12
    b.b(1,3,1,X-1,37,Z,planks(0,6,W1,2)).b(0,0,0,X,3,Z,planks(1,3,W2,1,0)).b(3,0,0,X-3,1,Z,None).b(0,37,0,X,40,Z,planks(1,3,W2,2,0)).b(1,36,0,X-1,37,Z,W2[1])
    for x in(1,X-3): b.b(x,3,0,x+2,36,2,W2[2])
    for x0,s in((3,2),(14,3)):
        b.b(x0,4,0,x0+11,35,1,planks(0,99,[W3[s-2]],s));b.b(x0+2,6,0,x0+9,17,1,None).b(x0+2,20,0,x0+9,33,1,None)
        for y,h in((6,11),(20,13)): b.b(x0+2,y,1,x0+9,y+h,2,planks(0,99,[W1[2]],s+4)).b(x0+3,y+1,0,x0+8,y+h-1,1,planks(0,99,[W3[1]],s+2)).b(x0+4,y+2,0,x0+7,y+h-2,1,W3[2])
    b.b(13,4,0,15,35,1,W2[1]).b(14,4,0,15,35,1,'#2b1d12')
    for x in(11,16): b.b(x,17,0,x+1,21,1,'#d8a93a')
    for x in(3,24):
        for y in(8,29): b.b(x,y,0,x+1,y+2,1,CU)
    b.b(12,38,0,16,39,1,'#d8a93a')
@bd
def table(b):
    X,Y,Z=b.N;b.b(0,Y-2,0,X,Y,Z,planks(2,5,W3,2,0)).b(2,Y-4,2,X-2,Y-2,Z-2,W2[1]).b(4,Y-4,4,X-4,Y-2,Z-4,None)
    for x in(2,X-5):
        for z in(2,Z-5): b.b(x,0,z,x+3,Y-2,z+3,planks(0,3,W2,x)).b(x,9,z,x+3,10,z+3,W2[2])
        b.b(x+1,3,4,x+2,5,Z-4,W1[1])
    b.b(4,3,Z//2-1,X-4,5,Z//2+1,W1[1])
    for x in(1,X-2):
        for z in(2,7,11,Z-2): b.b(x,Y-1,z,x+1,Y,z+1,FE)
@bd
def chaise(b):
    X,Y,Z=b.N # 10 20 10 : dossier en +Z
    for x in(0,X-2): b.b(x,0,0,x+2,8,2,W2[1]).b(x,0,Z-2,x+2,Y,Z,planks(0,2,W2,x))
    b.b(0,8,0,X,10,Z,planks(0,3,W3,1,2)).b(1,6,1,X-1,8,Z-1,W2[0]).b(2,3,0,X-2,4,1,W1[1]).b(0,3,2,1,4,Z-2,W1[1]).b(X-1,3,2,X,4,Z-2,W1[1])
    b.b(0,Y-4,Z-2,X,Y-1,Z,planks(1,3,W3,2,0)).b(2,Y-7,Z-2,X-2,Y-6,Z,W3[0]);b.b(3,10,Z-2,4,Y-4,Z-1,W1[2]).b(X-4,10,Z-2,X-3,Y-4,Z-1,W1[2])
    b.b(1,10-1,1,X-1,10,Z-3,'#a8402f').b(2,9,2,X-2,10,Z-4,'#c1533c')
@bd
def banc(b):
    X,Y,Z=b.N # 32 10 9
    b.b(0,Y-2,0,X,Y,Z,planks(2,5,W3,4,0));b.b(4,2,Z//2,X-4,4,Z//2+1,W1[1]);b.b(2,Y-3,Z//2,X-2,Y-2,Z//2+1,W1[0])
    for x in(3,X-6): b.b(x,0,1,x+3,Y-2,Z-1,planks(2,4,W2,x)).b(x,0,3,x+3,2,Z-3,None).b(x+1,Y-1,2,x+2,Y,3,FE).b(x+1,Y-1,Z-3,x+2,Y,Z-2,FE)
LV=['#8f2f2a','#2f5f7a','#4f7a3a','#c9a24a','#6b3f6e','#b5602f','#28425e','#e0d5b8','#7a2f45','#3f7a72']
@bd
def bibliotheque(b):
    X,Y,Z=b.N;rs=np.random.default_rng(8) # 28 40 8
    b.b(0,0,0,X,Y,Z,planks(0,6,W1,3)).b(2,3,0,X-2,37,Z-1,None).b(2,3,Z-2,X-2,37,Z-1,W2[0]).b(0,37,0,X,Y,Z,planks(1,3,W2,2,0)).b(0,0,0,X,3,Z,planks(1,3,W2,4,0))
    for x in(0,X-2): b.b(x,3,0,x+2,37,1,W2[2])
    ys=(3,10,17,24,31)
    for k,y in enumerate(ys):
        if k: b.b(2,y-1,0,X-2,y,Z-2,W3[k%3])
        x=2;H=ys[1]-ys[0]-1
        while x<X-2:
            if (k,x>12) in((1,True),(3,False),(4,True)) and rs.random()<.3 and x<X-8 and not any(q==k for q in getattr(b,'ob',[])): # un objet par etagere
                b.ob=getattr(b,'ob',[])+[k]
                if k==1: b.b(x+1,y,2,x+5,y+1,5,W2[0]).b(x+1,y+1,1,x+5,y+4,5,'#e6dcc0').b(x+1,y+2,1,x+2,y+3,2,'#2a211a').b(x+4,y+2,1,x+5,y+3,2,'#2a211a').b(x+2,y+1,1,x+4,y+2,2,'#c9bc98') # crane
                elif k==3: b.b(x+1,y,2,x+5,y+1,5,'#d8a93a').b(x+2,y+1,2,x+4,y+4,4,'#ff9c1a',1).b(x+1,y+2,2,x+5,y+3,5,'#ffb52a',1) # ambre
                else: pot(b,x+1,1,y,4,4,'#3f7a8a','#2f5f6e','#d9d4c8')
                x+=6;continue
            w=1 if rs.random()<.6 else 2;w=min(w,X-2-x);h=int(rs.integers(4,H+1)) if k else int(rs.integers(5,7));h=min(h,H);c=LV[rs.integers(len(LV))]
            if rs.random()<.06: x+=1;continue
            z=int(rs.integers(1,3));b.b(x,y,z,x+w,y+h,Z-2,c)
            if h>4: b.b(x,y+h-2,z,x+w,y+h-1,z+1,'#e8c45a' if rs.random()<.6 else shade(c,1.4))
            x+=w
@bd
def tapis(b):
    X,Y,Z=b.N;R1,R2,O,N_,K='#8f2f2a','#6e2220','#d9a24a','#28425e','#e8dcc0' # 40 1 60
    def f(P):
        x=ix(P[:,0])-600+20;z=ix(P[:,2])-600+30;x=np.minimum(x,39-x);z=np.minimum(z,59-z);d=np.minimum(x,z-2);u,v=19.5-x,29.5-z;L=u/11+v/18;S=u/4.5+v/7.5;m=(x*2+z)%6
        c=np.broadcast_to(rgb(R1),(len(P),3)).copy()
        for k,q in((d==1,O),(d==2,N_),(d==3,N_),(d==4,N_),((d==3)&((x+z)%4<2),K),(d==5,O),(L<1.0,N_),(L<.86,O),(L<.76,R2),(S<1,O),(S<.7,N_),(S<.35,K),((d>5)&(np.hypot(u-12,v-21)<2.6),O),((d>5)&(np.hypot(u-12,v-21)<1.3),N_)): c[k]=rgb(q)
        return np.where((d<1)[:,None],rgb(R2),c)
    b.b(0,0,2,X,1,Z-2,f)
    for x in range(0,X,2): b.b(x,0,0,x+1,1,2,K).b(x,0,Z-2,x+1,1,Z,K)
@bd
def cheminee(b):
    X,Y,Z=b.N;c,c2=pst(0,4)[0],pst(2,4)[0];f=two(c,c2,.78);f2=two(c,c2,.53) # 32 56 16
    b.b(0,0,2,X,3,Z,blocs(0,2,8,99,ST,SM,dec=0,j0=False)).b(0,0,0,X,2,Z,blocs(0,1,8,99,ST,SM,dec=0,j0=False)) # sole
    b.b(1,3,3,X-1,24,Z,f).b(7,3,3,X-7,18,13,None).b(8,18,3,X-8,20,13,None)
    for y in range(3,18): # piedroits
        b.b(4,y,2,7,y+1,4,ST[(y//5)%4] if y%5 else SM).b(X-7,y,2,X-4,y+1,4,ST[(y//5+1)%4] if y%5 else SM)
    b.b(4,18,2,X-4,22,4,blocs(0,1,6,99,ST,SM,dec=0,j0=False)).b(9,18,2,X-9,19,4,None).b(13,18,2,19,23,4,shade(ST[2],1.1))
    b.b(0,24,0,X,27,Z,planks(1,3,W2,3,0)).b(1,23,1,X-1,24,Z,W2[0]);[b.b(x,20,1,x+2,24,3,W2[1]) for x in(2,X-4)] # tablette
    b.b(3,27,5,X-3,30,Z,f)
    for i in range(6): b.b(4+i//2,30+i,6+i//2,X-4-i//2,31+i,Z,f2)
    b.b(6,36,8,X-6,Y-5,Z,two(c,c2,.48)).b(4,Y-5,6,X-4,Y-3,Z,ST[3]).b(5,Y-3,7,X-5,Y,Z,ST[1]) # s'arrete sous le plafond
    b.b(7,3,12,X-7,18,13,'#2a2422').b(7,3,4,X-7,4,12,'#2a2220')
    g=b.g;L=pal(W2,.1)
    for z,y,r in((6,5,.07),(9,5,.075),(7.5,7,.065)): g.cap(b.p(9,y,z),b.p(23,y,z),r,r,L,flat=True)
    for x in(10,20): b.b(x,4,4,x+1,8,5,FE).b(x,4,5,x+1,5,11,FE)
    b.b(9,4,5,23,5,11,pal(['#c2330a','#ff7a18','#3a2420','#ffbe3a'],.09),1);flames(g,b.p(16,7,8),.26,.42,9,6)
    b.b(5,27,4,8,31,7,'#d9d4c8').b(6,31,5,7,33,6,'#ffd24a',1).b(24,27,2,28,28,6,'#d8a93a').b(25,28,3,27,31,5,'#b9603a').b(24,30,3,28,31,5,'#549a37').b(25,31,3,27,32,4,'#e4572e') # bougie, plante
    b.b(12,27,2,20,28,5,W2[2]).b(13,28,3,19,31,4,'#e6dcc0').b(14,29,2,15,30,4,'#2a211a').b(17,29,2,18,30,4,'#2a211a').b(15,28,2,17,29,3,'#c9bc98') # crane
# ------------------------------------------------------------------ eclairage
def chaine(b,x,z,y0,y1,c=FE): [b.b(x,y,z,x+1,y+1,z+1,c if y%2 else FE2) for y in range(y0,y1)]
@bd
def torche_murale(b):
    b.b(0,1,7,4,6,8,FE).b(1,0,7,3,7,8,FE2);[b.b(x,y,7,x+1,y+1,8,RV) for x,y in((0,1),(3,1),(0,5),(3,5))]
    b.b(1,2,3,3,3,7,FE).b(0,3,1,4,4,5,FE).b(1,3,2,3,4,4,W2[1]).b(1,1,2,3,7,4,planks(0,2,W2,1)).b(0,6,1,4,7,5,FE).b(1,0,2,3,1,4,FE2)
    b.b(0,7,1,4,8,5,'#ff8a1c',1).b(1,7,1,3,8,2,'#ffd24a',1).b(1,7,4,3,8,5,'#ffd24a',1).b(1,8,1,3,9,5,'#ff8a1c',1).b(0,8,2,4,9,4,'#ff8a1c',1).b(1,8,1,2,10,2,'#ffd24a',1).b(1,9,2,3,11,4,'#e8450c',1).b(3,9,3,4,10,4,'#e8450c',1).b(1,11,2,2,12,3,'#e8450c',1).b(2,11,3,3,12,4,'#ff8a1c',1)
@bd
def lanterne(b):
    X,Y,Z=b.N # 6 10 8
    b.b(1,2,7,5,10,8,FE).b(2,1,7,4,10,8,FE2).b(2,9,2,4,10,7,FE2).b(2,8,5,4,9,6,FE2).b(2,7,6,4,8,7,FE2).b(2,8,2,4,9,4,FE)
    b.b(0,1,0,6,2,6,CU).b(0,6,0,6,7,6,CU).b(1,7,1,5,8,5,shade(CU,.8)).b(1,0,1,5,1,5,shade(CU,.8))
    for x in(0,5):
        for z in(0,5): b.b(x,2,z,x+1,6,z+1,CU2)
    b.b(1,2,1,5,6,5,'#ff9c1a',1);[b.b(*q,'#ffe88a',1) for q in((2,2,1,4,4,5),(2,4,1,3,5,5),(1,2,2,5,4,4),(1,4,2,5,5,3))];b.b(1,1,1,5,2,5,shade(CU,.7))
@bd
def lustre(b):
    X,Y,Z=b.N;g=b.g;c=np.zeros(3) # 22 18 22 : haut contre le plafond
    g.box((0,.875,0),(.1,.025,.1),FE);chaine(b,10,10,13,17);chaine(b,11,11,13,17)
    g.cyl((0,.6,0),.1,.05,CU);g.cyl((0,.05,0),.1,.05,CU2);g.cyl((0,0,0),.05,.05,CU);g.cyl((0,.1,0),.06,.55,CU);g.cyl((0,.3,0),.1,.1,CU2)
    g.cyl((0,.2,0),.45,.1,lambda P:np.where(((np.floor((np.arctan2(P[:,2],P[:,0])/math.pi+1)*8+.5)%2)==0)[:,None],rgb(CU),rgb(shade(CU,.85))),rin=.36)
    b.b(2,4,10,20,5,12,CU).b(10,4,2,12,5,20,CU)
    for i in range(8):
        a=i*math.pi/4;x,z=math.cos(a)*.46,math.sin(a)*.46;x,z=[round(q/VS)*VS for q in(x,z)]
        g.box((x,.325,z),(.08,.025,.08),CU2);g.box((x,.4,z),(.05,.05,.05),'#f3ead6');g.box((x,.475,z),(.05,.025,.05),'#ffb52a',1);g.box((x+.025,.525,z+.025),(.025,.04,.025),'#ffe07a',1)
    for x in(2,19): [b.b(x if x==2 else 19,5+k,10,x+1,6+k,11,FE2) for k in range(0)]
    for k in range(7): # chaines en biais
        for s in(-1,1): r=.38-.05*k;y=.31+.05*k;g.box((s*(r+.0),y,.025),(.025,.025,.025),FE if k%2 else FE2);g.box((.025,y,s*r),(.025,.025,.025),FE if k%2 else FE2)
@bd
def brasero(b):
    g=b.g;c,_=pst(0,3);A=np.array([rgb(q) for q in GS])
    b.b(1,0,1,15,2,15,ST[1]).b(2,2,2,14,3,14,ST[3]).b(4,3,4,12,10,12,lambda P:np.where((np.abs(P[:,0])>=np.abs(P[:,2])+.01)[:,None],pst(2,3)[0](P),c(P))).b(3,9,3,13,10,13,ST[1])
    g.cyl((0,.5,0),.24,.1,FE,r2=.33);g.cyl((0,.6,0),.33,.1,FE,r2=.4);g.cyl((0,.7,0),.4,.1,FE2);g.cyl((0,.66,0),.33,.2,None);g.cyl((0,.62,0),.31,.1,pal(['#c2330a','#ff7a18','#3a2420','#ffbe3a'],.09),1)
    for i in range(8): a=i*math.pi/4;g.box((math.cos(a)*.375,.725,math.sin(a)*.375),(.03,.025,.03),CU)
    for s in(-1,1): g.box((s*.375,.8,0),(.025,.05,.1),FE)
    flames(g,(0,.7,0),.27,.48,11,5)
# ------------------------------------------------------------------ decor
@bd
def panneau(b):
    X,Y,Z=b.N # 24 28 3 : planche vierge 0,9 x 0,45 m, face avant a z=-0,025
    for x in(3,18): b.b(x,0,1,x+3,Y,3,planks(0,3,W2,x)).b(x,Y-1,1,x+3,Y,3,W2[2])
    b.b(0,15,0,X,27,2,planks(1,3,W1,2,0)).b(3,17,0,X-3,26,1,None).b(3,17,1,X-3,26,2,W3[2]).b(0,14,1,X,15,2,W2[0])
    for x in(1,X-2): b.b(x,16,0,x+1,17,1,FE).b(x,25,0,x+1,26,1,FE)
    for x,z in((2,1),(6,0),(17,0),(21,1)): b.b(x,0,z,x+1,2+z,z+1,'#5fa343')
@bd
def tableau(b):
    """couchant sur la lagune : volcan, palmier et long-cou"""
    b.b(0,0,0,20,16,2,'#b07f2c').b(1,1,0,19,15,1,None).b(0,15,0,20,16,1,'#d8a93a').b(0,0,0,20,1,1,'#8d6322').b(0,0,0,1,16,1,'#c4923a').b(19,0,0,20,16,1,'#c4923a')
    L=["yyyyyyyyyyyyyyyyyy","yyyyyPPyyyyyyyyyyy","yyyyyyPPyyydddyyyy","yyoooorroooddddooo","ooooorrroooooddooo","ooooprrppoooooddoo","ooopppprppooooddoo","oopppppppppoooddoo","oppppppppppppodddd","wwwwwwwwwwwwwddddd","wwYYwwwwwwwwwddddd","wwwwwwYwwwwwwddddd","gswwYYwwwwYwwdwddw","ggssswwwwYwwwdwddw"]
    b.g.pix([l[::-1] for l in L],dict(y='#ffd27a',o='#f0904a',r='#e2452a',p='#6b4a7a',P='#a8788a',g='#4f7a3a',d='#2a2436',w='#3f7fa0',Y='#ffe3a0',s='#d9bd82'),b.p(1,1,1)+(.025,.025,.025),'xy')
PATTE=["    aa    ","    kk    ","    kk    ","a   kk   a","kk  kk  kk","kk  kk  kk"," kk kk kk "," kk kk kk ","  kkkkkk  ","  kkkkkk  ","   kkkk   ","    kk    "] # empreinte de theropode, griffes dorees
@bd
def banniere(b):
    X,Y,Z=b.N;C='#a8362c' # 16 36 2
    b.b(0,33,0,X,35,2,W2[1]).b(0,33,0,1,36,2,'#d8a93a').b(X-1,33,0,X,36,2,'#d8a93a').b(7,34,0,9,36,2,FE)
    b.b(1,3,0,X-1,33,1,lambda P:np.where((np.abs(P[:,0])>.3)[:,None],rgb('#d8a93a'),rgb(C)));b.b(1,3,0,2,33,1,C).b(X-2,3,0,X-1,33,1,C)
    b.b(1,31,0,X-1,33,2,shade(C,.8)).b(1,29,0,X-1,30,1,'#d8a93a').b(1,3,1,X-1,31,2,shade(C,.6))
    b.g.pix(PATTE,dict(k='#f3e4bc',a='#e8b84a'),b.p(3,14,0)+(.025,.025,.025),'xy');b.b(3,10,0,X-3,11,1,'#d8a93a').b(7,8,0,9,9,1,'#f3e4bc')
    for x in range(1,X-1): # pointe en queue d'hirondelle
        h=int(round(7*(1-abs(x+.5-8)/7)));b.b(x,0,0,x+1,3+h,2,None);b.b(x,2+h,0,x+1,3+h,2,'#d8a93a')
    for x in(1,X-2): b.b(x,0,0,x+1,3,1,'#d8a93a')
def fleur(b,x,z,y0,y1,c,c2,t=1):
    b.b(x,y0,z,x+1,y1,z+1,'#549a37');b.b(x-1,y1-1,z,x+2,y1,z+1,c).b(x,y1-1,z-1,x+1,y1,z+2,c).b(x,y1-1,z,x+1,y1+1,z+1,c2);b.b(x+1,(y0+y1)//2,z,x+2,(y0+y1)//2+1,z+1,'#76b84a')
@bd
def pot_fleurs(b):
    T='#b9603a' # 8 16 8
    b.b(1,0,1,7,1,7,shade(T,.75)).b(1,1,1,7,3,7,shade(T,.95)).b(0,3,1,8,5,7,T).b(1,3,0,7,5,8,T).b(0,5,0,8,7,8,'#d07a4e').b(1,6,1,7,7,7,'#4d3624').b(1,3,0,7,4,1,'#e8c08a').b(1,3,7,7,4,8,'#e8c08a').b(0,3,1,1,4,7,'#e8c08a').b(7,3,1,8,4,7,'#e8c08a')
    for x,z in((1,2),(5,1),(2,5),(6,5),(3,3)): b.b(x,7,z,x+1,9,z+1,'#549a37').b(x,7,z+1,x+1,8,z+2,'#76b84a')
    fleur(b,2,5,7,13,'#d8443a','#ffd24a');fleur(b,5,2,7,12,'#f3ead6','#ffd24a');fleur(b,4,4,7,15,'#e88ab0','#fff0c0');fleur(b,1,2,7,10,'#6f7fd8','#ffd24a');fleur(b,6,6,7,10,'#ff9434','#7a2a14')
@bd
def jardiniere(b):
    X,Y,Z=b.N # 28 12 8
    b.b(0,1,0,X,6,Z,planks(1,3,W1,2,0)).b(1,5,1,X-1,6,Z-1,'#4d3624')
    for x in(0,13,X-2): b.b(x,0,0,x+2,6,1,W2[1]).b(x,0,Z-1,x+2,6,Z,W2[1])
    for x in(0,X-1): b.b(x,0,0,x+1,6,Z,planks(1,3,W2,x))
    rs=np.random.default_rng(3)
    for x in range(1,X-1):
        for z in range(1,Z-1):
            if rs.random()<.42: b.b(x,6,z,x+1,7+int(rs.random()<.4),z+1,['#549a37','#76b84a','#3f8a34'][rs.integers(3)])
    for i,(x,z,h,c,c2) in enumerate(((3,3,10,'#d8443a','#ffd24a'),(7,5,11,'#ffd23a','#a85a1c'),(10,2,9,'#6f7fd8','#fff0c0'),(14,4,11,'#f3ead6','#ffd24a'),(17,2,9,'#e88ab0','#fff0c0'),(20,5,11,'#ff9434','#7a2a14'),(24,3,10,'#d8443a','#ffd24a'))): fleur(b,x,z,6,h,c,c2)
    b.b(1,3,0,2,5,1,'#76b84a').b(2,2,0,3,4,1,'#549a37').b(X-4,3,0,X-2,5,1,'#76b84a').b(X-3,1,0,X-2,3,1,'#549a37') # retombant
@bd
def mangeoire(b): import dressage_items;dressage_items.mangeoire(b,planks,W1,W2,W3,FE)
# ------------------------------------------------------------------ defenses
def pieu(b,g,x,z,r,y0,y1,seed,pointe=8,cap=True):
    """rondin vertical en indices : ecorce par filets verticaux (peu de faces), pointe taillee claire"""
    A=np.array([rgb(c) for c in W1+['#6d4c30']]);q=b.p(x,0,z);H=(y1-pointe)*VS
    def col(P): a=np.floor((np.arctan2(P[:,2]-q[2],P[:,0]-q[0])/math.pi+1)*4.5).astype(int);c=A[(a*5+seed*3)%len(A)];n=((ix(P[:,1])+a*13+seed*7)%23==0);return np.where(n[:,None],c*.7,c)
    g.cyl(q+(0,y0*VS,0),r,H-y0*VS,col)
    if pointe: g.cyl(q+(0,H,0),r,pointe*VS,lambda P:np.where((P[:,1]<H+VS)[:,None],rgb('#c79a62'),rgb('#dcb47c')),r2=.03)
@bd
def palissade(b):
    X,Y,Z=b.N;g=b.g # 60 68 8
    for i in range(10): pieu(b,g,3+i*6,4,.19 if i%3 else .2,0,(68,65,67,64,68,66,68,65,67,66)[i],i,8+i%2)
    for y in(14,46):
        b.b(0,y,5,X,y+4,8,planks(1,4,W2,y,0))
        for i in range(10): x=1+i*6;b.b(x+1,y-1,0,x+3,y+5,1,ROPE) if i%3==1 else 0;b.b(x+1,y-1,7,x+3,y+5,8,ROPE) if i%3==1 else 0
    for s in(-1,1): b.b(*((-3,0,0,0,Y,Z) if s<0 else (X,0,0,X+3,Y,Z)),None)
def pal_(b,g,x,w,z0,z1,y0,y1,c):
    """pal equarri a pointe claire"""
    b.b(x,y0,z0,x+w,y1-w,z1,c,g=g)
    for k in range(3): e=min(k,(w-1)//2);b.b(x+e,y1-w+k*w//3,z0+(k>1),x+w-e,y1-w+(k+1)*w//3,z1-(k>1),['#c79a62','#d2a870','#e0ba84'][k],g=g)
@bd
def palissade_porte(b):
    X,Y,Z=b.N;g=b.g
    for i,x in enumerate((4,56)): pieu(b,g,x,4,.2,0,68,i,8);[b.b(x-4,y,0,x+4,y+3,8,ROPE) for y in(6,)]
    b.b(0,53,1,X,58,7,planks(1,5,W2,3,0))
    for i in range(7): pal_(b,g,9+i*6,5,2,6,57,(65,68,64,67,63,68,65)[i],W1[i%3])
    for x in(0,52): b.b(x,51,0,x+8,60,8,None);pieu(b,g,x+4,4,.2,40,68,x,8);[b.b(x+k,52,0,x+k+2,59,1,ROPE).b(x+k,52,7,x+k+2,59,8,ROPE) for k in(1,5)]
    b.b(8,0,0,52,53,8,None)
    for nm,a,e,s in(('porte_g',8,30,1),('porte_d',30,52,-1)):
        h=b.sub(nm,(a if s>0 else e,0,4))
        for i in range(4): x=a+(i*11+1)//2;w=a+((i+1)*11+1)//2-x;pal_(b,h,x,w,2,5,1,(50,52,51,53)[i if s>0 else 3-i],planks(0,3,[W1[i%3],W2[2]],i));b.b(x,1,2,x+1,44,3,None,g=h)
        for y in(8,24,38): b.b(a,y,5,e,y+4,8,planks(1,4,W2,y,0),g=h)
        diag(b,*((a,12,e,38) if s>0 else (e,12,a,38)),5,8,4,W1[0],h)
        for y in(9,39): x=a if s>0 else e-14;b.b(x,y,1,x+14,y+2,2,FE2,g=h);riv(b,[(x+k,y) for k in(2,7,12)],1,2,h,FE)
        x=e-5 if s>0 else a+3;b.b(x,22,1,x+2,28,2,FE,g=h).b(x,23,0,x+2,27,1,'#d8a93a',g=h).b(x,22,7,x+2,28,8,FE,g=h)
@bd
def portillon(b):
    X,Y,Z=b.N # 60 24 4 : baie de 1,4 m au centre
    for x in(0,12,44,56): b.b(x,0,0,x+4,23,4,planks(0,4,W2,x)).b(x+1,23,1,x+3,24,3,W2[2])
    for y in(6,15):
        b.b(0,y,1,12,y+4,3,planks(1,4,W1,y,0)).b(48,y,1,X,y+4,3,planks(1,4,W1,y+1,0));[b.b(x+1,y+1,0,x+2,y+2,4,FE).b(x+2,y+2,0,x+3,y+3,4,FE) for x in(0,12,44,56)]
    g=b.sub('porte',(16,0,2))
    for y in(3,17): b.b(16,y,1,44,y+3,3,planks(1,3,W3,y,0),g=g)
    diag(b,18,5,42,18,1,3,3,W1[2],g)
    for i,x in enumerate((16,22,28,34,40)): b.b(x,2,0+1,x+4 if i in(0,4) else x+3,21 if i%2==0 else 20,2,planks(0,4,W3,i),g=g)
    for y in(4,18): b.b(16,y,0,26,y+1,1,FE,g=g)
    b.b(41,11,0,43,14,1,'#d8a93a',g=g).b(41,11,3,43,14,4,'#d8a93a',g=g)
@bd
def piege_machoire(b):
    """arme : machoires a plat, dents dressees ; refermer en tournant a de +80 deg et b de -80 deg autour de x"""
    g=b.g;R=.42 # 20 5 20
    b.b(1,0,9,19,1,11,FE).b(9,0,0,11,1,20,FE).b(6,0,6,14,1,14,IR[3]).b(7,1,7,13,2,13,'#78838e').b(8,1,8,12,2,12,CU)
    for x in(0,17): b.b(x,0,7,x+3,2,13,IR[0]).b(x,2,8,x+3,3,12,IR[3]).b(x+1,3,9,x+2,4,11,RV) # ressorts
    b.b(0,1,13,1,2,15,FE2)
    for s,nm in((-1,'machoire_a'),(1,'machoire_b')):
        h=b.sub(nm,(10,2,10));f=lambda P,s=s:(np.abs(np.hypot(P[...,0],P[...,2])-R)<.045)&(P[...,2]*s>.0)
        h.add((-.5,.1,-.5),(.5,.15,.5),lambda P,f=f:f(P)&(P[...,1]>.1)&(P[...,1]<.15),'#6a7580')
        for k in range(9): a=math.pi*(k+.5+.0)/9;x,z=math.cos(a)*R,math.sin(a)*R*s;x,z=[(math.floor(q/VS)+.5)*VS for q in(x,z)];h.box((x,.175,z),(.025,.025,.025),'#aeb8c2');h.box((x,.225,z),(.025,.025,.025),'#dfe6ec') if k%2 else 0
@bd
def cloche_alarme(b):
    X,Y,Z=b.N;g=b.g # 18 46 18
    for x in(1,X-4): b.b(x,0,7,x+3,38,11,planks(0,3,W2,x)).b(x,0,2,x+3,3,16,planks(1,3,W1,x)).b(x-(x==1),0,7,x+3+(x>1),2,11,W2[0]);diag(b,3,3,14,7.5,x,x+3,2.6,W1[0],ax=(1,2));diag(b,3,15,14,10.5,x,x+3,2.6,W1[0],ax=(1,2))
    b.b(0,34,7,X,38,11,planks(1,4,W1,2,0)).b(4,9,8,14,11,10,W1[1])
    for i in range(9): y=35+i;[b.b(0,y,z,X,y+2,z+1,planks(0,5,['#a05a3c','#8a4a32'],i//2,2)) for z in(i,17-i)]
    b.b(0,45,8,X,46,10,W2[1]).b(0,44,7,X,45,11,W2[0]);[b.b(x,37,3,x+2,39,15,W2[0]) for x in(1,X-3)];b.b(8,32,8,10,34,10,FE)
    c=b.sub('cloche',(9,33,9));q=b.p(9,0,9);Y0=22*VS
    for y,h,r,k in((22,1,.27,CU2),(23,1,.24,CU),(24,3,.2,CU2),(27,1,.175,shade(CU,.85)),(28,2,.16,CU2),(30,1,.12,CU),(31,1,.08,CU)): c.cyl(q+(0,y*VS+.001,0),r,h*VS-.002,k)
    for y,h,r in((21,2,.2),(23,3,.16),(26,3,.11)): c.cyl(q+(0,y*VS+.001,0),r,h*VS-.002,None)
    c.box(q+(0,1.6,0),(.05,.05,.05),FE);c.box(q+(0,1.3,0),(.025,.25,.025),FE2);c.box(q+(0,1.05,0),(.06,.055,.06),FE);c.box(q+(0,.86,0),(.025,.15,.025),ROPE);c.box(q+(0,.68,0),(.05,.05,.05),shade(ROPE,.8))
# ------------------------------------------------------------------ dinosaures : pieces des creatures du jeu, remises a l'echelle et posees
def dino(b,g,nom,noms,T,s,rot={},teinte=None,code=0):
    """pose des pieces d'une creature : T(x,y,z) = place du pivot de la premiere piece, s = echelle, rot = {piece:(rx,ry,rz) en degres}"""
    import creatures as c
    from itertools import product
    P={p.name:p for p in c.CREA[nom][0]};vs=VS/s;M={};P0=P[noms[0]].pivot
    def R(a):
        x,y,z=np.radians(a);X=np.array([[1,0,0],[0,math.cos(x),-math.sin(x)],[0,math.sin(x),math.cos(x)]]);Y=np.array([[math.cos(y),0,math.sin(y)],[0,1,0],[-math.sin(y),0,math.cos(y)]]);Z=np.array([[math.cos(z),-math.sin(z),0],[math.sin(z),math.cos(z),0],[0,0,1]]);return Y@X@Z
    def mat(n): # (A,t) : C -> A*C+t dans le repere de la creature
        if n in M: return M[n]
        p=P[n];r=R(rot.get(n,(0,0,0)));a,t=(np.eye(3),np.zeros(3)) if n==noms[0] or p.parent not in noms else mat(p.parent);M[n]=(a@r,t+a@(p.pivot-r@p.pivot));return M[n]
    for n in noms:
        A,t=mat(n);occ,col,org=P[n].grid(vs);sh=np.array(occ.shape);T_=np.array(T,float);A=A*s;t=t*s+T_-P0*s;Ai=np.linalg.inv(A)
        K=np.array([A@(org+np.array(e)*sh*vs)+t for e in product((0,1),repeat=3)]);H=np.array(list(product((-.25,.25),repeat=3)))*VS;exact=not any(any(rot.get(m,(0,0,0))) for m in noms)
        def look(Q,occ=occ,org=org,Ai=Ai,t=t,sh=sh): i=np.floor(((Q-t)@Ai.T-org)/vs+1e-6).astype(int);ok=((i>=0)&(i<sh)).all(-1);i=np.clip(i,0,sh-1);return ok&occ[tuple(np.moveaxis(i,-1,0))],i
        def f(Q,look=look):
            if exact: return look(Q)[0]
            return sum(look(Q+h)[0].astype(int) for h in H)>=4
        def k(Q,look=look,col=col):
            ok,i=look(Q);C=col[tuple(i.T)][:,:3].copy()
            for h in H: # voxel vise vide : couleur d'un voisin plein
                o2,i2=look(Q[~ok]+h) if (~ok).any() else (np.zeros(0,bool),None)
                if not len(o2): break
                j=np.flatnonzero(~ok)[o2];C[j]=col[tuple(i2[o2].T)][:,:3];ok[j]=True
            return teinte(C,Q) if teinte else np.round(C*14)/14
        g.add(K.min(0),K.max(0),f,k,code)
def ecu(b,x0,x1,y0,y1,z0,z1,c,bord):
    """plaque de bois en forme d'ecu"""
    m=(x0+x1)/2;w=(x1-x0)/2;h=y1-y0
    for y in range(y0,y1):
        t=(y-y0)/h;r=w*min(1,math.sqrt(max(0,1-max(0,(.45-t)/.45)**2)))-(2 if y>=y1-1 else 1 if y>=y1-2 else 0);r=max(r,1);a,e=int(round(m-r)),int(round(m+r));b.b(a,y,z0+1,e,y+1,z1,bord).b(a+2,y,z0,e-2,y+1,z0+1,c if y0+3<y<y1-3 else bord)
@bd
def trophee_raptor(b):
    X,Y,Z=b.N;ecu(b,0,14,0,16,16,18,planks(0,4,W1,2),W2[1]);b.b(4,1,15,10,3,16,'#d8a93a') # 14 16 18, tete vers -Z
    A,D_,V,N_,E_='#b5702c','#8a4f1e','#ead2a2','#3b2415','#f7f0dc';sk=lambda P:np.where((ix(P[:,2])%4==0)[:,None]&(P[:,1]>.5)[:,None],rgb(N_),np.where((P[:,1]<.42)[:,None],rgb(V),np.where((ix(P[:,2])%4==1)[:,None],rgb(D_),rgb(A))))
    b.b(4,4,13,10,12,16,sk).b(3,5,14,11,11,16,sk) # encolure
    b.b(3,7,8,11,13,14,sk).b(4,13,9,10,14,14,D_).b(4,7,4,10,12,9,sk).b(5,7,0,9,10,5,sk).b(4,8,2,10,10,5,sk).b(5,10,1,9,11,5,A).b(5,12,6,9,13,9,D_)
    b.b(5,9,0,6,10,1,N_).b(8,9,0,9,10,1,N_) # narines
    for x in(3,10): b.b(x,10,8,x+1,12,11,'#d7ff3a').b(x,10,9,x+1,12,10,'#16120e') # oeil a pupille fendue
    for x in(3,9): b.b(x,12,7,x+2,13,12,N_)
    b.b(4,5,11,10,7,14,sk).b(5,6,5,9,7,12,'#8f2f3a').b(5,4,8,9,5,12,V).b(5,3,4,9,4,9,V).b(4,4,7,10,5,12,D_).b(4,3,5,5,4,9,D_).b(9,3,5,10,4,9,D_).b(5,2,2,9,3,6,V).b(5,3,2,6,4,5,D_).b(8,3,2,9,4,5,D_) # machoire ouverte
    b.b(6,4,3,8,5,9,'#c2485a').b(6,5,7,8,6,11,'#a83a4a') # langue
    for z in(0,2,4,6): b.b(5,6-(z%4==0),z,6,7,z+1,E_).b(8,6-(z%4==0),z,9,7,z+1,E_)
    for z in(3,6): b.b(4,6,z+1,5,7,z+2,E_).b(9,6,z+1,10,7,z+2,E_)
    for z in(2,4): b.b(5,4,z,6,5+(z==2),z+1,E_).b(8,4,z,9,5+(z==2),z+1,E_)
    for z in(6,8): b.b(4,4+(z>6),z,5,5+(z>6)+1,z+1,E_).b(9,4+(z>6),z,10,5+(z>6)+1,z+1,E_)
    for x,z0,z1,y,c in((6,8,13,14,'#2f6f8f'),(7,8,13,14,'#2f6f8f'),(6,10,16,15,'#4fa3c4'),(7,10,16,15,'#4fa3c4'),(5,11,15,14,'#24566f'),(8,11,15,14,'#24566f'),(4,13,16,13,'#2f6f8f'),(9,13,16,13,'#2f6f8f')): b.b(x,y,z0,x+1,y+1,z1,c)
@bd
def trophee_trex(b):
    X,Y,Z=b.N;ecu(b,0,32,0,32,36,38,planks(0,5,W1,2),W2[1]);b.b(10,2,35,22,5,36,'#d8a93a')
    dino(b,b.g,'tyrannosaure',['head','jaw'],b.p(16,18,30),.72,{'jaw':(-20,0,0),'head':(4,0,0)})
    b.g.cap(b.p(16,15,36),b.p(16,17,29),.42,.36,pal(['#6e4d31','#7d5a3a'],.2),flat=True)
@bd
def statue_raptor(b):
    """raptor cabre, patte levee, taille dans la pierre claire"""
    X,Y,Z=b.N;g=b.g;S=pal(['#8f9495','#9a9f9f','#a3a7a6'],.35,3);S2='#b9bcba';K='#666b6e' # 24 44 32
    b.b(0,0,0,X,3,Z,blocs(0,2,12,16,ST,SM,dec=0,j0=False)).b(1,3,1,X-1,8,Z-1,ST[3]).b(0,8,0,X,10,Z,ST[0]);b.b(6,4,0,18,7,1,CU).b(7,5,0,17,6,1,CU2)
    for x,z,w in((2,5,3),(19,24,4),(3,26,2)): b.b(x,9,z,x+w,10,z+2,'#6f8f4a')
    c=lambda p,q,r,r2,k=S,**a: g.cap(p,q,r,r2,k,**a)
    c((0,1.2,.16),(0,1.42,-.18),.215,.2);c((0,1.42,-.18),(0,1.55,-.28),.2,.14) # corps penche en avant
    c((0,1.52,-.26),(0,1.78,-.34),.145,.115);c((0,1.78,-.34),(0,1.96,-.32),.115,.11) # cou
    c((0,2.0,-.3),(0,1.99,-.45),.125,.11);g.box((0,1.965,-.6),(.075,.06,.17),S);g.box((0,2.0,-.56),(.075,.05,.1),S) # crane, museau
    g.box((0,1.85,-.42),(.075,.04,.1),S);g.box((0,1.8,-.57),(.055,.03,.12),S);g.box((0,1.885,-.5),(.045,.035,.14),K) # machoire ouverte
    for z in(-.52,-.62,-.73): [g.box((s*.06,1.885,z),(.02,.025,.02),'#dcdeda') for s in(-1,1)]
    for z in(-.57,-.67): [g.box((s*.045,1.845,z),(.02,.02,.02),'#dcdeda') for s in(-1,1)]
    for s in(-1,1): g.box((s*.11,2.02,-.42),(.025,.03,.05),'#2a2e30');g.box((s*.1,2.09,-.42),(.035,.022,.1),K);g.box((s*.05,2.02,-.76),(.025,.02,.02),K)
    for y,z in((2.14,-.2),(2.1,-.08),(1.98,-.06),(1.86,-.1)): c((0,y-.07,-.28),(0,y,z),.04,.03,S2) # plumes de nuque
    c((0,1.2,.2),(0,1.2,.42),.18,.125);c((0,1.2,.42),(0,1.26,.62),.125,.08);c((0,1.26,.62),(0,1.38,.77),.08,.045);[g.box((s*.05,1.36,.72),(.05,.025,.07),S2) for s in(-1,1)] # queue relevee
    for s,z in((1,.06),(-1,-.12)): # pattes : l'une en appui, l'autre qui avance
        c((s*.15,1.2,.12),(s*.2,.98,z-.12),.16,.105);c((s*.2,.98,z-.12),(s*.2,.76,z+.1),.09,.06);c((s*.2,.76,z+.1),(s*.2,.56,z),.055,.055)
        for dx in(-.08,0,.08): c((s*.2,.535,z),(s*.2+dx,.53,z-.2),.04,.03,S2);g.box((s*.2+dx,.525,z-.25),(.025,.025,.025),K)
        c((s*.13,.58,z-.03),(s*.11,.68,z-.13),.03,.02,K) # griffe faucille
    for s in(-1,1): # bras emplumes, griffes en avant
        c((s*.16,1.42,-.24),(s*.27,1.22,-.2),.075,.055);c((s*.27,1.22,-.2),(s*.24,1.27,-.46),.055,.045)
        for k in range(4): g.box((s*.29,1.17-.02*k,-.2-.06*k),(.025,.09-.012*k,.03),S2 if k%2 else K)
        for dy in(-.07,0,.07): c((s*.24,1.27,-.46),(s*.24+dy*.6,1.2+abs(dy)*.3,-.58),.025,.02,K)
    for k in range(6): t=k/5;g.box((0,1.6-.24*t,-.12+.44*t),(.025,.03,.04),K) # echine
YAW['statue_raptor']=118
YAW.update({n:155 for n in D if D[n]['snap']=='wall'});YAW.update({f'escalier_{m}':140 for m in('pierre','brique','fer')});YAW.update(trophee_trex=135,trophee_raptor=138,cheminee=155,bibliotheque=158,armoire=158,tableau=160,banniere=158)
