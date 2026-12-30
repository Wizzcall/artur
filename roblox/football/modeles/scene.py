# Le vrai stade du jeu (exporté par tests/client) avec les vrais joueurs, pour l'affiche et le contrôle visuel
import sys;sys.path.insert(0,'.')
from voir3 import *
import json
def stade(texte=True):
    for o in list(sc.collection.objects):bpy.data.objects.remove(o)
    I={v:k for k,v in json.load(open('../env_ids.json')).items()};old=json.load(open('../fv/ids.json'));ma={};E=D+'../env/'
    def mat(k,f):
        if k not in ma:ma[k]=f()
        return ma[k]
    def uni(c,neon,rug):
        m=bpy.data.materials.new('u');m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];col=[q**2.2 for q in c]+[1];b.inputs[0].default_value=col;b.inputs['Roughness'].default_value=rug
        if neon:b.inputs['Emission Color'].default_value=col;b.inputs['Emission Strength'].default_value=6
        return m
    def tex(p,teinte=(1,1,1),alpha=False,nm=None,em=0):
        m=bpy.data.materials.new('t');m.use_nodes=True;t=m.node_tree;b=t.nodes['Principled BSDF'];i=t.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(p,check_existing=True);x=t.nodes.new('ShaderNodeMix');x.data_type='RGBA';x.blend_type='MULTIPLY';x.inputs[0].default_value=1;x.inputs[7].default_value=(*[q**2.2 for q in teinte],1);t.links.new(i.outputs[0],x.inputs[6]);t.links.new(x.outputs[2],b.inputs[0]);b.inputs['Roughness'].default_value=.8
        if alpha:t.links.new(i.outputs[1],b.inputs['Alpha'])
        if em:t.links.new(i.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=em
        if nm:q=t.nodes.new('ShaderNodeTexImage');q.image=bpy.data.images.load(nm,check_existing=True);q.image.colorspace_settings.name='Non-Color';n=t.nodes.new('ShaderNodeNormalMap');t.links.new(q.outputs[0],n.inputs[1]);t.links.new(n.outputs[0],b.inputs['Normal'])
        return m
    for p in json.load(open('../fv/stade.json')):
        c=p['cf'];M=Matrix(((c[3],c[4],c[5],c[0]),(c[6],c[7],c[8],c[1]),(c[9],c[10],c[11],c[2]),(0,0,0,1)));s=[q/2 for q in p['s']]
        def pose(me):o=bpy.data.objects.new(p['n'],me);sc.collection.objects.link(o);o.matrix_world=R@M;return o
        F={'Front':((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1)),'Back':((1,-1,1),(-1,-1,1),(-1,1,1),(1,1,1)),'Top':((-1,1,-1),(1,1,-1),(1,1,1),(-1,1,1)),'Left':((-1,-1,1),(-1,-1,-1),(-1,1,-1),(-1,1,1)),'Right':((1,-1,-1),(1,-1,1),(1,1,1),(1,1,-1)),'Bottom':((-1,-1,1),(1,-1,1),(1,-1,-1),(-1,-1,-1))}
        def quad(f,m,uv,d=.01):
            q=np.array(F[f],float);n=q.mean(0);me=bpy.data.meshes.new('q');me.from_pydata([[a*b+w*d for a,b,w in zip(v,s,n)] for v in q],[],[(0,1,2,3)]);l=me.uv_layers.new();l.data.foreach_set('uv',np.array(uv,float).ravel());me.materials.append(m);pose(me)
        x=p['x'] if isinstance(p['x'],list) else []
        if p['n']=='Pelouse':
            k='HerbeClair' if p['v']=='PelouseClaire' else 'HerbeSombre';t=9.;a,b=p['s'][0]/t,p['s'][2]/t;quad('Top',mat(k,lambda:tex(E+k+'.png',(.815,.823,.79),nm=E+'HerbeN.png')),((0,0),(a,0),(a,b),(0,b)));continue
        for t in x:
            if 'pub' in t:v0=1-(t['pub']+1)/8;quad('Front',mat('pub',lambda:tex(D+'../fv/img/'+PUB+'.png',em=1.2)),((1,v0),(0,v0),(0,v0+.125),(1,v0+.125)));continue
            i=t['i'].split('/')[-1];n=I.get(i);w,h=(p['s'][0] if t['f'] in('Front','Back','Top','Bottom') else p['s'][2])/t['u'],(p['s'][1] if t['f'] not in('Top','Bottom') else p['s'][2])/t['v'];o_=t['ou']/t['u']
            f=E+n+'.png' if n else D+'../fv/img/'+old[i]+'.png'
            quad(t['f'],mat((f,tuple(t['c'])),lambda:tex(f,t['c'],True)),((o_+w,0),(o_,0),(o_,h),(o_+w,h)))
        if p['t']>=.99:continue
        m=mat((tuple(p['c']),p['m']),lambda:uni(p['c'],p['m']=='Neon',{'Metal':.4,'Glass':.1}.get(p['m'],.7)))
        if p.get('sh')=='Cylinder':
            k=12;v=[];f=[]
            for a in(-1,1):v+=[(a*s[0],s[1]*math.cos(2*math.pi*j/k),s[2]*math.sin(2*math.pi*j/k)) for j in range(k)]
            f=[(j,(j+1)%k,k+(j+1)%k,k+j) for j in range(k)]+[tuple(range(k))[::-1],tuple(range(k,2*k))]
        else:v=[(a*s[0],b*s[1],c_*s[2]) for a in(-1,1) for b in(-1,1) for c_ in(-1,1)];f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
        me=bpy.data.meshes.new('p');me.from_pydata(v,[],f);me.materials.append(m);pose(me)
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.40,.50,.70,1);w.node_tree.nodes['Background'].inputs[1].default_value=.55
PUB={v:k for k,v in json.load(open('../fv/ids.json')).items()} and next(v for v in json.load(open('../fv/ids.json')).values() if 'ub' in v)
def soleil(d=(.35,-1,.45),e=3.4):
    q=bpy.data.lights.new('s','SUN');q.energy=e;q.angle=.03;q.color=(1,.95,.88);o=bpy.data.objects.new('s',q);sc.collection.objects.link(o);o.rotation_euler=(R.to_3x3()@Vector(d)).to_track_quat('-Z','Y').to_euler()
