"""Planche de controle : python3 apercu.py sortie.png [-t taille] cle...
cles : c/espece  a/arbre[:lod]  p/prop  r/culture:stade  b/construction  i/objet"""
import sys
import decor as d
from PIL import Image,ImageDraw
def jeu(a):
    k,n=a.split('/');n,_,l=n.partition(':');l=int(l or 0)
    if k=='c':
        import creatures as c,vox,export_creatures as X;P,vs=c.CREA[n];return [vox.peau_lisse(p,vs*X.FIN) for p in P],(-128,14,0)
    if k=='a': import decor_trees as T;return [T.make(n)[l][0]],(-40,12,0)
    if k=='p': import decor_props as P;return [P.make(n)[0]],(-40,18,0)
    if k=='r': import decor_crops as C;return [C.make(n,l)[0]],(-40,18,0)
    if k=='b': import decor_build as B;return [p[3] for p in B.make(n)],(B.YAW.get(n,150),24,0)
    import decor_items as I;return [I.make(n)[0]],I.VIEW(n)
if __name__=='__main__':
    A=sys.argv[2:];t=300
    if A[0]=='-t': t=int(A[1]);A=A[2:]
    w=min(6,len(A));S=Image.new('RGB',(w*t,-(-len(A)//w)*t),'#8fc7e8');D=ImageDraw.Draw(S)
    for k,a in enumerate(A):
        Q,v=jeu(a);S.paste(d.view(Q,t,*v,ss=2,outline=1.3,bg='#8fc7e8',tint='#7fae4c').convert('RGB'),(k%w*t,k//w*t));D.text((k%w*t+4,k//w*t+4),f'{a} {sum(len(q[0]) for q in Q)}',fill='#102030')
    S.save(sys.argv[1])
