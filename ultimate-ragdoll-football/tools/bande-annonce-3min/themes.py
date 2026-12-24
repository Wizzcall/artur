"""« Le Kop » (stade électro) : morceau original, joué par de vrais instruments échantillonnés (MuseScore General, licence MIT)
et des effets CC0 (SFX Kit). Usage : python3 chanson.py h|v"""
import sys,json,subprocess,os,numpy as np,mido
from scipy.signal import butter,sosfilt,fftconvolve
from scipy.io import wavfile
F=sys.argv[1];SR=48000;BPM=128;B=60/128;BAR=1.875
SF='/usr/share/sounds/sf3/MuseScore_General_Full.sf3';SFX='../snd/sfx/package/'
TL=json.loads(subprocess.check_output(['node','-e',"console.log(JSON.stringify(require('./timeline.js')))"]))[F]
C=[];t=0
for c in TL:C.append((c['n'],t,c['d'],c.get('o',0),c));t+=c['d']
DUR=t;st=lambda n:next(a for m,a,*_ in C if m==n)
bar=lambda s:int(round(s/BAR*1e6))/1e6


LIM=[1e9];P={};S_={'lead':[],'sync':[],'chant':[],'pluck':[]};KICK=[];CLAP=[];TH=[]
def n(p,at,d,m,v=90):
    if at<LIM[0]-.01:P.setdefault(p,[]).append((at,min(d,LIM[0]-at),m,v))
def syn(p,at,d,m,v=1.):
    if at<LIM[0]-.01:S_[p].append((at,min(d,LIM[0]-at),m,v))
def kick(at,v=1.):
    if at<LIM[0]-.01:KICK.append((at,v))
def clap(at,v=1.):
    if at<LIM[0]-.01:CLAP.append((at,v))
b_=lambda q:round(st(q)/BAR*4)/4
D1=st('sortie')/BAR;D2=st('affiche')/BAR;TOT=DUR/BAR
GE,NV,DX,CC_,DU,DC,CL,CT,LO,C7,OR,TB,PN,NO=[b_(q) for q in('crochet','cNova','dix7','cCareer','duelA','duelC','cClub','cTrain','looks','c7','orage','filetC','pen1','noir')];EN=D2
# motifs : X fort, x normal, o léger ; une case = une double croche
def bat(a,kit,pat,g=1.):
    for m,s_ in pat.items():
        for i,ch in enumerate(s_):
            if ch in'Xxo':
                v={'X':122,'x':96,'o':62}[ch]*g
                if m=='K':kick(a+i/16,v/110)
                elif m=='C':clap(a+i/16,v/110)
                else:n(kit,a+i/16,.05,m,int(v))
def mel(p,a,L,tr=0,v=96,leg=.92):
    for b,d,m in L:
        for q in(m if isinstance(m,(list,tuple)) else (m,)):
            if p in S_:syn(p,a+b/4,d/4*leg,q+tr,v/100)
            else:n(p,a+b/4,d/4*leg,q+tr,v)
def acc(p,a,ch,d=1,v=70,tr=0):
    for m in ch:(syn(p,a,d*.97,m+tr,v/100) if p in S_ else n(p,a,d*.99,m+tr,v))
def coupe_(a,kit='rock'):n(kit,a,1,49,124);n(kit,a,1,57,112)
def roul(a,d,kit='rock',v0=48,v1=122,k=16):
    N_=int(round(d*k))
    for i in range(N_):n(kit,a+i/k,.04,38,int(v0+(v1-v0)*i/max(1,N_-1)))
def toms(a,kit='rock'):
    for i,m in enumerate([50,50,48,48,45,45,41,41]):n(kit,a+i/32*1,.05,m,96+i*3)
class theme:
    """un thème = un bloc musical : rien ne déborde sur le suivant"""
    def __init__(s,nom,a,e,niv=1.):s.a,s.e=a,e;TH.append((nom,a,e,niv))
    def __enter__(s):LIM[0]=s.e;return s
    def __exit__(s,*z):LIM[0]=1e9

