# Kit de modélisation low-poly à facettes (style de la Bugatti Atlantic fournie) -> fichiers GLB
# Repère : x vers l'avant, y vers le haut, z vers la droite. Sol en y = 0. Unités : mètres.
import numpy as np, json, struct, math

MATS = {
    "Carrosserie":  ([0.1, 0.1, 0.12], 0.2, 0.42, None),      # vernis satiné : moins « plastique »
    "Carrosserie2": ([0.6, 0.55, 0.45], 0.2, 0.42, None),
    "Chrome":       ([0.62, 0.64, 0.67], 0.85, 0.24, None),
    "Verre":        ([0.1, 0.13, 0.16], 0.05, 0.16, None),
    "Caoutchouc":   ([0.022, 0.023, 0.027], 0.0, 0.9, None),
    "Noir":         ([0.015, 0.018, 0.022], 0.1, 0.7, None),
    "Jante":        ([0.25, 0.26, 0.28], 0.6, 0.4, None),
    "Flanc blanc":  ([0.85, 0.84, 0.8], 0.0, 0.7, None),
    "Cuir":         ([0.42, 0.22, 0.1], 0.0, 0.7, None),
    "Bois":         ([0.42, 0.28, 0.14], 0.0, 0.8, None),
    "Toile":        ([0.3, 0.31, 0.2], 0.0, 0.95, None),
    "Blanc":        ([0.85, 0.85, 0.82], 0.1, 0.5, None),
    "Optiques":     ([0.95, 0.85, 0.6], 0.2, 0.2, [1.0, 0.85, 0.55]),
    "Feux":         ([0.6, 0.03, 0.02], 0.2, 0.3, [0.9, 0.05, 0.03]),
    "Email":        ([0.7, 0.05, 0.05], 0.3, 0.3, None),
}


class Part:
    """Un ensemble de triangles par matière, avec un nom de nœud et une position (pivot)."""
    def __init__(self, name, origin=(0, 0, 0)):
        self.name = name
        self.origin = np.array(origin, float)
        self.tris = {}          # matière -> liste de triangles (3x3)

    def tri(self, m, a, b, c):
        self.tris.setdefault(m, []).append((np.array(a, float), np.array(b, float), np.array(c, float)))

    def quad(self, m, a, b, c, d):
        self.tri(m, a, b, c); self.tri(m, a, c, d)

    def merge(self, other):
        for m, ts in other.tris.items():
            self.tris.setdefault(m, []).extend(ts)


# ------------------------------------------------------------------ profils et lofts

def section(st, n):
    """Points d'une section transversale : superellipse dont la demi-largeur varie entre bas, milieu et haut."""
    x = st["x"]; yb = st["yb"]; yt = st["yt"]
    w = st["w"]; wt = st.get("wt", w); wb = st.get("wb", w); e = st.get("e", 3.0)
    zc = st.get("zc", 0.0)
    cy = (yb + yt) / 2.0; h = (yt - yb) / 2.0
    pts = []
    for k in range(n):
        t = 2 * math.pi * k / n
        c, s = math.cos(t), math.sin(t)
        sy = math.copysign(abs(s) ** (2.0 / e), s)
        sx = math.copysign(abs(c) ** (2.0 / e), c)
        ww = w + (wt - w) * sy if sy > 0 else w + (wb - w) * (-sy)
        pts.append(np.array([x, cy + h * sy, zc + ww * sx]))
    return pts


def loft(part, stations, mat="Carrosserie", n=14, matfn=None, cap=True):
    """Relie des sections successives (triées de l'arrière vers l'avant) en facettes."""
    secs = [section(s, n) for s in stations]
    for i in range(len(secs) - 1):
        A, B = secs[i], secs[i + 1]
        for k in range(n):
            k2 = (k + 1) % n
            a, b, c, d = A[k], A[k2], B[k2], B[k]
            m = mat
            if matfn:
                mid = (a + b + c + d) / 4.0
                nrm = np.cross(c - a, b - d)
                m = matfn(mid, nrm / (np.linalg.norm(nrm) + 1e-9)) or mat
            part.quad(m, a, b, c, d)
    if cap:
        for S, rev in ((secs[0], True), (secs[-1], False)):
            ctr = sum(S) / len(S)
            for k in range(n):
                a, b = S[k], S[(k + 1) % n]
                if rev:
                    part.tri(mat, ctr, b, a)
                else:
                    part.tri(mat, ctr, a, b)
    return secs


