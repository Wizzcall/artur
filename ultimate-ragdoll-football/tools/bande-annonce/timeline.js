/* n plan · e stade · d durée · o départ dans le plan · tr raccord d'entrée · mb flou de mouvement
   x texte, k genre (t titre de mode, m mot, p phrase), s sous-titre, c couleur, fin = disparition */
const OR='#ff9a3c',CY='#4fd8ff',VE='#7dff9e';
const TL={h:[
{n:'rond',sc:'0 - 0',d:4,tr:'noir',td:1.4,x:'UN BALLON.',k:'p',at:1.2},{n:'face',d:3,tr:'fondu',td:.7,x:'DIX JOUEURS.',k:'p',at:.5},{n:'duel',d:3,tr:'fondu',td:.6,x:'UNE SEULE RÈGLE.',k:'p',at:.5},{n:'noir',d:2,x:'GAGNER.',k:'t0',at:.35},
{n:'crochet',e:'Nova',o:.2,d:2,tr:'flash',mb:1,x:'DRIBBLE'},{n:'petitpont',d:1,mb:1,tr:'zoom'},{n:'roulette',d:2,mb:1},{n:'tacle',o:.6,d:2,mb:1,tr:'zoom',x:'TACLE'},{n:'frappe',o:.05,d:1.5,mb:1,tr:'zoom',x:'FRAPPE'},{n:'plongeon',d:1.5,mb:1,x:'ARRÊTE'},
{n:'retourne',o:.4,d:2,mb:1,tr:'flash',x:'SUPER RETOURNÉ',c:OR},{n:'eclair',d:2,mb:1,tr:'zoom',x:'ULTRA VITESSE',c:CY},{n:'rempart',d:2,mb:1,tr:'zoom',x:'SUPER DÉFENSEUR',c:VE},
{n:'cNova',d:3,tr:'flash',x:'5 CONTRE 5',k:'t',s:'JUSQU\'À 10 JOUEURS'},{n:'nations',d:4,tr:'fondu',td:.4,x:'32 NATIONS',at:.9},{n:'passe',d:1.5,mb:1,tr:'zoom'},{n:'filetB',d:1.5,mb:1},
{n:'dix7',d:3,tr:'noir',td:.6,x:'TU AS 17 ANS.',k:'p',at:.7},{n:'cCareer',d:3,tr:'flash',x:'CARRIÈRE PRO',k:'t',s:'ÉCRIS TON HISTOIRE'},{n:'marche1',d:1,x:'DIVISION 3',at:.02},{n:'marche2',d:1,x:'DIVISION 2',at:.02},{n:'marche3',d:1,x:'DIVISION 1',at:.02},{n:'marche4',d:1,x:'EN SÉLECTION',at:.02},{n:'vol',e:'Volcano',o:.15,d:2,mb:1,tr:'zoom',x:'ACTIONS DÉCISIVES'},
{n:'cClub',d:3,tr:'flash',x:'CLUB DE PROS',k:'t',s:'CRÉE TON ÉQUIPE'},{n:'club',d:2,tr:'fondu',td:.3},{n:'vingt',d:2,x:'20 MEMBRES',at:.1},{n:'coupe',d:3,o:.1,tr:'fondu',td:.4,x:'COUPE DU WEEK-END',at:.8},
{n:'cTrain',d:2,tr:'flash',x:'ENTRAÎNEMENT',k:'t',s:'PROGRESSE'},{n:'faceaubut',d:3,mb:1,tr:'zoom',x:'FACE AU BUT',fin:2.0},{n:'construit',d:3,tr:'zoom',x:'CRÉE TON PARCOURS'},{n:'anneau',d:2,mb:1},
{n:'looks',d:4,tr:'flash',x:'TON STYLE'},{n:'pluie',d:1,mb:1,tr:'zoom',x:'PLUIE',at:.02},{n:'neige',d:1.5,mb:1,x:'NEIGE',at:.02},{n:'orage',d:1.5,mb:1,x:'ORAGE',at:.02},{n:'carton',d:2,tr:'zoom',x:'L\'ARBITRE VOIT TOUT'},{n:'rang',d:2,tr:'flash',x:'100 NIVEAUX',at:.05},
{n:'minute',d:3,tr:'noir',td:.8,sc:'2 - 2',x:'DERNIÈRE MINUTE.',k:'p',at:.7},{n:'souffle',d:2.5,tr:'fondu',td:.7,sc:'2 - 2'},{n:'derniere',d:2.5,tr:'fondu',td:.4,mb:1},{n:'suivi',o:.1,d:2,mb:1},
{n:'filetD',d:1.5,sc:'3 - 2',tr:'flash',mb:1},{n:'retourne',o:1.35,d:.5,mb:1},{n:'neige',o:.45,d:.5,mb:1},{n:'eclair',o:.8,d:.5,mb:1},{n:'plongeon',o:.4,d:.5,mb:1},{n:'rempart',o:.6,d:.5,mb:1},{n:'joie',o:1.2,d:2,tr:'fondu',td:.2,mb:1},{n:'groupe',d:2,tr:'fondu',td:.4},
{n:'affiche',d:8,tr:'fondu',td:.9}],
v:[{n:'duel',sc:'0 - 0',o:.5,d:2,tr:'noir',td:.3,x:'UNE SEULE RÈGLE.',k:'p',at:.15},{n:'noir',d:1,x:'GAGNER.',k:'t0',at:.1},
{n:'crochet',e:'Nova',o:.3,d:1.5,tr:'flash',mb:1,x:'DRIBBLE'},{n:'tacle',o:.7,d:1.5,mb:1,tr:'zoom',x:'TACLE'},{n:'frappe',o:.1,d:1,mb:1,tr:'zoom',x:'FRAPPE'},{n:'plongeon',d:1,mb:1,x:'ARRÊTE'},
{n:'retourne',o:.8,d:1.5,mb:1,tr:'flash',x:'SUPER RETOURNÉ',xv:'SUPER|RETOURNÉ',c:OR},{n:'eclair',o:.3,d:1.5,mb:1,tr:'zoom',x:'ULTRA VITESSE',xv:'ULTRA|VITESSE',c:CY},{n:'rempart',o:.3,d:1.5,mb:1,tr:'zoom',x:'SUPER DÉFENSEUR',xv:'SUPER|DÉFENSEUR',c:VE},{n:'roulette',o:.15,d:1.5,mb:1},
{n:'cNova',d:2,tr:'flash',x:'5 CONTRE 5',xv:'5 CONTRE 5',k:'t',s:'JUSQU\'À 10 JOUEURS'},{n:'nations',o:.6,d:2,tr:'zoom',x:'32 NATIONS',at:.2},
{n:'cCareer',d:2,tr:'flash',x:'CARRIÈRE PRO',xv:'CARRIÈRE|PRO',k:'t',s:'ÉCRIS TON HISTOIRE'},{n:'marche1',d:1,x:'DIVISION 3',at:.02},{n:'marche2',d:1,x:'DIVISION 2',at:.02},{n:'marche3',d:1,x:'DIVISION 1',at:.02},{n:'marche4',d:1,x:'EN SÉLECTION',at:.02},
{n:'cClub',d:2,tr:'flash',x:'CLUB DE PROS',xv:'CLUB|DE PROS',k:'t',s:'CRÉE TON ÉQUIPE'},{n:'club',o:.4,d:1.5,tr:'fondu',td:.2},{n:'coupe',o:.5,d:2.5,tr:'fondu',td:.3,x:'COUPE DU WEEK-END',xv:'COUPE|DU WEEK-END',at:.4},
{n:'cTrain',d:1.5,tr:'flash',x:'ENTRAÎNEMENT',k:'t',s:'PROGRESSE'},{n:'construit',o:.6,d:2,tr:'zoom',x:'CRÉE TON PARCOURS',xv:'CRÉE|TON PARCOURS'},{n:'anneau',d:1.5,mb:1},
{n:'looks',d:4,tr:'flash',x:'TON STYLE'},{n:'carton',o:.2,d:1.5,tr:'zoom',x:'L\'ARBITRE VOIT TOUT',xv:'L\'ARBITRE|VOIT TOUT'},{n:'orage',d:1.5,mb:1,tr:'zoom'},
{n:'souffle',o:.2,d:2,tr:'noir',td:.4,x:'DERNIÈRE MINUTE.',xv:'DERNIÈRE|MINUTE.',k:'p',at:.3,sc:'2 - 2'},{n:'derniere',o:.6,d:1.5,tr:'fondu',td:.2,mb:1},{n:'suivi',o:.6,d:1.5,mb:1},
{n:'filetD',d:1.5,sc:'3 - 2',tr:'flash',mb:1},{n:'joie',o:1.2,d:1.5,tr:'fondu',td:.2,mb:1},{n:'affiche',d:5.5,tr:'fondu',td:.6}]};
if(typeof module!='undefined')module.exports=TL;
