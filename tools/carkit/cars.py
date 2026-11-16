import sys, math, numpy as np
from kit import *

def glass_cabin(xb, xf, pillars, roof_mat="Carrosserie"):
    """Fonction de matière pour un habitacle : toit couleur, vitres sauf aux montants."""
    def f(mid, nrm):
        if nrm[1] > 0.75:
            return roof_mat
        if abs(nrm[1]) < 0.6:
            for a, b in pillars:
                if a <= mid[0] <= b:
                    return roof_mat
            if xb < mid[0] < xf:
                return "Verre"
        return roof_mat
    return f

def thirties_base(B, xf, xr, track, r, fl=0.55, rl=0.5, fw=0.36, ybase=0.44, fmat="Carrosserie", board=True, board_y=0.42):
    """Ailes séparées en arche + marchepieds des voitures des années 30."""
    for z in (track, -track):
        fender(B, xf, z, r, fw, front=fl, rear=0.35, drop_f=0.22, drop_r=0.32, mat=fmat, ybase=ybase)
        fender(B, xr, z, r, fw, front=0.3, rear=rl, drop_f=0.32, drop_r=0.22, mat=fmat, ybase=ybase)
        if board:
            box(B, "Noir", ((xf + xr) / 2, board_y, z * 1.0), (xf - xr - 2 * r - 0.1, 0.04, fw * 0.95))
            box(B, fmat, ((xf + xr) / 2, board_y - 0.03, z * 1.0), (xf - xr - 2 * r - 0.1, 0.04, fw))

def sedan():
    B = Part("Carrosserie")
    r = 0.36; xf, xr, tr = 1.3, -1.35, 0.66
    # capot et caisse
    body(B, [(-2.05, 0.5, 1.15, 0.6, 0.55, 0.55), (-1.6, 0.42, 1.18, 0.66, 0.6, 0.6), (0.55, 0.42, 1.18, 0.66, 0.6, 0.6),
             (0.6, 0.55, 1.12, 0.42, 0.36, 0.4), (1.85, 0.55, 1.08, 0.38, 0.3, 0.36), (1.9, 0.58, 1.05, 0.34, 0.28, 0.33)], e=5.0, step=0.4)
    # habitacle haut et droit, vitres serties de chrome
    body(B, [(-1.75, 1.15, 1.82, 0.6, 0.5, 0.62), (-1.7, 1.12, 1.86, 0.63, 0.55, 0.64), (0.4, 1.12, 1.86, 0.63, 0.55, 0.64), (0.55, 1.15, 1.8, 0.6, 0.5, 0.62)], e=6.0, step=0.5)
    windows(B, [(-1.5, -0.85), (-0.72, -0.08), (0.02, 0.38)], 1.28, 1.7, 0.63)
    windshield(B, 0.56, 1.24, 1.72, 0.55, split=True)
    box(B, "Verre", (-1.755, 1.5, 0), (0.012, 0.25, 0.5))
    thirties_base(B, xf, xr, tr, r)
    grille_rect(B, 1.95, 0.58, 1.1, 0.28, 8)
    for z in (0.42, -0.42):
        headlight(B, 1.95, 1.08, z, 0.12)
        box(B, "Feux", (-2.07, 0.95, z * 1.2), (0.04, 0.08, 0.06))
    box(B, "Chrome", (1.95, 0.98, 0), (0.04, 0.04, 0.85))
    box(B, "Chrome", (2.2, 0.48, 0), (0.06, 0.08, 1.45)); box(B, "Chrome", (-2.25, 0.48, 0), (0.06, 0.08, 1.45))
    cyl(B, "Caoutchouc", (-2.2, 0.85, 0), 0.32, 0.18, "x", 14); cyl(B, "Carrosserie", (-2.3, 0.85, 0), 0.2, 0.04, "x", 12)
    for z in (0.665, -0.665):
        box(B, "Noir", (-0.15, 0.85, z * 1.0), (0.012, 0.62, 0.012))       # joints de portes
        box(B, "Chrome", (-0.05, 1.02, z * 1.01), (0.09, 0.02, 0.02))
    for i in range(5):
        for z in (0.385, -0.385):
            box(B, "Noir", (1.05 + i * 0.13, 0.86, z), (0.05, 0.18, 0.01))
    return [B] + wheels4(xf, xr, tr, r, style="rayons")


# ================================================================== gabarits

def hood_louvers(B, x0, n, y, z, h=0.18, step=0.12, mat="Noir"):
    for i in range(n):
        for zz in (z, -z):
            box(B, mat, (x0 + i * step, y, zz), (0.05, h, 0.012))

def bumper(B, x, y, w, mat="Chrome", d=0.08, h=0.09):
    direction = 1 if x > 0 else -1
    sweep = min(0.14, w * 0.17) if mat == "Chrome" else 0.025
    corners = (-w, -w * 0.82, -w * 0.46, w * 0.46, w * 0.82, w)
    sections = []
    for z in corners:
        edge = abs(z) / w
        px = x - direction * sweep * edge ** 3
        hh = h * (0.5 - 0.15 * edge ** 4)
        hd = d * (0.5 - 0.10 * edge ** 4)
        sections.append([(px - hd, y - hh, z), (px + hd, y - hh, z),
                         (px + hd, y + hh, z), (px - hd, y + hh, z)])
    for a, b in zip(sections, sections[1:]):
        for i in range(4):
            j = (i + 1) % 4
            B.quad(mat, a[i], a[j], b[j], b[i])
    B.quad(mat, *reversed(sections[0]))
    B.quad(mat, *sections[-1])

def taillights(B, x, y, z, s=(0.04, 0.09, 0.07)):
    for zz in (z, -z):
        box(B, "Acier", (x, y, zz), (s[0] * 0.75, s[1] + 0.025, s[2] + 0.025))
        ell(B, "Feux", (x - s[0] * 0.37, y, zz), (s[0] * 0.30, s[1] / 2, s[2] / 2), 8, 4)

def spare(B, x, y, z, r=0.33, axis="x", mat="Carrosserie"):
    cyl(B, "Caoutchouc", (x, y, z), r, 0.17, axis, 14)
    cyl(B, mat, (x + (0.06 if axis == "x" else 0), y, z + (0.06 if axis == "z" else 0)), r * 0.72, 0.1, axis, 12)

def door_seams(B, xs, y0, y1, wz, handles=True):
    for x in xs:
        for z in (wz + 0.004, -wz - 0.004):
            box(B, "Noir", (x, (y0 + y1) / 2, z), (0.012, y1 - y0, 0.01))
            if handles:
                box(B, "Joint", (x + 0.094, y1 - 0.08, z * 1.006), (0.122, 0.033, 0.018))
                box(B, "Chrome", (x + 0.103, y1 - 0.075, z * 1.021), (0.108, 0.018, 0.03))

def arches(keys_x, base_yb, wheels, r, gap=0.06, step=0.1):
    """Bas de caisse relevé au-dessus des roues (passages de roue des années 40-50)."""
    xs = []
    x = keys_x[0]
    while x < keys_x[1]:
        xs.append(x); x += step
    xs.append(keys_x[1])
    out = []
    for x in xs:
        yb = base_yb
        for wx in wheels:
            dx = x - wx; R = r + gap
            if abs(dx) < R:
                yb = max(yb, r + math.sqrt(R * R - dx * dx) * 0.92)
        out.append((x, yb))
    return out

def slab(B, prof, wheels, r, w, wt, wb, e=4.0, mat="Carrosserie", gap=0.06):
    """Caisse « ponton » d'une seule pièce : prof = [(x, yb_base, yt)] ; les passages de roue sont creusés."""
    x0, x1 = prof[0][0], prof[-1][0]
    keys = []
    for x, yb in arches((x0, x1), 0.0, wheels, r, gap, step=0.12):
        ybase = interp([(p[0], p[1]) for p in prof], x, 1)
        yt = interp([(p[0], p[2]) for p in prof], x, 1)
        ww = interp([(p[0], p[3] if len(p) > 3 else w) for p in prof], x, 1)
        keys.append((x, min(max(yb, ybase), yt - 0.045), yt, ww, ww * wt / w, ww * wb / w))
    return body(B, keys, mat, n=14, e=e)

def greenhouse(B, x0, x1, yb, yt, w, wt, mat="Carrosserie", slope_f=0.25, slope_r=0.3, e=5.0):
    body(B, [(x0, yb, yb + 0.02, w * 0.95, w * 0.9, w), (x0 + slope_r, yb, yt, w, wt, w), (x1 - slope_f, yb, yt, w, wt, w), (x1, yb, yb + 0.02, w * 0.95, w * 0.9, w)], mat, n=14, e=e, step=0.3)

# ================================================================== années 30

