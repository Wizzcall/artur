/* durées en mesures (128 à la minute : 1 mesure = 1,875 s) */
const OR='#ff9a3c',CY='#4fd8ff',VE='#7dff9e',M=1.875;
const TL={h:[
{n:'tun1',sc:'0 - 0',d:3,tr:'noir',td:.6,x:'DIX JOUEURS.',k:'p',at:2.2,fin:5.2},{n:'tun2',d:1.5,tr:'fondu',td:.5},{n:'tun3',d:2,tr:'fondu',td:.5,x:'UN SEUL STADE.',k:'p',at:.5,fin:3.1},{n:'tun4',d:1.5,tr:'zoom',mb:1},
{n:'sortie',d:2,x:'À TOI DE JOUER',at:1.0},{n:'survolF',d:2,tr:'spin'},
{n:'crochet',e:'Nova',o:.2,d:1,mb:1,tr:'ballon',x:'DRIBBLE',at:.25},{n:'petitpont',d:.5,mb:1,tr:'zoom'},{n:'roulette',d:1,mb:1},{n:'tacle',o:.6,d:1,mb:1,tr:'spin',x:'TACLE'},{n:'frappe',o:.05,d:.75,mb:1,tr:'zoom',x:'FRAPPE'},{n:'plongeon',d:.75,mb:1,tr:'ballon',x:'ARRÊTE',at:.25},{n:'retourne',o:.45,d:1,mb:1,tr:'verre',x:'SUPER RETOURNÉ',c:OR},{n:'eclair',d:1,mb:1,tr:'spin',x:'ULTRA VITESSE',c:CY},{n:'rempart',d:1,mb:1,tr:'zoom',x:'SUPER DÉFENSEUR',c:VE},
{n:'cNova',d:2,tr:'verre',x:'5 CONTRE 5',k:'t',s:'JUSQU\'À 10 JOUEURS'},{n:'nations',d:2.5,o:.1,tr:'ballon',x:'32 NATIONS',at:.9},{n:'engage',d:1.5,tr:'spin',x:'COUP D\'ENVOI',at:.8},{n:'passe',d:.75,mb:1,tr:'zoom'},{n:'course',e:'Nova',d:.75,mb:1},{n:'tacleR',e:'Nova',o:.7,d:1,mb:1,tr:'spin'},{n:'carton',o:.1,d:1.25,tr:'verre',x:'L\'ARBITRE VOIT TOUT'},{n:'pluie',d:.75,mb:1,tr:'ballon',x:'PLUIE',at:.25},{n:'neige',d:.75,mb:1,tr:'zoom',x:'NEIGE',at:.05},{n:'filetB',d:.75,sc:'2 - 1',mb:1,tr:'zoom'},{n:'joie',o:1.0,d:1,mb:1},
{n:'dix7',d:2,tr:'noir',td:.6,x:'TU AS 17 ANS.',k:'p',at:.7},{n:'cCareer',d:2,tr:'spin',x:'CARRIÈRE PRO',k:'t',s:'ÉCRIS TON HISTOIRE'},{n:'controle',d:1,tr:'ballon',mb:1},{n:'choix',d:2,tr:'fondu',td:.3,x:'CHAQUE CHOIX COMPTE',at:.5},{n:'marche1',d:.75,tr:'verre',x:'DIVISION 3',at:.05},{n:'marche2',d:.75,tr:'zoom',x:'DIVISION 2',at:.05},{n:'marche3',d:.75,tr:'zoom',x:'DIVISION 1',at:.05},{n:'vol',e:'Volcano',o:.2,d:1.25,mb:1,tr:'spin',x:'ACTIONS DÉCISIVES'},{n:'marche4',d:1,tr:'ballon',x:'EN SÉLECTION',at:.25},{n:'coupeC',d:1.5,o:.05,tr:'zoom',x:'GAGNE LA COUPE',at:.9},
{n:'duelA',d:1.5,tr:'verre'},{n:'duelB',d:1,mb:1,tr:'zoom'},{n:'duelC',d:1.5},
{n:'cClub',d:2,tr:'verre',x:'CLUB DE PROS',k:'t',s:'CRÉE TON ÉQUIPE'},{n:'couleurs',d:2,tr:'spin',x:'TES COULEURS',at:.2},{n:'club',d:1.5,tr:'ballon'},{n:'vingt',d:1.75,tr:'zoom',x:'20 MEMBRES',at:.1},{n:'clPasse',d:1,mb:1,tr:'spin',x:'5 DIVISIONS',at:.25},{n:'clCroch',o:.35,d:.75,mb:1,tr:'zoom'},{n:'filetA',e:'Coliseum',d:.5,mb:1},{n:'coupe',d:2.5,o:.1,tr:'verre',x:'COUPE DU WEEK-END',at:.9},{n:'clGroupe',d:1,mb:1,tr:'fondu',td:.3},
{n:'cTrain',d:2,tr:'ballon',x:'ENTRAÎNEMENT',k:'t',s:'PROGRESSE'},{n:'faceaubut',d:1.75,mb:1,tr:'spin',x:'FACE AU BUT',fin:2.1,at:.25},{n:'frappe',e:'Academy',o:.1,d:.75,mb:1,tr:'zoom'},{n:'plongeon',e:'Academy',d:.75,mb:1},{n:'construit',d:2.25,tr:'verre',x:'CRÉE TON PARCOURS',at:.3},{n:'slalom',d:1,mb:1,tr:'zoom',x:'SLALOM'},{n:'saut',d:1,mb:1,tr:'spin'},{n:'anneau',d:1.25,mb:1,tr:'ballon'},{n:'retourne',e:'Academy',o:.5,d:1,mb:1,tr:'zoom'},{n:'rang',d:1.25,tr:'verre',x:'100 NIVEAUX',at:.05},
{n:'looks',d:2,tr:'spin',x:'TON STYLE',at:.2},{n:'c7',d:2,tr:'zoom',x:'7 STADES',k:'t',s:'À CHAQUE MODE LE SIEN'},
{n:'stN1',d:1.5,tr:'verre',fs:{i:1,n:"GRAND STADE ULTIMATE",m:"5 CONTRE 5",d:"Deux étages de tribunes, toit lumineux, écran géant suspendu"}},{n:'stN2',d:1.5,tr:'zoom',f2:1},
{n:'stC1',d:1.5,tr:'ballon',fs:{i:2,n:"LE CHAUDRON",m:"CARRIÈRE PRO",d:"Quatre tours de brique, une horloge sur chacune"}},{n:'stC2',d:1.5,tr:'zoom',f2:1},
{n:'stV1',d:1.5,tr:'spin',fs:{i:3,n:"LE VOLCAN",m:"ACTIONS DÉCISIVES",d:"Un cratère de roche et des coulées de lave"}},{n:'stV2',d:1.5,tr:'zoom',f2:1},
{n:'stR1',d:1.5,tr:'verre',fs:{i:4,n:"LE COLISÉE",m:"CHAMPIONNAT DES CLUBS",d:"Des arcades antiques, des colonnes de pierre"}},{n:'stR2',d:1.5,tr:'zoom',f2:1},
{n:'stP1',d:1.5,tr:'ballon',fs:{i:5,n:"LE PALAIS D'OR",m:"COUPE DU WEEK-END",d:"Une couronne de pointes d'or, quatre trophées géants"}},{n:'stP2',d:1.5,tr:'zoom',f2:1},
{n:'stA1',d:1.5,tr:'spin',fs:{i:6,n:"L'ACADÉMIE",m:"ENTRAÎNEMENT FACE AU BUT",d:"Un centre tout en verre, au milieu des collines"}},{n:'stA2',d:1.5,tr:'zoom',f2:1},
{n:'stT1',d:1.5,tr:'zoom',fs:{i:7,n:"LE TOIT DU MONDE",m:"PARCOURS",d:"Un terrain tout en haut d’un gratte-ciel"}},{n:'stT2',d:1.5,tr:'zoom',f2:1},
{n:'orage',d:1,mb:1,tr:'verre',x:'ORAGE',at:.25},
{n:'filetC',e:'Nova',sc:'4 - 3',d:.75,tr:'ballon',mb:1,x:'TIRS AU BUT',at:.25},{n:'plongeon',e:'Nova',sc:'4 - 4',d:.75,mb:1,tr:'zoom'},{n:'pen1',d:1.25,tr:'noir',td:.5,x:'DERNIER TIR.',k:'p',at:.5},{n:'penGk',d:1,tr:'fondu',td:.35},{n:'souffle',d:1.25,tr:'fondu',td:.4},{n:'penPied',d:.75,tr:'fondu',td:.3},{n:'penCourse',d:1.25,mb:1,tr:'fondu',td:.3},{n:'penVol',d:1,mb:1},{n:'noir',d:1},
{n:'affiche',d:6}]};
for(const c of TL.h)c.d*=M;
if(typeof module!='undefined')module.exports=TL;
