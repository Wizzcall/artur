"""Scène 3D (Blender/Cycles) : ordinateur portable sur un bureau, la nuit du 31 décembre.
Rend des passes séparées (ambiance, lumière d'écran, lumière de feu d'artifice, masques)
que intro.py recompose ensuite avec l'interface animée.
  python scene_bureau.py <dossier_sortie> <large|close> <largeur_px> <samples> [amb,feu,ecran,m_ecran,m_fen,fond]"""
import bpy, sys, math, random, json
from mathutils import Vector
out, shot, RW, SPP = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
PASSES = (sys.argv[5] if len(sys.argv) > 5 else 'amb,feu,ecran,m_ecran,m_fen,fond').split(',')
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene; D = bpy.data; col = S.collection

# ---------- matériaux ----------
def mat(name, color, rough=.5, metal=0, coat=0, emit=None, es=0, trans=0, noise=None, bump=0, spec=.5):
    m = D.materials.new(name); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF']
    b.inputs['Base Color'].default_value = (*color, 1)
    b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    b.inputs['Coat Weight'].default_value = coat; b.inputs['Transmission Weight'].default_value = trans
    b.inputs['Specular IOR Level'].default_value = spec
    if emit: b.inputs['Emission Color'].default_value = (*emit, 1); b.inputs['Emission Strength'].default_value = es
    if noise:
        tc = n.new('ShaderNodeTexCoord'); t = n.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = noise
        t.inputs['Detail'].default_value = 8; l.new(tc.outputs['Object'], t.inputs['Vector'])
        r = n.new('ShaderNodeMapRange'); r.inputs['To Min'].default_value = rough*.75; r.inputs['To Max'].default_value = min(1, rough*1.35)
        l.new(t.outputs['Fac'], r.inputs['Value']); l.new(r.outputs['Result'], b.inputs['Roughness'])
        if bump:
            bp = n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = .02
            l.new(t.outputs['Fac'], bp.inputs['Height']); l.new(bp.outputs['Normal'], b.inputs['Normal'])
    return m
def wood():
    m = D.materials.new('bois'); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF']
    tc = n.new('ShaderNodeTexCoord'); mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (.16, 2.6, 1)
    l.new(tc.outputs['Object'], mp.inputs['Vector'])
    a = n.new('ShaderNodeTexNoise'); a.inputs['Scale'].default_value = 1.6; a.inputs['Detail'].default_value = 12; a.inputs['Distortion'].default_value = .9
    f = n.new('ShaderNodeTexNoise'); f.inputs['Scale'].default_value = 14; f.inputs['Detail'].default_value = 10
    l.new(mp.outputs[0], a.inputs['Vector']); l.new(mp.outputs[0], f.inputs['Vector'])
    mx = n.new('ShaderNodeMath'); mx.operation = 'MULTIPLY_ADD'; mx.inputs[1].default_value = .35
    l.new(f.outputs['Fac'], mx.inputs[0]); l.new(a.outputs['Fac'], mx.inputs[2])
    r = n.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    e[0].position = .45; e[0].color = (.045, .02, .009, 1); e[1].position = .9; e[1].color = (.23, .115, .052, 1)
    l.new(mx.outputs[0], r.inputs[0]); l.new(r.outputs[0], b.inputs['Base Color'])
    rr = n.new('ShaderNodeMapRange'); rr.inputs['To Min'].default_value = .28; rr.inputs['To Max'].default_value = .52
    l.new(f.outputs['Fac'], rr.inputs['Value']); l.new(rr.outputs[0], b.inputs['Roughness'])
    bp = n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = .12; bp.inputs['Distance'].default_value = .01
    l.new(mx.outputs[0], bp.inputs['Height']); l.new(bp.outputs[0], b.inputs['Normal'])
    return m
