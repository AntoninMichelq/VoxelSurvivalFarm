"""exporte tous les modeles du decor et les icones : python3 export_decor.py [arbres props cultures build items icones blend verif]"""
import os
RACINE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import os,sys,glob
from multiprocessing import Pool
from decor import *
import decor_trees as T,decor_props as P,decor_crops as C,decor_build as B,decor_items as I
R=RACINE+'/godot/'
def out(rel,parts): p=f'{R}models/{rel}.glb';os.makedirs(os.path.dirname(p),exist_ok=True);glb(p,parts);return rel,sum(len(x[3][0]) for x in parts)
def one(rel,q): return out(rel,[(rel.split('/')[1],(0,0,0),None,q)])
def lisere(im,r=1.6,c=(255,244,222),a=.9):
    """filet clair autour du trait noir : l'icone se detache des cases sombres"""
    from PIL import Image
    from scipy.ndimage import binary_dilation
    n=im.width;k=round(r*6);y,x=np.ogrid[-k:k+1,-k:k+1];d=binary_dilation(np.array(im.getchannel('A').resize((n*6,n*6),Image.LANCZOS))>127,x*x+y*y<=k*k)
    b=Image.new('RGBA',im.size,c+(0,));b.putalpha(Image.fromarray((d*255*a).astype(np.uint8)).resize(im.size,Image.BOX));b.alpha_composite(im);return b
def job(a):
    k,n=a
    if k=='arbres': return [one(f'trees/{n}_lod{i}',q) for i,(q,_) in enumerate(T.make(n))]
    if k=='props': return [one(f'props/{n}',P.make(n)[0])]+([] if n.startswith('nuage') or n=='fleche' else [one(f'props/{n}_loin',P.make(n,True)[0])])
    if k=='cultures': return [one(f'crops/{n}_{s}',C.make(n,s)[0]) for s in range(4)]
    if k=='build': return [out(f'build/{n}',B.make(n))]
    if k=='items': return [one(f'items/{n}',I.make(n)[0])]
    if k=='icones':
        os.makedirs(R+'icons',exist_ok=True)
        if n in B.B: B.ICO[0]=True;Q=[p[3] for p in B.make(n)];B.ICO[0]=False;v=(B.YAW.get(n,150),24,0)
        else: I.ICO[0]=True;Q=[I.make(n)[0]];I.ICO[0]=False;v=I.VIEW(n)
        lisere(view(Q,96,*v,ss=6,outline=1.5,fit=.88,tint='#7fae4c')).save(f'{R}icons/{n}.png');return [(f'icons/{n}',0)]
def blend():
    """un .blend par famille, objets ranges en grille"""
    import bpy;bpy.context.preferences.filepaths.save_version=0
    os.makedirs(RACINE+'/blend/decor',exist_ok=True)
    for fam in('trees','props','crops','build','items'):
        bpy.ops.wm.read_factory_settings(use_empty=True);x=y=0;h=0
        for f in sorted(glob.glob(f'{R}models/{fam}/*.glb')):
            old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=f);new=[o for o in bpy.data.objects if o not in old];r=[o for o in new if not o.parent][0]
            w=max(r.dimensions.x,r.dimensions.y,.2)*1.25
            r.location.x+=x+w/2;r.location.y+=y;x+=w;h=max(h,w)
            if x>dict(trees=120,props=60,crops=12,build=30,items=5)[fam]: x=0;y-=h;h=0
        m=bpy.data.materials.new('voxel');m.use_nodes=True;nt=m.node_tree;a=nt.nodes.new('ShaderNodeVertexColor');b=[k for k in nt.nodes if k.type=='BSDF_PRINCIPLED'][0];nt.links.new(a.outputs[0],b.inputs['Base Color'])
        for me in bpy.data.meshes: me.materials.clear();me.materials.append(m)
        for i in list(bpy.data.materials):
            if i!=m: bpy.data.materials.remove(i)
        bpy.ops.wm.save_as_mainfile(filepath=RACINE+f'/blend/decor/{fam}.blend',compress=True)
def verif():
    import re
    J=lambda n:json.load(open(f'{R}data/{n}.json'));it=J('items');A=open(RACINE+'/docs/ARCHITECTURE.md').read();ar=re.search(r'- Arbres : (.*)',A)[1].split();pr=re.search(r'- Props : (.*)',A)[1].split()
    need=[f'models/trees/{a}_lod{k}.glb' for a in ar for k in range(4)]+[f'models/props/{p}.glb' for p in pr]+[f'models/crops/{c}_{s}.glb' for c in J('crops') for s in range(4)]+[f'models/build/{b}.glb' for b in J('builds')]+[f'models/items/{i}.glb' for i in it if it[i]['k']!='build']+[f'icons/{i}.png' for i in it]
    m=[n for n in need if not os.path.exists(R+n)];print(len(need),'fichiers attendus, manquants :',m or 'aucun');return m
if __name__=='__main__':
    F=dict(arbres=list(T.TREES),props=list(P.P),cultures=C.CROPS,build=[*B.B,*B.FONDS],items=I.IDS,icones=list(I.I)+I.OUTILS);A=sys.argv[1:] or [*F,'blend','verif']
    with Pool(3) as p: L=sum(p.map(job,[(k,n) for k in F if k in A for n in F[k]],chunksize=2),[])
    lim=lambda r:14000 if r.endswith('lod0') else 4000 if r.endswith('lod1') else 900 if r.endswith('lod2') else 8000 if 'build/' in r else 1e9
    print(len(L),'exports ; hors budget :',[x for x in L if x[1]>lim(x[0])] or 'aucun')
    if 'blend' in A: blend()
    if 'verif' in A: sys.exit(bool(verif()))