def thirties(name, L=4.3, xf=1.3, xr=-1.35, tr=0.66, r=0.36, hood=(0.6, 1.9), hood_w=0.4, body_w=0.66, belt=1.15, roof=1.86,
             cab=(-1.75, 0.55), tail=-2.05, panes=None, grille="rect", grille_h=0.55, spokes="rayons", ww=False, fl=0.35, fw=0.36,
             trunk=None, side_spares=False, spare_rear=True, roof_mat="Carrosserie", fmat="Carrosserie", louvers=5, open_top=False, pipes=0, boat_tail=False):
    B = Part("Carrosserie")
    h0, h1 = hood
    # caisse arrière (sous l'habitacle) et capot
    tailk = [(tail, 0.52, belt - 0.02, body_w * 0.9, body_w * 0.85, body_w * 0.85)]
    if boat_tail:
        tailk = [(tail - 0.5, 0.75, belt - 0.15, 0.08, 0.06, 0.06), (tail, 0.55, belt, body_w * 0.75, body_w * 0.7, body_w * 0.7)]
    body(B, tailk + [(tail + 0.4, 0.42, belt + 0.02, body_w, body_w * 0.92, body_w * 0.92), (h0 - 0.05, 0.42, belt + 0.02, body_w, body_w * 0.92, body_w * 0.92),
             (h0, 0.55, belt - 0.04, hood_w + 0.04, hood_w * 0.85, hood_w), (h1 - 0.05, 0.55, belt - 0.1, hood_w, hood_w * 0.8, hood_w * 0.95), (h1, 0.58, belt - 0.12, hood_w * 0.85, hood_w * 0.7, hood_w * 0.8)], e=5.0, step=0.4)
    if trunk:
        body(B, [(trunk[0], 0.6, trunk[1] - 0.15, body_w * 0.8, body_w * 0.7, body_w * 0.8), (trunk[0] + 0.35, 0.6, trunk[1], body_w * 0.85, body_w * 0.75, body_w * 0.85), (tail + 0.2, 0.6, trunk[1], body_w * 0.85, body_w * 0.75, body_w * 0.85)], e=5.0)
    if not open_top:
        c0, c1 = cab
        body(B, [(c0, belt, roof - 0.04, body_w * 0.92, body_w * 0.78, body_w * 0.95), (c0 + 0.06, belt - 0.02, roof, body_w * 0.95, body_w * 0.82, body_w), (c1 - 0.12, belt - 0.02, roof, body_w * 0.95, body_w * 0.82, body_w), (c1, belt, roof - 0.05, body_w * 0.9, body_w * 0.75, body_w * 0.95)], roof_mat, e=6.0, step=0.5)
        if panes:
            windows(B, panes, belt + 0.12, roof - 0.15, body_w * 0.955)
        windshield(B, c1 + 0.03, belt + 0.08, roof - 0.12, body_w * 0.82, split=True)
        box(B, "Verre", (c0 - 0.005, belt + (roof - belt) * 0.6, 0), (0.012, (roof - belt) * 0.3, body_w * 0.8))
    else:
        c1 = cab[1]
        windshield(B, c1, belt + 0.05, belt + 0.45, body_w * 0.8, rz=0.15)
        box(B, "Cuir", ((cab[0] + c1) / 2, belt + 0.05, 0), (c1 - cab[0] - 0.2, 0.2, body_w * 1.7))
        box(B, "Cuir", (cab[0] + 0.25, belt + 0.25, 0), (0.15, 0.4, body_w * 1.7))
    thirties_base(B, xf, xr, tr, r, fl=fl, fw=fw, fmat=fmat)
    gx = h1 + 0.02
    gy0 = 0.58; gy1 = 0.58 + grille_h
    if grille == "rect":
        grille_rect(B, gx, gy0, gy1, hood_w * 0.72, 9)
    elif grille == "pointe":
        grille_rect(B, gx, gy0, gy1, hood_w * 0.6, 9, rz=-0.12)
    elif grille == "coeur":
        grille_horseshoe(B, gx, gy0, gy1 + 0.04, hood_w * 0.65, 9)
    elif grille == "temple":
        box(B, "Chrome", (gx + 0.03, (gy0 + gy1) / 2, 0), (0.08, gy1 - gy0 + 0.08, hood_w * 1.5))
        box(B, "Noir", (gx + 0.06, (gy0 + gy1) / 2, 0), (0.04, gy1 - gy0 - 0.04, hood_w * 1.3))
        for i in range(10):
            box(B, "Chrome", (gx + 0.085, (gy0 + gy1) / 2, -hood_w * 0.6 + i * hood_w * 1.2 / 9), (0.01, gy1 - gy0 - 0.06, 0.012))
        box(B, "Chrome", (gx + 0.03, gy1 + 0.06, 0), (0.1, 0.05, hood_w * 1.55))
    elif grille == "vee":
        for z in (1, -1):
            box(B, "Chrome", (gx + 0.06, (gy0 + gy1) / 2, z * hood_w * 0.33), (0.04, gy1 - gy0, hood_w * 0.7), ry=z * 0.5)
            box(B, "Noir", (gx + 0.075, (gy0 + gy1) / 2, z * hood_w * 0.32), (0.03, gy1 - gy0 - 0.06, hood_w * 0.6), ry=z * 0.5)
    cyl(B, "Chrome", (gx, gy1 + 0.05, 0), 0.035, 0.08, "y", 8)
    for z in (hood_w + 0.12, -hood_w - 0.12):
        headlight(B, gx - 0.05, gy1 - 0.02, z, 0.13)
    box(B, "Chrome", (gx - 0.05, gy1 - 0.12, 0), (0.035, 0.035, 2 * hood_w + 0.25))
    bumper(B, gx + 0.28, 0.48, tr + 0.1)
    bumper(B, (tail - (0.5 if boat_tail else 0)) - 0.22, 0.48, tr + 0.08)
    taillights(B, tail - 0.02, 0.95, body_w * 0.8)
    hood_louvers(B, h0 + 0.3, louvers, belt - 0.32, hood_w + 0.005)
    if spare_rear and not trunk and not boat_tail:
        spare(B, tail - 0.18, 0.85, 0, 0.32)
    if side_spares:
        for z in (tr, -tr):
            cyl(B, "Caoutchouc", (h0 + 0.05, 0.78, z * 1.02), 0.33, 0.17, "z", 14)
            cyl(B, fmat, (h0 + 0.05, 0.78, z * 1.02 + (0.06 if z > 0 else -0.06)), 0.24, 0.06, "z", 12)
    for i in range(pipes):
        for z in (hood_w + 0.01, -hood_w - 0.01):
            cyl(B, "Chrome", (h0 + 0.45 + i * 0.12, belt - 0.35, z), 0.028, 0.5, "y", 8)
    if not open_top:
        door_seams(B, [(cab[0] + cab[1]) / 2 + 0.05], 0.55, belt + 0.02, body_w)
    return [B] + wheels4(xf, xr, tr, r, style=spokes, whitewall=ww)


def sedan():
    return thirties("sedan", panes=[(-1.5, -0.85), (-0.72, -0.08), (0.02, 0.38)])

def police():
    parts = thirties("police", panes=[(-1.5, -0.85), (-0.72, -0.08), (0.02, 0.38)], spokes="disque")
    B = parts[0]
    for z in (0.665, -0.665):
        box(B, "Blanc", (-0.4, 0.88, z * 1.01), (1.55, 0.42, 0.015))
    return parts

def cadillac():
    return thirties("cadillac", xf=1.75, xr=-1.45, hood=(0.35, 2.45), hood_w=0.42, body_w=0.7, cab=(-1.8, 0.3), tail=-2.3, r=0.4, tr=0.7,
                    panes=[(-1.55, -0.95), (-0.82, -0.2), (-0.08, 0.15)], grille="temple", grille_h=0.62, side_spares=True, trunk=(-2.0, 1.15), spare_rear=False, louvers=7, ww=True)

def ford_v8():
    return thirties("ford_v8", xf=1.2, xr=-1.25, hood=(0.4, 1.75), hood_w=0.37, body_w=0.64, cab=(-0.85, 0.35), tail=-1.95, roof=1.75, belt=1.1,
                    panes=[(-0.62, 0.22)], grille="coeur", grille_h=0.5, spokes="rayons", louvers=6, trunk=(-1.8, 1.0), spare_rear=True)

