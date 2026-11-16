# Kit de modélisation low-poly à facettes (style de la Bugatti Atlantic fournie) -> fichiers GLB
# Repère : x vers l'avant, y vers le haut, z vers la droite. Sol en y = 0. Unités : mètres.
import numpy as np, json, struct, math

MATS = {
    "Carrosserie":  ([0.1, 0.1, 0.12], 0.18, 0.32, None),
    "Carrosserie2": ([0.6, 0.55, 0.45], 0.18, 0.35, None),
    "Chrome":       ([0.62, 0.64, 0.67], 0.78, 0.24, None),
    "Verre":        ([0.055, 0.082, 0.105], 0.22, 0.15, None),
    "Joint":        ([0.020, 0.022, 0.025], 0.0, 0.78, None),
    "Caoutchouc":   ([0.025, 0.026, 0.028], 0.0, 0.83, None),
    "Gomme sombre": ([0.014, 0.015, 0.017], 0.0, 0.91, None),
    "Acier":        ([0.19, 0.20, 0.21], 0.58, 0.44, None),
    "Noir":         ([0.015, 0.018, 0.022], 0.2, 0.6, None),
    "Jante":        ([0.25, 0.26, 0.28], 0.6, 0.4, None),
    "Flanc blanc":  ([0.85, 0.84, 0.8], 0.0, 0.7, None),
    "Cuir":         ([0.42, 0.22, 0.1], 0.0, 0.7, None),
    "Bois":         ([0.42, 0.28, 0.14], 0.0, 0.8, None),
    "Bois clair":   ([0.49, 0.32, 0.17], 0.0, 0.86, None),
    "Toile":        ([0.3, 0.31, 0.2], 0.0, 0.95, None),
    "Blanc":        ([0.85, 0.85, 0.82], 0.1, 0.5, None),
    "Optiques":     ([0.83, 0.76, 0.59], 0.24, 0.25, [0.13, 0.10, 0.06]),
    "Feux":         ([0.48, 0.025, 0.014], 0.12, 0.30, [0.18, 0.012, 0.005]),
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
            part.quad(m, a, d, c, b)
    if cap:
        for S, rev in ((secs[0], True), (secs[-1], False)):
            ctr = sum(S) / len(S)
            for k in range(n):
                a, b = S[k], S[(k + 1) % n]
                if rev:
                    part.tri(mat, ctr, a, b)
                else:
                    part.tri(mat, ctr, b, a)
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
    if axis == "y":
        o.reverse()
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
        # Amincit les extrémités et garde le galbe au-dessus du pneu.
        tip = min(1.0, min(i, steps - i) / max(steps * 0.22, 1.0))
        span = width * (0.32 + 0.18 * tip)
        rise = thick * (0.29 + 0.71 * tip)
        keys.append({"x": x, "yb": y - rise * 0.36, "yt": y + rise,
                     "w": span, "wt": span * 0.79, "wb": span * 0.96, "e": e, "zc": zc})
    loft(part, keys, mat, n)


def wheel(name, xc, zc, r, width=0.2, style="rayons", whitewall=False, hub="Chrome", n=16):
    """Roue séparée (nœud pivot au moyeu) : pneu, jante, rayons ou enjoliveur."""
    w = Part(name, (xc, r, zc))
    side = 1 if zc > 0 else -1
    # Flanc bombé et deux rainures autour de la bande de roulement.
    half = width / 2
    rings = [(r * 0.86, -half), (r * 0.957, -half * 0.91),
             (r, -half * 0.64), (r, -half * 0.35),
             (r * 0.984, -half * 0.26), (r, -half * 0.15),
             (r, half * 0.15), (r * 0.984, half * 0.26),
             (r, half * 0.35), (r, half * 0.64),
             (r * 0.957, half * 0.91), (r * 0.86, half)]
    profiles = [[(radius * math.cos(2 * math.pi * i / n),
                  radius * math.sin(2 * math.pi * i / n), z)
                 for i in range(n)] for radius, z in rings]
    for band, (inner, outer) in enumerate(zip(profiles, profiles[1:])):
        for i in range(n):
            j = (i + 1) % n
            tread = band in (3, 4, 6, 7) or (style == "militaire" and band in (2, 5, 8) and i % 2)
            w.quad("Gomme sombre" if tread else "Caoutchouc", inner[i], inner[j], outer[j], outer[i])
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
        for k in range(10):
            a = math.pi * k / 10
            box(w, "Chrome", (0, 0, side * (width / 2 + 0.012)), (r * 1.22, 0.012, 0.012), rz=a)
        cyl(w, "Chrome", (0, 0, side * (width / 2 + 0.01)), r * 0.16, 0.06, "z", 8)
    elif style == "disque":
        cyl(w, "Acier", (0, 0, side * (half + 0.009)), r * 0.64, 0.014, "z", n)
        cyl(w, hub, (0, 0, side * (half + 0.022)), r * 0.49, 0.022, "z", n, r * (0.48 if side > 0 else 0.50))
        ell(w, "Chrome", (0, 0, side * (half + 0.035)), (r * 0.28, r * 0.28, 0.032), 10, 4)
    elif style == "militaire":
        cyl(w, "Carrosserie", (0, 0, side * 0.012), r * 0.6, width + 0.012, "z", 10)
        cyl(w, "Noir", (0, 0, side * (width / 2 + 0.01)), r * 0.15, 0.04, "z", 8)
    if style != "rayons":
        for k in range(5):
            a = 2 * math.pi * k / 5
            cyl(w, "Acier", (r * 0.36 * math.cos(a), r * 0.36 * math.sin(a),
                             side * (half + 0.035)), r * 0.044, 0.014, "z", 6)
    return w


def wheels4(xf, xr, track, r, **kw):
    return [wheel("Roue_AVD", xf, track, r, **kw), wheel("Roue_AVG", xf, -track, r, **kw),
            wheel("Roue_ARD", xr, track, r, **kw), wheel("Roue_ARG", xr, -track, r, **kw)]


def headlight(part, x, y, z, r=0.13, stalk=True, faired=False):
    ell(part, "Chrome" if stalk else "Acier", (x - r * 0.10, y, z), (r * 0.82, r, r), 10, 5)
    lamp_lens(part, x + r * 0.65, y, z, r * 0.83)
    if stalk:
        box(part, "Chrome", (x - 0.02, y - r - 0.08, z), (0.04, 0.18, 0.04))


def lamp_lens(part, x, y, z, r):
    """Cercle serti et verre bombé, sans texture ni matériau transparent."""
    cyl(part, "Chrome", (x, y, z), r * 1.12, 0.025, "x", 12, r * 1.06)
    ell(part, "Optiques", (x + 0.010, y, z), (r * 0.25, r, r), 12, 4)


def steering_wheel(part, x, y, z, radius):
    """Jante ouverte, moyeu et trois rayons visibles dans les cabriolets."""
    n = 10
    outer = [(x - 0.32 * radius * math.sin(k * math.tau / n),
              y + radius * math.sin(k * math.tau / n),
              z + radius * math.cos(k * math.tau / n)) for k in range(n)]
    center = np.array((x, y, z))
    rim = [np.array(point) for point in outer]
    inset = [center + (point - center) * 0.81 for point in rim]
    for i in range(n):
        j = (i + 1) % n
        part.quad("Noir", rim[i], rim[j], inset[j], inset[i])
    for index in (1, 5, 8):
        spoke = inset[index]
        part.tri("Acier", center + (0, 0.012, 0), spoke, center - (0, 0.012, 0))
    cyl(part, "Noir", (x, y, z), radius * 0.21, 0.036, "x", 8)


def grille_horseshoe(part, x, yb, yt, w, bars=7, rz=0.0):
    """Calandre en fer à cheval (style Bugatti / années 30)."""
    cy = (yb + yt) / 2; h = (yt - yb) / 2
    ell(part, "Chrome", (x, cy, 0), (0.05, h, w), 12, 8)
    ell(part, "Noir", (x + 0.02, cy, 0), (0.05, h * 0.88, w * 0.8), 12, 8)
    for i in range(bars):
        z = -w * 0.7 + i * (1.4 * w) / (bars - 1)
        box(part, "Chrome", (x + 0.055, cy, z), (0.012, h * 1.6, 0.012))


def grille_rect(part, x, yb, yt, w, bars=9, horiz=False, frame=0.03, rz=0.0, z=0.0):
    cy = (yb + yt) / 2; h = yt - yb
    box(part, "Chrome", (x, cy, z), (0.05, h + frame * 2, 2 * w + frame * 2), rz=rz)
    box(part, "Noir", (x + 0.012, cy, z), (0.05, h, 2 * w), rz=rz)
    if horiz:
        for i in range(bars):
            box(part, "Chrome", (x + 0.03, yb + h * (i + 0.5) / bars, z), (0.02, 0.012, 2 * w), rz=rz)
    else:
        for i in range(bars):
            box(part, "Chrome", (x + 0.03, cy, z - w + 2 * w * (i + 0.5) / bars), (0.02, h, 0.012), rz=rz)


# ------------------------------------------------------------------ export GLB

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
            V = []; N = []
            for a, b, c in ts:
                nrm = np.cross(b - a, c - a); L = np.linalg.norm(nrm)
                if L < 1e-12:
                    continue
                nrm /= L
                V += [a, b, c]; N += [nrm, nrm, nrm]
            if not V:
                continue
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
    for side in (-1, 1):
        z = side * (wz + inset)
        for x0, x1 in panes:
            corner = min(0.048, (x1 - x0) * 0.17)
            frame_points = [(x0, y0 + corner, z), (x0 + corner, y0, z), (x1 - corner, y0, z),
                            (x1, y0 + corner, z), (x1 + slant, y1 - corner, z),
                            (x1 + slant - corner, y1, z), (x0 + slant + corner, y1, z),
                            (x0 + slant, y1 - corner, z)]
            center = np.mean(frame_points, axis=0)
            pane = [np.array(point) * 0.94 + center * 0.06 for point in frame_points]
            if side < 0:
                frame_points.reverse()
                pane.reverse()
            for i, point in enumerate(pane):
                j = (i + 1) % len(pane)
                part.tri("Verre", center, point, pane[j])
                if frame:
                    part.quad("Joint", frame_points[i], frame_points[j], pane[j], point)


def windshield(part, x, y0, y1, wz, rz=0.0, split=False):
    offset = math.sin(rz) * (y1 - y0) * 0.5
    windshield_slope(part, x + offset, y0, x - offset, y1, wz, split=split, out=0.005)


def windshield_slope(part, xa, ya, xb, yb, wz, split=False, out=0.012):
    """Pare-brise posé sur la pente de l'habitacle : de (xa, ya) en bas devant à (xb, yb) en haut derrière."""
    dx, dy = xb - xa, yb - ya
    length = math.hypot(dx, dy)
    nx, ny = dy / length, -dx / length

    def position(t, z, extra=0.0):
        return (xa + dx * t + nx * (out + extra), ya + dy * t + ny * (out + extra), z)

    border = (position(0, -wz), position(0, wz), position(1, wz * 0.86), position(1, -wz * 0.86))
    pane = (position(0.04, -wz * 0.962), position(0.04, wz * 0.962),
            position(0.96, wz * 0.84), position(0.96, -wz * 0.84))
    part.quad("Verre", *reversed(pane))
    for i in range(4):
        j = (i + 1) % 4
        part.quad("Chrome", border[j], border[i], pane[i], pane[j])
    if split:
        part.quad("Chrome", position(0, 0.013, 0.002), position(0, -0.013, 0.002),
                  position(1, -0.013, 0.002), position(1, 0.013, 0.002))


def glazed_roof(part, start, end, roof_start, roof_end, belt, height, width, crown,
                panes, mat="Carrosserie", split=False, wrap=False, porthole=False):
    """Un pavillon et des vitres construits sur les mêmes pans, avec les montants dans la tôle."""
    roof_y = height - 0.085
    roof_w = width * crown
    lower = np.array([(start, belt, -width), (end, belt, -width),
                      (end, belt, width), (start, belt, width)])
    upper = np.array([(roof_start, roof_y, -roof_w), (roof_end, roof_y, -roof_w),
                      (roof_end, roof_y, roof_w), (roof_start, roof_y, roof_w)])
    top = upper.copy()
    top[:, 0] += (0.075, -0.075, -0.075, 0.075)
    top[:, 1] = height
    top[:, 2] *= 0.87

    def panel(edge, lo, hi, bottom, cap, material):
        following = (edge + 1) % len(lower)

        def point(u, v):
            foot = lower[edge] * (1 - u) + lower[following] * u
            head = upper[edge] * (1 - u) + upper[following] * u
            return foot * (1 - v) + head * v

        part.quad(material, point(lo, bottom), point(lo, cap),
                  point(hi, cap), point(hi, bottom))

    crown_vertices = []
    for edge in range(4):
        following = (edge + 1) % 4
        leading_tip = top[edge] * 0.88 + top[following] * 0.12
        trailing_tip = top[edge] * 0.12 + top[following] * 0.88
        leading_tip[2] *= 0.972
        trailing_tip[2] *= 0.972
        crown_vertices.extend([leading_tip, trailing_tip])
        part.quad(mat, upper[edge], leading_tip, trailing_tip, upper[following])
        is_side = edge % 2 == 0
        if is_side:
            spans = []
            for x0, x1 in panes:
                u0 = min(0.92, max(0.08, (x0 - start) / (end - start)))
                u1 = min(0.94, max(u0 + 0.035, (x1 - start) / (end - start)))
                spans.append((u0, u1) if edge == 0 else (1 - u1, 1 - u0))
            spans.sort()
        elif edge == 1 and split:
            spans = [(0.10, 0.485), (0.515, 0.90)]
        else:
            margin = (0.045 if wrap else 0.095) if edge == 1 else 0.19
            spans = [(margin, 1 - margin)]
        bottom = 0.45 if edge == 3 and roof_start - start > 0.58 else 0.16
        cap = 0.91
        panel(edge, 0, 1, 0, bottom, mat)
        panel(edge, 0, 1, cap, 1, mat)
        last = 0.0
        for lo, hi in spans:
            lo = max(last, lo)
            if hi - lo <= 0.02:
                continue
            if lo > last:
                panel(edge, last, lo, bottom, cap, mat)
            rim = "Chrome" if not is_side else "Joint"
            panel(edge, lo, lo + 0.009, bottom, cap, rim)
            panel(edge, hi - 0.009, hi, bottom, cap, rim)
            panel(edge, lo + 0.009, hi - 0.009, bottom, bottom + 0.028, rim)
            panel(edge, lo + 0.009, hi - 0.009, cap - 0.024, cap, rim)
            panel(edge, lo + 0.009, hi - 0.009, bottom + 0.028, cap - 0.024, "Verre")
            last = hi
        panel(edge, last, 1, bottom, cap, mat)
        if porthole and is_side and spans:
            rear_pier = spans[0][0] if edge == 0 else 1 - spans[-1][1]
            if rear_pier > 0.17:
                factor = rear_pier * 0.46
                x = start + (end - start) * factor
                x += (roof_start - start) * 0.50
                y = (belt + roof_y) / 2
                z = (width + roof_w) / 2 * (-1 if edge == 0 else 1)
                cyl(part, "Chrome", (x, y, z * 1.012), 0.079, 0.024, "z", 10)
                cyl(part, "Verre", (x, y, z * 1.032), 0.061, 0.023, "z", 10)
    crest = np.mean(crown_vertices, axis=0)
    crest[1] += 0.019
    for i, vertex in enumerate(crown_vertices):
        next_index = (i + 1) % len(crown_vertices)
        part.tri(mat, crest, crown_vertices[next_index], vertex)
        if i % 2:
            part.tri(mat, upper[next_index // 2], crown_vertices[next_index], vertex)