def interp(keys, x, idx):
    """Interpolation linéaire d'une valeur dans une liste de clés triées par x."""
    if x <= keys[0][0]:
        return keys[0][idx]
    for a, b in zip(keys, keys[1:]):
        if a[0] <= x <= b[0]:
            t = (x - a[0]) / (b[0] - a[0] + 1e-9)
            return a[idx] + (b[idx] - a[idx]) * t
    return keys[-1][idx]


def body(part, keys, mat="Carrosserie", n=14, e=3.0, step=None, matfn=None, cap=True, zc=0.0):
    """keys : [(x, yb, yt, w, wt, wb)] -> loft ; on insère des sections intermédiaires si step est donné."""
    xs = [k[0] for k in keys]
    if step:
        xs2 = []
        for a, b in zip(xs, xs[1:]):
            m = max(1, int(round((b - a) / step)))
            xs2 += [a + (b - a) * i / m for i in range(m)]
        xs2.append(xs[-1]); xs = xs2
    st = [{"x": x, "yb": interp(keys, x, 1), "yt": interp(keys, x, 2), "w": interp(keys, x, 3),
           "wt": interp(keys, x, 4), "wb": interp(keys, x, 5), "e": e, "zc": zc} for x in xs]
    return loft(part, st, mat, n, matfn, cap)


# ------------------------------------------------------------------ formes de base

def box(part, m, c, s, rz=0.0, ry=0.0):
    c = np.array(c, float); hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
    P = np.array([[x, y, z] for x in (-hx, hx) for y in (-hy, hy) for z in (-hz, hz)])
    cz, sz = math.cos(rz), math.sin(rz); cy_, sy_ = math.cos(ry), math.sin(ry)
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]); Ry = np.array([[cy_, 0, sy_], [0, 1, 0], [-sy_, 0, cy_]])
    P = (Ry @ Rz @ P.T).T + c
    F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for f in F:
        part.quad(m, *[P[i] for i in f])


def cyl(part, m, c, r, h, axis="x", n=12, r2=None):
    """Cylindre (ou cône si r2) le long d'un axe."""
    c = np.array(c, float); r2 = r if r2 is None else r2
    ax = {"x": 0, "y": 1, "z": 2}[axis]; o = [i for i in range(3) if i != ax]
    ring = []
    for k in range(n):
        t = 2 * math.pi * k / n
        a = np.zeros(3); b = np.zeros(3)
        a[ax] = -h / 2; b[ax] = h / 2
        a[o[0]] = r * math.cos(t); a[o[1]] = r * math.sin(t)
        b[o[0]] = r2 * math.cos(t); b[o[1]] = r2 * math.sin(t)
        ring.append((c + a, c + b))
    ca = c.copy(); ca[ax] -= h / 2; cb = c.copy(); cb[ax] += h / 2
    for k in range(n):
        (a0, b0), (a1, b1) = ring[k], ring[(k + 1) % n]
        part.quad(m, a0, a1, b1, b0)
        part.tri(m, ca, a1, a0); part.tri(m, cb, b0, b1)


def ell(part, m, c, r, n=10, rings=6):
    """Ellipsoïde à facettes : r = (rx, ry, rz)."""
    c = np.array(c, float)
    P = []
    for i in range(rings + 1):
        ph = math.pi * i / rings - math.pi / 2
        row = []
        for k in range(n):
            t = 2 * math.pi * k / n
            row.append(c + np.array([r[0] * math.cos(ph) * math.cos(t), r[1] * math.sin(ph), r[2] * math.cos(ph) * math.sin(t)]))
        P.append(row)
    for i in range(rings):
        for k in range(n):
            k2 = (k + 1) % n
            part.quad(m, P[i][k], P[i][k2], P[i + 1][k2], P[i + 1][k])


def fender(part, xc, zc, r, width, front=0.5, rear=0.5, gap=0.07, thick=0.1, drop_f=0.25, drop_r=0.25, mat="Carrosserie", e=4.0, n=10, steps=12, ybase=0.42):
    """Aile en arche au-dessus d'une roue : un ruban épais qui suit la roue et redescend devant/derrière."""
    R = r + gap
    keys = []
    x0 = xc - R - rear; x1 = xc + R + front
    for i in range(steps + 1):
        x = x0 + (x1 - x0) * i / steps
        dx = x - xc
        if abs(dx) <= R:
            y = r + math.sqrt(max(0.0, R * R - dx * dx))
        else:
            y = r
        if dx > R:
            y = r - (dx - R) / max(front, 1e-3) * drop_f
        if dx < -R:
            y = r - (-dx - R) / max(rear, 1e-3) * drop_r
        if ybase is not None:
            y = max(y, ybase)
        keys.append({"x": x, "yb": y - thick * 0.4, "yt": y + thick, "w": width / 2, "wt": width / 2 * 0.85, "wb": width / 2, "e": e, "zc": zc})
    loft(part, keys, mat, n)