def packard():
    parts = thirties("packard", xf=1.75, xr=-1.5, hood=(0.45, 2.4), hood_w=0.42, body_w=0.74, cab=(-2.0, 0.4), tail=-2.4, r=0.42, tr=0.72, roof=2.0,
                     panes=[(-1.8, -1.45), (-1.1, -0.75), (-0.4, -0.05)], grille="temple", grille_h=0.6, spokes="disque", louvers=7, trunk=(-2.1, 1.2), spare_rear=False)
    B = parts[0]
    for x in (-1.25, -0.55, 0.15):            # plaques de blindage rivetées entre les meurtrières
        for z in (0.74, -0.74):
            box(B, "Carrosserie2", (x, 1.55, z * 1.01), (0.28, 0.6, 0.02))
            for yy in (1.3, 1.8):
                box(B, "Chrome", (x, yy, z * 1.03), (0.03, 0.03, 0.02))
    return parts

def duesenberg():
    return thirties("duesenberg", xf=1.95, xr=-1.35, hood=(0.15, 2.65), hood_w=0.4, body_w=0.68, cab=(-1.2, 0.1), tail=-2.05, r=0.42, tr=0.7, belt=1.1,
                    grille="temple", grille_h=0.62, side_spares=True, open_top=True, pipes=4, fmat="Carrosserie2", louvers=0, spare_rear=False, trunk=(-1.95, 1.05), ww=True)

def rolls():
    return thirties("rolls_phantom", xf=1.85, xr=-1.55, hood=(0.4, 2.55), hood_w=0.4, body_w=0.72, cab=(-1.95, 0.35), tail=-2.3, r=0.44, tr=0.72, roof=2.02, belt=1.2,
                    panes=[(-1.75, -1.15), (-1.0, -0.35), (-0.22, 0.2)], grille="temple", grille_h=0.7, roof_mat="Carrosserie2", fmat="Carrosserie", side_spares=True, trunk=(-2.15, 1.25), spare_rear=False, louvers=0)

def hispano():
    return thirties("hispano_j12", xf=2.0, xr=-1.4, hood=(0.2, 2.75), hood_w=0.4, body_w=0.66, cab=(-1.1, 0.15), tail=-1.75, r=0.42, tr=0.7, belt=1.08,
                    grille="temple", grille_h=0.6, open_top=True, boat_tail=True, roof_mat="Carrosserie2", fmat="Carrosserie", louvers=0, spare_rear=False)

def mercedes():
    return thirties("mercedes40", xf=1.7, xr=-1.4, hood=(0.25, 2.5), hood_w=0.38, body_w=0.68, cab=(-1.0, 0.25), tail=-2.2, r=0.4, tr=0.7, belt=1.05, roof=1.6,
                    panes=[(-0.75, 0.1)], grille="vee", grille_h=0.55, side_spares=True, roof_mat="Carrosserie2", fl=0.55, fw=0.42, louvers=0, trunk=(-2.05, 1.0), spare_rear=False, pipes=3, ww=True)

def truck():
    B = Part("Carrosserie")
    r = 0.4; xf, xr, tr = 1.55, -1.45, 0.68
    body(B, [(0.35, 0.6, 1.2, 0.42, 0.36, 0.4), (1.9, 0.62, 1.12, 0.4, 0.33, 0.38), (1.95, 0.64, 1.1, 0.36, 0.3, 0.34)], e=5.0)
    body(B, [(-0.55, 0.6, 1.95, 0.68, 0.62, 0.68), (0.35, 0.6, 1.95, 0.68, 0.62, 0.68)], e=6.0)          # cabine
    windows(B, [(-0.35, 0.15)], 1.3, 1.75, 0.685)
    windshield(B, 0.36, 1.28, 1.8, 0.6, split=True)
    thirties_base(B, xf, xr, tr, r, fl=0.45, rl=0.4, fw=0.34, board=True)
    grille_rect(B, 1.97, 0.66, 1.12, 0.3, 8)
    for z in (0.55, -0.55):
        headlight(B, 1.9, 1.15, z, 0.12)
    bumper(B, 2.2, 0.5, 0.8)
    box(B, "Noir", (-1.4, 0.62, 0), (2.4, 0.1, 1.2))                      # châssis
    box(B, "Bois", (-1.45, 0.72, 0), (2.4, 0.06, 1.6))                     # plateau
    for z in (0.79, -0.79):
        for yy in (0.95, 1.2):
            box(B, "Bois", (-1.45, yy, z), (2.4, 0.16, 0.04))
        for x in (-2.6, -1.85, -1.05, -0.3):
            box(B, "Bois", (x, 1.0, z), (0.06, 0.55, 0.05))
    taillights(B, -2.66, 0.75, 0.7)
    C = Part("Chargement")
    for i, (x, z) in enumerate([(-2.2, 0.35), (-2.2, -0.35), (-1.6, 0.35), (-1.6, -0.35), (-1.0, 0.0)]):
        box(C, "Bois", (x, 0.98, z), (0.5, 0.45, 0.5))
        box(C, "Noir", (x, 0.98, z), (0.52, 0.04, 0.52))
        for offset in (-0.17, 0.17):
            box(C, "Bois clair", (x, 1.213, z + offset), (0.51, 0.018, 0.07))
    for z in (-0.35, 0.35):
        cyl(C, "Bois", (-0.45, 1.05, z), 0.24, 0.60, "y", 10)
        for y in (0.82, 1.22):
            cyl(C, "Acier", (-0.45, y, z), 0.247, 0.04, "y", 10)
        cyl(C, "Bois clair", (-0.45, 1.352, z), 0.215, 0.018, "y", 10)
    return [B, C] + wheels4(xf, xr, tr, r, style="disque")

# ================================================================== années 40

def forties(name, xf=1.35, xr=-1.35, tr=0.68, r=0.37, front=2.2, tail=-2.3, belt=1.0, roof=1.6, cab=(-1.2, 0.4), body_w=0.78, hood_w=0.62,
            grille="ford41", panes=None, trunk_y=0.95, fender_thick=0.32, spare_back=False, two_tone=False):
    B = Part("Carrosserie")
    # caisse principale (capot + coffre) arrondie
    body(B, [(tail, 0.45, trunk_y - 0.2, body_w * 0.6, body_w * 0.5, body_w * 0.55), (tail + 0.35, 0.4, trunk_y, body_w * 0.85, body_w * 0.7, body_w * 0.8), (cab[0], 0.38, belt, body_w, body_w * 0.85, body_w * 0.95),
             (cab[1], 0.38, belt, body_w * 0.95, body_w * 0.82, body_w * 0.9), (front - 0.45, 0.45, belt - 0.08, hood_w * 1.1, hood_w * 0.8, hood_w), (front, 0.5, belt - 0.2, hood_w * 0.8, hood_w * 0.55, hood_w * 0.7)], e=3.2, step=0.3)
    # habitacle arrondi
    body(B, [(cab[0] - 0.15, belt - 0.02, belt + 0.05, body_w * 0.8, body_w * 0.7, body_w * 0.85), (cab[0] + 0.25, belt - 0.02, roof, body_w * 0.88, body_w * 0.62, body_w * 0.92),
             (cab[1] - 0.35, belt - 0.02, roof, body_w * 0.88, body_w * 0.62, body_w * 0.92), (cab[1], belt - 0.02, belt + 0.06, body_w * 0.8, body_w * 0.7, body_w * 0.85)], "Carrosserie2" if two_tone else "Carrosserie", e=3.0, step=0.25)
    if panes:
        windows(B, panes, belt + 0.08, roof - 0.2, body_w * 0.86)
    windshield_slope(B, cab[1] - 0.03, belt + 0.04, cab[1] - 0.33, roof - 0.06, body_w * 0.5, split=True)
    # ailes en pontons bombés
    for z in (tr, -tr):
        fender(B, xf, z * 0.9, r, 0.52, front=0.3, rear=0.6, thick=fender_thick + 0.06, drop_f=0.15, drop_r=0.25, e=2.6, ybase=0.4, gap=0.05)
        fender(B, xr, z * 0.93, r, 0.5, front=0.4, rear=0.55, thick=fender_thick, drop_f=0.25, drop_r=0.15, e=2.6, ybase=0.4, gap=0.05)
    for z in (tr + 0.02, -tr - 0.02):
        headlight(B, xf + 0.45, 0.88, z * 0.95, 0.11, stalk=False)
    if grille == "ford41":
        grille_rect(B, front + 0.01, 0.55, 0.95, 0.16, 7)
        for z in (0.4, -0.4):
            grille_rect(B, front - 0.12, 0.55, 0.7, 0.14, 5, horiz=True)
    elif grille == "lincoln":
        grille_rect(B, front + 0.01, 0.52, 0.78, 0.45, 8, horiz=True)
    elif grille == "mercury":
        grille_rect(B, front + 0.02, 0.5, 0.82, 0.38, 6)
    bumper(B, front + 0.1, 0.45, tr + 0.2, h=0.1)
    bumper(B, tail - 0.1, 0.45, tr + 0.18, h=0.1)
    taillights(B, tail + 0.4, 0.75, tr * 0.95, (0.12, 0.07, 0.05))
    door_seams(B, [cab[0] + 0.55], 0.45, belt, body_w * 0.95)
    if spare_back:
        cyl(B, "Carrosserie", (tail - 0.08, 0.72, 0), 0.34, 0.2, "x", 14)
        cyl(B, "Chrome", (tail - 0.19, 0.72, 0), 0.16, 0.02, "x", 12)
    return [B] + wheels4(xf, xr, tr, r, style="disque", whitewall=True)

