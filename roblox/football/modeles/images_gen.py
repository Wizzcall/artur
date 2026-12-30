# écrit Images.luau et les apparences à partir des identifiants
import json,re
S='/tmp/claude-0/s/319029423334/scratchpad/';R='/home/user/artur/roblox/football/'
I=json.load(open(S+'env_ids.json'));p=R+'src/shared/Images.luau';s=open(p).read();s=re.sub(r'\n\t-- 3D[\s\S]*?(?=\n\})','',s)
q=lambda l:'{ '+', '.join(l)+' }'
T={'Joueurs':f'"{I["Joueurs"]}"','CrampAtlas':f'"{I["CrampAtlas"]}"','Ecus':q(f'"{I[f"Ecus{i}"]}"' for i in range(5)),'Tete':q(f'"{I[f"Tete{i}"]}"' for i in range(5)),'Peau':q(f'"{I[f"Peau{i}"]}"' for i in range(5)),'Cheveux':q(f'"{I[f"Chev{i}"]}"' for i in range(5)),
'Kits':q(f'{k[3:]} = "{v}"' for k,v in sorted(I.items()) if k.startswith('Kit') and k!='KitRelief'),'Crampons':q(f'{k[5:]} = "{v}"' for k,v in sorted(I.items()) if k.startswith('Cramp') and k!='CrampAtlas')}
s=s.rstrip();assert s.endswith('}');s=s[:-1].rstrip()+'\n\t-- 3D (généré)\n'+''.join(f'\t{k} = {v},\n' for k,v in T.items())+'}\n'
open(p,'w').write(s)
u=lambda n:'rbxassetid://'+I[n]
def sa(n,c,no=None,al='Overlay'):
    d={'ColorMap':u(c),'AlphaMode':al}
    if no:d['NormalMap']=u(no)
    return {'name':n,'className':'SurfaceAppearance','properties':d}
F=lambda n,l:{'name':n,'className':'Folder','children':l}
m={'className':'Folder','children':[F('Kit',[sa(k[3:],k,'KitRelief') for k in sorted(I) if k.startswith('Kit') and k!='KitRelief']),F('Crampon',[sa(k[5:],k) for k in sorted(I) if k.startswith('Cramp') and k!='CrampAtlas']),F('Tete',[sa(f'Tete{i}',f'Tete{i}') for i in range(5)]),F('Peau',[sa(f'Peau{i}',f'Peau{i}') for i in range(5)]),F('Cheveux',[sa(f'Cheveux{i}',f'Chev{i}',f'Chevn{i}','Transparency') for i in range(5)]),F('Numero',[sa(k[3:],k,None,'Transparency') for k in sorted(I) if k.startswith('Num')])]}
json.dump(m,open(R+'src/Apparences.model.json','w'),indent=1)
