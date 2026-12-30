# Corps d'athlète à partir des données MakeHuman (CC0), en numpy
import numpy as np, json, gzip, os
D='/tmp/claude-0/s/319029423334/scratchpad/corps/anny/anny/data/mpfb2/'
V0=[];UV=[];F=[];FU=[];grp=None
for l in open(D+'3dobjs/base.obj'):
    if l.startswith('v '):V0.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '):UV.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('g '):grp=l.split()[1]
    elif l.startswith('f '):
        q=[p.split('/') for p in l.split()[1:]];F.append((grp,[int(p[0])-1 for p in q]));FU.append([int(p[1])-1 for p in q])
V0=np.array(V0);UV=np.array(UV)
G=json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json'))
def groupe(n):return np.concatenate([np.arange(a,b+1) for a,b in G[n]])
def cible(n):
    d=np.zeros_like(V0)
    for l in gzip.open(D+'targets/'+n+'.target.gz','rt'):
        if l[0]=='#' or not l.strip():continue
        a=l.split();d[int(a[0])]=[float(x) for x in a[1:4]]
    return d
def corps(ethnies,extra={},muscle=.8,ideal=.8):
    v=V0.copy()
    for e,w in ethnies.items():v+=w*cible(f'macrodetails/{e}-male-young')
    v+=muscle*cible('macrodetails/universal-male-young-maxmuscle-averageweight')+(1-muscle)*cible('macrodetails/universal-male-young-averagemuscle-averageweight')
    v+=ideal*cible('macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions')
    for k,w in extra.items():v+=w*cible(k)
    return v
W=json.load(open(D+'rigs/standard/weights.game_engine.json'))['weights'];NB=list(W);P=np.zeros((len(V0),len(NB)))
for i,n in enumerate(NB):
    for a,b in W[n]:P[a,i]=b
P/=np.maximum(P.sum(1,keepdims=True),1e-9)
RIG=json.load(open(D+'rigs/standard/rig.game_engine.json'));RIG=RIG.get('bones',RIG)
def joint(v,n):return v[groupe('joint-'+n)].mean(0)
def rot(axe,a):
    axe=np.array(axe,float);axe/=np.linalg.norm(axe);a=np.radians(a);K=np.array([[0,-axe[2],axe[1]],[axe[2],0,-axe[0]],[-axe[1],axe[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def poser(v,pose):
    """pose : {os: matrice 3x3} autour de la tête de l'os ; renvoie sommets posés + transformations"""
    M={}
    def tr(n):
        if n in M:return M[n]
        p=RIG[n].get('parent');A=tr(p) if p else (np.eye(3),np.zeros(3))
        h=RIG[n]['head'];c=joint(v,h['cube_name'][6:]) if h['strategy']=='CUBE' else np.array(h['default_position'])
        if n in pose:
            R=pose[n];A=(A[0]@R,A[1]+A[0]@(c-R@c))
        M[n]=A;return A
    o=np.zeros_like(v)
    for i,n in enumerate(NB):
        R,t=tr(n);o+=P[:,i:i+1]*(v@R.T+t)
    return o,M
CORPS=[f for (g,f) in F if g=='body'];CORPSU=[u for (g,f),u in zip(F,FU) if g=='body']