def ford41():
    return forties("ford41", panes=[(-1.0, -0.45), (-0.35, 0.05)])

def lincoln40():
    return forties("lincoln40", xf=1.55, xr=-1.35, front=2.5, tail=-2.25, cab=(-1.0, 0.3), roof=1.5, belt=0.95, panes=[(-0.75, 0.0)], grille="lincoln", spare_back=True, hood_w=0.6)

def mercury49():
    return forties("mercury49", xf=1.45, xr=-1.45, front=2.3, tail=-2.3, cab=(-1.15, 0.35), roof=1.42, belt=0.92, panes=[(-0.95, -0.4), (-0.3, 0.0)], grille="mercury", fender_thick=0.36, body_w=0.82)

def dodge_wc():
    B = Part("Carrosserie")
    r = 0.42; xf, xr, tr = 1.3, -1.3, 0.72
    body(B, [(-2.1, 0.55, 1.15, 0.78, 0.76, 0.76), (0.5, 0.55, 1.15, 0.78, 0.76, 0.76), (0.55, 0.6, 1.25, 0.5, 0.46, 0.48), (2.0, 0.62, 1.2, 0.48, 0.44, 0.46)], e=8.0)
    for z in (tr, -tr):                                # ailes plates militaires
        box(B, "Carrosserie", (xf + 0.05, 0.98, z * 1.05), (1.3, 0.05, 0.42))
        box(B, "Carrosserie", (xf + 0.62, 0.82, z * 1.05), (0.3, 0.05, 0.42), rz=-0.6)
        box(B, "Carrosserie", (xr, 1.0, z * 1.03), (1.1, 0.05, 0.36))
    grille_rect(B, 2.02, 0.65, 1.15, 0.42, 12)
    for z in (0.55, -0.55):
        headlight(B, 2.0, 1.05, z, 0.1, stalk=False)
    windshield(B, 0.6, 1.25, 1.7, 0.72, split=True)
    body(B, [(-2.0, 1.3, 2.0, 0.75, 0.7, 0.76), (0.5, 1.3, 2.05, 0.75, 0.7, 0.76)], "Toile", e=4.0)    # bâche
    box(B, "Cuir", (-0.6, 1.2, 0), (1.8, 0.15, 1.3))
    bumper(B, 2.25, 0.55, 0.85, mat="Carrosserie", h=0.12)
    spare(B, -1.2, 1.0, 0.82, 0.38, "z")
    cyl(B, "Blanc", (-0.7, 0.86, 0.785), 0.2, 0.01, "z", 5)          # étoile blanche (pentagone)
    cyl(B, "Blanc", (-0.7, 0.86, -0.785), 0.2, 0.01, "z", 5)
    return [B] + wheels4(xf, xr, tr, r, style="militaire", width=0.26)

def jeep():
    B = Part("Carrosserie")
    r = 0.36; xf, xr, tr = 1.0, -1.0, 0.62
    body(B, [(-1.6, 0.5, 1.0, 0.66, 0.66, 0.64), (0.35, 0.5, 1.0, 0.66, 0.66, 0.64), (0.4, 0.6, 1.08, 0.5, 0.48, 0.48), (1.55, 0.62, 1.05, 0.48, 0.46, 0.46)], e=8.0)
    for z in (tr, -tr):
        box(B, "Carrosserie", (1.1, 0.95, z * 1.1), (0.9, 0.04, 0.36))
        box(B, "Carrosserie", (-1.0, 0.98, z * 1.05), (0.8, 0.04, 0.3))
    box(B, "Carrosserie", (1.57, 0.85, 0), (0.04, 0.42, 1.0))
    for i in range(9):
        box(B, "Noir", (1.59, 0.85, -0.36 + i * 0.09), (0.02, 0.3, 0.035))
    for z in (0.42, -0.42):
        cyl(B, "Optiques", (1.6, 0.92, z), 0.07, 0.03, "x", 8)
    windshield(B, 0.42, 1.05, 1.45, 0.62, rz=0.1, split=True)
    box(B, "Cuir", (-0.4, 1.05, 0), (1.2, 0.18, 1.1))
    spare(B, -1.68, 0.85, 0, 0.33)
    bumper(B, 1.7, 0.5, 0.75, mat="Carrosserie")
    cyl(B, "Blanc", (0.6, 0.8, 0.665), 0.16, 0.01, "z", 5); cyl(B, "Blanc", (0.6, 0.8, -0.665), 0.16, 0.01, "z", 5)
    return [B] + wheels4(xf, xr, tr, r, style="militaire", width=0.24)

# ================================================================== années 50

def fifties(name, xf=1.45, xr=-1.5, tr=0.72, r=0.36, front=2.45, tail=-2.55, belt=0.95, roof=1.45, cab=(-1.0, 0.45), w=0.9,
            fins=0.0, wrap=True, grille="caisson", two_tone_side=False, panes=None, roof_mat="Carrosserie2", quad=False, tails=2, hump=False, scoop=False, porthole=False, dagmar=False, fastback=False):
    B = Part("Carrosserie")
    prof = [(tail, 0.42, belt - 0.05, w * 0.92), (tail + 0.4, 0.33, belt, w), (front - 0.4, 0.33, belt - 0.02, w), (front, 0.4, belt - 0.12, w * 0.92)]
    slab(B, prof, [xf, xr], r, w, w * 0.93, w * 0.9, e=5.0, gap=0.08)
    # habitacle
    if fastback:
        body(B, [(tail + 0.3, belt - 0.02, belt + 0.03, w * 0.8, w * 0.75, w * 0.85), (cab[0], belt - 0.02, roof - 0.05, w * 0.85, w * 0.7, w * 0.9), (cab[1] - 0.35, belt - 0.02, roof, w * 0.85, w * 0.72, w * 0.9), (cab[1], belt - 0.02, belt + 0.04, w * 0.8, w * 0.75, w * 0.85)], roof_mat, e=4.0, step=0.3)
    else:
        body(B, [(cab[0] - 0.1, belt - 0.02, belt + 0.03, w * 0.85, w * 0.8, w * 0.9), (cab[0] + 0.15, belt - 0.02, roof, w * 0.87, w * 0.78, w * 0.9), (cab[1] - 0.3, belt - 0.02, roof, w * 0.87, w * 0.78, w * 0.9), (cab[1], belt - 0.02, belt + 0.04, w * 0.85, w * 0.8, w * 0.9)], roof_mat, e=6.0, step=0.3)
    if panes:
        windows(B, panes, belt + 0.07, roof - 0.08, w * 0.875)
    if porthole:
        for z in (w * 0.875 + 0.01, -w * 0.875 - 0.01):
            cyl(B, "Verre", (cab[0] + 0.25, belt + 0.25, z), 0.09, 0.01, "z", 10)
            cyl(B, "Chrome", (cab[0] + 0.25, belt + 0.25, z * 0.999), 0.11, 0.008, "z", 10)
    windshield_slope(B, cab[1] + 0.035, belt + 0.04, cab[1] - 0.24, roof - 0.04, w * 0.69, out=0.026)
    if wrap:
        for z in (w * 0.82, -w * 0.82):
            box(B, "Verre", (cab[1] - 0.25, belt + 0.25, z), (0.25, 0.32, 0.012), ry=0.6 if z > 0 else -0.6)
    # chromes : jonc latéral, pare-chocs massifs
    for z in (w + 0.005, -w - 0.005):
        box(B, "Chrome", ((front + tail) / 2 + 0.2, belt - 0.22, z), (front - tail - 1.2, 0.025, 0.012))
    if two_tone_side:
        for z in (w + 0.006, -w - 0.006):
            box(B, "Carrosserie2", ((front + tail) / 2 - 0.4, belt - 0.12, z), (2.4, 0.18, 0.01))
    bumper(B, front + 0.08, 0.42, w + 0.05, h=0.13, d=0.14)
    bumper(B, tail - 0.08, 0.42, w + 0.05, h=0.13, d=0.14)
    if dagmar:
        for z in (0.45, -0.45):
            cyl(B, "Chrome", (front + 0.2, 0.55, z), 0.1, 0.18, "x", 10, 0.04)
    gy0, gy1 = 0.48, belt - 0.2
    if grille == "caisson":
        grille_rect(B, front + 0.01, gy0, gy1, w * 0.6, 7, horiz=True)
        for i in range(5):
            box(B, "Chrome", (front + 0.045, (gy0 + gy1) / 2, -w * 0.5 + i * w * 0.25), (0.012, gy1 - gy0, 0.012))
    elif grille == "ovale":
        ell(B, "Chrome", (front + 0.01, (gy0 + gy1) / 2, 0), (0.05, (gy1 - gy0) / 2 + 0.03, w * 0.45), 12, 6)
        ell(B, "Noir", (front + 0.03, (gy0 + gy1) / 2, 0), (0.04, (gy1 - gy0) / 2, w * 0.4), 12, 6)
    elif grille == "triangle":
        grille_rect(B, front + 0.01, gy0, gy1, w * 0.55, 5, horiz=True)
        box(B, "Chrome", (front + 0.05, gy1 - 0.05, 0), (0.04, 0.06, w * 0.6), rz=0.0)
    elif grille == "large":
        grille_rect(B, front + 0.01, gy0, gy1 - 0.02, w * 0.8, 9)
    lights = [0.5, 0.72] if quad else [0.62]
    for zz in lights:
        for z in (w * zz, -w * zz):
            lamp_lens(B, front + 0.016, belt - 0.12, z, 0.088)
    # ailerons et feux arrière
    if fins > 0:
        for z in (w * 0.88, -w * 0.88):
            body(B, [(tail - 0.02, belt - 0.05, belt + fins, 0.06, 0.03, 0.06, ), (tail + 0.9, belt - 0.05, belt + 0.02, 0.06, 0.03, 0.06)], "Carrosserie", n=8, e=3.0, zc=z)
    for k in range(tails):
        for z in (w * (0.75 - 0.22 * k), -w * (0.75 - 0.22 * k)):
            y = belt - 0.15 + (fins * 0.5 if fins and k == 0 else 0)
            cyl(B, "Chrome", (tail - 0.024, y, z), 0.078, 0.028, "x", 10)
            ell(B, "Feux", (tail - 0.047, y, z), (0.028, 0.065, 0.065), 8, 4)
    if hump:
        cyl(B, "Carrosserie", (tail + 0.45, belt + 0.02, 0), 0.33, 0.08, "y", 16)
    if scoop:
        box(B, "Carrosserie", (front - 0.9, belt + 0.03, 0), (0.6, 0.08, 0.35))
        box(B, "Noir", (front - 0.6, belt + 0.03, 0), (0.02, 0.06, 0.3))
    door_seams(B, [cab[0] + 0.7], 0.45, belt - 0.02, w)
    return [B] + wheels4(xf, xr, tr, r, style="disque", whitewall=True)

