# Assemble un joueur comme dans Roblox : pièces rigides + articulations R15, espace Roblox (studs, face vers -Z)
import numpy as np,json,bpy,math
from mathutils import Matrix,Vector
D='/tmp/claude-0/s/319029423334/scratchpad/corps/';E=.335
Q=np.load(D+'pieces.npz');MET=json.load(open(D+'pieces.json'))
SOL=MET['joints']['sol'][1]
def rb(a):a=np.asarray(a,float);return np.stack([-a[...,0],a[...,1]-SOL,-a[...,2]],-1)*E
JT={k:rb(v) for k,v in MET['joints'].items()}
CH={'LowerTorso':(None,'Root'),'UpperTorso':('LowerTorso','Waist'),'Head':('UpperTorso','Neck')}
for K in('Left','Right'):
    CH.update({K+'UpperArm':('UpperTorso',K+'Shoulder'),K+'LowerArm':(K+'UpperArm',K+'Elbow'),K+'UpperLeg':('LowerTorso',K+'Hip'),K+'LowerLeg':(K+'UpperLeg',K+'Knee'),K+'Foot':(K+'LowerLeg',K+'Ankle')})
R=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def ang(a):return Matrix.Rotation(math.radians(a[0]),4,'X')@Matrix.Rotation(math.radians(a[1]),4,'Y')@Matrix.Rotation(math.radians(a[2]),4,'Z')
def chaine(pose):
    M={}
    for p,(par,j) in CH.items():
        c=Vector(JT[j]);A=(M[par] if par else Matrix());M[p]=A@Matrix.Translation(c+Vector((0,pose.get('haut',0) if p=='LowerTorso' else 0,0)))@ang(pose.get(j,(0,0,0)))@Matrix.Translation(-c)
    return M
IM={}
def img(f,nc=False):
    if f not in IM:
        IM[f]=bpy.data.images.load(D+f)
        if nc:IM[f].colorspace_settings.name='Non-Color'
    return IM[f]
MA={}
def matiere(f,n=None,rug=.7,alpha=False,sous=None,sss=0,force=1):
    k=(f,sous,alpha)
    if k in MA:return MA[k]
    m=bpy.data.materials.new(f);m.use_nodes=True;t=m.node_tree;b=t.nodes['Principled BSDF'];i=t.nodes.new('ShaderNodeTexImage');i.image=img(f);t.links.new(i.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=rug
    if sous:
        x=t.nodes.new('ShaderNodeMix');x.data_type='RGBA';t.links.new(i.outputs[1],x.inputs[0]);x.inputs[6].default_value=(*sous,1);t.links.new(i.outputs[0],x.inputs[7]);t.links.new(x.outputs[2],b.inputs['Base Color'])
    if alpha:t.links.new(i.outputs[1],b.inputs['Alpha'])
    if n:
        q=t.nodes.new('ShaderNodeTexImage');q.image=img(n,True);nm=t.nodes.new('ShaderNodeNormalMap');nm.inputs[0].default_value=force;t.links.new(q.outputs[0],nm.inputs[1]);t.links.new(nm.outputs[0],b.inputs['Normal'])
    if sss:b.inputs['Subsurface Weight'].default_value=sss;b.inputs['Subsurface Radius'].default_value=(.12,.04,.02);b.inputs['Subsurface Scale'].default_value=.3
    MA[k]=m;return m
ME={}
def maille(n,v,f,u,m):
    k=(n,m.name)
    if k in ME:return ME[k]
    me=bpy.data.meshes.new(n);me.from_pydata(rb(v).tolist(),[],[list(map(int,q)) for q in f]);l=me.uv_layers.new();l.data.foreach_set('uv',np.asarray(u,float).ravel());me.polygons.foreach_set('use_smooth',[True]*len(f));me.materials.append(m);ME[k]=me;return me
def joueur(club,tete,pose,M=Matrix(),num='9b',crampon=(.7,.95,.1),cible=None):
    M=R@M;C=chaine(pose);T=np.load(D+f'tete{tete}.npz');col=(cible or bpy.context.scene.collection);out=[]
    def pose_(n,me,part):o=bpy.data.objects.new(n,me);col.objects.link(o);o.matrix_world=M@C[part];out.append(o);return o
    for n,(a,part) in MET['pieces'].items():
        m={'tenue':lambda:matiere(f'../clubs/kits/{club}.jpg','kitn.png',.8),'peau':lambda:matiere(f'peau{tete}.png',None,.62,sss=.12),'chaussure':lambda:matiere('chaussure.png',None,.35,sous=crampon),'numero':lambda:matiere(f'num{num}.png',None,.7,True)}[a]()
        pose_(n,maille(n,Q[n+'_v'],Q[n+'_f'],Q[n+'_u'],m),part)
    pose_('t',maille(f't{tete}',T['v'],T['f'],T['u'],matiere(f'tete{tete}.png',None,.60,sss=.15)),'Head');pose_('c',maille(f'c{tete}',T['cv'],T['cf'],T['cu'],matiere(f'chev{tete}.png',f'chevn{tete}.png',.6,True)),'Head');return out
COURSE=dict(Root=(-14,0,0),Waist=(-4,14,0),RightHip=(62,0,0),RightKnee=(-78,0,0),LeftHip=(-34,0,0),LeftKnee=(-52,0,0),LeftAnkle=(-20,0,0),RightShoulder=(-48,0,8),RightElbow=(78,0,0),LeftShoulder=(46,0,-8),LeftElbow=(88,0,0),Neck=(8,-8,0))
