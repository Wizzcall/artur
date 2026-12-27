"""Exporte le monstre en un fichier .glb texturé, à importer dans Studio (Accueil > Importer 3D).
Lancer : pip install numpy scikit-image fast-simplification xatlas pygltflib pillow scipy && python3 tools/export_glb.py"""
import io, os, struct, json
import numpy as np, xatlas
from PIL import Image
from scipy import ndimage
import sculpt
from sculpt import V, noise, fbm

# Place de chaque morceau dans le fichier : elle sert aussi au jeu à retrouver l'orientation
AT = {"Head": (0, 9.4, 0), "Jaw": (0, 9.1, 0), "Hair": (0, 9.4, 0), "UpperTorso": (0, 7, 0), "LowerTorso": (0, 4.95, 0),
      "UpperArm": (1.3, 6.4, 0), "LowerArm": (1.4, 3.9, 0), "Hand": (1.45, 2.2, 0), "LeftHand": (-1.45, 2.2, 0),
      "UpperLeg": (0.5, 3.4, 0), "LowerLeg": (0.5, 0.95, 0), "Foot": (0.5, -0.4, 0)}
SIZE = {"Head": 1024, "UpperTorso": 1024, "Hair": 512}

def relief(name, p):
    """Micro-relief ajouté à la surface : pores, plis, fibres"""
    if name == "Hair":
        return noise(p * V(1, 0.06, 1), 90, 71) * 0.006
    return (noise(p, 42, 72) * 0.0045 + noise(p, 80, 73) * 0.002
            + np.abs(noise(p * V(1, 2.6, 1), 13, 74) - 0.5) * 0.014)

def bake(name):
    v, f, n, _ = sculpt.build(name)
    remap, idx, uv = xatlas.parametrize(v.astype(np.float32), f.astype(np.uint32), n.astype(np.float32))
    pos, nor = v[remap], n[remap]; size = SIZE.get(name, 512)
    P = np.zeros((size, size, 3)); N = np.zeros_like(P); T = np.zeros_like(P); mask = np.zeros((size, size), bool)
    for tri in idx:  # chaque pixel de la texture retrouve son point sur le corps
        a, b, c = uv[tri] * size - 0.5
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, size - 1), min(y1, size - 1)
        e1, e2 = b - a, c - a; det = e1[0] * e2[1] - e1[1] * e2[0]
        if abs(det) < 1e-9 or x1 < x0 or y1 < y0: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); dx, dy = gx - a[0], gy - a[1]
        w1 = (dx * e2[1] - dy * e2[0]) / det; w2 = (e1[0] * dy - e1[1] * dx) / det; w0 = 1 - w1 - w2
        inside = (w0 >= -1e-3) & (w1 >= -1e-3) & (w2 >= -1e-3)
        if not inside.any(): continue
        W = np.stack([w0, w1, w2], -1)[inside]; yy, xx = gy[inside], gx[inside]
        P[yy, xx], N[yy, xx] = W @ pos[tri], W @ nor[tri]
        p1, p2 = pos[tri[1]] - pos[tri[0]], pos[tri[2]] - pos[tri[0]]
        T[yy, xx] = (p1 * e2[1] - p2 * e1[1]) / det  # direction de u croissant
        mask[yy, xx] = True
    p, nn, t = P[mask], N[mask], T[mask]
    nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    fields = sculpt.fields_of(name)
    p = p - nn * np.clip(fields(p)[0], -0.05, 0.05)[:, None]  # posé sur la vraie sculpture
    e = 0.007
    height = lambda q: fields(q)[0] - relief(name, q)
    g = np.stack([height(p + V(*(e * (i == k) for i in range(3)))) - height(p - V(*(e * (i == k) for i in range(3)))) for k in range(3)], -1)
    g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    t = t - nn * np.einsum("ij,ij->i", t, nn)[:, None]; t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    b = np.cross(nn, t)
    # Sens de v : l'image a son origine en haut, le vert d'une carte de relief pointe vers le haut
    uvs_flip = np.sign(np.einsum("ij,ij->i", np.cross(pos[idx[:, 1]] - pos[idx[:, 0]], pos[idx[:, 2]] - pos[idx[:, 0]]), nor[idx[:, 0]]))
    e1, e2 = uv[idx[:, 1]] - uv[idx[:, 0]], uv[idx[:, 2]] - uv[idx[:, 0]]
    hand = np.sign(np.median(np.sign(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) * uvs_flip))
    local = np.stack([np.einsum("ij,ij->i", g, t), np.einsum("ij,ij->i", g, b) * -hand, np.maximum(np.einsum("ij,ij->i", g, nn), 0.15)], -1)
    local /= np.linalg.norm(local, axis=1, keepdims=True)
    color = sculpt.paint(name, p, nn) * (0.8 + 0.4 * noise(p, 60, 75)[:, None])
    images = []
    for data, empty in ((np.clip(color, 0, 255), 60), ((local * 0.5 + 0.5) * 255, 0)):
        im = np.zeros((size, size, 3)); im[mask] = data
        near = ndimage.distance_transform_edt(~mask, return_distances=False, return_indices=True)
        images.append(Image.fromarray(np.round(im[near[0], near[1]]).astype(np.uint8)))
    return name, pos, nor, uv, idx, images

