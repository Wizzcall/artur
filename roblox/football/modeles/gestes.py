import sys,json;sys.path.insert(0,'.')
from voir3 import *
for o in list(sc.collection.objects):bpy.data.objects.remove(o)
sol();L=json.load(open('gp.json'))
for i,(n,p) in enumerate(L):
    p={k:tuple(v) for k,v in p.items() if k!='haut'};x=(i%7-3)*4.6;z=(i//7)*9
    a=n in('Montre','MontrePoint','Avantage','Carton','Video');joueur('ARB1' if a else 'ESPBAR' if n!='Trompe' else 'EURGLV',3 if a else 1,p,T(x,z,25))
def l2(p,e,t,c=(1,1,1),v=(0,3,8)):
    q=bpy.data.lights.new('l','AREA');q.energy=e;q.size=t;q.color=c;o=bpy.data.objects.new('l',q);sc.collection.objects.link(o);o.location=R@Vector(p);o.rotation_euler=(R@Vector(v)-o.location).to_track_quat('-Z','Y').to_euler()
l2((-12,20,-16),9000,8);l2((16,18,-10),6000,8,(.85,.92,1))
cam((0,20,-36),(0,1.6,9),36,'gestes.png',1500,860,14)
