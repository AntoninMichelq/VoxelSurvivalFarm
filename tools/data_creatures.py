"""creatures ; lu par data.py (exec) : ecrit C. Lancable seul : verifie et resume la faune.
Les especes viennent d'ici et de data_creatures_{bipedes,quadrupedes,petitefaune}.py (memes appels cr(...), ou un dictionnaire C) ;
seules celles dont le modele GLB existe sont gardees. PLUS complete chaque espece : cri, moeurs, territoire et aptitudes.

Champs lus par le jeu (scripts/creatures) :
  k biped|quad|fly|swim|bird|fish ; hp dmg spd see xp herd clim h rng cd loot tier ; f=1 nom feminin
  cat    categorie de peuplement : dino mer vol oiseau poisson mini elevage (deduite de k, passive => mini)
  cri    [son, hauteur, volume] ; coup, coup2 : animation du coup (bite claw headbutt stomp tail)
  fam    familles de biomes preferees ; poids frequence ; commun toujours presente si le climat convient
  heure  jour|nuit ; alt [min,max] altitude ; prof [min,max] profondeur d'eau ; rive bord de l'eau
  regime carni (chasse les autres betes) | herbi (proie des grands carnivores, attaque quand meme le joueur)
  aptitudes : leap charge spit tailhit stomp roar swim passive ; embuscade herbe|eau ; perche saute d'un arbre ; meute encercle ;
  troupeau charge en ligne ; grippe saisit et secoue ; saigne ; venin ; gele ; souffle givre|braise ; renfort appelle les siens ;
  projette envoie en l'air ; effroi rugissement qui ralentit ; decharge electricite ; derive meduse ; ras vole bas ; plane ; mer ; vibre ; echasse
  corps  animation des corps hors norme (rig.gd) : serpent reptile crabe insecte scorpion mille meduse recule raie dresse anguille papillon libellule"""