def hudson51():
    return fifties("hudson51", belt=0.88, roof=1.38, w=0.92, grille="triangle", panes=[(-0.75, -0.2), (-0.1, 0.25)], roof_mat="Carrosserie", fastback=True, wrap=False)

def eldorado53():
    return fifties("eldorado53", front=2.65, tail=-2.65, xf=1.55, xr=-1.6, roof=1.42, w=0.94, fins=0.12, grille="large", panes=[(-0.7, 0.2)], dagmar=True, roof_mat="Carrosserie2")

def belair55():
    return fifties("belair55", roof=1.5, grille="caisson", panes=[(-0.85, -0.3), (-0.2, 0.25)], two_tone_side=True, roof_mat="Carrosserie2", wrap=True)

def tbird55():
    return fifties("tbird55", front=2.25, tail=-2.2, xf=1.3, xr=-1.3, cab=(-0.75, 0.35), roof=1.33, w=0.86, grille="ovale", panes=[(-0.45, 0.15)], porthole=True, scoop=True, fins=0.05)

def continental56():
    return fifties("continental56", front=2.7, tail=-2.7, xf=1.6, xr=-1.6, cab=(-0.95, 0.5), roof=1.42, w=0.93, grille="large", panes=[(-0.7, 0.3)], hump=True, roof_mat="Carrosserie2")

def impala58():
    return fifties("impala58", front=2.6, tail=-2.6, xf=1.55, xr=-1.55, roof=1.4, w=0.95, grille="large", panes=[(-0.7, -0.15), (-0.05, 0.3)], quad=True, tails=3, roof_mat="Carrosserie2")

# ------------------------------------------------------------------ années 60
def cadillac59():
    return fifties("cadillac59", front=2.8, tail=-2.85, xf=1.6, xr=-1.65, roof=1.36, belt=0.9, w=0.97, fins=0.42, grille="large", quad=True, tails=2, panes=[(-0.75, -0.15), (-0.05, 0.3)], roof_mat="Carrosserie2")

def continental61():
    return fifties("continental61", front=2.75, tail=-2.75, xf=1.55, xr=-1.6, cab=(-0.95, 0.4), roof=1.36, belt=0.9, w=0.95, grille="large", quad=True, panes=[(-0.75, -0.2), (-0.1, 0.25)], roof_mat="Carrosserie", wrap=False)

def mustang64():
    return fifties("mustang64", front=2.15, tail=-2.1, xf=1.3, xr=-1.3, tr=0.7, cab=(-0.75, 0.3), roof=1.28, belt=0.86, w=0.86, grille="caisson", fastback=True, scoop=True, panes=[(-0.55, 0.1)], roof_mat="Carrosserie", wrap=False)

def impala64():
    return fifties("impala64", front=2.6, tail=-2.6, xf=1.5, xr=-1.5, roof=1.36, belt=0.9, w=0.94, grille="large", quad=True, tails=3, panes=[(-0.7, -0.15), (-0.05, 0.3)], roof_mat="Carrosserie", wrap=False)

# ------------------------------------------------------------------ voitures de collection 1936-1960
def delahaye135():
    return thirties("delahaye135", hood=(0.4, 2.0), hood_w=0.36, body_w=0.62, belt=1.05, roof=1.62, cab=(-1.4, 0.3), tail=-2.15,
                    panes=[(-1.2, -0.3)], grille="pointe", spokes="rayons", ww=True, trunk=(-1.6, 0.95), louvers=7, spare_rear=False, fl=0.5, fw=0.4)

def talbot150():
    return thirties("talbot150", hood=(0.35, 1.95), hood_w=0.35, body_w=0.6, belt=1.0, roof=1.55, cab=(-1.3, 0.25), tail=-2.0,
                    panes=[(-1.05, -0.2)], grille="coeur", spokes="disque", ww=False, trunk=(-1.5, 0.9), louvers=0, spare_rear=False, fl=0.6, fw=0.42)

def jaguarxk120():
    return forties("jaguarxk120", xf=1.35, xr=-1.2, front=2.15, tail=-1.95, cab=(-0.9, 0.05), roof=1.28, belt=0.88, body_w=0.72, hood_w=0.52, panes=[(-0.6, -0.15)], grille="mercury", fender_thick=0.26)

def mercedes300sl():
    return fifties("mercedes300sl", front=2.15, tail=-2.15, xf=1.25, xr=-1.25, tr=0.68, cab=(-0.6, 0.3), roof=1.28, belt=0.82, w=0.86, grille="ovale", fastback=True, panes=[(-0.4, 0.1)], roof_mat="Carrosserie", wrap=False)

def ferrari250():
    return fifties("ferrari250", front=2.2, tail=-2.1, xf=1.3, xr=-1.25, tr=0.68, cab=(-0.65, 0.25), roof=1.25, belt=0.8, w=0.84, grille="ovale", fastback=True, scoop=True, panes=[(-0.45, 0.05)], roof_mat="Carrosserie", wrap=False)

def rollscloud():
    return fifties("rollscloud", front=2.6, tail=-2.6, xf=1.5, xr=-1.5, cab=(-1.05, 0.4), roof=1.58, belt=1.0, w=0.88, grille="large", panes=[(-0.85, -0.3), (-0.2, 0.25)], roof_mat="Carrosserie2", wrap=False, two_tone_side=False)

# ------------------------------------------------------------------ collection 1940-1948 (entre la Talbot et la Jaguar)
def continental41():
    # Lincoln Continental : capot interminable, habitacle court, roue de secours sur la malle
    return forties("continental41", xf=1.6, xr=-1.3, front=2.6, tail=-2.15, cab=(-0.95, 0.12), roof=1.43, belt=0.95, panes=[(-0.7, -0.05)],
                   grille="lincoln", spare_back=True, hood_w=0.58, body_w=0.76)

