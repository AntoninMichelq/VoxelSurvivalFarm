"""Cris des especes : famille d'enregistrements, puis hauteur selon la taille (petite bete = cri aigu). Execute par data.py apres les creatures.
Chaque ligne : son -> (taille pour laquelle l'enregistrement est juste, especes). Le volume reste celui de la fiche de l'espece."""
CRIS={
'cri_trex':(3.1,'tyrannosaure giganotosaure carcharodontosaure tarbosaure acrocanthosaure spinosaure yutyrannus'),
'cri_grand':(2.3,'carnotaure allosaure baryonyx cryolophosaure irritator monolophosaure ceratosaure megalosaure majungasaure suchomimus concavenator albertosaure gorgosaure'),
'cri_raptor':(1.15,'velociraptor dilophosaure utahraptor troodon guanlong deinonychus austroraptor masiakasaure titanis'),
'cri_petit':(.6,'compsognathe microraptor archaeopteryx sinosauropteryx mononykus dryosaure leaellynasaure caudipteryx yi halszkaraptor coelophysis heterodontosaure confuciusornis'),
'chevrote':(1.4,'oviraptor gallimimus struthiomimus pachycephalosaure stygimoloch dracorex protoceratops'),
'cri_hadro':(2.4,'parasaurolophus corythosaure tsintaosaure maiasaure iguanodon lambeosaure edmontosaure ouranosaure olorotitan megaloceros'),
'cri_corne':(2.1,'triceratops styracosaure centrosaure pachyrhinosaure kosmoceratops torosaure einiosaure nasutoceratops rhinoceros_laineux estemmenosuchus moschops entelodonte lystrosaure'),
'cri_cuirasse':(1.7,'stegosaure ankylosaure huayangosaure kentrosaure tuojiangosaure gastonia euoplocephale sauropelta glyptodon scutosaure meiolania edaphosaure'),
'cri_sauropode':(3.8,'brachiosaure plateosaure amargasaure shunosaure camarasaure diplodocus apatosaure argentinosaure therizinosaure deinocheirus gigantoraptor'),
'cri_croco':(1.5,'dimetrodon kaprosuchus postosuchus megalania sarcosuchus deinosuchus'),
'cri_fauve':(1.36,'smilodon inostrancevia'),'cri_loup':(1.34,'loup'),'cri_ours':(1.78,'ours_cavernes'),'cri_mammouth':(3.8,'mammouth'),
'cri_vol':(4.5,'pteranodon quetzalcoatlus dimorphodon rhamphorhynchus nyctosaure tapejara dsungariptere hatzegopteryx'),
'cri_mer':(8,'plesiosaure mosasaure elasmosaure dunkleosteus tylosaure liopleurodon kronosaure megalodon requin requin_marteau helicoprion'),
'cri_baleine':(9,'basilosaure ichthyosaure archelon raie_manta'),
'cri_serpent':(.7,'cobra titanoboa serpent_corail murene lezard cameleon salamandre tortue'),'cri_grenouille':(.25,'grenouille axolotl'),
'cri_insecte':(.5,'araignee scorpion arthropleura scarabee crabe anomalocaris'),'cri_libellule':(1.1,'meganeura'),
'cri_mouette':(1.2,'mouette aigle vautour paon'),'cri_corbeau':(1.1,'corbeau heron pelican macareux flamant'),'cri_chouette':(1,'chouette'),'cri_canard':(1,'canard'),
}
_ALIAS={'titanoboa':.62} # fine mais enorme : la hauteur du corps trompe
_vus=set()
for son,(ref,l) in CRIS.items():
    for i,k in enumerate(l.split()):
        t=C[k].get('h') or C[k].get('len') or 1; h=min(1.55,max(.62,(ref/t)**.38)) # deux voisines de meme taille different un peu
        C[k]['cri']=[son,round(_ALIAS.get(k,h*(1,.95,1.05,.98,1.03)[i%5]),2),C[k]['cri'][2]]; _vus.add(k)
for k in ('anguille','raie_pastenague','calmar'): C[k]['cri']=[] # muets dans la nature
print('cris non classes :',[k for k in C if C[k].get('cri') and k not in _vus and C[k]['cri'][0] not in ('oiseau_2','dodo')])
