"""Cinq trophées originaux (formes génériques, aucune copie d'un trophée officiel) : ils montent dans la lumière, sous les confettis.
  python trophees.py <sortie> <1..5> <largeur> <samples> [nb_images]"""
import bpy, sys, math, random
from mathutils import Vector
out, K, RW, SPP = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]); NB = int(sys.argv[5]) if len(sys.argv) > 5 else 54
random.seed(K); bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; D = bpy.data; col = S.collection
def mat(n, c, r, m=1, e=None, es=0):
    x = D.materials.new(n); x.use_nodes = True; b = x.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = m
    if e: b.inputs['Emission Color'].default_value = (*e, 1); b.inputs['Emission Strength'].default_value = es
    return x
OR, ARG, NOIR = mat('or', (1, .62, .20), .13), mat('argent', (.82, .84, .88), .09), mat('socle', (.012, .013, .02), .18, 0)
root = D.objects.new('r', None); col.objects.link(root)
def add(o, m, smooth=True):
    if o.name not in col.objects: col.objects.link(o)
    o.data.materials.append(m); o.parent = root
    if smooth:
        for p in o.data.polygons: p.use_smooth = True
    return o
def lathe(prof, m, seg=128, smooth=True, godr=0):
    v, f = [], []; k = len(prof)
    for i in range(seg):
        a = 2*math.pi*i/seg
        for r, z in prof: q = r*(1+godr*math.cos(a*12)*(1 if z > 1.2 else 0)); v.append((q*math.cos(a), q*math.sin(a), z))
    for i in range(seg):
        for j in range(k-1): f.append((i*k+j, ((i+1) % seg)*k+j, ((i+1) % seg)*k+j+1, i*k+j+1))
    me = D.meshes.new('l'); me.from_pydata(v, [], f); o = add(D.objects.new('l', me), m, smooth); return o
def lisse(p, n=8):          # Catmull-Rom
    q = [p[0]]+p+[p[-1]]; r = []
    for i in range(1, len(q)-2):
        for t in [j/n for j in range(n)]: r.append(tuple(.5*((2*q[i][c])+(-q[i-1][c]+q[i+1][c])*t+(2*q[i-1][c]-5*q[i][c]+4*q[i+1][c]-q[i+2][c])*t*t+(-q[i-1][c]+3*q[i][c]-3*q[i+1][c]+q[i+2][c])*t**3) for c in (0, 1)))
    return r+[p[-1]]