def wheel(name, xc, zc, r, width=0.2, style="rayons", whitewall=False, hub="Chrome", n=16):
    """Roue séparée (nœud pivot au moyeu) : pneu, jante, rayons ou enjoliveur."""
    w = Part(name, (xc, r, zc))
    side = 1 if zc > 0 else -1
    # A faceted shoulder breaks the silhouette at each sidewall.
    shoulder = width * 0.18
    rings = [(r * 0.89, -width / 2), (r, -width / 2 + shoulder),
             (r, width / 2 - shoulder), (r * 0.89, width / 2)]
    profiles = [[(radius * math.cos(2 * math.pi * i / n),
                  radius * math.sin(2 * math.pi * i / n), z)
                 for i in range(n)] for radius, z in rings]
    for inner, outer in zip(profiles, profiles[1:]):
        for i in range(n):
            j = (i + 1) % n
            w.quad("Caoutchouc", inner[i], inner[j], outer[j], outer[i])
    for profile, (_, z) in zip((profiles[0], profiles[-1]), (rings[0], rings[-1])):
        for i in range(n):
            j = (i + 1) % n
            a, b = (profile[j], profile[i]) if z < 0 else (profile[i], profile[j])
            w.tri("Caoutchouc", (0, 0, z), a, b)
    if whitewall:
        cyl(w, "Flanc blanc", (0, 0, side * (width / 2 + 0.001)), r * 0.86, 0.004, "z", n)
        cyl(w, "Caoutchouc", (0, 0, side * (width / 2 + 0.002)), r * 0.68, 0.004, "z", n)
    if style == "rayons":
        cyl(w, "Jante", (0, 0, side * 0.01), r * 0.7, width + 0.01, "z", n)
        cyl(w, "Noir", (0, 0, side * 0.02), r * 0.62, width + 0.012, "z", n)
        for k in range(8):
            a = math.pi * k / 8
            box(w, "Chrome", (0, 0, side * (width / 2 + 0.012)), (r * 1.22, 0.02, 0.016), rz=a)
        cyl(w, "Chrome", (0, 0, side * (width / 2 + 0.01)), r * 0.16, 0.06, "z", 8)
    elif style == "simple":
        # jante à rayons vue de loin : un disque sombre et un chapeau de moyeu, sans rayons fins
        cyl(w, "Jante", (0, 0, side * 0.01), r * 0.7, width + 0.01, "z", 14)
        cyl(w, "Chrome", (0, 0, side * (width / 2 + 0.014)), r * 0.2, 0.03, "z", 10, r * 0.13)
    elif style == "disque":
        cyl(w, hub, (0, 0, side * 0.012), r * 0.66, width + 0.012, "z", n)
        cyl(w, "Chrome", (0, 0, side * (width / 2 + 0.015)), r * 0.3, 0.03, "z", 10, r * 0.18)
    elif style == "militaire":
        cyl(w, "Carrosserie", (0, 0, side * 0.012), r * 0.6, width + 0.012, "z", 10)
        cyl(w, "Noir", (0, 0, side * (width / 2 + 0.01)), r * 0.15, 0.04, "z", 8)
    return w


def wheels4(xf, xr, track, r, **kw):
    return [wheel("Roue_AVD", xf, track, r, **kw), wheel("Roue_AVG", xf, -track, r, **kw),
            wheel("Roue_ARD", xr, track, r, **kw), wheel("Roue_ARG", xr, -track, r, **kw)]


def headlight(part, x, y, z, r=0.13, stalk=True, faired=False):
    ell(part, "Chrome", (x, y, z), (r * 0.9, r, r), 8, 5)
    cyl(part, "Optiques", (x + r * 0.75, y, z), r * 0.82, 0.03, "x", 8)
    if stalk:
        box(part, "Chrome", (x - 0.02, y - r - 0.08, z), (0.04, 0.18, 0.04))


