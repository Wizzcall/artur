# Clubs inspirés du vrai football : villes et couleurs, noms et écussons originaux.
# id | nom | sigle | couleur 1 | couleur 2 | motif | symbole | short (1/2/b/n) | forme de l'écusson
L=[]
def ligue(id,nom,drapeau,txt):
    c=[]
    for l in txt.strip().split('\n'):
        a=[x.strip() for x in l.split('|')];c.append(dict(id=id+a[1],nom=a[0],sigle=a[1],c1=a[2],c2=a[3],motif=a[4],sym=a[5],short=a[6]))
    for i,k in enumerate(c):k['forme']=i%6
    L.append(dict(id=id,nom=nom,pays=drapeau,clubs=c))
ligue('FR1','FRANCE ÉLITE','FR','''PARIS|PAR|0b1d4a|d3122f|centre|💎|1
MARSEILLE|MAR|f4f7fa|2aa6dd|manches|☀|b
LYON|LYO|f4f4f6|1b3f94|poitrine|🦁|b
MONACO|MCO|e01a2b|ffffff|diagonale|👑|b
LILLE|LIL|d01f2e|1d2550|uni|🐕|2
LENS|LEN|f2c012|d2121e|centre|⛏|n
RENNES|REN|d5101c|111111|epaules|🌊|n
NICE|NIC|c8102e|111111|rayures|🦅|n
STRASBOURG|STR|1573c4|ffffff|uni|🕊|b
NANTES|NAN|f6d50f|0a7a3b|manches|⛵|2
TOULOUSE|TOU|54308c|ffffff|centre|🚀|1
BREST|BRE|d8141f|ffffff|uni|⚓|b
LORIENT|LOR|f0701c|111111|uni|🐟|n
ANGERS|ANG|111111|ffffff|rayures|🏰|n
AUXERRE|AUX|f5f6f8|1c4c9c|poitrine|🍇|b
METZ|MET|7a1230|ffffff|uni|🐉|b
LE HAVRE|HAV|7fc1e8|14284f|moitie|🚢|2
PARIS SUD|PSU|14224a|5bb4e5|diagonale|🚄|1''')
ligue('FR2','FRANCE 2','FR','''SAINT-ÉTIENNE|STE|0a8a45|ffffff|uni|🌲|b
SAINT-OUEN ROUGE|SOR|0d6b3c|ffffff|moitie|⭐|b
MONTPELLIER|MTP|1a2b5c|ee7623|poitrine|🏇|1
REIMS|REI|d3142a|ffffff|manches|🥂|b
BORDEAUX|BOR|14213d|ffffff|chevron|🌙|1
GUINGAMP|GUI|c8102e|111111|uni|🐺|n
BASTIA|BAS|1c56b0|ffffff|uni|⛰|b
CAEN|CAE|1c3f8f|d8182a|rayures|🛡|1
TROYES|TRO|1d57a6|ffffff|uni|🏹|b
GRENOBLE|GRE|1f3f94|ffffff|cerceaux|🏔|b
ANNECY|ANN|d61f2c|ffffff|moitie|🦢|b
AMIENS|AMI|f5f6f8|111111|epaules|🦄|n
RODEZ|ROD|b3132b|e8b923|uni|🐂|1
LAVAL|LAV|f07b12|111111|uni|🐅|n
DUNKERQUE|DUN|1e5aa8|ffffff|centre|🌊|b
CLERMONT|CLE|c51230|1b3a78|moitie|🌋|2
PAU|PAU|f2cc18|1a3c8b|poitrine|👑|2
NANCY|NCY|f5f5f7|c8102e|uni|🌹|2
LE MANS|LMA|c8102e|f0c419|uni|🏎|1
BOULOGNE|BOU|c9152b|111111|rayures|🎣|n''')
ligue('ANG','ANGLETERRE','GB','''MANCHESTER ROUGE|MRO|c8141e|111111|uni|🔥|b
MANCHESTER CIEL|MCI|7dbde8|14284f|uni|🐝|b
LIVERPOOL ROUGE|LRO|c00f20|f3c948|uni|🐦|1
LIVERPOOL BLEU|LBL|1548a8|ffffff|uni|🏰|b
LONDRES NORD|LNO|d8121f|ffffff|manches|🎯|b
LONDRES BLEU|LBU|1440a4|ffffff|uni|🦁|1
LONDRES BLANC|LBC|f5f6f8|14204a|uni|🐓|2
LONDRES EST|LES|6d1530|7fbfe6|manches|🔨|b
LONDRES SUD|LSU|1b458f|c4122e|rayures|🦅|1
LONDRES OUEST|LOU|f5f5f7|111111|uni|🌉|n
NEWCASTLE|NEW|111111|ffffff|rayures|🐎|n
BIRMINGHAM|BIR|6b1430|8fc4ea|manches|🦁|b
NOTTINGHAM|NOT|d5111d|ffffff|uni|🌳|b
BRIGHTON|BRI|1455b8|ffffff|rayures|🕊|1
BRENTFORD|BRF|d61322|ffffff|rayures|🐝|n
BOURNEMOUTH|BMO|c70f1f|111111|rayures|🍒|n
WOLVERHAMPTON|WOL|f0a51c|111111|uni|🐺|n
LEEDS|LEE|f5f6f8|1d3f8c|uni|🌹|b
LEICESTER|LEI|1a4fae|f0c040|uni|🦊|b
SOUTHAMPTON|SOU|d4141f|ffffff|rayures|🌳|n''')
ligue('ESP','ESPAGNE','ES','''MADRID BLANC|MBL|f7f7fa|c9a13a|uni|👑|b
MADRID ROUGE|MRG|c8142c|ffffff|rayures|🐻|2x1d3c8c
BARCELONE|BAR|a11238|1a3a86|rayures|🌞|2
BARCELONE BLEU|BBL|1d6fbe|ffffff|rayures|🦜|b
SÉVILLE ROUGE|SRO|f6f6f8|cf1427|uni|🎸|b
SÉVILLE VERT|SVE|0b8b4a|ffffff|rayures|🌿|b
VALENCE|VAL|f6f6f8|111111|manches|🦇|n
VILLARREAL|VIL|f7dd1a|1a4a95|uni|⛵|1
BILBAO|BIL|d3111f|ffffff|rayures|🦁|n
SAINT-SÉBASTIEN|SSE|1552ad|ffffff|rayures|🐚|b
VIGO|VIG|8cc7ea|d01830|uni|🐙|b
GRENADE|GRA|c4152a|ffffff|cerceaux|🏰|2x1d3c8c
MAJORQUE|MAJ|d21126|111111|uni|🏝|n
PAMPELUNE|PAM|c10f26|15224c|uni|🐂|2
GÉRONE|GIR|d4142a|ffffff|rayures|🏹|b
GETAFE|GET|1450a4|ffffff|uni|✈|1
VITORIA|VIT|1a4fb4|ffffff|rayures|🦊|1
MADRID VALLÉE|MVA|f5f5f7|d7192a|diagonale|⚡|b
LAS PALMAS|LPA|f5d41c|1e4fa8|uni|🌴|2
VALLADOLID|VAD|6a2a86|ffffff|rayures|🍷|b''')
ligue('ITA','ITALIE','IT','''TURIN BLANC-NOIR|TBN|111111|ffffff|rayures|🦓|b
TURIN GRENAT|TGR|7a1426|ffffff|uni|🐂|b
MILAN ROUGE|MIR|c3111f|111111|rayures|🔥|b
MILAN BLEU|MIB|1447a6|111111|rayures|🌟|n
ROME ROUGE|RRO|8a1226|f0a81e|uni|🐺|b
ROME CIEL|RCI|87c4ea|ffffff|uni|🦅|b
NAPLES|NAP|1a93d8|ffffff|uni|🌋|b
FLORENCE|FLO|5a2a88|ffffff|uni|🌷|1
BERGAME|BGA|1a4a9c|111111|rayures|🏃|n
BOLOGNE|BOL|a6142a|1a2f63|rayures|🗼|b
GÊNES ROUGE|GRO|b3122a|16264e|moitie|⚓|2
GÊNES BLEU|GBL|1b56a8|ffffff|poitrine|⛵|b
VÉRONE|VER|f3cd1c|1c3f8e|uni|💛|2
UDINE|UDI|f4f4f6|111111|rayures|🦌|n
CAGLIARI|CAG|a81430|1b2f66|moitie|⛰|2
PARME|PRM|f3d21c|1c3f94|poitrine|🧀|2
LECCE|LEC|f3cc1a|d3142a|rayures|☀|2x1c3f94
CÔME|COM|1a4da2|ffffff|uni|🏞|1
PALERME|PAL|f0a4bf|111111|uni|🦅|n
VENISE|VEN|e8701e|0c6b42|poitrine|🦁|n''')
ligue('ALL','ALLEMAGNE','DE','''MUNICH ROUGE|MUR|d3111f|ffffff|uni|🏔|1
DORTMUND|DOR|f8dc12|111111|manches|🐝|n
LEVERKUSEN|LEV|111111|e01b26|centre|🦁|n
LEIPZIG|LPZ|f5f6f8|d6182c|epaules|🐂|2
FRANCFORT|FRA|111111|e01b26|epaules|🦅|n
STUTTGART|STU|f5f5f7|d8171f|poitrine|🐎|b
BERLIN BLEU|BEB|1553ab|ffffff|rayures|🐻|b
BERLIN FER|BEF|d2141f|f3cc1a|uni|⚙|b
BRÊME|BRM|0f8a50|ffffff|uni|🗝|b
HAMBOURG|HAM|f5f6f8|1a4c9e|uni|🚢|2xc8142a
HAMBOURG BRUN|HBR|5c3a22|ffffff|uni|💀|1
GELSENKIRCHEN|GEL|1450a8|ffffff|uni|⛏|b
MÖNCHENGLADBACH|MGB|f5f6f8|111111|uni|🐴|b
COLOGNE|COL|d4141f|ffffff|manches|🐐|b
FRIBOURG|FRI|cf1420|111111|uni|🌲|n
MAYENCE|MAY|cc1524|ffffff|uni|🎭|b
WOLFSBOURG|WOB|66b32e|ffffff|uni|🐺|b
AUGSBOURG|AUG|f4f4f6|b8172c|centre|🌲|b''')
ligue('EUR','EUROPE','EU','''LISBONNE ROUGE|LIR|d3121f|ffffff|uni|🦅|b
LISBONNE VERT|LIV|0b8a4c|ffffff|cerceaux|🦁|n
PORTO|POR|1b56b0|ffffff|rayures|🐉|1
AMSTERDAM|AMS|f6f6f8|d3121f|centre|⚔|b
EINDHOVEN|EIN|d3121f|ffffff|rayures|💡|b
ROTTERDAM|ROT|d3121f|ffffff|moitie|🌉|n
BRUGES|BRU|1450a4|111111|rayures|🐻|n
BRUXELLES|BXL|5a2a86|ffffff|uni|🌸|b
GLASGOW VERT|GLV|0b8a4c|ffffff|cerceaux|🍀|b
GLASGOW BLEU|GLB|1450b0|ffffff|uni|🦁|b
ISTANBUL LION|ILI|a8142a|f3a81c|moitie|🦁|n
ISTANBUL CANARI|ICA|14285c|f4dc1c|rayures|🐦|b
ISTANBUL NOIR|INO|111111|ffffff|rayures|🦅|b
ATHÈNES|ATH|0c8a4a|ffffff|uni|🍀|b
LE PIRÉE|PIR|d0141f|ffffff|rayures|🌿|b
DONETSK|DON|ee7a1a|111111|rayures|🔨|n
BELGRADE ROUGE|BEL|d0141f|ffffff|rayures|⭐|1
SALZBOURG|SAL|f5f5f7|d0141f|uni|🎻|2''')
ligue('MON','MONDE','MO','''CASABLANCA ROUGE|CRO|d0111f|ffffff|uni|🦅|1
CASABLANCA VERT|CVE|0b8a48|ffffff|uni|🦅|b
RABAT|RAB|14141a|ffffff|rayures|🏰|n
ALGER VERT|ALV|0c8a48|d3121f|manches|🌟|2
ALGER ROUGE|ALR|c8111f|111111|rayures|🌙|n
KABYLIE|KAB|f4d61c|0c8a48|uni|🦁|1
TUNIS ROUGE-OR|TRO|d3121f|f4cc1a|rayures|🐺|n
TUNIS ROUGE|TRB|d3121f|ffffff|rayures|🦁|b
LE CAIRE ROUGE|CAI|cf111f|ffffff|uni|🦅|b
LE CAIRE BLANC|CAB|f5f5f7|d3121f|poitrine|🏹|b
RIYAD BLEU|RIB|1455b4|ffffff|uni|🌙|b
RIYAD JAUNE|RIJ|f4d01c|1a3f94|uni|🌞|2
DJEDDAH|DJE|f2c81c|111111|rayures|🐅|n
MIAMI ROSE|MIA|f4a8c4|111111|uni|🦩|1
LOS ANGELES|LAN|111111|c8a65a|uni|🎬|1
RIO ROUGE-NOIR|RIR|c8111f|111111|cerceaux|🦅|b
SAO PAULO VERT|SPV|0a6b3c|ffffff|uni|🌴|b
SANTOS|SAN|f5f5f7|111111|uni|🐳|b
BUENOS AIRES BLEU|BAB|14306e|f4c81a|poitrine|🚢|1
BUENOS AIRES ROUGE|BAR|f5f5f7|d3121f|diagonale|🐔|n''')
if __name__=='__main__':
    ids=[c['id'] for l in L for c in l['clubs']];print(len(ids),len(set(ids)),[ (l['id'],len(l['clubs'])) for l in L]);from collections import Counter;print(Counter(c['motif'] for l in L for c in l['clubs']))