ALU = mat('alu', (.33, .34, .36), .34, 1, noise=60); KEY = mat('touche', (.012, .012, .014), .5, noise=40)
BLK = mat('noir', (.006, .006, .007), .22); WELL = mat('fond', (.01, .01, .011), .6)
LEG = mat('legende', (.8, .8, .8), .5, emit=(.8, .9, 1), es=.35)
GLASS = mat('dalle', (.002, .002, .003), .13, spec=.5)

# ---------- helpers ----------
def box(name, size, loc, m, bev=.02, seg=3, parent=None, rot=(0, 0, 0)):
    x, y, z = [s/2 for s in size]
    me = D.meshes.new(name)
    me.from_pydata([(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)], [],
                   [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
    o = D.objects.new(name, me); col.objects.link(o); o.location = loc; o.rotation_euler = rot; me.materials.append(m)
    if bev:
        b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = seg
        for p in me.polygons: p.use_smooth = True
        o.modifiers.new('n', 'WEIGHTED_NORMAL')
    o.parent = parent; return o
def slab(name, w, d, h, r, loc, m, parent=None, bev=.025):
    """Plaque aux coins arrondis."""
    pts = []
    for cx, cy, a0 in ((w/2-r, d/2-r, 0), (-w/2+r, d/2-r, 90), (-w/2+r, -d/2+r, 180), (w/2-r, -d/2+r, 270)):
        for i in range(13):
            a = math.radians(a0+i*7.5); pts.append((cx+r*math.cos(a), cy+r*math.sin(a)))
    n = len(pts); v = [(x, y, 0) for x, y in pts]+[(x, y, h) for x, y in pts]
    f = [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]
    me = D.meshes.new(name); me.from_pydata(v, [], f); o = D.objects.new(name, me); col.objects.link(o)
    o.location = loc; me.materials.append(m); o.parent = parent
    if bev:
        b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 4; b.limit_method = 'ANGLE'
    for p in me.polygons: p.use_smooth = True
    o.modifiers.new('n', 'WEIGHTED_NORMAL'); return o
def lathe(name, prof, loc, m, seg=96):
    v, f = [], []; k = len(prof)
    for i in range(seg):
        a = 2*math.pi*i/seg; v += [(r*math.cos(a), r*math.sin(a), z) for r, z in prof]
    for i in range(seg):
        for j in range(k-1):
            f.append((i*k+j, ((i+1) % seg)*k+j, ((i+1) % seg)*k+j+1, i*k+j+1))
    me = D.meshes.new(name); me.from_pydata(v, [], f); o = D.objects.new(name, me); col.objects.link(o); o.location = loc
    me.materials.append(m)
    for p in me.polygons: p.use_smooth = True
    return o
def txt(s, size, loc, m, parent=None):
    c = D.curves.new('t', 'FONT'); c.body = s; c.size = size; c.align_x = 'CENTER'; c.align_y = 'CENTER'
    o = D.objects.new('t', c); col.objects.link(o); o.location = loc; c.materials.append(m); o.parent = parent; return o
def light(name, kind, loc, target, power, color, size=1, sy=None):
    d = D.lights.new(name, kind); d.energy = power; d.color = color
    if kind == 'AREA':
        d.size = size
        if sy: d.shape = 'RECTANGLE'; d.size_y = sy
    else: d.shadow_soft_size = size
    o = D.objects.new(name, d); col.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(target)-Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); return o

# ---------- bureau, murs, fenêtre ----------
box('bureau', (18, 9, .35), (0, 1.0, -.175), wood(), .04)
WALL = mat('mur', (.16, .165, .18), .9, noise=30, bump=.15); FR = mat('cadre', (.03, .03, .034), .4)
Y = 7.5
box('mur_g', (14, .4, 24), (-12.2, Y, 4), WALL, 0); box('mur_d', (14, .4, 24), (13.6, Y, 4), WALL, 0)
box('mur_b', (13, .4, 6), (.7, Y, -2.6), WALL, 0)
for x in (-5.2, .75, 6.6): box('m', (.22, .3, 16), (x, Y-.1, 7.5), FR, .03)
box('m', (12, .5, .22), (.7, Y-.15, .45), FR, .03)
CUR = mat('rideau', (.055, .06, .08), .95)
for cx in (-6.1, 7.6):       # rideaux plissés
    v, f = [], []; N = 160
    for i in range(N+1):
        x = cx-1.5+3*i/N; yy = Y-.65+.17*math.sin(i*.55)+.06*math.sin(i*.23+1); v += [(x, yy, -4), (x, yy, 16)]
    for i in range(N): f.append((2*i, 2*i+2, 2*i+3, 2*i+1))
    me = D.meshes.new('r'); me.from_pydata(v, [], f); o = D.objects.new('r', me); col.objects.link(o); me.materials.append(CUR)
    for p in me.polygons: p.use_smooth = True

# ---------- ville (vrais points lumineux, le bokeh vient de l'optique) ----------
city = []
def em(name, c, s):
    m = mat(name, (0, 0, 0), 1, emit=c, es=s); return m
CM = [em('c%d' % i, c, s) for i, (c, s) in enumerate([((1, .55, .2), 60), ((1, .72, .42), 50), ((1, .85, .65), 45), ((.6, .78, 1), 40), ((1, .12, .07), 45)])]
me = D.meshes.new('pt'); 
for i in range(230):
    x = random.uniform(-75, 80); z = random.choice([random.uniform(-14, 4), random.gauss(0, 7)]); y = random.uniform(80, 115)
    if z > 17: continue
    r = random.uniform(.10, .24); o = box('p', (r, .05, r), (x, y, z), random.choices(CM, [5, 5, 4, 2, 1])[0], 0); city.append(o)
SKY = em('ciel', (.03, .05, .11), .22); box('ciel', (400, .1, 200), (0, 140, 40), SKY, 0); 
BAT = mat('bat', (.008, .009, .013), 1, emit=(.012, .016, .03), es=.35)
for i in range(26): h = random.uniform(8, 26); box('b', (random.uniform(5, 11), 4, h), (-80+i*6.4, 122, h/2-16), BAT, 0)

# ---------- ordinateur ----------
slab('base', 3.42, 2.36, .13, .13, (0, 0, .03), ALU)
slab('puits', 2.98, 1.12, .004, .05, (0, .42, .1575), WELL, bev=0)
rows = [(["esc"]+["F%d" % i for i in range(1, 13)]+["⏻"], .11), (list("²&é\"'(-è_çà)=")+["⌫"], .19),
        (["⇥"]+list("AZERTYUIOP^$")+["⏎"], .19), (["⇪"]+list("QSDFGHJKLMù*")+[""], .19),
        (["⇧"]+list("<WXCVBN,;:!")+["⇧"], .19), (["fn", "ctrl", "⌥", "⌘", "", "⌘", "⌥", "◂", "▾", "▸"], .19)]
y = .93
for ri, (ks, h) in enumerate(rows):
    y -= h/2; n = len(ks); gap = .028; tot = 2.92
    w = [1.0]*n
    if ri == 1: w[-1] = 1.5
    if ri == 2: w[0] = 1.5
    if ri == 3: w[0] = 1.65; w[-1] = .85
    if ri == 4: w[0] = 1.25; w[-1] = 2.25
    if ri == 5: w = [1, 1, 1, 1.25, 5.4, 1.25, 1, 1, 1, 1]
    u = (tot-gap*(n-1))/sum(w); x = -tot/2
    for k, ww in zip(ks, w):
        W = ww*u; box('k', (W, h-gap, .03), (x+W/2, y, .172), KEY, .012, 3)
        if k: txt(k, .042 if len(k) > 1 else .07, (x+W/2, y, .1885), LEG)
        x += W+gap
    y -= h/2
slab('pad', 1.32, .78, .003, .05, (0, -.66, .1595), mat('pad', (.29, .30, .32), .28, 1), bev=0)
for sx in (-1.6, 1.6): slab('hp', .1, 1.0, .002, .02, (sx, .42, .1595), WELL, bev=0)
box('charn', (2.7, .1, .1), (0, 1.13, .16), BLK, .04)
hinge = D.objects.new('h', None); col.objects.link(hinge); hinge.location = (0, 1.14, .17); TILT = 20
hinge.rotation_euler = (math.radians(90-TILT), 0, 0)     # local : x droite, y haut, z vers l'utilisateur
slab('capot', 3.42, 2.3, .07, .13, (0, 1.17, -.075), ALU, hinge)
slab('bord', 3.36, 2.24, .006, .11, (0, 1.17, -.006), BLK, hinge, bev=0)
SW, SH, SY = 3.2, 2.0, 1.21
me = D.meshes.new('ecran'); me.from_pydata([(-SW/2, SY-SH/2, .002), (SW/2, SY-SH/2, .002), (SW/2, SY+SH/2, .002), (-SW/2, SY+SH/2, .002)], [], [(0, 1, 2, 3)])
scr = D.objects.new('ecran', me); col.objects.link(scr); scr.parent = hinge; me.materials.append(GLASS)
slab('cam', .04, .04, .002, .019, (0, 2.245, 0), mat('cam', (.02, .02, .05), .05), hinge, bev=0)

# ---------- objets de vie ----------
CER = mat('ceram', (.018, .035, .10), .22, coat=.6, noise=8)
mug = lathe('mug', [(0, .02), (.36, .02), (.40, .06), (.41, .9), (.40, .93), (.375, .9), (.365, .12), (0, .09)], (2.75, .55, 0), CER)
lathe('cafe', [(0, .72), (.372, .72)], (2.75, .55, 0), mat('cafe', (.018, .007, .003), .05))
bpy.ops.mesh.primitive_torus_add(location=(3.2, .47, .47), rotation=(math.pi/2, 0, -.18), major_radius=.25, minor_radius=.055, major_segments=64, minor_segments=24)
bpy.context.object.data.materials.append(CER); [setattr(p, 'use_smooth', True) for p in bpy.context.object.data.polygons]
slab('tel', .72, 1.5, .08, .1, (2.6, -.95, .001), BLK).rotation_euler = (0, 0, -.22)
PAP = mat('papier', (.62, .59, .53), .85); CUI = mat('carnet', (.16, .012, .02), .55, noise=50, bump=.3)
for z, m, s in ((0, CUI, 1), (.03, PAP, .97), (.17, CUI, 1)): slab('carnet', 1.45*s, 2.05*s, .03 if m is CUI else .14, .05, (-2.95, -.2, z), m, bev=.008).rotation_euler = (0, 0, .2)
st = box('stylo', (1.35, .085, .085), (-2.85, -.15, .245), mat('stylo', (.02, .02, .022), .2, .6), .04, 4, rot=(0, 0, 1.05))
# lampe de bureau à gauche
LM = mat('lampe', (.02, .02, .022), .35, .7)
lathe('pied', [(0, .1), (.55, .1), (.6, .06), (.6, 0)], (-4.3, 2.6, 0), LM)
lathe('tige', [(.04, 0), (.04, 3.3)], (-4.3, 2.6, 0), LM, 24)
ABJ = mat('abj', (.62, .47, .32), .9, emit=(1, .50, .19), es=1.0)
_n, _l = ABJ.node_tree.nodes, ABJ.node_tree.links            # tissu : plus lumineux au niveau de l'ampoule
_tc = _n.new('ShaderNodeTexCoord'); _s = _n.new('ShaderNodeSeparateXYZ'); _l.new(_tc.outputs['Object'], _s.inputs[0])
_r = _n.new('ShaderNodeValToRGB'); _m = _n.new('ShaderNodeMapRange'); _m.inputs['From Min'].default_value = 2.75; _m.inputs['From Max'].default_value = 4
_l.new(_s.outputs['Z'], _m.inputs['Value']); _l.new(_m.outputs[0], _r.inputs[0]); _e = _r.color_ramp.elements
_e[0].position = 0; _e[0].color = (.42, .17, .05, 1); _e[1].position = 1; _e[1].color = (.16, .05, .012, 1); _k = _e.new(.36); _k.color = (.78, .38, .14, 1)
_w = _n.new('ShaderNodeTexNoise'); _w.inputs['Scale'].default_value = 26; _w.inputs['Detail'].default_value = 6; _mp = _n.new('ShaderNodeMapping'); _mp.inputs['Scale'].default_value = (1, 1, 9)
_l.new(_tc.outputs['Object'], _mp.inputs[0]); _l.new(_mp.outputs[0], _w.inputs['Vector']); _x = _n.new('ShaderNodeMixRGB'); _x.blend_type = 'MULTIPLY'; _x.inputs[0].default_value = .45
_l.new(_r.outputs[0], _x.inputs[1]); _l.new(_w.outputs['Fac'], _x.inputs[2]); _l.new(_x.outputs[0], _n['Principled BSDF'].inputs['Emission Color'])
lathe('abj', [(.95, 2.75), (.955, 2.79), (.62, 3.96), (.615, 4.0)], (-4.3, 2.6, 0), ABJ)
# câble d'alimentation et post-it
_c = D.curves.new('cable', 'CURVE'); _c.dimensions = '3D'; _c.bevel_depth = .032; _c.bevel_resolution = 6; _sp = _c.splines.new('BEZIER'); _P = [(-1.72, .75, .09), (-2.25, 1.0, .035), (-2.75, 1.9, .034), (-2.2, 2.9, .034), (-3.1, 4.2, .034), (-3.0, 5.6, .034)]
_sp.bezier_points.add(len(_P)-1)
for _b, _q in zip(_sp.bezier_points, _P): _b.co = _q; _b.handle_left_type = _b.handle_right_type = 'AUTO'
_o = D.objects.new('cable', _c); col.objects.link(_o); _c.materials.append(mat('cable', (.55, .55, .56), .5)); box('prise', (.2, .11, .07), (-1.78, .75, .09), mat('prise', (.6, .6, .61), .4), .03)
_v = [(-.33+.66*i/8, y, .012+(.10*(i/8)**3 if y < 0 else 0)) for y in (-.33, .33) for i in range(9)]; _me = D.meshes.new('postit'); _me.from_pydata(_v, [], [(i, i+1, i+10, i+9) for i in range(8)])
_o = D.objects.new('postit', _me); col.objects.link(_o); _o.location = (2.05, -.62, 0) if False else (1.98, 1.55, .0); _o.rotation_euler = (0, 0, .25); _me.materials.append(mat('postit', (.80, .62, .10), .85))
# ballon posé à droite, au fond (pentagones noirs)
bpy.ops.mesh.primitive_uv_sphere_add(radius=1.1, segments=640, ring_count=400, location=(4.7, 3.3, 1.1), rotation=(.5, .3, .4)); ball = bpy.context.object
bw, bb = mat('blanc', (.72, .72, .74), .38, coat=.2), mat('pent', (.012, .02, .07), .35, coat=.2)
ball.data.materials.append(bw); ball.data.materials.append(bb)
g = (1+5**.5)/2; ico = [Vector(p).normalized() for a in (1, -1) for b in (g, -g) for p in ((0, a, b), (a, b, 0), (b, 0, a))]
for p in ball.data.polygons:
    p.use_smooth = True; p.material_index = int(max(p.center.normalized().dot(i) for i in ico) > .935)

# ---------- lumières ----------
amb = [light('lampe', 'POINT', (-4.3, 2.6, 3.2), (0, 0, 0), 330, (1, .58, .27), .35),
       light('lune', 'AREA', (1, 6.9, 6), (0, 0, 0), 60, (.38, .55, 1), 9, 8),
       light('fill', 'AREA', (3, -8, 9), (0, 0, 0), 75, (.6, .7, 1), 7)]
fw = light('feu', 'AREA', (1, 6.95, 5.5), (0, -1, 0), 700, (1, 1, 1), 9, 7)
W = D.worlds.new('w'); S.world = W; W.use_nodes = True; bg = W.node_tree.nodes['Background']; bg.inputs[0].default_value = (.3, .4, .7, 1); bg.inputs[1].default_value = .006

# ---------- caméra ----------
c = D.cameras.new('cam'); cam = D.objects.new('cam', c); col.objects.link(cam); S.camera = cam
if shot == 'large': pos, tgt, c.lens, c.dof.aperture_fstop = (1.75, -8.6, 3.5), (.12, 1.0, 1.42), 46, .55
else: pos, tgt, c.lens, c.dof.aperture_fstop = (-.95, -4.3, 1.75), (.02, 1.4, 1.24), 50, .32
cam.location = pos; cam.rotation_euler = (Vector(tgt)-Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
bpy.context.view_layer.update()
c.dof.use_dof = True; c.dof.aperture_blades = 9
sc = scr.matrix_world @ Vector((0, SY, 0)); c.dof.focus_distance = (cam.matrix_world.inverted() @ sc).z*-1

# ---------- rendu ----------
R = S.render; R.engine = 'CYCLES'; R.resolution_x = RW; R.resolution_y = RW*9//16; R.resolution_percentage = 100
C = S.cycles; C.device = 'CPU'; C.use_denoising = True; C.denoiser = 'OPENIMAGEDENOISE'; C.max_bounces = 7; C.use_adaptive_sampling = True; C.adaptive_threshold = .015
C.sample_clamp_indirect = 6; C.caustics_reflective = False; C.caustics_refractive = False
S.view_settings.view_transform = 'Raw'; R.image_settings.file_format = 'OPEN_EXR'; R.image_settings.color_depth = '16'
from bpy_extras.object_utils import world_to_camera_view as w2c
q = []
for v in (3, 2, 1, 0):      # HG, HD, BD, BG
    p = w2c(S, cam, scr.matrix_world @ me.vertices[v].co) if False else w2c(S, cam, scr.matrix_world @ scr.data.vertices[v].co); q.append((p.x, 1-p.y))
json.dump(q, open(f'{out}/{shot}_quad.json', 'w'))
def go(n, spp, dn=True):
    if n not in PASSES: return
    C.samples = spp; C.use_denoising = dn; R.filepath = f'{out}/{shot}_{n}.exr'; bpy.ops.render.render(write_still=True); print('OK', n, flush=True)
EM = mat('emi', (0, 0, 0), 1, emit=(1, 1, 1), es=1)
if 'fond' in PASSES:          # ville et fenêtre seules, pour le décalage de parallaxe
    keep = ('p', 'b', 'ciel'); hid = [o for o in col.objects if o.type in ('MESH', 'FONT', 'CURVE') and o.name.split('.')[0] not in keep and not o.hide_render]
    for o in hid: o.hide_render = True
    fw.hide_render = True; go('fond', SPP)
    for o in hid: o.hide_render = False
fw.hide_render = True; go('amb', SPP)
for l in amb: l.hide_render = True
bg.inputs[1].default_value = 0; ABJ.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 0
LEG.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 0
for o in list(col.objects):
    if o.name.split('.')[0] in ('p', 'b', 'ciel'): o.hide_render = True
fw.hide_render = False; go('feu', SPP//2)
fw.hide_render = True; scr.data.materials[0] = EM; go('ecran', SPP)
# masques : tout noir, seul l'élément émet
K = mat('k', (0, 0, 0), 1, spec=0)
S.view_layers[0].material_override = None
for o in col.objects:
    if o.type in ('MESH', 'FONT', 'CURVE') and o is not scr:
        for i in range(max(1, len(o.data.materials))):
            if len(o.data.materials): o.data.materials[i] = K
C.max_bounces = 0; go('m_ecran', 64, False)
scr.data.materials[0] = K; bg.inputs[0].default_value = (1, 1, 1, 1); bg.inputs[1].default_value = 1; go('m_fen', 64, False)