def grille_horseshoe(part, x, yb, yt, w, bars=7, rz=0.0):
    """Calandre en fer à cheval (style Bugatti / années 30)."""
    cy = (yb + yt) / 2; h = (yt - yb) / 2
    ell(part, "Chrome", (x, cy, 0), (0.05, h, w), 12, 8)
    ell(part, "Noir", (x + 0.02, cy, 0), (0.05, h * 0.88, w * 0.8), 12, 8)
    for i in range(bars):
        z = -w * 0.7 + i * (1.4 * w) / (bars - 1)
        box(part, "Chrome", (x + 0.055, cy, z), (0.012, h * 1.6, 0.012))


def grille_rect(part, x, yb, yt, w, bars=9, horiz=False, frame=0.03, rz=0.0):
    cy = (yb + yt) / 2; h = yt - yb
    box(part, "Chrome", (x, cy, 0), (0.05, h + frame * 2, 2 * w + frame * 2), rz=rz)
    box(part, "Noir", (x + 0.012, cy, 0), (0.05, h, 2 * w), rz=rz)
    if horiz:
        for i in range(bars):
            box(part, "Chrome", (x + 0.03, yb + h * (i + 0.5) / bars, 0), (0.015, 0.012, 2 * w), rz=rz)
    else:
        for i in range(bars):
            box(part, "Chrome", (x + 0.03, cy, -w + 2 * w * (i + 0.5) / bars), (0.015, h, 0.012), rz=rz)


# ------------------------------------------------------------------ export GLB

def smooth_normals(V, N, A, cos_t=0.74):
    """normales lissées par sommet : moyenne (pondérée par l'aire) des faces voisines qui ne font pas
    un angle de plus de ~42° avec la face ; les arêtes vives (boîtes, plis) restent nettes."""
    V = np.asarray(V); N = np.asarray(N); A = np.repeat(np.asarray(A), 3)
    key = np.round(V * 2000.0).astype(np.int64)
    _, gid = np.unique(key, axis=0, return_inverse=True)
    gid = gid.reshape(-1)
    order = np.argsort(gid, kind="stable")
    cuts = np.flatnonzero(np.diff(gid[order])) + 1
    out = N.copy()
    for idx in np.split(order, cuts):
        if len(idx) < 2:
            continue
        F = N[idx]
        M = (F @ F.T) > cos_t
        S = (M * A[idx][None, :]) @ F
        L = np.linalg.norm(S, axis=1, keepdims=True); L[L < 1e-12] = 1
        out[idx] = S / L
    return out



def export_glb(path, parts, mat_override=None):
    mats = dict(MATS)
    if mat_override:
        for k, v in mat_override.items():
            base = list(mats.get(k, ([1, 1, 1], 0.3, 0.4, None)))
            base[0] = v
            mats[k] = tuple(base)
    used = []
    for p in parts:
        for m in p.tris:
            if m not in used:
                used.append(m)
    bin_ = bytearray(); bufferViews = []; accessors = []; meshes = []; nodes = []
    def add_view(data, target):
        while len(bin_) % 4:
            bin_.append(0)
        off = len(bin_); bin_.extend(data)
        bufferViews.append({"buffer": 0, "byteOffset": off, "byteLength": len(data), "target": target})
        return len(bufferViews) - 1
    for p in parts:
        prims = []
        for m, ts in p.tris.items():
            V = []; N = []; AR = []
            for a, b, c in ts:
                nrm = np.cross(b - a, c - a); L = np.linalg.norm(nrm)
                if L < 1e-12:
                    continue
                nrm /= L
                V += [a, b, c]; N += [nrm, nrm, nrm]; AR.append(L)
            if not V:
                continue
            N = list(smooth_normals(V, N, AR))
            # Weld coplanar vertices while preserving hard normals between facets.
            packed = np.round(np.concatenate((V, N), axis=1), 6).astype("<f4")
            vertices, indices = np.unique(packed, axis=0, return_inverse=True)
            Va = vertices[:, :3].copy(); Na = vertices[:, 3:].copy()
            Na /= np.linalg.norm(Na, axis=1, keepdims=True)
            pv = add_view(Va.tobytes(), 34962); nv = add_view(Na.tobytes(), 34962)
            accessors.append({"bufferView": pv, "componentType": 5126, "count": len(Va), "type": "VEC3", "min": Va.min(0).tolist(), "max": Va.max(0).tolist()})
            accessors.append({"bufferView": nv, "componentType": 5126, "count": len(Na), "type": "VEC3"})
            pos, normal = len(accessors) - 2, len(accessors) - 1
            wide = len(vertices) > 65536
            elements = indices.astype("<u4" if wide else "<u2")
            iv = add_view(elements.tobytes(), 34963)
            accessors.append({"bufferView": iv, "componentType": 5125 if wide else 5123,
                              "count": len(elements), "type": "SCALAR"})
            prims.append({"attributes": {"POSITION": pos, "NORMAL": normal},
                          "indices": len(accessors) - 1, "material": used.index(m)})
        if not prims:
            continue
        meshes.append({"name": p.name, "primitives": prims})
        nodes.append({"name": p.name, "mesh": len(meshes) - 1, "translation": p.origin.tolist()})
    root = {"name": "Voiture", "children": list(range(len(nodes)))}
    nodes.append(root)
    materials = []
    for m in used:
        col, met, rough, em = mats[m]
        md = {"name": m, "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": list(col) + [1.0], "metallicFactor": met, "roughnessFactor": rough}}
        if em:
            md["emissiveFactor"] = em
        materials.append(md)
    while len(bin_) % 4:
        bin_.append(0)
    gj = {"asset": {"version": "2.0", "generator": "Prohibition Tycoon carkit"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}],
          "nodes": nodes, "meshes": meshes, "materials": materials, "accessors": accessors, "bufferViews": bufferViews,
          "buffers": [{"byteLength": len(bin_)}]}
    js = json.dumps(gj, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    while len(bin_) % 4:
        bin_.append(0)
    total = 12 + 8 + len(js) + 8 + len(bin_)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(js), b"JSON")); f.write(js)
        f.write(struct.pack("<I4s", len(bin_), b"BIN\x00")); f.write(bytes(bin_))