# 1. LE TUNNEL : attente, ré mineur, cordes graves et chœur ; le motif (la ré mi fa) naît ici
with theme('Tunnel',0,D1-.11,.62):
    CH=[(38,[62,65,69]),(38,[62,65,69]),(34,[62,65,70]),(33,[61,64,69])]
    OS=[62,62,65,62,64,62,69,62,62,62,65,62,67,65,64,61]
    for a in range(8):
        r,c=CH[(a//2)%4];n('contrebasses',a,1,r-(12 if r>36 else 0)+0,76+a*4);acc('nappe',a,c,1,44+a*5)
        for q in range(2 if a<4 else 4):x=a+q/(2 if a<4 else 4);n('taiko',x,.1,41,72+a*6)
        if a>=1:
            for i in range(16):n('cordesS',a+i/16,.045,OS[i]-12-(1 if a>5 and OS[i]==62 else 0),44+a*8+(14 if i%4==0 else 0))
        if a>=4:acc('choeur',a,c,1,44+a*7)
        if a>=6:acc('choeur',a,c,1,80,12)
    mel('cors',1.5,[(0,1,57),(1,1,62),(2,1,64),(3,5,65)],0,60);mel('cors',4,[(0,1,57),(1,1,62),(2,1,64),(3,3,69),(6,2,65)],0,78);mel('cors',6,[(0,1,57),(1,1,62),(2,1,64),(3,1,65),(4,1,69),(5,1,70),(6,2,73)],0,98)
    roul(7,.88,'rock',34,118)

# le motif en majeur : entrée des joueurs et grand final
def fanfare(a,k,chant=False,tr=0):
    CH=[(38,[62,66,69]),(43,[62,67,71]),(35,[62,66,71]),(33,[61,64,69])];r,c=CH[k%4]
    ME=[[(0,.5,69),(.5,.5,69),(1,1.4,74),(2.5,.5,76),(3,1,78)],[(0,1.5,79),(1.5,.5,78),(2,1.5,76),(3.5,.5,74)],[(0,.5,74),(.5,.5,76),(1,1.4,78),(2.5,.5,76),(3,1,74)],[(0,1.5,76),(1.5,.5,74),(2,2,73)]][k%4]
    mel('trompette',a,ME,tr,116);mel('cuivres',a,ME,tr-12,112);mel('cors',a,[(0,2,c[0]),(2,2,c[1])],tr,104)
    for i in(0,1.5,2,3):n('trombones',a+i/4,.12,r+12+tr,112)
    acc('choeur',a,c,1,100,tr);acc('nappe',a,c,1,80,tr+12);n('contrebasses',a,1,r+tr,104)
    for i in range(16):n('cordesS',a+i/16,.045,[c[0],c[1],c[2],c[1]][i%4]+12+tr,86+(20 if i%4==0 else 0))
    for i,v in((0,122),(.375,100),(.5,116),(.75,104),(.875,108)):n('timbales',a+i,.1,(r if r>=36 else r+12)+tr,v)
    bat(a,'rock',{36:'X.....x.X.....x.',38:'....X.......X.xx',51:'x.x.x.x.x.x.x.x.'})
    for i in(0,.5):n('taiko',a+i,.2,41,116)
    if chant:mel('chant',a,ME,tr-12,100)
with theme('Entrée',D1,GE,1.12):
    for k in range(4):fanfare(D1+k,k)
    coupe_(D1);coupe_(D1+2);toms(GE-.25)

# 2. LES GESTES : funk de rue, basse claquée, clavinet, rythme cassé (mi mineur)
with theme('Gestes',GE,NV-.06):
    a=GE;k=0
    SL=[[(0,.4,28),(.75,.2,40),(1,.2,28),(1.5,.4,31),(2.25,.2,33),(2.5,.3,34),(3,.3,35),(3.5,.3,38)],[(0,.4,28),(.75,.2,40),(1.25,.2,40),(1.5,.4,33),(2.25,.2,31),(2.5,.4,28),(3.25,.2,26),(3.5,.3,27)]]
    CU=[[(0,.2,[64,67,71,74]),(1.75,.2,[64,67,71,74]),(2.5,.4,[66,69,73,76])],[(.5,.2,[64,67,71,74]),(3,.2,[62,66,69,73]),(3.5,.4,[64,67,71,76])]]
    SX=[[(0,.5,76),(.75,.25,79),(1,.5,81),(1.75,.25,82),(2,.75,83),(3,.5,81),(3.5,.5,79)],[(0,.75,76),(1,.25,74),(1.25,.25,76),(2,1.5,71)]]
    while a<NV-.01:
        mel('slap',a,SL[k%2],0,112,.85)
        for i,m in enumerate('x..x..x.x..x.xx.'):
            if m=='x':acc('clavinet',a+i/16,[64,67,71] if i%8<6 else [62,66,69],.04,88)
        mel('cuivres',a,CU[k%2],-12 if k%4<2 else 0,114,.7);mel('trompette',a,CU[k%2],0,104,.7)
        bat(a,'kit',{36:'X..x..x...X..x..' if k%2==0 else 'X..x..x.x.X...x.',38:'....X..o.o..X..o',42:'x.x.x.x.x.x.x.x.',46:'..............x.'},1.02);bat(a,'kit',{'K':'X.........X.....','C':'....X.......X...'},.9)
        if k>=2:mel('sax',a,SX[k%2],0,104)
        if k>=5:# les trois pouvoirs : la guitare saturée arrive
            for i in(0,.375,.625):acc('guitareG',a+i,[40,47,52],.12,116);acc('guitareD',a+i,[40,47,52],.12,116)
        if k%4==0 or k>=5:coupe_(a,'kit')
        a+=1;k+=1
    toms(NV-.25,'kit')

# 3. 5 CONTRE 5 : carnaval, batucada et fanfare (la mineur / do)
def samba(a,g=1.):
    bat(a,'kit',{'K':'X...X...X...X...',70:'xoxxxoxxxoxxxoxx',54:'..x...x...x...x.',38:'xoox.oxoxoox.oxo'},g);bat(a,'perc',{68:'x..x..x...x.x...',67:'..x...x.x..x..x.',75:'x.x..x.x.xx.x.x.',62:'x..xx..xx..xx..x',64:'..x...x...x...x.'},g)
    for i,v in((.25,112),(.75,124),(.9375,84)):n('taiko',a+i,.12,38,int(v*g))
def carna(a,k,plein=True):
    CH=[(45,[60,64,69]),(38,[62,65,69]),(43,[59,62,67]),(48,[60,64,67])];r,c=CH[k%4]
    ME=[[(0,.75,76),(.75,.75,76),(1.5,.5,74),(2,.75,72),(2.75,.75,74),(3.5,.5,76)],[(0,1.5,77),(1.5,.5,76),(2,.75,74),(2.75,1.25,69)],[(0,.75,74),(.75,.75,74),(1.5,.5,72),(2,.75,71),(2.75,.75,72),(3.5,.5,74)],[(0,1.5,76),(1.5,.5,74),(2,2,72)]][k%4]
    for b,m in((0,r),(.75,r+7),(1.5,r),(2,r),(2.75,r+7),(3.5,r+12)):n('bassE',a+b/4,.11,m-12,110)
    for i,m in enumerate('x..x..x.x..x..x.'):
        if m=='x':acc('guitareN',a+i/16,c,.06,92)
    acc('nappe',a,c,1,54)
    if plein:mel('trompette',a,ME,0,112,.8);mel('cuivres',a,ME,-12,106,.8);mel('sax',a,ME,-12,96,.8);k%2 and mel('siffl',a,[(2,.5,88),(2.5,.5,91),(3,1,93)],0,84)
with theme('5 contre 5',NV,DX-.12):
    coupe_(NV)
    for k in(0,1):samba(NV+k,.86);acc('nappe',NV+k,[57,64,69],1,60)
    for q in range(8):clap(NV+q/4,1.)
    mel('siffl',NV,[(0,.5,93),(.5,.5,93),(1,1,93),(4,.5,93),(4.5,.5,93),(5,1,93)],0,92);roul(NV+1.5,.5,'kit',60,120)
    a=NV+2;k=0
    while a<DX-.01:
        samba(a);carna(a,k,k%8!=6)
        if k%4==0:coupe_(a,'kit')
        a+=1;k+=1
    roul(DX-.5,.4,'kit',70,120)

# 4. CARRIÈRE : piano seul au vestiaire, puis hip-hop orchestral qui grandit à chaque division (do mineur → mi bémol)
CV=[(36,[60,63,67]),(32,[60,63,68]),(39,[58,63,67]),(34,[58,62,65])]
PI=[[(0,.5,72),(.5,.5,75),(1,.5,79),(1.5,1,82),(2.5,.5,80),(3,1,79)],[(0,.5,72),(.5,.5,75),(1,.5,80),(1.5,1.5,79),(3,1,75)],[(0,.5,70),(.5,.5,75),(1,.5,79),(1.5,1,82),(2.5,.5,84),(3,1,82)],[(0,1,77),(1,1,74),(2,2,70)]]
with theme('Vestiaire',DX,CC_-.06,.5):
    for k in(0,1):mel('piano',DX+k,PI[k],-12,66);acc('piano',DX+k,[CV[k][0]+12,CV[k][0]+19],1,56);acc('nappe',DX+k,CV[k][1],1,40+k*14);n('contrebasses',DX+k,1,CV[k][0],50+k*14)
with theme('Carrière',CC_,DU-.07):
    a=CC_;k=0
    n('cloches',CC_,1,60,116);n('timbales',CC_,.6,36,122);coupe_(CC_)
    while a<DU-.01:
        r,c=CV[k%4];niv=0 if k<2 else 1 if k<5 else 2 if a<DU-2.6 else 3
        mel('piano',a,PI[k%4],0,96);acc('nappe',a,c,1,60+niv*12);n('contrebasses',a,1,r if r>=34 else r+12,86+niv*6)
        for b in(0,1.5,2.75):n('basse',a+b/4,.2,r-0,116);
        bat(a,'batterie',{36:'X.....x...X..x..',38:'........X.......',39:'........X.......',42:['x.x.x.x.x.xxx.x.','x.x.xxx.x.x.xxxx'][k%2]});bat(a,'kit',{'K':'X.....x...X.....','C':'........X.......'})
        for i in range(8 if niv<2 else 16):n('cordesS',a+i/(8 if niv<2 else 16),.05,[c[0],c[1],c[2],c[1]][i%4],74+niv*14)
        if niv>=1:mel('cors',a,[(0,2,c[1]),(2,2,c[2])],-12,96+niv*6)
        if niv>=2:mel('trompette',a,PI[k%4],0,100);acc('choeur',a,c,1,96);n('taiko',a,.2,41,112);n('taiko',a+.625,.2,41,96)
        if niv==3:bat(a,'rock',{36:'X.x...x.X.x...x.',38:'....X.......X...',49:'X...............'});mel('cuivres',a,PI[k%4],-12,112);[n('timbales',a+q/4,.2,39,108) for q in range(4)]
        a+=1;k+=1
    roul(DU-.5,.42,'rock',60,124)

# 5. LE DUEL : métal, guitares saturées au galop, tempo coupé en deux (mi phrygien)
with theme('Duel',DU,DC+.225,1.1):
    for q in range(5):
        x=DU+q*.5;kick(x,1.2);coupe_(x);n('timbales',x,.4,40,122)
        if q%2:n('rock',x,.1,38,126);clap(x,1.1)
    RF=[28,28,28,29,28,28,28,31,28,28,28,34,33,31,29,27]
    for q in range(40):
        m=RF[q%16];x=DU+q/16;n('basse',x,.05,m,120);n('guitareG',x,.05,m+12,120);n('guitareD',x,.05,m+19,118);n('rock',x,.04,36,100)
        if q%2==0:n('rock',x,.05,46,92)
    for a in range(3):acc('choeur',DU+a,[52,59,64,65],1,116,12);acc('trombones',DU+a,[40,47],1,118);mel('guitareS',DU+a,[(0,1,76),(1,.5,77),(1.5,.5,76),(2,1,71),(3,.5,74),(3.5,.5,71)],0,116)
for m in(64,65,71,77):n('tremolo',DC+.25,.62,m,100)

# 6. CLUB DE PROS : rock de stade, boum boum clap, orgue et chant de tribune (la majeur)
CR_=[(33,[57,61,64]),(38,[57,62,66]),(30,[57,61,66]),(28,[56,59,64])]
CK=[[(0,1,69),(1,.5,69),(1.5,.5,71),(2,2,73)],[(0,1,74),(1,.5,73),(1.5,.5,71),(2,2,69)],[(0,1,73),(1,.5,73),(1.5,.5,71),(2,1,69),(3,1,66)],[(0,1,68),(1,1,69),(2,2,71)]]
def stomp(a,g=1.):
    for q in(0,.5):
        for z,v in((0,1.05),(.125,1.05)):kick(a+q+z,v*g);n('taiko',a+q+z,.1,41,int(118*g))
        clap(a+q+.25,1.35*g);n('rock',a+q+.25,.05,38,int(116*g))
with theme('Club de pros',CL,CT-.07,1.05):
    a=CL;k=0
    while a<CT-.01:
        r,c=CR_[k%4];stomp(a);mel('chant',a,CK[k%4],-12,115 if k<2 else 100)
        if k>=2:
            for i in range(8):n('bassE',a+i/8,.11,r if r>=28 else r+12,112)
            for b,d in((0,.33),(.375,.12),(.5,.22),(.75,.24)):acc('guitareG',a+b,[r+12,r+19,r+24],d,118);acc('guitareD',a+b,[r+12,r+19,r+24],d,118)
            acc('orgue',a,c,1,92);bat(a,'rock',{46:'x.x.x.x.x.x.x.x.',36:'X.....x.X.x.....'})
        if k>=6:mel('guitareS',a,CK[k%4],0,108);mel('trompette',a,CK[k%4],0,92)
        if k%4==2 or k==0:coupe_(a)
        if k%4==1 and k>1 or k==1:toms(a+.75)
        a+=1;k+=1

# 7. ENTRAÎNEMENT : été, guitare sèche, marimba et sifflement (do majeur)
CE=[(41,[60,65,69]),(43,[59,62,67]),(45,[60,64,69]),(36,[60,64,67])]
SF_=[[(0,.5,81),(.5,.5,79),(1,1,77),(2,.5,76),(2.5,.5,77),(3,1,79)],[(0,1.5,79),(1.5,.5,76),(2,2,74)],[(0,.5,81),(.5,.5,79),(1,1,76),(2,.5,74),(2.5,.5,76),(3,1,72)],[(0,1.5,76),(1.5,.5,74),(2,2,72)]]
def ete(a,k,niv):
    r,c=CE[k%4]
    for i,m in enumerate('x.xx.xx.x.xx.xx.'):
        if m=='x':acc('guitareA',a+i/16,[c[0]-12]+c,.09,90+(14 if i%8==0 else 0))
    for i,m in enumerate([0,1,2,1,3,2,1,2]*2):
        if '1..1..1.1..1..1.'[i]=='1' or niv>1:n('marimba',a+i/16,.06,(c+[c[0]+12])[m]+12,92)
    if niv:
        for b,m in((0,r),(1.5,r),(2,r+7),(3,r),(3.5,r+12)):n('bassE',a+b/4,.1,m-12 if m>38 else m,106)
        bat(a,'kit',{'K':'X...X...X...X...','C':'....X.......X..o',70:'oxoxoxoxoxoxoxox',46:'..x...x...x...x.'},.92);mel('siffl',a,SF_[k%4],0,104)
    if niv>1:mel('sync',a,SF_[k%4],-12,62);acc('nappe',a,c,1,64);mel('steel',a,SF_[k%4],-12,96)
with theme('Entraînement',CT,LO-.05,.95):
    a=CT;k=0
    while a<LO-.01:
        ete(a,k,0 if k<2 else 1 if k<7 else 2)
        if k in(0,2,7,11):coupe_(a,'kit')
        a+=1;k+=1
    for q in(1,3,5,7):clap(CT+q/4,.8)
    roul(CT+1.5,.5,'kit',40,100);toms(LO-.25,'kit')

# 8. TON STYLE : disco, basse à l'octave et violons (fa dièse mineur)
with theme('Style',LO,C7-.11,1.):
    for k in(0,1):
        a=LO+k;r,c=[(30,[61,66,69]),(35,[62,66,71])][k];bat(a,'kit',{'K':'X...X...X...X...',36:'X...X...X...X...',38:'....X.......X...','C':'....X.......X...',42:'x.xxx.xxx.xxx.xx',46:'..X...X...X...X.'})
        for i in range(8):n('slap',a+i/8,.055,r+(12 if i%2 else 0),110)
        for i,m in enumerate('..x..xx...x..x.x'):
            if m=='x':acc('guitareN',a+i/16,c,.04,104,12)
        mel('nappe',a,[(0,.5,85),(.5,.5,83),(1,1,81),(2,.5,78),(2.5,.5,81),(3,1,83)] if k==0 else [(0,1,86),(1,.5,85),(1.5,.5,83),(2,2,81)],0,112);mel('cuivres',a,[(0,.3,c),(2.5,.3,c)],0,110)
    coupe_(LO,'kit')

# 9. LES 7 STADES : un thème par stade, trois mesures chacun
SD=lambda k:b_('st%s1'%k)
with theme('7 stades',C7,SD('N')-.07):
    coupe_(C7);n('timbales',C7,.6,38,124)
    for k in(0,1):
        a=C7+k;acc('choeur',a,[62,65,69],1,96);acc('nappe',a,[62,65,69],1,84);n('contrebasses',a,1,38,104)
        for i in range(16):n('cordesS',a+i/16,.045,[62,65,69,65][i%4],84+k*20)
        for q in range(4):n('taiko',a+q/4,.1,41,112)
    mel('cors',C7,[(0,1,57),(1,1,62),(2,1,64),(3,2,65),(5,1,69),(6,2,73)],0,116);roul(C7+1,.9,'rock',40,124)
with theme('Grand Stade',SD('N'),SD('C')):# futuriste : trance
    for k,(r,c) in enumerate([(33,[57,60,64]),(29,[57,60,65]),(31,[59,62,67])]):
        a=SD('N')+k;bat(a,'batterie',{'K':'X...X...X...X...','C':'....X.......X...',46:'..X...X...X...X.',42:'xx.xxx.xxx.xxx.x'})
        for i in range(16):
            syn('pluck',a+i/16,.05,(c+[c[0]+12])[[0,2,3,1,2,3,1,2][i%8]]+12,1.)
            if i%4:n('basse',a+i/16,.05,r,112)
        acc('lead',a,c,1,60,12);mel('sync',a,[[(0,.75,76),(.75,.75,76),(1.5,.5,79),(2,2,84)],[(0,.75,84),(.75,.75,83),(1.5,.5,79),(2,2,81)],[(0,.75,79),(.75,.75,81),(1.5,.5,83),(2,2,86)]][k],0,104)
    coupe_(SD('N'))
with theme('Le Chaudron',SD('C'),SD('V')):# vieille fanfare de quartier, cloche de l'horloge
    a0=SD('C');[n('cloches',a0+q,.9,m,120) for q,m in((0,70),(1,65),(2,70))]
    for k,(r,c) in enumerate([(46,[58,62,65]),(51,[58,63,67]),(41,[57,60,65])]):
        a=a0+k;[n('tuba',a+q/4,.14,[r,r-5,r,r-5][q]-(12 if r>48 else 0),114) for q in range(4)];[acc('accord',a+q/4+.125,c,.07,96) for q in range(4)]
        bat(a,'kit',{36:'X.......X.......',38:'x..xx.x.x..xX.xx',49:'X...............' if k==0 else '................'});bat(a,'kit',{'C':'....X.......X...'})
        mel('trompette',a,[[(0,1,70),(1,.5,74),(1.5,.5,77),(2,1.5,82),(3.5,.5,81)],[(0,1,79),(1,.5,75),(1.5,.5,79),(2,2,77)],[(0,.5,77),(.5,.5,75),(1,.5,74),(1.5,.5,72),(2,2,70)]][k],0,112);mel('trombones',a,[[(0,1,58),(1,1,62),(2,2,65)],[(0,2,63),(2,2,67)],[(0,2,60),(2,2,58)]][k],0,102)
with theme('Le Volcan',SD('V'),SD('R'),1.05):# tribal : grands tambours, chœur grave
    a0=SD('V')
    for k in range(3):
        a=a0+k
        for i,ch in enumerate('X..x..x.X.xxX.xx'):
            if ch!='.':n('taiko',a+i/16,.1,41 if i%8==0 else 45,124 if ch=='X' else 104);ch=='X' and n('timbales',a+i/16,.2,40,120)
        bat(a,'perc',{62:'..xx..xx..xx..xx',64:'x...x...x...x...'});acc('choeur',a,[[52,59,64],[53,60,65],[50,57,62]][k],1,122);acc('trombones',a,[[40,47],[41,48],[38,45]][k],1,120);n('basse',a,.9,[28,29,26][k],122)
        mel('cors',a,[[(0,1.5,64),(1.5,.5,65),(2,2,64)],[(0,1.5,68),(1.5,.5,65),(2,2,68)],[(0,1,65),(1,1,64),(2,2,62)]][k],0,116);kick(a,1.1)
    coupe_(a0)
with theme('Le Colisée',SD('R'),SD('P')):# trompes romaines, quintes à vide, tambours de légion
    a0=SD('R');ME=[[(0,.75,69),(.75,.25,69),(1,1,74),(2,.75,69),(2.75,.25,74),(3,1,76)],[(0,1.5,77),(1.5,.5,76),(2,2,74)],[(0,.75,76),(.75,.25,74),(1,1,72),(2,2,74)]]
    for k in range(3):
        a=a0+k;mel('trompette',a,ME[k],0,116);mel('cors',a,ME[k],-5 if k==0 else -7,112);mel('cuivres',a,ME[k],-12,110);acc('nappe',a,[[62,69,74],[60,65,69],[60,67,72]][k],1,84)
        for i,ch in enumerate('X..xX...X..xX.xx'):
            if ch!='.':n('timbales',a+i/16,.12,[38,41,43][k],120 if ch=='X' else 96)
        bat(a,'rock',{38:'X.xxX.xxX.xxXxxx'},.8);n('contrebasses',a,1,[38,41,36][k],108)
    coupe_(a0)
with theme("Le Palais d'Or",SD('P'),SD('A')):# baroque et luxe : clavecin, violons, grosse basse
    a0=SD('P')
    for k,(r,c) in enumerate([(31,[62,67,70]),(27,[63,67,70]),(26,[62,66,69])]):
        a=a0+k
        for i in range(16):
            m=([c[2]+12,c[1]+12,c[0]+12,c[1]+12,c[2]+12,c[0]+24,c[2]+12,c[1]+12]*2)[i];n('clavecin',a+i/16,.055,m,112);i%2==0 and n('cordesS',a+i/16,.05,m-12,96)
        mel('nappe',a,[[(0,2,82),(2,1,81),(3,1,79)],[(0,2,79),(2,1,82),(3,1,84)],[(0,2,81),(2,2,78)]][k],0,108);n('basse',a,.4,r,120);n('basse',a+.625,.2,r,112);acc('choeur',a,c,1,88)
        bat(a,'batterie',{36:'X.........X.....',38:'........X.......',42:'x.x.xxx.x.x.xxxx'});bat(a,'kit',{'K':'X.........X.....','C':'........X.......'});n('celesta',a,.4,c[2]+24,104);n('celesta',a+.5,.4,c[1]+24,100)
    coupe_(a0)
with theme("L'Académie",SD('A'),SD('T'),.85):# matin calme : guitare sèche, flûte, cordes pincées
    a0=SD('A')
    for k,(r,c) in enumerate([(43,[59,62,67]),(48,[60,64,67]),(50,[57,62,66])]):
        a=a0+k
        for i,m in enumerate([r,c[0],c[1],c[2],c[0]+12,c[2],c[1],c[0]]):n('guitareA',a+i/8,.2,m,104)
        for q in range(4):n('pizz',a+q/4,.1,[r,c[1],r+7,c[2]][q],100)
        mel('flute',a,[[(0,1,79),(1,.5,83),(1.5,.5,81),(2,2,79)],[(0,1,84),(1,.5,83),(1.5,.5,79),(2,2,76)],[(0,.5,78),(.5,.5,81),(1,1,86),(2,2,81)]][k],0,100);acc('nappe',a,c,1,58);bat(a,'kit',{70:'..o...o...o...o.',37:'....o.......o...'})
with theme('Le Toit du Monde',SD('T'),OR-.05):# néons : synthés des années 80, caisse claire à réverbération
    a0=SD('T')
    for k,(r,c) in enumerate([(30,[61,66,69]),(26,[62,66,69]),(28,[59,64,68])]):
        a=a0+k;bat(a,'rock',{36:'X.......X.x.....',38:'....X.......X...',42:'x.x.x.x.x.x.x.x.'});bat(a,'kit',{'K':'X.......X.......','C':'....X.......X...'})
        for i in range(16):n('basse',a+i/16,.045,r+(12 if i%4==2 else 0),108);syn('pluck',a+i/16,.05,(c+[c[0]+12])[i%4]+12,.8)
        acc('lead',a,c,1,70);mel('sync',a,[[(0,1.5,78),(1.5,.5,76),(2,1,73),(3,1,76)],[(0,1.5,78),(1.5,.5,81),(2,2,78)],[(0,1,80),(1,1,83),(2,2,85)]][k],0,96)
        if k==2:[n('rock',a+.75+i/16,.06,m,118) for i,m in enumerate([50,48,45,41])]
    coupe_(a0)
# orage : orgue d'église, accord qui grince
with theme('Orage',OR,TB,1.05):
    acc('eglise',OR,[36,48,51,54,57,60],1,120);acc('choeur',OR,[60,63,66,69],1,118);n('timbales',OR,1,36,126);roul(OR+.5,.5,'rock',60,124);kick(OR,1.2);coupe_(OR)

# 10. TIRS AU BUT : tambours de guerre, puis presque rien, l'horloge, le cœur, une note qui monte
with theme('Tirs au but',TB,PN-.18,.85):
    a=TB
    while a<PN-.01:
        for i in range(16):n('cordesS',a+i/16,.045,[50,50,53,50,51,50,57,50][i%8],104);
        for i in(0,3,6,8,11,14):n('taiko',a+i/16,.1,41,116)
        acc('trombones',a,[38,45],.4,116);bat(a,'kit',{'C':'....X.......X...'});a+=1
with theme('Dernier tir',PN,NO,.45):
    a=PN;k=0
    while a<NO-.01:
        u=(a-PN)/(NO-PN);n('contrebasses',a,1,26 if k<4 else 27,58+int(42*u))
        for i in range(16):n('tremolo',a+i/16,.065,[62,63,65,66,68,69,71][min(6,k)]+(12 if u>.55 else 0),int(28+64*u))
        for q in range(4):n('kit',a+q/4,.03,76 if q%2==0 else 77,int(40+30*u))
        if k==0:mel('piano',a,[(1,1,57),(2,1,62),(3,1,64),(4,3,65)],0,56)
        if k==3:mel('piano',a,[(0,1,57),(1,1,62),(2,1,64),(3,2,63)],0,58)
        a+=1;k+=1

# 11. FINAL : le motif du tunnel revient en majeur, toute la tribune chante
with theme('Final',EN,EN+3.45,1.15):
    for k in range(4):fanfare(EN+k,k,True);[kick(EN+k+q/4,.9) for q in range(4)];stomp(EN+k,.6)
    coupe_(EN);coupe_(EN+2)
TH.append(('Signature',EN+3.45,TOT,.6))
coupe_(EN+3.5);n('timbales',EN+3.5,.6,38,118);acc('choeur',EN+3.5,[62,66,69,74],1.6,92);acc('nappe',EN+3.5,[62,66,69,74],2.3,84);n('contrebasses',EN+3.5,2.2,38,92);acc('cors',EN+3.5,[57,62,66],1.2,96)
mel('piano',EN+4,[(0,1,69),(1,1,74),(2,1,76),(3,3,78),(6,3,81)],0,82)
# ---------- instruments : (banque, programme, volume, panoramique, réverbération, coupe-bas)
I=dict(piano=(0,0,.85,0,.35,60),nappe=(0,48,.42,.1,.45,160),cordesS=(0,48,.5,-.15,.2,120),tremolo=(0,44,.5,-.2,.4,150),contrebasses=(0,43,.55,0,.25,35),cuivres=(0,61,.52,.2,.3,110),trompette=(0,56,.46,.25,.35,250),cors=(0,60,.5,-.3,.45,110),trombones=(0,57,.45,-.1,.28,70),tuba=(0,58,.6,0,.2,40),choeur=(0,52,.55,0,.5,160),guitareG=(0,30,.38,-.85,.1,80),guitareD=(0,29,.4,.85,.1,80),guitareS=(0,29,.4,.1,.35,250),guitareN=(0,27,.42,.5,.15,180),guitareA=(0,25,.6,-.3,.2,90),basse=(0,38,.6,0,.02,35),bassE=(0,33,.62,0,.02,35),slap=(0,36,.72,0,.05,38),clavinet=(0,7,.4,-.5,.1,200),sax=(0,65,.44,-.2,.25,180),siffl=(0,78,.36,.2,.4,400),marimba=(0,12,.55,.35,.25,120),steel=(0,114,.4,-.35,.3,200),orgue=(0,18,.36,-.25,.2,120),eglise=(0,19,.6,0,.5,40),accord=(0,21,.5,.3,.2,150),clavecin=(0,6,.6,.15,.25,150),celesta=(0,8,.45,-.3,.4,250),flute=(0,73,.55,.1,.4,220),pizz=(0,45,.5,.3,.3,90),cloches=(0,14,.6,-.1,.5,120),batterie=(128,25,.6,0,.1,40),kit=(128,0,.72,0,.12,38),rock=(128,16,.72,0,.18,38),perc=(128,0,.45,.2,.15,150),taiko=(0,116,.6,0,.35,35),timbales=(0,47,.7,0,.35,35))
CATD={x['id']:x['file'].split('/')[1] for x in json.load(open(SFX+'sounds.json'))['sounds']}
os.makedirs('st_'+F,exist_ok=True)
def rendu(p):
    bk,pr,*_=I[p];mid=mido.MidiFile(ticks_per_beat=960);tk=mido.MidiTrack();mid.tracks.append(tk);tk.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(BPM)))
    ch=9 if bk==128 else 0;tk.append(mido.Message('program_change',program=pr,channel=ch));rg=np.random.default_rng(len(p)*7);ev=[]
    for at,d,m,v in P[p]:
        j=0 if p in('batterie','basse')else rg.normal(0,.0025);x=max(0,at+j);v=int(np.clip(v+rg.normal(0,4),20,127));ev+= [(int(x*3840),1,m,v),(int((x+max(d,.02))*3840),0,m,0)]
    ev.sort(key=lambda e:(e[0],e[1]));l=0
    for x,on,m,v in ev:tk.append(mido.Message('note_on',note=int(m),velocity=v,channel=ch,time=x-l));l=x
    mid.save(f'st_{F}/{p}.mid');subprocess.run(['fluidsynth','-ni','-q','-g','.5','-r',str(SR),'-R','0','-C','0','-o','synth.polyphony=512','-F',f'st_{F}/{p}.wav',SF,f'st_{F}/{p}.mid'],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
from concurrent.futures import ThreadPoolExecutor
list(ThreadPoolExecutor(4).map(rendu,P))
N=int(DUR*SR);NN=N+SR*4
def hp(x,f,o=2):return sosfilt(butter(o,f,'hp',fs=SR,output='sos'),x,axis=0)
def lp(x,f,o=2):return sosfilt(butter(o,f,'lp',fs=SR,output='sos'),x,axis=0)
def fit(x):
    o=np.zeros((NN,2));x=x[:NN];o[:len(x)]=x;return o
rg=np.random.default_rng(3);L=int(2.8*SR);ir=rg.standard_normal((L,2))*np.exp(-np.arange(L)/SR*2.6)[:,None];ir[:int(.018*SR)]=0;ir=lp(hp(ir,220),5200);ir/=np.sqrt((ir**2).sum(0))
mus=np.zeros((NN,2));wet=np.zeros((NN,2));st0={}
for p in P:
    sr,x=wavfile.read(f'st_{F}/{p}.wav');x=x.astype(float)/32768;bk,pr,g,pa,rv,hpf=I[p];x=hp(fit(x),hpf)
    x/=np.sqrt((x[np.abs(x).max(1)>.004]**2).mean())+1e-9;x*=.11*g
    m=x.mean(1,keepdims=True);w=.55;x=m+(x-m)*(1+w) if abs(pa)<.6 else np.repeat(m,2,1);x*=np.array([np.cos((pa+1)*np.pi/4),np.sin((pa+1)*np.pi/4)])*1.414
    if p in('guitareG','guitareD'):x=lp(np.tanh(x*9)*.1,5200)*g*3.2
    if p=='braam':x=lp(np.tanh(x*7)*.2,1500)*1.5
    st0[p]=x;mus+=x;wet+=x*rv

# ---------- synthétiseurs et tribune
ETA=lambda m:440*2**((m-69)/12)
def joue(L,voix,det,coupe,at_,re_,seed,sin=False):
    """voix = dents de scie désaccordées, à gauche et à droite"""
    o=np.zeros((NN,2),np.float32);rg=np.random.default_rng(seed);memo={}
    for at,d,m,v in L:
        key=(m,round(d,3))
        if key not in memo:
            N_=int((d*BAR+re_)*SR);q=np.arange(N_)/SR;y=np.zeros((N_,2),np.float32)
            for z in range(voix):
                f=ETA(m)*2**(rg.uniform(-det,det)/1200);ph=(f*q+rg.random())%1;w=(2*ph-1).astype(np.float32);pa=z/(max(1,voix-1));y[:,0]+=w*np.sqrt(1-pa*.85);y[:,1]+=w*np.sqrt(.15+pa*.85)
            e=np.minimum(q/at_,1)*np.clip((N_/SR-q)/re_,0,1);y*=e[:,None]/np.sqrt(voix)
            if coupe:y=(lp(y,min(coupe,18000))*.35+lp(y,min(coupe*3,18000))*np.exp(-q/.09)[:,None]*.65)
            memo[key]=y.astype(np.float32)
        y=memo[key];i=int(at*BAR*SR);j=min(NN,i+len(y));o[i:j]+=y[:j-i]*v
    return o
def nor(x,g):return x/(np.sqrt((x[np.abs(x).max(1)>.01]**2).mean())+1e-9)*.11*g
le=nor(hp(joue(S_['lead'],7,16,3800,.004,.09,1),220),.5);sy=nor(hp(joue(S_['sync'],7,13,5200,.004,.07,2)+.5*joue([(a,d,m+12,v) for a,d,m,v in S_['sync']],5,13,6500,.004,.07,3),260),.62);pl=nor(hp(joue(S_['pluck'],3,8,1500,.002,.16,4),250),.5)
# Kop : 26 voix d'hommes qui montent vers la note, filtrées par la bouche « oh », mêlées à la vraie foule
def kopv(L,seed):
    o=np.zeros((NN,2));rg=np.random.default_rng(seed);memo={}
    for at,d,m,v in L:
        key=(m,round(d,3))
        if key not in memo:
            N_=int((d*BAR+.16)*SR);q=np.arange(N_)/SR;y=np.zeros((N_,2))
            for z in range(26):
                de=rg.uniform(0,.05);c=rg.normal(0,22);sc=1-.09*np.exp(-np.maximum(q-de,0)/.05);vib=1+.006*np.sin(2*np.pi*rg.uniform(4.5,6.2)*q+rg.random()*6);f=ETA(m)*2**(c/1200)*sc*vib;ph=(np.cumsum(f)/SR+rg.random())%1;w=(2*ph-1)*np.clip((q-de)/.05,0,1);pa=rg.random();y[:,0]+=w*np.sqrt(1-pa);y[:,1]+=w*np.sqrt(pa)
            y*=np.clip((N_/SR-q)/.16,0,1)[:,None]/5.;memo[key]=y
        y=memo[key];i=int(at*BAR*SR);j=min(NN,i+len(y));o[i:j]+=y[:j-i]*v
    bp=lambda x,a,b:sosfilt(butter(2,[a,b],'bp',fs=SR,output='sos'),x,axis=0)
    return bp(o,300,620)*1.0+bp(o,680,1050)*.8+bp(o,2200,3000)*.22+bp(o,120,300)*.35
ko=nor(kopv(S_['chant'],5),.95)
from scipy.ndimage import uniform_filter1d
sr_,fo_=wavfile.read('../snd/foule/130568.wav');fo_=fo_.astype(float)/32768;fo_=fo_.mean(1) if fo_.ndim>1 else fo_;fo_=np.interp(np.arange(int(len(fo_)*SR/sr_))*sr_/SR,np.arange(len(fo_)),fo_);fo_=np.resize(hp(fo_[int(.5*SR):int(13*SR)],250),NN)
ek=np.sqrt(uniform_filter1d((ko**2).mean(1),int(.03*SR))+1e-12);ko+=np.stack([fo_,np.roll(fo_,2300)],1)/np.sqrt((fo_**2).mean())*ek[:,None]*.55
# mains : prises réelles, quarante personnes légèrement décalées
CP=np.zeros((int(.5*SR),2));rg=np.random.default_rng(8);SM=[subprocess.run(['ffmpeg','-v','error','-i',SFX+'sounds/%s/%s.flac'%(CATD[i],i),'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout for i in('click-clap-firm','click-clap-medium','click-clap-soft')];SM=[np.frombuffer(x,'<f4').astype(float) for x in SM]
for z in range(40):
    x=SM[z%3];x=x/np.abs(x).max();r=rg.uniform(.82,1.2);x=np.interp(np.arange(0,len(x)-1,r),np.arange(len(x)),x);i=int(abs(rg.normal(0,.011))*SR);pa=rg.random();x=x[:len(CP)-i];g_=rg.uniform(.5,1);CP[i:i+len(x),0]+=x*g_*np.sqrt(1-pa);CP[i:i+len(x),1]+=x*g_*np.sqrt(pa)
CP=hp(CP,350);CP/=np.abs(CP).max();cl_=np.zeros((NN,2))
for at,v in CLAP:i=int(at*BAR*SR);j=min(NN,i+len(CP));cl_[i:j]+=CP[:j-i]*v*.5
# grosse caisse
q=np.arange(int(.42*SR))/SR;kk=np.sin(2*np.pi*np.cumsum(47+150*np.exp(-q*42)+55*np.exp(-q*12))/SR)*np.exp(-q*7.5);kk+=hp(np.random.default_rng(1).standard_normal(len(q))[:,None],2500)[:,0]*np.exp(-q*420)*.35;kk=np.tanh(kk*2.0)*.62*np.clip((q[-1]-q)/.05,0,1);ki=np.zeros(NN);duck=np.ones(NN);e=1-.78*np.exp(-np.arange(int(.42*SR))/SR/.085)
for at,v in KICK:i=int(at*BAR*SR);j=min(NN,i+len(kk));ki[i:j]+=kk[:j-i]*v;duck[i:j]=np.minimum(duck[i:j],e[:j-i])
# basse grave
sub=np.zeros(NN)
for at,d,m,v in P.get('basse',[]):
    i=int(at*BAR*SR);q=np.arange(int(min(d*BAR+.04,.7)*SR))/SR;f=ETA(m);f=f if f>38 else f*2;y=(np.sin(2*np.pi*f*q)+.35*np.tanh(3*np.sin(2*np.pi*f*q+.4)))*np.minimum(q/.004,1)*np.minimum((q[-1]-q)/.03,1);j=min(NN,i+len(y));sub[i:j]+=y[:j-i]*v/127
ro=st0['basse'];ro=lp(np.tanh(ro*9)*.16,2600)
tons=mus-st0['batterie']-st0['taiko']-st0['basse']+le+sy+pl+ro*1.1+np.tanh(sub*1.3)[:,None]*.17
wet+=sy*.28+le*.2+pl*.3+ko*.45+cl_*.3
# écho croche pointée sur le thème
ec=np.zeros((NN,2));dl=int(.75*B*SR)
for z in range(1,4):ec[dl*z:]+=(sy+pl)[:-dl*z][:,::(-1 if z%2 else 1)]*.3**z*1.4
tons+=ec
for k in range(2):wet[:,k]=fftconvolve(wet[:,k],ir[:,k])[:NN]
KT=st0['kit']+st0['rock']+st0['perc']
tons-=KT
mus=KT*.95+tons*duck[:,None]+wet*.75*(.35+.65*duck)[:,None]+st0['batterie']*1.0+st0['taiko']+ko*(.5+.5*duck)[:,None]*1.1+cl_*.62+ki[:,None]*.42
for p,x in(('lead',le),('hook',sy),('kop',ko),('mains',cl_)):st0[p]=x
gt=np.ones(NN)
for nom,a_,e_,niv in TH:
    i,j=int(a_*BAR*SR),int(min(e_*BAR,DUR)*SR);x=sosfilt(butter(2,90,'hp',fs=SR,output='sos'),mus[i:j].mean(1));e2=np.sqrt(np.convolve(x**2,np.ones(4800)/4800,'same')[::480]);r_=np.sqrt((e2[e2>.3*e2.max()]**2).mean());k=.155*niv/r_;gt[i:min(NN,int(e_*BAR*SR)+int(.1*SR))]=k;print('%-18s %6.1f s  gain %.2f'%(nom,a_*BAR,k))
gt=np.exp(np.convolve(np.pad(np.log(gt),(960,960),'edge'),np.ones(1921)/1921,'valid'));mus*=gt[:,None]
# ---------- effets
cat={x['id']:x for x in json.load(open(SFX+'sounds.json'))['sounds']}
fx=np.zeros((NN,2));amb=np.zeros((NN,2));cache={}
def snd(i):
    if i not in cache:
        r=subprocess.run(['ffmpeg','-v','error','-i',SFX+cat[i]['file'],'-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True).stdout;x=np.frombuffer(r,'<f4').reshape(-1,2).astype(float);cache[i]=x/np.abs(x).max()
    return cache[i]
def put(b,x,at,g=1):
    i=int(at*SR)
    if i<0:x=x[-i:];i=0
    x=x[:max(0,NN-i)];b[i:i+len(x)]+=x*g
def s(i,at,g=.5,sync=True):put(fx,snd(i),at-(cat[i].get('sync',{}).get('at',0) if sync else 0),g)
FO='../snd/foule/'
def reel(k,a=0,b=None):
    sr,x=wavfile.read(FO+k+'.wav');x=x.astype(float)/32768;x=x.mean(1) if x.ndim>1 else x
    x=np.interp(np.arange(int(len(x)*SR/sr))*sr/SR,np.arange(len(x)),x);x=hp(x,110)[int(a*SR):None if b is None else int(b*SR)];return x/np.sqrt((x**2).mean())*.1
MAR,AFL=reel('369419'),reel('410866');RUGIT=reel('130568',.2,14);BOUCLE=reel('113698');FAUTE=reel('189822',.15,3.4)
def boucle(x,n0,o):
    f=int(.25*SR);y=x.copy();r=np.linspace(0,1,f);y[:f]=y[:f]*np.sqrt(r)+y[-f:]*np.sqrt(1-r);y=y[:-f];return np.resize(np.roll(y,-int(o)%len(y)),n0)
def crowd(at,d,g,fi=.15,fo=.4):
    """vraies tribunes : Maracana (Rio) + Adelaide Oval, et une foule qui rugit quand l'action explose"""
    n0=int(d*SR)
    if n0<=0:return
    o=int(at*SR);A=boucle(MAR,n0,o);Bb=boucle(MAR,n0,o+11*SR);D=boucle(AFL,n0,o);y=np.stack([A+.45*D,Bb+.45*np.roll(D,1500)],1)
    if g>=.9:
        R1,R2=boucle(RUGIT,n0,0),boucle(RUGIT,n0,6*SR);G1=boucle(BOUCLE,n0,0);y+=np.stack([R1+.8*G1,R2+.8*np.roll(G1,2100)],1)*1.1
    q=np.arange(n0)/SR;y*=(np.minimum(q/fi,1)*np.clip((q[-1]-q)/fo,0,1))[:,None];put(amb,y,at,g*.8)
def faute(at,g=1):put(amb,np.stack([FAUTE,np.roll(FAUTE,500)],1)*np.clip((len(FAUTE)-np.arange(len(FAUTE)))/SR/.8,0,1)[:,None],at,g)
def coup(at,g=1):s('impact-heavy-hard',at,.55*g);s('cinematic-drum-massive',at,.55*g);s('boom-hit-strong',at,.5*g)
def but(at,g=1):s('impact-deep-hard',at,.5*g);s('boom-drop-strong',at,.42*g);s('cinematic-slam-big',at,.4*g);s('foley-fabric-slide',at+.02,.4*g)

def reel2(k,a=0,b=None,hpf=40):
    sr,x=wavfile.read(FO+k+'.wav');x=x.astype(float)/32768;x=x.mean(1) if x.ndim>1 else x;x=np.interp(np.arange(int(len(x)*SR/sr))*sr/SR,np.arange(len(x)),x);x=hp(x,hpf)[int(a*SR):None if b is None else int(b*SR)];return x/np.abs(x).max()
def st2(x,dl=600):return np.stack([x,np.roll(x,dl)],1)
def fo(x,a=.05,b=.4):
    N_=len(x);q=np.arange(N_)/SR;return x*(np.minimum(q/a,1)*np.clip((N_/SR-q)/b,0,1))[:,None]
PLUIE=reel2('380153',2,24,200);TONN=[reel2('17057',0,6),reel2('427417',0,9)]
def debut(x,s=.25):
    i=int(np.argmax(np.abs(x)>s));return x[max(0,i-int(.03*SR)):]
TONN=[debut(x) for x in TONN]
SIF=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i','/home/user/artur/ultimate-ragdoll-football/tools/sons/sources/WhistleShort.ogg','-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout,'<f4').astype(float);SIF=st2(SIF/np.abs(SIF).max(),300)
def pluie(at,d,g):x=boucle(PLUIE,int(d*SR),0);y=boucle(PLUIE,int(d*SR),5*SR);put(amb,fo(np.stack([x,y],1)/max(1e-6,np.sqrt((x**2).mean()))*.1,.3,.4),at,g)
def tonnerre(at,k,g,L=4):x=TONN[k][:int(L*SR)];put(amb,fo(st2(x,900),.002,1.5),at,g)
def coeurfx(at,g=.42):
    q=np.arange(int(.4*SR))/SR;h=np.sin(2*np.pi*np.cumsum(46+36*np.exp(-q*30))/SR)*np.exp(-q*13);h=np.stack([h,h],1);put(fx,h,at,g);put(fx,h,at+.22,g*.7)
def fin(i,at,g):x=snd(i);put(fx,x,at-len(x)/SR,g)

def bris(a):
    """verre brisé : vrais tintements, joués de plus en plus aigus et dispersés"""
    s('impact-heavy-hard',a,.55);s('cinematic-metal-big',a,.16);r=np.random.default_rng(int(a*100));x=snd('foley-glass-touch')
    for z in range(26):
        f=r.uniform(.9,3.2);y=np.stack([np.interp(np.arange(0,len(x)-1,f),np.arange(len(x)),x[:,k]) for k in(0,1)],1);p=r.random();put(fx,y*np.array([1-p*.8,.2+p*.8]),a+(0 if z<6 else .1+r.exponential(.16)),r.uniform(.1,.3)*(1.3 if z<6 else 1))
for n_,a,d,o,c in C:
    T=lambda x:a+x-o;e=a+d;x=c.get('tr');k=c.get('k')
    if x=='zoom':s('whoosh-fast-hard',a,.34)
    if x=='spin':s('whoosh-medium-hard',a,.45);s('swipe-medium-firm',a-.12,.3)
    if x=='ballon':s('whoosh-slow-hard',a,.5);s('impact-deep-firm',a,.4);s('bass-sub-drop-short',a,.3)
    if x=='verre':bris(a)
    if x=='flash' and k!='t':s('cinematic-drum-big',a,.45);s('bass-sub-drop-short',a,.4)
    if x=='fondu' and d>1.5:s('whoosh-slow-soft',a+.1,.2)
    if k=='t':# titre de mode : aspiration, choc, métal qui résonne
        s('reverse-whoosh-medium-strong',a,.5);s('cinematic-metal-massive',a,.34);s('cinematic-slam-massive',a,.5);s('boom-drop-strong',a+.02,.5);s('shimmer-short-bright',a+.5,.12);crowd(a,d,.4,.3,.3)
    elif k=='p':s('cinematic-drum-massive',a+c.get('at',0),.4);s('impact-deep-soft',a+c.get('at',0),.35)
    elif k=='t0':s('cinematic-slam-massive',a+c['at'],.75);s('cinematic-drum-massive',a+c['at'],.6);s('bass-sub-drop-long',a+c['at'],.5);fin('riser-1s-strong',e,.5);put(fx,SIF,e-.02,.3)
    elif c.get('x'):s('impact-medium-firm',a+c.get('at',.1),.24);s('digital-glitch-clear',a+c.get('at',.1),.1)
    if n_ in('rond','face','duel'):pluie(a,d+.4,.42);crowd(a,d+.3,.1,.8,.4)
    if n_=='rond':tonnerre(.1,1,.32,5)
    if n_=='face':tonnerre(a+1.6,0,.22,3)
    if n_=='crochet':s('swish-hard',T(.85),.4);s('move-spin',T(1.0),.2);crowd(a,d,.5)
    if n_=='petitpont':s('impact-light-hard',T(.35),.4);s('zip-in-hard',T(.66),.35);crowd(a,d,.6)
    if n_=='roulette':s('whoosh-medium-hard',T(.75),.4);s('swish-hard',T(1.15),.35);crowd(a,d,.6)
    if n_ in('tacle','tacleR','neige') and d>=1:q=T(1.08) if n_!='neige' else T(.53);s('swish-hard',q-.25,.35);coup(q,.95);s('whoosh-slow-hard',q+.6,.3);faute(q,1.3);crowd(a,d,.4)
    if n_ in('frappe','orage') and d>=1:q=T(.5) if n_=='frappe' else T(.4);coup(q,.95);s('whoosh-fast-hard',q+.12,.45);crowd(a,d,.4)
    if n_=='orage':tonnerre(a+.1,0,.9,2.6);pluie(a,d,.75)
    if n_=='pluie':pluie(a,d+.1,.8);[s('impact-light-soft',a+z*.2,.2) for z in range(int(d*5))]
    if n_=='neige' and d>=1:s('shimmer-short-soft',a+.05,.2)
    if n_=='plongeon' and d>=1:s('whoosh-slow-medium',a+.6,.35);s('impact-medium-hard',a+.95,.5);crowd(a,d,.6)
    if n_=='retourne' and d>=1:s('reverse-whoosh-medium-strong',T(1.45),.4);coup(T(1.45),1);s('whoosh-fast-hard',T(1.55),.45);crowd(T(.7),1.6,.95)
    if n_=='eclair' and d>=1:s('digital-power-up',T(.0),.25);coup(T(.55),.7);s('whoosh-slow-hard',T(.8),.55);s('bass-808-medium',T(.55),.4);crowd(a,d,.5)
    if n_=='rempart' and d>=1:s('reverse-whoosh-short-strong',T(.62),.45);coup(T(.62),1.1);s('cinematic-metal-big',T(.62),.35);s('whoosh-slow-medium',T(1.1),.3);crowd(a,d,.6)
    if n_ in('retourne','neige','eclair','plongeon','rempart') and d<1:coup(a+.02,.7);s('whoosh-fast-hard',a+.2,.35);crowd(a,d+.1,1)
    if n_=='nations':crowd(a,d+.3,1.0,.5,.5);[s('impact-deep-firm',a+z,.2) for z in(1,2,3) if z<d]
    if n_=='passe':s('impact-medium-hard',T(.42),.5);s('whoosh-medium-medium',T(.7),.35);crowd(a,d,.6)
    if n_=='filetB':but(a+.22,.9);crowd(a+.2,d+.6,1.1,.08,.8)
    if n_=='dix7':s('bass-rumble-long',a,.25);s('mechanical-switch-heavy',a+.2,.3)
    if n_[:6]=='marche':s('mechanical-shutter-heavy',a,.4);s('impact-heavy-firm',a,.45);crowd(a,d,.3+.25*(int(n_[-1])-1),.05,.1)
    if n_=='vol':s('impact-heavy-firm',a,.45);s('whoosh-slow-hard',a+.8,.4);crowd(a,d,.6)
    if n_ in('club','vingt'):crowd(a,d+.1,.7);[s('impact-deep-soft',a+z*B,.2) for z in range(int(d*2))]
    if n_=='vingt':s('mechanical-shutter-heavy',a+.9,.4)
    if n_ in('coupe','groupe','joie'):crowd(a,d+.3,1.15,.15,.5);s('celebration-confetti',a+.3,.3)
    if n_=='coupe':coup(T(.72),.8);s('shimmer-long-bright',T(.75),.28)
    if n_=='faceaubut':[s('impact-heavy-soft',T(.35+z*.42+.18),.42) for z in range(4)];coup(T(2.35),.8);s('impact-medium-hard',T(2.87),.4);crowd(T(2.4),.8,.6)
    if n_=='construit':[s('impact-medium-firm' if z%2 else 'foley-wood-touch',T(.1+z*.16+.2),.36) for z in range(15) if T(.3+z*.16)>a]
    if n_=='anneau':coup(T(.32),.6);s('whoosh-medium-hard',T(.6),.4);s('tone-ding-high',T(.85),.4);s('notification-success-sparkle',T(.86),.25);s('impact-heavy-hard',T(1.32),.5)
    if n_=='looks':[(s('swipe-fast-firm',a+z*B,.35),s('impact-heavy-firm',a+z*B,.34),s('mechanical-shutter-light',a+z*B,.3)) for z in range(8)];crowd(a,d,.8)
    if n_=='carton':q=T(.5);put(fx,SIF,a+.05,.42);s('foley-card-slide',q-.1,.4);coup(q,.75);faute(a+.5,1.5);crowd(a,d,.5)
    if n_=='rang':[(s('tone-step-%d'%(z+1),a+z*B,.3),s('impact-deep-firm',a+z*B,.35)) for z in range(4)];s('riser-2s-soft',a+2,.3);crowd(a,d,.8)
    if n_=='minute':s('bass-sub-drop-long',a,.5);crowd(a,d,.16,.6)
    if n_ in('minute','souffle','pen1','penGk','penPied','penCourse'):
        for z in np.arange(a+.0,e-.05,1.0):coeurfx(z)
        if n_=='souffle':crowd(a,d,.1,.3,.3)
    if n_=='derniere':coeurfx(a);coup(T(1.55),1);s('reverse-whoosh-medium-strong',T(1.55),.35);crowd(a,d,.15)
    if n_=='suivi':fin('riser-2s-strong',D2*BAR,.55);crowd(a,d-.15,.7,1.2,.06)
    if n_=='filetD':but(a+.3,1.2);s('cinematic-thunder-massive',a+.3,.35);crowd(a+.05,d+1.0,1.5,.05,.8)
    if n_=='tun1':s('bass-rumble-long',a+.1,.35);[s('mechanical-switch-heavy',a+z,.35) for z in(.15,.6,1.0,1.45)];crowd(a,3*BAR+d,.1,2,.3)
    if n_[:3]=='tun':
        for z in np.arange(a,e-.05,B*(1 if n_!='tun4' else .5)):s('impact-heavy-soft',z,.32);s('foley-wood-touch',z+.02,.12)
    if n_=='tun3':crowd(a,d+.2,.3,1.5,.2);coeurfx(a+1.9)
    if n_=='tun4':crowd(a,d,.75,2.2,.05);fin('riser-3s-strong' if 'riser-3s-strong' in cat else 'riser-2s-strong',e-.03,.75)
    if n_=='sortie':s('cinematic-slam-massive',a,.7);s('cinematic-drum-massive',a,.7);s('boom-drop-strong',a,.6);s('bass-sub-drop-long',a,.5);crowd(a,d+3.9,1.6,.03,.8);s('celebration-fireworks',a+.3,.5);s('celebration-fireworks',a+2.6,.5)
    if n_=='engage':s('faller-2s-strong',a,.25);put(fx,SIF,a+1.45,.45);coup(a+1.7,.6);crowd(a,d,.9)
    if n_=='course':crowd(a,d,.6);[s('impact-light-soft',a+z*.19,.22) for z in range(7)]
    if n_=='controle':s('impact-light-hard',a+.3,.4);s('impact-light-soft',a+.6,.3)
    if n_=='choix':s('foley-card-slide',a+.15,.4);s('foley-card-slide',a+.35,.4);s('impact-medium-firm',a+1.9,.5);s('notification-success-sparkle',a+1.92,.25)
    if n_=='coupeC':coup(T(.72),.8);crowd(a,d+.2,1.3,.1,.4);s('celebration-fireworks',a+.4,.4)
    if n_=='duelA':
        for z in(0,2*B):coup(a+z,1.);s('cinematic-metal-massive',a+z,.35)
        tonnerre(a,0,.9,2.4);s('digital-power-up',a+.05,.35);s('whoosh-slow-hard',a+2*B+.1,.6);s('bass-rumble-long',a,.4);crowd(a,d+2,.6,.1,.4)
    if n_=='duelB':[s('impact-heavy-soft',a+z*.17,.3+.03*z) for z in range(10)];fin('riser-2s-strong',e+.42,.6)
    if n_=='duelC':
        coup(a+.42,1.4);s('cinematic-metal-massive',a+.42,.5);tonnerre(a+.42,1,.6,3);fin('riser-1s-strong',a+1.75,.6)
        s('cinematic-thunder-massive',a+1.75,.7);s('cinematic-slam-massive',a+1.75,.8);s('boom-drop-strong',a+1.75,.7);crowd(a+1.7,1.6,1.4,.03,.4)
    if n_=='couleurs':[(s('swipe-fast-firm',a+z*B,.32),s('impact-heavy-firm',a+z*B,.3),s('mechanical-shutter-light',a+z*B,.28)) for z in range(8)];crowd(a,d,.7)
    if n_=='clPasse':s('impact-medium-hard',T(.42),.5);s('whoosh-medium-medium',T(.7),.35);crowd(a,d,.7)
    if n_=='clCroch':s('swish-hard',T(.85),.4);crowd(a,d,.7)
    if n_ in('filetA','filetC'):but(a+.22,.9);crowd(a+.15,d+.5,1.2,.08,.6)
    if n_=='clGroupe':crowd(a,d+.2,1.3,.1,.5);s('celebration-fireworks',a+.1,.4)
    if n_=='slalom':[s('whoosh-fast-medium' if 'whoosh-fast-medium' in cat else 'whoosh-fast-hard',a+.2+z*.43,.25) for z in range(4)]
    if n_=='saut':[(s('whoosh-medium-medium',a+z,.35),s('impact-medium-firm',a+z+.36,.4)) for z in(.42,1.28)]
    if n_ in('volcan','colisee','palais','toit'):s('cinematic-drum-big',a,.5);crowd(a,d,.8,.05,.1)
    if n_[:2]=='st' and n_[3:]=='1':
        s('cinematic-drum-massive',a,.45);s('swipe-slow-firm' if 'swipe-slow-firm' in cat else 'swipe-medium-firm',a+.3,.3);crowd(a,d*2,dict(N=.9,C=1.,V=.8,R=1.,P=.9,A=.25,T=.3)[n_[2]],.1,.25)
        if n_[2]=='V':s('bass-rumble-long',a,.45);s('cinematic-thunder-big',a+.05,.35)
        if n_[2]=='P':s('shimmer-long-bright',a+.3,.2)
        if n_[2]=='N':s('digital-power-up',a+.1,.25)
    if n_[:2]=='st' and n_[3:]=='2':s('impact-deep-firm',a,.35)
    if n_=='penGk':[s('impact-light-firm' if 'impact-light-firm' in cat else 'impact-light-hard',a+.37+z*.748,.35) for z in range(2)]
    if n_=='penPied':s('foley-fabric-slide',a+.3,.3)
    if n_=='pen1':s('cinematic-drum-massive',a,.6);put(fx,SIF,a+1.7,.4)
    if n_=='penCourse':[s('impact-medium-soft' if 'impact-medium-soft' in cat else 'impact-heavy-soft',a+z,.4) for z in(.35,.8,1.2)];coup(a+1.87,1.2);s('whoosh-slow-hard',a+2.0,.4)
    if n_=='penVol':s('reverse-whoosh-long-strong',e,.6);fin('riser-2s-strong',e,.6);crowd(a,d,.45,1.6,.02)
    if n_=='noir':s('bass-sub-drop-long',a,.55);coeurfx(a+.45,.6);coeurfx(a+1.15,.6)
    if n_=='affiche':
        s('cinematic-slam-massive',a,.9);s('cinematic-drum-massive',a,.8);s('cinematic-metal-massive',a,.4);s('boom-drop-strong',a,.7);tonnerre(a,1,.4,3.5);crowd(a,6.9,1.6,.02,1.4);[s('celebration-fireworks',a+z,.45) for z in(.5,2.9,4.9)]
        s('cinematic-drum-massive',a+1.95,.5);s('shimmer-medium-bright',a+2.0,.25);s('reverse-whoosh-long-strong',a+7.6,.35);s('cinematic-drum-massive',a+7.7,.55);s('cinematic-metal-massive',a+7.7,.25);s('shimmer-long-bright',a+7.8,.25);crowd(a+6,5,.18,1,2)
# silences nets avant les gros départs
g=np.ones(NN)
for z,l_ in[(a_,.11) for n_,a_,d_,o_,c_ in C if c_.get('k')=='t']+[(D1*BAR,.2),(DU*BAR,.12)]:
    j=int(z*SR);i=j-int(l_*SR);r=int(.02*SR);g[i:i+r]*=np.linspace(1,0,r);g[i+r:j]=0
i,j=int(NO*BAR*SR),int(D2*BAR*SR);g[i:j]=0;amb[i:j]*=.02
w=fftconvolve(fx.mean(1),ir[:,0])[:NN]*.16;fx+=np.stack([w,np.roll(w,400)],1)
def rms(x):return np.sqrt((x**2).mean())
print('niveaux mus/fx/amb %.3f %.3f %.3f'%(rms(mus[:N]),rms(fx[:N]),rms(amb[:N])))
env=np.sqrt(np.maximum(sosfilt(butter(1,6,'lp',fs=SR,output='sos'),(fx**2).sum(1)),0));mus*=(1/(1+env*.9))[:,None]
m=mus*g[:,None]*1.15+fx*.5+amb*.5
# matriçage : fréquences graves au centre, compression douce, limiteur
lo=lp(m,120);m=m-lo+lo.mean(1,keepdims=True)
pk=np.sqrt(np.maximum(sosfilt(butter(1,9,'lp',fs=SR,output='sos'),(m**2).mean(1)),1e-9));m*=(np.minimum(1,(.17/pk)**.4))[:,None];m=np.tanh(m*.85)/.85
# dynamique de bande-annonce : les passages de tension respirent, les refrains explosent
W_={'tun1':.55,'tun2':.6,'tun3':.7,'tun4':.9,'sortie':1.1,'dix7':.5,'duelC':1.05,'pen1':.42,'penGk':.42,'souffle':.42,'penPied':.45,'penCourse':.62,'penVol':.75,'noir':.8,'affiche':1.12}
au=np.ones(NN)
for n_,a_,d_,o_,c_ in C:au[int(a_*SR):int((a_+d_)*SR)]=.9 if c_.get('k')=='t' else W_.get(n_,1.0)
au[int(DUR*SR):]=1;w_=int(.05*SR);au=np.convolve(np.pad(au,(w_,w_),'edge'),np.ones(w_)/w_,'same')[w_:-w_];m*=au[:,None]
m=m[:N];r=int(1.1*SR);m[-r:]*=np.linspace(1,0,r)[:,None]**1.5
wavfile.write('mix.wav' if F=='h' else 'mixv.wav',SR,(np.clip(m,-1,1)*32767).astype('<i2'))
src='mix.wav' if F=='h' else 'mixv.wav'
def lufs(f):
    r=subprocess.run(['ffmpeg','-nostats','-i',f,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr.split('Summary')[-1].split();return float(r[r.index('I:')+1]),float(r[r.index('Peak:')+1]),float(r[r.index('LRA:')+1])
G=-13.5-lufs(src)[0]
subprocess.run(['ffmpeg','-y','-v','error','-i',src,'-af',f'bass=g=-1.5:f=80,equalizer=f=3200:t=q:w=.8:g=2,volume={G}dB,alimiter=limit=0.86:attack=3:release=60:level=0','-ar','48000',f'son_{F}.wav'],check=True)
print(F,DUR,'LUFS/crête/LRA',lufs(f'son_{F}.wav'),'mesures',D1,D2)
print(' '.join('%.2f'%rms(m[int(x*SR):int((x+1.6)*SR)]) for x in np.arange(0,DUR-.1,1.6)))
for p in P:print(p,'%.3f'%rms(st0[p][:N]),end=' ')