import os as _os
C={}
def cr(id,n,k,hp,dmg,spd,see,xp,herd,clim,h,rng,cd=1.4,loot=None,**a): C[id]=dict(n=n,k=k,hp=hp,dmg=dmg,spd=spd,see=see,xp=xp,herd=herd,clim=clim,h=h,rng=rng,cd=cd,loot=loot or {},**a)
L=lambda s,**x:{'viande_crue':[s,s+2],'cuir':[max(1,s//2),s],'os':[max(1,s//2),s],**x}
cr('compsognathe','Compsognathe','biped',18,4,7.5,22,8,[3,6],['tout'],.45,1.1,.8,{'viande_crue':[1,1],'os':[0,1]},tier=0)
cr('velociraptor','Vélociraptor','biped',55,12,9.2,38,28,[2,4],['tempere','chaud','sec'],1.05,1.9,1.0,L(2,plume=[1,4],griffe=[0,1]),tier=1,leap=True)
cr('dilophosaure','Dilophosaure','biped',70,11,7.6,36,34,[1,3],['chaud','humide'],1.5,2.2,1.3,L(3,croc=[0,1]),tier=1,spit=True)
cr('pachycephalosaure','Pachycéphalosaure','biped',95,16,8.6,34,36,[1,3],['tempere','froid'],1.5,2.1,1.8,L(3),tier=1,charge=True)
cr('utahraptor','Utahraptor','biped',130,20,9.8,42,65,[2,3],['tempere','froid','sec'],1.6,2.5,1.1,L(4,plume=[2,5],griffe=[1,2]),tier=2,leap=True)
cr('parasaurolophus','Parasaurolophus','quad',160,16,8.2,36,45,[2,4],['tempere','humide'],2.2,2.8,1.7,L(6),tier=2)
cr('carnotaure','Carnotaure','biped',240,30,10.6,46,110,[1,1],['sec','chaud'],2.3,3.2,1.5,L(7,croc=[1,3],ecaille=[1,3]),tier=3,charge=True)
cr('allosaure','Allosaure','biped',280,32,8.8,46,120,[1,2],['tempere','sec'],2.4,3.4,1.5,L(8,croc=[1,3],ecaille=[1,3]),tier=3)
cr('baryonyx','Baryonyx','biped',230,28,8.4,42,105,[1,2],['froid','humide'],2.1,3.2,1.4,L(6,croc=[1,2],griffe=[1,3],ecaille=[1,2]),tier=3,swim=True)
cr('stegosaure','Stégosaure','quad',340,34,6.4,32,115,[1,3],['tempere','chaud'],2.7,3.8,2.0,L(10,ecaille=[1,3]),tier=3,tailhit=True)
cr('ankylosaure','Ankylosaure','quad',420,38,5.6,28,125,[1,2],['sec','froid'],1.7,3.4,2.2,L(8,ecaille=[2,5]),tier=3,tailhit=True)
cr('triceratops','Tricératops','quad',400,40,8.0,34,135,[1,3],['tempere','sec'],2.6,3.8,2.0,L(11,ecaille=[1,3]),tier=3,charge=True)
cr('therizinosaure','Thérizinosaure','biped',450,46,7.4,36,180,[1,1],['humide','froid'],2.6,4.2,1.3,L(9,griffe=[3,6],plume=[4,8]),tier=4)
cr('spinosaure','Spinosaure','biped',620,48,8.2,48,260,[1,1],['humide','chaud'],2.8,4.6,1.6,L(12,croc=[2,5],ecaille=[3,6]),tier=4,swim=True)
cr('brachiosaure','Brachiosaure','quad',1100,60,5.2,30,300,[1,2],['tempere','humide'],5.2,6.0,3.0,L(20,ecaille=[3,6]),tier=4,stomp=True)
cr('tyrannosaure','Tyrannosaure','biped',900,65,9.4,60,400,[1,1],['tout'],3.1,5.0,1.8,L(16,croc=[4,8],ecaille=[4,8],ambre=[0,1]),tier=5,roar=True)
cr('giganotosaure','Giganotosaure','biped',1300,80,9.0,62,600,[1,1],['volcan','sec','froid'],3.4,5.4,1.8,L(18,croc=[5,9],ecaille=[6,10],ambre=[1,2]),tier=5,roar=True)
cr('pteranodon','Ptéranodon','fly',80,15,12,55,50,[1,3],['tout'],5.5,2.4,2.5,{'viande_crue':[1,3],'cuir':[1,2],'os':[1,2]},tier=2)
cr('quetzalcoatlus','Quetzalcoatlus','fly',260,34,13,70,150,[1,1],['tout'],9,3.6,3.0,{'viande_crue':[4,7],'cuir':[3,5],'os':[2,5],'plume':[4,8]},tier=4)
cr('requin','Requin','swim',160,26,9,36,70,[1,2],['mer'],3.2,2.2,1.6,{'viande_crue':[4,6],'croc':[1,3],'cuir':[1,2]},tier=2)
cr('plesiosaure','Plésiosaure','swim',380,36,8.5,42,150,[1,1],['mer'],7,3.6,1.8,{'viande_crue':[6,10],'croc':[1,3],'ecaille':[2,4]},tier=3)
cr('mosasaure','Mosasaure','swim',950,70,10,55,420,[1,1],['mer'],10,5.0,2.2,{'viande_crue':[12,18],'croc':[4,8],'ecaille':[5,9],'ambre':[0,1]},tier=5)
for i,n,cl in [('mouette','Mouette',['mer']),('perroquet','Perroquet',['chaud','humide']),('corbeau','Corbeau',['tempere','froid','volcan']),('flamant','Flamant',['humide']),('toucan','Toucan',['chaud']),('aigle','Aigle',['sec','tempere','froid']),('colibri','Colibri',['chaud','tempere']),('chouette','Chouette',['froid','tempere'])]: cr(i,n,'bird',6,0,7,14,3,[2,7] if i not in('aigle','chouette') else [1,2],cl,1,0,1,{'plume':[1,3],'viande_crue':[0,1]},tier=0,night=i=='chouette')
for i,n,cl,w in [('saumon','Saumon',['froid','tempere'],1),('truite','Truite',['tempere'],1),('clown','Poisson-clown',['chaud'],1),('chirurgien','Poisson-chirurgien',['chaud'],1),('thon','Thon',['tout'],3),('espadon','Espadon',['tout'],4),('piranha','Piranha',['humide'],1),('lanterne','Poisson-lanterne',['tout'],2),('papillon','Poisson-papillon',['chaud'],1),('poisson_ange','Poisson-ange',['chaud','humide'],1)]: cr(i,n,'fish',5,5 if i=='piranha' else 0,3.2,7,4,[4,12] if w==1 else [1,3],cl,.5,1,1,{'poisson_cru':[w,w]},tier=0,deep=i=='lanterne')
cr('dodo','Dodo','biped',20,0,4.5,9,5,[2,4],['tempere','chaud','humide'],.8,0,1,{'viande_crue':[1,2],'plume':[1,3]},tier=0,passive=True)
for _f in('bipedes','quadrupedes','petitefaune'): # especes des autres fichiers
    _p=RACINE+'/tools/data_creatures_%s.py'%_f
    if not _os.path.exists(_p): continue
    _n=dict(cr=cr,L=L,C=C,__name__='donnees');
    try: exec(compile(open(_p).read(),_p,'exec'),_n)
    except Exception as _e: print('! data_creatures_%s.py illisible : %r'%(_f,_e));continue
    for _v in(_n.get('C'),_n.get('CR'),_n.get('CREATURES'),_n.get('D')):
        if isinstance(_v,dict) and _v is not C:
            for _i,_d in _v.items():
                if isinstance(_d,dict) and 'k' in _d: C.setdefault(_i,_d)
# ------------------------------------------------------------------ ce que chaque espece a de particulier
E_='embuscade';H_=dict(regime='herbi');K_=dict(regime='carni')
PLUS={
# --- bipedes
'compsognathe':dict(cri=['cri_petit',1.15,-4],commun=1,**K_),
'velociraptor':dict(cri=['cri_raptor',1.05,0],commun=1,meute=1,coup2='claw',**K_),
'utahraptor':dict(cri=['cri_raptor',.8,2],meute=1,saigne=1,coup2='claw',**K_),
'dilophosaure':dict(cri=['cri_raptor',.68,0],venin=1,fam=['jungle','marais','bambou','champignons'],**K_),
'pachycephalosaure':dict(cri=['cri_quad',1.25,0],coup='headbutt',projette=1,troupeau=1,**H_),
'parasaurolophus':dict(cri=['cri_quad',1.1,2],coup='headbutt',renfort=1,fam=['marais','prairie','cerisiers'],**H_),
'carnotaure':dict(cri=['cri_grand',1.12,3],projette=1,fam=['savane','desert','badlands'],**K_),
'allosaure':dict(cri=['cri_grand',1.,3],saigne=1,renfort=1,**K_),
'baryonyx':dict(cri=['cri_grand',1.22,2],embuscade='eau',grippe=1,coup2='claw',fam=['marais','taiga','bambou'],**K_),
'therizinosaure':dict(cri=['cri_grand',.82,4],coup='claw',saigne=1,fam=['bambou','sequoias','taiga','champignons']),
'spinosaure':dict(cri=['cri_trex',1.18,4],embuscade='eau',grippe=1,coup2='claw',fam=['marais','oasis','jungle'],**K_),
'tyrannosaure':dict(cri=['cri_trex',1.,7],commun=1,grippe=1,effroi=1,**K_),
'giganotosaure':dict(cri=['cri_trex',.82,8],effroi=1,saigne=1,souffle='braise',fam=['volcan','ossuaire','badlands'],**K_),
'ceratosaure':dict(cri=['cri_grand',1.18,3],souffle='braise',clim_=['volcan'],fam=['volcan','badlands','savane'],**K_),
'megalosaure':dict(cri=['cri_grand',1.08,3],embuscade='herbe',saigne=1,fam=['foret','sequoias','automne'],**K_),
'cryolophosaure':dict(cri=['cri_grand',1.3,2],souffle='givre',clim_=['froid'],fam=['glacier','toundra','taiga'],**K_),
'carcharodontosaure':dict(cri=['cri_trex',.95,6],roar=1,effroi=1,saigne=1,fam=['desert','oasis','savane'],**K_),
'tarbosaure':dict(cri=['cri_trex',1.08,6],roar=1,effroi=1,grippe=1,fam=['badlands','lande','ossuaire'],**K_),
'albertosaure':dict(cri=['cri_grand',.86,4],renfort=1,meute=1,grippe=1,fam=['lande','foret','taiga'],**K_),
'gorgosaure':dict(cri=['cri_grand',.92,4],saigne=1,embuscade='herbe',fam=['automne','prairie','sequoias'],**K_),
'majungasaure':dict(cri=['cri_grand',1.2,2],charge=1,projette=1,fam=['savane','badlands'],**K_),
'suchomimus':dict(cri=['cri_grand',1.05,3],swim=1,embuscade='eau',grippe=1,coup2='claw',fam=['oasis','marais'],**K_),
'irritator':dict(cri=['cri_grand',1.4,1],swim=1,embuscade='eau',saigne=1,fam=['jungle','marais','lagon'],**K_),
'deinonychus':dict(cri=['cri_raptor',.94,1],leap=1,meute=1,saigne=1,coup2='claw',**K_),
'troodon':dict(cri=['cri_raptor',1.35,-2],heure='nuit',meute=1,renfort=1,fam=['foret','taiga','lande'],**K_),
'oviraptor':dict(cri=['cri_raptor',1.45,-2],leap=1,fam=['desert','badlands','bambou']),
'gigantoraptor':dict(cri=['cri_raptor',.55,4],projette=1,coup2='claw',fam=['desert','bambou','badlands']),
'gallimimus':dict(cri=['cri_raptor',1.2,-1],troupeau=1,charge=1,renfort=1,fam=['savane','prairie'],**H_),
'struthiomimus':dict(cri=['cri_raptor',1.12,-1],troupeau=1,charge=1,fam=['lande','prairie','automne'],**H_),
'coelophysis':dict(cri=['cri_petit',.9,-2],meute=1,saigne=1,fam=['badlands','desert','ossuaire'],**K_),
'microraptor':dict(cri=['cri_petit',1.3,-3],perche=1,leap=1,fam=['foret','bambou','jungle','cerisiers'],**K_),
'archaeopteryx':dict(cri=['cri_petit',1.45,-4],perche=1,leap=1,fam=['oasis','lagon','cerisiers'],**K_),
'yutyrannus':dict(cri=['cri_trex',1.12,5],roar=1,effroi=1,souffle='givre',clim_=['froid'],fam=['glacier','toundra','taiga'],**K_),
'monolophosaure':dict(cri=['cri_grand',1.25,2],souffle='braise',renfort=1,clim_=['volcan'],fam=['volcan','salines','badlands'],**K_),
'concavenator':dict(cri=['cri_grand',1.1,3],embuscade='herbe',saigne=1,fam=['savane','lande','oasis'],**K_),
'masiakasaure':dict(cri=['cri_petit',.8,-1],leap=1,saigne=1,meute=1,fam=['jungle','salines','savane'],**K_),
'deinocheirus':dict(cri=['cri_quad',.68,5],coup='claw',projette=1,swim=1,fam=['marais','champignons']),
'stygimoloch':dict(cri=['cri_quad',1.35,0],coup='headbutt',charge=1,projette=1,troupeau=1,fam=['lande','taiga','cristal'],**H_),
'dracorex':dict(cri=['cri_quad',1.45,0],coup='headbutt',charge=1,projette=1,fam=['cristal','ossuaire','champignons'],clim_=['cristal'],**H_),
'acrocanthosaure':dict(cri=['cri_trex',1.05,6],roar=1,effroi=1,grippe=1,fam=['foret','sequoias','jungle'],**K_),
'guanlong':dict(cri=['cri_raptor',1.02,0],embuscade='herbe',leap=1,fam=['bambou','cerisiers','automne'],**K_),
'mononykus':dict(cri=['cri_petit',1.25,-3],coup2='claw',heure='nuit',fam=['desert','salines','oasis']),
'dryosaure':dict(cri=['cri_petit',.75,-3],troupeau=1,renfort=1,fam=['foret','sequoias','prairie'],**H_),
'austroraptor':dict(cri=['cri_raptor',.72,2],leap=1,rive=1,saigne=1,fam=['toundra','lagon','marais'],**K_),
'sinosauropteryx':dict(cri=['cri_petit',1.4,-4],perche=1,leap=1,venin=1,fam=['foret','automne','cerisiers'],**K_),
'iguanodon':dict(cri=['cri_quad',.95,3],coup='claw',troupeau=1,charge=1,fam=['foret','prairie','sequoias'],**H_),
'corythosaure':dict(cri=['cri_quad',1.15,3],coup='headbutt',renfort=1,troupeau=1,fam=['cerisiers','prairie','automne'],**H_),
'lambeosaure':dict(cri=['cri_quad',1.05,3],coup='headbutt',renfort=1,tailhit=1,fam=['marais','automne'],**H_),
'edmontosaure':dict(cri=['cri_quad',.88,3],coup='stomp',troupeau=1,charge=1,projette=1,fam=['taiga','toundra','lande'],**H_),
'ouranosaure':dict(cri=['cri_quad',1.02,3],coup='claw',tailhit=1,fam=['savane','oasis','desert'],**H_),
'tsintaosaure':dict(cri=['cri_quad',1.2,3],coup='headbutt',charge=1,renfort=1,fam=['bambou','cerisiers'],**H_),
'olorotitan':dict(cri=['cri_quad',.92,4],coup='headbutt',renfort=1,tailhit=1,fam=['lagon','marais','oasis'],**H_),
# --- quadrupedes
'stegosaure':dict(cri=['cri_quad',.85,3],coup='headbutt',saigne=1,**H_),
'ankylosaure':dict(cri=['cri_quad',.95,2],coup='headbutt',projette=1,**H_),
'triceratops':dict(cri=['cri_quad',.78,4],coup='headbutt',troupeau=1,projette=1,**H_),
'brachiosaure':dict(cri=['cri_quad',.5,6],coup='stomp',**H_),
'styracosaure':dict(cri=['cri_quad',.9,3],coup='headbutt',charge=1,saigne=1,fam=['badlands','savane','automne'],**H_),
'centrosaure':dict(cri=['cri_quad',.98,3],coup='headbutt',charge=1,troupeau=1,fam=['prairie','lande'],**H_),
'pachyrhinosaure':dict(cri=['cri_quad',.84,3],coup='headbutt',charge=1,projette=1,souffle='givre',clim_=['froid'],fam=['toundra','glacier','taiga'],**H_),
'kosmoceratops':dict(cri=['cri_quad',1.02,3],coup='headbutt',charge=1,renfort=1,fam=['cristal','jungle','cerisiers'],clim_=['cristal'],**H_),
'torosaure':dict(cri=['cri_quad',.72,4],coup='headbutt',charge=1,troupeau=1,projette=1,fam=['savane','prairie'],**H_),
'einiosaure':dict(cri=['cri_quad',1.05,2],coup='headbutt',charge=1,projette=1,fam=['lande','toundra','sequoias'],**H_),
'protoceratops':dict(cri=['cri_quad',1.5,-2],coup='bite',grippe=1,fam=['desert','badlands','salines'],**H_),
'kentrosaure':dict(cri=['cri_quad',1.08,2],coup='headbutt',tailhit=1,saigne=1,charge=1,fam=['savane','jungle'],**H_),
'tuojiangosaure':dict(cri=['cri_quad',.94,2],coup='headbutt',tailhit=1,saigne=1,fam=['bambou','cerisiers'],**H_),
'huayangosaure':dict(cri=['cri_quad',1.2,1],coup='headbutt',tailhit=1,saigne=1,fam=['foret','bambou'],**H_),
'euoplocephale':dict(cri=['cri_quad',.9,2],coup='headbutt',tailhit=1,projette=1,fam=['badlands','automne','lande'],**H_),
'gastonia':dict(cri=['cri_quad',1.05,2],coup='headbutt',tailhit=1,saigne=1,fam=['ossuaire','badlands','salines'],**H_),
'sauropelta':dict(cri=['cri_quad',1.,2],coup='headbutt',charge=1,saigne=1,fam=['sequoias','taiga','foret'],**H_),
'diplodocus':dict(cri=['cri_quad',.52,5],coup='stomp',tailhit=1,fam=['prairie','savane','sequoias'],**H_),
'apatosaure':dict(cri=['cri_quad',.48,6],coup='stomp',stomp=1,tailhit=1,fam=['foret','marais'],**H_),
'argentinosaure':dict(cri=['cri_quad',.38,8],coup='stomp',stomp=1,effroi=1,fam=['savane','ossuaire','prairie'],**H_),
'amargasaure':dict(cri=['cri_quad',.66,4],coup='tail',tailhit=1,souffle='braise',clim_=['volcan'],fam=['volcan','salines','desert'],**H_),
'camarasaure':dict(cri=['cri_quad',.58,5],coup='stomp',stomp=1,renfort=1,fam=['sequoias','jungle','automne'],**H_),
'plateosaure':dict(cri=['cri_quad',.9,3],coup='claw',troupeau=1,charge=1,fam=['lande','foret','desert'],**H_),
'dimetrodon':dict(corps='reptile',cri=['cri_siffle',.8,2],embuscade='herbe',saigne=1,grippe=1,fam=['badlands','oasis','desert'],**K_),
'edaphosaure':dict(corps='reptile',cri=['cri_siffle',.95,0],tailhit=1,fam=['marais','champignons','jungle'],**H_),
'scutosaure':dict(cri=['cri_quad',.8,2],coup='headbutt',charge=1,projette=1,fam=['salines','badlands','ossuaire'],**H_),
'lystrosaure':dict(cri=['cri_fauve',1.6,-3],coup='bite',grippe=1,fam=['toundra','ossuaire','lande'],**H_),
'moschops':dict(cri=['cri_fauve',.75,2],coup='headbutt',charge=1,projette=1,troupeau=1,fam=['lande','toundra','badlands'],**H_),
'sarcosuchus':dict(corps='reptile',cri=['cri_siffle',.62,5],swim=1,embuscade='eau',grippe=1,coup2='tail',rive=1,fam=['marais','oasis','jungle'],**K_),
'deinosuchus':dict(corps='reptile',cri=['cri_siffle',.5,6],swim=1,embuscade='eau',grippe=1,saigne=1,rive=1,fam=['marais','lagon','kelp'],**K_),
'postosuchus':dict(cri=['cri_siffle',.85,3],embuscade='herbe',grippe=1,fam=['desert','badlands','savane'],**K_),
'megalania':dict(corps='reptile',cri=['cri_siffle',.75,3],embuscade='herbe',venin=1,saigne=1,fam=['savane','desert','jungle'],**K_),
# --- airs
'pteranodon':dict(cri=['cri_vol',1.1,2],fam=['lagon','large','lande','salines','badlands']),
'quetzalcoatlus':dict(cri=['cri_vol',.7,5],projette=1,coup='bite'),
'dimorphodon':dict(cri=['cri_vol',1.45,-1],ras=1,saigne=1,fam=['lande','lagon','foret']),
'rhamphorhynchus':dict(cri=['cri_vol',1.6,-2],ras=1,fam=['lagon','kelp','marais']),
'tapejara':dict(cri=['cri_vol',1.3,0],venin=1,fam=['jungle','lagon','cerisiers']),
'dsungariptere':dict(cri=['cri_vol',1.,2],saigne=1,fam=['salines','desert','badlands']),
'nyctosaure':dict(cri=['cri_vol',1.2,1],heure='nuit',fam=['large','mer_froide','lande']),
'hatzegopteryx':dict(cri=['cri_vol',.58,6],projette=1,effroi=1,alt=[2,400],fam=['ossuaire','volcan','taiga','glacier']),
'meganeura':dict(corps='libellule',f=1,cri=['cri_insecte',.8,-2],ras=1,venin=1,fam=['marais','jungle','champignons']),
# --- mers
'requin':dict(cri=['cri_mer',1.5,-8],saigne=1,prof=[4.5]),
'plesiosaure':dict(cri=['cri_mer',1.1,1],grippe=1,prof=[4.5]),
'mosasaure':dict(cri=['cri_mer',.75,5],grippe=1,saigne=1,prof=[9]),
'liopleurodon':dict(cri=['cri_mer',.82,4],grippe=1,embuscade='eau',prof=[8]),
'kronosaure':dict(cri=['cri_mer',.78,4],grippe=1,saigne=1,prof=[8]),
'elasmosaure':dict(cri=['cri_mer',1.05,2],grippe=1,prof=[6]),
'tylosaure':dict(cri=['cri_mer',.88,3],saigne=1,prof=[6]),
'ichthyosaure':dict(cri=['cri_mer',1.6,-3],prof=[4.5]),
'basilosaure':dict(cri=['cri_mer',.7,5],grippe=1,prof=[9]),
'megalodon':dict(cri=['cri_mer',.65,4],saigne=1,grippe=1,prof=[9]),
'requin_marteau':dict(cri=['cri_mer',1.4,-6],saigne=1,prof=[4]),
'helicoprion':dict(cri=['cri_mer',1.3,-4],saigne=1,prof=[5]),
'dunkleosteus':dict(cri=['cri_mer',.95,3],grippe=1,embuscade='eau',prof=[6]),
'archelon':dict(cri=['cri_mer',1.25,-4],prof=[4]),
'anguille':dict(corps='anguille',decharge=1,cri=['cri_mer',1.9,-12],heure='nuit'),
'murene':dict(corps='anguille',cri=['cri_siffle',1.5,-10],embuscade='eau',saigne=1),
'raie_manta':dict(corps='raie',f=1,cri=['cri_mer',1.7,-10]),'raie_pastenague':dict(corps='raie',f=1,venin=1,cri=['cri_mer',2.,-14]),
'meduse':dict(derive=1,venin=1,f=1,dmg=3,corps='meduse'),'meduse_lune':dict(derive=1,f=1,heure='nuit',corps='meduse'),'cyanee':dict(derive=1,venin=1,decharge=1,f=1,dmg=9,prof=[4],corps='meduse'),'hippocampe':dict(corps='dresse'),
'calmar':dict(corps='recule',cri=['cri_mer',1.8,-12],prof=[6]),'anomalocaris':dict(cri=['cri_insecte',.7,-4],grippe=1,prof=[3]),'ammonite':dict(f=1,corps='recule'),
'lanterne':dict(prof=[9]),'thon':dict(prof=[4.5]),'espadon':dict(prof=[4.5]),'poisson_lune':dict(prof=[4]),'regalec':dict(corps='anguille',prof=[8]),'coelacanthe':dict(prof=[7]),
'poisson_lion':dict(venin=1),'carpe':dict(f=1),
# --- oiseaux
'mouette':dict(cri=['oiseau_1',1.,-3],mer=1,f=1),'perroquet':dict(cri=['oiseau_2',1.,-3]),'corbeau':dict(cri=['oiseau_3',1.,-3]),'chouette':dict(cri=['oiseau_4',1.,-3],f=1,heure='nuit'),
'toucan':dict(cri=['oiseau_2',.75,-3]),'aigle':dict(cri=['oiseau_1',1.3,-2],plane=1),'flamant':dict(cri=['oiseau_3',.7,-3],echasse=1),'colibri':dict(cri=['oiseau_2',1.7,-6],vibre=1,fam=['cerisiers','jungle','oasis','prairie']),
'heron':dict(cri=['oiseau_3',.8,-4]),'pelican':dict(cri=['oiseau_3',.62,-3],mer=1),'martin_pecheur':dict(cri=['oiseau_2',1.4,-4]),'macareux':dict(cri=['oiseau_3',.9,-5],mer=1),
'vautour':dict(cri=['oiseau_1',.7,-3],plane=1,fam=['desert','ossuaire','badlands','savane']),'cardinal':dict(cri=['oiseau_2',1.25,-5]),'canard':dict(cri=['dodo',1.5,-6],mer=1),'hirondelle':dict(cri=['oiseau_2',1.6,-7],f=1),
'paon':dict(cri=['oiseau_1',.75,-1]),
'morpho':dict(cri=[],ras=1,corps='papillon'),'monarque':dict(cri=[],ras=1,corps='papillon'),'machaon':dict(cri=[],ras=1,corps='papillon'),
# --- petite faune et betes a pattes multiples
'titanoboa':dict(cri=['cri_siffle',.62,4],embuscade='eau',corps='serpent',**K_),'cobra':dict(cri=['cri_siffle',1.15,0],embuscade='herbe',corps='serpent',**K_),'serpent_corail':dict(cri=['cri_siffle',1.7,-5],embuscade='herbe',corps='serpent'),
'araignee':dict(cri=['cri_insecte',.95,-1],perche=1,corps='insecte',**K_),'scorpion':dict(cri=['cri_insecte',.68,1],grippe=1,corps='scorpion',fam=['desert','badlands','salines','volcan'],**K_),
'arthropleura':dict(cri=['cri_insecte',.8,0],embuscade='herbe',grippe=1,corps='mille'),'scarabee':dict(cri=['cri_insecte',1.3,-9],corps='insecte'),'crabe':dict(cri=['cri_insecte',1.55,-8],corps='crabe'),
'lezard':dict(cri=['cri_siffle',1.9,-13],corps='reptile'),'salamandre':dict(cri=['cri_siffle',2.,-15],corps='reptile',f=1),'axolotl':dict(corps='reptile'),'grenouille':dict(cri=['cri_siffle',1.35,-9],f=1,rive=1),
'cameleon':dict(cri=['cri_siffle',1.7,-14]),'tortue':dict(cri=['cri_siffle',.9,-11],f=1),
'loup':dict(renfort=1),'ours_cavernes':dict(effroi=1),
'dodo':dict(cri=['dodo',1.,-2],cat='elevage',**H_)}
_FEM=('araignee','vipere','anguille','murene','tortue','grenouille','meduse','raie','fourmi','blatte','mante','libellule','abeille','guepe','hyene','salamandre','chauve','sauterelle','limace','coccinelle','carpe','cyanee','hirondelle','mygale','scolopendre','luciole','loutre','otarie','ammonite')
_FLAGS=('leap','charge','spit','tailhit','stomp','roar','swim','passive','perche','meute','troupeau','grippe','saigne','venin','gele','renfort','projette','effroi','decharge','derive','ras','plane','mer','vibre','echasse','rive','commun','f')
_MOTS=[ # especes non prevues : reconnues a leur nom
(('serpent','cobra','vipere','boa','anaconda','titanoboa','python','couleuvre'),dict(corps='serpent',cri=['cri_siffle',1.1,-2],venin=1,embuscade='herbe',regime='carni')),
(('crabe','homard','scorpion','araignee','mygale','mille','arthropleura','scarabee','insecte','fourmi','mante','scolopendre','blatte','sauterelle','trilobite','pulmonoscorpius'),dict(cri=['cri_insecte',1.,-2])),
(('grenouille','crapaud','salamandre','beelzebufo'),dict(cri=['cri_siffle',1.8,-12],swim=1,rive=1)),
(('lezard','iguane','gecko','varan','cameleon','tortue'),dict(cri=['cri_siffle',1.5,-10])),
(('loup','smilodon','ours','lion','tigre','hyene','mammouth','andrewsarchus','entelodon'),dict(cri=['cri_fauve',.9,1]))]
def _cri(i,d):
    k,h,t=d['k'],float(d['h']),int(d['tier'])
    if k in('fish',): return []
    if k=='bird': return ['oiseau_%d'%(1+sum(map(ord,i))%3),round(.85+(sum(map(ord,i))%7)*.09,2),-4]
    if k=='fly': return ['cri_vol',round(max(.6,1.5-h*.09),2),t]
    if k=='swim': return ['cri_mer',round(max(.65,1.7-h*.1),2),t-3]
    if d.get('passive'): return ['cri_petit',round(max(1.,1.7-h*.5),2),-9]
    if k=='quad' or d.get('regime')=='herbi': return ['cri_quad',round(min(1.5,max(.42,1.45-h*.24)),2),t]
    if t==0: return ['cri_petit',round(max(.8,1.5-h*.4),2),-3]
    if t<=2: return ['cri_raptor',round(max(.6,1.35-h*.28),2),t-1]
    return ['cri_trex',round(max(.8,1.55-h*.18),2),6] if t==5 else ['cri_grand',round(max(.75,1.5-h*.18),2),t]
_G=RACINE+'/godot/models/creatures/';_absents=[]
for _i in list(C):
    _d=C[_i]
    if not _os.path.exists(_G+_i+'.glb'): _absents.append(_i);del C[_i];continue
    if _d['k'] not in('biped','quad','fly','swim','bird','fish'): print('! espece %s : k inconnu %r, prise pour un quadrupede'%(_i,_d['k']));_d['k']='quad'
    _p=dict(PLUS.get(_i) or next((v for m,v in _MOTS if any(x in _i for x in m)),{}))
    if _d.get('passive') and _d['k'] in('biped','quad'): _p={a:b for a,b in _p.items() if a in('cri','fam','f','heure','alt','prof','rive','swim','cat','regime','corps')}
    for _c in _p.pop('clim_',[]):
        if _c not in _d['clim'] and 'tout' not in _d['clim']: _d['clim']=_d['clim']+[_c]
    for _a,_b in _p.items():
        if _a in('leap','charge','spit','tailhit','stomp','roar','swim') and _a in _d: continue # la fiche d'origine a le dernier mot
        _d[_a]=True if _b==1 and _a!='poids' else _b
    if any(_i.startswith(x) or '_'+x in _i for x in _FEM): _d['f']=True
    if 'cat' not in _d: _d['cat']='mini' if _d.get('passive') and _d['k'] in('biped','quad','fly') else {'swim':'mer','fly':'vol','bird':'oiseau','fish':'poisson'}.get(_d['k'],'dino')
    if _d.get('effroi'): _d['roar']=True
    for _a in _FLAGS:
        if _a in _d: _d[_a]=bool(_d[_a])
    if 'regime' not in _d and _d['cat']=='dino' and set(_d['loot'])&{'croc'} : _d['regime']='carni'
    if _d.pop('night',False): _d['heure']='nuit'
    if _d.pop('deep',False): _d['deep']=True;_d.setdefault('prof',[9])
    _d.setdefault('cri',_cri(_i,_d))
    for _a in [a for a,b in _d.items() if b is False]: del _d[_a]
if _absents: print('! modeles GLB absents, %d especes laissees de cote : %s'%(len(_absents),' '.join(_absents)))
if __name__=='__main__' and 'I' not in globals():
    from collections import Counter
    print(len(C),'especes',dict(Counter(d['cat'] for d in C.values())))
    for _c in('dino','mer','vol'): print(_c,'par tier',dict(sorted(Counter(d['tier'] for d in C.values() if d['cat']==_c).items())))
    print('climats',dict(Counter(c for d in C.values() for c in d['clim'])))
    for _a in('embuscade','perche','meute','troupeau','grippe','saigne','venin','souffle','renfort','projette','effroi','decharge'): print('%-10s'%_a,' '.join(i for i in C if C[i].get(_a)))