def towncountry46():
    # Chrysler Town & Country : flancs en frêne verni encadré de bois clair, panneaux d'acajou
    parts = forties("towncountry46", xf=1.45, xr=-1.4, front=2.35, tail=-2.3, cab=(-1.0, 0.35), roof=1.5, belt=0.98, panes=[(-0.8, -0.3), (-0.2, 0.15)],
                    grille="mercury", fender_thick=0.34, body_w=0.8)
    B = parts[0]
    # deux panneaux par flanc, collés à la tôle (la caisse est plus large à l'arrière qu'aux portes avant)
    for x0, x1, zw in ((-2.0, -0.55, 0.838), (-0.5, 0.6, 0.792)):
        for s in (1.0, -1.0):
            z = zw * s
            box(B, "Bois", ((x0 + x1) / 2, 0.74, z), (x1 - x0, 0.36, 0.012))
            for yy in (0.56, 0.92):
                box(B, "Blanc", ((x0 + x1) / 2, yy, z * 1.004), (x1 - x0, 0.04, 0.012))
            for xx in (x0, x1):
                box(B, "Blanc", (xx, 0.74, z * 1.004), (0.04, 0.36, 0.012))
    return parts

def tucker48():
    # Tucker 48 « Torpedo » : fastback bas et large, troisième phare au centre (« l'œil de cyclope »)
    parts = fifties("tucker48", front=2.6, tail=-2.65, xf=1.55, xr=-1.5, cab=(-1.15, 0.3), roof=1.42, belt=0.9, w=0.93, grille="large",
                    fastback=True, panes=[(-0.85, -0.3), (-0.2, 0.15)], roof_mat="Carrosserie", wrap=False)
    B = parts[0]
    cyl(B, "Chrome", (2.58, 0.8, 0), 0.12, 0.08, "x", 12)
    cyl(B, "Optiques", (2.63, 0.8, 0), 0.1, 0.02, "x", 12)
    for z in (0.62, -0.62):
        box(B, "Noir", (-2.0, 1.02, z * 0.9), (0.5, 0.03, 0.012))     # ouïes du moteur arrière
    return parts

# ------------------------------------------------------------------ garage de la villa (Montreux) et collection 1949-1953
def kidney(B, x, yb, yt, half_gap=0.09, w=0.075, bars=3, tilt=0.0):
    """Double calandre verticale BMW (les « haricots »), en deux parties de part et d'autre de l'axe."""
    cy = (yb + yt) / 2; h = yt - yb
    for s in (1, -1):
        z = s * (half_gap + w)
        box(B, "Chrome", (x, cy, z), (0.05, h + 0.05, 2 * w + 0.04), rz=tilt)
        box(B, "Noir", (x + 0.015, cy, z), (0.05, h, 2 * w), rz=tilt)
        for i in range(bars):
            box(B, "Chrome", (x + 0.035, cy, z - w + 2 * w * (i + 0.5) / bars), (0.012, h, 0.012), rz=tilt)

def kidney_wide(B, x, y, half_gap=0.06, w=0.22, h=0.1):
    """Haricots BMW couchés (503, 507)."""
    for s in (1, -1):
        z = s * (half_gap + w)
        box(B, "Chrome", (x, y, z), (0.05, h + 0.04, 2 * w + 0.03))
        box(B, "Noir", (x + 0.015, y, z), (0.05, h, 2 * w))
        for i in range(3):
            box(B, "Chrome", (x + 0.035, y - h / 2 + h * (i + 0.5) / 3, z), (0.012, 0.012, 2 * w))

def mercedes_grille(B, x, yb, yt, w, star_y):
    """Calandre Mercedes haute, cadre chrome, barreaux verticaux et étoile sur le capot."""
    grille_rect(B, x, yb, yt, w, 9)
    box(B, "Chrome", (x + 0.02, yt + 0.05, 0), (0.08, 0.06, 2 * w + 0.08))
    for a in range(12):
        t, u = a * math.tau / 12, (a + 1) * math.tau / 12
        def rim(angle, radius):
            return (x + 0.01, star_y + radius * math.sin(angle), radius * math.cos(angle))
        B.quad("Chrome", rim(t, 0.05), rim(u, 0.05), rim(u, 0.042), rim(t, 0.042))
    for a in range(3):
        angle = math.pi / 2 + a * 2 * math.pi / 3
        tip = (x + 0.01, star_y + 0.049 * math.sin(angle), 0.049 * math.cos(angle))
        B.tri("Chrome", (x + 0.01, star_y - 0.006, -0.006), tip,
              (x + 0.01, star_y + 0.006, 0.006))

def bmw327():
    # cabriolet BMW 327 (1937-1941) : long capot, haricots verticaux, bicolore, capote repliée, roues arrière carénées
    B = Part("Carrosserie")
    r = 0.34; xf, xr, tr = 1.35, -1.25, 0.64
    body(B, [(-2.0, 0.55, 0.9, 0.48, 0.42, 0.45), (-1.7, 0.45, 0.98, 0.62, 0.55, 0.58), (-0.2, 0.44, 1.0, 0.64, 0.56, 0.6),
             (0.2, 0.5, 1.0, 0.5, 0.42, 0.46), (1.8, 0.56, 0.95, 0.4, 0.32, 0.36), (2.05, 0.6, 0.9, 0.3, 0.24, 0.27)], e=4.0, step=0.3)
    # bande de couleur claire le long de la caisse (bicolore), et ailes de la seconde couleur
    for z in (0.6, -0.6):
        box(B, "Carrosserie2", (-0.6, 0.78, z * 1.02), (2.4, 0.08, 0.012))
    for side in (-1, 1):
        z = side * tr
        fender(B, xf, z, r, 0.38, front=0.42, rear=0.40, drop_f=0.18, drop_r=0.35,
               mat="Carrosserie2", e=2.45, ybase=0.42, thick=0.105)
        fender(B, xr, z, r, 0.39, front=0.34, rear=0.52, drop_f=0.3, drop_r=0.2,
               mat="Carrosserie2", e=2.5, ybase=0.42, thick=0.11)
    # habitacle ouvert : pare-brise, sièges en cuir, capote repliée derrière les sièges
    windshield(B, 0.15, 1.02, 1.38, 0.5, rz=0.18)
    for z in (-0.24, 0.24):
        ell(B, "Cuir", (-0.47, 0.987, z), (0.32, 0.086, 0.212), 8, 4)
        body(B, [(-0.92, 0.97, 1.20, 0.20, 0.16, 0.19),
                 (-0.80, 0.94, 1.23, 0.21, 0.18, 0.20),
                 (-0.72, 0.97, 1.16, 0.19, 0.15, 0.18)], "Cuir", n=8, zc=z)
    cyl(B, "Toile", (-1.15, 1.08, 0), 0.16, 1.12, "z", 10)
    box(B, "Toile", (-1.28, 1.02, 0), (0.28, 0.14, 1.1))
    cyl(B, "Noir", (0.35, 1.05, 0.0), 0.15, 0.03, "x", 12)                     # volant
    # calandre en deux haricots verticaux, phares intégrés aux ailes
    kidney(B, 2.08, 0.6, 0.98, half_gap=0.03, w=0.07, tilt=-0.08)
    for z in (0.42, -0.42):
        lamp_lens(B, 1.925, 0.82, z, 0.085)
    hood_louvers(B, 0.9, 6, 0.8, 0.41, h=0.1, step=0.1, mat="Chrome")
    bumper(B, 2.3, 0.45, tr + 0.12, h=0.07)
    bumper(B, -2.15, 0.48, tr + 0.08, h=0.07)
    taillights(B, -2.02, 0.78, 0.36)
    door_seams(B, [-0.35], 0.5, 0.98, 0.6, handles=True)
    return [B] + wheels4(xf, xr, tr, r, style="disque", whitewall=True)

def adenauer300():
    parts = forties("adenauer300", xf=1.55, xr=-1.5, front=2.5, tail=-2.45, cab=(-1.15, 0.45), roof=1.66, belt=1.02, panes=[(-0.95, -0.4), (-0.3, 0.3)],
                    grille="aucune", fender_thick=0.34, body_w=0.82, hood_w=0.6)
    mercedes_grille(parts[0], 2.5, 0.52, 0.98, 0.24, 1.05)
    return parts

def bmw501():
    parts = forties("bmw501", xf=1.45, xr=-1.4, front=2.35, tail=-2.4, cab=(-1.05, 0.4), roof=1.6, belt=1.0, panes=[(-0.85, -0.35), (-0.25, 0.25)],
                    grille="aucune", fender_thick=0.36, body_w=0.82, hood_w=0.58)
    kidney(parts[0], 2.36, 0.58, 0.92, half_gap=0.04, w=0.08)
    return parts

