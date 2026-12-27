import re,subprocess,json
from concurrent.futures import ThreadPoolExecutor
from find import load
D=load()
pick="104030 104029 104035 241591 241592 169811 320247 433735 340940 396799 326743 410343 185069 320345 276577 389617 389615 389638 401257 261336 434549 434548 426229 202095 396048 273466 125956 398746 406197 216872 256862 410369 113173 242013 243778 186907 405112 119132 273399 389658 272556 397333 430977 258195 339437 389458 402196 395342 392404 392055 340606 336589 336586 394731 341612 249931 395423 249811 160828 120666 316797 402316 211872 337163 403001 412857 344407 375519 375528 375530 375531 375532 375546 375549 375550 375551 375552 375557 375497 171505 428611 250090 396536 47429".split()
for k,(s,t,tg,u,l,d) in D.items():
    if re.match(r'(Cello Section - (tremolo|spiccato|vibrato)|Violin Section - (tremolo|spiccato)|Viola Section - (tremolo|spiccato|vib)|Solo Violin - (tremolo|vib)|Timpani - |Tuba - sus|Tenor Trombone - (sus|vib)|F Horn - (sus|muted))',t) or re.search(r'Trombone_Sustain_\S+_v[45]_1|Trombone_Fall|Pedal_|PedalQuiet',t): pick.append(k)
pick=[p for p in dict.fromkeys(pick) if p in D]
def g(k):
    r=subprocess.run(['curl','-sL','-m','60','--retry','3','-o',f'w/{k}.wav','-w','%{http_code}',f'https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips/{D[k][0]}/{k}.wav'],capture_output=True,text=True).stdout
    return k,r
bad=[]
with ThreadPoolExecutor(8) as e:
    for k,r in e.map(g,pick):
        if r!='200': bad.append((k,r))
print(len(pick),'demandés, échecs',bad[:9])
json.dump({k:[D[k][1],D[k][3]] for k in pick},open('titles.json','w'))