def anse(pts, m, ep=.05):
    for s in (1, -1):
        c = D.curves.new('a', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = ep; c.bevel_resolution = 8; c.resolution_u = 24; sp = c.splines.new('BEZIER'); sp.bezier_points.add(len(pts)-1)
        for b, (x, z) in zip(sp.bezier_points, pts): b.co = (s*x, 0, z); b.handle_left_type = b.handle_right_type = 'AUTO'
        o = D.objects.new('a', c); col.objects.link(o); c.materials.append(m); o.parent = root
M = {1: ARG, 2: OR, 3: ARG, 4: ARG, 5: OR}[K]
lathe([(0, 0), (.62, 0), (.62, .05), (.58, .09), (.58, .42), (.55, .46), (0, .46)], NOIR)
lathe([(.585, .16), (.592, .17), (.592, .34), (.585, .35)], OR if M is ARG else ARG)
if K == 1: lathe(lisse([(.34, .46), (.12, .62), (.10, .95), (.5, 1.25), (.92, 1.75), (1.0, 2.05)])+lisse([(1.0, 2.07), (.95, 2.04), (.45, 1.36), (0, 1.25)]), M)      # large coupe évasée
if K == 2:                                                                                       # colonne à facettes et sphère
    lathe([(.42, .46), (.30, .62), (.22, 1.3), (.34, 1.75), (.44, 1.82), (0, 1.84)], M, 8, False); bpy.ops.mesh.primitive_uv_sphere_add(radius=.46, segments=96, ring_count=64, location=(0, 0, 2.2)); add(bpy.context.object, M)
if K == 3: lathe(lisse([(.36, .46), (.16, .6), (.15, .72), (.40, .95), (.60, 1.4), (.60, 1.85), (.46, 2.2), (.52, 2.5)])+lisse([(.52, 2.52), (.47, 2.5), (.41, 2.2), (.4, 1.6), (0, 1.1)]), M, godr=.012); anse([(.47, 2.32), (.80, 2.38), (.90, 1.95), (.76, 1.45), (.52, 1.12)], M, .042)
if K == 4: lathe(lisse([(.36, .46), (.12, .66), (.09, 1.1), (.30, 1.32), (.50, 1.7), (.46, 2.35)])+lisse([(.46, 2.37), (.42, 2.35), (.44, 1.7), (0, 1.36)]), M, godr=.03)      # calice cannelé
if K == 5:                                                                                       # globe dans trois anneaux
    lathe(lisse([(.38, .46), (.14, .66), (.10, 1.0), (.26, 1.22)])+[(0, 1.24)], M); bpy.ops.mesh.primitive_uv_sphere_add(radius=.44, segments=96, ring_count=64, location=(0, 0, 1.82)); add(bpy.context.object, ARG)
    for i in range(3): bpy.ops.mesh.primitive_torus_add(major_radius=.66, minor_radius=.032, major_segments=128, minor_segments=20, location=(0, 0, 1.82), rotation=(1.2, 0, i*math.pi/3*1.0)); add(bpy.context.object, M)
# foule et projecteurs flous derrière
TE = [(.10, .25, 1), (1, .08, .10), (1, .85, .6), (.5, .65, 1)]
EM = [mat('e%d' % i, (0, 0, 0), 1, 0, c, s) for i, (c, s) in enumerate(zip(TE, (9, 8, 13, 8)))]
for i in range(95):
    r = random.uniform(.03, .09); bpy.ops.mesh.primitive_circle_add(vertices=20, radius=r, fill_type='NGON', location=(random.uniform(-11, 11), random.uniform(9, 14), random.uniform(-1.5, 6)), rotation=(math.pi/2, 0, 0)); bpy.context.object.data.materials.append(random.choices(EM, (5, 4, 3, 2))[0])
CF = [mat('c%d' % i, c, .25, m) for i, (c, m) in enumerate([((1, .66, .22), 1), ((.85, .86, .9), 1), ((.02, .06, .4), .4), ((.7, .01, .04), .4)])]; conf = []
for i in range(170):
    a, b = random.uniform(.018, .034), random.uniform(.03, .06); me = D.meshes.new('c'); me.from_pydata([(-a, -b, 0), (a, -b, .008), (a, b, 0), (-a, b, -.008)], [], [(0, 1, 2, 3)]); o = D.objects.new('c', me); col.objects.link(o); me.materials.append(random.choices(CF, (6, 3, 2, 2))[0])
    conf.append((o, random.uniform(-2.6, 2.6), random.uniform(-2.2, 3), random.uniform(0, 5), random.uniform(.5, 1.05), [random.uniform(0, 6) for _ in range(3)], [random.uniform(-5, 5) for _ in range(3)]))
def area(loc, p, c, s, t=(0, 0, 1.6)):
    d = D.lights.new('l', 'AREA'); d.energy = p; d.color = c; d.size = s; o = D.objects.new('l', d); col.objects.link(o); o.location = loc; o.rotation_euler = (Vector(t)-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
area((-4.2, -2.6, 2.6), 520, (1, .84, .66), 4.2); area((4.4, -1.8, 2.2), 330, (.55, .68, 1), 3.6); area((0, -6, 6.5), 330, (1, .93, .85), 4); area((3.6, 1.6, 3), 420, (.25, .42, 1), 1.4); area((-3.4, 2.4, 2), 300, (1, .16, .2), 1.4); area((0, -4, .2), 60, (.7, .8, 1), 3); area((0, 1, 6), 260, (1, .95, .88), .8)
W = D.worlds.new('w'); S.world = W; W.use_nodes = True; W.node_tree.nodes['Background'].inputs[0].default_value = (.006, .010, .03, 1)
c = D.cameras.new('c'); cam = D.objects.new('c', c); col.objects.link(cam); S.camera = cam; c.lens = 47; c.dof.use_dof = True; c.dof.aperture_fstop = .22; c.dof.aperture_blades = 8
R = S.render; R.engine = 'CYCLES'; R.resolution_x = RW; R.resolution_y = RW*9//16; C = S.cycles; C.device = 'CPU'; C.samples = SPP; C.use_denoising = True; C.max_bounces = 5; C.sample_clamp_indirect = 5; C.use_adaptive_sampling = True; C.adaptive_threshold = .04
R.use_persistent_data = True; S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - High Contrast'; S.view_settings.exposure = .35; R.image_settings.file_format = 'JPEG'; R.image_settings.quality = 95
for i in range(NB):
    u = i/53; e = 1-(1-min(1, u*1.25))**3; root.location = (0, 0, -1.25+1.25*e); root.rotation_euler = (0, .05*math.sin(u*5), .5+u*1.7+K); t = i/30
    for o, x, y, z, v, ro, w in conf: o.location = (x+.12*math.sin(t*2+ro[0]), y, (z-v*t*1.5) % 5-.6); o.rotation_euler = [a+b*t*1.6 for a, b in zip(ro, w)]
    a = -.25+.35*u; d = 7.6-.9*e; cam.location = (math.sin(a)*d, -math.cos(a)*d, .75+.3*u); T = Vector((0, 0, 1.36)); cam.rotation_euler = (T-cam.location).to_track_quat('-Z', 'Y').to_euler(); c.dof.focus_distance = d
    R.filepath = f'{out}/t{K}_{i:03d}.jpg'
    if len(sys.argv) > 6 and i not in map(int, sys.argv[6].split(',')): continue
    bpy.ops.render.render(write_still=True)
