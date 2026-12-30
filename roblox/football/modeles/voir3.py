import sys;sys.path.insert(0,'.')
from monter import *
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;IM.clear();MA.clear();ME.clear()
T=lambda x,z,a=0,y=0:Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(a),4,'Y')
for i,(c,n) in enumerate((('FR1PAR','10b'),('FR1LEN','9n'),('FR1MAR','7n'),('FR2SOR','8b'),('ALLDOR','4n'))):joueur(c,i,{'LeftElbow':(12,0,0),'RightElbow':(12,0,0),'Neck':(0,(i-2)*-5,0)},T(i*3.1,0,(2-i)*8),n)
joueur('EUGLV' if 0 else 'EURGLV',3,COURSE,T(16.2,0,-50),'11v');joueur('ITATBN',1,dict(Root=(12,0,0),Waist=(-16,26,0),RightHip=(85,0,0),RightKnee=(-8,0,0),LeftShoulder=(-40,0,-50),LeftElbow=(30,0,0),RightShoulder=(50,0,30),RightElbow=(30,0,0),LeftKnee=(-20,0,0)),T(20.5,0,35),'10b');joueur('ANGLRO',0,{},T(24.2,0,180),'9b')
def sol():
    bpy.ops.mesh.primitive_plane_add(size=200);m=bpy.data.materials.new('s');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.05,.16,.03,1);bpy.context.object.data.materials.append(m)
sol()
def l(p,e,t,c=(1,1,1)):
    q=bpy.data.lights.new('l','AREA');q.energy=e;q.size=t;q.color=c;o=bpy.data.objects.new('l',q);sc.collection.objects.link(o);o.location=R@Vector(p);o.rotation_euler=(R@Vector((12,3,0))-o.location).to_track_quat('-Z','Y').to_euler()
l((0,16,-18),4200,6);l((30,14,-12),2500,6);l((12,14,20),4500,8,(.8,.9,1))
w=bpy.data.worlds.new('w');sc.world=w;w.color=(.10,.13,.2)
def cam(p,v,f,nom,W,H,s=24):
    c=bpy.data.cameras.new('c');c.lens=f;o=bpy.data.objects.new('c',c);sc.collection.objects.link(o);o.location=R@Vector(p);o.rotation_euler=(R@Vector(v)-o.location).to_track_quat('-Z','Y').to_euler();sc.camera=o;sc.render.engine='CYCLES';sc.cycles.samples=s;sc.cycles.use_denoising=True;sc.render.resolution_x,sc.render.resolution_y=W,H;sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.render.filepath=D+nom;bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    cam((12.3,3.6,-24),(12.3,3.0,0),32,'v3.png',1600,520);cam((6.2,5.3,-9),(6.2,5.3,0),34,'v3b.png',1600,400);cam((6.2,2.2,-9),(6.2,2.2,0),34,'v3c.png',1600,420)
