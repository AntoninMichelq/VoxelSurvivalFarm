"""especes de creatures_petitefaune.py ; lu par data_creatures.py (exec, avec cr et L). Le commentaire dit la capacite qui irait a chaque espece.
Corps sans equivalent : les os empruntes sont decrits a la fin de creatures_petitefaune.py ; k suit le cerveau voulu, le plan d'animation suit les os."""
V=lambda a,b,**x:{'viande_crue':[a,b],**x}
F=lambda w,**x:{'poisson_cru':[w,w],**x}
X=lambda a=1,b=2,**x:{'ecaille':[a,b],**x}      # carapaces d'arthropodes : ecailles
# ============================================================ MER : reptiles et predateurs
cr('ichthyosaure','Ichtyosaure','swim',95,14,12.5,34,45,[2,4],['mer'],3.4,2.0,1.4,V(3,5,croc=[0,2],cuir=[1,2]),tier=1)                                  # file en bande, frappe et repart
cr('requin_marteau','Requin-marteau','swim',170,25,9.8,46,75,[1,3],['chaud','humide','mer'],3.6,2.2,1.5,V(4,6,croc=[1,3],cuir=[1,2]),tier=2)                 # flaire de tres loin
cr('archelon','Archelon','swim',340,18,5.0,16,85,[1,1],['chaud','humide'],4.0,2.4,2.4,V(6,9,ecaille=[4,8]),tier=2,regime='herbi')                         # paisible : ne mord que de pres
cr('helicoprion','Hélicoprion','swim',260,36,9.4,40,125,[1,2],['froid','tempere','mer'],5.2,2.8,1.7,V(5,8,croc=[4,8],cuir=[2,3]),tier=3)                      # scie : hemorragie
cr('elasmosaure','Élasmosaure','swim',520,42,7.8,46,200,[1,1],['froid','tempere'],11.5,5.4,1.8,V(9,13,croc=[2,4],ecaille=[2,5]),tier=3)                    # cou immense : mord de tres loin
cr('dunkleosteus','Dunkleosteus','swim',640,58,6.8,32,260,[1,1],['tempere','froid','mer'],7.0,3.4,2.3,V(8,12,ecaille=[6,10],os=[4,8]),tier=4)                # casque d'os, broie les radeaux
cr('tylosaure','Tylosaure','swim',580,52,10.6,50,250,[1,2],['mer'],9.8,4.4,1.8,V(10,14,croc=[3,6],ecaille=[4,7]),tier=4)                                  # eperonne avant de mordre
cr('liopleurodon','Liopleurodon','swim',780,62,9.2,48,330,[1,1],['mer'],7.5,4.4,2.1,V(11,16,croc=[4,7],ecaille=[3,6]),tier=4)                             # embuscade depuis les fonds noirs
cr('kronosaure','Kronosaure','swim',1020,72,9.4,52,430,[1,1],['tempere','chaud'],9.5,4.8,2.2,V(12,18,croc=[5,9],ecaille=[5,9],ambre=[0,1]),tier=5)
cr('basilosaure','Basilosaure','swim',1150,68,9.6,58,450,[1,1],['chaud','humide','mer'],14,5.2,2.3,V(16,24,croc=[3,6],cuir=[6,10],ambre=[0,1]),tier=5)          # enorme et sinueux
cr('megalodon','Mégalodon','swim',1450,90,11.0,64,620,[1,1],['mer'],11.7,5.4,2.4,V(16,24,croc=[8,14],cuir=[4,7],ambre=[1,2]),tier=5)                       # avale, fait chavirer
# ============================================================ CIEL : pterosaures
cr('dimorphodon','Dimorphodon','fly',26,7,11,40,20,[2,5],['tempere','humide'],1.6,1.5,1.7,V(1,1,cuir=[0,1],os=[0,1]),tier=0)                               # harcele en bande
cr('rhamphorhynchus','Rhamphorhynchus','fly',30,8,13,42,24,[2,5],['chaud','humide','mer'],1.9,1.6,1.8,V(1,2,croc=[0,1],cuir=[0,1]),tier=1)                  # rase l'eau
cr('nyctosaure','Nyctosaure','fly',60,12,14,52,42,[1,3],['mer','froid','sec'],2.8,1.9,2.2,V(1,2,cuir=[1,2],os=[1,2]),tier=1)                              # le plus rapide
cr('tapejara','Tapejara','fly',95,17,12,50,60,[1,3],['chaud','humide'],3.6,2.1,2.3,V(2,3,cuir=[1,2],plume=[1,3]),tier=2)
cr('dsungariptere','Dsungariptère','fly',110,20,11.5,52,68,[1,2],['sec','froid'],3.3,2.1,2.4,V(2,3,cuir=[1,2],os=[1,3]),tier=2)                           # bec releve : perfore
cr('hatzegopteryx','Hatzegopteryx','fly',560,56,12.5,76,300,[1,1],['volcan','froid','sec','tempere'],11,4.6,3.0,V(8,12,cuir=[4,7],os=[4,7],plume=[4,8],ambre=[0,1]),tier=5,roar=True)
# ============================================================ OISEAUX
_o=lambda v=1,p=(1,3):{'plume':list(p),'viande_crue':[0,v]}
cr('heron','Héron cendré','bird',8,0,6.5,18,4,[1,2],['humide','tempere'],1.7,0,1,_o(1,(2,4)),tier=0,fam=['marais','bambou','lagon','foret'],echasse=1)
cr('pelican','Pélican','bird',12,0,6.5,14,4,[2,5],['mer','chaud','humide'],2.6,0,1,_o(2,(2,4)),tier=0)
cr('martin_pecheur','Martin-pêcheur','bird',5,0,8.5,14,4,[1,2],['humide','tempere'],.6,0,1,_o(),tier=0,fam=['marais','foret','cerisiers'])
cr('macareux','Macareux','bird',6,0,7.5,12,4,[3,8],['froid','mer'],.7,0,1,_o(),tier=0)
cr('vautour','Vautour','bird',14,0,6.5,20,5,[2,4],['sec','volcan','chaud'],2.7,0,1,_o(1,(2,5)),tier=0)
cr('cardinal','Cardinal rouge','bird',5,0,7.5,13,3,[2,4],['tempere','froid'],.5,0,1,_o(),tier=0)
cr('canard','Canard colvert','bird',9,0,7,14,4,[3,7],['tempere','humide','froid'],1.0,0,1,_o(2),tier=0)
cr('hirondelle','Hirondelle','bird',4,0,10.5,14,3,[4,8],['tempere','chaud','sec'],.5,0,1,_o(0),tier=0,vibre=0)
cr('confuciusornis','Confuciusornis','bird',7,0,7,14,5,[2,6],['tempere','humide','volcan'],1.0,0,1,_o(1,(2,5)),tier=0,fam=['cerisiers','bambou','automne','volcan'],cri=['cri_petit',1.5,-8])
cr('paon','Paon','bird',12,0,5.5,15,5,[1,3],['humide','chaud'],1.8,0,1,_o(1,(4,9)),tier=0,fam=['jungle','cerisiers','bambou','oasis'])
# insectes volants : cerveau d'oiseau
cr('morpho','Morpho bleu','bird',2,0,3.2,7,3,[2,5],['humide','chaud'],.5,0,1,{'fibre':[0,1]},tier=0,fam=['jungle','bambou','champignons'],heure='jour')
cr('monarque','Monarque','bird',2,0,3.2,7,3,[4,9],['tempere','sec'],.4,0,1,{'fibre':[0,1]},tier=0,fam=['prairie','automne','foret'],heure='jour')
cr('machaon','Machaon','bird',2,0,3.4,7,3,[2,5],['tempere','froid'],.45,0,1,{'fibre':[0,1]},tier=0,fam=['prairie','cerisiers','lande','toundra'],heure='jour')
cr('meganeura','Meganeura','fly',16,5,9.5,24,12,[1,4],['humide','chaud'],1.1,1.2,1.4,X(0,1,fibre=[0,1]),tier=0)                                     # libellule geante : pique au ras du sol
# ============================================================ POISSONS et compagnie (0 degat : fuit ; > 0 : attaque les nageurs)
_p=lambda i,n,w,spd,herd,cl,dmg=0,hp=5,loot=None,**a: cr(i,n,'fish',hp,dmg,spd,7,4+dmg//2,herd,cl,.5,1,1,loot or F(w),tier=0,**a)
_p('carpe','Carpe koï',1,2.8,[3,7],['humide','tempere'])
_p('brochet','Brochet',2,4.2,[1,2],['tempere','froid'],dmg=4,hp=10)
_p('poisson_globe','Poisson-globe',1,2.0,[1,3],['chaud'],hp=8)
_p('poisson_lion','Poisson-lion',1,2.0,[1,3],['chaud'],hp=8)
_p('coelacanthe','Cœlacanthe',3,2.6,[1,2],['tout'],hp=24,loot=F(3,ecaille=[1,2]),deep=True)
_p('poisson_lune','Poisson-lune',4,1.6,[1,1],['tempere','chaud'],hp=40)
_p('murene','Murène',2,3.4,[1,1],['chaud'],dmg=9,hp=26,loot=F(2,croc=[0,1]))
_p('anguille','Anguille',1,3.2,[1,3],['tempere','humide'],dmg=5,hp=14)
_p('regalec','Régalec',5,2.4,[1,1],['tout'],hp=45,deep=True)
_p('raie_manta','Raie manta',4,3.4,[1,3],['chaud','mer'],hp=60,loot=F(4,cuir=[2,3]))
_p('raie_pastenague','Raie pastenague',2,2.8,[1,3],['chaud','humide'],hp=20,loot=F(2,cuir=[0,1],griffe=[0,1]))
_p('meduse','Méduse rose',0,1.0,[4,10],['chaud','tempere','mer'],hp=4,loot={'fibre':[0,1]})
_p('meduse_lune','Méduse luminescente',0,1.0,[4,10],['tout'],hp=4,loot={'fibre':[0,1],'cristal':[0,1]},deep=True)
_p('cyanee','Cyanée à crinière',0,1.0,[1,2],['froid','mer'],hp=18,loot={'fibre':[1,3]})
_p('hippocampe','Hippocampe',1,1.2,[2,4],['chaud'],hp=3)
_p('calmar','Calmar',2,5.0,[2,5],['tout'],hp=12)
_p('ammonite','Ammonite',1,1.8,[2,5],['mer','chaud','tempere'],hp=16,loot=F(1,ecaille=[1,2],cristal=[0,1]))
_p('anomalocaris','Anomalocaris',2,3.8,[1,2],['mer','froid'],dmg=8,hp=34,loot=F(2,ecaille=[1,3]))
# ============================================================ PETITE FAUNE TERRESTRE
cr('lezard','Lézard ocellé','quad',10,0,6.5,10,4,[1,3],['sec','chaud','tempere'],.27,0,1,V(0,1,ecaille=[0,1]),tier=0,passive=True)
cr('cameleon','Caméléon','quad',10,0,1.6,8,5,[1,1],['humide','chaud'],.39,0,1,V(0,1,ecaille=[0,1]),tier=0,passive=True,fam=['jungle','bambou','champignons'])
cr('salamandre','Salamandre tachetée','quad',10,0,2.4,8,5,[1,3],['tempere','humide','volcan'],.16,0,1,V(0,1),tier=0,passive=True,swim=True)
cr('axolotl','Axolotl','quad',12,0,2.6,8,6,[1,3],['humide'],.23,0,1,V(0,1),tier=0,passive=True,swim=True,rive=1,fam=['marais','bambou','champignons'],cri=['cri_petit',1.8,-12])
cr('grenouille','Grenouille géante','quad',12,0,5.0,9,4,[1,4],['humide','tempere','chaud'],.25,0,1,V(1,1),tier=0,passive=True,swim=True)
cr('tortue','Tortue géante','quad',120,0,1.5,10,14,[1,2],['sec','chaud','humide'],.62,0,1,V(3,5,ecaille=[3,6]),tier=0,passive=True)
cr('scarabee','Scarabée-rhinocéros géant','quad',28,0,2.6,8,8,[1,2],['chaud','humide','tempere'],.41,0,1,X(1,2),tier=0,passive=True)
cr('crabe','Crabe rouge','quad',22,5,4.2,12,7,[2,5],['chaud','mer','humide'],.30,1.1,1.2,{'poisson_cru':[1,2],'ecaille':[0,1]},tier=0,coup='claw',rive=1,cat='dino',fam=['lagon','oasis','marais'])
cr('serpent_corail','Serpent corail','quad',14,6,5.0,14,9,[1,1],['sec','chaud','humide'],.11,1.2,1.6,V(0,1,croc=[0,1],ecaille=[0,1]),tier=0,venin=1)
cr('cobra','Cobra royal','quad',38,11,5.8,20,22,[1,1],['chaud','humide','sec'],.57,1.7,1.7,V(1,1,croc=[1,2],ecaille=[0,2]),tier=1,venin=1,spit=True)
cr('araignee','Araignée géante','quad',58,12,7.8,26,30,[1,3],['humide','tempere','volcan'],.45,1.7,1.2,X(1,2,fibre=[3,7],croc=[0,1]),tier=1,leap=True,venin=1,heure='nuit',fam=['champignons','jungle','foret','ossuaire'])
cr('scorpion','Scorpion géant','quad',120,19,6.6,26,55,[1,2],['sec','volcan'],.89,2.4,1.6,X(2,4,griffe=[1,2]),tier=2,tailhit=True,venin=1,coup='claw')
cr('arthropleura','Arthropleura','quad',170,18,5.2,20,60,[1,2],['humide','tempere','chaud'],.36,2.2,1.5,X(4,7),tier=2,fam=['champignons','marais','sequoias','jungle'])
cr('titanoboa','Titanoboa','quad',360,34,6.2,30,140,[1,1],['humide','chaud'],.56,3.2,2.0,V(8,12,cuir=[3,6],ecaille=[2,5],croc=[1,2]),tier=3,swim=True,grippe=1,fam=['jungle','marais'])      # enserre sa proie
# ============================================================ MAMMIFERES et oiseau-terreur
cr('loup','Loup géant','quad',70,13,9.6,44,34,[3,5],['froid','tempere'],1.34,1.9,1.1,L(2,croc=[0,2]),tier=1,leap=True,meute=1,regime='carni',cri=['cri_fauve',1.25,1],fam=['taiga','toundra','foret','automne','lande'])
cr('megaloceros','Mégalocéros','quad',210,22,9.8,42,70,[2,5],['froid','tempere'],3.8,2.8,1.8,L(6),tier=2,charge=True,troupeau=1,coup='headbutt',regime='herbi',cri=['cri_quad',1.3,1],fam=['taiga','toundra','automne','lande','sequoias'])
cr('smilodon','Smilodon','quad',250,34,10.2,42,125,[1,2],['froid','tempere','sec'],1.36,2.6,1.4,L(5,croc=[2,4]),tier=3,leap=True,embuscade='herbe',saigne=1,regime='carni',cri=['cri_fauve',.9,3],fam=['toundra','savane','lande','prairie'])
cr('titanis','Titanis','biped',240,30,11.0,48,115,[1,2],['sec','chaud','tempere'],3.4,3.2,1.4,L(5,plume=[4,8],griffe=[1,3]),tier=3,leap=True,projette=1,regime='carni',cri=['cri_raptor',.62,3],fam=['savane','prairie','desert','badlands'])
cr('entelodonte','Entélodonte','quad',330,34,8.6,40,130,[1,3],['tempere','sec','volcan'],1.85,2.9,1.6,L(8,croc=[1,3]),tier=3,charge=True,grippe=1,regime='carni',cri=['cri_fauve',.72,3],fam=['badlands','ossuaire','savane','foret'])
cr('glyptodon','Glyptodon','quad',460,36,4.6,24,125,[1,2],['sec','tempere','chaud'],1.46,3.2,2.2,L(8,ecaille=[4,8]),tier=3,tailhit=True,projette=1,regime='herbi',cri=['cri_quad',1.1,2],fam=['savane','prairie','desert','salines'])
cr('ours_cavernes','Ours des cavernes','quad',420,40,8.4,36,150,[1,1],['froid','tempere'],1.78,2.9,1.7,L(9,griffe=[2,4]),tier=3,coup='claw',saigne=1,regime='carni',cri=['cri_fauve',.62,4],fam=['taiga','glacier','sequoias','foret'])
cr('rhinoceros_laineux','Rhinocéros laineux','quad',480,44,8.6,30,165,[1,2],['froid'],2.1,3.4,2.0,L(12),tier=4,charge=True,projette=1,coup='headbutt',regime='herbi',cri=['cri_quad',.8,4],fam=['toundra','glacier','lande'])
cr('mammouth','Mammouth laineux','quad',950,58,6.6,36,300,[1,3],['froid'],3.8,5.0,2.6,L(20,os=[6,12]),tier=4,stomp=True,charge=True,projette=1,troupeau=1,coup='headbutt',regime='herbi',cri=['cri_quad',.55,6],fam=['toundra','glacier','taiga'])
