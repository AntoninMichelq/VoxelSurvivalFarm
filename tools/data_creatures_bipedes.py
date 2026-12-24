"""especes de creatures_bipedes.py ; lu par data_creatures.py (exec, avec cr et L). Le commentaire au-dessus de chaque espece dit la capacite qui lui irait."""
P=lambda v=(1,1),p=(1,2),**x:{'viande_crue':list(v),'plume':list(p),'os':[0,1],**x}      # butin des petites especes a plumes
# ---- rang 0 : petites betes, seules ou en bandes
# plane d'arbre en arbre, tombe sur le joueur par surprise
cr('microraptor','Microraptor','biped',20,5,8.4,26,9,[2,5],['tempere','humide','chaud'],.48,1.2,.8,P((1,1),(1,3)),tier=0,leap=True)
# petit vol battu de quelques metres pour fondre sur sa proie
cr('archaeopteryx','Archéoptéryx','biped',18,4,7.8,24,8,[2,4],['chaud','tempere','mer'],.50,1.1,.9,P((1,1),(2,4)),tier=0,leap=True)
# harcele a plusieurs puis s'enfuit ; queue annelee qui attire l'oeil
cr('sinosauropteryx','Sinosauroptéryx','biped',16,4,8.0,22,7,[3,6],['tempere','froid','sec'],.42,1.0,.8,P(),tier=0)
# griffe unique : fend termitieres et murs de bois, file des qu'il est touche
cr('mononykus','Mononykus','biped',24,5,8.8,26,9,[1,3],['sec','froid'],.62,1.2,1.0,P((1,2),(1,3),griffe=[0,1]),tier=0)
# proie : donne l'alerte au troupeau et detale en zigzag
cr('dryosaure','Dryosaure','biped',34,0,9.0,30,10,[3,6],['tempere','humide','sec'],.95,0,1,{'viande_crue':[2,3],'cuir':[1,2],'os':[0,1]},tier=0,passive=True)
# proie des grands froids : se roule en boule sous sa queue pour dormir
cr('leaellynasaure','Leaellynasaure','biped',26,0,8.2,26,9,[2,5],['froid'],.55,0,1,{'viande_crue':[1,2],'cuir':[1,1],'plume':[0,1]},tier=0,passive=True,cri=['cri_petit',1.1,-4],fam=['toundra','taiga','glacier'],regime='herbi')
# proie : fait la roue pour hypnotiser ou intimider avant de fuir
cr('caudipteryx','Caudiptéryx','biped',28,0,8.0,24,9,[2,4],['tempere','humide','chaud'],.75,0,1,P((1,2),(3,6)),tier=0,passive=True,cri=['cri_petit',.95,-3],fam=['cerisiers','bambou','oasis'],regime='herbi')
# ailes de peau : saute d'un arbre et plane ; cri qui desoriente
cr('yi','Yi','biped',18,5,7.4,26,9,[2,4],['chaud','humide','volcan'],.40,1.1,.9,P((1,1),(1,2),cuir=[0,1]),tier=0,leap=True,perche=1,plane=1,cri=['cri_petit',1.55,-3],heure='nuit',fam=['jungle','champignons','volcan'],regime='carni')
# nage comme un canard, pince et retourne a l'eau
cr('halszkaraptor','Halszkaraptor','biped',22,5,7.2,24,9,[2,5],['humide','mer','froid'],.45,1.2,.9,P((1,1),(1,3)),tier=0,swim=True,rive=1,cri=['cri_petit',1.2,-3],fam=['marais','lagon','oasis'],regime='carni')
# canines de sanglier : charge courte, herisse ses piquants quand on l'approche
cr('heterodontosaure','Hétérodontosaure','biped',30,7,7.8,22,11,[2,4],['sec','volcan','chaud'],.48,1.1,1.1,{'viande_crue':[1,2],'cuir':[1,1],'croc':[0,1]},tier=0,charge=True,cri=['cri_quad',1.7,-4],saigne=1,troupeau=1,fam=['badlands','savane','ossuaire'],regime='herbi')
# ---- rang 1
# chasseur de nuit : tres grande vue, yeux qui brillent, vole de la nourriture
cr('troodon','Troodon','biped',52,11,9.4,48,30,[2,5],['froid','tempere'],.95,1.8,1.0,L(2,plume=[1,4],griffe=[0,1]),tier=1,leap=True)
# defend son nid : enrage pres des oeufs ; coup de bec qui casse l'armure
cr('oviraptor','Oviraptor','biped',62,12,8.6,34,30,[1,3],['sec','chaud'],1.05,1.8,1.1,L(2,plume=[2,5]),tier=1)
# le plus rapide : sprint en troupeau qui renverse tout sur son passage
cr('gallimimus','Gallimimus','biped',90,11,11.6,42,34,[3,7],['tempere','sec'],1.9,2.4,1.3,L(4),tier=1)
# coup de patte d'autruche qui repousse
cr('struthiomimus','Struthiomimus','biped',80,13,11.0,40,34,[2,5],['sec','chaud','tempere'],1.6,2.3,1.4,L(3,plume=[3,7]),tier=1)
# grande bande, encercle et mord chacun son tour
cr('coelophysis','Coelophysis','biped',42,9,9.0,32,22,[4,8],['sec','volcan'],.85,1.6,.9,L(1,croc=[0,1]),tier=1)
# crete qui rougeoie avant le bond : pare et contre-attaque
cr('guanlong','Guanlong','biped',68,13,8.8,36,32,[1,3],['froid','tempere'],1.15,2.0,1.1,L(2,plume=[2,4],croc=[0,1]),tier=1,leap=True)
# dents en harpon : morsure qui accroche et fait saigner ; peche au bord de l'eau
cr('masiakasaure','Masiakasaure','biped',50,11,8.8,32,26,[2,5],['chaud','volcan','mer'],.95,1.7,1.0,L(2,croc=[1,2]),tier=1)
# ---- rang 2
# saute au cou et reste accroche avec sa faucille
cr('deinonychus','Deinonychus','biped',105,18,10.0,42,56,[2,5],['tempere','humide'],1.25,2.1,1.0,L(3,plume=[3,6],griffe=[1,2]),tier=2,leap=True)
# souffle glace depuis sa crete : ralentit et refroidit
cr('cryolophosaure','Cryolophosaure','biped',165,22,8.6,42,72,[1,2],['froid'],1.9,2.8,1.4,L(5,croc=[0,2],ecaille=[0,2]),tier=2)
# embuscade dans l'eau peu profonde
cr('irritator','Irritator','biped',140,20,8.8,40,64,[1,2],['humide','mer','chaud'],1.7,2.7,1.2,L(4,croc=[1,2],griffe=[1,2]),tier=2,swim=True)
# sa crete creuse amplifie le cri : appelle les siens de tres loin
cr('monolophosaure','Monolophosaure','biped',150,21,8.8,42,68,[1,3],['chaud','humide','tempere'],1.7,2.7,1.3,L(4,croc=[1,2]),tier=2,roar=True)
# coup de tete en serie, cornes qui projettent sur le cote
cr('stygimoloch','Stygimoloch','biped',120,20,9.0,34,58,[1,3],['tempere','sec','volcan'],1.35,2.1,1.7,L(4),tier=2,charge=True)
# charge en zigzag, cornes en eventail qui font saigner
cr('dracorex','Dracorex','biped',115,19,9.2,36,58,[1,3],['volcan','froid','sec'],1.4,2.1,1.6,L(4,croc=[0,1]),tier=2,charge=True)
# coup de trompe : resonance du casque qui alerte tout le troupeau
cr('corythosaure','Corythosaure','quad',170,17,8.0,38,46,[3,6],['tempere','humide'],2.2,2.8,1.7,L(6),tier=2)
# coup de corne de la tete vers le bas
cr('tsintaosaure','Tsintaosaure','quad',185,19,7.8,36,50,[2,5],['chaud','humide'],2.3,2.9,1.7,L(6),tier=2)
# mere protectrice : plus il y a de petits autour, plus elle frappe fort
cr('maiasaure','Maïasaure','quad',200,19,7.8,38,52,[4,8],['tempere','froid','sec'],2.3,2.9,1.7,L(7),tier=2,troupeau=1,renfort=1,charge=True,cri=['cri_quad',1.0,3],coup='stomp',fam=['prairie','savane','lande'],regime='herbi')
# ---- rang 3
# corne nasale : attaque chargee qui embroche ; cracheur de braises pres des volcans
cr('ceratosaure','Cératosaure','biped',245,31,9.2,46,112,[1,2],['volcan','sec'],2.1,3.1,1.5,L(7,croc=[2,4],ecaille=[1,3]),tier=3)
# guette couche dans les fougeres, puis morsure longue
cr('megalosaure','Mégalosaure','biped',300,33,8.4,44,122,[1,2],['tempere','humide'],2.2,3.5,1.6,L(8,croc=[1,3],griffe=[1,2],ecaille=[1,3]),tier=3)
# machoire de bouledogue : saisit et ne lache plus
cr('majungasaure','Majungasaure','biped',290,34,8.6,44,120,[1,2],['chaud','sec'],1.75,3.2,1.5,L(8,croc=[1,3],ecaille=[2,4]),tier=3)
# file dans l'eau et happe depuis la rive
cr('suchomimus','Suchomimus','biped',320,32,8.2,44,128,[1,2],['humide','mer'],2.5,3.8,1.5,L(8,croc=[2,4],griffe=[1,3],ecaille=[1,3]),tier=3,swim=True)
# geant a bec : coup de pied qui projette, defend un nid enorme
cr('gigantoraptor','Gigantoraptor','biped',310,34,9.8,46,125,[1,2],['sec','froid'],2.9,3.6,1.4,L(8,plume=[6,12],griffe=[2,4]),tier=3)
# sprint court apres une longue approche a couvert
cr('concavenator','Concavenator','biped',260,31,9.4,46,115,[1,2],['sec','chaud'],2.0,3.1,1.4,L(7,croc=[1,3],plume=[0,3],ecaille=[1,3]),tier=3)
# patrouille les rivages, peche puis attaque par bonds
cr('austroraptor','Austroraptor','biped',220,29,10.2,48,108,[1,3],['mer','froid','humide'],1.9,3.0,1.2,L(6,plume=[4,8],griffe=[2,3]),tier=3,leap=True,swim=True)
# pouce en poignard : contre-attaque qui perce l'armure
cr('iguanodon','Iguanodon','quad',360,33,7.4,36,118,[2,5],['tempere','humide'],2.4,3.3,1.8,L(10,griffe=[1,2]),tier=3)
# mugissement grave qui trouble la vue
cr('lambeosaure','Lambéosaure','quad',300,26,7.6,38,100,[2,5],['humide','chaud'],2.4,3.1,1.8,L(9),tier=3)
# grande harde : pietine clotures et cultures
cr('edmontosaure','Edmontosaure','quad',380,30,7.8,36,115,[3,7],['froid','tempere'],2.7,3.4,1.9,L(12),tier=3)
# voile qui eblouit au soleil ; coup de queue
cr('ouranosaure','Ouranosaure','quad',310,28,7.6,36,104,[2,4],['sec','volcan'],2.2,3.1,1.8,L(9,ecaille=[0,2]),tier=3)
# deploie sa crete en eventail avant de foncer
cr('olorotitan','Olorotitan','quad',340,29,7.8,38,110,[2,4],['froid','sec','mer'],2.6,3.3,1.8,L(10),tier=3)
# ---- rang 4
# seul grand tyran qui chasse en meute
cr('albertosaure','Albertosaure','biped',440,42,10.4,52,185,[2,3],['froid','tempere'],2.6,4.0,1.5,L(10,croc=[2,5],ecaille=[2,4]),tier=4)
# criniere herissee quand il est blesse : enrage sous la moitie de sa vie
cr('gorgosaure','Gorgosaure','biped',470,44,9.8,52,190,[1,2],['tempere','volcan','sec'],2.5,4.0,1.5,L(10,croc=[3,5],plume=[2,5],ecaille=[2,4]),tier=4)
# rugissement de blizzard, insensible au froid
cr('yutyrannus','Yutyrannus','biped',560,47,9.0,52,235,[1,2],['froid'],2.6,4.2,1.6,L(12,croc=[3,5],plume=[8,14],ecaille=[1,3]),tier=4,roar=True)
# bras immenses : balaie en arc de cercle, deracine les murs de bois
cr('deinocheirus','Deinocheirus','biped',640,48,7.2,40,250,[1,1],['humide','chaud'],2.9,4.8,1.9,L(14,griffe=[4,7],plume=[5,9]),tier=4,swim=True)
# ---- rang 5
# dents de requin : hemorragie, ne lache jamais la piste
cr('carcharodontosaure','Carcharodontosaure','biped',1200,76,9.2,62,540,[1,1],['sec','chaud'],3.3,5.3,1.8,L(18,croc=[6,10],ecaille=[5,9],ambre=[1,2]),tier=5,roar=True)
# machoires les plus dures : detruit la pierre des constructions
cr('tarbosaure','Tarbosaure','biped',980,70,9.0,58,440,[1,1],['froid','sec','volcan'],2.9,4.9,1.7,L(16,croc=[5,8],ecaille=[4,8],ambre=[0,2]),tier=5,roar=True)
# bossu des forets : saisit le joueur et le secoue
cr('acrocanthosaure','Acrocanthosaure','biped',1080,72,9.4,60,480,[1,1],['tempere','humide'],3.2,5.1,1.8,L(17,croc=[4,8],griffe=[2,4],ecaille=[5,9],ambre=[0,2]),tier=5,roar=True)
