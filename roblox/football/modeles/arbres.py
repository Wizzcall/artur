# Lisière d'arbres : quatre feuillus rendus de profil, fond transparent
import bpy,math,random,os,numpy as np
from mathutils import Vector,Matrix
S='/tmp/claude-0/s/319029423334/scratchpad/'
for o in list(bpy.data.objects):bpy.data.objects.remove(o)
sc=bpy.context.scene;r=random.Random(4)
def mat(c,v=.0,tr=.0):
    m=bpy.data.materials.new('m');m.use_nodes=True;t=m.node_tree;b=t.nodes['Principled BSDF'];b.inputs[0].default_value=(*c,1);b.inputs['Roughness'].default_value=.75
    if v:
        i=t.nodes.new('ShaderNodeObjectInfo');h=t.nodes.new('ShaderNodeHueSaturation');h.inputs['Color'].default_value=(*c,1);g=t.nodes.new('ShaderNodeNewGeometry');mr=t.nodes.new('ShaderNodeMapRange');mr.inputs[3].default_value=1-v;mr.inputs[4].default_value=1+v;t.links.new(g.outputs['Random Per Island'],mr.inputs[0]);t.links.new(mr.outputs[0],h.inputs['Value']);t.links.new(h.outputs[0],b.inputs[0]);b.inputs['Transmission Weight'].default_value=0
    return m
tr=mat((.09,.06,.04))
def cone(a,b,ra,rb):
    d=b-a;bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=ra,radius2=rb,depth=d.length,location=(a+b)/2);o=bpy.context.object;o.rotation_euler=d.to_track_quat('Z','Y').to_euler();o.data.materials.append(tr)
for k in range(4):
    x=(k-1.5)*10;H=[17,14.5,18.5,15.5][k];L=[4.4,4.7,3.7,4.9][k];c=[(.045,.10,.022),(.075,.12,.025),(.03,.08,.025),(.06,.105,.02)][k];base=Vector((x,0,0));top=base+Vector((0,0,H*.62));cone(base,top,.42,.16)
    P=[]
    for i in range(34):
        a=r.uniform(0,6.283);h=r.uniform(.24,.97);w=L*math.sin(math.pi*min(1,(h-.14)/.90))**.6*r.uniform(.35,.92);q=base+Vector((math.cos(a)*w,math.sin(a)*w,H*h));P.append((q,r.uniform(1.0,1.9)))
        if i<12:cone(base+Vector((0,0,H*h*.62)),q,.12,.03)
    v=[];f=[]
    for q,R in P:
        for j in range(620):
            d=Vector((r.gauss(0,1),r.gauss(0,1),r.gauss(0,1))).normalized();p=q+d*R*r.uniform(.55,1.08)*Vector((1,1,1)).length/1.732
            n=(d+Vector((r.gauss(0,.6),r.gauss(0,.6),r.gauss(0,.6)+.5))).normalized();u=n.orthogonal().normalized();u=Matrix.Rotation(r.uniform(0,6.28),3,n)@u;w=n.cross(u);s=r.uniform(.12,.21);b=len(v);v+=[p+u*s*1.5,p+w*s*.8,p-u*s*1.5,p-w*s*.8];f.append((b,b+1,b+2,b+3))
    me=bpy.data.meshes.new('f');me.from_pydata([tuple(q) for q in v],[],f);me.materials.append(mat(c,.45));o=bpy.data.objects.new('f',me);sc.collection.objects.link(o)
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.75,.85,1,1);w.node_tree.nodes['Background'].inputs[1].default_value=1.1
l=bpy.data.lights.new('s','SUN');l.energy=4.5;l.angle=.05;o=bpy.data.objects.new('s',l);o.rotation_euler=(math.radians(42),math.radians(-28),0);sc.collection.objects.link(o)
c=bpy.data.cameras.new('c');c.type='ORTHO';c.ortho_scale=40;C=bpy.data.objects.new('c',c);C.location=(0,-60,9.95);C.rotation_euler=(math.pi/2,0,0);sc.collection.objects.link(C);sc.camera=C
sc.render.engine='CYCLES';y=sc.cycles;y.samples=40;y.use_denoising=False;y.max_bounces=4;sc.render.film_transparent=True;sc.view_settings.view_transform='Standard';sc.render.resolution_x,sc.render.resolution_y=2048,1024;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.render.filepath=S+'match/arbres.png';bpy.ops.render.render(write_still=True)
from PIL import Image
im=Image.open(S+'match/arbres.png').resize((1024,512),1);a=np.array(im).astype(float);
from scipy import ndimage
m=a[...,3]>30;i=ndimage.distance_transform_edt(~m,return_indices=True)[1];a[...,:3]=a[...,:3][i[0],i[1]]
a[...,3]=np.clip((a[...,3]-40)*1.5,0,255);Image.fromarray(a.astype('uint8')).save(S+'env/Arbres.png')
b=Image.new('RGBA',(1024,512),(190,205,225,255));b.alpha_composite(Image.open(S+'env/Arbres.png'));b.convert('RGB').save(S+'match/arbres.jpg')
