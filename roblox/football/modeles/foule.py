import sys;sys.path.insert(0,'.')
from voir3 import *
import json,random
q=int(sys.argv[-1]);random.seed(q*7+3)
for o in list(sc.collection.objects):bpy.data.objects.remove(o)
sc.render.film_transparent=True;ids=[c['id'] for l in json.load(open('../clubs/clubs.json')) for c in l['clubs']]
P=[dict(LeftShoulder=(165,0,-20),RightShoulder=(165,0,20)),dict(LeftShoulder=(60,0,10),RightShoulder=(60,0,-10),LeftElbow=(75,0,0),RightElbow=(75,0,0)),dict(RightShoulder=(170,0,8)),dict(LeftShoulder=(0,0,-5),RightShoulder=(0,0,5)),dict(LeftShoulder=(150,0,-35),RightShoulder=(150,0,35),LeftElbow=(60,0,0),RightElbow=(60,0,0)),dict(LeftShoulder=(45,0,14),RightShoulder=(45,0,-14),LeftElbow=(100,0,0),RightElbow=(100,0,0)),dict(LeftShoulder=(0,0,-5),RightShoulder=(20,0,0),RightElbow=(110,0,0))]
for i in range(11):
    x=(i-5)*1.72
    if i==10:continue
    ps=dict(random.choice(P));ps['Neck']=(random.uniform(-6,10),random.uniform(-30,30),0);ps['Waist']=(random.uniform(-5,8),random.uniform(-18,18),0);k=random.choice(ids)
    for dx in((0,17.2) if i==0 else (0,)):joueur(k,(i*2+q)%5,ps,T(x+dx+.86-.86,random.uniform(-.35,.05) if not dx else 0,0),'9b')
def l2(p,e,t,v=(0,4,0)):
    a=bpy.data.lights.new('l','AREA');a.energy=e;a.size=t;o=bpy.data.objects.new('l',a);sc.collection.objects.link(o);o.location=R@Vector(p);o.rotation_euler=(R@Vector(v)-o.location).to_track_quat('-Z','Y').to_euler()
l2((-6,16,-12),2600,10);l2((8,12,-10),1300,10)
c=bpy.data.cameras.new('c');c.type='ORTHO';c.ortho_scale=17.2;o=bpy.data.objects.new('c',c);sc.collection.objects.link(o);o.location=R@Vector((0,4.05,-30));o.rotation_euler=(R@Vector((0,4.05,0))-o.location).to_track_quat('-Z','Y').to_euler();sc.camera=o
sc.render.engine='CYCLES';sc.render.resolution_x,sc.render.resolution_y=1024,256;sc.cycles.samples=24;sc.cycles.use_denoising=True;sc.view_settings.view_transform='Standard';sc.render.filepath=D+f'../env/Foule{q}.png';bpy.ops.render.render(write_still=True)