if __name__ == "__main__":
    from multiprocessing import Pool
    with Pool(4) as pool:
        baked = pool.map(bake, list(sculpt.PARTS), chunksize=1)
    out, blob, layout = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name="MonstreSculpte", children=[])],
        meshes=[], accessors=[], bufferViews=[], images=[], textures=[], materials=[], samplers=[{}]), bytearray(), []
    def view(data, target=None):
        while len(blob) % 4: blob.append(0)
        out["bufferViews"].append({**dict(buffer=0, byteOffset=len(blob), byteLength=len(data)), **({"target": target} if target else {})}); blob.extend(data)
        return len(out["bufferViews"]) - 1
    def accessor(array, kind, component, target):
        a = dict(bufferView=view(array.tobytes(), target), componentType=component, count=len(array) if kind != "SCALAR" else array.size, type=kind)
        if kind == "VEC3": a["min"], a["max"] = array.min(0).tolist(), array.max(0).tolist()
        out["accessors"].append(a); return len(out["accessors"]) - 1
    def add(name, pos, nor, uv, idx, material):
        mesh = dict(name="Monstre_" + name, primitives=[dict(attributes=dict(
            POSITION=accessor(pos.astype("<f4"), "VEC3", 5126, 34962), NORMAL=accessor(nor.astype("<f4"), "VEC3", 5126, 34962),
            TEXCOORD_0=accessor(uv.astype("<f4"), "VEC2", 5126, 34962)), indices=accessor(idx.astype("<u4").ravel(), "SCALAR", 5125, 34963), material=material)])
        out["meshes"].append(mesh); out["nodes"].append(dict(name="Monstre_" + name, mesh=len(out["meshes"]) - 1, translation=list(AT[name])))
        out["nodes"][0]["children"].append(len(out["nodes"]) - 1)
        lo, hi = pos.min(0), pos.max(0); c = (lo + hi) / 2; w = c + V(*AT[name]); d = hi - lo
        layout.append(f'\t{name} = {{ center = Vector3.new({c[0]:.4f}, {c[1]:.4f}, {c[2]:.4f}), at = Vector3.new({w[0]:.4f}, {w[1]:.4f}, {w[2]:.4f}) }},')
    for name, pos, nor, uv, idx, images in baked:
        ids = []
        for im, label in zip(images, ("color", "normal")):
            f = io.BytesIO(); im.save(f, "PNG", optimize=True)
            out["images"].append(dict(name=f"Monstre_{name}_{label}", mimeType="image/png", bufferView=view(f.getvalue())))
            out["textures"].append(dict(source=len(out["images"]) - 1, sampler=0)); ids.append(len(out["textures"]) - 1)
        out["materials"].append(dict(name="Monstre_" + name, normalTexture=dict(index=ids[1]),
            pbrMetallicRoughness=dict(baseColorTexture=dict(index=ids[0]), metallicFactor=0, roughnessFactor=0.62)))
        add(name, pos, nor, uv, idx, len(out["materials"]) - 1)
        if name == "Hand":  # la gauche : miroir, relief inversé en x
            f = io.BytesIO(); a = np.array(images[1]); im = Image.fromarray(a)
            add("LeftHand", pos * V(-1, 1, 1), nor * V(-1, 1, 1), uv, idx[:, [0, 2, 1]], len(out["materials"]) - 1)
        print(name, len(pos), "sommets", len(idx), "triangles", images[0].size)
    out["buffers"] = [dict(byteLength=len(blob))]
    text = json.dumps(out).encode(); text += b" " * (-len(text) % 4); blob += b"\0" * (-len(blob) % 4)
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    with open(os.path.join(root, "Monstre.glb"), "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    open(os.path.join(root, "src/shared/MonsterLayout.luau"), "w").write("-- Généré par tools/export_glb.py\n-- center : milieu du morceau dans son membre ; at : sa place dans Monstre.glb\nreturn {\n" + "\n".join(layout) + "\n}\n")
