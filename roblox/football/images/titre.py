src=open('/tmp/claude-0/s/319029423334/scratchpad/cle/titre.py').read();src=src[:src.index("T=titre(")].replace("# bande d'arrivée en damier","#");i=src.index("    m=Image.new('L',c.size);ImageDraw.Draw(m).rectangle((110,y-4");j=src.index("    tout=Image.new('L'");src=src[:i]+src[j:]
exec(src)
full=open('/tmp/claude-0/s/319029423334/scratchpad/cle/titre.py').read();k=full.index("def finir");exec(full[k:full.index("finir('g.png'")])
T=titre([('NOVA',470,(255,255,255),(170,196,236)),('FOOTBALL',300,(226,255,120),(120,200,20))])
import os
os.makedirs('/home/user/artur/roblox/football/images',exist_ok=True);D='/home/user/artur/roblox/football/images/'

import numpy as np
def herbe(n,crop=None):
    a=Image.open(n+'.png').convert('RGB')
    if crop:a=a.crop(crop)
    q=np.asarray(a).astype(float)/255;g=np.clip((q[...,1]-np.maximum(q[...,0],q[...,2]))*9,0,1)*np.clip((np.linspace(0,1,q.shape[0])-.8)*12,0,1)[:,None];m=q.mean(2,keepdims=True)
    v=np.clip(m+(q-m)*1.75,0,1)**1.35;q=q*(1-g[...,None])+v*g[...,None];Image.fromarray((q*255).astype('uint8')).save(n+'2.png')
herbe('fg');herbe('fi',(40,250,790,1000));finir('fg2.png',D+'fond.png',.40,(.985,.03));T0=T;T=Image.new('RGBA',(4,4));finir('fi2.png',D+'icone.png',.01,(.5,.98),(512,512));T=T0
o=Image.new('RGB',(1510,540));o.paste(Image.open(D+'fond.png').resize((960,540)),(0,0));o.paste(Image.open(D+'icone.png').resize((540,540)),(970,0));o.save('e.png')
