/* n plan · e stade · d durée · o départ dans le plan · x score affiché · sc tableau du stade · tr raccord d'entrée : fondu / noir / zoom / flash (sinon coupe) · mb flou de mouvement */
const TL={h:[
{n:'survol',d:3.2,tr:'noir',td:1.2,sc:'0 - 1'},{n:'tacleR',e:'Nova',o:.5,d:2.4,tr:'fondu',td:.4,mb:1,sc:'0 - 1'},{n:'filetA',d:1.6,x:'0 – 2',sc:'0 - 2',mb:1},{n:'sol',d:3.2,tr:'noir',td:.7},{n:'equipe',d:3.2,tr:'fondu',td:.7},{n:'noir',d:.8},
{n:'course',e:'Nova',o:.3,d:1.6,tr:'flash',mb:1},{n:'crochet',e:'Nova',o:.2,d:1.6,mb:1,tr:'zoom'},{n:'petitpont',d:1.6,mb:1},{n:'passe',d:1.6,mb:1,tr:'zoom'},{n:'retourne',d:2.4,mb:1},{n:'filetB',d:1.6,x:'1 – 2',sc:'1 - 2',mb:1},{n:'fete',d:2.4,tr:'fondu',td:.3,mb:1},
{n:'volcan',d:1.6,tr:'flash'},{n:'frappe',o:.1,d:1.2,mb:1},{n:'colisee',d:1.2,tr:'zoom'},{n:'plongeon',d:1.2,mb:1},{n:'tacle',o:.6,d:2.0,mb:1,tr:'zoom'},{n:'toit',d:1.2,tr:'flash'},{n:'slalom',d:1.6,mb:1},{n:'palais',d:1.2,tr:'zoom'},{n:'vol',o:.15,d:1.6,mb:1},{n:'envol',d:1.6,mb:1,tr:'flash'},
{n:'filetC',d:1.6,x:'2 – 2',sc:'2 - 2',mb:1},
{n:'minute',d:3.2,tr:'noir',td:.9},{n:'souffle',d:3.2,tr:'fondu',td:.8},{n:'derniere',d:2.4,tr:'fondu',td:.4,mb:1},{n:'suivi',d:2.4,mb:1},
{n:'filetD',d:1.6,x:'3 – 2',sc:'3 - 2',tr:'flash',mb:1},{n:'joie',d:3.2,tr:'fondu',td:.4,mb:1},{n:'groupe',d:2.4,tr:'fondu',td:.5},{n:'trophee',d:4,tr:'fondu',td:.6},
{n:'affiche',d:9.6,tr:'fondu',td:1.0}],
v:[{n:'tacleR',e:'Nova',o:.6,d:1.6,sc:'0 - 2',mb:1},{n:'sol',o:.7,d:1.6,tr:'fondu',td:.4,x:'0 – 2'},{n:'equipe',o:1,d:1.6,tr:'fondu',td:.5},
{n:'crochet',e:'Nova',o:.4,d:1.6,tr:'flash',mb:1},{n:'petitpont',o:.2,d:1.2,mb:1},{n:'retourne',o:.35,d:2.0,mb:1,tr:'zoom'},{n:'filetB',d:1.6,x:'1 – 2',sc:'1 - 2',mb:1},{n:'volcan',o:.6,d:.8,tr:'flash'},{n:'frappe',o:.2,d:1.2,mb:1},{n:'colisee',d:.8,tr:'zoom'},{n:'tacle',o:.8,d:1.2,mb:1},{n:'toit',d:.8,tr:'zoom'},{n:'filetC',d:1.6,x:'2 – 2',sc:'2 - 2',mb:1},
{n:'souffle',o:.3,d:1.6,tr:'noir',td:.6},{n:'derniere',o:.8,d:1.6,tr:'fondu',td:.3,mb:1},{n:'suivi',o:.8,d:1.6,mb:1},
{n:'filetD',d:1.6,x:'3 – 2',sc:'3 - 2',tr:'flash',mb:1},{n:'joie',o:1,d:1.6,mb:1},{n:'trophee',o:.2,d:3.2,tr:'fondu',td:.5},{n:'affiche',d:4.8,tr:'fondu',td:.8}]};
if(typeof module!='undefined')module.exports=TL;