def ballon(p,r=.5):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=r,location=R@Vector(p));o=bpy.context.object;bpy.ops.object.shade_smooth();m=bpy.data.materials.new('b');m.use_nodes=True;t=m.node_tree;b=t.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=.35;v=t.nodes.new('ShaderNodeTexVoronoi');v.feature='DISTANCE_TO_EDGE';v.inputs['Scale'].default_value=1.55/r*.62;c=t.nodes.new('ShaderNodeTexCoord');t.links.new(c.outputs['Object'],v.inputs['Vector']);k=t.nodes.new('ShaderNodeValToRGB');k.color_ramp.elements[0].position=.02;k.color_ramp.elements[0].color=(.02,.025,.03,1);k.color_ramp.elements[1].position=.05;k.color_ramp.elements[1].color=(.86,.87,.88,1);t.links.new(v.outputs[0],k.inputs[0]);t.links.new(k.outputs[0],b.inputs[0]);o.data.materials.append(m)
if __name__=='__main__':
    stade();soleil();ballon((3.2,.62,60))
    TIR=dict(Root=(-10,0,0),RightHip=(-55,0,0),RightKnee=(-75,0,0),Waist=(8,-22,0),LeftShoulder=(40,0,-60),RightShoulder=(-40,0,20))
    J_=[('FR2SOR',1,COURSE,(0,55,180),'9b'),('FR1LEN',0,COURSE,(5,62,30),'4n'),('FR1LEN',4,{},(-9,80,0),'3n'),('FR2SOR',3,COURSE,(16,78,170),'11b'),('GAR1',2,dict(LeftShoulder=(0,0,-35),RightShoulder=(0,0,35),LeftKnee=(-25,0,0),RightKnee=(-25,0,0),LeftHip=(20,0,0),RightHip=(20,0,0)),(0,126,0),'1b'),('FR1LEN',2,COURSE,(-20,52,60),'8n'),('FR2SOR',0,COURSE,(-26,70,200),'7b')]
    for k,t,p,(x,z,a),n in J_:joueur(k,t,p,T(x,z,a),n)
    cam((0,10.5,34),(1,3,72),24,'scene.png',1280,640,20)
