import sys;sys.path.insert(0,'.')
from monter import *
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;INFO={}
def ob(n,v,f,u,part,inv=False):
    v=np.asarray(v,float);f=np.asarray(f);u=np.asarray(u,float)
    if inv:f=f[:,::-1];u=u[:,::-1]
    me=bpy.data.meshes.new(n);me.from_pydata([(a[0],-a[2],a[1]) for a in v],[],f.tolist());l=me.uv_layers.new(name='UVMap');l.data.foreach_set('uv',u.ravel());me.polygons.foreach_set('use_smooth',[True]*len(f));o=bpy.data.objects.new(n,me);sc.collection.objects.link(o)
    a,b=v.min(0),v.max(0);INFO[n]=dict(c=((a+b)/2).round(4).tolist(),t=(b-a).round(4).tolist(),r=part,n=len(f))
for n,(a,p) in MET['pieces'].items():
    if not n.startswith('Chaussure'):ob(n,rb(Q[n+'_v']),Q[n+'_f'],Q[n+'_u'],p)
C=np.load('crampon.npz')
for K in('Left','Right'):
    an=np.array(MET['joints'][K+'Ankle']);v=C['v'].copy()
    if K=='Right':v[:,0]*=-1
    v=v*[1,1,1]+[an[0],SOL,an[2]];ob('Crampon'+K,rb(v),C['f'],C['u'],K+'Foot',K=='Right')
for q in range(5):
    T=np.load(f'tete{q}.npz');ob(f'Tete{q}',rb(T['v']),T['f'],T['u'],'Head');ob(f'Cheveux{q}',rb(T['cv']),T['cf'],T['cu'],'Head')
c=np.array([(x,y,z) for x in(-.1,.1) for y in(-.1,.1) for z in(-.1,.1)]);cf=[(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]
for n,p in(('RepereO',(0,0,0)),('RepereX',(12,0,0)),('RepereY',(0,12,0)),('RepereZ',(0,0,12))):ob(n,c+p,cf,np.zeros((12,3,2)),'')
json.dump({'pieces':INFO,'joints':{k:rb(v).round(4).tolist() for k,v in MET['joints'].items()}},open('export.json','w'));bpy.ops.export_scene.fbx(filepath='joueurs.fbx',axis_forward='-Z',axis_up='Y',use_mesh_modifiers=False,mesh_smooth_type='OFF',add_leaf_bones=False,bake_anim=False)
print(sum(i['n'] for i in INFO.values()),len(INFO))
