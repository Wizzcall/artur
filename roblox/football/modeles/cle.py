from scene import *
import sys
v=sys.argv[-1];stade();soleil((.55,-.75,.5),3.6)
FR=dict(Root=(12,0,0),Waist=(-16,26,0),RightHip=(78,0,0),RightKnee=(-14,0,0),LeftShoulder=(-40,0,-55),LeftElbow=(28,0,0),RightShoulder=(55,0,35),RightElbow=(35,0,0),LeftKnee=(-22,0,0),Neck=(-6,-14,0))
GL=dict(Root=(62,0,0),RightHip=(28,0,0),LeftHip=(70,0,0),LeftKnee=(-95,0,0),Waist=(-28,0,0),RightShoulder=(-70,0,40),LeftShoulder=(50,0,-40))
PL=dict(Root=(0,0,-70),RightShoulder=(0,0,160),LeftShoulder=(0,0,-165),LeftHip=(20,0,0),LeftKnee=(-45,0,0))
# il frappe vers nous (−Z local = devant), le terrain et le but derrière
joueur('FR1PAR',1,FR,T(0,84,14),'9b')
joueur('ANGLRO',0,COURSE,T(-4.8,93,-6),'8b');joueur('ANGLRO',3,COURSE,T(6.6,97,22),'4b');joueur('FR1PAR',4,COURSE,T(12,108,8),'11b');joueur('GAR1',2,dict(LeftShoulder=(0,0,-40),RightShoulder=(0,0,40),LeftKnee=(-25,0,0),RightKnee=(-25,0,0),LeftHip=(20,0,0),RightHip=(20,0,0)),T(-1.6,126,0),'1b')
def l3(p,e,t,v,c=(1,1,1)):
    q=bpy.data.lights.new('l','AREA');q.energy=e;q.size=t;q.color=c;o=bpy.data.objects.new('l',q);sc.collection.objects.link(o);o.location=R@Vector(p);o.rotation_euler=(R@Vector(v)-o.location).to_track_quat('-Z','Y').to_euler()
l3((-5,6,74),1500,4,(0,3.6,84));l3((8,9,90),2600,3,(0,4,84),(.75,.87,1));l3((-9,8,92),2200,3,(0,4,84),(1,.85,.65))
def cam2(p,v,f,nom,W,H,s,mise,ouv):
    cam(p,v,f,nom,1,1,0) if 0 else None
    c=bpy.data.cameras.new('c');c.lens=f;c.dof.use_dof=True;c.dof.focus_distance=mise;c.dof.aperture_fstop=ouv;o=bpy.data.objects.new('c',c);sc.collection.objects.link(o);o.location=R@Vector(p);o.rotation_euler=(R@Vector(v)-o.location).to_track_quat('-Z','Y').to_euler();sc.camera=o
    sc.render.engine='CYCLES';sc.cycles.samples=s;sc.cycles.use_denoising=True;sc.render.resolution_x,sc.render.resolution_y=W,H;sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.55;sc.render.filepath=D+nom;bpy.ops.render.render(write_still=True)
if v=='large':ballon((1.35,.95,79.6));cam2((1.7,1.35,73.2),(2.35,3.35,84),27,'cle_large.png',1920,1080,40,10.4,.16)
else:ballon((1.5,2.2,79.4));cam2((.7,2.6,73.6),(.35,4.0,84),44,'cle_icone.png',1024,1024,44,9.6,.14)
