"""apprivoisement ; lu par data.py (exec) apres les creatures : objets, recettes, competences et gouts de chaque espece (voir docs/APPRIVOISEMENT.md)"""
# --- objets
tool('sifflet','Sifflet d\'os','whistle',1,1,.6,0,25);tool('bola','Bola','bola',1,2,.9,0,5);I['bola']['s']=20
it('somnifere','Somnifère',v=8);it('fleche_sommeil','Flèche soporifique','ammo',99,v=4,torp=30)
it('ration_viande','Ration de viande',v=16,ration=4);it('ration_verte','Ration verte',v=10,ration=4);it('ration_poisson','Ration de poisson',v=14,ration=4)
it('selle','Selle',s=5,v=90);it('selle_grande','Grande selle',s=5,v=320);it('selle_mer','Selle marine',s=5,v=220);it('selle_vol','Selle de vol',s=5,v=420)
bd('mangeoire','Mangeoire','ferme',[1.8,.8,.8],160,'free','','etabli',dict(planche=6,corde=1),container=8,mange=18)
# --- recettes
r('sifflet',1,'','',os=2,corde=1);r('bola',2,'','',corde=2,pierre=3)
r('ration_viande',2,'feu','',viande_crue=3,baies=1);r('ration_verte',2,'feu','',baies=4,fibre=3,champignon=1);r('ration_poisson',2,'feu','',poisson_cru=2,baies=1)
r('somnifere',2,'feu','d_sommeil',champignon=3,baies=4);r('fleche_sommeil',4,'etabli','d_sommeil',fleche=4,somnifere=1)
r('selle',1,'etabli','d_selle',cuir=14,corde=6,bois=6);r('selle_grande',1,'forge','d_grande',cuir=40,corde=12,lingot_fer=4)
r('selle_mer',1,'etabli','d_mer',cuir=20,ecaille=6,corde=8);r('selle_vol',1,'etabli','d_vol',cuir=24,plume=30,corde=10,ambre=1)
# --- competences
sk('d_confiance','dressage','Mise en confiance','+20 % de confiance par bouchée et par rang',[0,0],max=3,trust=.2)
sk('d_dompteur','dressage','Dompteur','Apprivoise des bêtes d\'un rang de danger de plus par rang',[1,0],lv=2,max=4,tame=1)
sk('d_sommeil','dressage','Endormeur','Débloque le somnifère et les flèches soporifiques',[2,0],lv=2)
sk('d_meute','dressage','Meute','+1 compagnon actif par rang',[0,1],['d_confiance'],lv=3,max=4,pack=1)
sk('d_selle','dressage','Sellier','Débloque la selle',[1,1],['d_dompteur'],lv=4)
sk('d_crocs','dressage','Crocs et griffes','+10 % de dégâts des compagnons par rang',[2,1],['d_sommeil'],lv=4,max=4,pet_dmg=.1)
sk('d_mer','dressage','Cavalier des mers','Débloque la selle marine',[0,2],['d_selle'],lv=8)
sk('d_grande','dressage','Grandes montures','Débloque la grande selle',[1,2],['d_selle'],lv=9,cost=2)
sk('d_cuir','dressage','Peau dure','+12 % de vie des compagnons par rang',[2,2],['d_crocs'],lv=7,max=4,pet_hp=.12)
sk('d_soin','dressage','Soigneur','Les compagnons guérissent deux fois plus vite',[0,3],['d_meute'],lv=10,cost=2,pet_regen=1)
sk('d_vol','dressage','Cavalier du ciel','Débloque la selle de vol',[1,3],['d_grande'],lv=14,cost=3)
sk('d_galop','dressage','Galop','+6 % de vitesse des montures par rang',[2,3],['d_cuir'],lv=10,max=3,ride=.06)
# --- gouts de chaque espece
_PREF=dict(tyrannosaure='ragout',velociraptor='oeuf',triceratops='citrouille',brachiosaure='melon',argentinosaure='melon',stegosaure='salade',spinosaure='poisson_cuit',baryonyx='poisson_cuit',mammouth='melon',loup='viande_cuite',smilodon='ragout',ours_cavernes='confiture',
    dodo='pain',gallimimus='mais',ankylosaure='pomme_terre',parasaurolophus='tomate',pteranodon='poisson_cuit',quetzalcoatlus='ragout',hatzegopteryx='ragout',mosasaure='ragout',megalodon='viande_cuite',colibri='confiture',morpho='confiture',monarque='fraise',machaon='melon',
    crabe='poisson_cuit',scarabee='citrouille',tortue='fraise',cameleon='fraise',grenouille='champignon',oviraptor='omelette',therizinosaure='tarte',deinocheirus='tarte',gigantoraptor='pain',megaloceros='pomme_terre',rhinoceros_laineux='pain',giganotosaure='chili',carcharodontosaure='chili')
_PC=['viande_cuite','oeuf','ragout','omelette','poisson_cuit','chili'];_PV=['carotte','citrouille','melon','fraise','mais','tomate','pomme_terre','salade','pain','tarte'];_PM=['poisson_cuit','viande_cuite','oeuf','omelette'];_PP=['pain','mais','fraise','farine']
_SANS_SELLE={'titanoboa','arthropleura','scorpion','cobra','araignee'}
for _i,_d in C.items():
    _k,_t,_h,_cat=_d['k'],int(_d['tier']),float(_d['h']),_d['cat'];_g=sum(map(ord,_i));_carni=_d.get('regime')=='carni' or 'croc' in _d['loot']
    if _k=='fish': _a=['baies','ble','farine','ration_poisson'];_p=_PP
    elif _k=='swim': _a=(['baies','salade','ration_verte'] if _d.get('regime')=='herbi' else ['poisson_cru','viande_crue','ration_poisson','ration_viande']);_p=_PV if _d.get('regime')=='herbi' else _PM
    elif _k=='bird': _a=(['fraise','baies','melon','ration_verte'] if _d.get('ras') else ['ble','baies','poisson_cru','ration_verte']);_p=_PP
    elif _k=='fly': _a=['poisson_cru','viande_crue','ration_poisson','ration_viande'];_p=_PM
    elif _carni: _a=['viande_crue','poisson_cru','ration_viande'];_p=_PC
    elif _cat=='mini': _a=['baies','champignon','carotte','ration_verte'];_p=_PV
    else: _a=['baies','ble','carotte','mais','ration_verte'];_p=_PV
    _x=_PREF.get(_i) or _p[_g%len(_p)]
    if _x in _a: _a=[y for y in _a if y!=_x]
    _d.update(aime=_a,prefere=_x,conf=[3,8,14,22,34,50][_t],torp=[12,30,60,110,180,280][_t])
    if _k in('biped','quad') and _i not in _SANS_SELLE and _h>=(1.2 if _k=='biped' else 1.): _d.update(monte='terre',selle='selle' if _h<2.2 else 'selle_grande')
    elif _k=='swim': _d.update(monte='mer',selle='selle_mer')
    elif _k=='fly' and _h>=3.2: _d.update(monte='air',selle='selle_vol')
    if 'monte' not in _d and _t<=1:
        _d['talent']={'poisson':['breath',.2],'oiseau':['stealth',-.1],'vol':['stealth',-.1],'elevage':['harvest',.1],'mini':['gather',.1]}.get(_cat,['loot',.1] if _carni else ['gather',.1])