def bmw503():
    parts = fifties("bmw503", front=2.35, tail=-2.4, xf=1.38, xr=-1.38, tr=0.7, cab=(-0.75, 0.35), roof=1.36, belt=0.86, w=0.87, grille="aucune",
                    panes=[(-0.5, 0.15)], roof_mat="Carrosserie", wrap=False)
    kidney_wide(parts[0], 2.37, 0.66, half_gap=0.05, w=0.2, h=0.09)
    return parts

def roadster(name, front, tail, xf, xr, tr, belt, w, r=0.34, grille="ovale", kidney_bmw=False, scoop=False, top_folded=True, porthole=False, louvers=0):
    """Roadster à caisse ponton : pare-brise bas, sièges en cuir, capote repliée."""
    B = Part("Carrosserie")
    prof = [(tail, 0.42, belt - 0.06, w * 0.88), (tail + 0.45, 0.33, belt, w), (front - 0.45, 0.33, belt - 0.03, w), (front, 0.4, belt - 0.14, w * 0.9)]
    slab(B, prof, [xf, xr], r, w, w * 0.92, w * 0.9, e=5.0, gap=0.08)
    cab_f = xf - 0.85
    windshield(B, cab_f, belt + 0.02, belt + 0.32, w * 0.75, rz=0.3)
    box(B, "Cuir", (cab_f - 0.6, belt + 0.0, 0), (0.95, 0.1, w * 1.5))
    for z in (w * 0.4, -w * 0.4):
        box(B, "Cuir", (cab_f - 0.95, belt + 0.18, z), (0.14, 0.3, w * 0.6))
    cyl(B, "Noir", (cab_f - 0.25, belt + 0.12, w * 0.4), 0.14, 0.03, "x", 12)
    if top_folded:
        cyl(B, "Toile", (cab_f - 1.2, belt + 0.06, 0), 0.13, w * 1.6, "z", 10)
    gy = belt - 0.25
    if kidney_bmw:
        kidney_wide(B, front + 0.01, gy, half_gap=0.04, w=w * 0.28, h=0.09)
    elif grille == "ovale":
        ell(B, "Chrome", (front + 0.01, gy, 0), (0.05, 0.14, w * 0.38), 12, 6)
        ell(B, "Noir", (front + 0.03, gy, 0), (0.04, 0.11, w * 0.33), 12, 6)
    elif grille == "large":
        grille_rect(B, front + 0.01, gy - 0.1, gy + 0.08, w * 0.7, 9)
    for z in (w * 0.68, -w * 0.68):
        lamp_lens(B, front - 0.018, belt - 0.12, z, 0.087)
    for z in (w + 0.005, -w - 0.005):
        box(B, "Chrome", ((front + tail) / 2 + 0.2, belt - 0.2, z), (front - tail - 1.3, 0.02, 0.012))
        if porthole:
            for k in range(3):
                cyl(B, "Chrome", (xf - 0.2 - k * 0.18, belt - 0.08, z), 0.04, 0.01, "z", 8)
        for i in range(louvers):
            box(B, "Chrome", (xf - 0.05 + i * 0.08, belt - 0.3, z * 1.002), (0.04, 0.12, 0.012))
    if scoop:
        box(B, "Carrosserie", (front - 0.9, belt + 0.03, 0), (0.6, 0.07, 0.3))
    bumper(B, front + 0.07, 0.42, w + 0.02, h=0.1, d=0.1)
    bumper(B, tail - 0.07, 0.42, w + 0.02, h=0.1, d=0.1)
    taillights(B, tail - 0.02, belt - 0.15, w * 0.7)
    door_seams(B, [cab_f - 0.2], 0.45, belt - 0.02, w, handles=False)
    return [B] + wheels4(xf, xr, tr, r, style="disque", whitewall=False)

def bmw507():
    return roadster("bmw507", 2.2, -2.15, 1.3, -1.25, 0.68, 0.86, 0.84, kidney_bmw=True, louvers=3)

def ferrari166():
    return roadster("ferrari166", 1.95, -1.9, 1.15, -1.1, 0.62, 0.84, 0.76, r=0.33, grille="ovale", top_folded=False)

def buickskylark():
    return roadster("buickskylark", 2.6, -2.6, 1.55, -1.5, 0.74, 0.9, 0.93, r=0.36, grille="large", porthole=True)

def astondb2():
    return fifties("astondb2", front=2.15, tail=-2.15, xf=1.3, xr=-1.25, tr=0.68, cab=(-0.7, 0.3), roof=1.32, belt=0.84, w=0.84, grille="ovale",
                   fastback=True, panes=[(-0.45, 0.1)], roof_mat="Carrosserie", wrap=False)

def bentleyrc():
    parts = fifties("bentleyrc", front=2.55, tail=-2.55, xf=1.55, xr=-1.45, tr=0.72, cab=(-1.0, 0.4), roof=1.48, belt=0.98, w=0.88, grille="aucune",
                    fastback=True, panes=[(-0.8, -0.3), (-0.2, 0.2)], roof_mat="Carrosserie", wrap=False)
    B = parts[0]
    box(B, "Chrome", (2.57, 0.72, 0), (0.08, 0.42, 0.42))
    box(B, "Noir", (2.6, 0.72, 0), (0.04, 0.36, 0.36))
    for i in range(8):
        box(B, "Chrome", (2.62, 0.72, -0.16 + i * 0.045), (0.012, 0.34, 0.012))
    cyl(B, "Chrome", (2.55, 0.98, 0), 0.03, 0.08, "y", 8)
    return parts

def cunninghamc3():
    return fifties("cunninghamc3", front=2.3, tail=-2.3, xf=1.4, xr=-1.35, tr=0.7, cab=(-0.75, 0.35), roof=1.33, belt=0.86, w=0.86, grille="ovale",
                   fastback=True, panes=[(-0.5, 0.15)], roof_mat="Carrosserie2", wrap=True)

# ------------------------------------------------------------------ collection européenne 1946-1951 (achetée en Suisse, expédiée à Chicago)
def silverwraith():
    # Rolls-Royce Silver Wraith, limousine noire carrossée sur mesure : long capot, calandre en temple, Spirit of Ecstasy
    parts = forties("silverwraith", xf=1.75, xr=-1.6, front=2.85, tail=-2.75, cab=(-1.55, 0.45), roof=1.7, belt=1.06,
                    panes=[(-1.35, -0.85), (-0.75, -0.2), (-0.1, 0.32)], grille="aucune", fender_thick=0.34, body_w=0.82, hood_w=0.56)
    B = parts[0]
    box(B, "Chrome", (2.86, 0.82, 0), (0.1, 0.62, 0.44))
    box(B, "Noir", (2.9, 0.8, 0), (0.04, 0.54, 0.36))
    for i in range(9):
        box(B, "Chrome", (2.92, 0.8, -0.16 + i * 0.04), (0.012, 0.52, 0.012))
    box(B, "Chrome", (2.88, 1.14, 0), (0.14, 0.05, 0.48))
    cyl(B, "Chrome", (2.84, 1.2, 0), 0.03, 0.12, "y", 8)
    box(B, "Chrome", (2.84, 1.3, 0), (0.1, 0.06, 0.02))
    box(B, "Verre", (-0.55, 1.4, 0), (0.02, 0.4, 1.3))          # la vitre de séparation du chauffeur
    return parts

def aston2l():
    return roadster("aston2l", 2.1, -2.05, 1.25, -1.2, 0.66, 0.86, 0.8, grille="ovale")

