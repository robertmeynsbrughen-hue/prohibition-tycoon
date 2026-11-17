# Planches de contrôle d'un véhicule à partir du GLB EXPORTÉ (et non du code) : profil, trois-quarts avant,
# caméra du jeu dans les deux sens, taille réelle 1080p, cotes et triangles mesurés.
# Rendu logiciel (numpy) : z-buffer, normales lissées du GLB, éclairage simple + reflets d'environnement.
#   python3 tools/carkit/carshots.py voiture.glb --out planche.png --col 0.03,0.03,0.035 [--col2 r,g,b] [--title "..."]
import json, struct, math, argparse
import numpy as np
from PIL import Image, ImageDraw, ImageFont


def load_glb(path):
    d = open(path, "rb").read()
    jl = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jl])
    b0 = 20 + jl + 8
    binb = d[b0:]
    def acc(i):
        a = j["accessors"][i]; bv = j["bufferViews"][a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        dt = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        n = {"VEC3": 3, "SCALAR": 1}[a["type"]]
        return np.frombuffer(binb, dt, a["count"] * n, off).reshape(-1, n) if n > 1 else np.frombuffer(binb, dt, a["count"], off)
    mats = []
    for m in j["materials"]:
        p = m["pbrMetallicRoughness"]
        mats.append({"name": m["name"], "col": np.array(p["baseColorFactor"][:3]), "met": p.get("metallicFactor", 1.0),
                     "rough": p.get("roughnessFactor", 1.0), "em": np.array(m.get("emissiveFactor", [0, 0, 0]))})
    tris = []
    nodes = {}
    for nd in j["nodes"]:
        if "mesh" not in nd:
            continue
        t = np.array(nd.get("translation", [0, 0, 0]), float)
        nodes[nd["name"]] = {"t": t, "pts": []}
        for pr in j["meshes"][nd["mesh"]]["primitives"]:
            V = acc(pr["attributes"]["POSITION"]) + t
            N = acc(pr["attributes"]["NORMAL"])
            I = acc(pr["indices"]).reshape(-1, 3)
            tris.append((V[I], N[I], pr["material"]))
            nodes[nd["name"]]["pts"].append(V)
    for k in nodes:
        nodes[k]["pts"] = np.concatenate(nodes[k]["pts"])
    return tris, mats, nodes


def measure(tris, nodes):
    allp = np.concatenate([t[0].reshape(-1, 3) for t in tris])
    lo, hi = allp.min(0), allp.max(0)
    ntri = sum(len(t[0]) for t in tris)
    out = {"L": hi[0] - lo[0], "W": hi[2] - lo[2], "H": hi[1], "x0": lo[0], "x1": hi[0], "tris": ntri}
    wh = {k: v for k, v in nodes.items() if k.startswith("Roue_")}
    if wh:
        f = [v for k, v in wh.items() if "AV" in k]; r = [v for k, v in wh.items() if "AR" in k]
        out["wb"] = f[0]["t"][0] - r[0]["t"][0]
        out["voie_av"] = abs(f[0]["t"][2] - f[1]["t"][2]) if len(f) > 1 else 0
        out["voie_ar"] = abs(r[0]["t"][2] - r[1]["t"][2]) if len(r) > 1 else 0
        out["roue"] = f[0]["pts"][:, 1].max() - f[0]["pts"][:, 1].min()
        out["xf"] = f[0]["t"][0]; out["xr"] = r[0]["t"][0]
    out["body_tris"] = sum(len(t[0]) for t in tris) - sum(0 for _ in [])
    return out


def env(rv):
    # ciel clair en haut, horizon, sol sombre : de quoi faire « lire » chromes et vernis
    y = rv[..., 1:2]
    sky = np.array([0.78, 0.82, 0.88]); hor = np.array([0.95, 0.93, 0.88]); gnd = np.array([0.16, 0.15, 0.14])
    up = np.clip(y, 0, 1); dn = np.clip(-y, 0, 1)
    c = hor * (1 - up) + sky * up
    c = c * (1 - np.clip(dn * 3, 0, 1)) + gnd * np.clip(dn * 3, 0, 1)
    return c


def render(tris, mats, view, up, px_per_m, pad=0.25, ss=3, bg=(232, 230, 224), extra=None, shadow=True):
    view = np.array(view, float); view /= np.linalg.norm(view)
    up = np.array(up, float)
    right = np.cross(view, up); right /= np.linalg.norm(right)
    up2 = np.cross(right, view)
    allV = np.concatenate([t[0].reshape(-1, 3) for t in tris] + ([extra[0].reshape(-1, 3)] if extra else []))
    sx = allV @ right; sy = allV @ up2
    x0, x1, y0, y1 = sx.min() - pad, sx.max() + pad, sy.min() - pad, sy.max() + pad
    s = px_per_m * ss
    W = int(math.ceil((x1 - x0) * s)); H = int(math.ceil((y1 - y0) * s))
    zbuf = np.full((H, W), np.inf); img = np.zeros((H, W, 3)); img[:] = np.array(bg) / 255.0
    L = np.array([0.45, 0.8, 0.35]); L /= np.linalg.norm(L)
    groups = list(tris) + ([extra] if extra else [])
    # ombre portée au sol (projection verticale), sous la voiture
    if shadow:
        for V, N, mi in groups:
            P = V.copy(); P[..., 1] = 0.0
            _raster(P, None, None, right, up2, view, x0, y1, s, W, H, zbuf, img, shade_const=np.array(bg) / 255.0 * 0.72, depth_bias=1e3)
    for V, N, mi in groups:
        m = mats[mi] if isinstance(mi, int) else mi
        _raster(V, N, m, right, up2, view, x0, y1, s, W, H, zbuf, img, L=L)
    im = Image.fromarray((np.clip(img, 0, 1) ** (1 / 1.0) * 255).astype(np.uint8))
    return im.resize((W // ss, H // ss), Image.LANCZOS), (x0, y1, px_per_m, right, up2)


def _raster(V, N, m, right, up2, view, x0, y1, s, W, H, zbuf, img, L=None, shade_const=None, depth_bias=0.0):
    PX = ((V @ right) - x0) * s
    PY = (y1 - (V @ up2)) * s
    PZ = (V @ view) + depth_bias
    for t in range(len(V)):
        xs, ys, zs = PX[t], PY[t], PZ[t]
        mnx = max(int(math.floor(xs.min())), 0); mxx = min(int(math.ceil(xs.max())), W - 1)
        mny = max(int(math.floor(ys.min())), 0); mxy = min(int(math.ceil(ys.max())), H - 1)
        if mnx > mxx or mny > mxy:
            continue
        gx, gy = np.meshgrid(np.arange(mnx, mxx + 1) + 0.5, np.arange(mny, mxy + 1) + 0.5)
        (ax, bx, cx), (ay, by, cy) = xs, ys
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-12:
            continue
        w0 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
        w1 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / den
        w2 = 1 - w0 - w1
        inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        if not inside.any():
            continue
        z = w0 * zs[0] + w1 * zs[1] + w2 * zs[2]
        sub = zbuf[mny:mxy + 1, mnx:mxx + 1]
        ok = inside & (z < sub)
        if not ok.any():
            continue
        sub[ok] = z[ok]
        if shade_const is not None:
            img[mny:mxy + 1, mnx:mxx + 1][ok] = shade_const
            continue
        n = (w0[ok, None] * N[t][0] + w1[ok, None] * N[t][1] + w2[ok, None] * N[t][2])
        n /= (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)
        flip = (n @ view) > 0
        n[flip] = -n[flip]
        base = m["col"]; met = m["met"]; rough = m["rough"]
        dif = np.clip(n @ L, 0, 1)[:, None]
        amb = 0.32 + 0.18 * np.clip(n[:, 1:2], 0, 1)
        rv = view - 2 * (n @ view)[:, None] * n
        e = env(rv)
        H_ = (L - view); H_ /= np.linalg.norm(H_)
        sp = np.clip(n @ H_, 0, 1)[:, None] ** (2.0 / max(rough, 0.05) ** 2 * 1.2)
        fres = 0.04 + 0.5 * (1 - np.clip(-(n @ view), 0, 1))[:, None] ** 4
        diffuse = base * (amb + 0.85 * dif)
        refl = e * (base * met + (1 - met) * fres) * (1.0 - 0.6 * rough)
        c = diffuse * (1 - met) + refl + sp * (0.9 - 0.7 * rough) * (0.3 + 0.7 * met)
        c = c + m["em"] * 0.6
        img[mny:mxy + 1, mnx:mxx + 1][ok] = c


def recolor(mats, col, col2):
    out = []
    for m in mats:
        m = dict(m)
        if m["name"] == "Carrosserie" and col is not None:
            m["col"] = np.array(col)
        if m["name"] == "Carrosserie2" and col2 is not None:
            m["col"] = np.array(col2)
        out.append(m)
    return out


def rotY(tris, a):
    c, s = math.cos(a), math.sin(a)
    R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    return [(V @ R.T, N @ R.T, mi) for V, N, mi in tris]


def font(sz):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/dejavu/DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(f, sz)
        except Exception:
            pass
    return ImageFont.load_default()


def sheet(glb, out, col=None, col2=None, title="", notes=(), extra_fn=None, target=None):
    tris, mats, nodes = load_glb(glb)
    mats = recolor(mats, col, col2)
    M = measure(tris, nodes)
    extra = extra_fn(M) if extra_fn else None      # éléments ajoutés par le jeu (gyrophare FBI, etc.)
    # 1. profil (côté droit), 2. trois-quarts avant, 3. caméra du jeu (1,1,1) dans les deux sens, 4. taille réelle 1080p
    prof, pinfo = render(tris, mats, (0, 0, -1), (0, 1, 0), 120, shadow=False, extra=extra)
    tq, _ = render(tris, mats, (-0.75, -0.32, -0.58), (0, 1, 0), 110, extra=extra)
    g1, _ = render(tris, mats, (-1, -1, -1), (0, 1, 0), 110, extra=extra)
    tr2 = rotY(tris, math.pi)
    ex2 = rotY([extra], math.pi)[0] if extra else None
    g2, _ = render(tr2, mats, (-1, -1, -1), (0, 1, 0), 110, extra=ex2)
    real1, _ = render(tris, mats, (-1, -1, -1), (0, 1, 0), 41.5, ss=4, extra=extra)
    real2, _ = render(tr2, mats, (-1, -1, -1), (0, 1, 0), 41.5, ss=4, extra=ex2)
    # cotes sur le profil : empattement, longueur, hauteur
    d = ImageDraw.Draw(prof)
    x0, y1, ppm = pinfo[0], pinfo[1], pinfo[2]
    def P(x, y):           # profil vu du côté droit (z+) : l'avant du modèle est à droite de l'image
        return (x - x0) * ppm, (y1 - y) * ppm
    f = font(15)
    if "wb" in M:
        for xx in (M["xf"], M["xr"]):
            a = P(xx, 0.0); d.line([a[0], a[1] + 4, a[0], a[1] + 16], fill=(180, 30, 30), width=2)
        a = P(M["xf"], -0.0); b = P(M["xr"], 0.0)
        d.line([a[0], a[1] + 10, b[0], b[1] + 10], fill=(180, 30, 30), width=2)
        d.text(((a[0] + b[0]) / 2 - 60, a[1] + 12), "empattement %.2f m" % M["wb"], fill=(150, 20, 20), font=f)
    a = P(M["x1"], M["H"]); b = P(M["x0"], M["H"])
    d.line([a[0], a[1] - 8, b[0], b[1] - 8], fill=(30, 60, 160), width=1)
    d.text((b[0] + 6, b[1] - 26), "L %.2f m   H %.2f m" % (M["L"], M["H"]), fill=(30, 50, 140), font=f)
    # assemblage
    Wt = max(prof.width + tq.width, g1.width + g2.width, 1500) + 60
    real_h = max(real1.height, real2.height)
    Ht = 70 + max(prof.height, tq.height) + max(g1.height, g2.height) + real_h + 220
    S = Image.new("RGB", (Wt, Ht), (246, 244, 239))
    d = ImageDraw.Draw(S)
    d.text((20, 14), title, fill=(20, 20, 20), font=font(26))
    y = 60
    S.paste(prof, (20, y)); S.paste(tq, (40 + prof.width, y))
    d.text((24, y - 2), "profil", fill=(90, 90, 90), font=font(14)); d.text((44 + prof.width, y - 2), "trois-quarts avant", fill=(90, 90, 90), font=font(14))
    y += max(prof.height, tq.height) + 10
    S.paste(g1, (20, y)); S.paste(g2, (40 + g1.width, y))
    d.text((24, y), "caméra du jeu (1,1,1) — sens 1", fill=(90, 90, 90), font=font(14))
    d.text((44 + g1.width, y), "caméra du jeu — sens 2 (demi-tour)", fill=(90, 90, 90), font=font(14))
    y += max(g1.height, g2.height) + 10
    d.text((24, y), "taille réelle en 1080p (41,5 px/m), les deux sens :", fill=(90, 90, 90), font=font(14))
    S.paste(real1, (24, y + 22)); S.paste(real2, (44 + real1.width, y + 22))
    tx = 90 + real1.width + real2.width
    lines = ["Mesuré sur le GLB exporté :",
             "longueur %.2f m · largeur %.2f m · hauteur %.2f m" % (M["L"], M["W"], M["H"])]
    if "wb" in M:
        lines.append("empattement %.2f m · voies %.2f / %.2f m · roue Ø %.2f m" % (M["wb"], M["voie_av"], M["voie_ar"], M["roue"]))
    lines.append("triangles : %d" % M["tris"])
    if target:
        lines.append("visé : " + target)
    lines += list(notes)
    for i, l in enumerate(lines):
        d.text((tx, y + 22 + i * 22), l, fill=(30, 30, 30), font=font(16))
    S = S.crop((0, 0, Wt, min(Ht, y + 30 + max(real_h, 22 * len(lines)) + 20)))
    S.save(out)
    return M


def zoom(glb, out, view, center, half, col=None, col2=None, ppm=300):
    """gros plan : on rend la voiture ENTIÈRE (rien n'est coupé) puis on recadre autour du point visé."""
    tris, mats, nodes = load_glb(glb)
    mats = recolor(mats, col, col2)
    im, (x0, y1, p, right, up2) = render(tris, mats, view, (0, 1, 0), ppm, ss=2, shadow=False)
    c = np.array(center, float)
    cx = (c @ right - x0) * p; cy = (y1 - c @ up2) * p; h = half * p
    im.crop((int(cx - h), int(cy - h), int(cx + h), int(cy + h))).save(out)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("glb"); ap.add_argument("--out", required=True)
    ap.add_argument("--col"); ap.add_argument("--col2"); ap.add_argument("--title", default="")
    a = ap.parse_args()
    pc = lambda s: [float(v) for v in s.split(",")] if s else None
    print(sheet(a.glb, a.out, pc(a.col), pc(a.col2), a.title))
