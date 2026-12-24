"""planche de controle : python3 decor_sheet.py sortie.png famille [ids]"""
import sys;from decor import *;from PIL import Image,ImageDraw
def sheet(path,L,w=None,s=300):
    w=w or min(6,len(L));S=Image.new('RGB',(w*s,-(-len(L)//w)*(s+14)),(120,150,170));d=ImageDraw.Draw(S)
    for i,(n,im) in enumerate(L): S.paste(im,(i%w*s,i//w*(s+14)),im);d.text((i%w*s+4,i//w*(s+14)+s),n,fill=(255,255,255))
    S.save(path)
def job(a):
    m,n=a;K=dict(ss=2)
    if m in('trees','lod'):
        import decor_trees as T;r=[]
        for k,(q,vs) in enumerate(T.make(n)):
            if m=='trees' and k: break
            r.append((f'{n} L{k} {len(q[0])}',view([q],300,-35,12,tint='#6f9a45',**K)))
        return r
    if m=='props': import decor_props as D;q,vs=D.make(n);return [(f'{n} {len(q[0])}',view([q],200,-140 if n in('crane','fleche') else -35,24,tint='#6f9a45',**K))]
    if m=='crops':
        import decor_crops as D;L=[]
        for s in range(4): q,_=D.make(n,s);L.append((f'{n}_{s} {len(q[0])}',view([q],200,-35,26,scale=130 if n not in('mais','fruit_ambre') else 95,**K)))
        return L
    if m=='build': import decor_build as D;p=D.make(n);Q=[x[3] for x in p];return [(f'{n} {sum(len(q[0]) for q in Q)}',view(Q,300,D.YAW.get(n,150),24,tint='#6f9a45',**K))]
    if m=='items': import decor_items as D;q,vs=D.make(n);return [(f'{n} {len(q[0])}',view([q],180,*D.VIEW(n),**K))]
if __name__=='__main__':
    from multiprocessing import Pool
    m=sys.argv[2];ids=sys.argv[3:]
    if not ids:
        if m in('trees','lod'): import decor_trees as D;ids=list(D.TREES)
        if m=='props': import decor_props as D;ids=list(D.P)
        if m=='crops': import decor_crops as D;ids=D.CROPS
        if m=='build': import decor_build as D;ids=list(D.B)
        if m=='items': import decor_items as D;ids=D.IDS
    with Pool(3) as p: R=sum(p.map(job,[(m,i) for i in ids],chunksize=1),[])
    print(*[n for n,_ in R],sep=' | ')
    s=R[0][1].width;sheet(sys.argv[1],R,{300:6,200:8,180:10}[s],s)