def gmünd(cabriolet):
    B = Part("Carrosserie")
    axles = (1.1, -1.1)
    r, track = (0.34 if cabriolet else 0.36), 0.62
    # Capot bas au centre, ailes plus hautes et poupe plongeante.
    slab(B, [(-1.95, 0.42, 0.58, 0.53), (-1.56, 0.34, 0.76, 0.72),
             (-0.95, 0.32, 0.88, 0.81), (0.40, 0.31, 0.87, 0.79),
             (0.95, 0.34, 0.78, 0.77), (1.60, 0.39, 0.67, 0.69),
             (1.95, 0.44, 0.55, 0.50)],
         axles, r, 0.81, 0.69, 0.74, e=3.1, gap=0.045)
    for side in (-1, 1):
        z = side * 0.59
        body(B, [(0.67, 0.66, 0.83, 0.12, 0.10, 0.11),
                 (1.06, 0.67, 0.91, 0.19, 0.15, 0.16),
                 (1.49, 0.65, 0.86, 0.17, 0.12, 0.15),
                 (1.75, 0.59, 0.73, 0.11, 0.09, 0.10)], n=10, e=2.3, zc=z)
        lamp_lens(B, 1.64, 0.765, z, 0.097)
    if cabriolet:
        windshield_slope(B, 0.41, 0.85, 0.18, 1.19, 0.50, split=True)
        for side in (-1, 1):
            z = side * 0.255
            box(B, "Cuir", (-0.32, 0.89, z), (0.49, 0.12, 0.40))
            box(B, "Cuir", (-0.57, 1.01, z), (0.14, 0.34, 0.40), rz=0.18)
        cyl(B, "Toile", (-0.80, 0.94, 0), 0.107, 0.92, "z", 10)
    else:
        body(B, [(-1.61, 0.73, 0.80, 0.55, 0.48, 0.51),
                 (-1.06, 0.80, 1.04, 0.60, 0.48, 0.57),
                 (-0.68, 0.82, 1.24, 0.61, 0.47, 0.59),
                 (-0.20, 0.83, 1.27, 0.60, 0.46, 0.57),
                 (0.11, 0.82, 1.21, 0.59, 0.44, 0.56),
                 (0.45, 0.81, 0.89, 0.54, 0.50, 0.53)], n=14, e=3.0, step=0.20)
        windshield_slope(B, 0.43, 0.90, 0.12, 1.209, 0.48, split=True, out=0.027)
        windows(B, [(-0.65, 0.22)], 0.91, 1.13, 0.565, slant=-0.15)
        windows(B, [(-0.94, -0.69)], 0.91, 1.065, 0.55, slant=0.09)
    bumper(B, 1.943, 0.47, 0.55, d=0.08, h=0.071)
    bumper(B, -1.943, 0.46, 0.55, d=0.08, h=0.071)
    taillights(B, -1.899, 0.585, 0.46, (0.07, 0.07, 0.11))
    door_seams(B, [-0.56], 0.46, 0.86, 0.789)
    return [B] + wheels4(*axles, track, r, style="disque")


def porsche356():
    return gmünd(False)

def porsche356c():
    return gmünd(True)

def aureliab20():
    return fifties("aureliab20", front=2.15, tail=-2.15, xf=1.3, xr=-1.25, tr=0.66, cab=(-0.6, 0.3), roof=1.32, belt=0.84, w=0.84,
                   grille="ovale", fastback=True, panes=[(-0.45, 0.1)], roof_mat="Carrosserie", wrap=False)

CARS = {
    "sedan": (sedan, {"Carrosserie": [0.03, 0.03, 0.035]}),
    "silverwraith": (silverwraith, {"Carrosserie": [0.01, 0.01, 0.012]}),
    "aston2l": (aston2l, {"Carrosserie": [0.12, 0.2, 0.3]}),
    "porsche356": (porsche356, {"Carrosserie": [0.6, 0.62, 0.62]}),
    "porsche356c": (porsche356c, {"Carrosserie": [0.75, 0.72, 0.62]}),
    "aureliab20": (aureliab20, {"Carrosserie": [0.25, 0.28, 0.3]}),
    "police_car": (police, {"Carrosserie": [0.02, 0.02, 0.025]}),
    "truck": (truck, {"Carrosserie": [0.08, 0.12, 0.07]}),
    "cadillac": (cadillac, {"Carrosserie": [0.01, 0.01, 0.012]}),
    "ford_v8": (ford_v8, {"Carrosserie": [0.12, 0.02, 0.02]}),
    "packard": (packard, {"Carrosserie": [0.05, 0.06, 0.05], "Carrosserie2": [0.2, 0.21, 0.22]}),
    "duesenberg": (duesenberg, {"Carrosserie": [0.5, 0.38, 0.22], "Carrosserie2": [0.12, 0.03, 0.02]}),
    "rolls_phantom": (rolls, {"Carrosserie": [0.01, 0.01, 0.012], "Carrosserie2": [0.2, 0.02, 0.03]}),
    "hispano_j12": (hispano, {"Carrosserie": [0.62, 0.56, 0.42], "Carrosserie2": [0.2, 0.02, 0.03]}),
    "mercedes40": (mercedes, {"Carrosserie": [0.5, 0.52, 0.55], "Carrosserie2": [0.05, 0.05, 0.06]}),
    "ford41": (ford41, {"Carrosserie": [0.04, 0.06, 0.1]}),
    "lincoln40": (lincoln40, {"Carrosserie": [0.3, 0.04, 0.04]}),
    "mercury49": (mercury49, {"Carrosserie": [0.02, 0.03, 0.06]}),
    "dodge_wc": (dodge_wc, {"Carrosserie": [0.12, 0.13, 0.06]}),
    "jeep": (jeep, {"Carrosserie": [0.12, 0.13, 0.06]}),
    "hudson51": (hudson51, {"Carrosserie": [0.08, 0.14, 0.08]}),
    "eldorado53": (eldorado53, {"Carrosserie": [0.3, 0.02, 0.02], "Carrosserie2": [0.8, 0.77, 0.68]}),
    "belair55": (belair55, {"Carrosserie": [0.06, 0.4, 0.36], "Carrosserie2": [0.8, 0.77, 0.68]}),
    "tbird55": (tbird55, {"Carrosserie": [0.25, 0.45, 0.7], "Carrosserie2": [0.8, 0.77, 0.68]}),
    "continental56": (continental56, {"Carrosserie": [0.01, 0.01, 0.012], "Carrosserie2": [0.4, 0.38, 0.33]}),
    "impala58": (impala58, {"Carrosserie": [0.35, 0.03, 0.02], "Carrosserie2": [0.8, 0.77, 0.68]}),
    "cadillac59": (cadillac59, {"Carrosserie": [0.6, 0.15, 0.25], "Carrosserie2": [0.8, 0.77, 0.68]}),
    "continental61": (continental61, {"Carrosserie": [0.01, 0.01, 0.012]}),
    "mustang64": (mustang64, {"Carrosserie": [0.5, 0.02, 0.02]}),
    "impala64": (impala64, {"Carrosserie": [0.1, 0.2, 0.4]}),
    "delahaye135": (delahaye135, {"Carrosserie": [0.08, 0.15, 0.35], "Carrosserie2": [0.8, 0.77, 0.68]}),
    "talbot150": (talbot150, {"Carrosserie": [0.4, 0.42, 0.45], "Carrosserie2": [0.1, 0.1, 0.1]}),
    "jaguarxk120": (jaguarxk120, {"Carrosserie": [0.75, 0.73, 0.68]}),
    "mercedes300sl": (mercedes300sl, {"Carrosserie": [0.55, 0.57, 0.6]}),
    "ferrari250": (ferrari250, {"Carrosserie": [0.5, 0.02, 0.02]}),
    "continental41": (continental41, {"Carrosserie": [0.02, 0.03, 0.06]}),
    "towncountry46": (towncountry46, {"Carrosserie": [0.12, 0.03, 0.03]}),
    "tucker48": (tucker48, {"Carrosserie": [0.45, 0.05, 0.04]}),
    "bmw327": (bmw327, {"Carrosserie": [0.06, 0.08, 0.14], "Carrosserie2": [0.7, 0.66, 0.56]}),
    "adenauer300": (adenauer300, {"Carrosserie": [0.01, 0.01, 0.012]}),
    "bmw501": (bmw501, {"Carrosserie": [0.3, 0.3, 0.32]}),
    "bmw503": (bmw503, {"Carrosserie": [0.55, 0.56, 0.58]}),
    "bmw507": (bmw507, {"Carrosserie": [0.75, 0.73, 0.68]}),
    "ferrari166": (ferrari166, {"Carrosserie": [0.5, 0.02, 0.02]}),
    "astondb2": (astondb2, {"Carrosserie": [0.1, 0.22, 0.14]}),
    "bentleyrc": (bentleyrc, {"Carrosserie": [0.3, 0.32, 0.35]}),
    "cunninghamc3": (cunninghamc3, {"Carrosserie": [0.75, 0.75, 0.73], "Carrosserie2": [0.1, 0.15, 0.4]}),
    "buickskylark": (buickskylark, {"Carrosserie": [0.6, 0.1, 0.1]}),
    "rollscloud": (rollscloud, {"Carrosserie": [0.05, 0.05, 0.06], "Carrosserie2": [0.5, 0.48, 0.45]}),
}
if __name__ == "__main__":
    import argparse
    from pathlib import Path

    parser = argparse.ArgumentParser(description="Generate the Godot vehicle GLBs.")
    parser.add_argument("--output", type=Path,
                        default=Path(__file__).resolve().parents[2] / "assets/models/cars")
    parser.add_argument("models", nargs="*", metavar="MODEL")
    args = parser.parse_args()
    unknown = set(args.models) - CARS.keys()
    if unknown:
        parser.error("Unknown models: " + ", ".join(sorted(unknown)))
    args.output.mkdir(parents=True, exist_ok=True)
    for name in args.models or CARS:
        build, materials = CARS[name]
        export_glb(args.output / (name + ".glb"), build(), materials)
        print(name)