def windows(part, panes, y0, y1, wz, frame=True, inset=0.004, slant=0.0):
    """Vitres latérales serties de chrome, posées sur les flancs de l'habitacle (des deux côtés).
    panes : [(x0, x1)] ; slant : décalage du haut des montants vers l'arrière (inclinaison)."""
    for z in (wz + inset, -wz - inset):
        for x0, x1 in panes:
            xc = (x0 + x1) / 2
            box(part, "Verre", (xc, (y0 + y1) / 2, z), (x1 - x0, y1 - y0, 0.01))
            if frame:
                box(part, "Chrome", (xc, y1 + 0.012, z), (x1 - x0 + 0.03, 0.022, 0.016))
                box(part, "Chrome", (xc, y0 - 0.012, z), (x1 - x0 + 0.03, 0.022, 0.016))
                box(part, "Chrome", (x0 - 0.012, (y0 + y1) / 2, z), (0.022, y1 - y0, 0.016))
                box(part, "Chrome", (x1 + 0.012, (y0 + y1) / 2, z), (0.022, y1 - y0, 0.016))


def windshield(part, x, y0, y1, wz, rz=0.0, split=False):
    box(part, "Verre", (x, (y0 + y1) / 2, 0), (0.012, y1 - y0, 2 * wz), rz=rz)
    box(part, "Chrome", (x, y1 + 0.01, 0), (0.02, 0.022, 2 * wz + 0.02), rz=rz)
    box(part, "Chrome", (x, y0 - 0.01, 0), (0.02, 0.022, 2 * wz + 0.02), rz=rz)
    if split:
        box(part, "Chrome", (x + 0.005, (y0 + y1) / 2, 0), (0.02, y1 - y0, 0.025), rz=rz)


def windshield_slope(part, xa, ya, xb, yb, wz, split=False, out=0.012):
    """Pare-brise posé sur la pente de l'habitacle : de (xa, ya) en bas devant à (xb, yb) en haut derrière."""
    dx, dy = xb - xa, yb - ya
    L = math.hypot(dx, dy); rz = math.atan2(-dx, dy)
    nx, ny = dy / L, -dx / L          # normale vers l'avant/le haut
    if nx < 0:
        nx, ny = -nx, -ny
    c = ((xa + xb) / 2 + nx * out, (ya + yb) / 2 + ny * out, 0)
    box(part, "Verre", c, (0.012, L * 0.92, 2 * wz), rz=rz)
    for t in (0.04, 0.96):
        box(part, "Chrome", (xa + dx * t + nx * out, ya + dy * t + ny * out, 0), (0.02, 0.025, 2 * wz + 0.02), rz=rz)
    if split:
        box(part, "Chrome", (c[0] + nx * 0.006, c[1] + ny * 0.006, 0), (0.016, L * 0.92, 0.025), rz=rz)
