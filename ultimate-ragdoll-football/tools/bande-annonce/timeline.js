/* n: plan · d: durée · o: instant de départ dans le plan · x: texte · p: position du texte ('b' bas, 'c' centre, 'G' gros mot) */
const TL={h:[
{n:'vestiaire',d:4.8,x:'17 ANS.',a:1.9,px:.72,py:.47,s:120},{n:'regard',d:2.4,x:'UN PETIT CLUB.',a:.35,px:.745,py:.52,s:92},{n:'entree',d:4.8,x:'PERSONNE NE|CONNAÎT TON NOM.',a:2.5,px:.71,py:.44,s:84},
{n:'controle',d:1.2},{n:'course',d:2.4},{n:'crochet',d:2.4,x:'DRIBBLE.',a:.95,p:'G'},{n:'tacle',d:3.6},
{n:'volcan',d:1.2},{n:'frappe',d:1.2,x:'FRAPPE.',a:.5,p:'G'},{n:'colisee',d:1.2},{n:'plongeon',d:1.2},{n:'toit',d:1.2},{n:'envol',d:1.2},{n:'palais',d:1.2},{n:'vol',d:1.8},{n:'filet',d:1.8,x:'DOMINE.',a:.25,p:'G'},
{n:'minute',d:2.4,x:'DERNIÈRE MINUTE.',a:.5,px:.7,py:.33,s:92},{n:'souffle',d:2.4,x:'UNE SEULE FRAPPE.',a:.7,px:.745,py:.52,s:84},{n:'derniere',d:2.4},{n:'noir',d:1.2},{n:'titre',d:6}],
v:[{n:'tacle',o:.6,d:1.8},{n:'regard',d:1.8,x:'17 ANS.',a:.2},{n:'entree',o:1,d:2.4,x:'UN PETIT CLUB.',a:.5},{n:'course',o:.4,d:1.2},{n:'crochet',o:.45,d:1.8,x:'DRIBBLE.',a:.5,p:'G'},
{n:'volcan',d:.6},{n:'frappe',d:1.2,x:'FRAPPE.',a:.5,p:'G'},{n:'colisee',d:.6},{n:'toit',d:.6},{n:'palais',d:.6},{n:'vol',o:.6,d:1.2},{n:'filet',d:1.2,x:'DOMINE.',a:.25,p:'G'},
{n:'souffle',o:.3,d:1.8,x:'UNE SEULE FRAPPE.',a:.3},{n:'derniere',d:2.4},{n:'noir',d:.6},{n:'titre',d:4.2}]};
if(typeof module!='undefined')module.exports=TL;
