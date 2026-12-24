"""Quadrupedes de creatures_quadrupedes.py ; lu par data_creatures.py (exec, avec cr, L et C deja definis).
cr(id, nom, plan, PV, degats, vitesse, vue, xp, troupeau, climats, hauteur, portee, delai, butin, tier, capacites...)
Le commentaire de chaque espece decrit la capacite speciale qui lui irait ; cri, familles de biomes et moeurs des 28 premieres sont dans PLUS (data_creatures.py)."""
# --- ceratopsiens
# protoceratops : pince avec son bec et ne lache plus (saisie), creuse le sable pour surgir
cr('protoceratops','Protocératops','quad',38,7,6.4,22,11,[3,6],['sec','chaud'],.78,1.5,1.2,L(2),tier=0)
# styracosaure : se met en travers et fait saigner quiconque frappe sa collerette (epines)
cr('styracosaure','Styracosaure','quad',330,37,8.2,34,120,[1,3],['sec','tempere'],1.95,3.2,1.9,L(8,ecaille=[1,3]),tier=3,charge=True)
# centrosaure : charge en ligne avec tout le troupeau
cr('centrosaure','Centrosaure','quad',300,33,8.4,34,108,[2,4],['tempere','humide'],1.90,3.1,1.8,L(8,ecaille=[1,2]),tier=3,charge=True)
# pachyrhinosaure : coup de bosse qui projette et etourdit, casse les murs plus vite
cr('pachyrhinosaure','Pachyrhinosaure','quad',420,40,7.4,32,132,[1,3],['froid'],2.35,3.5,2.1,L(10,ecaille=[1,3]),tier=3,charge=True)
# kosmoceratops : agite sa collerette coloree, appelle les siens et trouble la visee
cr('kosmoceratops','Kosmocératops','quad',220,25,8.0,34,68,[1,3],['humide','chaud'],1.80,3.0,1.8,L(7,ecaille=[0,2]),tier=2,charge=True)
# torosaure : charge longue qui traverse tout et projette en l'air
cr('torosaure','Torosaure','quad',540,50,7.8,36,195,[1,2],['sec','tempere'],2.75,4.1,2.1,L(13,ecaille=[2,4]),tier=4,charge=True)
# einiosaure : corne en ouvre-boite, souleve et envoie en l'air
cr('einiosaure','Einiosaure','quad',235,27,8.2,33,72,[2,3],['froid','tempere'],1.95,3.2,1.8,L(7,ecaille=[0,2]),tier=2,charge=True)
# nasutoceratops : cornes de taureau, gratte le sol puis enchaine deux charges de suite
cr('nasutoceratops','Nasutocératops','quad',310,36,8.8,35,115,[1,3],['humide','chaud'],1.90,3.2,1.9,L(8,ecaille=[1,3]),tier=3,charge=True,cri=['cri_quad',.88,4],coup='headbutt',projette=True,troupeau=True,regime='herbi',fam=['marais','jungle','lagon'])
# --- stegosauriens
# huayangosaure : petit, nerveux, pivote sans cesse pour montrer sa queue
cr('huayangosaure','Huayangosaure','quad',130,16,7.0,28,38,[1,3],['froid','humide'],1.40,2.4,1.7,L(4,ecaille=[0,1]),tier=1,tailhit=True)
# kentrosaure : recule en piquant, epines qui blessent l'attaquant au corps a corps
cr('kentrosaure','Kentrosaure','quad',205,24,7.2,30,62,[1,3],['sec','chaud'],1.55,3.0,1.8,L(5,ecaille=[1,2]),tier=2,tailhit=True)
# tuojiangosaure : coup de queue a quatre pointes, saignement
cr('tuojiangosaure','Tuojiangosaure','quad',310,33,6.6,32,112,[1,2],['humide','tempere'],2.15,3.6,2.0,L(9,ecaille=[1,3]),tier=3,tailhit=True)
# --- ankylosauriens
# gastonia : lames de queue en ciseaux, saignement ; charge d'epaule
cr('gastonia','Gastonia','quad',265,27,6.2,28,75,[1,2],['sec','volcan'],1.30,3.0,2.0,L(5,ecaille=[2,4]),tier=2,tailhit=True)
# euoplocephale : massue qui projette et brise les murs
cr('euoplocephale','Euoplocéphale','quad',430,40,5.8,28,128,[1,2],['sec','tempere'],1.55,3.4,2.2,L(8,ecaille=[2,5]),tier=3,tailhit=True)
# sauropelta : pas de massue mais des epines d'epaule, fonce de cote
cr('sauropelta','Sauropelta','quad',390,34,6.4,30,122,[1,2],['froid','tempere'],1.65,3.2,2.1,L(8,ecaille=[2,5]),tier=3,charge=True)
# --- sauropodes et prosauropode
# plateosaure : se dresse sur ses pattes arriere et griffe avec le pouce
cr('plateosaure','Platéosaure','quad',185,19,8.6,34,54,[2,5],['tempere','froid'],1.95,3.0,1.6,L(6,griffe=[0,2]),tier=2)
# amargasaure : deploie ses epines et les fait claquer (effroi), epines blessantes
cr('amargasaure','Amargasaure','quad',430,35,6.8,32,140,[1,2],['volcan','sec'],2.30,4.4,2.2,L(9,ecaille=[2,4]),tier=3,tailhit=True)
# shunosaure : massue a pointes au bout d'une longue queue, grande portee
cr('shunosaure','Shunosaure','quad',460,38,6.2,32,145,[1,3],['humide','tempere'],2.50,4.6,2.3,L(10,ecaille=[1,3]),tier=3,tailhit=True,cri=['cri_quad',.62,4],coup='tail',projette=True,saigne=True,regime='herbi',fam=['bambou','cerisiers','foret'])
# camarasaure : morsure puissante et ruade, pietinement
cr('camarasaure','Camarasaure','quad',780,50,5.8,30,235,[1,3],['chaud','tempere'],3.50,5.2,2.6,L(16,ecaille=[2,5]),tier=4,stomp=True)
# diplodocus : queue en fouet, claquement qui assourdit et repousse a tres longue portee
cr('diplodocus','Diplodocus','quad',860,48,6.0,32,260,[1,3],['tempere','sec'],3.60,6.6,2.6,L(18,ecaille=[2,5]),tier=4,tailhit=True)
# apatosaure : pietine, onde de choc double ; cou utilise comme un belier
cr('apatosaure','Apatosaure','quad',1150,58,5.2,30,310,[1,2],['humide','tempere'],3.90,6.2,2.9,L(20,ecaille=[3,6]),tier=4,stomp=True,tailhit=True)
# argentinosaure : colosse, chaque pas fait trembler le sol ; onde de choc immense, renverse les constructions legeres
cr('argentinosaure','Argentinosaure','quad',2400,85,4.8,34,700,[1,1],['chaud','sec','tempere'],6.80,8.5,3.4,L(32,ecaille=[6,12],ambre=[1,2]),tier=5,stomp=True)
# --- synapsides et pareiasaure
# lystrosaure : fouit, se cache dans son terrier, revient par derriere
cr('lystrosaure','Lystrosaure','quad',32,6,5.6,18,9,[3,7],['froid','sec','tempere','humide'],.62,1.2,1.1,L(2),tier=0)
# edaphosaure : deploie sa voile et fouette de la queue quand on l'approche
cr('edaphosaure','Édaphosaure','quad',85,10,5.4,24,26,[1,4],['humide','chaud'],1.00,2.0,1.5,L(4),tier=1,tailhit=True)
# dimetrodon : plus vif au soleil (jour), engourdi la nuit ; morsure qui fait saigner
cr('dimetrodon','Dimétrodon','quad',105,16,7.8,34,40,[1,3],['sec','chaud','volcan'],1.05,2.1,1.2,L(4,croc=[1,2]),tier=1)
# moschops : coup de crane qui etourdit, duel entre males
cr('moschops','Moschops','quad',135,15,6.8,28,39,[2,4],['froid','tempere','cristal'],1.45,2.2,1.7,L(5),tier=1,charge=True)
# inostrancevia : canines en sabre, bondit depuis l'affut et ouvre une plaie profonde
cr('inostrancevia','Inostrancevia','quad',175,27,9.0,42,70,[1,3],['froid','volcan','sec'],1.25,2.4,1.2,L(5,croc=[2,4]),tier=2,leap=True,cri=['cri_fauve',.8,2],coup='bite',saigne=True,embuscade='herbe',heure='nuit',regime='carni',f=True,fam=['taiga','toundra','volcan','badlands'])
# scutosaure : cuirasse vivante, encaisse les coups de face et charge en baissant la tete
cr('scutosaure','Scutosaure','quad',260,22,5.8,26,58,[1,3],['sec','volcan'],1.35,2.6,1.9,L(6,ecaille=[2,4]),tier=2,charge=True)
# estemmenosuchus : bois osseux, bloque puis projette sur le cote
cr('estemmenosuchus','Estemmenosuchus','quad',290,31,7.0,30,104,[1,3],['froid','humide'],1.60,2.8,1.9,L(9,croc=[1,2]),tier=3,charge=True,cri=['cri_fauve',.6,3],coup='headbutt',projette=True,troupeau=True,regime='herbi',fam=['taiga','marais','champignons'])
# --- crocodiliens, tortue et varan
# meiolania : rentre dans sa carapace (degats reduits), puis fauche avec sa queue a pointes
cr('meiolania','Meiolania','quad',330,21,3.8,22,66,[1,2],['chaud','humide','cristal'],1.15,2.4,2.1,L(6,ecaille=[3,6]),tier=2,tailhit=True,swim=True,cri=['cri_quad',.7,-1],coup='bite',grippe=True,rive=True,regime='herbi',f=True,fam=['lagon','jungle','marais'])
# kaprosuchus : crocodile coureur a defenses de sanglier, galope et percute defenses en avant
cr('kaprosuchus','Kaprosuchus','quad',170,25,10.0,42,72,[1,3],['chaud','sec'],1.35,2.6,1.2,L(5,croc=[2,4],ecaille=[1,2]),tier=2,charge=True,cri=['cri_siffle',.95,3],coup='bite',saigne=True,projette=True,meute=True,regime='carni',fam=['savane','oasis','badlands'])
# postosuchus : machoires de tyrannosaure, guette puis saisit et secoue
cr('postosuchus','Postosuchus','quad',290,32,8.6,42,112,[1,2],['sec','chaud'],1.65,3.0,1.4,L(7,croc=[1,3],ecaille=[1,3]),tier=3)
# megalania : morsure venimeuse, piste sa proie blessee a l'odeur
cr('megalania','Mégalania','quad',180,22,8.0,40,66,[1,2],['chaud','sec'],1.00,2.6,1.3,L(5,croc=[1,2],ecaille=[1,2]),tier=2,f=True)
# sarcosuchus : embuscade depuis l'eau, saisit et entraine vers le fond (tonneau de la mort)
cr('sarcosuchus','Sarcosuchus','quad',560,50,7.6,38,215,[1,2],['humide','chaud'],1.30,3.9,1.6,L(11,croc=[3,6],ecaille=[3,6]),tier=4,swim=True)
# deinosuchus : embuscade, broyeur ; brise les murs de bois, tonneau de la mort
cr('deinosuchus','Deinosuchus','quad',1000,70,7.4,40,430,[1,1],['humide','tempere','chaud'],1.55,4.2,1.8,L(16,croc=[4,8],ecaille=[5,9],ambre=[0,1]),tier=5,swim=True)
