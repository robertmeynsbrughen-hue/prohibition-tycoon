import sys, math, numpy as np
from kit import *
import smooth as S
from smooth import Body, fender, running_board, lamp, taillamp

# Chaque voiture : une caisse lisse (profil de côté affiné en tranches fines, sections bombées),
# ailes, vitres posées sur la tôle avec leur encadrement, joints d'ouvrants noirs, chromes.
# Les roues restent des nœuds séparés « Roue_* » (pivot au moyeu) pour tourner dans le jeu.

# ================================================================== petites pièces communes

def spare(B, x, y, z, r=0.33, axis="x", mat="Carrosserie"):
    cyl(B, "Caoutchouc", (x, y, z), r, 0.17, axis, 16)
    off = (0.06 if axis == "x" else 0)
    cyl(B, mat, (x - off if x < 0 else x + off, y, z + (0.06 if axis == "z" and z > 0 else (-0.06 if axis == "z" else 0))), r * 0.72, 0.1, axis, 12)
    cyl(B, "Chrome", (x - 2 * off if x < 0 else x + 2 * off, y, z), r * 0.25, 0.04, axis, 8)


def kidney(B, x, yb, yt, half_gap=0.09, w=0.075, bars=3, tilt=0.0):
    """Double calandre verticale BMW (les « haricots »)."""
    cy = (yb + yt) / 2; h = yt - yb
    for s in (1, -1):
        z = s * (half_gap + w)
        box(B, "Chrome", (x, cy, z), (0.05, h + 0.05, 2 * w + 0.04), rz=tilt)
        box(B, "Noir", (x + 0.015, cy, z), (0.05, h, 2 * w), rz=tilt)
        for i in range(bars):
            box(B, "Chrome", (x + 0.035, cy, z - w + 2 * w * (i + 0.5) / bars), (0.012, h, 0.012), rz=tilt)


def kidney_wide(B, x, y, half_gap=0.06, w=0.22, h=0.1):
    for s in (1, -1):
        z = s * (half_gap + w)
        box(B, "Chrome", (x, y, z), (0.05, h + 0.04, 2 * w + 0.03))
        box(B, "Noir", (x + 0.015, y, z), (0.05, h, 2 * w))
        for i in range(3):
            box(B, "Chrome", (x + 0.035, y - h / 2 + h * (i + 0.5) / 3, z), (0.012, 0.012, 2 * w))


def mercedes_grille(B, x, yb, yt, w, star_y):
    grille_rect(B, x, yb, yt, w, 9)
    box(B, "Chrome", (x + 0.02, yt + 0.05, 0), (0.08, 0.06, 2 * w + 0.08))
    cyl(B, "Chrome", (x + 0.01, star_y, 0), 0.05, 0.012, "x", 16)
    for a in range(3):
        ang = math.pi / 2 + a * 2 * math.pi / 3
        box(B, "Chrome", (x + 0.02, star_y + 0.024 * math.sin(ang), 0.024 * math.cos(ang)), (0.012, 0.05, 0.008), rz=0.0)


def doors_from_panes(B, panes, y0, y1, c0, s_list=(1, -1), doors=None):
    """portières déduites des vitres : chaque vitre qui n'est pas une custode arrière porte sa portière."""
    if doors is None:
        doors = [(p[1] + 0.06, p[0] - 0.06) for p in panes if p[0] > c0 + 0.35 or len(panes) == 1]
    for s in s_list:
        for xf, xb in doors:
            B.door(B.part, xf, xb, y0, y1, s, round_top=0.04)


def side_panes(B, panes, y0, y1, slope_front=0.0, slope_back=0.0, frame="Chrome"):
    for s in (1, -1):
        for i, (x0, x1) in enumerate(panes):
            sf = slope_front if i == len(panes) - 1 else 0.0
            sb = slope_back if i == 0 else 0.0
            B.side_window(B.part, x1, x0, y0, y1, s, slope_f=sf, slope_b=sb, frame=frame)


def mk(keys, part, **kw):
    B = Body(keys, **kw)
    B.part = part
    B.build(part)
    return B


# ================================================================== années 30 : ailes séparées, marchepieds, capot étroit

def thirties(name, xf=1.3, xr=-1.35, tr=0.66, r=0.36, hood=(0.6, 1.9), hood_w=0.4, body_w=0.66, belt=1.15, roof=1.86,
             cab=(-1.75, 0.55), tail=-2.05, panes=None, grille="rect", grille_h=0.55, spokes="rayons", ww=False, fl=0.35, fw=0.36,
             trunk=None, side_spares=False, spare_rear=True, roof_mat="Carrosserie", fmat="Carrosserie", louvers=5, open_top=False,
             pipes=0, boat_tail=False, doors=None, slope_back=0.0):
    P = Part("Carrosserie")
    h0, h1 = hood
    c0, c1 = cab
    bw, hw = body_w, hood_w
    htop = belt - 0.04                 # dessus du capot
    hfront = belt - 0.12
    keys = []
    # arrière : malle « bustle », dos plongeant ou poupe de bateau
    if boat_tail:
        keys += [(tail - 0.55, 0.78, belt - 0.12, belt - 0.06, 0.04, 0.06, 0.0, 2.5, 2.5),
                 (tail - 0.25, 0.62, belt - 0.12, belt + 0.0, 0.3 * bw, 0.45 * bw, 0.0, 2.6, 3.0),
                 (tail + 0.15, 0.5, belt - 0.1, belt + 0.04, 0.85 * bw, 0.95 * bw, 0.05, 3.0, 5.0)]
    else:
        ty = trunk[1] if trunk else belt + 0.02
        keys += [(tail, 0.6, ty - 0.3, ty - 0.1, 0.7 * bw, 0.82 * bw, 0.05, 3.0, 4.0),
                 (tail + 0.12, 0.5, ty - 0.25, ty, 0.88 * bw, 0.97 * bw, 0.05, 3.6, 5.0)]
    if open_top:
        keys += [(tail + 0.5, 0.44, belt - 0.08, belt + 0.03, 0.92 * bw, bw, 0.05, 3.5, 6.0),
                 (c1 - 0.1, 0.44, belt - 0.08, belt + 0.03, 0.92 * bw, bw, 0.05, 3.5, 6.0)]
    else:
        if trunk and slope_back >= 0.1:
            ty = trunk[1]
            keys += [(c0 - 0.4, 0.45, belt - 0.12, ty + 0.25 * (roof - ty), 0.92 * bw, bw, 0.06, 3.8, 6.0),
                     (c0 - 0.08, 0.45, belt - 0.1, ty + 0.72 * (roof - ty), 0.92 * bw, bw, 0.08, 4.2, 6.0)]
        elif trunk:
            keys += [(c0 - 0.12, 0.45, belt - 0.12, trunk[1] + 0.08, 0.92 * bw, bw, 0.06, 3.8, 6.0)]
        keys += [(c0 + 0.12 + slope_back, 0.45, belt - 0.06, roof - 0.02, 0.92 * bw, bw, 0.1, 5.0, 6.0),
                 (c0 + 0.3 + slope_back, 0.45, belt - 0.06, roof, 0.92 * bw, bw, 0.1, 5.5, 6.0),
                 (c1 - 0.1, 0.45, belt - 0.06, roof, 0.92 * bw, bw, 0.1, 5.5, 6.0),
                 (c1 - 0.02, 0.45, belt - 0.06, roof - 0.04, 0.92 * bw, bw, 0.1, 5.0, 6.0)]
    # auvent puis capot étroit à flancs droits
    keys += [(c1 + 0.08, 0.5, htop - 0.2, htop + 0.02, 0.85 * bw, 0.92 * bw, 0.06, 3.2, 6.0),
             (max(h0, c1 + 0.12) + 0.2, 0.56, htop - 0.2, htop, hw, hw + 0.04, 0.0, 2.6, 8.0),
             (h1 - 0.06, 0.58, hfront - 0.22, hfront, hw * 0.96, hw + 0.01, 0.0, 2.6, 8.0),
             (h1, 0.6, hfront - 0.22, hfront - 0.03, hw * 0.85, hw * 0.88, 0.0, 2.4, 6.0)]
    B = mk(keys, P)
    if not open_top and roof_mat != "Carrosserie":
        def mf(x, u, B=B):
            return roof_mat if (c0 - 0.2 < x < c1 + 0.02 and B.P(x, u)[1] > roof - 0.09) else None
        P.tris = {}
        B.matfn = mf
        B.build(P)
    # vitrage
    if not open_top:
        wy0, wy1 = belt + 0.1, roof - 0.13
        if panes:
            side_panes(B, panes, wy0, wy1, slope_back=slope_back)
        xa = B.x_where_top(belt + 0.06, c1 - 0.05, c1 + 0.3)
        xb = B.x_where_top(roof - 0.05, c1 - 0.25, c1 + 0.05)
        B.top_window(P, xa, xb, bw * 0.8, bw * 0.78, round_=0.2)
        B.center_line(P, "Chrome", xa, xb, 6, 0.012)
        ra = B.x_where_top(belt + 0.32, tail - 0.1, c0 + 0.35 + slope_back)
        rb = B.x_where_top(roof - 0.12, tail - 0.1, c0 + 0.35 + slope_back)
        B.top_window(P, ra, rb, bw * 0.32, bw * 0.4, round_=1.0, nx=8)
        doors_from_panes(B, panes or [(c0 + 0.3, c1 - 0.2)], 0.52, roof - 0.08, c0, doors=doors)
        B.side_line(P, [(tail + 0.15, belt - 0.03), (c1 + 0.05, belt - 0.03)], 1, "Chrome", w=0.009)
        B.side_line(P, [(tail + 0.15, belt - 0.03), (c1 + 0.05, belt - 0.03)], -1, "Chrome", w=0.009)
    else:
        windshield(P, c1, belt + 0.05, belt + 0.45, bw * 0.8, rz=0.15)
        B.top_window(P, c1 - 0.05, c0 + 0.3, bw * 0.8, bw * 0.75, frame="Chrome", fill="Cuir", round_=1.0)
        box(P, "Cuir", ((c0 + c1) / 2 + 0.2, belt + 0.12, 0), (0.5, 0.18, bw * 1.5))
        box(P, "Cuir", (c0 + 0.5, belt + 0.25, 0), (0.15, 0.36, bw * 1.5))
        cyl(P, "Noir", (c1 - 0.25, belt + 0.2, bw * 0.45), 0.16, 0.025, "x", 16)
        for s in (1, -1):
            B.door(P, c1 - 0.05, c1 - 0.85, 0.52, belt + 0.02, s, round_top=0.05)
    # capot : charnière centrale chromée, joints, ouïes
    B.center_line(P, "Chrome", c1 + 0.15, h1 - 0.02, 20, 0.01)
    for s in (1, -1):
        B.side_line(P, [(c1 + 0.12, 0.6), (c1 + 0.12, htop - 0.02)], s)
        B.side_line(P, [(c1 + 0.14, htop - 0.07), (h1 - 0.04, hfront - 0.07)], s)
        for i in range(louvers):
            x = h0 + 0.3 + i * 0.12
            if x < h1 - 0.1:
                B.side_line(P, [(x, htop - 0.32), (x, htop - 0.14)], s, w=0.016)
    # ailes, marchepieds
    R = r + 0.06
    zi, zo = tr - fw / 2 - 0.02, tr + fw / 2
    for s in (1, -1):
        fender(P, xf, r, s, [(xf + R + fl + 0.15, 0.62, zo - 0.06), (xf + R * 0.8, r + R + 0.02, zo), (xf, r + R + 0.09, zo + 0.01),
                             (xf - R, r + R - 0.02, zo), (xf - R - 0.3, 0.5, zo - 0.03)], zi, depth=0.2, mat=fmat)
        fender(P, xr, r, s, [(xr + R + 0.3, 0.5, zo - 0.03), (xr + R * 0.7, r + R, zo), (xr, r + R + 0.08, zo + 0.01),
                             (xr - R * 0.9, r + R - 0.02, zo), (xr - R - 0.38, 0.6, zo - 0.05)], zi, depth=0.2, mat=fmat)
    running_board(P, xf - R - 0.25, xr + R + 0.25, 0.47, bw * 0.92, zo - 0.03, edge=fmat)
    # calandre, phares, pare-chocs
    gx = h1 + 0.02
    gy0 = 0.6; gy1 = gy0 + grille_h
    if grille == "rect":
        grille_rect(P, gx, gy0, gy1, hw * 0.72, 9)
    elif grille == "pointe":
        grille_rect(P, gx, gy0, gy1, hw * 0.6, 9, rz=-0.12)
    elif grille == "coeur":
        grille_horseshoe(P, gx, gy0, gy1 + 0.04, hw * 0.65, 9)
    elif grille == "temple":
        box(P, "Chrome", (gx + 0.03, (gy0 + gy1) / 2, 0), (0.08, gy1 - gy0 + 0.08, hw * 1.5))
        box(P, "Noir", (gx + 0.06, (gy0 + gy1) / 2, 0), (0.04, gy1 - gy0 - 0.04, hw * 1.3))
        for i in range(10):
            box(P, "Chrome", (gx + 0.085, (gy0 + gy1) / 2, -hw * 0.6 + i * hw * 1.2 / 9), (0.01, gy1 - gy0 - 0.06, 0.012))
        box(P, "Chrome", (gx + 0.03, gy1 + 0.06, 0), (0.1, 0.05, hw * 1.55))
    elif grille == "vee":
        for z in (1, -1):
            box(P, "Chrome", (gx + 0.06, (gy0 + gy1) / 2, z * hw * 0.33), (0.04, gy1 - gy0, hw * 0.7), ry=z * 0.5)
            box(P, "Noir", (gx + 0.075, (gy0 + gy1) / 2, z * hw * 0.32), (0.03, gy1 - gy0 - 0.06, hw * 0.6), ry=z * 0.5)
    cyl(P, "Chrome", (gx, gy1 + 0.05, 0), 0.035, 0.08, "y", 12)
    for z in (hw + 0.14, -hw - 0.14):
        headlight(P, gx - 0.08, gy1 - 0.02, z, 0.13)
    box(P, "Chrome", (gx - 0.08, gy1 - 0.12, 0), (0.035, 0.035, 2 * hw + 0.3))
    S.bumper(P, gx + 0.3, 0.5, tr + 0.12, h=0.09, d=0.07, wrap=0.04, sign=1, ends=0.3)
    S.bumper(P, (tail - (0.55 if boat_tail else 0)) - 0.2, 0.5, tr + 0.08, h=0.09, d=0.07, wrap=0.04, sign=-1)
    for z in (zo - 0.06, -zo + 0.06):
        taillamp(P, xr - R - 0.3, 0.68, z, 0.045)
    if spare_rear and not trunk and not boat_tail:
        spare(P, tail - 0.18, 0.86, 0, 0.32)
    if side_spares:
        for z in (tr, -tr):
            zz = z * 1.08
            cyl(P, "Caoutchouc", (xf - R - 0.1, 0.8, zz), 0.33, 0.17, "z", 24)
            cyl(P, fmat, (xf - R - 0.1, 0.8, zz + (0.07 if z > 0 else -0.07)), 0.25, 0.05, "z", 20)
            cyl(P, "Chrome", (xf - R - 0.1, 0.8, zz + (0.1 if z > 0 else -0.1)), 0.08, 0.03, "z", 12)
    for i in range(pipes):
        for s in (1, -1):
            x = h0 + 0.45 + i * 0.12
            p = B.surface_pt(x, htop - 0.3, s, 0.03)
            cyl(P, "Chrome", (p[0], htop - 0.35, p[2]), 0.028, 0.45, "y", 10)
    if trunk and not boat_tail:
        B.top_window(P, tail + 0.06, c0 - 0.2, bw * 0.75, bw * 0.75, frame="Noir", fill=None, round_=0.5, fw=0.01)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style=spokes, whitewall=ww)


def sedan():
    return thirties("sedan", panes=[(-1.5, -0.85), (-0.72, -0.08), (0.02, 0.4)])


def police():
    parts = thirties("police", panes=[(-1.5, -0.85), (-0.72, -0.08), (0.02, 0.4)], spokes="disque")
    for sd in (1, -1):                      # portières blanches
        LAST.band(parts[0], "Blanc", -0.75, 0.42, 0.62, 1.08, sd, nx=10)
    return parts


def cadillac():
    return thirties("cadillac", xf=1.75, xr=-1.45, hood=(0.35, 2.45), hood_w=0.42, body_w=0.7, cab=(-1.8, 0.3), tail=-2.3, r=0.4, tr=0.7,
                    panes=[(-1.55, -0.95), (-0.82, -0.2), (-0.08, 0.18)], grille="temple", grille_h=0.62, side_spares=True, trunk=(-2.0, 1.15),
                    spare_rear=False, louvers=7, ww=True, doors=[(0.24, -0.15), (-0.13, -0.88)])


def ford_v8():
    return thirties("ford_v8", xf=1.2, xr=-1.25, hood=(0.4, 1.75), hood_w=0.37, body_w=0.64, cab=(-0.85, 0.35), tail=-1.95, roof=1.75, belt=1.1,
                    panes=[(-0.62, 0.22)], grille="coeur", grille_h=0.5, spokes="rayons", louvers=6, trunk=(-1.8, 1.0), spare_rear=False, slope_back=0.1)


def packard():
    parts = thirties("packard", xf=1.75, xr=-1.5, hood=(0.45, 2.4), hood_w=0.42, body_w=0.74, cab=(-2.0, 0.4), tail=-2.4, r=0.42, tr=0.72, roof=2.0,
                     panes=[(-1.8, -1.45), (-1.1, -0.75), (-0.4, -0.05)], grille="temple", grille_h=0.6, spokes="disque", louvers=7, trunk=(-2.15, 1.2),
                     spare_rear=False, doors=[(0.3, -0.62), (-0.66, -1.6)])
    B = parts[0]
    for x in (-1.25, -0.55, 0.15):            # plaques de blindage rivetées entre les meurtrières
        for z in (0.74, -0.74):
            box(B, "Carrosserie2", (x, 1.55, z * 1.0), (0.28, 0.6, 0.02))
            for yy in (1.3, 1.8):
                box(B, "Chrome", (x, yy, z * 1.02), (0.03, 0.03, 0.02))
    return parts


def duesenberg():
    return thirties("duesenberg", xf=1.95, xr=-1.35, hood=(0.15, 2.65), hood_w=0.4, body_w=0.68, cab=(-1.2, 0.1), tail=-2.05, r=0.42, tr=0.7, belt=1.1,
                    grille="temple", grille_h=0.62, side_spares=True, open_top=True, pipes=4, fmat="Carrosserie2", louvers=0, spare_rear=False,
                    trunk=(-1.95, 1.05), ww=True, fl=0.5)


def rolls():
    return thirties("rolls_phantom", xf=1.85, xr=-1.55, hood=(0.4, 2.55), hood_w=0.4, body_w=0.72, cab=(-1.95, 0.35), tail=-2.3, r=0.44, tr=0.72, roof=2.02, belt=1.2,
                    panes=[(-1.75, -1.15), (-1.0, -0.35), (-0.22, 0.2)], grille="temple", grille_h=0.7, roof_mat="Carrosserie2", side_spares=True,
                    trunk=(-2.15, 1.25), spare_rear=False, louvers=0, doors=[(0.26, -0.28), (-0.3, -1.05)])


def hispano():
    return thirties("hispano_j12", xf=2.0, xr=-1.4, hood=(0.2, 2.75), hood_w=0.4, body_w=0.66, cab=(-1.1, 0.15), tail=-1.75, r=0.42, tr=0.7, belt=1.08,
                    grille="temple", grille_h=0.6, open_top=True, boat_tail=True, louvers=0, spare_rear=False, fl=0.55)


def mercedes():
    return thirties("mercedes40", xf=1.7, xr=-1.4, hood=(0.25, 2.5), hood_w=0.38, body_w=0.68, cab=(-1.0, 0.25), tail=-2.2, r=0.4, tr=0.7, belt=1.05, roof=1.6,
                    panes=[(-0.75, 0.1)], grille="vee", grille_h=0.55, side_spares=True, roof_mat="Carrosserie2", fl=0.55, fw=0.42, louvers=0,
                    trunk=(-2.05, 1.0), spare_rear=False, pipes=3, ww=True, slope_back=0.12)


def delahaye135():
    return thirties("delahaye135", hood=(0.4, 2.0), hood_w=0.36, body_w=0.62, belt=1.05, roof=1.62, cab=(-1.4, 0.3), tail=-2.15,
                    panes=[(-1.2, -0.3)], grille="pointe", spokes="rayons", ww=True, trunk=(-1.75, 0.95), louvers=7, spare_rear=False, fl=0.5, fw=0.4,
                    slope_back=0.15, doors=[(0.25, -0.45)])


def talbot150():
    return thirties("talbot150", hood=(0.35, 1.95), hood_w=0.35, body_w=0.6, belt=1.0, roof=1.55, cab=(-1.3, 0.25), tail=-2.0,
                    panes=[(-1.05, -0.2)], grille="coeur", spokes="disque", trunk=(-1.7, 0.9), louvers=0, spare_rear=False, fl=0.6, fw=0.42,
                    slope_back=0.2, doors=[(0.2, -0.45)])


# ================================================================== années 40 : caisse arrondie, ailes en obus, capot « crocodile »

def forties(name, xf=1.35, xr=-1.35, tr=0.68, r=0.37, front=2.2, tail=-2.3, belt=1.0, roof=1.6, cab=(-1.2, 0.4), body_w=0.78, hood_w=0.62,
            grille="ford41", panes=None, trunk_y=0.95, fender_thick=0.32, spare_back=False, two_tone=False, fastback=0.0, doors=None):
    P = Part("Carrosserie")
    c0, c1 = cab
    bw, hw = body_w, hood_w
    sb = belt - 0.17                       # ligne la plus large de la caisse
    keys = [(tail, 0.5, trunk_y - 0.3, trunk_y - 0.16, 0.42 * bw, 0.6 * bw, 0.05, 2.4, 2.6),
            (tail + 0.3, 0.43, trunk_y - 0.28, trunk_y - 0.01, 0.72 * bw, 0.86 * bw, 0.05, 2.7, 3.0),
            (tail + 0.7, 0.4, sb, trunk_y + 0.03, 0.85 * bw, 0.95 * bw, 0.05, 2.8, 3.0)]
    if fastback > 0:
        keys += [(c0 - 0.35, 0.39, sb, trunk_y + 0.3 * (roof - trunk_y), 0.86 * bw, bw, 0.1, 2.6, 3.0)]
    else:
        keys += [(c0 - 0.2, 0.39, sb, belt + 0.07, 0.86 * bw, bw, 0.08, 3.0, 3.0)]
    keys += [(c0 + 0.18, 0.38, sb, roof - 0.02, 0.86 * bw, bw, 0.22, 2.8, 3.0),
             (c0 + 0.4, 0.38, sb, roof, 0.86 * bw, bw, 0.22, 3.0, 3.0),
             (c1 - 0.32, 0.38, sb, roof, 0.86 * bw, bw, 0.22, 3.0, 3.0),
             (c1 - 0.02, 0.38, sb, belt + 0.06, 0.86 * bw, bw, 0.12, 3.0, 3.0),
             (c1 + 0.2, 0.42, belt - 0.22, belt + 0.01, 0.8 * hw, hw * 1.12, 0.06, 2.5, 3.0),
             (front - 0.45, 0.46, belt - 0.27, belt - 0.07, 0.85 * hw, hw * 1.04, 0.05, 2.4, 3.0),
             (front, 0.52, belt - 0.38, belt - 0.22, 0.45 * hw, hw * 0.72, 0.05, 2.2, 2.5)]
    B = mk(keys, P)
    if two_tone:
        def mf(x, u, B=B):
            return "Carrosserie2" if (c0 - 0.3 < x < c1 + 0.02 and B.P(x, u)[1] > belt + 0.05) else None
        P.tris = {}; B.matfn = mf; B.build(P)
    wy0, wy1 = belt + 0.06, roof - 0.12
    if panes:
        side_panes(B, panes, wy0, wy1, slope_back=0.12 + fastback * 0.2, slope_front=0.05)
    xa = B.x_where_top(belt + 0.08, c1 - 0.3, c1 + 0.1)
    xb = B.x_where_top(roof - 0.04, c1 - 0.6, c1 - 0.05)
    B.top_window(P, xa, xb, bw * 0.6, bw * 0.55, round_=0.6)
    B.center_line(P, "Chrome", xa, xb, 8, 0.012)
    ra = B.x_where_top(belt + 0.2, tail + 0.3, c0 + 0.4)
    rb = B.x_where_top(roof - 0.08, tail + 0.3, c0 + 0.4)
    B.top_window(P, ra, rb, bw * 0.38, bw * 0.42, round_=1.0, nx=8)
    doors_from_panes(B, panes or [(c0 + 0.3, c1 - 0.2)], 0.48, roof - 0.08, c0, doors=doors)
    # capot « crocodile » et malle
    B.top_outline(P, [(c1 + 0.08, 0.0), (c1 + 0.08, hw * 0.75), (c1 + 0.3, hw * 0.82), (front - 0.6, hw * 0.72), (front - 0.25, hw * 0.45), (front - 0.08, 0.0)])
    B.center_line(P, "Chrome", c1 + 0.25, front - 0.05, 20, 0.009)
    B.top_outline(P, [(tail + 0.12, 0.0), (tail + 0.15, bw * 0.5), (tail + 0.45, bw * 0.62), (c0 - 0.25, bw * 0.6), (c0 - 0.15, 0.0)])
    # ailes en obus
    R = r + 0.05
    th = fender_thick
    for s in (1, -1):
        fender(P, xf, r, s, [(front - 0.02, 0.6, tr + 0.02), (xf + 0.55, 0.86, tr + 0.14), (xf, r + R + th * 0.45, tr + 0.2),
                             (xf - 0.5, 0.86, tr + 0.18), (xf - 0.95, 0.5, tr + 0.1)], tr - 0.22, depth=th + 0.12, mat="Carrosserie")
        fender(P, xr, r, s, [(xr + 0.6, 0.5, tr + 0.08), (xr + 0.32, 0.8, tr + 0.15), (xr, r + R + th * 0.4, tr + 0.17),
                             (xr - 0.45, 0.8, tr + 0.15), (xr - 0.85, 0.52, tr + 0.06)], tr - 0.2, depth=th + 0.1, mat="Carrosserie")
        lamp(P, xf + 0.52, 0.84, s * (tr + 0.1), 0.1, 0.06)
        taillamp(P, xr - 0.55, 0.78, s * (tr + 0.06), 0.045)
        B.side_line(P, [(c1 + 0.25, belt - 0.1), (front - 0.3, belt - 0.2)], s, "Chrome", w=0.008)
    if grille == "ford41":
        grille_rect(P, front + 0.01, 0.55, 0.92, 0.16, 7)
        for z in (0.4, -0.4):
            box(P, "Chrome", (front - 0.12, 0.62, z), (0.04, 0.14, 0.26))
            for i in range(4):
                box(P, "Noir", (front - 0.1, 0.57 + i * 0.035, z), (0.04, 0.012, 0.24))
    elif grille == "lincoln":
        grille_rect(P, front + 0.01, 0.52, 0.78, 0.45, 8, horiz=True)
    elif grille == "mercury":
        grille_rect(P, front + 0.02, 0.5, 0.82, 0.38, 6)
    S.bumper(P, front + 0.1, 0.46, tr + 0.2, h=0.11, d=0.08, wrap=0.14, sign=1, ends=0.38)
    S.bumper(P, tail - 0.1, 0.46, tr + 0.18, h=0.11, d=0.08, wrap=0.14, sign=-1, ends=0.36)
    if spare_back:
        cyl(P, "Carrosserie", (tail - 0.08, 0.74, 0), 0.34, 0.2, "x", 24)
        cyl(P, "Chrome", (tail - 0.19, 0.74, 0), 0.16, 0.02, "x", 16)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", whitewall=True)


def continental41():
    return forties("continental41", xf=1.6, xr=-1.3, front=2.6, tail=-2.15, cab=(-0.95, 0.12), roof=1.43, belt=0.95, panes=[(-0.7, -0.05)],
                   grille="lincoln", spare_back=True, hood_w=0.58, body_w=0.76)


def towncountry46():
    parts = forties("towncountry46", xf=1.45, xr=-1.4, front=2.35, tail=-2.3, cab=(-1.0, 0.35), roof=1.5, belt=0.98, panes=[(-0.8, -0.3), (-0.2, 0.15)],
                    grille="mercury", fender_thick=0.34, body_w=0.8, doors=[(0.2, -0.25), (-0.27, -0.85)])
    B = LAST
    # flancs en frêne verni encadré de bois clair (portières et custodes)
    for sd in (1, -1):
        for x0, x1 in ((-1.95, -0.88), (-0.84, -0.28), (-0.24, 0.32)):
            B.band(parts[0], "Bois", x0, x1, 0.56, 0.95, sd, nx=6, ny=3, off=0.01)
            B.side_line(parts[0], [(x0, 0.56), (x1, 0.56), (x1, 0.95), (x0, 0.95)], sd, "Blanc", w=0.022, closed=True)
    return parts


# ================================================================== années 50-60 : caisse ponton, épaulement, pavillon en retrait

def fifties(name, xf=1.45, xr=-1.5, tr=0.72, r=0.36, front=2.45, tail=-2.55, belt=0.95, roof=1.45, cab=(-1.0, 0.45), w=0.9,
            fins=0.0, wrap=True, grille="caisson", two_tone_side=False, panes=None, roof_mat="Carrosserie2", quad=False, tails=2, hump=False,
            scoop=False, porthole=False, dagmar=False, fastback=False, doors=None, gw=0.8):
    P = Part("Carrosserie")
    c0, c1 = cab
    g = w * gw                               # demi-largeur du pavillon
    dk = belt + 0.08                         # dessus du capot et de la malle
    sb = belt - 0.03
    keys = [(tail, 0.42, sb - 0.04, dk - 0.06, 0.85 * w, 0.93 * w, 0.0, 6.0, 5.0, g),
            (tail + 0.35, 0.33, sb, dk - 0.01, 0.92 * w, w, 0.0, 6.0, 6.0, g)]
    if fastback:
        keys += [(tail + 0.9, 0.33, sb, dk + 0.05, 0.92 * w, w, 0.1, 3.5, 6.0, g * 0.95),
                 (c0, 0.33, sb, dk + 0.55 * (roof - dk), 0.92 * w, w, 0.18, 3.0, 6.0, g),
                 (c0 + 0.45, 0.33, sb, roof, 0.92 * w, w, 0.2, 3.0, 6.0, g)]
    else:
        keys += [(c0 - 0.42, 0.33, sb, dk + 0.01, 0.92 * w, w, 0.0, 6.0, 6.0, g),
                 (c0 - 0.08, 0.33, sb, roof - 0.06, 0.92 * w, w, 0.15, 3.5, 6.0, g),
                 (c0 + 0.12, 0.33, sb, roof, 0.92 * w, w, 0.16, 3.6, 6.0, g)]
    keys += [(c1 - 0.28, 0.33, sb, roof, 0.92 * w, w, 0.16, 3.6, 6.0, g),
             (c1 + 0.1, 0.33, sb, dk + 0.04, 0.92 * w, w, 0.05, 5.0, 6.0, g),
             (c1 + 0.35, 0.33, sb, dk + 0.01, 0.92 * w, w, 0.0, 6.0, 6.0, g),
             (front - 0.35, 0.33, sb - 0.01, dk - 0.02, 0.92 * w, w, 0.0, 6.0, 6.0, g),
             (front, 0.4, sb - 0.06, dk - 0.1, 0.85 * w, 0.93 * w, 0.0, 5.0, 5.0, g * 0.9)]
    B = mk(keys, P, arches=[(xf, r), (xr, r)], arch_gap=0.08)
    if roof_mat != "Carrosserie":
        def mf(x, u, B=B):
            return roof_mat if (c0 - 0.1 < x < c1 + 0.02 and B.P(x, u)[1] > roof - 0.06) else None
        P.tris = {}; B.matfn = mf; B.build(P)
    wy0, wy1 = belt + 0.11, roof - 0.07
    if panes:
        side_panes(B, panes, wy0, wy1, slope_back=0.3 if fastback else 0.12, slope_front=0.05)
    xa = B.x_where_top(dk + 0.04, c1 - 0.3, c1 + 0.3)
    xb = B.x_where_top(roof - 0.03, c1 - 0.5, c1 + 0.1)
    B.top_window(P, xa, xb, g * (0.98 if wrap else 0.82), g * 0.8, round_=0.3)
    ra = B.x_where_top(dk + 0.05, tail + 0.4, c0 + 0.4)
    rb = B.x_where_top(roof - 0.05, tail + 0.4, c0 + 0.5)
    B.top_window(P, ra, rb, g * (0.92 if not fastback else 0.6), g * 0.75, round_=0.5, nx=8)
    doors_from_panes(B, panes or [(c0 + 0.3, c1 - 0.2)], 0.42, roof - 0.04, c0, doors=doors)
    B.top_outline(P, [(c1 + 0.12, 0.0), (c1 + 0.12, w * 0.82), (front - 0.15, w * 0.82), (front - 0.12, 0.0)])
    B.top_outline(P, [(tail + 0.12, 0.0), (tail + 0.12, w * 0.8), (c0 - 0.3, w * 0.8), (c0 - 0.28, 0.0)])
    for s in (1, -1):
        B.side_line(P, [(tail + 0.6, belt - 0.2), (front - 0.6, belt - 0.2)], s, "Chrome", w=0.012)
        if two_tone_side:
            B.band(P, "Carrosserie2", tail + 0.4, c0 + 0.6, belt - 0.19, belt - 0.05, s)
            B.side_line(P, [(tail + 0.4, belt - 0.05), (c0 + 0.6, belt - 0.05), (c1 + 0.5, belt - 0.15)], s, "Chrome", w=0.01)
        if porthole:
            p = B.surface_pt(c0 + 0.25, belt + 0.25, s, 0.01)
            cyl(P, "Verre", tuple(p), 0.09, 0.01, "z", 16)
            cyl(P, "Chrome", tuple(p), 0.11, 0.008, "z", 16)
    S.bumper(P, front + 0.08, 0.42, w + 0.04, h=0.14, d=0.12, wrap=0.28, sign=1)
    S.bumper(P, tail - 0.08, 0.42, w + 0.04, h=0.14, d=0.12, wrap=0.28, sign=-1)
    if dagmar:
        for z in (0.45, -0.45):
            cyl(P, "Chrome", (front + 0.2, 0.55, z), 0.1, 0.18, "x", 16, 0.04)
    gy0, gy1 = 0.5, belt - 0.12
    if grille == "caisson":
        grille_rect(P, front + 0.01, gy0, gy1, w * 0.6, 7, horiz=True)
        for i in range(5):
            box(P, "Chrome", (front + 0.045, (gy0 + gy1) / 2, -w * 0.5 + i * w * 0.25), (0.012, gy1 - gy0, 0.012))
    elif grille == "ovale":
        ell(P, "Chrome", (front + 0.01, (gy0 + gy1) / 2, 0), (0.05, (gy1 - gy0) / 2 + 0.03, w * 0.45), 16, 8)
        ell(P, "Noir", (front + 0.03, (gy0 + gy1) / 2, 0), (0.04, (gy1 - gy0) / 2, w * 0.4), 16, 8)
    elif grille == "triangle":
        grille_rect(P, front + 0.01, gy0, gy1, w * 0.55, 5, horiz=True)
        box(P, "Chrome", (front + 0.05, gy1 - 0.05, 0), (0.04, 0.06, w * 0.6))
    elif grille == "large":
        grille_rect(P, front + 0.01, gy0, gy1 - 0.02, w * 0.8, 9)
    lights = [0.52, 0.74] if quad else [0.66]
    for zz in lights:
        for z in (w * zz, -w * zz):
            lamp(P, front - 0.03, belt - 0.1, z, 0.085 if quad else 0.1, 0.07)
    if fins > 0:
        for z in (w * 0.86, -w * 0.86):
            body(P, [(tail - 0.02, dk - 0.06, dk + fins, 0.05, 0.02, 0.05), (tail + 0.9, dk - 0.06, dk, 0.05, 0.02, 0.05)], "Carrosserie", n=10, e=2.6, zc=z)
    for k in range(tails):
        for z in (w * (0.75 - 0.22 * k), -w * (0.75 - 0.22 * k)):
            taillamp(P, tail - 0.03, belt - 0.12 + (fins * 0.5 if fins and k == 0 else 0), z, 0.06)
    if hump:
        cyl(P, "Carrosserie", (tail + 0.45, dk + 0.02, 0), 0.33, 0.06, "y", 24)
        cyl(P, "Chrome", (tail + 0.45, dk + 0.05, 0), 0.12, 0.02, "y", 16)
    if scoop:
        ell(P, "Carrosserie", (front - 0.9, dk + 0.0, 0), (0.4, 0.06, 0.2), 16, 6)
        box(P, "Noir", (front - 0.55, dk + 0.02, 0), (0.02, 0.04, 0.25))
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", whitewall=True)


def mercedes300sl():
    return gt("mercedes300sl", 2.2, -2.3, 1.2, -1.2, 0.68, 0.34, 0.78, 1.3, (-0.55, 0.3), 0.88, grille="mercedes", panes=[(-0.45, 0.15)], gull=True, louvers=0)

def ferrari250():
    return gt("ferrari250", 2.2, -2.1, 1.25, -1.15, 0.66, 0.34, 0.8, 1.26, (-0.65, 0.25), 0.84, grille="ovale", panes=[(-0.45, 0.05)], scoop=True, wire=True, louvers=3)

def rollscloud():
    parts = forties("rollscloud", xf=1.55, xr=-1.5, front=2.6, tail=-2.6, cab=(-1.05, 0.4), roof=1.6, belt=1.0, body_w=0.86, hood_w=0.55,
                    panes=[(-0.85, -0.3), (-0.2, 0.25)], grille="aucune", fender_thick=0.34, doors=[(0.31, -0.25), (-0.27, -0.9)], two_tone=True)
    B = parts[0]
    box(B, "Chrome", (2.62, 0.8, 0), (0.1, 0.56, 0.42))
    box(B, "Noir", (2.66, 0.78, 0), (0.04, 0.48, 0.34))
    for i in range(9):
        box(B, "Chrome", (2.68, 0.78, -0.15 + i * 0.038), (0.012, 0.46, 0.012))
    box(B, "Chrome", (2.64, 1.1, 0), (0.14, 0.05, 0.46))
    cyl(B, "Chrome", (2.6, 1.16, 0), 0.03, 0.1, "y", 8)
    return parts

def tucker48():
    parts = fifties("tucker48", front=2.6, tail=-2.65, xf=1.55, xr=-1.5, cab=(-1.15, 0.3), roof=1.42, belt=0.9, w=0.93, grille="large",
                    fastback=True, panes=[(-0.85, -0.3), (-0.2, 0.15)], roof_mat="Carrosserie", wrap=False, doors=[(0.21, -0.25), (-0.27, -0.9)])
    B = parts[0]
    lamp(B, 2.6, 0.8, 0, 0.11, 0.08)
    for z in (0.62, -0.62):
        box(B, "Noir", (-2.0, 1.0, z * 0.9), (0.5, 0.03, 0.012))
    return parts


def bmw503():
    parts = fifties("bmw503", front=2.35, tail=-2.4, xf=1.38, xr=-1.38, tr=0.7, cab=(-0.75, 0.35), roof=1.36, belt=0.86, w=0.87, grille="aucune",
                    panes=[(-0.5, 0.15)], roof_mat="Carrosserie", wrap=False)
    kidney_wide(parts[0], 2.37, 0.66, half_gap=0.05, w=0.2, h=0.09)
    return parts


# ================================================================== GT européennes 1948-1960 : goutte d'eau, ailes galbées intégrées

def gt(name, front, tail, xf, xr, tr, r, belt, roof, cab, w, grille="ovale", panes=None, scoop=False, gull=False, split_ws=False, wire=False, louvers=0):
    P = Part("Carrosserie")
    c0, c1 = cab
    keys = [(tail, 0.45, belt - 0.14, belt - 0.06, 0.58 * w, 0.68 * w, 0.0, 2.4, 2.8),
            (tail + 0.35, 0.34, belt - 0.07, belt + 0.03, 0.78 * w, 0.86 * w, 0.0, 2.5, 3.0),
            (c0 - 0.45, 0.32, belt - 0.04, belt + 0.1, 0.82 * w, 0.9 * w, 0.04, 2.5, 3.0),
            (c0, 0.32, belt - 0.03, belt + 0.6 * (roof - belt), 0.82 * w, 0.9 * w, 0.15, 2.3, 3.0),
            (c0 + 0.35, 0.32, belt - 0.02, roof, 0.82 * w, 0.9 * w, 0.22, 2.3, 3.0),
            (c1 - 0.3, 0.32, belt - 0.02, roof, 0.82 * w, 0.9 * w, 0.22, 2.3, 3.0),
            (c1, 0.32, belt - 0.03, belt + 0.12, 0.82 * w, 0.9 * w, 0.06, 2.6, 3.0),
            (c1 + 0.3, 0.33, belt - 0.05, belt + 0.06, 0.8 * w, 0.88 * w, 0.0, 2.6, 3.0),
            (front - 0.4, 0.36, belt - 0.1, belt - 0.03, 0.7 * w, 0.78 * w, 0.0, 2.4, 3.0),
            (front, 0.45, belt - 0.22, belt - 0.14, 0.38 * w, 0.48 * w, 0.0, 2.2, 2.6)]
    B = mk(keys, P, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    for sd in (1, -1):
        fender(P, xf, r, sd, [(front - 0.06, belt - 0.2, 0.68 * w), (xf + 0.45, belt - 0.02, 0.92 * w), (xf, belt + 0.04, w),
                              (xf - 0.45, belt - 0.04, 0.97 * w), (xf - 0.95, belt - 0.28, 0.86 * w)], 0.55 * w, depth=0.45)
        fender(P, xr, r, sd, [(xr + 0.95, belt - 0.28, 0.86 * w), (xr + 0.45, belt - 0.03, 0.97 * w), (xr, belt + 0.03, w),
                              (xr - 0.45, belt - 0.06, 0.92 * w), (tail + 0.06, belt - 0.22, 0.7 * w)], 0.55 * w, depth=0.45)
        lamp(P, xf + 0.6, belt - 0.07, sd * 0.78 * w, 0.085, 0.06)
        taillamp(P, tail + 0.05, belt - 0.14, sd * 0.6 * w, 0.045)
        for i in range(louvers):
            B.side_line(P, [(xf - 0.55 + i * 0.07, belt - 0.25), (xf - 0.55 + i * 0.07, belt - 0.12)], sd, "Chrome", w=0.012)
    if panes:
        side_panes(B, panes, belt + 0.07, roof - 0.07, slope_back=0.25, slope_front=0.12)
    xa = B.x_where_top(belt + 0.1, c1 - 0.3, c1 + 0.1); xb = B.x_where_top(roof - 0.03, c1 - 0.5, c1)
    B.top_window(P, xa, xb, 0.74 * w, 0.62 * w, round_=0.8)
    if split_ws:
        B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(belt + 0.12, tail + 0.3, c0 + 0.3); rb = B.x_where_top(roof - 0.05, tail + 0.3, c0 + 0.4)
    B.top_window(P, ra, rb, 0.46 * w, 0.52 * w, round_=1.0, nx=8)
    if gull:
        for sd in (1, -1):
            B.door(P, c1 - 0.08, c0 + 0.3, 0.45, roof - 0.02, sd, lean=0.2, round_top=0.06, handle=False)
        B.center_line(P, "Noir", c0 + 0.3, c1 - 0.25, 10, 0.008)
    else:
        doors_from_panes(B, panes or [(c0 + 0.3, c1 - 0.2)], 0.42, roof - 0.04, c0)
    B.top_outline(P, [(c1 + 0.3, 0.0), (c1 + 0.32, 0.5 * w), (front - 0.5, 0.5 * w), (front - 0.18, 0.0)])
    B.top_outline(P, [(tail + 0.15, 0.0), (tail + 0.18, 0.45 * w), (c0 - 0.45, 0.45 * w), (c0 - 0.42, 0.0)])
    if scoop:
        ell(P, "Carrosserie", (front - 0.95, belt + 0.03, 0), (0.35, 0.05, 0.16), 16, 6)
    gy = belt - 0.3
    if grille == "ovale":
        ell(P, "Chrome", (front + 0.0, gy, 0), (0.05, 0.12, 0.34 * w), 16, 8)
        ell(P, "Noir", (front + 0.02, gy, 0), (0.04, 0.1, 0.3 * w), 16, 8)
        for i in range(5):
            box(P, "Chrome", (front + 0.04, gy, -0.24 * w + i * 0.12 * w), (0.01, 0.17, 0.008))
    elif grille == "mercedes":
        ell(P, "Chrome", (front + 0.0, gy, 0), (0.05, 0.14, 0.42 * w), 16, 8)
        ell(P, "Noir", (front + 0.02, gy, 0), (0.04, 0.12, 0.38 * w), 16, 8)
        box(P, "Chrome", (front + 0.05, gy, 0), (0.02, 0.025, 0.7 * w))
        cyl(P, "Chrome", (front + 0.06, gy, 0), 0.08, 0.015, "x", 16)
    elif grille == "aston":
        grille_rect(P, front - 0.02, gy - 0.12, gy + 0.1, 0.26 * w, 7, horiz=True)
    elif grille == "lancia":
        grille_horseshoe(P, front + 0.0, gy - 0.12, gy + 0.12, 0.18 * w, 6)
    S.bumper(P, front + 0.05, 0.42, 0.75 * w, h=0.07, d=0.05, wrap=0.2, sign=1, ends=0.3 * w)
    S.bumper(P, tail - 0.05, 0.44, 0.7 * w, h=0.07, d=0.05, wrap=0.2, sign=-1, ends=0.3 * w)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="rayons" if wire else "disque")


# ================================================================== roadsters et cabriolets

def roadster(name, front, tail, xf, xr, tr, belt, w, r=0.34, grille="ovale", kidney_bmw=False, scoop=False, top_folded=True, porthole=False, louvers=0):
    P = Part("Carrosserie")
    dk = belt + 0.06
    cab_f = xf - 0.85
    keys = [(tail, 0.42, belt - 0.08, dk - 0.1, 0.82 * w, 0.88 * w, 0.0, 3.5, 4.0),
            (tail + 0.45, 0.33, belt - 0.02, dk, 0.92 * w, w, 0.0, 3.5, 5.0),
            (front - 0.45, 0.33, belt - 0.04, dk - 0.02, 0.92 * w, w, 0.0, 3.5, 5.0),
            (front, 0.4, belt - 0.16, dk - 0.12, 0.84 * w, 0.88 * w, 0.0, 3.0, 4.0)]
    B = mk(keys, P, arches=[(xf, r), (xr, r)], arch_gap=0.08)
    # habitacle ouvert : cuir, sièges, pare-brise
    B.top_window(P, cab_f + 0.05, cab_f - 1.05, w * 0.72, w * 0.7, frame="Chrome", fill="Cuir", round_=1.0)
    windshield(P, cab_f, dk - 0.02, dk + 0.3, w * 0.72, rz=0.3)
    for z in (w * 0.38, -w * 0.38):
        box(P, "Cuir", (cab_f - 0.85, dk + 0.12, z), (0.14, 0.3, w * 0.55))
        box(P, "Cuir", (cab_f - 0.6, dk + 0.0, z), (0.45, 0.08, w * 0.55))
    cyl(P, "Noir", (cab_f - 0.3, dk + 0.12, w * 0.38), 0.14, 0.025, "x", 16)
    if top_folded:
        cyl(P, "Toile", (cab_f - 1.15, dk + 0.05, 0), 0.13, w * 1.5, "z", 16)
    gy = belt - 0.2
    if kidney_bmw:
        kidney_wide(P, front + 0.01, gy, half_gap=0.04, w=w * 0.28, h=0.09)
    elif grille == "ovale":
        ell(P, "Chrome", (front + 0.01, gy, 0), (0.05, 0.14, w * 0.38), 16, 8)
        ell(P, "Noir", (front + 0.03, gy, 0), (0.04, 0.11, w * 0.33), 16, 8)
    elif grille == "large":
        grille_rect(P, front + 0.01, gy - 0.1, gy + 0.08, w * 0.7, 9)
    for z in (w * 0.68, -w * 0.68):
        lamp(P, front - 0.08, belt - 0.08, z, 0.09, 0.06)
    for s in (1, -1):
        B.side_line(P, [(tail + 0.6, belt - 0.15), (front - 0.6, belt - 0.15)], s, "Chrome", w=0.009)
        B.door(P, cab_f - 0.05, cab_f - 0.95, 0.4, dk - 0.02, s, round_top=0.05, handle=False)
        if porthole:
            for k in range(3):
                p = B.surface_pt(xf - 0.25 - k * 0.18, belt - 0.05, s, 0.01)
                cyl(P, "Chrome", tuple(p), 0.04, 0.01, "z", 12)
        for i in range(louvers):
            B.side_line(P, [(xf - 0.6 + i * 0.08, belt - 0.32), (xf - 0.6 + i * 0.08, belt - 0.2)], s, "Chrome", w=0.014)
    B.top_outline(P, [(cab_f + 0.25, 0.0), (cab_f + 0.25, w * 0.72), (front - 0.2, w * 0.7), (front - 0.15, 0.0)])
    B.top_outline(P, [(tail + 0.12, 0.0), (tail + 0.14, w * 0.65), (cab_f - 1.35, w * 0.65), (cab_f - 1.33, 0.0)])
    if scoop:
        ell(P, "Carrosserie", (front - 0.9, dk, 0), (0.35, 0.05, 0.18), 16, 6)
    S.bumper(P, front + 0.07, 0.42, w + 0.02, h=0.1, d=0.08, wrap=0.22, sign=1)
    S.bumper(P, tail - 0.07, 0.42, w + 0.02, h=0.1, d=0.08, wrap=0.22, sign=-1)
    for z in (w * 0.7, -w * 0.7):
        taillamp(P, tail - 0.02, belt - 0.12, z, 0.05)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", whitewall=False)


def bmw507():
    return roadster("bmw507", 2.2, -2.15, 1.3, -1.25, 0.68, 0.86, 0.84, kidney_bmw=True, louvers=3)


def buickskylark():
    return roadster("buickskylark", 2.6, -2.6, 1.55, -1.5, 0.74, 0.9, 0.93, r=0.36, grille="large", porthole=True)


# ================================================================== modèles à part

def bmw327():
    P = Part("Carrosserie")
    r = 0.34; xf, xr, tr = 1.35, -1.25, 0.64
    keys = [(-2.02, 0.56, 0.84, 0.9, 0.4, 0.44, 0.0, 2.6, 2.6), (-1.7, 0.45, 0.9, 0.98, 0.56, 0.6, 0.0, 3.0, 4.0),
            (-0.3, 0.44, 0.92, 1.0, 0.58, 0.62, 0.0, 3.4, 5.0), (0.1, 0.48, 0.9, 1.0, 0.5, 0.54, 0.0, 3.0, 5.0),
            (0.4, 0.52, 0.86, 0.99, 0.42, 0.45, 0.0, 2.7, 6.0), (1.85, 0.56, 0.82, 0.94, 0.38, 0.4, 0.0, 2.5, 6.0),
            (2.08, 0.6, 0.78, 0.86, 0.26, 0.28, 0.0, 2.3, 4.0)]
    B = mk(keys, P)
    B.top_window(P, 0.08, -0.95, 0.5, 0.5, frame="Chrome", fill="Cuir", round_=1.0)
    windshield(P, 0.15, 1.0, 1.36, 0.5, rz=0.18)
    for z in (0.28, -0.28):
        box(P, "Cuir", (-0.75, 1.1, z), (0.14, 0.28, 0.4))
    cyl(P, "Toile", (-1.15, 1.06, 0), 0.15, 1.05, "z", 16)
    cyl(P, "Noir", (-0.05, 1.12, 0.28), 0.14, 0.025, "x", 16)
    R = r + 0.06
    for sd in (1, -1):
        fender(P, xf, r, sd, [(xf + 0.95, 0.58, 0.55), (xf + 0.4, 0.8, 0.8), (xf, r + R + 0.1, 0.84), (xf - 0.45, 0.7, 0.8), (xf - 0.75, 0.48, 0.74)],
               0.44, depth=0.22, mat="Carrosserie2")
        fender(P, xr, r, sd, [(xr + 0.6, 0.48, 0.74), (xr + 0.35, 0.72, 0.8), (xr, r + R + 0.08, 0.84), (xr - 0.5, 0.7, 0.78), (xr - 0.85, 0.52, 0.6)],
               0.44, depth=0.4, mat="Carrosserie2", skirt=True)
        B.band(P, "Carrosserie2", -1.7, 1.6, 0.76, 0.8, sd, nx=16, ny=1)
        B.door(P, 0.05, -0.75, 0.5, 0.98, sd, round_top=0.05)
        lamp(P, 1.9, 0.82, sd * 0.42, 0.1, 0.07)
        for i in range(6):
            B.side_line(P, [(0.9 + i * 0.1, 0.72), (0.9 + i * 0.1, 0.86)], sd, "Chrome", w=0.012)
        taillamp(P, -2.0, 0.78, sd * 0.32, 0.04)
    running_board(P, xf - R - 0.25, xr + R + 0.2, 0.47, 0.56, 0.78, edge="Carrosserie2")
    B.center_line(P, "Chrome", 0.45, 2.0, 16, 0.009)
    kidney(P, 2.1, 0.6, 0.98, half_gap=0.03, w=0.07, tilt=-0.08)
    S.bumper(P, 2.3, 0.46, tr + 0.12, h=0.07, d=0.06, wrap=0.08, sign=1)
    S.bumper(P, -2.15, 0.48, tr + 0.08, h=0.07, d=0.06, wrap=0.08, sign=-1)
    return [P] + wheels4(xf, xr, tr, r, style="disque", whitewall=True)


def dodge_wc():
    P = Part("Carrosserie")
    r = 0.42; xf, xr, tr = 1.3, -1.3, 0.72
    B = mk([(-2.1, 0.55, 0.95, 1.15, 0.76, 0.78, 0.0, 8.0, 8.0), (0.48, 0.55, 0.95, 1.15, 0.76, 0.78, 0.0, 8.0, 8.0),
            (0.6, 0.6, 1.0, 1.25, 0.46, 0.5, 0.0, 5.0, 8.0), (2.0, 0.62, 0.98, 1.2, 0.44, 0.48, 0.0, 5.0, 8.0),
            (2.04, 0.64, 0.98, 1.18, 0.4, 0.44, 0.0, 4.0, 6.0)], P, step=0.08)
    for z in (tr, -tr):
        box(P, "Carrosserie", (xf + 0.05, 0.98, z * 1.05), (1.3, 0.05, 0.42))
        box(P, "Carrosserie", (xf + 0.62, 0.82, z * 1.05), (0.3, 0.05, 0.42), rz=-0.6)
        box(P, "Carrosserie", (xr, 1.0, z * 1.03), (1.1, 0.05, 0.36))
    grille_rect(P, 2.06, 0.66, 1.15, 0.42, 12)
    for z in (0.55, -0.55):
        lamp(P, 2.02, 1.05, z, 0.1, 0.06)
    windshield(P, 0.6, 1.25, 1.7, 0.72, split=True)
    body(P, [(-2.0, 1.3, 2.0, 0.75, 0.7, 0.76), (0.5, 1.3, 2.05, 0.75, 0.7, 0.76)], "Toile", n=24, e=4.0, step=0.1)
    box(P, "Cuir", (-0.6, 1.2, 0), (1.8, 0.15, 1.3))
    S.bumper(P, 2.25, 0.56, 0.85, h=0.12, d=0.1, wrap=0.0, sign=1, mat="Carrosserie")
    spare(P, -1.2, 1.0, 0.86, 0.38, "z")
    for sd in (1, -1):
        B.side_line(P, [(0.6, 0.62), (0.6, 1.2)], sd)
        B.side_line(P, [(0.62, 1.12), (1.98, 1.1)], sd)
        cyl(P, "Blanc", (-0.7, 0.86, sd * 0.79), 0.2, 0.01, "z", 5)
    return [P] + wheels4(xf, xr, tr, r, style="militaire", width=0.26)


def jeep():
    P = Part("Carrosserie")
    r = 0.36; xf, xr, tr = 1.0, -1.0, 0.62
    B = mk([(-1.62, 0.5, 0.82, 1.0, 0.64, 0.66, 0.0, 9.0, 9.0), (0.36, 0.5, 0.82, 1.0, 0.64, 0.66, 0.0, 9.0, 9.0),
            (0.42, 0.6, 0.9, 1.08, 0.48, 0.5, 0.0, 5.0, 9.0), (1.55, 0.62, 0.9, 1.05, 0.46, 0.48, 0.0, 5.0, 9.0)], P, step=0.08)
    for z in (tr, -tr):
        box(P, "Carrosserie", (1.1, 0.95, z * 1.1), (0.9, 0.04, 0.36))
        box(P, "Carrosserie", (-1.0, 0.98, z * 1.05), (0.8, 0.04, 0.3))
    box(P, "Carrosserie", (1.57, 0.85, 0), (0.04, 0.42, 1.0))
    for i in range(9):
        box(P, "Noir", (1.59, 0.85, -0.36 + i * 0.09), (0.02, 0.3, 0.035))
    for z in (0.42, -0.42):
        lamp(P, 1.6, 0.92, z, 0.07, 0.04)
    windshield(P, 0.42, 1.05, 1.45, 0.62, rz=0.1, split=True)
    box(P, "Cuir", (-0.4, 1.05, 0), (1.2, 0.18, 1.1))
    spare(P, -1.7, 0.85, 0, 0.33)
    S.bumper(P, 1.7, 0.5, 0.75, h=0.1, d=0.08, wrap=0.0, sign=1, mat="Carrosserie")
    for sd in (1, -1):
        B.side_line(P, [(0.44, 0.65), (0.44, 1.02)], sd)
        cyl(P, "Blanc", (0.6, 0.8, sd * 0.665), 0.16, 0.01, "z", 5)
    return [P] + wheels4(xf, xr, tr, r, style="militaire", width=0.24)


def truck():
    P = Part("Carrosserie")
    r = 0.4; xf, xr, tr = 1.55, -1.45, 0.68
    B = mk([(-0.58, 0.6, 1.25, 1.95, 0.64, 0.68, 0.08, 6.0, 8.0), (0.3, 0.6, 1.25, 1.95, 0.64, 0.68, 0.08, 6.0, 8.0),
            (0.38, 0.6, 1.1, 1.24, 0.6, 0.64, 0.04, 3.0, 8.0), (0.55, 0.6, 1.0, 1.2, 0.4, 0.42, 0.0, 2.6, 8.0),
            (1.9, 0.62, 0.96, 1.12, 0.38, 0.4, 0.0, 2.6, 8.0), (1.95, 0.64, 0.94, 1.08, 0.34, 0.36, 0.0, 2.4, 6.0)], P)
    for sd in (1, -1):
        B.side_window(P, 0.15, -0.35, 1.32, 1.75, sd)
        B.door(P, 0.25, -0.5, 0.65, 1.85, sd, round_top=0.05)
        B.side_line(P, [(0.6, 0.65), (0.6, 1.15)], sd)
        for i in range(5):
            B.side_line(P, [(1.0 + i * 0.12, 0.8), (1.0 + i * 0.12, 1.0)], sd, w=0.015)
    xa = B.x_where_top(1.3, 0.2, 0.42); xb = B.x_where_top(1.85, 0.2, 0.42)
    B.top_window(P, xa, xb, 0.58, 0.58, round_=0.2)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    B.center_line(P, "Chrome", 0.6, 1.92, 16, 0.009)
    R = r + 0.06
    for sd in (1, -1):
        fender(P, xf, r, sd, [(xf + 0.85, 0.66, 0.78), (xf + 0.35, r + R + 0.02, 0.84), (xf, r + R + 0.08, 0.86), (xf - 0.45, r + R - 0.02, 0.84),
                              (xf - 0.75, 0.52, 0.82)], 0.46, depth=0.2, mat="Noir")
    running_board(P, xf - 0.7, 0.0, 0.5, 0.64, 0.84)
    grille_rect(P, 1.97, 0.66, 1.1, 0.3, 8)
    for z in (0.55, -0.55):
        headlight(P, 1.92, 1.12, z, 0.12)
    S.bumper(P, 2.2, 0.5, 0.8, h=0.09, d=0.07, wrap=0.03, sign=1)
    box(P, "Noir", (-1.4, 0.62, 0), (2.4, 0.1, 1.2))
    box(P, "Bois", (-1.45, 0.72, 0), (2.4, 0.06, 1.6))
    for z in (0.79, -0.79):
        for yy in (0.95, 1.2):
            box(P, "Bois", (-1.45, yy, z), (2.4, 0.16, 0.04))
        for x in (-2.6, -1.85, -1.05, -0.3):
            box(P, "Bois", (x, 1.0, z), (0.06, 0.55, 0.05))
    for z in (0.7, -0.7):
        taillamp(P, -2.66, 0.75, z, 0.045)
    C = Part("Chargement")
    for i, (x, z) in enumerate([(-2.2, 0.35), (-2.2, -0.35), (-1.6, 0.35), (-1.6, -0.35), (-1.0, 0.0)]):
        box(C, "Bois", (x, 0.98, z), (0.5, 0.45, 0.5))
        box(C, "Noir", (x, 0.98, z), (0.52, 0.04, 0.52))
    cyl(C, "Bois", (-0.45, 1.05, 0.35), 0.24, 0.6, "y", 16); cyl(C, "Bois", (-0.45, 1.05, -0.35), 0.24, 0.6, "y", 16)
    return [P, C] + wheels4(xf, xr, tr, r, style="disque")


def taxi():
    # taxi Checker : berline haute et carrée, damier sur les flancs ; toit = Carrosserie2 (couleur de la compagnie)
    parts = forties("taxi", xf=1.38, xr=-1.38, front=2.15, tail=-2.15, cab=(-1.25, 0.6), roof=1.66, belt=1.04, body_w=0.8, hood_w=0.6,
                    grille="mercury", panes=[(-1.05, -0.62), (-0.52, 0.0), (0.08, 0.5)], two_tone=True, doors=[(0.56, 0.02), (0.0, -0.58)])
    B = LAST
    for sd in (1, -1):
        for i in range(10):
            for row in range(2):
                m = "Noir" if (i + row) % 2 == 0 else "Blanc"
                x0 = -1.32 + i * 0.185
                B.band(parts[0], m, x0, x0 + 0.19, 0.84 + row * 0.08, 0.92 + row * 0.08, sd, nx=1, ny=1, off=0.01)
    return parts


# ================================================================== LOT 1 — les voitures les plus vues (rue des années 30)
# Cotes relevées sur les fiches d'époque (empattement, longueur, hauteur, voie, pneus).

def dual_wheel(name, xc, zc, r, width=0.19, gap=0.03, **kw):
    """roue arrière jumelée de camion : deux pneus sur le même nœud pivot."""
    side = 1 if zc > 0 else -1
    w = wheel(name, xc, zc, r, width=width, **kw)
    w2 = wheel("tmp", xc, zc - side * (width + gap), r, width=width, **kw)
    off = np.array([0.0, 0.0, -side * (width + gap)])
    for m, ts in w2.tris.items():
        for a, b, c in ts:
            w.tri(m, a + off, b + off, c + off)
    return w


def bar_bumper(P, x, y, hw, sign=1.0, bars=2, gap=0.075, h=0.045, wrap=0.03):
    for k in range(bars):
        S.bumper(P, x, y + k * gap, hw, h=h, d=0.035, wrap=wrap, sign=sign, n=12)
    for z in (hw * 0.62, -hw * 0.62):
        box(P, "Chrome", (x - sign * 0.06, y + gap / 2, z), (0.14, 0.03, 0.03))


def tapered_grille(P, x, yb, yt, hw_top, hw_bot, bars=7, d=0.07):
    """calandre droite légèrement rétrécie vers le bas (Ford 1932) : coquille chromée, grille noire, barreaux."""
    def slab(mat, xx, inset, dd):
        y0, y1 = yb + inset, yt - inset
        t0, t1 = hw_top - inset, hw_bot - inset
        Q = [np.array(v, float) for v in [(xx, y0, -t1), (xx, y0, t1), (xx, y1, t0), (xx, y1, -t0),
                                           (xx - dd, y0, -t1), (xx - dd, y0, t1), (xx - dd, y1, t0), (xx - dd, y1, -t0)]]
        for f in [(0, 1, 2, 3), (5, 4, 7, 6), (4, 0, 3, 7), (1, 5, 6, 2), (3, 2, 6, 7), (4, 5, 1, 0)]:
            P.quad(mat, Q[f[0]], Q[f[1]], Q[f[2]], Q[f[3]])
    slab("Chrome", x + 0.035, 0.0, d)
    slab("Noir", x + 0.045, 0.03, 0.02)
    ell(P, "Chrome", (x, yt, 0), (0.035, 0.035, hw_top), 10, 3)
    for i in range(bars):
        f = -0.85 + 1.7 * i / (bars - 1)
        z0, z1 = f * (hw_bot - 0.03), f * (hw_top - 0.03)
        a, b = np.array([x + 0.05, yb + 0.03, z0]), np.array([x + 0.05, yt - 0.03, z1])
        P.quad("Chrome", a + [0, 0, -0.006], a + [0, 0, 0.006], b + [0, 0, 0.006], b + [0, 0, -0.006])


def brackets(P, x, y, zs, length=0.28, sign=1.0, mat="Noir"):
    """attaches de pare-chocs : bras qui repartent vers le châssis, lisibles de profil."""
    for z in zs:
        box(P, mat, (x - sign * length / 2, y, z), (length, 0.045, 0.04))
        box(P, "Chrome", (x - sign * 0.03, y, z), (0.05, 0.11, 0.05))


def fordor_a(police=False):
    """Ford Model A Fordor 1931, version deux glaces (photo Ford du 10 juin 1931) : une vitre par portière,
    custode arrière pleine et large qui descend jusqu'à la ceinture, toit à peine débordant, arrondi modéré à l'arrière.
    Empattement 2,63 m (103,5 in), longueur 4,19 m, hauteur 1,82 m, voie 1,42 m, pneus 4.75-19 (Ø 0,72 m).
    Ailes, marchepieds et tabliers noirs (« Carrosserie2 » noir) : seule la caisse prend la couleur du trafic."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.3, -1.33, 0.71, 0.362
    keys = [(-1.96, 0.62, 1.12, 1.28, 0.6, 0.64, 0.04, 3.5, 5.0),
            (-1.93, 0.56, 1.2, 1.56, 0.66, 0.7, 0.06, 4.0, 6.0),
            (-1.86, 0.55, 1.22, 1.74, 0.68, 0.71, 0.08, 4.5, 6.0),
            (-1.7, 0.55, 1.22, 1.82, 0.68, 0.71, 0.08, 5.5, 6.0),
            (0.42, 0.55, 1.22, 1.82, 0.68, 0.71, 0.08, 5.5, 6.0),
            (0.49, 0.55, 1.22, 1.8, 0.68, 0.71, 0.08, 5.0, 6.0),
            (0.55, 0.56, 1.2, 1.31, 0.66, 0.69, 0.05, 3.0, 6.0),
            (0.72, 0.62, 1.12, 1.29, 0.46, 0.49, 0.0, 3.0, 8.0),
            (1.56, 0.66, 1.12, 1.27, 0.44, 0.47, 0.0, 3.0, 8.0),
            (1.62, 0.68, 1.1, 1.24, 0.4, 0.43, 0.0, 2.6, 6.0)]
    B = mk(keys, P)
    side_panes(B, [(-0.96, -0.38), (-0.22, 0.4)], 1.31, 1.67)
    xa = B.x_where_top(1.34, 0.45, 0.6); xb = B.x_where_top(1.72, 0.44, 0.56)
    B.top_window(P, xa, xb, 0.62, 0.62, round_=0.2)
    ra = B.x_where_top(1.46, -1.97, -1.8); rb = B.x_where_top(1.7, -1.97, -1.75)
    B.top_window(P, ra, rb, 0.28, 0.28, round_=1.0, nx=4, nz=3, frame="Noir")
    for sd in (1, -1):
        B.door(P, 0.45, -0.3, 0.6, 1.71, sd, round_top=0.05)
        B.door(P, -0.3, -1.03, 0.6, 1.71, sd, round_top=0.05)
        B.side_line(P, [(-1.93, 1.25), (0.53, 1.25)], sd, "Noir", w=0.018, n=3)        # baguette de ceinture
        B.side_line(P, [(0.74, 1.23), (1.58, 1.21)], sd, "Noir", w=0.01, n=3)
        B.side_line(P, [(0.7, 0.66), (0.7, 1.28)], sd, "Noir", w=0.01, n=2)
        for i in range(6):                                                                # ouïes du capot (regroupées)
            x = 0.9 + i * 0.1
            B.side_line(P, [(x, 0.86), (x, 1.12)], sd, "Noir", w=0.016, n=1)
        if police:
            B.band(P, "Blanc", -1.0, 0.43, 0.62, 1.2, sd, nx=8, ny=2)
    B.center_line(P, "Chrome", 0.72, 1.6, 6, 0.008)
    # coquille de radiateur haute et étroite
    box(P, "Chrome", (1.66, 0.98, 0), (0.07, 0.62, 0.5))
    ell(P, "Chrome", (1.66, 1.28, 0), (0.035, 0.05, 0.25), 10, 3)
    box(P, "Noir", (1.69, 0.97, 0), (0.04, 0.54, 0.42))
    for i in range(5):
        box(P, "Chrome", (1.705, 0.97, -0.16 + i * 0.08), (0.008, 0.52, 0.012))
    cyl(P, "Chrome", (1.62, 1.33, 0), 0.03, 0.06, "y", 8)
    # ailes noires en arc continu, marchepied long et fin
    for sd in (1, -1):
        fender(P, xf, r, sd, [(1.82, 0.7, 0.8), (1.62, 0.92, 0.85), (1.3, 1.0, 0.87), (0.98, 0.92, 0.865), (0.74, 0.68, 0.85), (0.5, 0.515, 0.84)],
               0.46, depth=0.17, mat="Carrosserie2", board_y=0.5)
        fender(P, xr, r, sd, [(-0.92, 0.515, 0.84), (-1.08, 0.74, 0.85), (-1.33, 0.98, 0.87), (-1.6, 0.9, 0.86), (-1.86, 0.66, 0.8)],
               0.46, depth=0.17, mat="Carrosserie2", board_y=0.5)
    running_board(P, 0.56, -0.96, 0.5, 0.66, 0.84, edge="Carrosserie2")
    box(P, "Carrosserie2", (1.55, 0.66, 0), (0.3, 0.04, 0.9))
    # phares-bols sur la barre, feu arrière unique à gauche
    box(P, "Chrome", (1.6, 0.98, 0), (0.035, 0.035, 0.98))
    for z in (0.44, -0.44):
        headlight(P, 1.62, 1.1, z, 0.12)
    taillamp(P, -1.86, 0.98, -0.78, 0.045)
    # pare-chocs avant à deux lames avec ses attaches, butoirs arrière
    for k in range(2):
        S.bumper(P, 1.98, 0.5 + k * 0.08, 0.82, h=0.045, d=0.035, wrap=0.03, sign=1, n=10)
    brackets(P, 1.96, 0.54, (0.5, -0.5), 0.34, 1.0)
    for z in (0.62, -0.62):
        for k in range(2):
            S.bumper(P, -2.2, 0.5 + k * 0.075, 0.2, h=0.045, d=0.035, wrap=0.0, sign=-1, n=4)
    brackets(P, -2.18, 0.54, (0.62, -0.62), 0.3, -1.0)
    spare(P, -2.06, 0.86, 0, r, mat="Carrosserie2")
    box(P, "Noir", (-1.98, 0.86, 0), (0.08, 0.06, 0.3))
    if police:
        box(P, "Chrome", (-0.3, 1.835, 0), (0.14, 0.02, 0.14))       # socle du gyrophare
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.13)


def ford32():
    """Ford V8 Model 18 Fordor 1932 : empattement 2,69 m (106 in), longueur 4,20 m (165,5 in), hauteur 1,74 m,
    voies 1,40 / 1,44 m, pneus 5.25-18 (Ø 0,72 m). Face avant droite : coquille de calandre verticale à barreaux,
    capot à ouïes, phares obus sur barre, pare-brise presque droit, dos arrondi avec roue de secours."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.33, -1.362, 0.71, 0.362
    keys = [(-1.98, 0.6, 1.04, 1.16, 0.6, 0.64, 0.04, 3.0, 4.0),
            (-1.94, 0.54, 1.1, 1.42, 0.66, 0.7, 0.07, 3.4, 5.0),
            (-1.85, 0.53, 1.12, 1.62, 0.68, 0.72, 0.1, 3.8, 5.0),
            (-1.64, 0.53, 1.12, 1.74, 0.68, 0.72, 0.11, 4.6, 5.0),
            (0.34, 0.53, 1.12, 1.74, 0.68, 0.72, 0.11, 4.6, 5.0),
            (0.43, 0.53, 1.12, 1.71, 0.68, 0.72, 0.1, 4.2, 5.0),
            (0.53, 0.55, 1.1, 1.22, 0.65, 0.69, 0.05, 3.0, 5.0),
            (0.7, 0.6, 1.04, 1.19, 0.46, 0.49, 0.0, 2.8, 7.0),
            (1.6, 0.63, 1.03, 1.17, 0.44, 0.47, 0.0, 2.8, 7.0),
            (1.66, 0.65, 1.0, 1.13, 0.4, 0.43, 0.0, 2.5, 6.0)]
    B = mk(keys, P)
    for sd in (1, -1):
        B.side_window(P, 0.36, -0.24, 1.2, 1.6, sd, slope_f=0.03)                     # portière avant
        B.side_window(P, -0.34, -0.98, 1.2, 1.6, sd)                                  # portière arrière
        B.side_window(P, -1.12, -1.42, 1.26, 1.56, sd, slope_b=0.12)                  # petite custode
        B.door(P, 0.42, -0.3, 0.58, 1.64, sd, round_top=0.05)
        B.door(P, -0.3, -1.04, 0.58, 1.64, sd, round_top=0.05)
        B.side_line(P, [(-1.95, 1.14), (0.5, 1.12)], sd, "Chrome", w=0.01, n=3)
        B.side_line(P, [(0.72, 0.66), (0.72, 1.17)], sd, "Noir", w=0.01, n=2)
        B.side_line(P, [(0.74, 1.14), (1.62, 1.13)], sd, "Noir", w=0.01, n=3)
        for i in range(7):                                                            # ouïes droites du capot 1932
            x = 0.86 + i * 0.1
            B.side_line(P, [(x, 0.78), (x, 1.06)], sd, "Noir", w=0.016, n=1)
    xa = B.x_where_top(1.25, 0.42, 0.6); xb = B.x_where_top(1.66, 0.36, 0.5)
    B.top_window(P, xa, xb, 0.6, 0.6, round_=0.25)
    ra = B.x_where_top(1.38, -1.98, -1.75); rb = B.x_where_top(1.6, -1.98, -1.7)
    B.top_window(P, ra, rb, 0.3, 0.3, round_=1.0, nx=4, nz=3, frame="Noir")
    B.center_line(P, "Chrome", 0.72, 1.64, 6, 0.008)
    # calandre droite : coquille chromée à angles arrondis, barreaux verticaux, légère pointe en bas
    tapered_grille(P, 1.7, 0.62, 1.14, 0.25, 0.17, bars=7)
    cyl(P, "Chrome", (1.66, 1.2, 0), 0.025, 0.06, "y", 8)
    for sd in (1, -1):
        fender(P, xf, r, sd, [(1.86, 0.66, 0.8), (1.64, 0.9, 0.86), (1.33, 1.0, 0.88), (1.0, 0.9, 0.87), (0.74, 0.66, 0.855), (0.5, 0.515, 0.84)],
               0.46, depth=0.2, mat="Carrosserie", board_y=0.5)
        fender(P, xr, r, sd, [(-0.92, 0.515, 0.84), (-1.1, 0.74, 0.86), (-1.36, 0.98, 0.88), (-1.66, 0.88, 0.86), (-1.9, 0.64, 0.8)],
               0.46, depth=0.2, mat="Carrosserie", board_y=0.5)
        cyl(P, "Chrome", (1.66, 1.02, sd * 0.42), 0.1, 0.16, "x", 12, 0.07)         # phares obus
        cyl(P, "Optiques", (1.745, 1.02, sd * 0.42), 0.095, 0.02, "x", 12)
    running_board(P, 0.56, -0.96, 0.5, 0.66, 0.84, edge="Carrosserie")
    box(P, "Chrome", (1.62, 0.92, 0), (0.035, 0.035, 0.96))
    box(P, "Carrosserie", (1.58, 0.62, 0), (0.28, 0.04, 0.9))
    taillamp(P, -1.9, 0.95, -0.78, 0.045)
    S.bumper(P, 1.95, 0.5, 0.82, h=0.075, d=0.04, wrap=0.04, sign=1, n=10)
    brackets(P, 1.93, 0.5, (0.48, -0.48), 0.3, 1.0)
    for z in (0.6, -0.6):
        S.bumper(P, -2.2, 0.52, 0.22, h=0.07, d=0.04, wrap=0.0, sign=-1, n=4)
    brackets(P, -2.18, 0.52, (0.6, -0.6), 0.28, -1.0)
    spare(P, -2.08, 0.84, 0, r)
    box(P, "Noir", (-2.0, 0.84, 0), (0.08, 0.06, 0.3))
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.14)


def checker_k():
    """Taxi Checker Model K 1928-30 (Chicago), conduite intérieure : empattement 3,23 m (127 in), long capot,
    poste chauffeur nettement séparé du compartiment arrière par un large montant, ceinture basse soulignée
    d'une bande étroite à damier, malle arrière bombée et roue de secours verticale.
    Carrosserie = couleur de la compagnie, Carrosserie2 = toit ; ailes noires."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.62, -1.61, 0.72, 0.39
    keys = [(-1.98, 0.6, 1.08, 1.4, 0.64, 0.68, 0.05, 4.0, 5.0),
            (-1.94, 0.55, 1.1, 1.72, 0.68, 0.72, 0.07, 4.5, 6.0),
            (-1.86, 0.55, 1.12, 1.88, 0.7, 0.73, 0.08, 5.0, 6.0),
            (-1.68, 0.55, 1.12, 1.92, 0.7, 0.73, 0.08, 5.5, 6.0),
            (0.66, 0.55, 1.12, 1.92, 0.7, 0.73, 0.08, 5.5, 6.0),
            (0.73, 0.55, 1.12, 1.9, 0.7, 0.73, 0.08, 5.0, 6.0),
            (0.79, 0.56, 1.12, 1.34, 0.68, 0.71, 0.05, 3.0, 6.0),
            (0.96, 0.62, 1.12, 1.32, 0.47, 0.5, 0.0, 3.0, 8.0),
            (2.04, 0.66, 1.12, 1.3, 0.45, 0.48, 0.0, 3.0, 8.0),
            (2.1, 0.68, 1.1, 1.26, 0.41, 0.44, 0.0, 2.6, 6.0)]
    B = mk(keys, P)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-1.95 < x < 0.76 and B.P(x, u)[1] > 1.84) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, 0.62, 0.2, 1.3, 1.74, sd)                                      # poste chauffeur
        B.side_window(P, -0.24, -0.98, 1.3, 1.76, sd)                                   # portière arrière, plus large
        B.side_window(P, -1.08, -1.6, 1.34, 1.72, sd, slope_b=0.18)                     # custode au bord arrière incliné
        B.door(P, 0.68, 0.14, 0.6, 1.8, sd, round_top=0.05)
        B.door(P, -0.18, -1.02, 0.6, 1.8, sd, round_top=0.05)
        B.side_line(P, [(-0.02, 1.26), (-0.02, 1.8)], sd, "Chrome", w=0.012, n=2)        # cloison chauffeur / passagers
        for i in range(17):                                                             # bande étroite à damier, ceinture basse
            m = "Noir" if i % 2 == 0 else "Blanc"
            x0 = -1.9 + i * 0.15
            B.band(P, m, x0, x0 + 0.15, 1.08, 1.15, sd, nx=1, ny=1, off=0.01)
        B.side_line(P, [(0.96, 0.68), (0.96, 1.3)], sd, "Noir", w=0.01, n=2)
        B.side_line(P, [(0.98, 1.27), (2.06, 1.25)], sd, "Noir", w=0.01, n=3)
        for i in range(7):
            x = 1.2 + i * 0.1
            B.side_line(P, [(x, 0.86), (x, 1.14)], sd, "Noir", w=0.016, n=1)
    xa = B.x_where_top(1.37, 0.7, 0.85); xb = B.x_where_top(1.82, 0.66, 0.8)
    B.top_window(P, xa, xb, 0.64, 0.64, round_=0.2)
    ra = B.x_where_top(1.5, -1.99, -1.85); rb = B.x_where_top(1.76, -1.99, -1.8)
    B.top_window(P, ra, rb, 0.26, 0.26, round_=1.0, nx=4, nz=3, frame="Noir")
    B.center_line(P, "Chrome", 0.98, 2.06, 6, 0.008)
    # radiateur haut et nickelé
    box(P, "Chrome", (2.14, 0.99, 0), (0.07, 0.66, 0.54))
    box(P, "Noir", (2.17, 0.98, 0), (0.04, 0.58, 0.46))
    for i in range(5):
        box(P, "Chrome", (2.185, 0.98, -0.18 + i * 0.09), (0.008, 0.56, 0.012))
    cyl(P, "Chrome", (2.1, 1.36, 0), 0.03, 0.06, "y", 8)
    for sd in (1, -1):
        fender(P, xf, r, sd, [(2.3, 0.74, 0.8), (2.0, 0.98, 0.86), (1.62, 1.07, 0.88), (1.25, 0.98, 0.87), (0.98, 0.72, 0.855), (0.74, 0.525, 0.845)],
               0.47, depth=0.18, mat="Noir", board_y=0.52)
        fender(P, xr, r, sd, [(-1.08, 0.525, 0.845), (-1.27, 0.78, 0.86), (-1.61, 1.04, 0.88), (-1.92, 0.94, 0.86), (-2.12, 0.7, 0.8)],
               0.47, depth=0.18, mat="Noir", board_y=0.52)
        headlight(P, 2.08, 1.14, sd * 0.48, 0.13)
        cyl(P, "Chrome", (0.84, 1.36, sd * 0.7), 0.045, 0.1, "x", 8)                # feux de position d'auvent
        taillamp(P, -2.1, 0.98, sd * 0.78, 0.045)
    running_board(P, 0.78, -1.12, 0.52, 0.68, 0.86)
    box(P, "Noir", (2.0, 0.7, 0), (0.28, 0.04, 0.94))
    box(P, "Chrome", (2.06, 1.0, 0), (0.035, 0.035, 1.0))
    for k in range(2):
        S.bumper(P, 2.42, 0.52 + k * 0.08, 0.86, h=0.045, d=0.035, wrap=0.03, sign=1, n=10)
    brackets(P, 2.4, 0.56, (0.5, -0.5), 0.36, 1.0)
    # malle bombée et roue de secours verticale
    mk([(-2.36, 0.68, 0.86, 1.02, 0.5, 0.56, 0.0, 2.6, 3.0), (-2.22, 0.64, 0.9, 1.16, 0.6, 0.64, 0.0, 3.0, 4.0),
        (-2.0, 0.62, 0.9, 1.18, 0.62, 0.66, 0.0, 3.2, 4.0)], P, step=0.07, nu=6, nl=3)
    spare(P, -2.44, 0.92, 0, r)
    for k in range(2):
        S.bumper(P, -2.62, 0.5 + k * 0.08, 0.84, h=0.045, d=0.035, wrap=0.03, sign=-1, n=10)
    brackets(P, -2.6, 0.54, (0.5, -0.5), 0.5, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.16)


def ford_aa(loaded_preview=True):
    """Camion Ford Model AA 1930, plateau à ridelles (camion du musée Henry Ford) : longueur 5,16 m (203 in),
    largeur 2,03 m (80 in), hauteur 1,96 m (77 in), empattement 3,34 m (131,5 in), pneus 6.00-20, roues arrière jumelées.
    Calandre droite de Model A, capot plat, cabine courte et droite à grande vitre unique, ailes fluides reliées
    au marchepied, plateau haut à ridelles ajourées presque à hauteur du toit. « Chargement » = caisses (affichées ou non)."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.66, -1.68, 0.74, 0.405
    keys = [(-0.52, 0.8, 1.3, 1.9, 0.68, 0.72, 0.05, 6.0, 8.0),
            (-0.46, 0.78, 1.3, 1.96, 0.7, 0.74, 0.06, 6.0, 8.0),
            (0.44, 0.78, 1.3, 1.96, 0.7, 0.74, 0.06, 6.0, 8.0),
            (0.5, 0.78, 1.3, 1.93, 0.7, 0.74, 0.06, 5.0, 8.0),
            (0.56, 0.78, 1.28, 1.38, 0.66, 0.7, 0.04, 3.0, 8.0),
            (0.72, 0.8, 1.2, 1.34, 0.46, 0.49, 0.0, 3.0, 8.0),
            (1.98, 0.82, 1.2, 1.33, 0.44, 0.47, 0.0, 3.0, 8.0),
            (2.03, 0.84, 1.18, 1.3, 0.4, 0.43, 0.0, 2.6, 6.0)]
    B = mk(keys, P)
    for sd in (1, -1):
        B.side_window(P, 0.42, -0.36, 1.36, 1.82, sd)                                   # grande vitre unique
        B.door(P, 0.5, -0.42, 0.84, 1.87, sd, round_top=0.04)
        B.side_line(P, [(0.72, 0.84), (0.72, 1.32)], sd, "Noir", w=0.01, n=2)
        B.side_line(P, [(0.74, 1.3), (2.0, 1.29)], sd, "Noir", w=0.01, n=3)
        for i in range(6):
            x = 0.95 + i * 0.1
            B.side_line(P, [(x, 0.96), (x, 1.2)], sd, "Noir", w=0.016, n=1)
    xa = B.x_where_top(1.41, 0.48, 0.6); xb = B.x_where_top(1.86, 0.44, 0.56)
    B.top_window(P, xa, xb, 0.62, 0.62, round_=0.2)
    box(P, "Verre", (-0.535, 1.62, 0), (0.012, 0.22, 0.6))
    B.center_line(P, "Chrome", 0.74, 2.0, 6, 0.008)
    # calandre droite (Model A)
    box(P, "Chrome", (2.07, 1.06, 0), (0.07, 0.62, 0.52))
    ell(P, "Chrome", (2.07, 1.36, 0), (0.035, 0.05, 0.26), 10, 3)
    box(P, "Noir", (2.1, 1.05, 0), (0.04, 0.54, 0.44))
    for i in range(5):
        box(P, "Chrome", (2.115, 1.05, -0.17 + i * 0.085), (0.008, 0.52, 0.012))
    for sd in (1, -1):
        fender(P, xf, r, sd, [(2.2, 0.8, 0.82), (1.98, 1.02, 0.88), (1.66, 1.12, 0.9), (1.32, 1.02, 0.89), (1.04, 0.8, 0.875), (0.84, 0.66, 0.87), (0.6, 0.615, 0.865)],
               0.48, depth=0.18, mat="Noir", board_y=0.6)
        headlight(P, 2.02, 1.2, sd * 0.48, 0.13)
    running_board(P, 0.68, -0.5, 0.6, 0.7, 0.88)
    box(P, "Chrome", (2.0, 1.08, 0), (0.035, 0.035, 1.0))
    box(P, "Noir", (2.32, 0.62, 0), (0.08, 0.12, 1.72))                                 # pare-chocs en U
    brackets(P, 2.28, 0.62, (0.4, -0.4), 0.36, 1.0)
    # châssis, plateau haut et ridelles à lattes ajourées
    for z in (0.38, -0.38):
        box(P, "Noir", (-0.4, 0.76, z), (4.6, 0.14, 0.08))
    box(P, "Noir", (-1.67, 0.9, 0), (2.22, 0.1, 1.9))
    box(P, "Bois", (-1.67, 0.98, 0), (2.22, 0.06, 2.03))
    for sd in (1, -1):
        for yy in (1.12, 1.34, 1.56, 1.78):
            box(P, "Bois", (-1.67, yy, sd * 0.99), (2.22, 0.1, 0.04))
        for x in (-2.74, -2.2, -1.67, -1.14, -0.6):
            box(P, "Noir", (x, 1.4, sd * 1.0), (0.06, 0.86, 0.05))
        taillamp(P, -2.8, 0.9, sd * 0.86, 0.045)
    for xx in (-2.76, -0.58):
        for yy in (1.12, 1.34, 1.56, 1.78):
            box(P, "Bois", (xx, yy, 0), (0.04, 0.1, 2.03))
    C = Part("Chargement")
    for x, z in [(-2.3, 0.45), (-2.3, -0.45), (-1.7, 0.45), (-1.7, -0.45), (-1.1, 0.45), (-1.1, -0.45)]:
        box(C, "Bois", (x, 1.25, z), (0.5, 0.5, 0.5))
        box(C, "Noir", (x, 1.25, z), (0.52, 0.04, 0.52))
    for x, z in [(-2.0, 0.0), (-1.4, 0.0)]:
        box(C, "Bois", (x, 1.75, z), (0.5, 0.5, 0.5))
    global LAST
    LAST = B
    return [P, C] + [wheel("Roue_AVD", xf, tr, r, width=0.17, style="disque"), wheel("Roue_AVG", xf, -tr, r, width=0.17, style="disque"),
                     dual_wheel("Roue_ARD", xr, tr + 0.08, r, style="disque"), dual_wheel("Roue_ARG", xr, -tr - 0.08, r, style="disque")]


# ================================================================== Lot 2 : grandes routières des années 30
# Règle du lot : peu d'accessoires, et chacun RACCORDÉ (roue de secours assise dans son aile et calée contre le capot,
# phares portés par leur barre, pare-chocs tenus par des bras qui rentrent sous la caisse, échappements qui sortent
# du capot et plongent dans l'aile, malle collée au panneau arrière). Pas de petites pièces qui flottent.

def slab(P, mat, xb, xt, yb, yt, hwb, hwt, d):
    """plaque épaisse inclinée : bas en (xb, yb) demi-largeur hwb, haut en (xt, yt) demi-largeur hwt, épaisseur d vers l'arrière."""
    Q = [np.array(v, float) for v in [(xb, yb, -hwb), (xb, yb, hwb), (xt, yt, hwt), (xt, yt, -hwt),
                                       (xb - d, yb, -hwb), (xb - d, yb, hwb), (xt - d, yt, hwt), (xt - d, yt, -hwt)]]
    for f in [(0, 1, 2, 3), (5, 4, 7, 6), (4, 0, 3, 7), (1, 5, 6, 2), (3, 2, 6, 7), (4, 5, 1, 0)]:
        P.quad(mat, Q[f[0]], Q[f[1]], Q[f[2]], Q[f[3]])


def tube(P, mat, pts, r, n=8):
    """tuyau le long d'une polyligne (échappements) ; sections orientées pour suivre la courbe."""
    pts = [np.array(p, float) for p in pts]
    rings = []
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]; b = pts[min(i + 1, len(pts) - 1)]
        d = b - a; d /= np.linalg.norm(d)
        t = np.cross(d, [0.0, 0.0, 1.0]) if abs(d[2]) < 0.9 else np.cross(d, [1.0, 0.0, 0.0])
        t /= np.linalg.norm(t); u = np.cross(d, t)
        rings.append([p + r * (math.cos(2 * math.pi * k / n) * t + math.sin(2 * math.pi * k / n) * u) for k in range(n)])
    for A, Bq in zip(rings, rings[1:]):
        for k in range(n):
            k2 = (k + 1) % n
            P.quad(mat, A[k], A[k2], Bq[k2], Bq[k])


def sidemount(P, x, y, z, r, cover="Carrosserie", width=0.19, n=14):
    """roue de secours dans le logement de l'aile avant : pneu, housse bombée de la couleur voulue, cerclage et chapeau.
    Placée par l'appelant de sorte que le bas s'enfonce dans l'aile et que la face intérieure touche le capot."""
    s = 1 if z > 0 else -1
    cyl(P, "Caoutchouc", (x, y, z), r, width, "z", n)
    zc = z + s * (width / 2 + 0.02)
    if s > 0:
        cyl(P, cover, (x, y, zc), r * 0.94, 0.04, "z", n, r * 0.62)
    else:
        cyl(P, cover, (x, y, zc), r * 0.62, 0.04, "z", n, r * 0.94)
    cyl(P, "Chrome", (x, y, z + s * (width / 2 + 0.003)), r * 0.96, 0.006, "z", n)       # cerclage, à fleur
    cyl(P, "Chrome", (x, y, z + s * (width / 2 + 0.045)), r * 0.2, 0.012, "z", 10)       # chapeau, posé sur la housse


def lamp_bar(P, x, y_bar, zl, zr_out, r, y_lamp=None, bar_r=0.022):
    """barre de phares d'aile à aile + deux phares-bols posés dessus par un pied court (rien ne flotte).
    zr_out : demi-longueur de la barre (doit rentrer dans les ailes)."""
    y_lamp = y_lamp if y_lamp is not None else y_bar + r + 0.05
    cyl(P, "Chrome", (x, y_bar, 0), bar_r, 2 * zr_out, "z", 8)
    for z in (zl, -zl):
        ell(P, "Chrome", (x, y_lamp, z), (r * 0.85, r, r), 10, 6)
        ell(P, "Optiques", (x + r * 0.62, y_lamp, z), (0.035, r * 0.84, r * 0.84), 12, 4)
        box(P, "Chrome", (x, (y_bar + y_lamp - r) / 2 + 0.01, z), (0.05, y_lamp - r - y_bar + 0.04, 0.05))


def fender_lamp(P, ctrl, x, zin, r=0.045):
    """feu arrière posé SUR l'aile (pied court jusqu'à la tôle) : ctrl = points de l'aile, côté droit."""
    cs = sorted(ctrl, key=lambda c: c[0])
    top = float(S.pchip([c[0] for c in cs], [c[1] for c in cs], [x])[0])
    zo = float(S.pchip([c[0] for c in cs], [c[2] for c in cs], [x])[0])
    z = (zin + zo) / 2
    for s in (1, -1):
        box(P, "Chrome", (x, top + r * 0.5, s * z), (0.035, r + 0.04, 0.035))
        cyl(P, "Chrome", (x, top + r + 0.05, s * z), r * 1.1, 0.05, "x", 8)
        ell(P, "Feux", (x - 0.03, top + r + 0.05, s * z), (0.02, r, r), 8, 4)


def cadillac16():
    """Cadillac V-16 Series 452 (1930), berline Fleetwood « Madame X » cinq places : empattement 3,76 m (148 in),
    longueur 5,64 m, hauteur ≈ 1,73 m, voies 1,50 / 1,51 m, pneus 7.50-19 (Ø 0,83 m). Pare-brise incliné, montants
    fins et glaces cerclées de chrome, pavillon qui plonge tôt vers un dos arrondi, flancs rentrants ; capot très long
    à portillons, haute calandre à volets, deux roues de secours dans les ailes, malle sur porte-bagages."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 2.18, -1.58, 0.75, 0.415
    keys = [(-2.26, 0.66, 1.14, 1.26, 0.6, 0.65, 0.04, 3.0, 4.5),
            (-2.2, 0.6, 1.18, 1.42, 0.68, 0.72, 0.1, 3.2, 5.0),
            (-2.06, 0.58, 1.2, 1.56, 0.71, 0.74, 0.16, 3.4, 5.0),
            (-1.8, 0.58, 1.21, 1.66, 0.71, 0.74, 0.18, 3.6, 5.0),
            (-1.35, 0.58, 1.22, 1.71, 0.71, 0.74, 0.18, 3.6, 5.0),
            (-0.6, 0.58, 1.22, 1.73, 0.71, 0.74, 0.18, 3.6, 5.0),
            (0.26, 0.58, 1.22, 1.73, 0.71, 0.74, 0.18, 3.6, 5.0),
            (0.36, 0.58, 1.22, 1.705, 0.71, 0.74, 0.16, 3.4, 5.0),
            (0.62, 0.6, 1.21, 1.34, 0.67, 0.7, 0.05, 3.0, 5.0),
            (0.8, 0.66, 1.17, 1.33, 0.46, 0.49, 0.0, 3.0, 7.0),
            (2.3, 0.7, 1.17, 1.32, 0.44, 0.47, 0.0, 3.0, 7.0),
            (2.35, 0.72, 1.15, 1.29, 0.4, 0.43, 0.0, 2.6, 6.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.4, -0.18, 1.3, 1.63, sd, slope_f=0.16)                      # portière avant, montant couché comme le pare-brise
        B.side_window(P, -0.28, -0.98, 1.3, 1.64, sd)                                   # portière arrière, plus longue
        B.side_window(P, -1.08, -1.5, 1.32, 1.6, sd, slope_b=0.12)                      # custode qui suit la chute du pavillon
        B.door(P, 0.5, -0.23, 0.64, 1.68, sd, lean=0.16, round_top=0.05)
        B.door(P, -0.23, -1.05, 0.64, 1.68, sd, round_top=0.05)
        B.side_line(P, [(-2.2, 1.25), (0.6, 1.25), (2.33, 1.245)], sd, "Chrome", w=0.011, n=4)   # ceinture jusqu'à la calandre
        B.side_line(P, [(0.8, 0.7), (0.8, 1.22)], sd, "Noir", w=0.01, n=2)
        for i in range(4):                                                              # portillons du capot, derrière la roue de secours
            x = 1.5 + i * 0.17
            B.side_line(P, [(x, 0.9), (x + 0.09, 0.9), (x + 0.09, 1.15), (x, 1.15)], sd, "Chrome", w=0.007, n=2, closed=True)
    xa = B.x_where_top(1.37, 0.36, 0.62); xb = B.x_where_top(1.68, 0.36, 0.62)
    B.top_window(P, xa, xb, 0.62, 0.58, round_=0.3)
    ra = B.x_where_top(1.36, -2.24, -1.7); rb = B.x_where_top(1.6, -2.24, -1.6)
    B.top_window(P, ra, rb, 0.28, 0.24, round_=1.0, nx=4, nz=3, frame="Chrome")
    B.center_line(P, "Chrome", 0.78, 2.32, 6, 0.008)
    # haute calandre nickelée appuyée contre le capot, volets verticaux, bouchon
    box(P, "Chrome", (2.37, 1.0, 0), (0.08, 0.66, 0.56))
    ell(P, "Chrome", (2.37, 1.33, 0), (0.04, 0.035, 0.28), 10, 3)
    box(P, "Noir", (2.4, 0.99, 0), (0.04, 0.58, 0.48))
    for i in range(9):
        box(P, "Chrome", (2.415, 0.99, -0.2 + i * 0.05), (0.01, 0.56, 0.02))
    cyl(P, "Chrome", (2.35, 1.37, 0), 0.03, 0.05, "y", 8)
    # ailes longues et continues jusqu'au marchepied, roues de secours dans les logements avant
    FA = [(2.72, 0.76, 0.86), (2.5, 1.0, 0.94), (2.18, 1.08, 0.96), (1.84, 1.0, 0.955), (1.45, 0.82, 0.95), (1.1, 0.67, 0.945), (0.74, 0.585, 0.94)]
    FR = [(-1.0, 0.585, 0.94), (-1.2, 0.82, 0.95), (-1.58, 1.07, 0.96), (-1.96, 0.98, 0.95), (-2.32, 0.72, 0.88)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.2, board_y=0.57)
        fender(P, xr, r, sd, FR, 0.5, depth=0.2, board_y=0.57)
        sidemount(P, 1.0, 1.03, sd * 0.6, 0.415)
    fender_lamp(P, FR, -2.05, 0.5)
    running_board(P, 0.8, -1.06, 0.57, 0.72, 0.94)
    box(P, "Carrosserie", (2.42, 0.7, 0), (0.42, 0.04, 1.0))                          # tablier entre les ailes
    lamp_bar(P, 2.48, 0.98, 0.52, 0.7, 0.15)
    # malle sur porte-bagages, plaquée contre le dos ; un simple jonc chromé en fait le tour
    box(P, "Noir", (-2.43, 0.99, 0), (0.36, 0.44, 1.1))
    box(P, "Chrome", (-2.43, 1.17, 0), (0.37, 0.02, 1.11))
    box(P, "Noir", (-2.45, 0.75, 0), (0.42, 0.04, 1.04))
    # pare-chocs à deux lames et leurs bras, qui rentrent sous la caisse
    for k in range(2):
        S.bumper(P, 2.8, 0.5 + k * 0.08, 0.9, h=0.045, d=0.035, wrap=0.03, sign=1, n=8)
        S.bumper(P, -2.78, 0.52 + k * 0.08, 0.88, h=0.045, d=0.035, wrap=0.03, sign=-1, n=8)
    brackets(P, 2.78, 0.54, (0.42, -0.42), 0.5, 1.0)
    brackets(P, -2.76, 0.56, (0.42, -0.42), 0.5, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.19, whitewall=True)


def packard12():
    """Packard Twelve 1934 (11e série, modèle 1107), berline cinq places : empattement 3,61 m (142 in),
    voies 1,52 / 1,55 m, pneus 7.50-17 (Ø 0,78 m) ; longueur ≈ 5,35 m et hauteur ≈ 1,78 m (estimées).
    Calandre à épaulements inclinée vers l'arrière, pare-brise incliné, ailes enveloppantes, deux roues de secours
    sous housse dans les ailes avant, capot à volets verticaux, malle intégrée, gros pare-chocs à une lame.
    Une seule teinte : la version « blindée » du boss est identique de l'extérieur (le blindage était caché)."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.9, -1.71, 0.765, 0.39
    keys = [(-2.44, 0.66, 0.96, 1.08, 0.58, 0.64, 0.05, 3.0, 4.0),
            (-2.38, 0.62, 1.02, 1.2, 0.66, 0.71, 0.06, 3.4, 5.0),
            (-2.24, 0.6, 1.1, 1.28, 0.7, 0.74, 0.08, 3.4, 5.0),
            (-2.1, 0.58, 1.16, 1.44, 0.71, 0.75, 0.12, 3.4, 5.0),
            (-1.9, 0.58, 1.19, 1.6, 0.71, 0.75, 0.16, 3.5, 5.0),
            (-1.5, 0.58, 1.2, 1.71, 0.71, 0.75, 0.18, 3.6, 5.0),
            (-0.8, 0.58, 1.2, 1.76, 0.71, 0.75, 0.18, 3.6, 5.0),
            (0.3, 0.58, 1.2, 1.77, 0.71, 0.75, 0.18, 3.6, 5.0),
            (0.42, 0.58, 1.2, 1.74, 0.71, 0.75, 0.16, 3.4, 5.0),
            (0.7, 0.6, 1.18, 1.32, 0.66, 0.7, 0.05, 3.0, 5.0),
            (0.9, 0.66, 1.14, 1.3, 0.46, 0.49, 0.0, 3.0, 7.0),
            (1.98, 0.7, 1.13, 1.28, 0.44, 0.47, 0.0, 3.0, 7.0),
            (2.03, 0.72, 1.1, 1.25, 0.4, 0.43, 0.0, 2.6, 6.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.36, -0.14, 1.3, 1.66, sd, slope_f=0.14)                       # portière avant, montant couché comme le pare-brise
        B.side_window(P, -0.24, -0.95, 1.3, 1.67, sd)
        B.side_window(P, -1.05, -1.5, 1.32, 1.6, sd, slope_b=0.14)                       # custode qui suit la chute du pavillon
        B.door(P, 0.46, -0.19, 0.64, 1.7, sd, lean=0.14, round_top=0.05)
        B.door(P, -0.19, -1.0, 0.64, 1.7, sd, round_top=0.05)
        B.side_line(P, [(-2.38, 1.23), (0.7, 1.23), (2.0, 1.17)], sd, "Chrome", w=0.01, n=4)   # baguette jusqu'à la calandre
        B.side_line(P, [(0.9, 0.7), (0.9, 1.27)], sd, "Noir", w=0.01, n=2)
        for i in range(7):                                                              # volets verticaux du capot
            x = 1.36 + i * 0.075
            B.side_line(P, [(x, 0.86), (x, 1.1)], sd, "Noir", w=0.014, n=1)
    xa = B.x_where_top(1.35, 0.42, 0.7); xb = B.x_where_top(1.7, 0.42, 0.7)
    B.top_window(P, xa, xb, 0.64, 0.64, round_=0.25)
    ra = B.x_where_top(1.42, -2.2, -1.6); rb = B.x_where_top(1.62, -2.2, -1.5)
    B.top_window(P, ra, rb, 0.3, 0.3, round_=1.0, nx=4, nz=3, frame="Noir")
    B.top_outline(P, [(-2.42, 0.0), (-2.42, 0.48), (-2.14, 0.56), (-2.12, 0.0)], "Noir")  # couvercle de malle
    B.center_line(P, "Chrome", 0.92, 2.0, 6, 0.008)
    # calandre Packard : coquille inclinée, épaulements arrondis, lames verticales
    slab(P, "Chrome", 2.1, 2.02, 0.64, 1.3, 0.26, 0.27, 0.08)
    for z in (0.2, -0.2):
        ell(P, "Chrome", (2.02, 1.3, z), (0.045, 0.045, 0.09), 8, 4)
    ell(P, "Chrome", (2.02, 1.29, 0), (0.045, 0.03, 0.12), 8, 3)
    slab(P, "Noir", 2.115, 2.035, 0.68, 1.26, 0.22, 0.23, 0.02)
    for i in range(9):
        z = -0.19 + i * 0.0475
        slab(P, "Chrome", 2.122, 2.042, 0.68, 1.26, 0.008, 0.008, 0.01) if False else \
            P.quad("Chrome", np.array([2.122, 0.68, z - 0.007]), np.array([2.122, 0.68, z + 0.007]), np.array([2.042, 1.26, z + 0.007]), np.array([2.042, 1.26, z - 0.007]))
    cyl(P, "Chrome", (2.0, 1.34, 0), 0.03, 0.05, "y", 8)
    # ailes enveloppantes (jupes), roues de secours sous housse dans les ailes avant
    FA = [(2.44, 0.7, 0.86), (2.24, 0.96, 0.95), (1.9, 1.04, 0.97), (1.56, 0.97, 0.965), (1.2, 0.8, 0.96), (0.86, 0.64, 0.955), (0.6, 0.575, 0.95)]
    FR = [(-1.08, 0.575, 0.95), (-1.3, 0.82, 0.96), (-1.71, 1.04, 0.97), (-2.1, 0.94, 0.96), (-2.44, 0.68, 0.88)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.27, board_y=0.56)
        fender(P, xr, r, sd, FR, 0.5, depth=0.27, board_y=0.56)
        sidemount(P, 1.02, 0.98, sd * 0.6, 0.39)
    fender_lamp(P, FR, -2.12, 0.5, 0.05)
    running_board(P, 0.72, -1.16, 0.56, 0.72, 0.95)
    box(P, "Carrosserie", (2.2, 0.68, 0), (0.4, 0.04, 1.0))
    lamp_bar(P, 2.2, 0.92, 0.52, 0.7, 0.15)
    # gros pare-chocs à une lame, bras rentrant sous la caisse
    S.bumper(P, 2.55, 0.53, 0.92, h=0.1, d=0.06, wrap=0.06, sign=1, n=14)
    S.bumper(P, -2.66, 0.55, 0.9, h=0.1, d=0.06, wrap=0.06, sign=-1, n=14)
    brackets(P, 2.52, 0.53, (0.42, -0.42), 0.5, 1.0)
    brackets(P, -2.63, 0.55, (0.42, -0.42), 0.4, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.19, hub="Carrosserie")


def duesenberg_j():
    """Duesenberg Model J, cabriolet Murphy (« Murphy roadster »), capote repliée : empattement 3,62 m (142,5 in),
    voies 1,42 m (56 in), pneus 7.00-19 (Ø 0,81 m) ; longueur ≈ 5,4 m (estimée). Capot démesuré, haute calandre
    chromée à lames verticales, quatre échappements chromés sur le flanc droit (pose SJ), pare-brise à montants très fins,
    deux roues de secours dans les ailes, poupe arrondie à spider. Carrosserie = caisse, Carrosserie2 = ailes."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.95, -1.67, 0.71, 0.405
    keys = [(-2.66, 0.72, 0.9, 0.98, 0.36, 0.42, 0.0, 2.4, 3.0),
            (-2.56, 0.64, 0.98, 1.08, 0.58, 0.64, 0.03, 3.0, 4.0),
            (-2.3, 0.6, 1.04, 1.15, 0.68, 0.72, 0.04, 3.4, 5.0),
            (-1.2, 0.6, 1.07, 1.18, 0.7, 0.74, 0.05, 3.6, 6.0),
            (0.0, 0.6, 1.07, 1.18, 0.7, 0.74, 0.05, 3.6, 6.0),
            (0.14, 0.62, 1.09, 1.24, 0.64, 0.68, 0.04, 3.2, 6.0),
            (0.32, 0.66, 1.08, 1.25, 0.47, 0.5, 0.0, 3.0, 8.0),
            (2.12, 0.7, 1.08, 1.24, 0.45, 0.48, 0.0, 3.0, 8.0),
            (2.17, 0.72, 1.06, 1.21, 0.41, 0.44, 0.0, 2.6, 6.0)]
    B = mk(keys, P, step=0.14)
    # habitacle ouvert : garniture de cuir, dossier, volant ; capote repliée posée sur la caisse derrière le dossier
    B.top_window(P, 0.02, -1.08, 0.6, 0.6, frame="Chrome", fill="Cuir", round_=1.0)
    box(P, "Cuir", (-0.95, 1.18, 0), (0.16, 0.16, 1.1))                               # dossier : dépasse à peine la caisse
    cyl(P, "Noir", (-0.2, 1.2, -0.32), 0.13, 0.025, "x", 12)                            # volant, côté gauche, sous le pare-brise
    ell(P, "Toile", (-1.18, 1.17, 0), (0.16, 0.08, 0.6), 10, 4)                          # capote repliée, à demi dans son logement
    B.top_outline(P, [(-2.34, 0.0), (-2.3, 0.36), (-1.55, 0.46), (-1.5, 0.0)], "Noir")   # couvercle du spider
    windshield_slope(P, 0.12, 1.25, 0.0, 1.5, 0.58)
    for z in (0.59, -0.59):                                                             # montants très fins
        tube(P, "Chrome", [(0.13, 1.22, z), (-0.005, 1.51, z)], 0.012, 6)
    for sd in (1, -1):
        B.door(P, 0.1, -0.86, 0.66, 1.15, sd, round_top=0.05)
        B.side_line(P, [(-2.6, 1.08), (0.12, 1.08), (2.12, 1.06)], sd, "Chrome", w=0.01, n=4)   # baguette de ceinture jusqu'à la calandre
        B.side_line(P, [(0.32, 0.7), (0.32, 1.22)], sd, "Noir", w=0.01, n=2)
    for i in range(10):                                                                 # ouïes du capot, côté gauche (le droit porte les échappements)
        x = 0.85 + i * 0.1
        B.side_line(P, [(x, 0.84), (x, 1.02)], -1, "Noir", w=0.014, n=1)
    for i in range(4):                                                                  # échappements : sortent du capot, plongent dans l'aile
        x0 = 0.95 + i * 0.13
        p0 = B.P(x0, B.u_of_y(x0, 1.0), 1.0)
        tube(P, "Chrome", [p0 - [0, 0, 0.02], p0 + [-0.02, -0.05, 0.05], p0 + [-0.1, -0.22, 0.1], p0 + [-0.22, -0.4, 0.13]], 0.024)
    B.center_line(P, "Chrome", 0.34, 2.14, 6, 0.008)
    # calandre haute légèrement en V, lames verticales chromées
    box(P, "Chrome", (2.2, 1.0, 0), (0.08, 0.66, 0.52))
    ell(P, "Chrome", (2.2, 1.33, 0), (0.04, 0.035, 0.26), 10, 3)
    box(P, "Noir", (2.23, 0.99, 0), (0.04, 0.58, 0.44))
    for i in range(11):
        box(P, "Chrome", (2.245, 0.99, -0.2 + i * 0.04), (0.01, 0.56, 0.014))
    cyl(P, "Chrome", (2.18, 1.37, 0), 0.03, 0.05, "y", 8)
    FA = [(2.5, 0.74, 0.84), (2.28, 0.98, 0.9), (1.95, 1.06, 0.92), (1.6, 0.98, 0.915), (1.2, 0.8, 0.91), (0.85, 0.64, 0.905), (0.55, 0.585, 0.9)]
    FR = [(-1.0, 0.585, 0.9), (-1.2, 0.8, 0.91), (-1.67, 1.05, 0.92), (-2.1, 0.96, 0.91), (-2.45, 0.7, 0.85)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.2, mat="Carrosserie2", board_y=0.57)
        fender(P, xr, r, sd, FR, 0.5, depth=0.2, mat="Carrosserie2", board_y=0.57)
        sidemount(P, 0.66, 1.02, sd * 0.6, 0.405, cover="Carrosserie2")
    fender_lamp(P, FR, -2.1, 0.5)
    running_board(P, 0.66, -1.08, 0.57, 0.72, 0.9, edge="Carrosserie2")
    box(P, "Carrosserie2", (2.28, 0.7, 0), (0.4, 0.04, 0.96))
    lamp_bar(P, 2.32, 0.98, 0.5, 0.68, 0.16)
    for k in range(2):
        S.bumper(P, 2.66, 0.5 + k * 0.08, 0.86, h=0.045, d=0.035, wrap=0.03, sign=1, n=10)
        S.bumper(P, -2.78, 0.52 + k * 0.08, 0.82, h=0.045, d=0.035, wrap=0.03, sign=-1, n=10)
    brackets(P, 2.64, 0.54, (0.4, -0.4), 0.5, 1.0)
    brackets(P, -2.76, 0.56, (0.4, -0.4), 0.4, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.18, whitewall=True)


def mercedes540k():
    """Mercedes-Benz 540 K Cabriolet B (Sindelfingen), capote fermée : empattement 3,29 m, longueur 5,25 m,
    largeur 1,88 m, hauteur 1,64 m, voies 1,51 / 1,50 m, pneus 7.00-17 (Ø 0,78 m). Calandre en coupe-vent chromée
    surmontée de l'étoile, trois échappements chromés sortant du flanc droit du capot, phares sur barre, longues ailes
    avant fondues dans les marchepieds avec roue de secours, capote haute à custodes vitrées (Cabriolet B) et compas
    chromés, poupe plongeante. Carrosserie = caisse et ailes, Carrosserie2 = capote."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.62, -1.67, 0.755, 0.39
    keys = [(-2.78, 0.62, 0.8, 0.9, 0.5, 0.56, 0.0, 2.6, 3.0),
            (-2.62, 0.56, 0.9, 1.02, 0.62, 0.68, 0.03, 3.0, 4.0),
            (-2.3, 0.54, 0.96, 1.07, 0.68, 0.74, 0.04, 3.2, 5.0),
            (-1.92, 0.52, 0.98, 1.1, 0.7, 0.76, 0.05, 3.4, 6.0),
            (-1.76, 0.52, 0.99, 1.24, 0.7, 0.76, 0.06, 3.6, 6.0),
            (-1.56, 0.52, 1.0, 1.48, 0.7, 0.76, 0.1, 4.0, 6.0),
            (-1.2, 0.52, 1.0, 1.6, 0.7, 0.76, 0.12, 4.5, 6.0),
            (-0.1, 0.52, 1.0, 1.63, 0.7, 0.76, 0.12, 4.8, 6.0),
            (0.0, 0.52, 1.0, 1.61, 0.7, 0.76, 0.12, 4.5, 6.0),
            (0.22, 0.54, 1.0, 1.12, 0.66, 0.72, 0.05, 3.0, 6.0),
            (0.4, 0.6, 0.98, 1.13, 0.44, 0.47, 0.0, 3.0, 7.0),
            (1.66, 0.64, 0.98, 1.1, 0.42, 0.45, 0.0, 2.8, 7.0),
            (1.72, 0.66, 0.95, 1.06, 0.36, 0.4, 0.0, 2.5, 6.0)]
    B = mk(keys, P, step=0.14)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-1.8 < x < 0.02 and B.P(x, u)[1] > 1.07) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, 0.1, -0.72, 1.07, 1.5, sd, slope_f=0.16)                      # glace de portière
        B.side_window(P, -0.84, -1.3, 1.08, 1.46, sd, slope_b=0.22)                     # custode du Cabriolet B
        B.door(P, 0.2, -0.98, 0.6, 1.03, sd, round_top=0.04)
        B.side_line(P, [(-2.7, 0.98), (0.2, 1.0), (1.68, 0.97)], sd, "Chrome", w=0.01, n=4)
        B.side_line(P, [(0.4, 0.66), (0.4, 1.1)], sd, "Noir", w=0.01, n=2)
        B.side_line(P, [(-1.38, 1.12), (-1.44, 1.2), (-1.44, 1.29), (-1.4, 1.36), (-1.46, 1.43)], sd, "Chrome", w=0.012, n=4)   # compas de capote
    for i in range(8):                                                                  # ouïes du capot, côté gauche
        x = 0.6 + i * 0.09
        B.side_line(P, [(x, 0.78), (x, 0.96)], -1, "Noir", w=0.014, n=1)
    for i in range(3):                                                                  # échappements : sortent du capot, plongent dans l'aile
        x0 = 1.12 + i * 0.12
        p0 = B.P(x0, B.u_of_y(x0, 0.98), 1.0)
        tube(P, "Chrome", [p0 - [0, 0, 0.02], p0 + [-0.02, -0.04, 0.05], p0 + [-0.07, -0.12, 0.12], p0 + [-0.13, -0.2, 0.2]], 0.026)
    xa = B.x_where_top(1.15, 0.0, 0.22); xb = B.x_where_top(1.56, 0.0, 0.22)
    B.top_window(P, xa, xb, 0.62, 0.6, round_=0.3)
    ra = B.x_where_top(1.3, -1.75, -1.4); rb = B.x_where_top(1.5, -1.75, -1.4)
    B.top_window(P, ra, rb, 0.22, 0.22, round_=1.0, nx=4, nz=3, frame="Noir")
    B.top_outline(P, [(-2.72, 0.0), (-2.66, 0.4), (-2.0, 0.54), (-1.95, 0.0)], "Noir")
    B.center_line(P, "Chrome", 0.42, 1.68, 6, 0.008)
    # calandre en coupe-vent : deux pans inclinés qui se rejoignent en pointe, étoile sur le bouchon
    for s in (1, -1):
        Q = [np.array(v, float) for v in [(1.9, 0.6, 0.0), (1.72, 0.6, s * 0.3), (1.69, 1.12, s * 0.3), (1.86, 1.12, 0.0)]]
        P.quad("Chrome", *(Q if s < 0 else Q[::-1]))
        # grille noire en avant de 1 cm sur chaque pan, lames verticales posées dessus
        def pan(xa, xb, z, y):
            return np.array([xa + (xb - xa) * abs(z) / 0.3, y, z])
        g = [pan(1.9, 1.72, 0.0, 0.64), pan(1.9, 1.72, s * 0.26, 0.64), pan(1.86, 1.69, s * 0.26, 1.08), pan(1.86, 1.69, 0.0, 1.08)]
        g = [q + np.array([0.012, 0, 0]) for q in g]
        P.quad("Noir", *(g if s < 0 else g[::-1]))
        for k in range(1, 6):
            z = s * 0.26 * k / 6
            a = pan(1.9, 1.72, z, 0.64) + [0.02, 0, 0]; b = pan(1.86, 1.69, z, 1.08) + [0.02, 0, 0]
            P.quad("Chrome", a - [0, 0, 0.006], a + [0, 0, 0.006], b + [0, 0, 0.006], b - [0, 0, 0.006])
    # coquille fermée par derrière contre le capot
    box(P, "Chrome", (1.72, 0.86, 0), (0.04, 0.52, 0.6))
    cyl(P, "Chrome", (1.8, 1.15, 0), 0.035, 0.06, "y", 10)                               # bouchon, sur la coquille
    cyl(P, "Chrome", (1.8, 1.225, 0), 0.045, 0.012, "x", 14)                             # étoile dans son cercle, posée sur le bouchon
    for a in range(3):
        ang = math.pi / 2 + a * 2 * math.pi / 3
        box(P, "Chrome", (1.8, 1.225 + 0.022 * math.sin(ang), 0.022 * math.cos(ang)), (0.012, 0.045, 0.01), rz=0.0)
    FA = [(2.2, 0.68, 0.84), (1.98, 0.94, 0.93), (1.62, 1.02, 0.95), (1.24, 0.94, 0.945), (0.86, 0.76, 0.94), (0.5, 0.6, 0.935), (0.25, 0.555, 0.93)]
    FR = [(-1.1, 0.555, 0.93), (-1.3, 0.8, 0.94), (-1.67, 1.0, 0.95), (-2.1, 0.9, 0.93), (-2.5, 0.62, 0.84)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.24, board_y=0.55)
        fender(P, xr, r, sd, FR, 0.5, depth=0.24, board_y=0.55)
        sidemount(P, 0.64, 0.96, sd * 0.6, 0.39)
    fender_lamp(P, FR, -2.2, 0.5)
    running_board(P, 0.36, -1.18, 0.55, 0.72, 0.93)
    box(P, "Carrosserie", (1.95, 0.64, 0), (0.42, 0.04, 0.96))
    lamp_bar(P, 1.98, 0.86, 0.5, 0.68, 0.14)
    S.bumper(P, 2.32, 0.5, 0.86, h=0.07, d=0.045, wrap=0.05, sign=1, n=10)
    S.bumper(P, -2.92, 0.52, 0.82, h=0.07, d=0.045, wrap=0.05, sign=-1, n=10)
    for xx, sg in ((2.32, 1), (-2.92, -1)):                                             # butoirs verticaux, plaqués sur la lame
        for zz in (0.36, -0.36):
            ell(P, "Chrome", (xx + sg * 0.02, 0.56, zz), (0.04, 0.11, 0.03), 8, 4)
    brackets(P, 2.3, 0.5, (0.36, -0.36), 0.5, 1.0)
    brackets(P, -2.9, 0.52, (0.36, -0.36), 0.3, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Carrosserie", whitewall=True)


# ================================================================== Lot 3 : ce qu'on croise vers 1950
# Années 40-50 : ailes avant fondues dans la caisse ou dans les portières, feux et phares encastrés à fleur,
# pare-chocs à lame avec butoirs. Même règle que le Lot 2 : chaque pièce est posée sur la tôle.

def flush_lamp(P, B_or_none, x, y, z, ry, rz, mat="Feux", depth=0.025):
    """feu ovale posé à fleur (à moitié noyé dans la tôle) : ry/rz demi-hauteur/demi-largeur."""
    ell(P, mat, (x, y, z), (depth, ry, rz), 10, 4)
    ell(P, "Chrome", (x + 0.004, y, z), (depth * 0.8, ry * 1.18, rz * 1.18), 10, 4)


def fender_surface(ctrl, zin, x):
    cs = sorted(ctrl, key=lambda c: c[0])
    top = float(S.pchip([c[0] for c in cs], [c[1] for c in cs], [x])[0])
    zo = float(S.pchip([c[0] for c in cs], [c[2] for c in cs], [x])[0])
    return top, (zin + zo) / 2, zo


def skirt_panel(P, ctrl, zin, x0, x1, ybot, mat="Carrosserie", n=10, depth=0.3, board_y=0.45):
    """jupe d'aile : prolonge vers le bas le bord extérieur de l'aile (même z, sous son arête basse) jusqu'à ybot,
    pour que la jupe et l'aile ne fassent qu'une surface. depth / board_y : ceux passés à fender()."""
    for s in (1, -1):
        pts = []
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n
            top, zm, zo = fender_surface(ctrl, zin, x)
            base = min(top - min(depth, max(0.035, (top - board_y) * 0.85)), top - 0.03)
            pts.append((x, base + 0.012, zo - 0.002))
        for (xa, ta, za), (xb, tb, zb) in zip(pts, pts[1:]):
            q = [np.array([xa, ybot, s * za]), np.array([xb, ybot, s * zb]), np.array([xb, tb, s * zb]), np.array([xa, ta, s * za])]
            P.quad(mat, *(q if s > 0 else q[::-1]))


def guard(P, x, y, z, sign=1.0, h=0.2):
    """butoir vertical plaqué sur la lame de pare-chocs."""
    ell(P, "Chrome", (x + sign * 0.03, y + h * 0.25, z), (0.045, h / 2, 0.035), 8, 4)


def ford41():
    """Ford Super De Luxe Fordor 1941 : empattement 2,90 m (114 in), longueur 4,94 m (194,3 in), hauteur 1,73 m,
    voies 1,42 / 1,48 m, pneus 6.00-16 (Ø 0,70 m). Capot haut et arrondi en proue, grande calandre centrale à barreaux
    verticaux et deux petites grilles basses sur les tabliers, phares encastrés dans les ailes, ailes avant bombées
    qui finissent sur un court marchepied, ailes arrière en goutte, malle en bosse, six glaces."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.45, -1.45, 0.73, 0.35
    keys = [(-2.42, 0.6, 0.86, 0.94, 0.5, 0.58, 0.0, 2.6, 3.0),
            (-2.3, 0.5, 0.92, 1.01, 0.66, 0.72, 0.03, 3.0, 4.0),
            (-2.05, 0.44, 0.97, 1.06, 0.74, 0.78, 0.05, 3.2, 4.0),
            (-1.8, 0.42, 0.99, 1.12, 0.76, 0.79, 0.1, 3.2, 4.0),
            (-1.5, 0.42, 1.0, 1.42, 0.76, 0.79, 0.18, 3.2, 4.0),
            (-1.15, 0.42, 1.0, 1.65, 0.76, 0.79, 0.22, 3.2, 4.0),
            (-0.7, 0.42, 1.0, 1.7, 0.76, 0.79, 0.22, 3.2, 4.0),
            (0.02, 0.42, 1.0, 1.7, 0.76, 0.79, 0.22, 3.2, 4.0),
            (0.24, 0.42, 1.0, 1.64, 0.76, 0.79, 0.2, 3.2, 4.0),
            (0.6, 0.44, 0.98, 1.08, 0.7, 0.74, 0.06, 2.8, 4.0),
            (1.0, 0.48, 0.92, 1.07, 0.5, 0.55, 0.05, 2.6, 4.0),
            (1.8, 0.52, 0.84, 1.0, 0.42, 0.47, 0.05, 2.6, 4.0),
            (2.16, 0.56, 0.74, 0.88, 0.28, 0.32, 0.0, 2.4, 3.0),
            (2.24, 0.6, 0.68, 0.78, 0.16, 0.2, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.18, -0.42, 1.08, 1.53, sd, slope_f=0.16)                      # portière avant, montant couché
        B.side_window(P, -0.52, -1.0, 1.08, 1.54, sd)                                    # portière arrière
        B.side_window(P, -1.08, -1.34, 1.1, 1.47, sd, slope_b=0.2)                       # petite custode
        B.door(P, 0.3, -0.47, 0.5, 1.59, sd, lean=0.18, round_top=0.06)
        B.door(P, -0.47, -1.04, 0.5, 1.59, sd, round_top=0.06)
        B.side_line(P, [(0.62, 0.95), (1.9, 0.82)], sd, "Chrome", w=0.009, n=3)         # baguette du capot
    xa = B.x_where_top(1.12, 0.24, 0.6); xb = B.x_where_top(1.62, 0.2, 0.6)
    B.top_window(P, xa, xb, 0.62, 0.56, round_=0.45)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)                                         # pare-brise en deux glaces
    ra = B.x_where_top(1.2, -1.85, -1.1); rb = B.x_where_top(1.6, -1.85, -1.1)
    B.top_window(P, ra, rb, 0.36, 0.3, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(-2.36, 0.0), (-2.32, 0.42), (-1.92, 0.56), (-1.86, 0.0)])          # couvercle de malle
    B.center_line(P, "Chrome", 0.66, 2.22, 10, 0.01)
    # proue : calandre centrale haute (barreaux verticaux), deux grilles basses sur le tablier
    box(P, "Carrosserie", (2.06, 0.55, 0), (0.34, 0.16, 0.96))                           # tablier entre les ailes
    tapered_grille(P, 2.2, 0.5, 0.86, 0.1, 0.17, bars=7, d=0.08)
    for z in (0.33, -0.33):
        box(P, "Chrome", (2.21, 0.56, z), (0.04, 0.12, 0.2))
        box(P, "Noir", (2.225, 0.56, z), (0.03, 0.09, 0.17))
        for i in range(4):
            box(P, "Chrome", (2.235, 0.56, z - 0.075 + i * 0.05), (0.01, 0.09, 0.008))
    # ailes : avant bombée avec phare encastré, arrière en goutte avec feu à fleur
    FA = [(2.3, 0.6, 0.86), (2.0, 0.88, 0.92), (1.45, 0.98, 0.94), (0.95, 0.86, 0.93), (0.55, 0.6, 0.9), (0.38, 0.47, 0.88)]
    FR = [(-0.92, 0.47, 0.88), (-1.1, 0.72, 0.9), (-1.45, 0.86, 0.92), (-1.85, 0.78, 0.9), (-2.2, 0.52, 0.84)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.42, depth=0.3, board_y=0.46)
        fender(P, xr, r, sd, FR, 0.55, depth=0.3, board_y=0.46)
        top, zm, zo = fender_surface(FA, 0.42, 2.14)
        lamp(P, 2.14, top - 0.09, sd * zm, 0.105, 0.08)
        top, zm, zo = fender_surface(FR, 0.55, -2.04)
        flush_lamp(P, None, -2.04, top - 0.03, sd * zm, 0.085, 0.04, depth=0.04)
    running_board(P, 0.45, -1.0, 0.46, 0.7, 0.88)
    S.bumper(P, 2.38, 0.47, 0.86, h=0.1, d=0.06, wrap=0.16, sign=1, n=12)
    S.bumper(P, -2.56, 0.47, 0.84, h=0.1, d=0.06, wrap=0.16, sign=-1, n=12)
    for z in (0.3, -0.3):
        guard(P, 2.38, 0.47, z, 1.0); guard(P, -2.56, 0.47, z, -1.0)
    brackets(P, 2.36, 0.47, (0.42, -0.42), 0.3, 1.0)
    brackets(P, -2.54, 0.47, (0.42, -0.42), 0.3, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.16, hub="Carrosserie")


def lincoln40():
    """Lincoln Continental 1940, cabriolet capote fermée : empattement 3,18 m (125 in), longueur 5,33 m, largeur 1,91 m,
    hauteur 1,58 m, voies 1,41 / 1,48 m, pneus 7.00-16 (Ø 0,75 m). Très long capot en proue, grilles basses
    à barres horizontales, phares encastrés dans les ailes, ailes avant qui se fondent dans les portières
    (marchepieds cachés), ailes arrière à jupes, roue de secours « continentale » plaquée sur la malle.
    Carrosserie = caisse, Carrosserie2 = capote."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.6, -1.575, 0.725, 0.372
    keys = [(-2.5, 0.56, 0.8, 0.88, 0.5, 0.58, 0.0, 2.6, 3.0),
            (-2.38, 0.46, 0.88, 0.98, 0.66, 0.72, 0.03, 3.0, 4.0),
            (-2.05, 0.4, 0.93, 1.03, 0.74, 0.78, 0.05, 3.2, 4.0),
            (-1.7, 0.4, 0.95, 1.06, 0.76, 0.79, 0.08, 3.2, 4.0),
            (-1.48, 0.4, 0.96, 1.28, 0.76, 0.79, 0.16, 3.0, 4.0),
            (-1.18, 0.4, 0.96, 1.5, 0.76, 0.79, 0.2, 3.2, 4.0),
            (-0.6, 0.4, 0.96, 1.56, 0.76, 0.79, 0.2, 3.4, 4.0),
            (0.02, 0.4, 0.96, 1.56, 0.76, 0.79, 0.2, 3.4, 4.0),
            (0.12, 0.4, 0.96, 1.52, 0.76, 0.79, 0.18, 3.2, 4.0),
            (0.42, 0.42, 0.95, 1.03, 0.68, 0.72, 0.05, 2.8, 4.0),
            (0.9, 0.46, 0.9, 1.02, 0.46, 0.5, 0.05, 2.6, 4.0),
            (2.0, 0.5, 0.82, 0.95, 0.4, 0.44, 0.05, 2.6, 4.0),
            (2.38, 0.54, 0.72, 0.84, 0.26, 0.3, 0.0, 2.4, 3.0),
            (2.46, 0.58, 0.66, 0.74, 0.14, 0.18, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.14)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-1.6 < x < 0.06 and B.P(x, u)[1] > 1.02) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, 0.04, -0.72, 1.03, 1.46, sd, slope_f=0.12)                     # glace de portière
        B.side_window(P, -0.82, -1.14, 1.04, 1.38, sd, slope_b=0.2)                     # petite custode de capote
        B.door(P, 0.4, -0.86, 0.48, 0.98, sd, round_top=0.04)
        B.side_line(P, [(-2.4, 0.93), (0.42, 0.95), (2.3, 0.78)], sd, "Chrome", w=0.009, n=4)
    xa = B.x_where_top(1.06, 0.12, 0.42); xb = B.x_where_top(1.5, 0.1, 0.42)
    B.top_window(P, xa, xb, 0.6, 0.55, round_=0.45)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.2, -1.6, -1.15); rb = B.x_where_top(1.42, -1.6, -1.1)
    B.top_window(P, ra, rb, 0.24, 0.2, round_=1.0, nx=4, nz=3, frame="Noir")
    B.top_outline(P, [(-2.4, 0.0), (-2.36, 0.4), (-1.78, 0.55), (-1.72, 0.0)])
    B.center_line(P, "Chrome", 0.45, 2.44, 10, 0.01)
    # proue : grille centrale étroite et deux grilles basses à barres horizontales
    box(P, "Carrosserie", (2.25, 0.55, 0), (0.34, 0.14, 0.96))
    tapered_grille(P, 2.42, 0.52, 0.74, 0.06, 0.1, bars=3, d=0.06)
    for z in (0.3, -0.3):
        box(P, "Chrome", (2.38, 0.56, z), (0.04, 0.14, 0.26))
        box(P, "Noir", (2.395, 0.56, z), (0.03, 0.11, 0.23))
        for i in range(4):
            box(P, "Chrome", (2.405, 0.515 + i * 0.03, z), (0.01, 0.008, 0.23))
    FA = [(2.5, 0.58, 0.86), (2.2, 0.84, 0.92), (1.6, 0.92, 0.94), (1.0, 0.84, 0.93), (0.55, 0.66, 0.9), (0.2, 0.5, 0.86), (0.0, 0.43, 0.82)]
    FR = [(-0.95, 0.45, 0.86), (-1.15, 0.7, 0.9), (-1.575, 0.84, 0.92), (-2.0, 0.76, 0.9), (-2.36, 0.5, 0.84)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.42, depth=0.3, board_y=0.42)
        fender(P, xr, r, sd, FR, 0.55, depth=0.36, board_y=0.42, skirt=True)
        top, zm, zo = fender_surface(FA, 0.42, 2.32)
        lamp(P, 2.32, top - 0.09, sd * zm, 0.1, 0.08)
        top, zm, zo = fender_surface(FR, 0.55, -2.18)
        flush_lamp(P, None, -2.18, top - 0.03, sd * zm, 0.08, 0.04, depth=0.04)
    box(P, "Carrosserie", (-0.47, 0.45, 0), (1.0, 0.08, 1.6))                            # bas de caisse plein entre les ailes
    skirt_panel(P, FR, 0.55, -1.12, -2.04, 0.42, depth=0.36, board_y=0.42)                                          # jupe sur la roue arrière
    # roue de secours continentale, plaquée sur la malle
    cyl(P, "Caoutchouc", (-2.56, 0.8, 0), 0.34, 0.18, "x", 16)
    cyl(P, "Carrosserie", (-2.66, 0.8, 0), 0.31, 0.04, "x", 16, 0.22)
    cyl(P, "Chrome", (-2.69, 0.8, 0), 0.08, 0.02, "x", 10)
    S.bumper(P, 2.56, 0.46, 0.86, h=0.09, d=0.06, wrap=0.16, sign=1, n=12)
    S.bumper(P, -2.78, 0.46, 0.84, h=0.09, d=0.06, wrap=0.16, sign=-1, n=12)
    for z in (0.3, -0.3):
        guard(P, 2.56, 0.46, z, 1.0); guard(P, -2.78, 0.46, z, -1.0)
    brackets(P, 2.54, 0.46, (0.42, -0.42), 0.3, 1.0)
    brackets(P, -2.76, 0.46, (0.42, -0.42), 0.42, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Carrosserie", whitewall=True)


def ponton(name, keys, xf, xr, tr, r, arches, rear_skirt=True):
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.14, arches=arches, arch_gap=0.06)
    return P, B


def mercury49():
    """Mercury Eight 1949, berline « Sport Sedan » quatre portes : empattement 3,00 m (118 in), longueur 5,25 m,
    largeur 1,94 m, hauteur 1,65 m, voies 1,49 / 1,52 m, pneus 7.10-15 (Ø 0,71 m). Caisse « baignoire » à flancs pleins,
    ailes avant fondues, jupes sur les roues arrière, pavillon bas, portières arrière antagonistes, grande calandre
    à barres horizontales, phares cerclés en haut des ailes, baguette chromée à mi-flanc."""
    xf, xr, tr, r = 1.5, -1.5, 0.75, 0.355
    keys = [(-2.74, 0.48, 0.82, 0.9, 0.7, 0.8, 0.0, 3.0, 4.0, 0.78),
            (-2.6, 0.4, 0.9, 0.98, 0.82, 0.9, 0.0, 3.5, 6.0, 0.84),
            (-2.3, 0.4, 0.95, 1.03, 0.86, 0.93, 0.0, 4.0, 7.0, 0.86),
            (-1.75, 0.4, 0.97, 1.07, 0.86, 0.93, 0.0, 4.0, 7.0, 0.86),
            (-1.45, 0.38, 0.98, 1.3, 0.86, 0.93, 0.12, 3.2, 7.0, 0.76),
            (-1.1, 0.36, 0.98, 1.58, 0.86, 0.93, 0.16, 3.2, 7.0, 0.74),
            (-0.7, 0.36, 0.98, 1.64, 0.86, 0.93, 0.16, 3.4, 7.0, 0.74),
            (0.08, 0.36, 0.98, 1.64, 0.86, 0.93, 0.16, 3.4, 7.0, 0.74),
            (0.34, 0.36, 0.98, 1.56, 0.86, 0.93, 0.14, 3.2, 7.0, 0.74),
            (0.72, 0.36, 0.97, 1.06, 0.86, 0.93, 0.0, 4.0, 7.0, 0.86),
            (1.9, 0.38, 0.93, 1.02, 0.85, 0.92, 0.0, 4.0, 7.0, 0.86),
            (2.3, 0.45, 0.84, 0.92, 0.76, 0.84, 0.0, 3.0, 4.0, 0.78),
            (2.39, 0.5, 0.76, 0.84, 0.6, 0.7, 0.0, 2.6, 2.6, 0.62)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.14, arches=[(xf, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.3, -0.32, 1.1, 1.51, sd, slope_f=0.19)
        B.side_window(P, -0.42, -0.95, 1.1, 1.52, sd)
        B.side_window(P, -1.03, -1.28, 1.12, 1.44, sd, slope_b=0.2)
        B.door(P, 0.66, -0.37, 0.42, 1.535, sd, lean=0.2, round_top=0.06)
        B.door(P, -0.37, -1.0, 0.42, 1.535, sd, round_top=0.06)
        B.side_line(P, [(-2.55, 0.8), (0.95, 0.82)], sd, "Chrome", w=0.011, n=6)        # baguette à mi-flanc (s'arrête avant l'arche)
        B.side_line(P, [(-1.02, 0.4), (-1.08, 0.6), (-1.3, 0.72), (-1.7, 0.72), (-1.92, 0.6), (-1.98, 0.4)], sd, "Noir", w=0.01, n=3)   # jupe
        top_y = 0.82
        flush_lamp(P, None, -2.755, 0.78, sd * 0.66, 0.08, 0.045, depth=0.035)                         # feux verticaux en bout d'aile
    xa = B.x_where_top(1.1, 0.2, 0.72); xb = B.x_where_top(1.52, 0.2, 0.72)
    B.top_window(P, xa, xb, 0.66, 0.6, round_=0.45)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.12, -1.75, -1.0); rb = B.x_where_top(1.55, -1.75, -1.0)
    B.top_window(P, ra, rb, 0.5, 0.42, round_=0.8, nx=6, nz=3)
    B.top_outline(P, [(-2.62, 0.0), (-2.58, 0.5), (-1.84, 0.62), (-1.78, 0.0)])
    B.top_outline(P, [(0.78, 0.0), (0.8, 0.58), (2.2, 0.5), (2.3, 0.0)])
    # calandre large à barres horizontales, phares cerclés à fleur en haut des ailes
    box(P, "Chrome", (2.36, 0.64, 0), (0.07, 0.26, 1.0))
    box(P, "Noir", (2.38, 0.64, 0), (0.06, 0.21, 0.94))
    for i in range(4):
        box(P, "Chrome", (2.405, 0.565 + i * 0.05, 0), (0.014, 0.014, 0.94))
    for sd in (1, -1):
        lamp(P, 2.31, 0.83, sd * 0.68, 0.105, 0.1)
    S.bumper(P, 2.47, 0.44, 0.96, h=0.12, d=0.08, wrap=0.24, sign=1, n=14)
    S.bumper(P, -2.8, 0.45, 0.94, h=0.12, d=0.08, wrap=0.24, sign=-1, n=14)
    for z in (0.32, -0.32):
        guard(P, 2.47, 0.44, z, 1.0, 0.22); guard(P, -2.8, 0.45, z, -1.0, 0.22)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Carrosserie", whitewall=True)


def hudson51():
    """Hudson Hornet 1951, berline quatre portes « step-down » : empattement 3,15 m (124 in), longueur 5,29 m,
    largeur 1,97 m, hauteur 1,53 m, voies 1,49 / 1,41 m, pneus 7.10-15 (Ø 0,71 m). Très basse, flancs pleins,
    dos qui plonge en semi-fastback vers une petite malle, roues arrière à demi cachées, pare-brise en deux glaces,
    calandre large barrée d'un gros jonc chromé avec le triangle Hudson, baguette sur toute la longueur."""
    xf, xr, tr, r = 1.6, -1.55, 0.73, 0.355
    keys = [(-2.66, 0.44, 0.76, 0.84, 0.72, 0.82, 0.0, 3.0, 4.0, 0.8),
            (-2.5, 0.38, 0.84, 0.94, 0.84, 0.92, 0.0, 3.5, 6.0, 0.86),
            (-2.2, 0.36, 0.88, 0.99, 0.88, 0.95, 0.0, 4.0, 7.0, 0.88),
            (-1.9, 0.34, 0.9, 1.1, 0.88, 0.95, 0.06, 3.6, 7.0, 0.8),
            (-1.5, 0.32, 0.9, 1.3, 0.88, 0.95, 0.12, 3.2, 7.0, 0.74),
            (-1.05, 0.3, 0.9, 1.47, 0.88, 0.95, 0.15, 3.2, 7.0, 0.72),
            (-0.6, 0.3, 0.9, 1.52, 0.88, 0.95, 0.15, 3.4, 7.0, 0.72),
            (0.18, 0.3, 0.9, 1.52, 0.88, 0.95, 0.15, 3.4, 7.0, 0.72),
            (0.46, 0.3, 0.9, 1.43, 0.88, 0.95, 0.14, 3.2, 7.0, 0.72),
            (0.84, 0.3, 0.9, 0.99, 0.88, 0.95, 0.0, 4.0, 7.0, 0.88),
            (2.1, 0.33, 0.86, 0.95, 0.88, 0.95, 0.0, 4.0, 7.0, 0.88),
            (2.4, 0.4, 0.78, 0.88, 0.8, 0.88, 0.0, 3.0, 4.0, 0.8),
            (2.47, 0.46, 0.7, 0.8, 0.66, 0.74, 0.0, 2.6, 2.6, 0.66)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.14, arches=[(xf, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.4, -0.28, 1.0, 1.39, sd, slope_f=0.24)
        B.side_window(P, -0.38, -0.95, 1.0, 1.4, sd)
        B.side_window(P, -1.03, -1.3, 1.02, 1.33, sd, slope_b=0.24)
        B.door(P, 0.8, -0.33, 0.36, 1.41, sd, lean=0.26, round_top=0.06)
        B.door(P, -0.33, -1.0, 0.36, 1.41, sd, round_top=0.06)
        B.side_line(P, [(-2.5, 0.87), (2.38, 0.86)], sd, "Chrome", w=0.011, n=6)      # baguette au-dessus des arches
        B.side_line(P, [(-1.0, 0.36), (-1.06, 0.58), (-1.3, 0.68), (-1.8, 0.68), (-2.04, 0.58), (-2.1, 0.36)], sd, "Noir", w=0.01, n=3)
        flush_lamp(P, None, -2.675, 0.7, sd * 0.68, 0.06, 0.06, depth=0.035)
    xa = B.x_where_top(1.02, 0.25, 0.84); xb = B.x_where_top(1.42, 0.25, 0.84)
    B.top_window(P, xa, xb, 0.66, 0.6, round_=0.45)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.08, -1.95, -1.0); rb = B.x_where_top(1.42, -1.95, -1.0)
    B.top_window(P, ra, rb, 0.52, 0.44, round_=0.8, nx=6, nz=3)
    B.top_outline(P, [(-2.55, 0.0), (-2.5, 0.5), (-2.0, 0.6), (-1.96, 0.0)])
    B.top_outline(P, [(0.9, 0.0), (0.92, 0.6), (2.3, 0.52), (2.38, 0.0)])
    # calandre : large ouverture à barres, gros jonc horizontal, triangle au centre ; phares aux angles
    box(P, "Chrome", (2.45, 0.58, 0), (0.06, 0.2, 1.1))
    box(P, "Noir", (2.47, 0.58, 0), (0.05, 0.15, 1.04))
    cyl(P, "Chrome", (2.49, 0.6, 0), 0.025, 1.0, "z", 8)
    Q = [np.array(v, float) for v in [(2.5, 0.5, -0.07), (2.5, 0.5, 0.07), (2.5, 0.68, 0.0)]]
    P.tri("Chrome", Q[0], Q[1], Q[2]); P.tri("Chrome", Q[0], Q[2], Q[1])
    for sd in (1, -1):
        lamp(P, 2.41, 0.77, sd * 0.68, 0.105, 0.1)
    S.bumper(P, 2.56, 0.42, 0.98, h=0.11, d=0.08, wrap=0.24, sign=1, n=14)
    S.bumper(P, -2.74, 0.42, 0.96, h=0.11, d=0.08, wrap=0.24, sign=-1, n=14)
    for z in (0.34, -0.34):
        guard(P, 2.56, 0.42, z, 1.0, 0.2); guard(P, -2.74, 0.42, z, -1.0, 0.2)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Carrosserie", whitewall=False)


def checker_a2():
    """Taxi Checker A2 / A4 (Chicago, 1947-50) : empattement ≈ 3,15 m (124 in ; certaines sources donnent 127 in),
    longueur ≈ 5,3 m et hauteur ≈ 1,75 m (estimées), pneus ≈ 7.00-15. Berline de l'après-guerre au dessin
    proche d'une DeSoto, haute de pavillon pour les passagers, ailes avant fondues dans les portières,
    ailes arrière bombées, calandre à barres horizontales, bande à damier sous la ceinture.
    Carrosserie = couleur de la compagnie, Carrosserie2 = toit ; « TAXI » et la pub sont ajoutés par le jeu."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.6, -1.55, 0.74, 0.365
    keys = [(-2.66, 0.56, 0.86, 0.94, 0.56, 0.62, 0.0, 2.6, 3.0),
            (-2.52, 0.46, 0.94, 1.04, 0.7, 0.76, 0.03, 3.0, 4.0),
            (-2.2, 0.42, 0.99, 1.1, 0.78, 0.82, 0.05, 3.2, 4.0),
            (-1.9, 0.42, 1.02, 1.18, 0.79, 0.83, 0.1, 3.2, 4.0),
            (-1.6, 0.42, 1.04, 1.52, 0.79, 0.83, 0.18, 3.2, 4.0),
            (-1.3, 0.42, 1.04, 1.72, 0.79, 0.83, 0.2, 3.4, 4.0),
            (-0.8, 0.42, 1.04, 1.76, 0.79, 0.83, 0.2, 3.6, 4.0),
            (0.2, 0.42, 1.04, 1.76, 0.79, 0.83, 0.2, 3.6, 4.0),
            (0.42, 0.42, 1.04, 1.7, 0.79, 0.83, 0.18, 3.4, 4.0),
            (0.74, 0.44, 1.02, 1.12, 0.72, 0.76, 0.06, 2.8, 4.0),
            (1.1, 0.46, 0.98, 1.1, 0.52, 0.56, 0.05, 2.6, 4.0),
            (2.1, 0.5, 0.92, 1.04, 0.48, 0.52, 0.05, 2.6, 4.0),
            (2.36, 0.54, 0.84, 0.95, 0.36, 0.4, 0.0, 2.4, 3.0),
            (2.42, 0.58, 0.78, 0.86, 0.24, 0.28, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.14)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-1.5 < x < 0.36 and B.P(x, u)[1] > 1.69) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, 0.34, -0.22, 1.13, 1.61, sd, slope_f=0.19)
        B.side_window(P, -0.32, -1.02, 1.13, 1.62, sd)                                  # grande glace arrière (passagers)
        B.side_window(P, -1.1, -1.42, 1.15, 1.53, sd, slope_b=0.18)
        B.door(P, 0.7, -0.27, 0.48, 1.65, sd, lean=0.2, round_top=0.06)
        B.door(P, -0.27, -1.06, 0.48, 1.65, sd, round_top=0.06)
        for i in range(20):                                                             # bande à damier sous la ceinture
            m = "Noir" if i % 2 == 0 else "Blanc"
            x0 = -2.3 + i * 0.13
            B.band(P, m, x0, x0 + 0.13, 0.93, 0.99, sd, nx=1, ny=1, off=0.01)
    xa = B.x_where_top(1.15, 0.42, 0.74); xb = B.x_where_top(1.68, 0.4, 0.74)
    B.top_window(P, xa, xb, 0.66, 0.6, round_=0.45)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.24, -2.0, -1.3); rb = B.x_where_top(1.66, -2.0, -1.3)
    B.top_window(P, ra, rb, 0.42, 0.36, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(-2.6, 0.0), (-2.56, 0.46), (-2.0, 0.58), (-1.94, 0.0)])
    B.center_line(P, "Chrome", 0.78, 2.4, 10, 0.01)
    # calandre large à barres horizontales entre les ailes
    box(P, "Carrosserie", (2.3, 0.6, 0), (0.3, 0.16, 1.0))
    box(P, "Chrome", (2.42, 0.66, 0), (0.05, 0.26, 0.86))
    box(P, "Noir", (2.44, 0.66, 0), (0.04, 0.21, 0.8))
    for i in range(5):
        box(P, "Chrome", (2.455, 0.57 + i * 0.045, 0), (0.012, 0.014, 0.8))
    FA = [(2.5, 0.62, 0.88), (2.2, 0.92, 0.94), (1.6, 1.0, 0.96), (1.05, 0.9, 0.94), (0.6, 0.66, 0.9), (0.3, 0.48, 0.86), (0.1, 0.43, 0.84)]
    FR = [(-0.98, 0.45, 0.88), (-1.16, 0.74, 0.92), (-1.55, 0.88, 0.94), (-1.98, 0.8, 0.92), (-2.36, 0.52, 0.86)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.3, board_y=0.43)
        fender(P, xr, r, sd, FR, 0.6, depth=0.32, board_y=0.43)
        top, zm, zo = fender_surface(FA, 0.46, 2.34)
        lamp(P, 2.34, top - 0.09, sd * zm, 0.105, 0.08)
        top, zm, zo = fender_surface(FR, 0.6, -2.2)
        flush_lamp(P, None, -2.2, top - 0.03, sd * zm, 0.08, 0.04, depth=0.04)
    box(P, "Carrosserie", (-0.44, 0.46, 0), (1.12, 0.08, 1.66))                            # bas de caisse entre les ailes
    S.bumper(P, 2.54, 0.47, 0.9, h=0.11, d=0.07, wrap=0.18, sign=1, n=12)
    S.bumper(P, -2.76, 0.47, 0.9, h=0.11, d=0.07, wrap=0.18, sign=-1, n=12)
    for z in (0.34, -0.34):
        guard(P, 2.54, 0.47, z, 1.0, 0.24); guard(P, -2.76, 0.47, z, -1.0, 0.24)
    brackets(P, 2.52, 0.47, (0.42, -0.42), 0.3, 1.0)
    brackets(P, -2.74, 0.47, (0.42, -0.42), 0.32, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Carrosserie")


def ford_f6(loaded_preview=True):
    """Camion Ford F-6 « Bonus-Built » 1948-50, plateau à ridelles : empattement ≈ 4,0 m (158 in, un des empattements
    proposés), longueur ≈ 6,5 m et hauteur de cabine ≈ 2,1 m (estimées), pneus 8.25-20 (Ø ≈ 1,0 m), roues arrière jumelées.
    Cabine haute et droite à pare-brise en deux glaces, capot haut et plat, grosses ailes avant bombées avec phares
    encastrés, grande calandre à barres horizontales, marchepieds, plateau à ridelles ajourées. « Chargement » = caisses."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 2.0, -2.0, 0.82, 0.5
    keys = [(-0.6, 1.0, 1.5, 1.92, 0.8, 0.84, 0.08, 3.6, 6.0),
            (-0.55, 0.98, 1.52, 2.06, 0.82, 0.86, 0.12, 3.6, 6.0),
            (-0.42, 0.98, 1.52, 2.12, 0.82, 0.86, 0.14, 3.8, 6.0),
            (0.34, 0.98, 1.52, 2.12, 0.82, 0.86, 0.14, 3.8, 6.0),
            (0.48, 0.98, 1.52, 2.07, 0.82, 0.86, 0.13, 3.6, 6.0),
            (0.66, 1.0, 1.52, 1.7, 0.76, 0.8, 0.06, 3.0, 6.0),
            (0.9, 1.04, 1.5, 1.68, 0.52, 0.56, 0.04, 3.0, 6.0),
            (2.36, 1.06, 1.48, 1.64, 0.5, 0.54, 0.04, 3.0, 6.0),
            (2.5, 1.06, 1.44, 1.58, 0.44, 0.48, 0.0, 2.8, 4.0),
            (2.56, 1.06, 1.4, 1.52, 0.38, 0.42, 0.0, 2.6, 3.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.4, -0.34, 1.6, 1.98, sd, slope_f=0.06)
        B.door(P, 0.6, -0.42, 1.02, 2.02, sd, lean=0.06, round_top=0.06)
        B.side_line(P, [(0.92, 1.46), (2.44, 1.42)], sd, "Chrome", w=0.009, n=3)
    xa = B.x_where_top(1.75, 0.48, 0.66); xb = B.x_where_top(2.02, 0.46, 0.66)
    B.top_window(P, xa, xb, 0.68, 0.64, round_=0.4)
    B.center_line(P, "Carrosserie", xa, xb, 6, 0.02)                                      # montant central du pare-brise
    ra = B.x_where_top(1.76, -0.61, -0.5); rb = B.x_where_top(1.98, -0.61, -0.45)
    B.top_window(P, ra, rb, 0.34, 0.34, round_=1.0, nx=3, nz=3, frame="Noir")
    B.top_outline(P, [(0.72, 0.0), (0.74, 0.44), (2.42, 0.4), (2.5, 0.0)])
    # grande calandre à barres horizontales sur une face pleine entre les ailes
    box(P, "Carrosserie", (2.44, 1.0, 0), (0.3, 0.5, 0.96))
    box(P, "Chrome", (2.585, 1.18, 0), (0.04, 0.5, 0.86))
    box(P, "Noir", (2.6, 1.18, 0), (0.03, 0.44, 0.8))
    for i in range(6):
        box(P, "Chrome", (2.615, 1.0 + i * 0.07, 0), (0.012, 0.022, 0.8))
    FA = [(2.74, 0.9, 0.95), (2.48, 1.3, 1.02), (2.0, 1.4, 1.04), (1.5, 1.28, 1.02), (1.05, 1.02, 0.98), (0.78, 0.84, 0.95)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.36, board_y=0.82)
        top, zm, zo = fender_surface(FA, 0.46, 2.56)
        lamp(P, 2.56, top - 0.12, sd * zm, 0.11, 0.1)
    running_board(P, 0.84, -0.5, 0.82, 0.82, 0.98)
    S.bumper(P, 2.82, 0.8, 0.98, h=0.12, d=0.06, wrap=0.04, sign=1, n=8)
    brackets(P, 2.78, 0.8, (0.4, -0.4), 0.3, 1.0)
    # longerons, plateau haut et ridelles à lattes ajourées (les montants s'arrêtent à la latte du haut)
    for z in (0.42, -0.42):
        box(P, "Noir", (-0.9, 0.94, z), (5.2, 0.16, 0.08))
    box(P, "Noir", (-2.0, 1.08, 0), (2.8, 0.12, 2.04))
    box(P, "Bois", (-2.0, 1.17, 0), (2.8, 0.06, 2.2))
    for sd in (1, -1):
        fender(P, xr, r, sd, [(-1.4, 1.14, 1.06), (-1.6, 1.15, 1.08), (-2.0, 1.15, 1.08), (-2.4, 1.15, 1.08), (-2.6, 1.14, 1.06)],
               0.55, depth=0.1, mat="Noir", board_y=1.0)
        for yy in (1.32, 1.54, 1.76, 1.98):
            box(P, "Bois", (-2.0, yy, sd * 1.08), (2.8, 0.11, 0.045))
        for x in (-3.36, -2.68, -2.0, -1.32, -0.64):
            box(P, "Noir", (x, 1.62, sd * 1.09), (0.07, 0.8, 0.055))
        taillamp(P, -3.42, 1.02, sd * 0.9, 0.05)
    for xx in (-3.38, -0.62):
        for yy in (1.32, 1.54, 1.76, 1.98):
            box(P, "Bois", (xx, yy, 0), (0.045, 0.11, 2.2))
    C = Part("Chargement")
    for x, z in [(-2.95, 0.5), (-2.95, -0.5), (-2.3, 0.5), (-2.3, -0.5), (-1.65, 0.5), (-1.65, -0.5), (-1.05, 0.5), (-1.05, -0.5)]:
        box(C, "Bois", (x, 1.48, z), (0.56, 0.56, 0.56))
        box(C, "Noir", (x, 1.48, z), (0.58, 0.04, 0.58))
    for x, z in [(-2.6, 0.0), (-1.95, 0.0), (-1.35, 0.0)]:
        box(C, "Bois", (x, 2.04, z), (0.56, 0.56, 0.56))
    global LAST
    LAST = B
    return [P, C] + [wheel("Roue_AVD", xf, tr, r, width=0.22, style="disque"), wheel("Roue_AVG", xf, -tr, r, width=0.22, style="disque"),
                     dual_wheel("Roue_ARD", xr, tr + 0.1, r, width=0.22, style="disque"), dual_wheel("Roue_ARG", xr, -tr - 0.1, r, width=0.22, style="disque")]


# ================================================================== semi-remorques de la distillerie (après la Prohibition)

def _keep_front(parts, xcut):
    """garde la cabine et le capot d'un camion (triangles entièrement devant xcut), jette plateau, ridelles et roues arrière."""
    P = parts[0]
    for m in list(P.tris):
        P.tris[m] = [t for t in P.tris[m] if min(v[0] for v in t) > xcut]
    return P, [w for w in parts[2:] if w.name in ("Roue_AVD", "Roue_AVG")]


def _tractor_rear(P, xc, xr, tr, r, fy, wdt):
    """châssis court du tracteur : longerons, sellette d'attelage, garde-boue plats et bavettes, réservoir sous la cabine."""
    for z in (0.42, -0.42):
        box(P, "Noir", ((xc + xr - 0.75) / 2, fy, z), (xc - xr + 0.75, 0.16, 0.08))
    box(P, "Noir", (xr - 0.75, fy - 0.02, 0), (0.08, 0.2, 0.92))
    box(P, "Noir", (xr + 0.08, fy + 0.14, 0), (0.95, 0.1, 0.94))                       # sellette
    cyl(P, "Chrome", (xr + 0.08, fy + 0.2, 0), 0.34, 0.03, "y", 16)
    for sd in (1, -1):
        box(P, "Noir", (xr, 2 * r + 0.07, sd * (tr + 0.08)), (2 * r + 0.18, 0.035, wdt))   # garde-boue plat sur les jumelées
        box(P, "Noir", (xr - r - 0.1, 0.62, sd * (tr + 0.08)), (0.04, 0.6, wdt - 0.04))           # bavette
        for k in (-1, 1):
            box(P, "Noir", (xr + k * (r - 0.05), fy + 0.08, sd * (tr - 0.1)), (0.05, 2 * r + 0.07 - fy - 0.08, 0.05))
    cyl(P, "Chrome", (xc - 0.42, fy - 0.12, 0.78), 0.2, 0.62, "x", 14)                  # réservoir côté droit
    box(P, "Noir", (xc - 0.42, fy - 0.12, 0.62), (0.5, 0.06, 0.12))


def _van_trailer(x0, length, y0, h, hw, r, axle_x, gear_x, ribs=9):
    """remorque fourgon à caisse rivetée (Carrosserie2 = la caisse, peinte aux couleurs de la distillerie)."""
    T = Part("Carrosserie")
    x1 = x0 - length
    xc = (x0 + x1) / 2
    box(T, "Carrosserie2", (xc, y0 + h / 2, 0), (length, h, 2 * hw))
    box(T, "Carrosserie2", (x0 + 0.02, y0 + h / 2, 0), (0.04, h - 0.1, 2 * hw - 0.12))     # face avant légèrement bombée
    box(T, "Chrome", (xc, y0 + h + 0.015, 0), (length + 0.03, 0.03, 2 * hw + 0.03))       # liseré de toit
    box(T, "Noir", (xc, y0 + 0.05, 0), (length + 0.02, 0.1, 2 * hw + 0.03))               # longrine basse
    for i in range(ribs + 1):                                                            # montants rivetés
        x = x0 - 0.06 - i * (length - 0.12) / ribs
        for sd in (1, -1):
            box(T, "Carrosserie2", (x, y0 + h / 2, sd * (hw + 0.01)), (0.05, h - 0.12, 0.02))
    # portes arrière à deux battants : joint, charnières, barres de fermeture, feux, pare-chocs
    box(T, "Noir", (x1 - 0.011, y0 + h / 2, 0), (0.02, h - 0.14, 0.025))
    for sd in (1, -1):
        for yy in (y0 + 0.4, y0 + h / 2, y0 + h - 0.4):
            box(T, "Chrome", (x1 - 0.015, yy, sd * (hw - 0.06)), (0.02, 0.07, 0.1))
        box(T, "Chrome", (x1 - 0.02, y0 + h / 2, sd * 0.16), (0.02, h - 0.5, 0.025))
        taillamp(T, x1 - 0.02, y0 - 0.06, sd * (hw - 0.18), 0.05)
        box(T, "Optiques", (x0 - 0.1, y0 + h - 0.06, sd * (hw + 0.02)), (0.06, 0.05, 0.02))   # feux de gabarit
        box(T, "Optiques", (x1 + 0.1, y0 + h - 0.06, sd * (hw + 0.02)), (0.06, 0.05, 0.02))
    box(T, "Noir", (x1 + 0.12, y0 - 0.3, 0), (0.1, 0.1, 2 * hw - 0.3))
    for sd in (1, -1):
        box(T, "Noir", (x1 + 0.12, y0 - 0.15, sd * (hw - 0.3)), (0.06, 0.25, 0.06))
    # châssis, pivot d'attelage, essieu arrière (garde-boue sous le plancher, bavettes) et béquilles relevées
    for z in (0.45, -0.45):
        box(T, "Noir", (xc, y0 - 0.1, z), (length - 0.3, 0.14, 0.09))
    box(T, "Noir", (x0 - 0.75, y0 - 0.06, 0), (1.1, 0.06, 1.2))
    for sd in (1, -1):
        box(T, "Noir", (axle_x, y0 - 0.05, sd * (hw - 0.3)), (2 * r + 0.3, 0.04, 0.62))
        box(T, "Noir", (axle_x - r - 0.18, (y0 - 0.05 + 0.3) / 2, sd * (hw - 0.3)), (0.04, y0 - 0.35, 0.56))   # bavette
        box(T, "Noir", (gear_x, (y0 - 0.1 + 0.32) / 2, sd * 0.72), (0.1, y0 - 0.1 - 0.32, 0.1))
        box(T, "Noir", (gear_x, 0.3, sd * 0.72), (0.26, 0.05, 0.26))
    box(T, "Noir", (gear_x, y0 - 0.4, 0), (0.06, 0.06, 1.44))
    trz = hw - 0.42
    return T, [dual_wheel("Roue_RRD", axle_x, trz + 0.1, r, width=0.2, style="disque"),
               dual_wheel("Roue_RRG", axle_x, -trz - 0.1, r, width=0.2, style="disque")]


def semi_aa():
    """Tracteur Ford AA et remorque fourgon de 7,3 m (24 ft, la longueur courante des années 30) : la cabine et le capot
    du camion « truck » du jeu, châssis raccourci à sellette d'attelage, roues arrière jumelées ; caisse rivetée haute de
    2,2 m sur un plancher à 1,1 m (hauteur totale ≈ 3,3 m), un essieu jumelé, béquilles relevées. Longueur ≈ 11,1 m."""
    P, front = _keep_front(ford_aa(), -0.55)
    xr, tr, r = -1.68, 0.74, 0.405
    _tractor_rear(P, -0.5, xr, tr, r, 0.74, 0.46)
    T, tw = _van_trailer(-0.9, 7.3, 1.12, 2.2, 1.15, r, -7.1, -2.4)
    P.merge(T)
    return [P] + front + [dual_wheel("Roue_ARD", xr, tr + 0.08, r, style="disque"), dual_wheel("Roue_ARG", xr, -tr - 0.08, r, style="disque")] + tw


def semi_f6():
    """Tracteur Ford F-6 (1948-50) et remorque fourgon de 8,5 m (28 ft) : cabine et capot du « truck50 » du jeu, empattement
    raccourci à ≈ 3,5 m pour la traction, sellette, jumelées ; caisse rivetée de 2,5 m sur un plancher à 1,3 m (≈ 3,8 m hors
    tout), un essieu jumelé. Longueur ≈ 12,4 m."""
    P, front = _keep_front(ford_f6(), -0.61)
    xr, tr, r = -1.5, 0.82, 0.5
    _tractor_rear(P, -0.58, xr, tr, r, 0.94, 0.52)
    T, tw = _van_trailer(-1.0, 8.5, 1.32, 2.5, 1.2, r, -8.2, -2.7, ribs=11)
    P.merge(T)
    return [P] + front + [dual_wheel("Roue_ARD", xr, tr + 0.1, r, width=0.22, style="disque"), dual_wheel("Roue_ARG", xr, -tr - 0.1, r, width=0.22, style="disque")] + tw


# ================================================================== Lot 4 : la collection d'avant-guerre du boss

def rolls_phantom2():
    """Rolls-Royce Phantom II (1929-35), Sedanca de Ville à la Barker : empattement 3,66 m (144 in), longueur 5,59 m (220 in),
    voie 1,52 m (60 in), roues de 21 in (Ø ≈ 0,86 m, estimé). Poste du chauffeur découvert devant un compartiment
    arrière fermé à custode pleine et compas de landau, haute calandre « Parthénon » à volets, deux roues de secours
    dans les ailes, malle sur porte-bagages. Carrosserie = caisse et ailes, Carrosserie2 = compartiment arrière et pavillon."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.95, -1.71, 0.76, 0.43
    keys = [(-2.36, 0.68, 1.18, 1.32, 0.62, 0.67, 0.04, 3.2, 5.0),
            (-2.3, 0.62, 1.22, 1.56, 0.69, 0.73, 0.08, 3.6, 6.0),
            (-2.18, 0.6, 1.24, 1.74, 0.71, 0.74, 0.12, 4.0, 6.0),
            (-1.95, 0.6, 1.24, 1.84, 0.71, 0.74, 0.14, 4.4, 6.0),
            (-0.3, 0.6, 1.24, 1.86, 0.71, 0.74, 0.14, 4.6, 6.0),
            (-0.1, 0.6, 1.24, 1.84, 0.71, 0.74, 0.13, 4.4, 6.0),
            (-0.03, 0.6, 1.24, 1.36, 0.71, 0.74, 0.06, 3.2, 6.0),            # cloison : poste du chauffeur découvert
            (0.55, 0.6, 1.24, 1.34, 0.7, 0.74, 0.05, 3.2, 6.0),
            (0.66, 0.62, 1.22, 1.36, 0.6, 0.64, 0.04, 3.0, 6.0),
            (0.86, 0.68, 1.18, 1.35, 0.46, 0.49, 0.0, 3.0, 8.0),
            (2.4, 0.72, 1.18, 1.34, 0.44, 0.47, 0.0, 3.0, 8.0),
            (2.45, 0.74, 1.16, 1.31, 0.4, 0.43, 0.0, 2.6, 6.0)]
    B = mk(keys, P, step=0.14)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-2.3 < x < -0.04 and B.P(x, u)[1] > 1.26) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, -0.2, -0.9, 1.36, 1.72, sd)                                    # glace de portière arrière
        B.side_line(P, [(-1.36, 1.4), (-1.42, 1.48), (-1.44, 1.56), (-1.42, 1.64), (-1.46, 1.71), (-1.54, 1.76)], sd, "Chrome", w=0.014, n=3)   # compas de landau
        B.door(P, -0.12, -1.0, 0.66, 1.78, sd, round_top=0.05)
        B.door(P, 0.58, 0.02, 0.66, 1.3, sd, round_top=0.04)                           # portière du chauffeur, basse
        B.side_line(P, [(-2.3, 1.27), (0.6, 1.27), (2.4, 1.26)], sd, "Chrome", w=0.01, n=4)
        B.side_line(P, [(0.86, 0.72), (0.86, 1.3)], sd, "Noir", w=0.01, n=2)
        for i in range(8):                                                              # persiennes du capot
            x = 1.5 + i * 0.1
            B.side_line(P, [(x, 0.9), (x, 1.14)], sd, "Noir", w=0.016, n=1)
    ra = B.x_where_top(1.5, -2.3, -2.0); rb = B.x_where_top(1.72, -2.3, -1.95)
    B.top_window(P, ra, rb, 0.24, 0.22, round_=1.0, nx=4, nz=3, frame="Noir")
    # poste du chauffeur : banquette de cuir, cloison vitrée, pare-brise droit à montants fins, volant à droite
    B.top_window(P, -0.02, 0.6, 0.62, 0.6, frame="Chrome", fill="Cuir", round_=1.0, uband=0.86)
    box(P, "Verre", (-0.045, 1.6, 0), (0.012, 0.42, 1.2))
    ell(P, "Cuir", (0.05, 1.33, 0), (0.07, 0.14, 0.56), 10, 4)                          # dossier de la banquette, contre la cloison
    windshield_slope(P, 0.64, 1.36, 0.62, 1.74, 0.62)
    for z in (0.63, -0.63):
        tube(P, "Chrome", [(0.65, 1.33, z), (0.62, 1.75, z)], 0.012, 6)
    cyl(P, "Noir", (0.42, 1.38, 0.32), 0.16, 0.025, "x", 12)
    B.center_line(P, "Chrome", 0.88, 2.42, 6, 0.008)
    # haute calandre « Parthénon » : coquille, volets verticaux, fronton, bouchon
    box(P, "Chrome", (2.49, 1.0, 0), (0.08, 0.7, 0.56))
    box(P, "Chrome", (2.49, 1.37, 0), (0.1, 0.04, 0.6))
    box(P, "Noir", (2.52, 0.99, 0), (0.04, 0.62, 0.48))
    for i in range(9):
        box(P, "Chrome", (2.535, 0.99, -0.2 + i * 0.05), (0.01, 0.6, 0.02))
    cyl(P, "Chrome", (2.47, 1.42, 0), 0.03, 0.06, "y", 8)
    FA = [(2.86, 0.8, 0.86), (2.62, 1.04, 0.94), (1.95, 1.12, 0.97), (1.55, 1.02, 0.96), (1.15, 0.84, 0.95), (0.8, 0.66, 0.94), (0.5, 0.6, 0.93)]
    FR = [(-1.12, 0.6, 0.93), (-1.32, 0.86, 0.95), (-1.71, 1.1, 0.97), (-2.1, 1.0, 0.95), (-2.42, 0.74, 0.88)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.2, board_y=0.6)
        fender(P, xr, r, sd, FR, 0.5, depth=0.2, board_y=0.6)
        sidemount(P, 1.12, 1.07, sd * 0.6, 0.43)
    fender_lamp(P, FR, -2.18, 0.5)
    running_board(P, 0.56, -1.18, 0.6, 0.72, 0.93)
    box(P, "Carrosserie", (2.56, 0.72, 0), (0.42, 0.04, 1.0))
    lamp_bar(P, 2.62, 1.0, 0.54, 0.7, 0.16)
    box(P, "Noir", (-2.55, 1.03, 0), (0.36, 0.48, 1.12))
    box(P, "Chrome", (-2.55, 1.22, 0), (0.37, 0.02, 1.13))
    box(P, "Noir", (-2.57, 0.78, 0), (0.42, 0.04, 1.04))
    for k in range(2):
        S.bumper(P, 2.95, 0.52 + k * 0.08, 0.9, h=0.045, d=0.035, wrap=0.03, sign=1, n=8)
        S.bumper(P, -2.9, 0.54 + k * 0.08, 0.88, h=0.045, d=0.035, wrap=0.03, sign=-1, n=8)
    brackets(P, 2.93, 0.56, (0.42, -0.42), 0.5, 1.0)
    brackets(P, -2.88, 0.58, (0.42, -0.42), 0.5, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.17)


def hispano_j12():
    """Hispano-Suiza J12 (1931-38), coupé à la Vanvooren : empattement 3,40 m (134 in), longueur ≈ 4,9 m,
    roues ≈ Ø 0,82 m (estimées). Capot démesuré pour le douze-cylindres, haute calandre à lames avec la cigogne sur
    le bouchon, habitacle court à deux glaces, dos plongeant vers une malle intégrée, roues de secours dans les ailes.
    Carrosserie = caisse, Carrosserie2 = ailes et marchepieds (deux tons)."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.88, -1.52, 0.74, 0.41
    keys = [(-2.48, 0.64, 0.98, 1.08, 0.5, 0.56, 0.0, 2.8, 3.0),
            (-2.36, 0.58, 1.06, 1.2, 0.64, 0.7, 0.04, 3.2, 4.0),
            (-2.1, 0.56, 1.12, 1.32, 0.7, 0.74, 0.08, 3.4, 5.0),
            (-1.75, 0.56, 1.14, 1.52, 0.71, 0.74, 0.14, 3.6, 5.0),
            (-1.35, 0.56, 1.15, 1.66, 0.71, 0.74, 0.16, 3.8, 5.0),
            (-0.6, 0.56, 1.15, 1.7, 0.71, 0.74, 0.16, 4.0, 5.0),
            (0.0, 0.56, 1.15, 1.7, 0.71, 0.74, 0.16, 4.0, 5.0),
            (0.12, 0.56, 1.15, 1.66, 0.71, 0.74, 0.15, 3.8, 5.0),
            (0.36, 0.58, 1.14, 1.27, 0.66, 0.7, 0.05, 3.0, 6.0),
            (0.56, 0.64, 1.1, 1.26, 0.45, 0.48, 0.0, 3.0, 8.0),
            (2.3, 0.68, 1.1, 1.25, 0.43, 0.46, 0.0, 3.0, 8.0),
            (2.35, 0.7, 1.08, 1.22, 0.39, 0.42, 0.0, 2.6, 6.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.02, -0.82, 1.24, 1.6, sd, slope_f=0.1)                       # glace de portière
        B.side_window(P, -0.92, -1.36, 1.26, 1.54, sd, slope_b=0.24)                    # custode qui suit le dos
        B.door(P, 0.3, -0.88, 0.62, 1.63, sd, lean=0.1, round_top=0.05)
        B.side_line(P, [(-2.36, 1.18), (0.36, 1.18), (2.3, 1.16)], sd, "Chrome", w=0.01, n=4)
        B.side_line(P, [(0.56, 0.68), (0.56, 1.22)], sd, "Noir", w=0.01, n=2)
        for i in range(10):
            x = 1.35 + i * 0.09
            B.side_line(P, [(x, 0.82), (x, 1.06)], sd, "Noir", w=0.014, n=1)
    xa = B.x_where_top(1.3, 0.1, 0.36); xb = B.x_where_top(1.64, 0.05, 0.36)
    B.top_window(P, xa, xb, 0.62, 0.58, round_=0.35)
    B.center_line(P, "Chrome", xa, xb, 6, 0.01)
    ra = B.x_where_top(1.36, -2.2, -1.5); rb = B.x_where_top(1.6, -2.2, -1.4)
    B.top_window(P, ra, rb, 0.3, 0.26, round_=1.0, nx=4, nz=3, frame="Chrome")
    B.top_outline(P, [(-2.44, 0.0), (-2.4, 0.4), (-1.98, 0.56), (-1.92, 0.0)])
    B.center_line(P, "Chrome", 0.58, 2.32, 6, 0.008)
    # haute calandre à lames, bouchon et cigogne posée dessus
    box(P, "Chrome", (2.4, 0.97, 0), (0.08, 0.62, 0.52))
    ell(P, "Chrome", (2.4, 1.28, 0), (0.04, 0.035, 0.26), 10, 3)
    box(P, "Noir", (2.43, 0.96, 0), (0.04, 0.56, 0.44))
    for i in range(11):
        box(P, "Chrome", (2.445, 0.96, -0.2 + i * 0.04), (0.01, 0.54, 0.014))
    cyl(P, "Chrome", (2.38, 1.32, 0), 0.03, 0.05, "y", 8)
    ell(P, "Chrome", (2.38, 1.39, 0), (0.07, 0.025, 0.012), 8, 3)                       # cigogne en vol, ailes à plat
    FA = [(2.72, 0.76, 0.86), (2.48, 1.0, 0.93), (1.88, 1.08, 0.95), (1.5, 0.98, 0.945), (1.1, 0.8, 0.94), (0.72, 0.64, 0.93), (0.45, 0.59, 0.92)]
    FR = [(-0.98, 0.59, 0.92), (-1.16, 0.84, 0.94), (-1.52, 1.07, 0.95), (-1.9, 0.98, 0.94), (-2.22, 0.72, 0.88)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.46, depth=0.2, mat="Carrosserie2", board_y=0.59)
        fender(P, xr, r, sd, FR, 0.5, depth=0.2, mat="Carrosserie2", board_y=0.59)
        sidemount(P, 0.96, 1.03, sd * 0.6, 0.41, cover="Carrosserie2")
    fender_lamp(P, FR, -2.0, 0.5)
    running_board(P, 0.5, -1.04, 0.59, 0.72, 0.92, edge="Carrosserie2")
    box(P, "Carrosserie2", (2.46, 0.7, 0), (0.42, 0.04, 0.98))
    lamp_bar(P, 2.52, 0.98, 0.52, 0.68, 0.16)
    for k in range(2):
        S.bumper(P, 2.84, 0.5 + k * 0.08, 0.88, h=0.045, d=0.035, wrap=0.03, sign=1, n=8)
        S.bumper(P, -2.62, 0.52 + k * 0.08, 0.86, h=0.045, d=0.035, wrap=0.03, sign=-1, n=8)
    brackets(P, 2.82, 0.54, (0.42, -0.42), 0.5, 1.0)
    brackets(P, -2.6, 0.56, (0.42, -0.42), 0.3, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.17, whitewall=True)


def delahaye135m():
    """Delahaye 135 M (1937), cabriolet à la Figoni & Falaschi, capote repliée : empattement 2,95 m (116 in),
    voies 1,38 / 1,49 m, longueur ≈ 4,5 m, hauteur ≈ 1,54 m (capote levée). Ailes enveloppantes qui filent de la calandre
    jusqu'à la portière, ailes arrière à jupes, calandre étroite à barreaux, phares carénés dans les ailes,
    pare-brise bas incliné. Carrosserie = caisse, Carrosserie2 = ailes (deux tons à la française)."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.5, -1.45, 0.71, 0.37
    keys = [(-2.3, 0.6, 0.86, 0.94, 0.4, 0.48, 0.0, 2.6, 3.0),
            (-2.16, 0.52, 0.94, 1.03, 0.6, 0.66, 0.03, 3.0, 4.0),
            (-1.8, 0.48, 0.99, 1.09, 0.68, 0.72, 0.05, 3.4, 5.0),
            (-0.2, 0.48, 1.0, 1.1, 0.7, 0.74, 0.05, 3.6, 6.0),
            (0.05, 0.5, 1.0, 1.13, 0.66, 0.7, 0.04, 3.2, 6.0),
            (0.3, 0.54, 0.98, 1.12, 0.46, 0.49, 0.0, 3.0, 7.0),
            (1.9, 0.6, 0.94, 1.06, 0.36, 0.4, 0.0, 2.8, 6.0),
            (2.08, 0.64, 0.88, 0.98, 0.26, 0.3, 0.0, 2.4, 4.0),
            (2.14, 0.66, 0.84, 0.92, 0.16, 0.2, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.14)
    B.top_window(P, 0.0, -1.15, 0.6, 0.6, frame="Chrome", fill="Cuir", round_=1.0)
    ell(P, "Cuir", (-1.0, 1.12, 0), (0.07, 0.12, 0.56), 10, 4)                           # dossier, à demi dans l'habitacle
    cyl(P, "Noir", (-0.25, 1.15, -0.3), 0.14, 0.025, "x", 12)
    ell(P, "Toile", (-1.28, 1.1, 0), (0.15, 0.07, 0.58), 10, 4)                          # capote repliée, à demi dans son logement
    windshield_slope(P, 0.06, 1.12, -0.1, 1.4, 0.6)
    for z in (0.61, -0.61):
        tube(P, "Chrome", [(0.07, 1.09, z), (-0.11, 1.41, z)], 0.012, 6)
    for sd in (1, -1):
        B.door(P, 0.04, -0.9, 0.56, 1.06, sd, round_top=0.05)
        B.side_line(P, [(-2.16, 1.0), (0.05, 1.01), (2.0, 0.95)], sd, "Chrome", w=0.009, n=4)
    B.top_outline(P, [(-2.22, 0.0), (-2.18, 0.36), (-1.55, 0.5), (-1.5, 0.0)])
    B.center_line(P, "Chrome", 0.32, 2.12, 8, 0.009)
    # calandre étroite à barreaux, en proue ; phares carénés dans le nez des ailes
    tapered_grille(P, 2.12, 0.58, 0.9, 0.12, 0.16, bars=7, d=0.08)
    FA = [(2.24, 0.62, 0.8), (2.0, 0.92, 0.9), (1.5, 1.0, 0.92), (1.0, 0.92, 0.91), (0.55, 0.74, 0.88), (0.12, 0.58, 0.84), (-0.2, 0.52, 0.8)]
    FR = [(-0.9, 0.52, 0.84), (-1.08, 0.78, 0.9), (-1.45, 0.94, 0.92), (-1.9, 0.86, 0.9), (-2.25, 0.6, 0.82)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.4, depth=0.34, mat="Carrosserie2", board_y=0.5)
        fender(P, xr, r, sd, FR, 0.5, depth=0.4, mat="Carrosserie2", board_y=0.5, skirt=True)
        top, zm, zo = fender_surface(FA, 0.4, 2.02)
        lamp(P, 2.02, top - 0.08, sd * zm, 0.09, 0.08)
        top, zm, zo = fender_surface(FR, 0.5, -2.05)
        flush_lamp(P, None, -2.05, top - 0.03, sd * zm, 0.07, 0.035, depth=0.035)
        B.side_line(P, [(-0.2, 0.62), (-0.85, 0.62)], sd, "Chrome", w=0.01, n=2)          # jonc entre les ailes
    skirt_panel(P, FR, 0.5, -1.0, -1.92, 0.5, mat="Carrosserie2", depth=0.4, board_y=0.5)
    box(P, "Carrosserie2", (-0.5, 0.52, 0), (0.8, 0.08, 1.5))
    S.bumper(P, 2.3, 0.5, 0.78, h=0.06, d=0.045, wrap=0.12, sign=1, n=10)
    S.bumper(P, -2.38, 0.52, 0.76, h=0.06, d=0.045, wrap=0.12, sign=-1, n=10)
    for z in (0.28, -0.28):
        guard(P, 2.3, 0.5, z, 1.0, 0.16); guard(P, -2.38, 0.52, z, -1.0, 0.16)
    brackets(P, 2.28, 0.5, (0.36, -0.36), 0.3, 1.0)
    brackets(P, -2.36, 0.52, (0.36, -0.36), 0.25, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.16, whitewall=True)


def talbot_teardrop():
    """Talbot-Lago T150-C SS, coupé « Goutte d'eau » de Figoni & Falaschi (1937-39) : empattement 2,65 m, longueur 4,37 m,
    largeur ≈ 1,6 m, voies 1,42 / 1,49 m, pneus 6.00-18 (Ø 0,75 m), hauteur ≈ 1,38 m (estimée). Ailes en gouttes
    enveloppantes avec jupes à l'avant comme à l'arrière, dos en goutte d'eau, pare-brise en V, petites glaces ovales,
    calandre haute et étroite, phares carénés au pied de la calandre, joncs chromés le long des ailes."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.32, -1.33, 0.72, 0.37
    keys = [(-2.28, 0.6, 0.72, 0.8, 0.22, 0.28, 0.0, 2.4, 2.6),
            (-2.15, 0.52, 0.82, 0.92, 0.44, 0.5, 0.02, 2.6, 3.0),
            (-1.85, 0.48, 0.9, 1.06, 0.58, 0.62, 0.06, 2.8, 4.0),
            (-1.45, 0.46, 0.94, 1.22, 0.62, 0.66, 0.12, 3.0, 4.0),
            (-1.0, 0.46, 0.96, 1.35, 0.63, 0.67, 0.18, 3.0, 4.0),
            (-0.5, 0.46, 0.96, 1.38, 0.63, 0.67, 0.2, 3.0, 4.0),
            (-0.2, 0.46, 0.96, 1.36, 0.63, 0.67, 0.2, 3.0, 4.0),
            (0.05, 0.48, 0.95, 1.22, 0.6, 0.64, 0.14, 2.8, 4.0),
            (0.32, 0.52, 0.93, 1.04, 0.44, 0.47, 0.03, 2.8, 5.0),
            (1.6, 0.58, 0.88, 1.0, 0.34, 0.37, 0.02, 2.6, 5.0),
            (1.95, 0.62, 0.8, 0.9, 0.22, 0.26, 0.0, 2.4, 3.0),
            (2.02, 0.64, 0.76, 0.84, 0.12, 0.16, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.12)
    for sd in (1, -1):
        B.side_window(P, -0.08, -0.62, 1.0, 1.28, sd, slope_f=0.14)                    # glace de portière
        B.side_window(P, -0.72, -1.12, 1.01, 1.24, sd, slope_b=0.22)                    # custode ovale
        B.door(P, 0.22, -0.68, 0.52, 1.31, sd, lean=0.14, round_top=0.08)
    xa = B.x_where_top(1.06, -0.2, 0.32); xb = B.x_where_top(1.33, -0.3, 0.32)
    B.top_window(P, xa, xb, 0.55, 0.5, round_=0.5)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)                                         # pare-brise en V
    ra = B.x_where_top(1.06, -1.95, -1.0); rb = B.x_where_top(1.28, -1.95, -1.0)
    B.top_window(P, ra, rb, 0.2, 0.16, round_=1.0, nx=4, nz=3, frame="Chrome")
    B.center_line(P, "Chrome", 0.34, 1.98, 8, 0.009)
    for i in range(4):                                                                  # ouïes du capot, sur le dessus
        x = 1.05 + i * 0.12
        for s2 in (1, -1):
            B.side_line(P, [(x, 0.94), (x + 0.08, 0.95)], s2, "Chrome", w=0.008, n=1)
    # calandre haute et étroite en pointe, phares carénés de part et d'autre
    tapered_grille(P, 2.0, 0.6, 0.88, 0.08, 0.12, bars=5, d=0.08)
    FA = [(2.12, 0.6, 0.78), (1.85, 0.88, 0.86), (1.32, 0.98, 0.9), (0.85, 0.9, 0.89), (0.4, 0.72, 0.86), (0.05, 0.56, 0.8)]
    FR = [(-0.78, 0.54, 0.82), (-0.98, 0.8, 0.88), (-1.33, 0.95, 0.9), (-1.75, 0.86, 0.88), (-2.14, 0.56, 0.78)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.34, depth=0.38, board_y=0.5, skirt=True)
        fender(P, xr, r, sd, FR, 0.46, depth=0.42, board_y=0.5, skirt=True)
        top, zm, zo = fender_surface(FA, 0.34, 1.95)
        lamp(P, 1.95, top - 0.1, sd * (zm - 0.06), 0.08, 0.08)
        top, zm, zo = fender_surface(FR, 0.46, -1.95)
        flush_lamp(P, None, -1.95, top - 0.03, sd * zm, 0.06, 0.03, depth=0.035)
        B.side_line(P, [(0.05, 0.6), (-0.78, 0.6)], sd, "Chrome", w=0.009, n=2)
    skirt_panel(P, FA, 0.34, 1.62, 0.88, 0.52, depth=0.38, board_y=0.5)                                            # les jupes avant laissent braquer la roue
    skirt_panel(P, FR, 0.46, -0.94, -1.78, 0.48, depth=0.42, board_y=0.5)
    for ctrl, zin, xa_, xb_ in ((FA, 0.34, 1.9, 0.35), (FR, 0.46, -0.85, -2.0)):          # joncs chromés le long des ailes
        pts = []
        for i in range(9):
            x = xa_ + (xb_ - xa_) * i / 8
            top, zm, zo = fender_surface(ctrl, zin, x)
            pts.append((x, top - 0.14, zo - 0.01))
        for s2 in (1, -1):
            for (xa2, ya2, za2), (xb2, yb2, zb2) in zip(pts, pts[1:]):
                q = [np.array([xa2, ya2 - 0.008, s2 * za2]), np.array([xb2, yb2 - 0.008, s2 * zb2]),
                     np.array([xb2, yb2 + 0.008, s2 * zb2]), np.array([xa2, ya2 + 0.008, s2 * za2])]
                P.quad("Chrome", *(q if s2 > 0 else q[::-1]))
    box(P, "Carrosserie", (-0.36, 0.5, 0), (0.86, 0.08, 1.48))
    S.bumper(P, 2.16, 0.48, 0.72, h=0.05, d=0.04, wrap=0.14, sign=1, n=10)
    S.bumper(P, -2.28, 0.5, 0.7, h=0.05, d=0.04, wrap=0.14, sign=-1, n=10)
    brackets(P, 2.14, 0.48, (0.3, -0.3), 0.25, 1.0)
    brackets(P, -2.26, 0.5, (0.3, -0.3), 0.2, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.15)


def bmw327_cab():
    """BMW 327 Cabriolet (1937-41), capote repliée : empattement 2,75 m, longueur 4,50 m, largeur 1,60 m,
    hauteur 1,42 m (capote levée), voies 1,30 m, pneus 5.50-16 (Ø 0,69 m). Long capot fin, double calandre haute et
    étroite en pointe, phares carénés dans les ailes, ailes avant qui se fondent dans les portières (pas de marchepied),
    ailes arrière à demi-jupes, capote repliée claire. Carrosserie = caisse, Carrosserie2 = capote."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.37, -1.38, 0.65, 0.345
    keys = [(-2.3, 0.56, 0.8, 0.88, 0.36, 0.44, 0.0, 2.6, 3.0),
            (-2.16, 0.48, 0.88, 0.98, 0.56, 0.62, 0.03, 3.0, 4.0),
            (-1.8, 0.44, 0.94, 1.04, 0.64, 0.68, 0.05, 3.4, 5.0),
            (-0.2, 0.44, 0.96, 1.06, 0.66, 0.7, 0.05, 3.6, 6.0),
            (0.05, 0.46, 0.96, 1.09, 0.62, 0.66, 0.04, 3.2, 6.0),
            (0.3, 0.5, 0.94, 1.07, 0.42, 0.45, 0.0, 3.0, 7.0),
            (1.85, 0.56, 0.88, 1.0, 0.32, 0.35, 0.0, 2.8, 6.0),
            (2.04, 0.6, 0.82, 0.92, 0.22, 0.26, 0.0, 2.4, 4.0),
            (2.1, 0.62, 0.78, 0.86, 0.12, 0.16, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.13)
    B.top_window(P, 0.0, -1.2, 0.56, 0.56, frame="Chrome", fill="Cuir", round_=1.0)
    ell(P, "Cuir", (-1.02, 1.08, 0), (0.07, 0.11, 0.51), 10, 4)
    cyl(P, "Noir", (-0.25, 1.11, -0.28), 0.13, 0.025, "x", 12)
    ell(P, "Carrosserie2", (-1.32, 1.06, 0), (0.17, 0.08, 0.56), 10, 4)                  # capote repliée claire
    windshield_slope(P, 0.06, 1.08, -0.06, 1.36, 0.56)
    for z in (0.57, -0.57):
        tube(P, "Chrome", [(0.07, 1.05, z), (-0.07, 1.37, z)], 0.012, 6)
    for sd in (1, -1):
        B.door(P, 0.04, -0.92, 0.5, 1.02, sd, round_top=0.05)
        B.side_line(P, [(-2.16, 0.95), (0.05, 0.97), (1.95, 0.9)], sd, "Chrome", w=0.009, n=4)
        for i in range(4):
            x = 1.2 + i * 0.1
            B.side_line(P, [(x, 0.74), (x, 0.88)], sd, "Chrome", w=0.008, n=1)
    B.top_outline(P, [(-2.22, 0.0), (-2.18, 0.34), (-1.6, 0.46), (-1.56, 0.0)])
    B.center_line(P, "Chrome", 0.32, 2.08, 8, 0.009)
    # double calandre BMW haute et étroite, sur la proue
    for s2 in (1, -1):
        zc = s2 * 0.085
        for mat, inset, dx in (("Chrome", 0.0, 0.0), ("Noir", 0.016, 0.008)):
            Q = [np.array(v, float) for v in [(2.14 + dx, 0.57 + inset, zc - s2 * (0.06 - inset)), (2.14 + dx, 0.57 + inset, zc + s2 * (0.06 - inset)),
                                               (2.075 + dx, 0.87 - inset, zc + s2 * (0.05 - inset)), (2.075 + dx, 0.87 - inset, zc - s2 * (0.05 - inset))]]
            P.quad(mat, *(Q if s2 > 0 else Q[::-1]))
        for k in range(3):                                                              # barreaux verticaux des haricots
            t = (k + 1) / 4
            a = np.array([2.155, 0.59, zc + s2 * (-0.044 + 0.088 * t)]); b = np.array([2.09, 0.85, zc + s2 * (-0.034 + 0.068 * t)])
            P.quad("Chrome", a - [0, 0, 0.005], a + [0, 0, 0.005], b + [0, 0, 0.005], b - [0, 0, 0.005])
    FA = [(2.18, 0.6, 0.74), (1.95, 0.86, 0.8), (1.37, 0.94, 0.82), (0.9, 0.86, 0.81), (0.45, 0.7, 0.79), (0.08, 0.54, 0.76), (-0.15, 0.48, 0.73)]
    FR = [(-0.86, 0.48, 0.76), (-1.04, 0.74, 0.8), (-1.38, 0.88, 0.82), (-1.8, 0.8, 0.8), (-2.15, 0.56, 0.74)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.34, depth=0.3, board_y=0.46)
        fender(P, xr, r, sd, FR, 0.46, depth=0.34, board_y=0.46, skirt=True)
        top, zm, zo = fender_surface(FA, 0.34, 1.98)
        lamp(P, 1.98, top - 0.08, sd * zm, 0.085, 0.08)
        top, zm, zo = fender_surface(FR, 0.46, -1.98)
        flush_lamp(P, None, -1.98, top - 0.03, sd * zm, 0.06, 0.03, depth=0.035)
    skirt_panel(P, FR, 0.46, -0.98, -1.74, 0.5, depth=0.34, board_y=0.46)
    box(P, "Carrosserie", (-0.5, 0.48, 0), (0.74, 0.08, 1.38))
    S.bumper(P, 2.24, 0.48, 0.7, h=0.05, d=0.04, wrap=0.12, sign=1, n=10)
    S.bumper(P, -2.36, 0.5, 0.68, h=0.05, d=0.04, wrap=0.12, sign=-1, n=10)
    for z in (0.26, -0.26):
        guard(P, 2.24, 0.48, z, 1.0, 0.14); guard(P, -2.36, 0.5, z, -1.0, 0.14)
    brackets(P, 2.22, 0.48, (0.32, -0.32), 0.25, 1.0)
    brackets(P, -2.34, 0.5, (0.32, -0.32), 0.2, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.14, hub="Carrosserie")


# ================================================================== Lot 6 : l'Europe et les sportives d'après-guerre (1946-52)
# Garage de la villa (onglet Suisse), recel et collection du boss. Mêmes règles : ailes en courbe continue,
# phares et feux posés sur la tôle, vitres collées au maillage, pas de pièce qui dépasse.

def surf_x(B, y, z, x_in, x_out):
    """x où la caisse, à la hauteur y, a pour demi-largeur |z| : entre x_in (dedans) et x_out (dehors)."""
    def inside(x):
        if x <= B.xs[0] or x >= B.xs[-1]:
            return False
        yb, belt, yt = B.prm(x)[:3]
        if y <= yb + 0.005 or y >= yt - 0.005:
            return False
        return B.P(x, B.u_of_y(x, y))[2] > abs(z)
    a, b = x_in, x_out
    for _ in range(26):
        m = (a + b) / 2
        if inside(m):
            a = m
        else:
            b = m
    return (a + b) / 2


def nose_lamp(P, B, y, z, x_in, x_out, r, depth=0.06, sign=1.0):
    """phare (sign +1) ou feu (sign -1) enfoncé à moitié dans le nez ou la poupe de la caisse."""
    x = surf_x(B, y, z, x_in, x_out)
    if sign > 0:
        lamp(P, x - depth * 0.3, y, z, r, depth)
    else:
        flush_lamp(P, None, x + 0.008, y, z, r, r * 0.7, depth=0.03)


def oval_grille(P, x, y, hz, hy, bars_z=7, bars_y=3, depth=0.05):
    """calandre ovale en grille à œufs : cerclage chromé, fond noir, barreaux croisés."""
    ell(P, "Chrome", (x, y, 0), (depth, hy + 0.018, hz + 0.018), 16, 6)
    ell(P, "Noir", (x + 0.012, y, 0), (depth, hy, hz), 16, 6)
    for i in range(bars_z):
        zz = -hz + 2 * hz * (i + 0.5) / bars_z
        h = hy * math.sqrt(max(0.0, 1 - (zz / hz) ** 2)) * 0.92
        box(P, "Chrome", (x + depth * 0.9, y, zz), (0.012, 2 * h, 0.008))
    for j in range(bars_y):
        yy = -hy + 2 * hy * (j + 0.5) / bars_y
        w = hz * math.sqrt(max(0.0, 1 - (yy / hy) ** 2)) * 0.92
        box(P, "Chrome", (x + depth * 0.9, y + yy, 0), (0.012, 0.008, 2 * w))


def cockpit(P, B, x0, x1, hw, seat_x, seat_y, seat_hw, top_x=None, top_mat="Toile", top_y=None):
    """habitacle ouvert : bac en cuir collé au dessus de la caisse, dossiers, capote repliée à demi dans son logement."""
    B.top_window(P, x0, x1, hw, hw, frame="Chrome", fill="Cuir", round_=1.0)
    ell(P, "Cuir", (seat_x, seat_y, 0), (0.07, 0.11, seat_hw), 10, 4)
    cyl(P, "Noir", (x0 - 0.3, seat_y + 0.02, -0.3 * hw / 0.6), 0.13, 0.025, "x", 12)        # volant à gauche
    if top_x is not None:
        ell(P, top_mat, (top_x, top_y, 0), (0.16, 0.075, seat_hw * 1.05), 10, 4)


def silverwraith():
    """Rolls-Royce Silver Wraith (1946), limousine de voyage Hooper : empattement 3,23 m (127 in), longueur 5,30 m,
    largeur 1,85 m, hauteur 1,83 m, voies 1,47 / 1,52 m, pneus 6.50-17 (Ø 0,76 m). Haute calandre « Parthénon »
    et Spirit of Ecstasy, phares carénés dans le nez des ailes, longues ailes avant qui descendent jusqu'au court
    marchepied, ailes arrière en goutte, six glaces, pavillon carré à petite lunette, malle intégrée."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.66, -1.566, 0.75, 0.38
    keys = [(-2.56, 0.64, 0.98, 1.06, 0.56, 0.64, 0.0, 2.6, 3.0),
            (-2.44, 0.54, 1.04, 1.16, 0.7, 0.75, 0.03, 3.0, 4.0),
            (-2.12, 0.5, 1.08, 1.26, 0.76, 0.8, 0.05, 3.2, 4.0),
            (-1.86, 0.5, 1.1, 1.4, 0.78, 0.81, 0.1, 3.2, 4.0),
            (-1.64, 0.5, 1.1, 1.66, 0.78, 0.81, 0.15, 3.4, 4.0),
            (-1.38, 0.5, 1.1, 1.8, 0.78, 0.81, 0.17, 3.6, 4.0),
            (-0.5, 0.5, 1.1, 1.83, 0.78, 0.81, 0.17, 3.8, 4.0),
            (0.22, 0.5, 1.1, 1.82, 0.78, 0.81, 0.17, 3.8, 4.0),
            (0.42, 0.5, 1.1, 1.74, 0.78, 0.81, 0.16, 3.6, 4.0),
            (0.74, 0.54, 1.1, 1.29, 0.68, 0.72, 0.05, 3.0, 5.0),
            (0.98, 0.6, 1.1, 1.27, 0.48, 0.52, 0.02, 3.0, 6.0),
            (2.3, 0.64, 1.12, 1.25, 0.44, 0.48, 0.02, 3.0, 6.0),
            (2.4, 0.66, 1.1, 1.22, 0.38, 0.42, 0.0, 2.8, 5.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.36, -0.36, 1.18, 1.66, sd, slope_f=0.14)                     # portière avant
        B.side_window(P, -0.46, -1.12, 1.18, 1.68, sd)                                   # portière arrière
        B.side_window(P, -1.2, -1.5, 1.2, 1.6, sd, slope_b=0.16)                         # custode
        B.door(P, 0.5, -0.41, 0.56, 1.73, sd, lean=0.2, round_top=0.06)
        B.door(P, -0.41, -1.16, 0.56, 1.73, sd, round_top=0.06)
        B.side_line(P, [(-2.44, 1.1), (0.74, 1.1)], sd, "Chrome", w=0.009, n=4)          # filet de ceinture
        B.side_line(P, [(0.98, 0.72), (0.98, 1.2)], sd, "Noir", w=0.01, n=2)              # joint du capot
    xa = B.x_where_top(1.32, 0.42, 0.74); xb = B.x_where_top(1.7, 0.42, 0.74)
    B.top_window(P, xa, xb, 0.66, 0.62, round_=0.4)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)                                         # pare-brise en deux glaces
    ra = B.x_where_top(1.5, -1.86, -1.38); rb = B.x_where_top(1.7, -1.86, -1.38)
    B.top_window(P, ra, rb, 0.26, 0.24, round_=1.0, nx=4, nz=3)                          # petite lunette de limousine
    B.top_outline(P, [(-2.5, 0.0), (-2.46, 0.44), (-1.92, 0.58), (-1.88, 0.0)])          # couvercle de malle
    B.center_line(P, "Noir", 1.0, 2.3, 8, 0.008)                                        # capot à charnière centrale
    # calandre Parthénon : coquille chromée, volets verticaux, mascotte
    box(P, "Chrome", (2.46, 0.95, 0), (0.12, 0.6, 0.48))
    box(P, "Noir", (2.5, 0.93, 0), (0.06, 0.52, 0.4))
    for i in range(9):
        box(P, "Chrome", (2.53, 0.93, -0.16 + i * 0.04), (0.012, 0.5, 0.012))
    box(P, "Chrome", (2.45, 1.27, 0), (0.16, 0.05, 0.5))
    cyl(P, "Chrome", (2.45, 1.32, 0), 0.025, 0.06, "y", 8)
    ell(P, "Chrome", (2.44, 1.38, 0), (0.06, 0.045, 0.012), 8, 4)
    FA = [(2.55, 0.7, 0.86), (2.5, 0.92, 0.9), (2.3, 1.02, 0.92), (1.66, 1.08, 0.93), (1.1, 0.98, 0.92), (0.66, 0.72, 0.9), (0.42, 0.56, 0.88)]
    FR = [(-0.98, 0.54, 0.88), (-1.18, 0.82, 0.92), (-1.56, 0.98, 0.93), (-2.0, 0.9, 0.9), (-2.44, 0.6, 0.84)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.42, depth=0.32, board_y=0.52)
        fender(P, xr, r, sd, FR, 0.6, depth=0.32, board_y=0.52)
        top, zm, zo = fender_surface(FA, 0.42, 2.47)
        lamp(P, 2.47, top - 0.14, sd * zm, 0.12, 0.08)
        top, zm, zo = fender_surface(FR, 0.6, -2.3)
        flush_lamp(P, None, -2.3, top - 0.04, sd * zm, 0.07, 0.045, depth=0.04)
    skirt_panel(P, FA, 0.42, 1.2, 0.44, 0.52, depth=0.32, board_y=0.52)                 # l'aile descend pleine jusqu'au marchepied
    running_board(P, 0.48, -1.02, 0.52, 0.74, 0.9)
    S.bumper(P, 2.6, 0.52, 0.86, h=0.1, d=0.06, wrap=0.14, sign=1, n=12)
    S.bumper(P, -2.58, 0.54, 0.84, h=0.1, d=0.06, wrap=0.14, sign=-1, n=12)
    for z in (0.32, -0.32):
        guard(P, 2.6, 0.52, z, 1.0); guard(P, -2.58, 0.54, z, -1.0)
    brackets(P, 2.56, 0.52, (0.42, -0.42), 0.3, 1.0)
    brackets(P, -2.54, 0.54, (0.42, -0.42), 0.15, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.17, hub="Carrosserie")


def bentleyrc():
    """Bentley R-Type Continental (1952), fastback H.J. Mulliner : empattement 3,05 m (120 in), longueur 5,25 m,
    largeur 1,82 m, hauteur ≈ 1,60 m, voies 1,44 / 1,49 m, pneus 6.50-16 (Ø 0,74 m). Calandre Bentley plus basse,
    phares dans les ailes, longue aile avant qui descend le long des portières et rejoint sans marchepied l'aile
    arrière, laquelle file en petites ailettes jusqu'au bout de la poupe ; dos fuyant d'une seule courbe, deux portes."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.6, -1.448, 0.73, 0.368
    keys = [(-2.52, 0.6, 0.84, 0.94, 0.4, 0.48, 0.0, 2.6, 3.0),
            (-2.42, 0.52, 0.9, 1.04, 0.56, 0.62, 0.05, 2.8, 4.0),
            (-2.12, 0.48, 0.94, 1.16, 0.66, 0.7, 0.1, 2.8, 4.0),
            (-1.7, 0.46, 0.96, 1.3, 0.7, 0.74, 0.16, 2.8, 4.0),
            (-1.2, 0.46, 0.98, 1.45, 0.72, 0.76, 0.2, 3.0, 4.0),
            (-0.6, 0.46, 0.98, 1.56, 0.72, 0.76, 0.22, 3.0, 4.0),
            (-0.1, 0.46, 0.98, 1.59, 0.72, 0.76, 0.22, 3.2, 4.0),
            (0.16, 0.46, 0.98, 1.55, 0.72, 0.76, 0.21, 3.2, 4.0),
            (0.52, 0.5, 0.98, 1.09, 0.66, 0.7, 0.05, 3.0, 5.0),
            (0.8, 0.56, 0.98, 1.07, 0.48, 0.52, 0.02, 3.0, 6.0),
            (2.2, 0.6, 0.98, 1.06, 0.44, 0.48, 0.0, 3.0, 6.0),
            (2.32, 0.62, 0.96, 1.03, 0.38, 0.42, 0.0, 2.8, 5.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.3, -0.66, 1.06, 1.46, sd, slope_f=0.18, slope_b=0.06)        # glace de portière
        B.side_window(P, -0.74, -1.3, 1.06, 1.4, sd, slope_b=0.3)                         # custode qui suit le dos
        B.door(P, 0.46, -0.72, 0.5, 1.475, sd, lean=0.28, round_top=0.05)     # haut du montant sous le pavillon, pas sur le pare-brise
        B.side_line(P, [(0.8, 0.7), (0.8, 1.0)], sd, "Noir", w=0.01, n=2)
    xa = B.x_where_top(1.12, 0.16, 0.52); xb = B.x_where_top(1.54, 0.16, 0.52)
    B.top_window(P, xa, xb, 0.64, 0.6, round_=0.45)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.2, -1.95, -1.2); rb = B.x_where_top(1.4, -1.95, -1.2)
    B.top_window(P, ra, rb, 0.36, 0.34, round_=1.0, nx=5, nz=3)                          # lunette sur le dos
    B.top_outline(P, [(-2.5, 0.0), (-2.46, 0.36), (-2.0, 0.46), (-1.96, 0.0)])
    B.center_line(P, "Noir", 0.82, 2.2, 8, 0.008)
    # calandre Bentley : coquille arrondie en haut, barreaux verticaux, « B » ailé
    tapered_grille(P, 2.34, 0.6, 1.0, 0.2, 0.22, bars=9, d=0.08)
    ell(P, "Chrome", (2.36, 1.02, 0), (0.06, 0.04, 0.2), 10, 4)
    ell(P, "Chrome", (2.34, 1.07, 0), (0.05, 0.03, 0.06), 8, 4)
    FA = [(2.47, 0.66, 0.85), (2.42, 0.86, 0.89), (2.2, 0.96, 0.9), (1.6, 1.0, 0.91), (0.95, 0.94, 0.9), (0.3, 0.78, 0.89), (-0.4, 0.62, 0.87), (-0.82, 0.54, 0.85)]
    FR = [(-0.6, 0.56, 0.86), (-0.95, 0.8, 0.9), (-1.45, 0.94, 0.91), (-2.0, 0.92, 0.86), (-2.36, 0.84, 0.74), (-2.54, 0.76, 0.62)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.44, depth=0.32, board_y=0.48)
        fender(P, xr, r, sd, FR, 0.6, depth=0.3, board_y=0.48)
        top, zm, zo = fender_surface(FA, 0.44, 2.39)
        lamp(P, 2.39, top - 0.11, sd * zm, 0.1, 0.08)
        top, zm, zo = fender_surface(FR, 0.6, -2.46)
        flush_lamp(P, None, -2.48, top - 0.05, sd * zm, 0.06, 0.035, depth=0.035)        # feu au bout de l'ailette
    box(P, "Carrosserie", (-0.1, 0.5, 0), (1.3, 0.08, 1.62))                              # bas de caisse entre les ailes
    skirt_panel(P, FA, 0.44, 1.16, -0.7, 0.48, depth=0.32, board_y=0.48)                # flanc plein sous la ligne des ailes
    skirt_panel(P, FR, 0.6, -0.7, -1.0, 0.48, depth=0.3, board_y=0.48, n=4)
    S.bumper(P, 2.5, 0.5, 0.84, h=0.09, d=0.06, wrap=0.16, sign=1, n=12)
    S.bumper(P, -2.6, 0.52, 0.8, h=0.09, d=0.06, wrap=0.16, sign=-1, n=12)
    for z in (0.3, -0.3):
        guard(P, 2.5, 0.5, z, 1.0, 0.18); guard(P, -2.6, 0.52, z, -1.0, 0.18)
    brackets(P, 2.48, 0.5, (0.4, -0.4), 0.3, 1.0)
    brackets(P, -2.58, 0.52, (0.4, -0.4), 0.14, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.17, hub="Carrosserie")


def adenauer300():
    """Mercedes-Benz 300 « Adenauer » W186 (1951) : empattement 3,05 m, longueur 4,95 m, largeur 1,84 m, hauteur 1,60 m,
    voies 1,48 / 1,53 m, pneus 7.10-15 (Ø 0,73 m). Haute calandre droite à barreaux et étoile, phares dans le nez des ailes,
    ailes avant qui descendent jusqu'au pied de la portière (plus de marchepied), ailes arrière rapportées,
    quatre portes, six glaces, malle en pente."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.55, -1.5, 0.75, 0.365
    keys = [(-2.38, 0.56, 0.86, 0.96, 0.52, 0.6, 0.0, 2.6, 3.0),
            (-2.28, 0.48, 0.92, 1.04, 0.68, 0.74, 0.03, 3.0, 4.0),
            (-2.0, 0.44, 0.97, 1.13, 0.76, 0.8, 0.05, 3.2, 4.0),
            (-1.74, 0.44, 0.99, 1.24, 0.78, 0.81, 0.1, 3.2, 4.0),
            (-1.5, 0.44, 1.0, 1.44, 0.78, 0.81, 0.16, 3.2, 4.0),
            (-1.2, 0.44, 1.0, 1.58, 0.78, 0.81, 0.2, 3.4, 4.0),
            (0.1, 0.44, 1.0, 1.6, 0.78, 0.81, 0.2, 3.4, 4.0),
            (0.36, 0.44, 1.0, 1.52, 0.78, 0.81, 0.18, 3.2, 4.0),
            (0.72, 0.48, 1.0, 1.08, 0.7, 0.74, 0.05, 2.8, 4.0),
            (1.0, 0.52, 0.98, 1.08, 0.52, 0.56, 0.03, 2.8, 5.0),
            (2.2, 0.56, 0.96, 1.04, 0.46, 0.5, 0.0, 2.8, 5.0),
            (2.32, 0.58, 0.94, 1.01, 0.36, 0.4, 0.0, 2.6, 4.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.28, -0.36, 1.08, 1.49, sd, slope_f=0.2)
        B.side_window(P, -0.46, -1.02, 1.08, 1.49, sd)
        B.side_window(P, -1.1, -1.38, 1.1, 1.44, sd, slope_b=0.2)
        B.door(P, 0.6, -0.41, 0.46, 1.515, sd, lean=0.36, round_top=0.05)
        B.door(P, -0.41, -1.06, 0.46, 1.515, sd, round_top=0.05)
        B.side_line(P, [(-2.3, 0.98), (0.72, 0.99)], sd, "Chrome", w=0.009, n=4)
    xa = B.x_where_top(1.12, 0.36, 0.72); xb = B.x_where_top(1.49, 0.36, 0.72)
    B.top_window(P, xa, xb, 0.64, 0.6, round_=0.45)
    ra = B.x_where_top(1.26, -1.74, -1.2); rb = B.x_where_top(1.52, -1.74, -1.2)
    B.top_window(P, ra, rb, 0.38, 0.34, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(-2.36, 0.0), (-2.32, 0.44), (-1.82, 0.56), (-1.78, 0.0)])
    B.center_line(P, "Noir", 1.02, 2.2, 8, 0.008)
    # calandre droite à barreaux, coiffée de l'étoile
    box(P, "Carrosserie", (2.2, 0.58, 0), (0.3, 0.14, 0.96))
    tapered_grille(P, 2.3, 0.56, 0.98, 0.23, 0.23, bars=9, d=0.08)
    cyl(P, "Chrome", (2.29, 1.04, 0), 0.012, 0.06, "y", 6)
    cyl(P, "Chrome", (2.29, 1.1, 0), 0.045, 0.01, "x", 14)
    FA = [(2.36, 0.64, 0.85), (2.31, 0.84, 0.89), (2.1, 0.94, 0.91), (1.55, 0.98, 0.92), (1.0, 0.9, 0.91), (0.55, 0.68, 0.88), (0.2, 0.5, 0.84)]
    FR = [(-0.96, 0.48, 0.86), (-1.12, 0.74, 0.9), (-1.5, 0.88, 0.92), (-1.95, 0.8, 0.9), (-2.32, 0.56, 0.84)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.42, depth=0.32, board_y=0.46)
        fender(P, xr, r, sd, FR, 0.58, depth=0.32, board_y=0.46)
        top, zm, zo = fender_surface(FA, 0.42, 2.29)
        lamp(P, 2.29, top - 0.11, sd * zm, 0.1, 0.08)
        top, zm, zo = fender_surface(FR, 0.58, -2.2)
        flush_lamp(P, None, -2.2, top - 0.04, sd * zm, 0.07, 0.045, depth=0.04)
    box(P, "Carrosserie", (-0.38, 0.47, 0), (1.12, 0.08, 1.62))
    skirt_panel(P, FA, 0.42, 1.12, 0.22, 0.46, depth=0.32, board_y=0.46)
    skirt_panel(P, FR, 0.58, -0.98, -1.06, 0.46, depth=0.32, board_y=0.46, n=3)
    S.bumper(P, 2.4, 0.46, 0.86, h=0.1, d=0.06, wrap=0.16, sign=1, n=12)
    S.bumper(P, -2.42, 0.48, 0.84, h=0.1, d=0.06, wrap=0.16, sign=-1, n=12)
    for z in (0.3, -0.3):
        guard(P, 2.4, 0.46, z, 1.0, 0.18); guard(P, -2.42, 0.48, z, -1.0, 0.18)
    brackets(P, 2.38, 0.46, (0.42, -0.42), 0.3, 1.0)
    brackets(P, -2.4, 0.48, (0.42, -0.42), 0.16, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Carrosserie")


def bmw501():
    """BMW 501 « Ange baroque » (1952) : empattement 2,84 m, longueur 4,73 m, largeur 1,78 m, hauteur 1,53 m,
    voies 1,32 / 1,41 m, pneus 6.40-15 (Ø 0,71 m). Ailes avant rondes qui descendent en une seule courbe à travers
    les portières jusqu'aux ailes arrière, petits haricots hauts au centre et deux grilles basses horizontales
    sous les phares, pavillon rond qui plonge vers une courte malle, quatre portes."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.42, -1.415, 0.68, 0.353
    keys = [(-2.3, 0.56, 0.82, 0.9, 0.5, 0.58, 0.0, 2.6, 3.0),
            (-2.2, 0.48, 0.88, 1.0, 0.64, 0.7, 0.03, 3.0, 4.0),
            (-2.0, 0.44, 0.92, 1.1, 0.72, 0.76, 0.06, 3.0, 4.0),
            (-1.7, 0.42, 0.94, 1.24, 0.74, 0.78, 0.12, 3.0, 4.0),
            (-1.35, 0.42, 0.95, 1.45, 0.74, 0.78, 0.18, 3.0, 4.0),
            (-0.9, 0.42, 0.95, 1.52, 0.74, 0.78, 0.2, 3.2, 4.0),
            (0.05, 0.42, 0.95, 1.53, 0.74, 0.78, 0.2, 3.2, 4.0),
            (0.3, 0.42, 0.95, 1.46, 0.74, 0.78, 0.18, 3.2, 4.0),
            (0.62, 0.46, 0.95, 1.03, 0.68, 0.72, 0.05, 2.8, 4.0),
            (0.95, 0.5, 0.92, 1.0, 0.5, 0.54, 0.02, 2.8, 5.0),
            (2.02, 0.54, 0.88, 0.96, 0.42, 0.46, 0.0, 2.6, 4.0),
            (2.14, 0.56, 0.84, 0.92, 0.3, 0.34, 0.0, 2.4, 3.0)]
    B = mk(keys, P, step=0.14)
    for sd in (1, -1):
        B.side_window(P, 0.22, -0.36, 1.03, 1.42, sd, slope_f=0.22)
        B.side_window(P, -0.46, -1.0, 1.03, 1.43, sd, slope_b=0.1)
        B.door(P, 0.54, -0.41, 0.44, 1.44, sd, lean=0.34, round_top=0.05)
        B.door(P, -0.41, -1.04, 0.44, 1.44, sd, round_top=0.06)
        B.side_line(P, [(-2.25, 0.93), (0.62, 0.94)], sd, "Chrome", w=0.009, n=4)
    xa = B.x_where_top(1.06, 0.3, 0.62); xb = B.x_where_top(1.42, 0.3, 0.62)
    B.top_window(P, xa, xb, 0.6, 0.56, round_=0.5)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.16, -1.9, -1.0); rb = B.x_where_top(1.44, -1.9, -1.0)
    B.top_window(P, ra, rb, 0.34, 0.3, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(-2.3, 0.0), (-2.26, 0.4), (-1.82, 0.5), (-1.78, 0.0)])
    B.center_line(P, "Noir", 0.98, 2.1, 8, 0.008)
    # haricots hauts et étroits au centre, deux grilles basses à barres horizontales sous les phares
    box(P, "Carrosserie", (2.02, 0.6, 0), (0.3, 0.16, 0.9))
    for s2 in (1, -1):
        zc = s2 * 0.075
        for mat, inset, dx in (("Chrome", 0.0, 0.0), ("Noir", 0.014, 0.008)):
            Q = [np.array(v, float) for v in [(2.18 + dx, 0.6 + inset, zc - s2 * (0.055 - inset)), (2.18 + dx, 0.6 + inset, zc + s2 * (0.055 - inset)),
                                               (2.14 + dx, 0.86 - inset, zc + s2 * (0.045 - inset)), (2.14 + dx, 0.86 - inset, zc - s2 * (0.045 - inset))]]
            P.quad(mat, *(Q if s2 > 0 else Q[::-1]))
        box(P, "Chrome", (2.15, 0.6, s2 * 0.38), (0.05, 0.1, 0.3))
        box(P, "Noir", (2.165, 0.6, s2 * 0.38), (0.04, 0.075, 0.27))
        for i in range(3):
            box(P, "Chrome", (2.18, 0.575 + i * 0.025, s2 * 0.38), (0.01, 0.008, 0.27))
    FA = [(2.24, 0.64, 0.83), (2.19, 0.84, 0.87), (1.98, 0.94, 0.89), (1.42, 0.97, 0.89), (0.9, 0.92, 0.89), (0.3, 0.8, 0.88), (-0.4, 0.66, 0.86), (-0.84, 0.56, 0.84)]
    FR = [(-0.7, 0.58, 0.86), (-1.02, 0.8, 0.89), (-1.42, 0.9, 0.89), (-1.9, 0.82, 0.87), (-2.24, 0.6, 0.8)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.42, depth=0.32, board_y=0.44)
        fender(P, xr, r, sd, FR, 0.56, depth=0.3, board_y=0.44)
        top, zm, zo = fender_surface(FA, 0.42, 2.17)
        lamp(P, 2.17, top - 0.11, sd * zm, 0.1, 0.08)
        top, zm, zo = fender_surface(FR, 0.56, -2.15)
        flush_lamp(P, None, -2.15, top - 0.04, sd * zm, 0.06, 0.04, depth=0.04)
    box(P, "Carrosserie", (-0.1, 0.46, 0), (1.1, 0.08, 1.56))
    skirt_panel(P, FA, 0.42, 0.98, -0.76, 0.44, depth=0.32, board_y=0.44)
    skirt_panel(P, FR, 0.56, -0.76, -0.98, 0.44, depth=0.3, board_y=0.44, n=4)
    S.bumper(P, 2.27, 0.46, 0.84, h=0.09, d=0.06, wrap=0.16, sign=1, n=12)
    S.bumper(P, -2.33, 0.48, 0.82, h=0.09, d=0.06, wrap=0.16, sign=-1, n=12)
    for z in (0.28, -0.28):
        guard(P, 2.27, 0.46, z, 1.0, 0.18); guard(P, -2.33, 0.48, z, -1.0, 0.18)
    brackets(P, 2.25, 0.46, (0.4, -0.4), 0.2, 1.0)
    brackets(P, -2.31, 0.48, (0.4, -0.4), 0.14, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.16, hub="Carrosserie")


def jaguarxk120():
    """Jaguar XK120 roadster (1949), capote repliée : empattement 2,59 m (102 in), longueur 4,39 m, largeur 1,56 m,
    hauteur 1,33 m (capote levée), voies 1,30 / 1,27 m, pneus 6.00-16 (Ø 0,71 m). Long capot bombé, petite calandre
    ovale à barreaux verticaux, phares dans des nacelles au bout des ailes, aile avant qui file en s'abaissant sur la
    portière puis remonte sur la hanche arrière, roue arrière carénée, pare-brise en V bas."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.3, -1.29, 0.64, 0.355
    keys = [(-2.08, 0.48, 0.64, 0.72, 0.34, 0.4, 0.0, 2.4, 3.0),
            (-1.96, 0.4, 0.7, 0.82, 0.52, 0.58, 0.02, 2.6, 3.0),
            (-1.62, 0.36, 0.74, 0.88, 0.6, 0.64, 0.04, 2.8, 4.0),
            (-1.0, 0.34, 0.76, 0.9, 0.64, 0.68, 0.05, 3.0, 4.0),
            (-0.5, 0.34, 0.76, 0.86, 0.64, 0.68, 0.05, 3.2, 5.0),
            (0.32, 0.34, 0.76, 0.85, 0.6, 0.64, 0.04, 3.2, 5.0),
            (0.5, 0.36, 0.76, 0.9, 0.5, 0.54, 0.02, 3.0, 5.0),
            (1.9, 0.4, 0.72, 0.84, 0.4, 0.44, 0.0, 2.6, 4.0),
            (2.07, 0.44, 0.64, 0.76, 0.3, 0.34, 0.0, 2.4, 3.0),
            (2.13, 0.48, 0.6, 0.68, 0.18, 0.22, 0.0, 2.2, 2.5)]
    B = mk(keys, P, step=0.12)
    cockpit(P, B, 0.44, -0.74, 0.5, -0.68, 0.92, 0.46, top_x=-0.94, top_mat="Toile", top_y=0.88)
    windshield_slope(P, 0.5, 0.9, 0.38, 1.16, 0.56, split=True)
    for z in (0.57, -0.57):
        tube(P, "Chrome", [(0.51, 0.88, z), (0.37, 1.17, z)], 0.011, 6)
    for sd in (1, -1):
        B.door(P, 0.36, -0.6, 0.42, 0.8, sd, round_top=0.04)
    B.top_outline(P, [(-2.02, 0.0), (-1.98, 0.3), (-1.4, 0.4), (-1.36, 0.0)])
    B.center_line(P, "Chrome", 0.52, 2.12, 10, 0.008)                                  # nervure du capot
    ell(P, "Carrosserie", (2.0, 0.52, 0), (0.14, 0.13, 0.58), 12, 5)                    # museau arrondi entre les ailes, sous la calandre
    oval_grille(P, 2.12, 0.6, 0.15, 0.09, bars_z=9, bars_y=0)
    FA = [(2.14, 0.6, 0.64), (2.08, 0.76, 0.7), (1.85, 0.84, 0.76), (1.3, 0.87, 0.78), (0.8, 0.84, 0.78), (0.3, 0.76, 0.77), (-0.1, 0.7, 0.76), (-0.3, 0.7, 0.76)]
    FR = [(-0.2, 0.7, 0.77), (-0.7, 0.8, 0.78), (-1.29, 0.86, 0.78), (-1.7, 0.8, 0.74), (-2.04, 0.6, 0.62)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.4, depth=0.46, board_y=0.34)
        fender(P, xr, r, sd, FR, 0.5, depth=0.48, board_y=0.34, skirt=True)
        top, zm, zo = fender_surface(FA, 0.4, 2.08)
        lamp(P, 2.08, top - 0.09, sd * zm, 0.085, 0.07)
        top, zm, zo = fender_surface(FR, 0.5, -1.98)
        flush_lamp(P, None, -1.98, top - 0.04, sd * zm, 0.045, 0.03, depth=0.03)
    skirt_panel(P, FR, 0.5, -0.9, -1.68, 0.36, depth=0.48, board_y=0.34)
    S.bumper(P, 2.15, 0.44, 0.5, h=0.05, d=0.04, wrap=0.08, sign=1, n=10, ends=0.2)
    S.bumper(P, -2.08, 0.46, 0.5, h=0.05, d=0.04, wrap=0.08, sign=-1, n=10, ends=0.2)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.15, hub="Carrosserie")


def roof_stripes(P, B, x0, x1, z_in=0.05, z_out=0.15, n=40, mat="Carrosserie2"):
    """deux bandes de course de part et d'autre de l'axe, collées au dessus de la caisse (sous les vitres)."""
    xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]
    for s in (1, -1):
        rows = [[(x, B.u_of_z(x, z_out), s), (x, B.u_of_z(x, z_in), s)] for x in xs]
        if s < 0:
            rows = [r[::-1] for r in rows]
        B.grid(P, mat, rows, 0.006)


def fit_bumper(P, B, y, hw, sign, h=0.05, d=0.04, wrap=0.12, n=12, guards=(), gh=0.14, attach=0.3):
    """pare-chocs plaqué contre la caisse ponton : sa face arrière touche la tôle au milieu, deux pattes le tiennent."""
    xa, xb = (B.xs[-1] - 0.6, B.xs[-1] + 0.05) if sign > 0 else (B.xs[0] + 0.6, B.xs[0] - 0.05)
    x = surf_x(B, y, 0.0, xa, xb) + sign * (d / 2 - 0.012)
    S.bumper(P, x, y, hw, h=h, d=d, wrap=wrap, sign=sign, n=n)
    for z in guards:
        guard(P, x, y, z, sign, gh)
    for z in (attach, -attach):                                                      # pattes d'attache, dans la tôle
        xs = surf_x(B, y, z, xa, xb)
        box(P, "Chrome", ((x + xs) / 2 - sign * 0.03, y, z), (abs(x - xs) + 0.08, 0.025, 0.03))
    return x


def cunninghamc3():
    """Cunningham C-3 (1952), coupé carrossé par Vignale sur dessin de Michelotti : empattement 2,72 m (107 in),
    longueur ≈ 4,30 m, largeur 1,78 m (70 in), hauteur 1,35 m (53 in), voies ≈ 1,47 m, pneus 6.70-15 (Ø 0,72 m).
    Caisse ponton à l'italienne, flancs tendus avec un léger coup de hanche à l'arrière, large calandre ovale en grille
    à œufs, phares aux angles des ailes, pavillon fin à grande lunette. Carrosserie = blanc, Carrosserie2 = les deux
    bandes bleues de l'écurie Cunningham."""
    xf, xr, tr, r = 1.36, -1.358, 0.72, 0.36
    keys = [(-2.08, 0.46, 0.72, 0.8, 0.66, 0.76, 0.0, 3.0, 4.0, 0.74),
            (-1.98, 0.38, 0.78, 0.88, 0.78, 0.85, 0.0, 3.5, 6.0, 0.8),
            (-1.62, 0.34, 0.83, 0.93, 0.83, 0.89, 0.0, 4.0, 7.0, 0.83),
            (-1.3, 0.32, 0.84, 0.97, 0.84, 0.89, 0.02, 3.6, 7.0, 0.8),
            (-1.0, 0.32, 0.84, 1.12, 0.84, 0.89, 0.1, 3.0, 7.0, 0.7),
            (-0.6, 0.32, 0.84, 1.3, 0.84, 0.88, 0.16, 3.0, 7.0, 0.66),
            (-0.1, 0.32, 0.84, 1.35, 0.84, 0.88, 0.18, 3.0, 7.0, 0.64),
            (0.22, 0.32, 0.84, 1.33, 0.84, 0.88, 0.18, 3.0, 7.0, 0.65),
            (0.48, 0.32, 0.84, 1.12, 0.84, 0.88, 0.1, 3.2, 7.0, 0.72),
            (0.74, 0.32, 0.84, 0.92, 0.84, 0.88, 0.0, 4.0, 7.0, 0.84),
            (1.85, 0.34, 0.8, 0.88, 0.82, 0.87, 0.0, 4.0, 7.0, 0.83),
            (2.04, 0.4, 0.74, 0.82, 0.74, 0.8, 0.0, 3.0, 4.0, 0.76),
            (2.1, 0.46, 0.68, 0.76, 0.6, 0.66, 0.0, 2.6, 2.6, 0.62)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.12, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.36, -0.9, 0.95, 1.25, sd, slope_f=0.24, slope_b=0.3)       # une seule glace, montants fins
        B.door(P, 0.66, -0.44, 0.36, 1.26, sd, lean=0.42, round_top=0.05)
        B.side_line(P, [(-2.0, 0.84), (2.04, 0.84)], sd, "Chrome", w=0.008, n=8)          # jonc d'épaulement
    xa = B.x_where_top(0.96, 0.48, 0.74); xb = B.x_where_top(1.27, 0.22, 0.48)
    B.top_window(P, xa, xb, 0.66, 0.6, round_=0.6)
    ra = B.x_where_top(1.0, -1.3, -0.6); rb = B.x_where_top(1.28, -1.0, -0.4)
    B.top_window(P, ra, rb, 0.62, 0.5, round_=0.7, nx=6, nz=4)                            # lunette enveloppante
    B.top_outline(P, [(-2.02, 0.0), (-1.98, 0.42), (-1.45, 0.5), (-1.4, 0.0)])
    B.top_outline(P, [(0.8, 0.0), (0.82, 0.62), (1.95, 0.56), (2.02, 0.0)])
    roof_stripes(P, B, 2.06, -2.04)
    gx = surf_x(B, 0.56, 0.0, 1.8, 2.3)
    oval_grille(P, gx - 0.03, 0.56, 0.4, 0.13, bars_z=11, bars_y=3)
    for sd in (1, -1):
        nose_lamp(P, B, 0.68, sd * 0.64, 1.7, 2.3, 0.085, depth=0.07)
        nose_lamp(P, B, 0.7, sd * 0.66, -1.7, -2.3, 0.05, sign=-1.0)
    fit_bumper(P, B, 0.47, 0.78, 1)
    fit_bumper(P, B, 0.48, 0.76, -1)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.17)


def aston2l():
    """Aston Martin 2-Litre Sports (1948), appelée DB1 à partir de 1950, en drophead coupé, capote repliée :
    empattement 2,74 m (108 in), longueur 4,47 m, largeur 1,72 m, hauteur 1,41 m (capote levée), voies ≈ 1,37 m,
    pneus 5.75-16 (Ø 0,71 m). Calandre en trois parties (une haute au centre, deux basses dans les ailes), phares
    carénés, longues ailes avant qui descendent sur les portières jusqu'aux ailes arrière à jupes."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.37, -1.373, 0.67, 0.355
    keys = [(-2.1, 0.54, 0.78, 0.86, 0.4, 0.48, 0.0, 2.6, 3.0),
            (-2.0, 0.46, 0.84, 0.95, 0.58, 0.64, 0.03, 2.8, 4.0),
            (-1.7, 0.42, 0.88, 1.0, 0.66, 0.7, 0.05, 3.2, 5.0),
            (-0.2, 0.42, 0.9, 1.0, 0.68, 0.72, 0.05, 3.4, 6.0),
            (0.08, 0.44, 0.9, 1.02, 0.64, 0.68, 0.04, 3.2, 6.0),
            (0.34, 0.48, 0.9, 1.0, 0.46, 0.5, 0.0, 3.0, 6.0),
            (1.9, 0.52, 0.86, 0.95, 0.38, 0.42, 0.0, 2.8, 5.0),
            (2.06, 0.56, 0.8, 0.89, 0.26, 0.3, 0.0, 2.4, 4.0),
            (2.12, 0.58, 0.76, 0.83, 0.14, 0.18, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.13)
    cockpit(P, B, 0.0, -1.1, 0.56, -0.98, 1.08, 0.52, top_x=-1.26, top_mat="Toile", top_y=1.03)
    windshield_slope(P, 0.08, 1.0, -0.04, 1.3, 0.56, split=True)
    for z in (0.57, -0.57):
        tube(P, "Chrome", [(0.09, 0.98, z), (-0.05, 1.31, z)], 0.011, 6)
    for sd in (1, -1):
        B.door(P, 0.04, -0.86, 0.48, 0.94, sd, round_top=0.04)
    B.top_outline(P, [(-2.08, 0.0), (-2.04, 0.34), (-1.5, 0.44), (-1.46, 0.0)])
    B.center_line(P, "Chrome", 0.36, 2.1, 8, 0.008)
    # calandre centrale haute en arc, deux petites grilles horizontales dans le nez des ailes
    tapered_grille(P, 2.1, 0.58, 0.88, 0.1, 0.15, bars=7, d=0.08)
    FA = [(2.13, 0.64, 0.76), (2.08, 0.82, 0.8), (1.9, 0.9, 0.83), (1.37, 0.94, 0.85), (0.8, 0.88, 0.85), (0.2, 0.72, 0.84), (-0.35, 0.6, 0.82), (-0.62, 0.55, 0.8)]
    FR = [(-0.52, 0.57, 0.82), (-0.88, 0.78, 0.85), (-1.373, 0.88, 0.86), (-1.82, 0.8, 0.82), (-2.12, 0.58, 0.74)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.38, depth=0.34, board_y=0.46)
        fender(P, xr, r, sd, FR, 0.5, depth=0.38, board_y=0.46, skirt=True)
        top, zm, zo = fender_surface(FA, 0.38, 2.07)
        lamp(P, 2.07, top - 0.1, sd * zm, 0.085, 0.07)
        box(P, "Chrome", (2.1, 0.6, sd * 0.4), (0.04, 0.09, 0.2))
        box(P, "Noir", (2.115, 0.6, sd * 0.4), (0.03, 0.065, 0.17))
        for i in range(3):
            box(P, "Chrome", (2.125, 0.58 + i * 0.02, sd * 0.4), (0.01, 0.006, 0.17))
        top, zm, zo = fender_surface(FR, 0.5, -2.0)
        flush_lamp(P, None, -2.0, top - 0.03, sd * zm, 0.05, 0.03, depth=0.03)
    box(P, "Carrosserie", (2.0, 0.6, 0), (0.24, 0.14, 0.86))                              # tablier entre la calandre et les ailes
    skirt_panel(P, FA, 0.38, 0.98, -0.56, 0.46, depth=0.34, board_y=0.46)
    skirt_panel(P, FR, 0.5, -0.56, -1.82, 0.46, depth=0.38, board_y=0.46)
    box(P, "Carrosserie", (-0.1, 0.47, 0), (1.0, 0.08, 1.4))
    S.bumper(P, 2.17, 0.48, 0.66, h=0.05, d=0.04, wrap=0.1, sign=1, n=10)
    S.bumper(P, -2.15, 0.5, 0.64, h=0.05, d=0.04, wrap=0.1, sign=-1, n=10)
    for z in (0.24, -0.24):
        guard(P, 2.17, 0.48, z, 1.0, 0.14); guard(P, -2.15, 0.5, z, -1.0, 0.14)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.15)


def astondb2():
    """Aston Martin DB2 (1950), coupé fastback : empattement 2,51 m (99 in), longueur ≈ 4,30 m, largeur 1,65 m,
    hauteur 1,36 m, voies 1,37 m, pneus 6.00-16 (Ø 0,71 m). Capot et ailes d'une pièce, ailes avant marquées qui
    descendent vers la portière, coup de hanche à l'arrière, dos fuyant à petite lunette, calandre en trois parties
    (une au centre, deux basses de côté), phares hauts dans les ailes, ouïes derrière la roue avant."""
    xf, xr, tr, r = 1.26, -1.255, 0.67, 0.355
    keys = [(-2.08, 0.48, 0.7, 0.78, 0.56, 0.64, 0.0, 2.6, 3.0, 0.58),
            (-1.97, 0.4, 0.76, 0.88, 0.7, 0.76, 0.04, 2.8, 4.0, 0.68),
            (-1.66, 0.34, 0.8, 0.98, 0.76, 0.81, 0.08, 2.8, 5.0, 0.72),
            (-1.25, 0.32, 0.82, 1.12, 0.78, 0.82, 0.14, 2.8, 6.0, 0.68),
            (-0.72, 0.32, 0.82, 1.28, 0.78, 0.82, 0.2, 3.0, 6.0, 0.62),
            (-0.15, 0.32, 0.82, 1.36, 0.78, 0.82, 0.22, 3.0, 6.0, 0.6),
            (0.18, 0.32, 0.82, 1.32, 0.78, 0.82, 0.2, 3.0, 6.0, 0.61),
            (0.42, 0.32, 0.82, 1.12, 0.78, 0.82, 0.1, 3.2, 6.0, 0.7),
            (0.62, 0.32, 0.82, 0.92, 0.78, 0.82, 0.0, 3.4, 6.0, 0.78),
            (1.55, 0.36, 0.8, 0.9, 0.76, 0.81, 0.0, 3.2, 6.0, 0.77),
            (1.92, 0.42, 0.72, 0.82, 0.66, 0.72, 0.0, 2.8, 4.0, 0.66),
            (2.04, 0.48, 0.66, 0.74, 0.48, 0.54, 0.0, 2.4, 3.0, 0.5)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.12, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.3, -0.56, 0.92, 1.23, sd, slope_f=0.22, slope_b=0.06)
        B.side_window(P, -0.66, -1.05, 0.93, 1.18, sd, slope_b=0.3)                     # custode qui suit le dos
        B.door(P, 0.56, -0.5, 0.36, 1.25, sd, lean=0.38, round_top=0.05)
        B.side_line(P, [(0.62, 0.86), (1.9, 0.82)], sd, "Noir", w=0.01, n=4)              # joint du capot-ailes d'une pièce
        for i in range(3):                                                              # ouïes derrière la roue avant
            x = 0.72 + i * 0.08
            B.side_line(P, [(x, 0.5), (x + 0.04, 0.68)], sd, "Chrome", w=0.009, n=1)
    xa = B.x_where_top(0.96, 0.42, 0.62); xb = B.x_where_top(1.26, 0.18, 0.42)
    B.top_window(P, xa, xb, 0.6, 0.54, round_=0.55)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.0, -1.66, -1.0); rb = B.x_where_top(1.2, -1.66, -0.9)
    B.top_window(P, ra, rb, 0.3, 0.3, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(-2.06, 0.0), (-2.02, 0.3), (-1.72, 0.38), (-1.68, 0.0)])
    gx = surf_x(B, 0.6, 0.0, 1.8, 2.3)
    tapered_grille(P, gx - 0.02, 0.5, 0.74, 0.14, 0.2, bars=8, d=0.06)
    for sd in (1, -1):
        x2 = surf_x(B, 0.5, sd * 0.38, 1.7, 2.3)
        box(P, "Chrome", (x2 - 0.02, 0.5, sd * 0.38), (0.04, 0.07, 0.22))
        box(P, "Noir", (x2 - 0.005, 0.5, sd * 0.38), (0.03, 0.05, 0.19))
        for i in range(3):
            box(P, "Chrome", (x2 + 0.005, 0.48 + i * 0.02, sd * 0.38), (0.01, 0.006, 0.19))
        nose_lamp(P, B, 0.72, sd * 0.58, 1.6, 2.3, 0.085, depth=0.07)
        nose_lamp(P, B, 0.66, sd * 0.6, -1.7, -2.3, 0.045, sign=-1.0)
    fit_bumper(P, B, 0.49, 0.66, 1, wrap=0.1, n=10, guards=(0.22, -0.22))
    fit_bumper(P, B, 0.5, 0.66, -1, wrap=0.1, n=10, guards=(0.22, -0.22))
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.15)


PORSCHE_KEYS = [(-1.9, 0.46, 0.62, 0.72, 0.42, 0.52, 0.0, 2.4, 3.0, 0.48),
                (-1.78, 0.36, 0.68, 0.82, 0.62, 0.72, 0.04, 2.6, 3.0, 0.62),
                (-1.5, 0.3, 0.74, 0.94, 0.74, 0.8, 0.1, 2.6, 4.0, 0.66),
                (-1.0, 0.28, 0.76, 1.1, 0.78, 0.82, 0.18, 2.6, 4.0, 0.6),
                (-0.5, 0.28, 0.76, 1.26, 0.78, 0.82, 0.24, 2.8, 4.0, 0.56),
                (0.0, 0.28, 0.76, 1.3, 0.78, 0.82, 0.24, 2.8, 4.0, 0.56),
                (0.3, 0.28, 0.76, 1.2, 0.78, 0.82, 0.2, 2.8, 4.0, 0.58),
                (0.56, 0.28, 0.76, 0.86, 0.78, 0.82, 0.02, 3.0, 4.0, 0.76),
                (1.3, 0.3, 0.72, 0.8, 0.74, 0.8, 0.0, 3.0, 4.0, 0.74),
                (1.74, 0.36, 0.62, 0.7, 0.6, 0.68, 0.0, 2.6, 3.0, 0.6),
                (1.87, 0.42, 0.54, 0.6, 0.4, 0.48, 0.0, 2.2, 2.6, 0.4)]


def _porsche_front_rear(P, B, xf, r):
    """museau sans calandre : phares hauts au bout des ailes, capot plongeant ; à l'arrière, grille du moteur."""
    for sd in (1, -1):
        nose_lamp(P, B, 0.66, sd * 0.56, 1.4, 2.0, 0.085, depth=0.07)
        nose_lamp(P, B, 0.62, sd * 0.6, -1.5, -2.0, 0.04, sign=-1.0)
    B.top_outline(P, [(0.62, 0.0), (0.64, 0.4), (1.6, 0.3), (1.76, 0.0)])               # capot avant
    B.top_outline(P, [(-1.86, 0.0), (-1.82, 0.28), (-1.3, 0.36), (-1.24, 0.0)])          # capot moteur
    for i in range(6):                                                                  # grille du moteur
        x = -1.62 + i * 0.05
        B.ribbon(P, "Chrome", [(x, B.u_of_z(x, 0.1), 1.0), (x, 1.0, 1.0), (x, B.u_of_z(x, 0.1), -1.0)], w=0.008)


def porsche356():
    """Porsche 356/2 « Gmünd » coupé (1949), carrosserie en aluminium : empattement 2,10 m, longueur 3,87 m,
    largeur 1,66 m, hauteur 1,30 m, voies 1,29 / 1,25 m, pneus 5.00-16 (Ø 0,66 m). Forme en baignoire sans calandre,
    phares dans des ailes en dôme, pare-brise en deux glaces en V, pavillon arrondi, capot moteur à grille,
    pare-chocs fins."""
    xf, xr, tr, r = 1.05, -1.05, 0.63, 0.33
    P = Part("Carrosserie")
    B = mk(PORSCHE_KEYS, P, step=0.11, arches=[(xf, r), (xr, r)], arch_gap=0.05)
    for sd in (1, -1):
        B.side_window(P, 0.28, -0.42, 0.86, 1.18, sd, slope_f=0.2, slope_b=0.04)
        B.side_window(P, -0.5, -0.92, 0.86, 1.12, sd, slope_b=0.28)
        B.door(P, 0.5, -0.46, 0.34, 1.2, sd, lean=0.36, round_top=0.05)
    xa = B.x_where_top(0.88, 0.3, 0.56); xb = B.x_where_top(1.17, 0.0, 0.3)
    B.top_window(P, xa, xb, 0.56, 0.5, round_=0.7)
    B.center_line(P, "Chrome", xa, xb, 6, 0.014)                                        # pare-brise en deux glaces
    ra = B.x_where_top(0.98, -1.5, -0.5); rb = B.x_where_top(1.12, -1.5, -0.5)
    B.top_window(P, ra, rb, 0.24, 0.22, round_=1.0, nx=4, nz=3)
    _porsche_front_rear(P, B, xf, r)
    fit_bumper(P, B, 0.45, 0.6, 1, wrap=0.14, n=10, attach=0.25)
    fit_bumper(P, B, 0.48, 0.6, -1, wrap=0.14, n=10, attach=0.25)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.13, hub="Carrosserie")


def porsche356c():
    """Porsche 356/2 cabriolet Beutler (1949), capote repliée : même châssis que le coupé (empattement 2,10 m, voies
    1,29 / 1,25 m, pneus 5.00-16), longueur ≈ 3,90 m, largeur 1,66 m. Caisse en baignoire à flancs pleins, pare-brise
    d'une pièce légèrement cintré, habitacle en cuir, capote repliée sur le capot moteur."""
    xf, xr, tr, r = 1.05, -1.05, 0.63, 0.33
    keys = [k if not (-1.2 < k[0] < 0.5) else (k[0], k[1], k[2], 0.8, k[4], k[5], 0.0, 3.0, 4.0, 0.74) for k in PORSCHE_KEYS]
    keys = [k for k in keys if k[0] != 0.3] + [(0.36, 0.28, 0.76, 0.82, 0.78, 0.82, 0.0, 3.0, 4.0, 0.76)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.11, arches=[(xf, r), (xr, r)], arch_gap=0.05)
    cockpit(P, B, 0.3, -0.8, 0.56, -0.7, 0.92, 0.5, top_x=-1.0, top_mat="Toile", top_y=0.88)
    windshield_slope(P, 0.36, 0.84, 0.22, 1.12, 0.58)
    for z in (0.59, -0.59):
        tube(P, "Chrome", [(0.37, 0.82, z), (0.21, 1.13, z)], 0.011, 6)
    for sd in (1, -1):
        B.door(P, 0.42, -0.5, 0.34, 0.75, sd, round_top=0.04)
    _porsche_front_rear(P, B, xf, r)
    fit_bumper(P, B, 0.45, 0.6, 1, wrap=0.14, n=10, attach=0.25)
    fit_bumper(P, B, 0.48, 0.6, -1, wrap=0.14, n=10, attach=0.25)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.13, hub="Carrosserie")


def aureliab20():
    """Lancia Aurelia B20 GT (1951), coupé Pinin Farina : empattement 2,66 m, longueur 4,37 m, largeur 1,55 m,
    hauteur ≈ 1,37 m, voies 1,29 / 1,30 m, pneus 165-400 (Ø 0,66 m). Ailes avant marquées qui filent en s'abaissant
    jusqu'à la portière, coup de hanche sur la roue arrière, dos fuyant d'une seule courbe, calandre en écu Lancia
    flanquée de deux petites grilles, phares au bout des ailes."""
    xf, xr, tr, r = 1.33, -1.33, 0.645, 0.332
    keys = [(-2.16, 0.46, 0.66, 0.74, 0.5, 0.58, 0.0, 2.6, 3.0, 0.54),
            (-2.04, 0.38, 0.72, 0.84, 0.62, 0.68, 0.04, 2.8, 4.0, 0.62),
            (-1.7, 0.32, 0.76, 0.96, 0.69, 0.74, 0.1, 2.8, 5.0, 0.65),
            (-1.2, 0.3, 0.78, 1.14, 0.71, 0.76, 0.16, 2.8, 6.0, 0.61),
            (-0.6, 0.3, 0.78, 1.32, 0.71, 0.76, 0.22, 3.0, 6.0, 0.57),
            (-0.05, 0.3, 0.78, 1.37, 0.71, 0.76, 0.22, 3.0, 6.0, 0.55),
            (0.26, 0.3, 0.78, 1.31, 0.71, 0.76, 0.2, 3.0, 6.0, 0.57),
            (0.5, 0.3, 0.78, 1.1, 0.71, 0.76, 0.1, 3.2, 6.0, 0.64),
            (0.68, 0.3, 0.78, 0.9, 0.71, 0.76, 0.0, 3.4, 6.0, 0.72),
            (1.7, 0.34, 0.74, 0.84, 0.68, 0.73, 0.0, 3.2, 6.0, 0.7),
            (2.0, 0.4, 0.66, 0.76, 0.58, 0.63, 0.0, 2.8, 4.0, 0.58),
            (2.1, 0.46, 0.6, 0.68, 0.4, 0.46, 0.0, 2.4, 3.0, 0.4)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.12, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.36, -0.52, 0.9, 1.25, sd, slope_f=0.24, slope_b=0.04)
        B.side_window(P, -0.6, -1.1, 0.9, 1.2, sd, slope_b=0.34)
        B.door(P, 0.62, -0.56, 0.34, 1.27, sd, lean=0.42, round_top=0.05)
        B.side_line(P, [(0.68, 0.76), (1.3, 0.79), (1.95, 0.72)], sd, "Chrome", w=0.008, n=4)   # jonc sur l'aile avant
    xa = B.x_where_top(0.94, 0.5, 0.68); xb = B.x_where_top(1.28, 0.26, 0.5)
    B.top_window(P, xa, xb, 0.56, 0.5, round_=0.6)
    ra = B.x_where_top(0.98, -1.7, -1.0); rb = B.x_where_top(1.2, -1.7, -0.9)
    B.top_window(P, ra, rb, 0.34, 0.32, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(-2.08, 0.0), (-2.04, 0.3), (-1.74, 0.38), (-1.7, 0.0)])
    B.top_outline(P, [(0.74, 0.0), (0.76, 0.46), (1.88, 0.4), (1.96, 0.0)])
    # écu Lancia : haut et étroit, plus large en haut, barreaux verticaux ; deux petites grilles de part et d'autre
    gx = surf_x(B, 0.55, 0.0, 1.8, 2.3)
    tapered_grille(P, gx - 0.02, 0.44, 0.7, 0.11, 0.05, bars=5, d=0.07)
    for sd in (1, -1):
        x2 = surf_x(B, 0.5, sd * 0.3, 1.7, 2.3)
        ell(P, "Chrome", (x2 - 0.02, 0.5, sd * 0.3), (0.03, 0.05, 0.11), 10, 4)
        ell(P, "Noir", (x2 - 0.01, 0.5, sd * 0.3), (0.03, 0.038, 0.095), 10, 4)
        nose_lamp(P, B, 0.62, sd * 0.56, 1.6, 2.3, 0.08, depth=0.07)
        nose_lamp(P, B, 0.62, sd * 0.56, -1.7, -2.3, 0.04, sign=-1.0)
    fit_bumper(P, B, 0.47, 0.62, 1, h=0.045, d=0.035, n=10, attach=0.26)
    fit_bumper(P, B, 0.48, 0.62, -1, h=0.045, d=0.035, n=10, attach=0.26)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.14, hub="Chrome")


def ferrari166():
    """Ferrari 166 MM Barchetta Touring (1949) : empattement 2,20 m, longueur 3,61 m, largeur 1,52 m, hauteur ≈ 1,07 m
    (au pare-brise), voies 1,27 / 1,25 m, pneus 5.50-15 (Ø 0,66 m). Petite barquette à flancs tendus barrés d'une arête
    horizontale, museau rond à calandre ovale en grille à œufs, phares carénés, minuscule pare-brise, habitacle
    ouvert, pas de pare-chocs, jantes Borrani."""
    xf, xr, tr, r = 1.1, -1.1, 0.63, 0.33
    keys = [(-1.76, 0.42, 0.56, 0.64, 0.44, 0.52, 0.0, 2.4, 3.0, 0.0),
            (-1.64, 0.34, 0.62, 0.74, 0.62, 0.68, 0.02, 2.6, 4.0, 0.0),
            (-1.3, 0.3, 0.66, 0.8, 0.7, 0.74, 0.04, 2.8, 6.0, 0.0),
            (-0.6, 0.28, 0.68, 0.8, 0.72, 0.76, 0.05, 3.0, 7.0, 0.0),
            (0.4, 0.28, 0.68, 0.78, 0.72, 0.76, 0.05, 3.0, 7.0, 0.0),
            (1.2, 0.3, 0.66, 0.76, 0.7, 0.74, 0.03, 3.0, 6.0, 0.0),
            (1.6, 0.36, 0.6, 0.7, 0.58, 0.64, 0.0, 2.6, 4.0, 0.0),
            (1.76, 0.42, 0.54, 0.62, 0.38, 0.44, 0.0, 2.2, 3.0, 0.0)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.11, arches=[(xf, r), (xr, r)], arch_gap=0.05)
    cockpit(P, B, 0.12, -0.78, 0.56, -0.66, 0.84, 0.5)
    windshield_slope(P, 0.2, 0.79, 0.12, 0.98, 0.42)
    for sd in (1, -1):
        B.side_line(P, [(-1.66, 0.62), (1.66, 0.6)], sd, "Carrosserie", w=0.016, n=12)   # arête horizontale le long du flanc
        B.side_line(P, [(-1.66, 0.605), (1.66, 0.585)], sd, "Noir", w=0.005, n=12)
        B.door(P, 0.08, -0.62, 0.34, 0.73, sd, round_top=0.04, handle=False)
    B.top_outline(P, [(-1.7, 0.0), (-1.66, 0.3), (-1.3, 0.36), (-1.26, 0.0)])
    B.top_outline(P, [(0.3, 0.0), (0.32, 0.36), (1.5, 0.3), (1.6, 0.0)])
    gx = surf_x(B, 0.5, 0.0, 1.5, 2.0)
    oval_grille(P, gx - 0.045, 0.5, 0.22, 0.09, bars_z=8, bars_y=3)
    for sd in (1, -1):
        nose_lamp(P, B, 0.6, sd * 0.5, 1.3, 2.0, 0.075, depth=0.06)
        nose_lamp(P, B, 0.58, sd * 0.52, -1.4, -2.0, 0.04, sign=-1.0)
        ell(P, "Chrome", (-1.2, 0.79, sd * 0.36), (0.04, 0.02, 0.025), 6, 3)              # bouchon de réservoir (gauche)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.14)


# ================================================================== Lot 7 : les importées de la concession Hudson (1948-59)
# Les voitures européennes commandées à Genève et vendues chez Kowalski & Fils ; elles remplacent les maquettes
# en volumes simples de voitures_eu.gd (gardées en secours si un .glb manque).

def chevrons(P, x, y, hw, n=2, gap=0.07, t=0.02, drop=0.06):
    """double chevron Citroën posé à plat sur une face tournée vers l'avant."""
    for k in range(n):
        yy = y + k * gap
        for s in (1, -1):
            a = np.array([x, yy + drop, 0.0]); b = np.array([x, yy, s * hw])
            q = [a + [0, -t / 2, 0], b + [0, -t / 2, 0], b + [0, t / 2, 0], a + [0, t / 2, 0]]
            P.quad("Chrome", *(q if s > 0 else q[::-1]))


def stalk_lamp(P, x, y, z, r, y_base):
    """phare-bol sur un pied, posé sur l'aile ou la traverse."""
    ell(P, "Chrome", (x, y, z), (r * 0.85, r, r), 10, 6)
    ell(P, "Optiques", (x + r * 0.62, y, z), (0.035, r * 0.84, r * 0.84), 12, 4)
    box(P, "Chrome", (x, (y_base + y - r) / 2 + 0.01, z), (0.04, y - r - y_base + 0.04, 0.04))


def eu_2cv():
    """Citroën 2CV type A (1949) : empattement 2,40 m, longueur 3,78 m, largeur 1,48 m, hauteur 1,60 m, voies 1,26 m,
    pneus 125x400 (Ø 0,62 m). Capot ondulé étroit, ailes rapportées en demi-lune, phares-bols sur une traverse,
    caisse haute à toit de toile roulé (Carrosserie2), quatre portes, petite custode, aile arrière à jupe."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.22, -1.18, 0.63, 0.31
    keys = [(-1.82, 0.44, 0.74, 0.86, 0.5, 0.56, 0.0, 2.6, 4.0),
            (-1.7, 0.4, 0.8, 1.1, 0.58, 0.62, 0.08, 2.6, 4.0),
            (-1.3, 0.38, 0.84, 1.42, 0.62, 0.66, 0.16, 2.8, 4.0),
            (-0.7, 0.38, 0.86, 1.58, 0.62, 0.66, 0.2, 3.0, 4.0),
            (0.3, 0.38, 0.86, 1.6, 0.62, 0.66, 0.2, 3.0, 4.0),
            (0.7, 0.38, 0.86, 1.5, 0.62, 0.66, 0.18, 3.0, 4.0),
            (0.92, 0.42, 0.86, 1.06, 0.58, 0.62, 0.06, 3.0, 4.0),
            (1.15, 0.48, 0.84, 1.0, 0.42, 0.46, 0.04, 2.4, 4.0),
            (1.74, 0.52, 0.78, 0.92, 0.36, 0.4, 0.0, 2.2, 3.0),
            (1.84, 0.54, 0.72, 0.84, 0.28, 0.32, 0.0, 2.2, 3.0)]
    B = mk(keys, P, step=0.12)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-1.25 < x < 0.62 and B.P(x, u)[1] > 1.4) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, 0.62, 0.12, 0.92, 1.36, sd, slope_f=0.12)
        B.side_window(P, 0.04, -0.52, 0.92, 1.38, sd)
        B.side_window(P, -0.6, -0.92, 0.94, 1.28, sd, slope_b=0.2)
        B.door(P, 0.78, 0.08, 0.42, 1.42, sd, lean=0.1, round_top=0.05)
        B.door(P, 0.08, -0.56, 0.42, 1.42, sd, round_top=0.05)
    xa = B.x_where_top(1.08, 0.7, 0.92); xb = B.x_where_top(1.46, 0.7, 0.92)
    B.top_window(P, xa, xb, 0.56, 0.54, round_=0.4)
    ra = B.x_where_top(1.12, -1.7, -1.3); rb = B.x_where_top(1.3, -1.7, -1.3)
    B.top_window(P, ra, rb, 0.22, 0.2, round_=1.0, nx=4, nz=3)
    for z in (0.07, 0.15, 0.23, 0.31):                                                  # capot ondulé
        B.ribbon(P, "Noir", [(x, B.u_of_z(x, z), 1.0) for x in (0.96, 1.3, 1.6, 1.8)], w=0.01)
        B.ribbon(P, "Noir", [(x, B.u_of_z(x, z), -1.0) for x in (0.96, 1.3, 1.6, 1.8)], w=0.01)
    gx = surf_x(B, 0.62, 0.0, 1.6, 2.0)
    box(P, "Chrome", (gx - 0.01, 0.64, 0), (0.03, 0.2, 0.42))
    box(P, "Noir", (gx, 0.64, 0), (0.03, 0.17, 0.38))
    chevrons(P, gx + 0.018, 0.62, 0.14)
    FA = [(1.7, 0.52, 0.72), (1.55, 0.7, 0.74), (1.22, 0.78, 0.75), (0.9, 0.7, 0.74), (0.74, 0.5, 0.72)]
    FR = [(-0.78, 0.5, 0.72), (-0.92, 0.7, 0.74), (-1.18, 0.78, 0.75), (-1.5, 0.7, 0.74), (-1.72, 0.5, 0.72)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.48, depth=0.22, board_y=0.42)
        fender(P, xr, r, sd, FR, 0.56, depth=0.3, board_y=0.42, skirt=True)
        top, zm, zo = fender_surface(FR, 0.56, -1.66)
        flush_lamp(P, None, -1.66, top - 0.04, sd * zm, 0.04, 0.03, depth=0.03)
    skirt_panel(P, FR, 0.56, -0.86, -1.5, 0.42, depth=0.3, board_y=0.42)
    cyl(P, "Chrome", (1.6, 0.86, 0), 0.016, 1.0, "z", 8)                                  # traverse des phares
    for z in (0.46, -0.46):
        stalk_lamp(P, 1.62, 0.96, z, 0.085, 0.86)
    box(P, "Noir", (-0.02, 0.42, 0), (1.5, 0.05, 1.3))
    cyl(P, "Chrome", (1.9, 0.48, 0), 0.025, 1.16, "z", 8)                                 # pare-chocs tubulaires
    cyl(P, "Chrome", (-1.88, 0.5, 0), 0.025, 1.16, "z", 8)
    for z in (0.4, -0.4):
        box(P, "Chrome", (1.83, 0.48, z), (0.14, 0.02, 0.02)); box(P, "Chrome", (-1.83, 0.5, z), (0.1, 0.02, 0.02))
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.12, hub="Carrosserie")


def eu_4cv():
    """Renault 4CV (1948) : empattement 2,10 m, longueur 3,63-3,66 m, largeur 1,43 m, hauteur 1,47 m, voies 1,22 m,
    pneus 135x380 (Ø ≈ 0,61 m). Petite berline « motte de beurre » à moteur arrière, quatre portes (avant antagonistes),
    phares dans les ailes, moustaches chromées sur la face avant, ouïes sur les flancs arrière."""
    xf, xr, tr, r = 1.05, -1.05, 0.61, 0.305
    keys = [(-1.76, 0.42, 0.62, 0.74, 0.5, 0.58, 0.0, 2.4, 3.0, 0.52),
            (-1.64, 0.34, 0.68, 0.9, 0.6, 0.66, 0.06, 2.4, 3.0, 0.58),
            (-1.3, 0.3, 0.72, 1.18, 0.66, 0.7, 0.14, 2.6, 4.0, 0.6),
            (-0.8, 0.28, 0.74, 1.42, 0.68, 0.71, 0.2, 2.8, 4.0, 0.58),
            (0.1, 0.28, 0.74, 1.47, 0.68, 0.71, 0.2, 2.8, 4.0, 0.58),
            (0.45, 0.28, 0.74, 1.4, 0.68, 0.71, 0.18, 2.8, 4.0, 0.59),
            (0.78, 0.28, 0.74, 0.92, 0.68, 0.71, 0.04, 2.8, 4.0, 0.66),
            (1.4, 0.3, 0.7, 0.84, 0.64, 0.68, 0.0, 2.6, 4.0, 0.62),
            (1.7, 0.36, 0.62, 0.72, 0.52, 0.58, 0.0, 2.4, 3.0, 0.5),
            (1.78, 0.42, 0.56, 0.64, 0.36, 0.42, 0.0, 2.2, 2.6, 0.36)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.11, arches=[(xf, r), (xr, r)], arch_gap=0.05)
    for sd in (1, -1):
        B.side_window(P, 0.62, 0.08, 0.86, 1.3, sd, slope_f=0.18)
        B.side_window(P, 0.0, -0.62, 0.86, 1.32, sd, slope_b=0.1)
        B.door(P, 0.72, 0.04, 0.32, 1.36, sd, lean=0.2, round_top=0.05)
        B.door(P, 0.04, -0.68, 0.32, 1.36, sd, round_top=0.05)
        for i in range(5):                                                              # ouïes du moteur, sur l'aile arrière
            x = -1.32 - i * 0.07
            B.side_line(P, [(x, 0.5), (x, 0.66)], sd, "Chrome", w=0.008, n=1)
    xa = B.x_where_top(0.95, 0.45, 0.78); xb = B.x_where_top(1.38, 0.45, 0.78)
    B.top_window(P, xa, xb, 0.54, 0.5, round_=0.6)
    ra = B.x_where_top(1.0, -1.64, -0.8); rb = B.x_where_top(1.3, -1.64, -0.8)
    B.top_window(P, ra, rb, 0.34, 0.3, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(0.84, 0.0), (0.86, 0.46), (1.62, 0.36), (1.72, 0.0)])
    B.top_outline(P, [(-1.7, 0.0), (-1.66, 0.34), (-1.3, 0.42), (-1.26, 0.0)])
    for sd in (1, -1):
        nose_lamp(P, B, 0.6, sd * 0.5, 1.4, 2.0, 0.075, depth=0.06)
        nose_lamp(P, B, 0.6, sd * 0.56, -1.4, -2.0, 0.035, sign=-1.0)
        for k in range(3):                                                              # moustaches
            y = 0.44 + k * 0.045
            x0 = surf_x(B, y, sd * 0.05, 1.5, 2.0); x1 = surf_x(B, y, sd * 0.3, 1.5, 2.0)
            tube(P, "Chrome", [(x0 + 0.004, y, sd * 0.05), (x1 + 0.004, y, sd * 0.3)], 0.009, 6)
    fit_bumper(P, B, 0.42, 0.58, 1, h=0.04, d=0.035, wrap=0.14, n=10, attach=0.24)
    fit_bumper(P, B, 0.44, 0.58, -1, h=0.04, d=0.035, wrap=0.14, n=10, attach=0.24)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.12, hub="Carrosserie")


def eu_traction():
    """Citroën Traction Avant 11 Légère (1948) : empattement 2,91 m, longueur 4,45 m, largeur 1,62 m, hauteur 1,52 m,
    voies 1,34 / 1,31 m, pneus 165x400 (Ø 0,68 m). Très basse, pas de marchepied, longues ailes avant en vague,
    phares sur une traverse entre les ailes, calandre droite à doubles chevrons, capot à volets, quatre portes."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.5, -1.41, 0.66, 0.34
    keys = [(-2.1, 0.5, 0.82, 0.9, 0.5, 0.58, 0.0, 2.6, 3.0),
            (-2.0, 0.42, 0.86, 1.0, 0.62, 0.68, 0.04, 3.0, 4.0),
            (-1.75, 0.38, 0.9, 1.1, 0.68, 0.72, 0.08, 3.2, 4.0),
            (-1.45, 0.36, 0.92, 1.36, 0.7, 0.73, 0.15, 3.2, 4.0),
            (-1.1, 0.36, 0.92, 1.5, 0.7, 0.73, 0.18, 3.4, 4.0),
            (0.05, 0.36, 0.92, 1.52, 0.7, 0.73, 0.18, 3.4, 4.0),
            (0.3, 0.36, 0.92, 1.46, 0.7, 0.73, 0.16, 3.2, 4.0),
            (0.62, 0.4, 0.92, 1.02, 0.62, 0.66, 0.04, 2.8, 4.0),
            (0.9, 0.46, 0.9, 1.0, 0.44, 0.48, 0.02, 2.8, 5.0),
            (1.98, 0.5, 0.86, 0.96, 0.4, 0.44, 0.0, 2.8, 5.0),
            (2.06, 0.52, 0.84, 0.94, 0.36, 0.4, 0.0, 2.6, 4.0)]
    B = mk(keys, P, step=0.13)
    for sd in (1, -1):
        B.side_window(P, 0.24, -0.32, 0.98, 1.4, sd, slope_f=0.16)
        B.side_window(P, -0.42, -0.98, 0.98, 1.42, sd)
        B.side_window(P, -1.06, -1.32, 1.0, 1.34, sd, slope_b=0.2)
        B.door(P, 0.52, -0.37, 0.42, 1.45, sd, lean=0.3, round_top=0.05)
        B.door(P, -0.37, -1.02, 0.42, 1.45, sd, round_top=0.05)
        for i in range(8):                                                              # volets du capot
            x = 1.1 + i * 0.09
            B.side_line(P, [(x, 0.7), (x, 0.84)], sd, "Noir", w=0.012, n=1)
    xa = B.x_where_top(1.04, 0.3, 0.62); xb = B.x_where_top(1.42, 0.3, 0.62)
    B.top_window(P, xa, xb, 0.6, 0.56, round_=0.4)
    B.center_line(P, "Chrome", xa, xb, 6, 0.012)
    ra = B.x_where_top(1.12, -1.75, -1.1); rb = B.x_where_top(1.4, -1.75, -1.1)
    B.top_window(P, ra, rb, 0.32, 0.28, round_=1.0, nx=5, nz=3)
    B.top_outline(P, [(-2.04, 0.0), (-2.0, 0.42), (-1.66, 0.54), (-1.62, 0.0)])
    B.center_line(P, "Noir", 0.92, 1.98, 8, 0.008)
    tapered_grille(P, 2.06, 0.5, 0.92, 0.22, 0.18, bars=9, d=0.08)
    chevrons(P, 2.122, 0.8, 0.15, gap=0.06, drop=0.05)
    FA = [(2.2, 0.6, 0.76), (2.14, 0.76, 0.79), (1.92, 0.86, 0.8), (1.5, 0.9, 0.81), (1.0, 0.82, 0.8), (0.62, 0.6, 0.79), (0.42, 0.46, 0.77)]
    FR = [(-0.84, 0.46, 0.78), (-0.98, 0.68, 0.8), (-1.41, 0.8, 0.81), (-1.85, 0.72, 0.8), (-2.1, 0.5, 0.76)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.42, depth=0.3, board_y=0.42)
        fender(P, xr, r, sd, FR, 0.56, depth=0.3, board_y=0.42)
        top, zm, zo = fender_surface(FR, 0.56, -2.0)
        flush_lamp(P, None, -2.0, top - 0.04, sd * zm, 0.05, 0.035, depth=0.03)
    skirt_panel(P, FA, 0.42, 1.08, 0.44, 0.42, depth=0.3, board_y=0.42)
    box(P, "Carrosserie", (-0.2, 0.42, 0), (1.2, 0.08, 1.46))
    lamp_bar(P, 2.06, 0.78, 0.54, 0.66, 0.11)
    S.bumper(P, 2.26, 0.5, 0.78, h=0.06, d=0.045, wrap=0.1, sign=1, n=10)
    S.bumper(P, -2.18, 0.52, 0.76, h=0.06, d=0.045, wrap=0.1, sign=-1, n=10)
    brackets(P, 2.24, 0.5, (0.36, -0.36), 0.2, 1.0)
    brackets(P, -2.16, 0.52, (0.36, -0.36), 0.12, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.15, hub="Carrosserie")


def eu_beetle():
    """Volkswagen Type 1 « Coccinelle » Export (1949) : empattement 2,40 m, longueur 4,07 m, largeur 1,54 m,
    hauteur 1,50 m, voies 1,29 / 1,25 m, pneus 5.00-16 (Ø 0,66 m). Caisse en dôme, ailes rondes rapportées avec phares
    sur le dessus, marchepieds, lunette arrière en deux parties (« bretzel »), capot moteur à ouïes, pare-chocs à lames."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.15, -1.25, 0.63, 0.33
    keys = [(-1.98, 0.48, 0.62, 0.74, 0.4, 0.46, 0.0, 2.2, 3.0),
            (-1.88, 0.4, 0.68, 0.9, 0.5, 0.56, 0.06, 2.2, 3.0),
            (-1.58, 0.36, 0.74, 1.14, 0.58, 0.64, 0.14, 2.4, 3.0),
            (-1.0, 0.34, 0.78, 1.42, 0.62, 0.66, 0.22, 2.6, 4.0),
            (-0.3, 0.34, 0.78, 1.5, 0.62, 0.66, 0.24, 2.6, 4.0),
            (0.2, 0.34, 0.78, 1.46, 0.62, 0.66, 0.22, 2.6, 4.0),
            (0.55, 0.36, 0.78, 1.2, 0.6, 0.64, 0.14, 2.6, 4.0),
            (0.75, 0.38, 0.76, 0.92, 0.56, 0.6, 0.06, 2.4, 4.0),
            (1.6, 0.42, 0.66, 0.78, 0.44, 0.5, 0.0, 2.2, 3.0),
            (1.86, 0.48, 0.56, 0.64, 0.3, 0.34, 0.0, 2.0, 2.6)]
    B = mk(keys, P, step=0.12)
    for sd in (1, -1):
        B.side_window(P, 0.42, -0.42, 0.86, 1.3, sd, slope_f=0.24, slope_b=0.04)
        B.side_window(P, -0.5, -1.0, 0.86, 1.28, sd, slope_b=0.26)
        B.door(P, 0.62, -0.46, 0.42, 1.34, sd, lean=0.32, round_top=0.05)
    xa = B.x_where_top(0.95, 0.55, 0.75); xb = B.x_where_top(1.22, 0.55, 0.75)
    B.top_window(P, xa, xb, 0.5, 0.46, round_=0.5)
    for s2 in (1, -1):                                                                  # « bretzel » : deux petites lunettes
        ra = B.x_where_top(1.2, -1.58, -1.0); rb = B.x_where_top(1.34, -1.58, -1.0)
        rows = []
        for i in range(4):
            x = ra + (rb - ra) * i / 3
            rows.append([(x, B.u_of_z(x, 0.2), s2), (x, B.u_of_z(x, 0.04), s2)][::s2])
        B.grid(P, "Verre", rows, 0.012)
        B.ribbon(P, "Chrome", [(ra, B.u_of_z(ra, 0.2), s2), (rb, B.u_of_z(rb, 0.2), s2), (rb, B.u_of_z(rb, 0.04), s2), (ra, B.u_of_z(ra, 0.04), s2)], w=0.01, off=0.014, closed=True)
    B.top_outline(P, [(0.8, 0.0), (0.82, 0.36), (1.68, 0.26), (1.8, 0.0)])
    B.center_line(P, "Chrome", 1.0, 1.84, 6, 0.012)
    B.top_outline(P, [(-1.9, 0.0), (-1.86, 0.3), (-1.42, 0.36), (-1.38, 0.0)])
    for i in range(4):                                                                  # ouïes du capot moteur
        x = -1.5 - i * 0.05
        B.ribbon(P, "Noir", [(x, B.u_of_z(x, 0.1), 1.0), (x, 1.0, 1.0), (x, B.u_of_z(x, 0.1), -1.0)], w=0.007)
    FA = [(1.92, 0.56, 0.7), (1.85, 0.7, 0.73), (1.6, 0.82, 0.76), (1.15, 0.86, 0.77), (0.72, 0.74, 0.76), (0.5, 0.5, 0.74)]
    FR = [(-0.62, 0.5, 0.74), (-0.84, 0.72, 0.77), (-1.25, 0.84, 0.78), (-1.68, 0.76, 0.76), (-1.96, 0.54, 0.7)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.42, depth=0.28, board_y=0.42)
        fender(P, xr, r, sd, FR, 0.5, depth=0.3, board_y=0.42)
        top, zm, zo = fender_surface(FA, 0.42, 1.72)
        lamp(P, 1.72, top - 0.06, sd * zm, 0.08, 0.08)
        top, zm, zo = fender_surface(FR, 0.5, -1.8)
        flush_lamp(P, None, -1.8, top + 0.0, sd * zm, 0.035, 0.025, depth=0.03)
    running_board(P, 0.5, -0.64, 0.42, 0.62, 0.76)
    S.bumper(P, 1.98, 0.44, 0.7, h=0.07, d=0.04, wrap=0.12, sign=1, n=10)
    S.bumper(P, -2.06, 0.46, 0.7, h=0.07, d=0.04, wrap=0.12, sign=-1, n=10)
    brackets(P, 1.96, 0.44, (0.4, -0.4), 0.3, 1.0)
    brackets(P, -2.04, 0.46, (0.4, -0.4), 0.2, -1.0)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.13, hub="Carrosserie")


def eu_mgtd():
    """MG TD (1950), roadster capote repliée : empattement 2,39 m, longueur 3,68 m, largeur 1,49 m, hauteur 1,34 m,
    voies 1,21 / 1,27 m, pneus 5.50-15 (Ø 0,66 m). Haute calandre à lamelles, capot étroit à persiennes, phares sur pieds,
    ailes en vague jusqu'aux marchepieds, portes échancrées, réservoir et roue de secours à l'arrière."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.3, -1.09, 0.62, 0.33
    keys = [(-1.58, 0.52, 0.84, 0.96, 0.44, 0.48, 0.0, 3.0, 5.0),
            (-1.3, 0.48, 0.86, 0.96, 0.56, 0.6, 0.0, 3.4, 6.0),
            (-0.2, 0.46, 0.86, 0.94, 0.56, 0.6, 0.0, 3.4, 6.0),
            (0.2, 0.48, 0.86, 0.98, 0.5, 0.54, 0.0, 3.4, 6.0),
            (0.38, 0.52, 0.88, 1.0, 0.34, 0.36, 0.0, 3.4, 8.0),
            (1.6, 0.56, 0.9, 1.02, 0.32, 0.34, 0.0, 3.4, 8.0),
            (1.66, 0.56, 0.9, 1.02, 0.3, 0.32, 0.0, 3.4, 8.0)]
    B = mk(keys, P, step=0.12)
    cockpit(P, B, 0.12, -0.86, 0.5, -0.8, 1.04, 0.48, top_x=-1.02, top_mat="Toile", top_y=1.0)
    windshield_slope(P, 0.24, 0.98, 0.2, 1.32, 0.5)
    for z in (0.51, -0.51):
        tube(P, "Chrome", [(0.25, 0.96, z), (0.19, 1.33, z)], 0.012, 6)
    for sd in (1, -1):
        B.door(P, 0.12, -0.5, 0.52, 0.9, sd, round_top=0.04)
        for i in range(9):                                                              # persiennes du capot
            x = 0.6 + i * 0.1
            B.side_line(P, [(x, 0.8), (x, 0.94)], sd, "Noir", w=0.012, n=1)
    B.center_line(P, "Chrome", 0.4, 1.64, 8, 0.008)
    # calandre droite à lamelles, bouchon de radiateur
    box(P, "Chrome", (1.7, 0.86, 0), (0.07, 0.5, 0.42))
    box(P, "Noir", (1.73, 0.85, 0), (0.03, 0.42, 0.34))
    for i in range(9):
        box(P, "Chrome", (1.745, 0.85, -0.14 + i * 0.035), (0.01, 0.42, 0.01))
    ell(P, "Chrome", (1.7, 1.13, 0), (0.05, 0.03, 0.05), 8, 3)
    FA = [(1.82, 0.62, 0.7), (1.7, 0.8, 0.73), (1.3, 0.88, 0.75), (0.95, 0.8, 0.74), (0.6, 0.6, 0.72), (0.4, 0.5, 0.7)]
    FR = [(-0.56, 0.5, 0.7), (-0.74, 0.72, 0.74), (-1.09, 0.82, 0.75), (-1.42, 0.74, 0.74), (-1.62, 0.54, 0.7)]
    for sd in (1, -1):
        fender(P, xf, r, sd, FA, 0.4, depth=0.18, board_y=0.48)
        fender(P, xr, r, sd, FR, 0.5, depth=0.22, board_y=0.48)
        top, zm, zo = fender_surface(FA, 0.4, 1.62)
        stalk_lamp(P, 1.62, 1.0, sd * 0.46, 0.09, top - 0.02)
        top, zm, zo = fender_surface(FR, 0.5, -1.5)
        fender_lamp(P, FR, -1.5, 0.5)
    running_board(P, 0.42, -0.58, 0.48, 0.5, 0.72)
    spare(P, -1.68, 0.86, 0, r=0.32)
    S.bumper(P, 1.88, 0.5, 0.66, h=0.05, d=0.04, wrap=0.06, sign=1, n=10)
    brackets(P, 1.84, 0.5, (0.3, -0.3), 0.2, 1.0)
    for z in (0.5, -0.5):
        box(P, "Chrome", (-1.66, 0.52, z), (0.12, 0.08, 0.04))                            # butoirs arrière
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.14, hub="Carrosserie")


def eu_landrover():
    """Land Rover Series I 80 in (1949), bâche : empattement 2,03 m, longueur 3,35 m, largeur 1,55 m, hauteur 1,87 m
    (bâche), voies 1,27 m, pneus 6.00-16 (Ø 0,72 m). Tout en panneaux plats d'aluminium : ailes avant plates, grille
    grillagée avec les phares derrière (modèles 1948-50), roue de secours sur le capot, pare-brise rabattable,
    benne arrière couverte d'une bâche (Carrosserie2)."""
    P = Part("Carrosserie")
    xf, xr, tr, r = 1.02, -1.01, 0.635, 0.36
    # benne et habitacle, capot, ailes
    box(P, "Carrosserie", (-0.7, 0.8, 0), (1.9, 0.56, 1.42))                              # benne
    box(P, "Carrosserie", (0.24, 0.86, 0), (0.1, 0.66, 1.42))                             # tablier
    box(P, "Carrosserie", (0.82, 0.92, 0), (1.12, 0.36, 0.86))                            # capot
    box(P, "Noir", (0.82, 1.105, 0), (1.0, 0.012, 0.8))
    for sd in (1, -1):
        box(P, "Carrosserie", (0.86, 0.94, sd * 0.6), (1.32, 0.04, 0.36))                  # dessus d'aile, plat
        box(P, "Carrosserie", (0.86, 0.8, sd * 0.77), (1.32, 0.3, 0.03))                   # flanc d'aile
        box(P, "Carrosserie", (-1.01, 0.62, sd * 0.69), (0.9, 0.2, 0.16))                  # passage de roue arrière
        box(P, "Noir", (-0.36, 0.56, sd * 0.72), (0.5, 0.04, 0.12))                        # marchepied
        box(P, "Noir", (0.24, 0.8, sd * 0.72), (0.04, 0.5, 0.012))                         # charnières
    # face avant : grille grillagée entre les ailes, phares derrière
    box(P, "Carrosserie", (1.52, 0.78, 0), (0.04, 0.6, 0.86))
    box(P, "Noir", (1.545, 0.8, 0), (0.02, 0.44, 0.6))
    for i in range(7):
        box(P, "Carrosserie", (1.56, 0.6 + i * 0.065, 0), (0.012, 0.012, 0.6))
    for i in range(9):
        box(P, "Carrosserie", (1.56, 0.8, -0.28 + i * 0.07), (0.012, 0.44, 0.012))
    for z in (0.18, -0.18):
        lamp(P, 1.53, 0.84, z, 0.085, 0.04)
    box(P, "Carrosserie", (1.5, 0.84, 0.0), (0.06, 0.06, 1.54))                            # traverse sous les ailes
    box(P, "Noir", (1.64, 0.5, 0), (0.08, 0.14, 1.5))                                     # pare-chocs
    for z in (0.45, -0.45):
        box(P, "Noir", (1.58, 0.5, z), (0.1, 0.1, 0.1))
    cyl(P, "Caoutchouc", (0.85, 1.18, 0), 0.34, 0.15, "y", 16)                           # roue de secours sur le capot
    cyl(P, "Carrosserie", (0.85, 1.26, 0), 0.22, 0.03, "y", 12)
    # pare-brise rabattable, deux glaces
    box(P, "Carrosserie", (0.28, 1.4, 0), (0.05, 0.5, 1.4))
    for z in (0.34, -0.34):
        box(P, "Verre", (0.3, 1.4, z), (0.02, 0.4, 0.6))
    # bâche sur arceaux, de l'habitacle à l'arrière
    box(P, "Carrosserie2", (-0.62, 1.42, 0), (1.76, 0.66, 1.44))
    ell(P, "Carrosserie2", (-0.62, 1.74, 0), (0.88, 0.1, 0.72), 10, 4)
    for sd in (1, -1):
        box(P, "Verre", (-0.05, 1.45, sd * 0.725), (0.4, 0.28, 0.01))
        box(P, "Noir", (-0.62, 1.12, sd * 0.725), (1.76, 0.02, 0.01))
    box(P, "Noir", (-1.66, 0.6, 0), (0.06, 0.1, 1.3))                                     # traverse arrière
    for z in (0.56, -0.56):
        taillamp(P, -1.66, 0.84, z, 0.035)
    return [P] + wheels4(xf, xr, tr, r, style="militaire", width=0.17)


def eu_healey():
    """Austin-Healey 100 BN1 (1953), capote repliée : empattement 2,29 m, longueur 3,84 m, largeur 1,54 m, hauteur 1,24 m
    (capote levée), voies 1,24 / 1,29 m, pneus 5.90-15 (Ø 0,66 m). Roadster bas, aile avant qui plonge sur la portière et
    remonte sur la hanche arrière, calandre en écu ovale à barreaux, phares en haut des ailes, pare-brise bas."""
    xf, xr, tr, r = 1.12, -1.17, 0.63, 0.33
    keys = [(-1.88, 0.42, 0.58, 0.66, 0.46, 0.54, 0.0, 2.4, 3.0),
            (-1.76, 0.34, 0.64, 0.78, 0.6, 0.66, 0.02, 2.6, 4.0),
            (-1.4, 0.3, 0.7, 0.86, 0.7, 0.75, 0.04, 3.0, 6.0),
            (-0.9, 0.28, 0.72, 0.84, 0.72, 0.76, 0.04, 3.2, 7.0),
            (-0.4, 0.28, 0.7, 0.78, 0.72, 0.76, 0.04, 3.2, 7.0),
            (0.3, 0.28, 0.7, 0.79, 0.72, 0.76, 0.04, 3.2, 7.0),
            (0.8, 0.3, 0.72, 0.84, 0.7, 0.75, 0.03, 3.0, 7.0),
            (1.5, 0.32, 0.68, 0.8, 0.64, 0.7, 0.0, 2.8, 5.0),
            (1.8, 0.38, 0.6, 0.7, 0.5, 0.56, 0.0, 2.4, 3.0),
            (1.88, 0.42, 0.54, 0.62, 0.34, 0.4, 0.0, 2.2, 2.6)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.11, arches=[(xf, r), (xr, r)], arch_gap=0.05)
    cockpit(P, B, 0.36, -0.78, 0.56, -0.7, 0.86, 0.5, top_x=-0.96, top_mat="Toile", top_y=0.84)
    windshield_slope(P, 0.42, 0.82, 0.3, 1.06, 0.58)
    for z in (0.59, -0.59):
        tube(P, "Chrome", [(0.43, 0.8, z), (0.29, 1.07, z)], 0.01, 6)
    for sd in (1, -1):
        B.door(P, 0.3, -0.56, 0.32, 0.74, sd, round_top=0.04)
        B.side_line(P, [(1.0, 0.62), (0.3, 0.6), (-0.6, 0.6), (-1.2, 0.64)], sd, "Chrome", w=0.008, n=6)   # jonc en lance
    B.top_outline(P, [(0.56, 0.0), (0.58, 0.4), (1.62, 0.32), (1.72, 0.0)])
    B.top_outline(P, [(-1.8, 0.0), (-1.76, 0.32), (-1.3, 0.4), (-1.26, 0.0)])
    gx = surf_x(B, 0.46, 0.0, 1.5, 2.1)
    oval_grille(P, gx - 0.045, 0.47, 0.24, 0.1, bars_z=9, bars_y=0)
    for sd in (1, -1):
        nose_lamp(P, B, 0.62, sd * 0.54, 1.4, 2.1, 0.08, depth=0.06)
        nose_lamp(P, B, 0.6, sd * 0.56, -1.5, -2.1, 0.035, sign=-1.0)
    fit_bumper(P, B, 0.44, 0.6, 1, wrap=0.1, n=10, guards=(0.2, -0.2), gh=0.12, attach=0.26)
    fit_bumper(P, B, 0.46, 0.6, -1, wrap=0.1, n=10, guards=(0.2, -0.2), gh=0.12, attach=0.26)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="simple", width=0.14)


def eu_ds():
    """Citroën DS 19 (1955) : empattement 3,125 m, longueur 4,80 m, largeur 1,79 m, hauteur 1,47 m, voies 1,50 / 1,30 m,
    pneus 165x400 / 155x400 (Ø 0,66 m). Nez de requin plongeant, pare-brise panoramique, montants fins, pavillon en
    plastique d'une autre teinte (Carrosserie2) avec les clignotants « trompettes » au bout, roues arrière carénées."""
    xf, xr, r = 1.56, -1.565, 0.33
    keys = [(-2.38, 0.46, 0.66, 0.78, 0.52, 0.6, 0.0, 2.6, 3.0, 0.56),
            (-2.26, 0.4, 0.72, 0.88, 0.66, 0.72, 0.04, 2.8, 4.0, 0.66),
            (-1.9, 0.34, 0.78, 0.98, 0.78, 0.84, 0.06, 3.0, 5.0, 0.76),
            (-1.5, 0.32, 0.82, 1.12, 0.82, 0.88, 0.1, 3.0, 6.0, 0.72),
            (-1.12, 0.32, 0.84, 1.38, 0.84, 0.89, 0.18, 3.0, 6.0, 0.68),
            (-0.4, 0.32, 0.84, 1.47, 0.84, 0.89, 0.2, 3.2, 6.0, 0.66),
            (0.3, 0.32, 0.84, 1.46, 0.84, 0.89, 0.2, 3.2, 6.0, 0.66),
            (0.55, 0.32, 0.84, 1.3, 0.84, 0.89, 0.16, 3.0, 6.0, 0.7),
            (0.85, 0.32, 0.82, 0.92, 0.82, 0.88, 0.0, 3.2, 6.0, 0.84),
            (1.6, 0.34, 0.76, 0.84, 0.78, 0.84, 0.0, 3.0, 5.0, 0.8),
            (2.15, 0.38, 0.62, 0.68, 0.66, 0.72, 0.0, 2.6, 3.0, 0.66),
            (2.36, 0.42, 0.5, 0.56, 0.44, 0.5, 0.0, 2.2, 2.4, 0.44)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.12, arches=[(xf, r)], arch_gap=0.06)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-1.2 < x < 0.5 and u > 0.45 and B.P(x, u)[1] > 1.36) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, 0.5, -0.34, 0.94, 1.34, sd, slope_f=0.28)
        B.side_window(P, -0.42, -1.08, 0.94, 1.36, sd, slope_b=0.22)
        B.door(P, 0.84, -0.38, 0.36, 1.38, sd, lean=0.4, round_top=0.05)
        B.door(P, -0.38, -1.12, 0.36, 1.38, sd, round_top=0.05)
        B.side_line(P, [(-1.12, 0.36), (-1.18, 0.56), (-1.4, 0.68), (-1.8, 0.68), (-2.0, 0.56), (-2.04, 0.36)], sd, "Noir", w=0.01, n=3)   # jupe arrière
        tp = B.P(-1.14, B.u_of_y(-1.14, 1.33), sd)
        ell(P, "Feux", (tp[0], tp[1], tp[2] - sd * 0.01), (0.09, 0.03, 0.035), 8, 3)      # « trompettes », au bout du pavillon
        nose_lamp(P, B, 0.62, sd * 0.6, 1.9, 2.5, 0.08, depth=0.06)
        nose_lamp(P, B, 0.72, sd * 0.62, -2.0, -2.5, 0.04, sign=-1.0)
    xa = B.x_where_top(0.96, 0.55, 0.85); xb = B.x_where_top(1.38, 0.3, 0.55)
    B.top_window(P, xa, xb, 0.76, 0.66, round_=0.5)                                      # pare-brise panoramique
    ra = B.x_where_top(1.0, -1.9, -1.12); rb = B.x_where_top(1.3, -1.5, -1.12)
    B.top_window(P, ra, rb, 0.58, 0.5, round_=0.7, nx=5, nz=4)
    B.top_outline(P, [(-2.3, 0.0), (-2.26, 0.36), (-1.66, 0.5), (-1.62, 0.0)])
    B.top_outline(P, [(0.9, 0.0), (0.92, 0.6), (2.2, 0.46), (2.3, 0.0)])
    for z in (0.12, -0.12):                                                               # entrées d'air sous le nez
        x2 = surf_x(B, 0.44, z, 1.9, 2.5)
        box(P, "Noir", (x2 - 0.01, 0.44, z), (0.03, 0.04, 0.16))
    fit_bumper(P, B, 0.42, 0.74, 1, h=0.05, d=0.04, wrap=0.2, n=12, guards=(0.28, -0.28), gh=0.12)
    fit_bumper(P, B, 0.46, 0.66, -1, h=0.05, d=0.04, wrap=0.16, n=12)
    global LAST
    LAST = B
    return [P, wheel("Roue_AVD", xf, 0.75, r, width=0.14, style="disque", hub="Carrosserie"),
            wheel("Roue_AVG", xf, -0.75, r, width=0.14, style="disque", hub="Carrosserie"),
            wheel("Roue_ARD", xr, 0.65, r, width=0.13, style="disque", hub="Carrosserie"),
            wheel("Roue_ARG", xr, -0.65, r, width=0.13, style="disque", hub="Carrosserie")]


def eu_fiat500():
    """Fiat Nuova 500 (1957) : empattement 1,84 m, longueur 2,97 m, largeur 1,32 m, hauteur 1,32 m, voies 1,12 / 1,13 m,
    pneus 125x12 (Ø 0,53 m). Petit œuf à moteur arrière, toit en toile ouvrant sur toute la longueur (Carrosserie2),
    phares dans la face avant, moustaches chromées, capot moteur à ouïes, deux portes."""
    xf, xr, tr, r = 0.92, -0.92, 0.56, 0.265
    keys = [(-1.46, 0.36, 0.56, 0.66, 0.42, 0.5, 0.0, 2.4, 3.0, 0.44),
            (-1.36, 0.28, 0.62, 0.82, 0.54, 0.6, 0.08, 2.4, 3.0, 0.52),
            (-1.08, 0.24, 0.66, 1.1, 0.6, 0.64, 0.16, 2.6, 4.0, 0.54),
            (-0.6, 0.22, 0.68, 1.3, 0.62, 0.66, 0.22, 2.8, 4.0, 0.52),
            (0.05, 0.22, 0.68, 1.32, 0.62, 0.66, 0.22, 2.8, 4.0, 0.52),
            (0.3, 0.22, 0.68, 1.24, 0.62, 0.66, 0.2, 2.8, 4.0, 0.53),
            (0.55, 0.24, 0.68, 0.84, 0.62, 0.66, 0.04, 2.8, 4.0, 0.62),
            (1.2, 0.28, 0.6, 0.72, 0.56, 0.6, 0.0, 2.6, 3.0, 0.56),
            (1.42, 0.34, 0.52, 0.6, 0.42, 0.48, 0.0, 2.2, 2.6, 0.42)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.1, arches=[(xf, r), (xr, r)], arch_gap=0.04)
    def mf(x, u, B=B):
        return "Carrosserie2" if (-0.85 < x < 0.22 and u > 0.6 and B.P(x, u)[1] > 1.24) else None
    P.tris = {}; B.matfn = mf; B.build(P)
    for sd in (1, -1):
        B.side_window(P, 0.3, -0.42, 0.78, 1.16, sd, slope_f=0.2, slope_b=0.04)
        B.side_window(P, -0.5, -0.86, 0.79, 1.12, sd, slope_b=0.2)
        B.door(P, 0.5, -0.46, 0.28, 1.2, sd, lean=0.32, round_top=0.05)
        for i in range(4):
            x = -1.12 - i * 0.05
            B.side_line(P, [(x, 0.48), (x, 0.6)], sd, "Noir", w=0.008, n=1)
    xa = B.x_where_top(0.88, 0.3, 0.55); xb = B.x_where_top(1.2, 0.3, 0.55)
    B.top_window(P, xa, xb, 0.5, 0.46, round_=0.6)
    ra = B.x_where_top(0.92, -1.36, -0.6); rb = B.x_where_top(1.12, -1.36, -0.6)
    B.top_window(P, ra, rb, 0.3, 0.26, round_=1.0, nx=4, nz=3)
    B.top_outline(P, [(0.62, 0.0), (0.64, 0.34), (1.3, 0.26), (1.38, 0.0)])
    B.top_outline(P, [(-1.4, 0.0), (-1.36, 0.28), (-1.08, 0.34), (-1.04, 0.0)])
    for i in range(6):
        x = -1.14 - i * 0.04
        B.ribbon(P, "Noir", [(x, B.u_of_z(x, 0.14), 1.0), (x, 1.0, 1.0), (x, B.u_of_z(x, 0.14), -1.0)], w=0.007)
    for sd in (1, -1):
        nose_lamp(P, B, 0.52, sd * 0.42, 1.2, 1.7, 0.07, depth=0.05)
        nose_lamp(P, B, 0.5, sd * 0.46, -1.2, -1.7, 0.03, sign=-1.0)
        y = 0.5
        x0 = surf_x(B, y, sd * 0.04, 1.2, 1.7); x1 = surf_x(B, y, sd * 0.3, 1.2, 1.7)
        tube(P, "Chrome", [(x0 + 0.004, y, sd * 0.04), (x1 + 0.004, y, sd * 0.3)], 0.009, 6)
    ell(P, "Chrome", (surf_x(B, 0.56, 0.0, 1.2, 1.7), 0.56, 0), (0.02, 0.04, 0.05), 8, 3)
    fit_bumper(P, B, 0.36, 0.5, 1, h=0.035, d=0.03, wrap=0.12, n=10, attach=0.22)
    fit_bumper(P, B, 0.38, 0.5, -1, h=0.035, d=0.03, wrap=0.12, n=10, attach=0.22)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.11, hub="Carrosserie")


def eu_mini():
    """Austin Seven / Morris Mini-Minor (1959) : empattement 2,03 m, longueur 3,05 m, largeur 1,41 m, hauteur 1,35 m,
    voies 1,21 / 1,16 m, pneus 5.20-10 (Ø 0,51 m). Boîte à roues aux quatre coins, joints de tôle apparents
    (montants et bas de caisse), calandre à moustache, phares dans les ailes, glaces coulissantes, toit plat."""
    xf, xr, tr, r = 1.0, -1.03, 0.6, 0.255
    keys = [(-1.5, 0.3, 0.6, 0.74, 0.62, 0.66, 0.0, 4.0, 6.0, 0.62),
            (-1.44, 0.26, 0.66, 0.8, 0.66, 0.7, 0.0, 4.0, 6.0, 0.66),
            (-1.3, 0.24, 0.68, 0.82, 0.68, 0.7, 0.02, 4.0, 6.0, 0.66),
            (-1.2, 0.24, 0.7, 1.26, 0.68, 0.7, 0.1, 4.0, 6.0, 0.6),
            (0.3, 0.24, 0.7, 1.33, 0.68, 0.7, 0.12, 4.0, 6.0, 0.6),
            (0.52, 0.24, 0.7, 1.26, 0.68, 0.7, 0.1, 4.0, 6.0, 0.61),
            (0.8, 0.24, 0.7, 0.86, 0.68, 0.7, 0.02, 4.0, 6.0, 0.67),
            (1.4, 0.26, 0.66, 0.82, 0.66, 0.7, 0.0, 4.0, 6.0, 0.66),
            (1.5, 0.3, 0.6, 0.74, 0.6, 0.64, 0.0, 3.0, 4.0, 0.6)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.1, arches=[(xf, r), (xr, r)], arch_gap=0.04)
    for sd in (1, -1):
        B.side_window(P, 0.48, -0.34, 0.8, 1.18, sd, slope_f=0.14)
        B.side_window(P, -0.42, -1.1, 0.8, 1.18, sd, slope_b=0.06)
        B.door(P, 0.72, -0.38, 0.26, 1.22, sd, lean=0.12, round_top=0.04)
        B.side_line(P, [(0.82, 0.3), (0.82, 0.72)], sd, "Carrosserie", w=0.018, n=2)      # joint de tôle apparent
        B.side_line(P, [(-1.36, 0.3), (1.36, 0.3)], sd, "Carrosserie", w=0.016, n=8)
    xa = B.x_where_top(0.9, 0.52, 0.8); xb = B.x_where_top(1.22, 0.52, 0.8)
    B.top_window(P, xa, xb, 0.6, 0.56, round_=0.4)
    ra = B.x_where_top(0.88, -1.3, -1.2); rb = B.x_where_top(1.2, -1.3, -1.2)
    B.top_window(P, ra, rb, 0.5, 0.48, round_=0.6, nx=4, nz=3)
    B.top_outline(P, [(0.86, 0.0), (0.88, 0.5), (1.42, 0.46), (1.46, 0.0)])
    gx = surf_x(B, 0.56, 0.0, 1.3, 1.7)
    box(P, "Chrome", (gx - 0.01, 0.56, 0), (0.03, 0.2, 0.56))
    box(P, "Noir", (gx, 0.56, 0), (0.03, 0.16, 0.5))
    for i in range(5):
        box(P, "Chrome", (gx + 0.012, 0.49 + i * 0.035, 0), (0.01, 0.01, 0.5))
    for sd in (1, -1):
        nose_lamp(P, B, 0.62, sd * 0.5, 1.2, 1.7, 0.07, depth=0.06)
        nose_lamp(P, B, 0.58, sd * 0.58, -1.2, -1.7, 0.035, sign=-1.0)
    fit_bumper(P, B, 0.36, 0.66, 1, h=0.04, d=0.035, wrap=0.08, n=10, guards=(0.24, -0.24), gh=0.1, attach=0.26)
    fit_bumper(P, B, 0.36, 0.66, -1, h=0.04, d=0.035, wrap=0.08, n=10, guards=(0.24, -0.24), gh=0.1, attach=0.26)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.12, hub="Carrosserie")


def merc180():
    """Mercedes-Benz 180 « Ponton » W120 (1953) : empattement 2,65 m, longueur 4,46 m, largeur 1,74 m, hauteur 1,56 m,
    voies 1,42 / 1,45 m, pneus 6.40-13 (Ø 0,64 m). Caisse ponton à flancs pleins, haute calandre étroite à barreaux
    coiffée de l'étoile entre deux grilles basses, phares ronds dans les ailes, jonc chromé, quatre portes."""
    xf, xr, tr, r = 1.35, -1.3, 0.72, 0.32
    keys = [(-2.18, 0.44, 0.74, 0.84, 0.66, 0.74, 0.0, 3.0, 4.0, 0.72),
            (-2.06, 0.36, 0.8, 0.92, 0.78, 0.84, 0.0, 3.4, 6.0, 0.8),
            (-1.7, 0.34, 0.84, 0.98, 0.82, 0.87, 0.0, 3.8, 7.0, 0.84),
            (-1.3, 0.32, 0.86, 1.1, 0.82, 0.87, 0.06, 3.4, 7.0, 0.76),
            (-1.0, 0.32, 0.86, 1.46, 0.82, 0.87, 0.16, 3.0, 7.0, 0.7),
            (-0.6, 0.32, 0.86, 1.55, 0.82, 0.87, 0.18, 3.2, 7.0, 0.68),
            (0.2, 0.32, 0.86, 1.56, 0.82, 0.87, 0.18, 3.2, 7.0, 0.68),
            (0.48, 0.32, 0.86, 1.46, 0.82, 0.87, 0.16, 3.0, 7.0, 0.7),
            (0.8, 0.32, 0.86, 0.98, 0.82, 0.87, 0.0, 4.0, 7.0, 0.84),
            (1.9, 0.34, 0.82, 0.94, 0.8, 0.86, 0.0, 4.0, 7.0, 0.83),
            (2.1, 0.4, 0.74, 0.86, 0.72, 0.78, 0.0, 3.0, 4.0, 0.74),
            (2.16, 0.46, 0.68, 0.78, 0.58, 0.64, 0.0, 2.6, 2.6, 0.6)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.13, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.42, -0.3, 0.98, 1.43, sd, slope_f=0.22)
        B.side_window(P, -0.4, -0.96, 0.98, 1.44, sd, slope_b=0.16)
        B.door(P, 0.76, -0.35, 0.36, 1.46, sd, lean=0.4, round_top=0.05)
        B.door(P, -0.35, -1.0, 0.36, 1.46, sd, round_top=0.05)
        B.side_line(P, [(-2.06, 0.82), (2.08, 0.82)], sd, "Chrome", w=0.009, n=8)
    xa = B.x_where_top(1.0, 0.48, 0.8); xb = B.x_where_top(1.44, 0.48, 0.8)
    B.top_window(P, xa, xb, 0.66, 0.6, round_=0.5)
    ra = B.x_where_top(1.04, -1.3, -0.6); rb = B.x_where_top(1.4, -1.3, -0.6)
    B.top_window(P, ra, rb, 0.5, 0.42, round_=0.8, nx=5, nz=3)
    B.top_outline(P, [(-2.1, 0.0), (-2.06, 0.5), (-1.42, 0.6), (-1.38, 0.0)])
    B.top_outline(P, [(0.86, 0.0), (0.88, 0.62), (2.0, 0.54), (2.08, 0.0)])
    gx = surf_x(B, 0.62, 0.0, 1.9, 2.4)
    tapered_grille(P, gx, 0.5, 0.88, 0.17, 0.17, bars=8, d=0.08)
    cyl(P, "Chrome", (gx, 0.93, 0), 0.01, 0.06, "y", 6)
    cyl(P, "Chrome", (gx, 0.99, 0), 0.04, 0.01, "x", 14)
    for sd in (1, -1):
        x2 = surf_x(B, 0.56, sd * 0.38, 1.8, 2.4)
        box(P, "Chrome", (x2 - 0.015, 0.56, sd * 0.38), (0.04, 0.08, 0.2))
        box(P, "Noir", (x2, 0.56, sd * 0.38), (0.03, 0.06, 0.17))
        nose_lamp(P, B, 0.68, sd * 0.62, 1.9, 2.4, 0.085, depth=0.07)
        nose_lamp(P, B, 0.7, sd * 0.68, -1.9, -2.4, 0.05, sign=-1.0)
    fit_bumper(P, B, 0.44, 0.8, 1, h=0.07, d=0.05, wrap=0.14, n=12, guards=(0.28, -0.28), gh=0.16)
    fit_bumper(P, B, 0.46, 0.8, -1, h=0.07, d=0.05, wrap=0.14, n=12, guards=(0.28, -0.28), gh=0.16)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.15, hub="Carrosserie")


# ================================================================== Lot 8 : les américaines de la rue, années 50-60
# Caisses ponton longues et basses, pare-brise panoramiques, ailerons, deux tons (Carrosserie2 = pavillon ou capote),
# pare-chocs massifs plaqués sur la tôle.

def roof_tone(B, x0, x1, y_ref, x_ref=-0.2):
    """pavillon (ou capote) dans la 2e teinte : entre x0 et x1, au-dessus de la ligne de caisse qui passe à y_ref
    au milieu du toit (même rangée de facettes sur toute la longueur : frontière nette, sans dents)."""
    u_ref = B.u_of_y(x_ref, y_ref)
    def mf(x, u, B=B):
        return "Carrosserie2" if (x0 < x < x1 and u > u_ref) else None
    return mf


def rebuild(P, B, mf):
    P.tris = {}
    B.matfn = mf
    B.build(P)


def fin(P, x0, x1, z, yb, h, t=0.05, mat="Carrosserie", rise=0.0):
    """aileron : lame en coin qui naît au niveau de la ceinture (yb) en x0 et culmine à yb + h en x1 (vers l'arrière)."""
    a0 = np.array([x0, yb, z]); a1 = np.array([x1, yb, z]); top = np.array([x1 + rise, yb + h, z])
    for s in (1, -1):
        d = np.array([0, 0, s * t / 2])
        q = [a0 + d, a1 + d, top + d]
        P.tri(mat, *(q if s > 0 else q[::-1]))
    # dos de la lame
    for p0, p1 in ((a0, top), (top, a1)):
        q = [p0 + [0, 0, -t / 2], p1 + [0, 0, -t / 2], p1 + [0, 0, t / 2], p0 + [0, 0, t / 2]]
        P.quad(mat, *q)


def rocket(P, x, y, z, r=0.035, l=0.1):
    """feu « fusée » des Cadillac 59 : obus rouge pointé vers l'arrière."""
    ell(P, "Feux", (x - l / 2, y, z), (l / 2, r, r), 8, 4)


def hardtop_side(B, P, xf, xb, y0, y1, sd, slope_f=0.2, slope_b=0.25, gap=0.0):
    """glaces latérales sans montant central (hardtop) : une seule ouverture, joint vertical fin au milieu."""
    B.side_window(P, xf, xb, y0, y1, sd, slope_f=slope_f, slope_b=slope_b)
    if gap:
        xm = (xf + xb) / 2
        B.side_line(P, [(xm, y0 + 0.01), (xm - 0.02, y1 - 0.02)], sd, "Chrome", w=0.008, n=1)


def egg_grille(P, x, y, hz, hy, nz=12, ny=3, depth=0.05):
    """calandre rectangulaire en grille à œufs, cadre chromé."""
    box(P, "Chrome", (x, y, 0), (depth, 2 * hy + 0.03, 2 * hz + 0.03))
    box(P, "Noir", (x + 0.01, y, 0), (depth, 2 * hy, 2 * hz))
    for i in range(nz + 1):
        box(P, "Chrome", (x + depth * 0.6, y, -hz + 2 * hz * i / nz), (0.012, 2 * hy, 0.008))
    for j in range(ny + 1):
        box(P, "Chrome", (x + depth * 0.6, y - hy + 2 * hy * j / ny, 0), (0.012, 0.008, 2 * hz))


def eldorado53():
    """Cadillac Eldorado (1953), cabriolet capote levée (Carrosserie2 = capote) : empattement 3,20 m (126 in), longueur
    5,61 m (220,8 in), largeur 2,03 m (80,1 in), hauteur 1,49 m (58,5 in), voies 1,50 / 1,60 m, pneus 8.20-15 (Ø 0,76 m).
    Premier pare-brise panoramique de Detroit, ceinture abaissée d'un cran au niveau des portes, petits ailerons à feux,
    calandre en grille à œufs et « Dagmar » coniques sur le pare-chocs."""
    xf, xr, tr, r = 1.6, -1.6, 0.77, 0.38
    keys = [(-2.66, 0.46, 0.84, 0.94, 0.78, 0.88, 0.0, 3.0, 4.0, 0.86),
            (-2.48, 0.38, 0.9, 1.0, 0.9, 0.98, 0.0, 3.6, 6.0, 0.95),
            (-1.9, 0.34, 0.92, 1.02, 0.94, 1.0, 0.0, 4.0, 7.0, 0.97),
            (-1.25, 0.34, 0.92, 1.04, 0.94, 1.0, 0.04, 3.4, 7.0, 0.9),
            (-1.05, 0.34, 0.9, 1.3, 0.94, 1.0, 0.12, 3.0, 7.0, 0.82),
            (-0.6, 0.34, 0.88, 1.46, 0.94, 1.0, 0.16, 3.0, 7.0, 0.8),
            (0.0, 0.34, 0.88, 1.49, 0.94, 1.0, 0.16, 3.0, 7.0, 0.8),
            (0.28, 0.34, 0.88, 1.46, 0.94, 1.0, 0.16, 3.0, 7.0, 0.8),
            (0.56, 0.34, 0.9, 1.08, 0.94, 1.0, 0.04, 3.4, 7.0, 0.92),
            (0.76, 0.36, 0.92, 1.02, 0.94, 1.0, 0.0, 4.0, 7.0, 0.98),
            (2.2, 0.4, 0.88, 0.98, 0.92, 0.98, 0.0, 4.0, 7.0, 0.96),
            (2.55, 0.44, 0.8, 0.9, 0.82, 0.9, 0.0, 3.0, 4.0, 0.86),
            (2.68, 0.5, 0.72, 0.82, 0.62, 0.7, 0.0, 2.6, 3.0, 0.64)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.13, arches=[(xf, r), (xr, r)], arch_gap=0.07)
    rebuild(P, B, roof_tone(B, -1.12, 0.4, 1.3))
    for sd in (1, -1):
        hardtop_side(B, P, 0.46, -0.96, 0.95, 1.36, sd, slope_f=0.22, slope_b=0.3, gap=True)
        B.door(P, 0.66, -0.4, 0.36, 0.97, sd, lean=0.08, round_top=0.0)
        B.side_line(P, [(1.2, 0.6), (-0.4, 0.58), (-1.25, 0.6)], sd, "Chrome", w=0.01, n=6)
        B.side_line(P, [(-1.4, 0.62), (-1.75, 0.66)], sd, "Chrome", w=0.03, n=2)            # écope de l'aile arrière
    xa = B.x_where_top(1.1, 0.28, 0.56); xb = B.x_where_top(1.44, 0.28, 0.56)
    B.top_window(P, xa, xb, 0.8, 0.72, round_=0.5)
    ra = B.x_where_top(1.2, -1.05, -0.6); rb = B.x_where_top(1.38, -1.05, -0.6)
    B.top_window(P, ra, rb, 0.4, 0.36, round_=1.0, nx=4, nz=3)
    B.top_outline(P, [(-2.6, 0.0), (-2.56, 0.5), (-1.95, 0.6), (-1.9, 0.0)])
    B.top_outline(P, [(0.82, 0.0), (0.84, 0.66), (2.4, 0.56), (2.5, 0.0)])
    gx = surf_x(B, 0.58, 0.0, 2.3, 2.9)
    egg_grille(P, gx - 0.03, 0.58, 0.56, 0.1, nz=14, ny=3)
    for sd in (1, -1):
        nose_lamp(P, B, 0.76, sd * 0.74, 2.2, 2.9, 0.09, depth=0.07)
        fin(P, -2.0, -2.6, sd * 0.88, 0.92, 0.1, t=0.08)
        flush_lamp(P, None, -2.62, 0.94, sd * 0.88, 0.05, 0.035, depth=0.03)
    xb_ = fit_bumper(P, B, 0.48, 0.92, 1, h=0.11, d=0.09, wrap=0.2, n=12)
    for z in (0.4, -0.4):                                                                # les « Dagmar »
        ell(P, "Chrome", (xb_ + 0.07, 0.56, z), (0.11, 0.06, 0.06), 10, 4)
    fit_bumper(P, B, 0.5, 0.9, -1, h=0.1, d=0.08, wrap=0.18, n=12, guards=(0.5, -0.5), gh=0.16)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.19, hub="Chrome", whitewall=True)


def belair55():
    """Chevrolet Bel Air (1955), berline 4 portes deux tons : empattement 2,92 m (115 in), longueur 4,97 m (195,6 in),
    largeur 1,88 m (74 in), hauteur ≈ 1,57 m, voies 1,47 m, pneus 6.70-15 (Ø 0,71 m). Calandre rectangulaire en grille
    à œufs « façon Ferrari », phares sous visière, pare-brise panoramique, feux verticaux au bout des ailes,
    pavillon de l'autre teinte (Carrosserie2)."""
    xf, xr, tr, r = 1.45, -1.47, 0.735, 0.355
    keys = [(-2.42, 0.44, 0.84, 0.94, 0.76, 0.84, 0.0, 3.0, 4.0, 0.82),
            (-2.28, 0.38, 0.88, 0.98, 0.86, 0.92, 0.0, 3.6, 6.0, 0.9),
            (-1.8, 0.36, 0.9, 1.0, 0.88, 0.94, 0.0, 4.0, 7.0, 0.92),
            (-1.45, 0.36, 0.9, 1.08, 0.88, 0.94, 0.04, 3.4, 7.0, 0.84),
            (-1.2, 0.36, 0.9, 1.5, 0.88, 0.94, 0.16, 3.0, 7.0, 0.76),
            (-0.6, 0.36, 0.9, 1.56, 0.88, 0.94, 0.18, 3.2, 7.0, 0.74),
            (0.25, 0.36, 0.9, 1.57, 0.88, 0.94, 0.18, 3.2, 7.0, 0.74),
            (0.48, 0.36, 0.9, 1.48, 0.88, 0.94, 0.16, 3.0, 7.0, 0.76),
            (0.76, 0.36, 0.9, 1.02, 0.88, 0.94, 0.02, 3.6, 7.0, 0.9),
            (2.05, 0.38, 0.88, 0.98, 0.86, 0.92, 0.0, 4.0, 7.0, 0.9),
            (2.32, 0.42, 0.82, 0.92, 0.78, 0.86, 0.0, 3.0, 4.0, 0.82),
            (2.42, 0.48, 0.74, 0.84, 0.6, 0.68, 0.0, 2.6, 3.0, 0.62)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.12, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    rebuild(P, B, roof_tone(B, -1.3, 0.6, 1.4))
    for sd in (1, -1):
        B.side_window(P, 0.48, -0.26, 0.98, 1.42, sd, slope_f=0.24)
        B.side_window(P, -0.34, -0.9, 0.98, 1.42, sd, slope_b=0.16)
        B.door(P, 0.72, -0.3, 0.38, 1.0, sd, lean=0.08, round_top=0.0)
        B.door(P, -0.3, -0.94, 0.38, 1.0, sd, round_top=0.0)
        B.side_line(P, [(1.05, 0.74), (-0.3, 0.72), (-1.3, 0.62), (-2.2, 0.62)], sd, "Chrome", w=0.009, n=6)   # jonc en lance
    xa = B.x_where_top(1.08, 0.48, 0.76); xb = B.x_where_top(1.52, 0.25, 0.48)
    B.top_window(P, xa, xb, 0.76, 0.66, round_=0.5)
    ra = B.x_where_top(1.12, -1.45, -1.2); rb = B.x_where_top(1.44, -1.45, -1.2)
    B.top_window(P, ra, rb, 0.66, 0.58, round_=0.6, nx=5, nz=4)
    B.top_outline(P, [(-2.36, 0.0), (-2.32, 0.5), (-1.62, 0.6), (-1.58, 0.0)])
    B.top_outline(P, [(0.82, 0.0), (0.84, 0.64), (2.2, 0.56), (2.3, 0.0)])
    gx = surf_x(B, 0.66, 0.0, 2.1, 2.6)
    egg_grille(P, gx - 0.03, 0.66, 0.5, 0.08, nz=10, ny=2)
    for sd in (1, -1):
        nose_lamp(P, B, 0.78, sd * 0.7, 2.0, 2.6, 0.085, depth=0.07)
        flush_lamp(P, None, surf_x(B, 0.84, sd * 0.84, -1.9, -2.6) + 0.006, 0.84, sd * 0.84, 0.035, 0.07, depth=0.03)
    fit_bumper(P, B, 0.5, 0.86, 1, h=0.08, d=0.06, wrap=0.16, n=12, guards=(0.36, -0.36), gh=0.14)
    fit_bumper(P, B, 0.5, 0.84, -1, h=0.08, d=0.06, wrap=0.16, n=12, guards=(0.36, -0.36), gh=0.14)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.16, hub="Chrome", whitewall=True)


def tbird55():
    """Ford Thunderbird (1955-56), deux places à hard-top (Carrosserie2) et hublots : empattement 2,59 m (102 in),
    longueur 4,45 m (175,3 in), largeur 1,79 m (70,3 in), hauteur ≈ 1,30 m, voies 1,42 m, pneus 6.70-15 (Ø 0,71 m).
    Capot à écope, phares sous visière, petite calandre en grille à œufs, ailerons naissants, pare-brise panoramique."""
    xf, xr, tr, r = 1.3, -1.29, 0.71, 0.355
    keys = [(-2.2, 0.44, 0.76, 0.86, 0.7, 0.78, 0.0, 3.0, 4.0, 0.76),
            (-2.06, 0.36, 0.8, 0.9, 0.8, 0.86, 0.0, 3.6, 6.0, 0.84),
            (-1.4, 0.32, 0.82, 0.92, 0.84, 0.89, 0.0, 4.0, 7.0, 0.86),
            (-0.82, 0.32, 0.82, 0.94, 0.84, 0.89, 0.02, 3.4, 7.0, 0.8),
            (-0.68, 0.32, 0.82, 1.22, 0.84, 0.89, 0.12, 3.0, 7.0, 0.72),
            (-0.3, 0.32, 0.82, 1.3, 0.84, 0.89, 0.14, 3.0, 7.0, 0.7),
            (0.1, 0.32, 0.82, 1.3, 0.84, 0.89, 0.14, 3.0, 7.0, 0.7),
            (0.3, 0.32, 0.82, 1.24, 0.84, 0.89, 0.12, 3.0, 7.0, 0.72),
            (0.56, 0.32, 0.82, 0.94, 0.84, 0.89, 0.0, 3.6, 7.0, 0.86),
            (1.85, 0.34, 0.8, 0.9, 0.82, 0.88, 0.0, 4.0, 7.0, 0.86),
            (2.08, 0.4, 0.74, 0.84, 0.74, 0.8, 0.0, 3.0, 4.0, 0.76),
            (2.17, 0.46, 0.68, 0.78, 0.58, 0.64, 0.0, 2.6, 3.0, 0.6)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.11, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    rebuild(P, B, roof_tone(B, -0.76, 0.36, 1.13))
    for sd in (1, -1):
        B.side_window(P, 0.3, -0.28, 0.88, 1.18, sd, slope_f=0.2, slope_b=0.02)
        B.door(P, 0.5, -0.36, 0.34, 0.9, sd, lean=0.08, round_top=0.0)
        hp = B.P(-0.5, B.u_of_y(-0.5, 1.12), sd)                                          # le hublot du hard-top
        ell(P, "Chrome", (hp[0], hp[1], hp[2] - sd * 0.012), (0.085, 0.085, 0.02), 12, 3)
        ell(P, "Verre", (hp[0], hp[1], hp[2] - sd * 0.002), (0.065, 0.065, 0.02), 12, 3)
        B.side_line(P, [(1.0, 0.62), (-0.6, 0.6), (-1.9, 0.64)], sd, "Chrome", w=0.008, n=6)
    xa = B.x_where_top(0.98, 0.3, 0.56); xb = B.x_where_top(1.26, 0.3, 0.56)
    B.top_window(P, xa, xb, 0.72, 0.64, round_=0.5)
    ra = B.x_where_top(1.0, -0.82, -0.3); rb = B.x_where_top(1.24, -0.82, -0.3)
    B.top_window(P, ra, rb, 0.62, 0.56, round_=0.6, nx=4, nz=3)
    B.top_outline(P, [(-2.14, 0.0), (-2.1, 0.46), (-1.5, 0.56), (-1.46, 0.0)])
    ell(P, "Carrosserie", (1.4, 0.92, 0), (0.36, 0.04, 0.16), 12, 4)                     # écope du capot
    box(P, "Noir", (1.75, 0.93, 0), (0.02, 0.03, 0.22))
    gx = surf_x(B, 0.58, 0.0, 1.9, 2.4)
    egg_grille(P, gx - 0.03, 0.58, 0.36, 0.08, nz=9, ny=2)
    for sd in (1, -1):
        nose_lamp(P, B, 0.72, sd * 0.66, 1.8, 2.4, 0.085, depth=0.07)
        fin(P, -1.6, -2.18, sd * 0.8, 0.84, 0.05, t=0.06)
        flush_lamp(P, None, surf_x(B, 0.72, sd * 0.7, -1.9, -2.4) + 0.006, 0.72, sd * 0.7, 0.055, 0.055, depth=0.03)
    fit_bumper(P, B, 0.46, 0.8, 1, h=0.07, d=0.06, wrap=0.16, n=12, guards=(0.32, -0.32), gh=0.12)
    fit_bumper(P, B, 0.46, 0.8, -1, h=0.07, d=0.06, wrap=0.16, n=12, guards=(0.32, -0.32), gh=0.12)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.16, hub="Chrome", whitewall=True)


def continental56():
    """Continental Mark II (1956), coupé hard-top : empattement 3,20 m (126 in), longueur 5,55 m (218,4 in), largeur
    1,97 m (77,5 in), hauteur 1,43 m (56,3 in), voies 1,49 / 1,52 m, pneus 8.00-15 (Ø 0,75 m). Long capot plat, malle
    courte marquée par le bossage de la roue de secours, fine calandre grillagée basse, phares sous visière,
    flancs presque lisses, pavillon de l'autre teinte."""
    xf, xr, tr, r = 1.6, -1.6, 0.75, 0.375
    keys = [(-2.68, 0.46, 0.84, 0.94, 0.8, 0.88, 0.0, 3.0, 4.0, 0.86),
            (-2.5, 0.38, 0.88, 0.98, 0.9, 0.96, 0.0, 3.6, 6.0, 0.94),
            (-1.7, 0.34, 0.9, 1.0, 0.92, 0.98, 0.0, 4.0, 7.0, 0.95),
            (-1.25, 0.34, 0.9, 1.04, 0.92, 0.98, 0.04, 3.4, 7.0, 0.88),
            (-0.95, 0.34, 0.9, 1.32, 0.92, 0.98, 0.14, 3.0, 7.0, 0.8),
            (-0.5, 0.34, 0.9, 1.42, 0.92, 0.98, 0.16, 3.0, 7.0, 0.78),
            (0.2, 0.34, 0.9, 1.43, 0.92, 0.98, 0.16, 3.0, 7.0, 0.78),
            (0.42, 0.34, 0.9, 1.36, 0.92, 0.98, 0.14, 3.0, 7.0, 0.8),
            (0.72, 0.34, 0.9, 1.0, 0.92, 0.98, 0.0, 3.6, 7.0, 0.94),
            (2.35, 0.36, 0.86, 0.96, 0.9, 0.96, 0.0, 4.0, 7.0, 0.94),
            (2.6, 0.42, 0.8, 0.9, 0.82, 0.88, 0.0, 3.0, 4.0, 0.84),
            (2.7, 0.48, 0.74, 0.82, 0.64, 0.7, 0.0, 2.6, 3.0, 0.64)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.13, arches=[(xf, r), (xr, r)], arch_gap=0.07)
    rebuild(P, B, roof_tone(B, -1.05, 0.5, 1.26))
    for sd in (1, -1):
        hardtop_side(B, P, 0.4, -0.88, 0.96, 1.31, sd, slope_f=0.22, slope_b=0.3, gap=True)
        B.door(P, 0.62, -0.46, 0.36, 0.98, sd, lean=0.08, round_top=0.0)
        B.side_line(P, [(2.5, 0.9), (-2.5, 0.9)], sd, "Chrome", w=0.007, n=10)
    xa = B.x_where_top(1.04, 0.42, 0.72); xb = B.x_where_top(1.38, 0.2, 0.42)
    B.top_window(P, xa, xb, 0.8, 0.72, round_=0.5)
    ra = B.x_where_top(1.08, -1.25, -0.95); rb = B.x_where_top(1.3, -1.25, -0.95)
    B.top_window(P, ra, rb, 0.74, 0.66, round_=0.6, nx=4, nz=3)
    B.top_outline(P, [(-2.62, 0.0), (-2.58, 0.6), (-1.9, 0.66), (-1.86, 0.0)])
    hp = B.P(-2.2, 1.0, 1.0)                                                             # bossage de la roue de secours
    ell(P, "Carrosserie", (-2.2, hp[1] - 0.01, 0), (0.34, 0.07, 0.34), 16, 5)
    ell(P, "Chrome", (-2.2, hp[1] + 0.055, 0), (0.07, 0.012, 0.07), 10, 3)
    gx = surf_x(B, 0.6, 0.0, 2.4, 2.9)
    egg_grille(P, gx - 0.03, 0.6, 0.66, 0.08, nz=18, ny=4)
    for sd in (1, -1):
        nose_lamp(P, B, 0.76, sd * 0.74, 2.3, 2.9, 0.09, depth=0.07)
        flush_lamp(P, None, surf_x(B, 0.74, sd * 0.86, -2.0, -2.8) + 0.006, 0.74, sd * 0.86, 0.035, 0.08, depth=0.03)
    fit_bumper(P, B, 0.48, 0.9, 1, h=0.08, d=0.07, wrap=0.2, n=12)
    fit_bumper(P, B, 0.48, 0.88, -1, h=0.08, d=0.07, wrap=0.2, n=12)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Chrome", whitewall=True)


def impala58():
    """Chevrolet Bel Air Impala (1958), coupé sport hard-top : empattement 2,98 m (117,5 in), longueur 5,31 m (209,1 in),
    largeur 1,97 m (77,7 in), hauteur ≈ 1,42 m, voies 1,49 m, pneus 7.50-14 (Ø 0,69 m). Quatre phares, large calandre,
    ailes arrière sculptées en « mouette » avec trois feux ronds de chaque côté, pavillon court à grande lunette."""
    xf, xr, tr, r = 1.49, -1.49, 0.745, 0.345
    keys = [(-2.6, 0.44, 0.84, 0.94, 0.8, 0.9, 0.0, 3.0, 4.0, 0.88),
            (-2.42, 0.36, 0.88, 0.98, 0.9, 0.97, 0.0, 3.6, 6.0, 0.95),
            (-1.7, 0.32, 0.88, 0.98, 0.92, 0.98, 0.0, 4.0, 7.0, 0.95),
            (-1.08, 0.32, 0.88, 1.02, 0.92, 0.98, 0.04, 3.4, 7.0, 0.86),
            (-0.82, 0.32, 0.86, 1.3, 0.92, 0.98, 0.14, 3.0, 7.0, 0.78),
            (-0.4, 0.32, 0.86, 1.42, 0.92, 0.98, 0.16, 3.0, 7.0, 0.76),
            (0.2, 0.32, 0.86, 1.42, 0.92, 0.98, 0.16, 3.0, 7.0, 0.76),
            (0.42, 0.32, 0.86, 1.34, 0.92, 0.98, 0.14, 3.0, 7.0, 0.78),
            (0.72, 0.32, 0.86, 0.98, 0.92, 0.98, 0.0, 3.6, 7.0, 0.94),
            (2.25, 0.34, 0.84, 0.94, 0.9, 0.96, 0.0, 4.0, 7.0, 0.93),
            (2.52, 0.4, 0.78, 0.88, 0.82, 0.88, 0.0, 3.0, 4.0, 0.84),
            (2.6, 0.46, 0.72, 0.8, 0.66, 0.72, 0.0, 2.6, 3.0, 0.66)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.12, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    rebuild(P, B, roof_tone(B, -0.92, 0.5, 1.27))
    for sd in (1, -1):
        hardtop_side(B, P, 0.42, -0.76, 0.94, 1.32, sd, slope_f=0.22, slope_b=0.3, gap=True)
        B.door(P, 0.64, -0.4, 0.34, 0.96, sd, lean=0.08, round_top=0.0)
        B.side_line(P, [(-0.9, 0.64), (-2.3, 0.64)], sd, "Chrome", w=0.01, n=4)
        B.side_line(P, [(-0.95, 0.92), (-1.6, 0.86), (-2.5, 0.84)], sd, "Chrome", w=0.008, n=4)   # arête de la « mouette »
    xa = B.x_where_top(1.04, 0.42, 0.72); xb = B.x_where_top(1.36, 0.2, 0.42)
    B.top_window(P, xa, xb, 0.8, 0.72, round_=0.5)
    ra = B.x_where_top(1.06, -1.08, -0.82); rb = B.x_where_top(1.32, -1.08, -0.4)
    B.top_window(P, ra, rb, 0.72, 0.62, round_=0.6, nx=5, nz=4)
    B.top_outline(P, [(-2.54, 0.0), (-2.5, 0.6), (-1.84, 0.68), (-1.8, 0.0)])
    gx = surf_x(B, 0.6, 0.0, 2.3, 2.8)
    egg_grille(P, gx - 0.03, 0.6, 0.48, 0.07, nz=12, ny=2)
    for sd in (1, -1):
        for z in (0.62, 0.78):
            nose_lamp(P, B, 0.72, sd * z, 2.2, 2.8, 0.065, depth=0.06)
        for z in (0.48, 0.64, 0.8):                                                        # trois feux ronds
            flush_lamp(P, None, surf_x(B, 0.74, sd * z, -2.0, -2.8) + 0.006, 0.74, sd * z, 0.045, 0.045, depth=0.03)
    fit_bumper(P, B, 0.46, 0.92, 1, h=0.08, d=0.06, wrap=0.2, n=12, guards=(0.3, -0.3), gh=0.12)
    fit_bumper(P, B, 0.46, 0.9, -1, h=0.08, d=0.06, wrap=0.2, n=12)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.17, hub="Chrome", whitewall=True)


def cadillac59():
    """Cadillac Coupe de Ville (1959), hard-top : empattement 3,30 m (130 in), longueur 5,72 m (225 in), largeur 2,04 m
    (80,2 in), hauteur ≈ 1,39 m (54,7 in), voies 1,55 m, pneus 8.00-15 (Ø 0,74 m). Les plus hauts ailerons de l'histoire
    avec leurs deux feux-fusées, quatre phares, calandre à « bijoux », pavillon plat qui déborde en visière à l'arrière,
    Carrosserie2 = pavillon."""
    xf, xr, tr, r = 1.65, -1.65, 0.775, 0.37
    keys = [(-2.8, 0.42, 0.78, 0.88, 0.84, 0.92, 0.0, 3.0, 4.0, 0.9),
            (-2.6, 0.36, 0.84, 0.94, 0.94, 1.0, 0.0, 3.6, 6.0, 0.98),
            (-1.8, 0.32, 0.86, 0.96, 0.96, 1.02, 0.0, 4.0, 7.0, 0.99),
            (-1.18, 0.32, 0.86, 1.0, 0.96, 1.02, 0.04, 3.4, 7.0, 0.9),
            (-0.98, 0.32, 0.84, 1.32, 0.96, 1.02, 0.14, 3.0, 7.0, 0.82),
            (-0.5, 0.32, 0.84, 1.38, 0.96, 1.02, 0.15, 3.0, 7.0, 0.8),
            (0.2, 0.32, 0.84, 1.39, 0.96, 1.02, 0.15, 3.0, 7.0, 0.8),
            (0.42, 0.32, 0.84, 1.32, 0.96, 1.02, 0.13, 3.0, 7.0, 0.82),
            (0.74, 0.32, 0.84, 0.96, 0.96, 1.02, 0.0, 3.6, 7.0, 0.98),
            (2.45, 0.34, 0.82, 0.92, 0.94, 1.0, 0.0, 4.0, 7.0, 0.97),
            (2.72, 0.4, 0.76, 0.86, 0.86, 0.92, 0.0, 3.0, 4.0, 0.88),
            (2.8, 0.46, 0.7, 0.78, 0.7, 0.76, 0.0, 2.6, 3.0, 0.7)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.13, arches=[(xf, r), (xr, r)], arch_gap=0.07)
    rebuild(P, B, roof_tone(B, -1.05, 0.5, 1.23))
    for sd in (1, -1):
        hardtop_side(B, P, 0.42, -0.92, 0.92, 1.27, sd, slope_f=0.22, slope_b=0.3, gap=True)
        B.door(P, 0.66, -0.48, 0.34, 0.94, sd, lean=0.08, round_top=0.0)
        B.side_line(P, [(-0.2, 0.52), (-2.6, 0.52)], sd, "Chrome", w=0.03, n=6)          # baguette de bas de caisse arrière
        fin(P, -1.2, -2.8, sd * 0.9, 0.88, 0.22, t=0.09)                                   # l'aileron
        rocket(P, -2.78, 1.04, sd * 0.9, r=0.028, l=0.1)
        rocket(P, -2.78, 0.97, sd * 0.9, r=0.028, l=0.1)
        for z in (0.62, 0.8):
            nose_lamp(P, B, 0.7, sd * z, 2.3, 2.9, 0.065, depth=0.06)
    xa = B.x_where_top(1.0, 0.42, 0.74); xb = B.x_where_top(1.33, 0.2, 0.42)
    B.top_window(P, xa, xb, 0.84, 0.76, round_=0.5)
    ra = B.x_where_top(1.04, -1.18, -0.98); rb = B.x_where_top(1.3, -1.18, -0.5)
    B.top_window(P, ra, rb, 0.78, 0.7, round_=0.6, nx=5, nz=4)
    B.top_outline(P, [(-2.74, 0.0), (-2.7, 0.6), (-1.96, 0.7), (-1.92, 0.0)])
    gx = surf_x(B, 0.56, 0.0, 2.4, 2.9)
    egg_grille(P, gx - 0.03, 0.56, 0.62, 0.1, nz=16, ny=3)
    for i in range(10):                                                                   # les « bijoux » de la calandre
        ell(P, "Chrome", (gx + 0.02, 0.56 + (0.04 if i % 2 else -0.04), -0.56 + i * 0.125), (0.02, 0.02, 0.02), 6, 3)
    fit_bumper(P, B, 0.44, 0.94, 1, h=0.1, d=0.08, wrap=0.22, n=12, guards=(0.36, -0.36), gh=0.16)
    fit_bumper(P, B, 0.46, 0.92, -1, h=0.1, d=0.08, wrap=0.22, n=12)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.18, hub="Chrome", whitewall=True)


def continental61():
    """Lincoln Continental (1961), berline quatre portes antagonistes : empattement 3,12 m (123 in), longueur 5,39 m
    (212,4 in), largeur 2,00 m (78,6 in), hauteur 1,36 m (53,5 in), voies 1,57 m, pneus 9.50-14 (Ø 0,73 m). Flancs tendus
    soulignés d'un jonc chromé sur toute l'arête des ailes, calandre horizontale pleine largeur avec quatre phares,
    pavillon fin à montants minces, portes arrière ouvrant vers l'arrière."""
    xf, xr, tr, r = 1.56, -1.56, 0.785, 0.36
    keys = [(-2.68, 0.42, 0.82, 0.9, 0.86, 0.94, 0.0, 4.0, 5.0, 0.9),
            (-2.56, 0.34, 0.86, 0.94, 0.94, 1.0, 0.0, 5.0, 7.0, 0.98),
            (-1.7, 0.32, 0.86, 0.96, 0.95, 1.0, 0.0, 5.0, 7.0, 0.98),
            (-1.2, 0.32, 0.86, 1.0, 0.95, 1.0, 0.04, 4.0, 7.0, 0.88),
            (-0.98, 0.32, 0.84, 1.33, 0.95, 1.0, 0.14, 3.2, 7.0, 0.8),
            (-0.5, 0.32, 0.84, 1.36, 0.95, 1.0, 0.15, 3.4, 7.0, 0.78),
            (0.15, 0.32, 0.84, 1.36, 0.95, 1.0, 0.15, 3.4, 7.0, 0.78),
            (0.38, 0.32, 0.84, 1.3, 0.95, 1.0, 0.13, 3.2, 7.0, 0.8),
            (0.72, 0.32, 0.84, 0.94, 0.95, 1.0, 0.0, 4.0, 7.0, 0.98),
            (2.55, 0.34, 0.82, 0.9, 0.94, 0.99, 0.0, 5.0, 7.0, 0.97),
            (2.66, 0.4, 0.76, 0.84, 0.88, 0.94, 0.0, 4.0, 5.0, 0.9)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.13, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.4, -0.3, 0.92, 1.25, sd, slope_f=0.26)
        B.side_window(P, -0.38, -0.92, 0.92, 1.25, sd, slope_b=0.18)
        B.door(P, 0.64, -0.34, 0.34, 0.94, sd, lean=0.08, round_top=0.0)
        B.door(P, -0.34, -0.84, 0.34, 0.94, sd, round_top=0.0)
        B.side_line(P, [(2.62, 0.86), (-2.62, 0.86)], sd, "Chrome", w=0.014, n=10)         # jonc sur l'arête des ailes
    xa = B.x_where_top(1.0, 0.38, 0.72); xb = B.x_where_top(1.3, 0.15, 0.38)
    B.top_window(P, xa, xb, 0.8, 0.72, round_=0.45)
    ra = B.x_where_top(1.04, -1.2, -0.98); rb = B.x_where_top(1.28, -1.2, -0.5)
    B.top_window(P, ra, rb, 0.72, 0.66, round_=0.5, nx=5, nz=4)
    B.top_outline(P, [(-2.62, 0.0), (-2.58, 0.66), (-1.9, 0.72), (-1.86, 0.0)])
    gx = surf_x(B, 0.62, 0.0, 2.4, 2.8)
    egg_grille(P, gx - 0.03, 0.62, 0.82, 0.09, nz=22, ny=2)
    for sd in (1, -1):
        for z in (0.56, 0.74):
            ell(P, "Optiques", (gx + 0.005, 0.62, sd * z), (0.03, 0.06, 0.06), 10, 4)
        x2 = surf_x(B, 0.66, sd * 0.7, -2.2, -2.8)
        box(P, "Feux", (x2 - 0.005, 0.66, sd * 0.7), (0.03, 0.06, 0.34))
    fit_bumper(P, B, 0.44, 0.96, 1, h=0.08, d=0.06, wrap=0.12, n=12)
    fit_bumper(P, B, 0.46, 0.94, -1, h=0.08, d=0.06, wrap=0.12, n=12)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.19, hub="Chrome", whitewall=True)


def impala64():
    """Chevrolet Impala (1964), berline quatre portes : empattement 3,02 m (119 in), longueur 5,33 m (209,9 in), largeur
    2,02 m (79,6 in), hauteur 1,40 m (55 in), voies 1,54 m, pneus 7.50-14 (Ø 0,69 m). Caisse taillée à angles vifs,
    calandre horizontale avec quatre phares, ligne de caisse en arête, trois feux ronds de chaque côté à l'arrière."""
    xf, xr, tr, r = 1.51, -1.51, 0.77, 0.345
    keys = [(-2.62, 0.42, 0.82, 0.92, 0.86, 0.94, 0.0, 4.0, 5.0, 0.9),
            (-2.5, 0.34, 0.86, 0.96, 0.95, 1.0, 0.0, 5.0, 7.0, 0.98),
            (-1.6, 0.32, 0.86, 0.98, 0.96, 1.01, 0.0, 5.0, 7.0, 0.99),
            (-1.12, 0.32, 0.86, 1.02, 0.96, 1.01, 0.04, 4.0, 7.0, 0.88),
            (-0.92, 0.32, 0.84, 1.37, 0.96, 1.01, 0.14, 3.2, 7.0, 0.8),
            (-0.45, 0.32, 0.84, 1.4, 0.96, 1.01, 0.15, 3.4, 7.0, 0.78),
            (0.2, 0.32, 0.84, 1.4, 0.96, 1.01, 0.15, 3.4, 7.0, 0.78),
            (0.4, 0.32, 0.84, 1.34, 0.96, 1.01, 0.13, 3.2, 7.0, 0.8),
            (0.72, 0.32, 0.86, 0.98, 0.96, 1.01, 0.0, 4.0, 7.0, 0.98),
            (2.5, 0.34, 0.84, 0.94, 0.95, 1.0, 0.0, 5.0, 7.0, 0.97),
            (2.62, 0.4, 0.78, 0.86, 0.88, 0.94, 0.0, 4.0, 5.0, 0.9)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.12, arches=[(xf, r), (xr, r)], arch_gap=0.06)
    for sd in (1, -1):
        B.side_window(P, 0.42, -0.3, 0.94, 1.29, sd, slope_f=0.26)
        B.side_window(P, -0.38, -0.92, 0.94, 1.29, sd, slope_b=0.2)
        B.door(P, 0.66, -0.34, 0.34, 0.96, sd, lean=0.08, round_top=0.0)
        B.door(P, -0.34, -0.86, 0.34, 0.96, sd, round_top=0.0)
        B.side_line(P, [(2.5, 0.74), (-2.5, 0.74)], sd, "Carrosserie", w=0.016, n=10)     # arête de caisse
        B.side_line(P, [(2.5, 0.735), (-2.5, 0.735)], sd, "Chrome", w=0.006, n=10)
    xa = B.x_where_top(1.04, 0.4, 0.72); xb = B.x_where_top(1.34, 0.2, 0.4)
    B.top_window(P, xa, xb, 0.8, 0.72, round_=0.45)
    ra = B.x_where_top(1.06, -1.12, -0.92); rb = B.x_where_top(1.32, -1.12, -0.45)
    B.top_window(P, ra, rb, 0.72, 0.66, round_=0.5, nx=5, nz=4)
    B.top_outline(P, [(-2.56, 0.0), (-2.52, 0.66), (-1.8, 0.72), (-1.76, 0.0)])
    gx = surf_x(B, 0.64, 0.0, 2.3, 2.8)
    egg_grille(P, gx - 0.03, 0.64, 0.8, 0.09, nz=4, ny=3)
    for sd in (1, -1):
        for z in (0.56, 0.74):
            ell(P, "Optiques", (gx + 0.005, 0.64, sd * z), (0.03, 0.06, 0.06), 10, 4)
        for z in (0.44, 0.62, 0.8):
            flush_lamp(P, None, surf_x(B, 0.7, sd * z, -2.2, -2.8) + 0.006, 0.7, sd * z, 0.045, 0.045, depth=0.03)
    fit_bumper(P, B, 0.46, 0.96, 1, h=0.08, d=0.06, wrap=0.12, n=12)
    fit_bumper(P, B, 0.46, 0.94, -1, h=0.08, d=0.06, wrap=0.12, n=12)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.17, hub="Chrome")


def mustang64():
    """Ford Mustang (1964½), coupé hard-top : empattement 2,74 m (108 in), longueur 4,61 m (181,6 in), largeur 1,73 m
    (68,2 in), hauteur 1,30 m (51 in), voies 1,42 m, pneus 6.50-13 (Ø 0,61 m). Long capot et malle courte, calandre en
    gueule avec le cheval au galop dans son enclos chromé, entrée d'air sculptée sur le flanc, trois feux verticaux."""
    xf, xr, tr, r = 1.37, -1.37, 0.71, 0.305
    keys = [(-2.24, 0.42, 0.78, 0.86, 0.74, 0.8, 0.0, 4.0, 5.0, 0.76),
            (-2.12, 0.34, 0.82, 0.9, 0.82, 0.86, 0.0, 5.0, 7.0, 0.84),
            (-1.4, 0.3, 0.82, 0.9, 0.83, 0.865, 0.0, 5.0, 7.0, 0.84),
            (-1.02, 0.3, 0.82, 0.94, 0.83, 0.865, 0.04, 4.0, 7.0, 0.76),
            (-0.82, 0.3, 0.8, 1.22, 0.83, 0.865, 0.14, 3.0, 7.0, 0.68),
            (-0.4, 0.3, 0.8, 1.3, 0.83, 0.865, 0.15, 3.2, 7.0, 0.66),
            (0.05, 0.3, 0.8, 1.3, 0.83, 0.865, 0.15, 3.2, 7.0, 0.66),
            (0.26, 0.3, 0.8, 1.23, 0.83, 0.865, 0.13, 3.0, 7.0, 0.68),
            (0.56, 0.3, 0.82, 0.92, 0.83, 0.865, 0.0, 4.0, 7.0, 0.84),
            (2.1, 0.32, 0.8, 0.9, 0.82, 0.86, 0.0, 5.0, 7.0, 0.84),
            (2.24, 0.38, 0.74, 0.82, 0.76, 0.8, 0.0, 4.0, 5.0, 0.76)]
    P = Part("Carrosserie")
    B = mk(keys, P, step=0.11, arches=[(xf, r), (xr, r)], arch_gap=0.05)
    for sd in (1, -1):
        hardtop_side(B, P, 0.26, -0.8, 0.88, 1.2, sd, slope_f=0.22, slope_b=0.32, gap=True)
        B.door(P, 0.5, -0.4, 0.3, 0.9, sd, lean=0.08, round_top=0.0)
        B.side_line(P, [(0.9, 0.6), (-0.6, 0.66), (-0.95, 0.56)], sd, "Carrosserie", w=0.02, n=4)   # la sculpture du flanc
        x3 = -0.92
        B.side_line(P, [(x3, 0.52), (x3, 0.66)], sd, "Chrome", w=0.03, n=1)               # fausse prise d'air
    xa = B.x_where_top(0.96, 0.26, 0.56); xb = B.x_where_top(1.24, 0.05, 0.26)
    B.top_window(P, xa, xb, 0.66, 0.58, round_=0.45)
    ra = B.x_where_top(0.98, -1.02, -0.82); rb = B.x_where_top(1.22, -1.02, -0.4)
    B.top_window(P, ra, rb, 0.6, 0.54, round_=0.5, nx=4, nz=3)
    B.top_outline(P, [(-2.18, 0.0), (-2.14, 0.56), (-1.62, 0.6), (-1.58, 0.0)])
    gx = surf_x(B, 0.6, 0.0, 2.0, 2.5)
    ell(P, "Chrome", (gx - 0.02, 0.6, 0), (0.04, 0.12, 0.56), 16, 4)                     # la gueule
    ell(P, "Noir", (gx - 0.008, 0.6, 0), (0.04, 0.1, 0.53), 16, 4)
    box(P, "Chrome", (gx + 0.03, 0.6, 0), (0.01, 0.07, 0.16))                             # l'enclos et le cheval
    box(P, "Chrome", (gx + 0.035, 0.6, 0), (0.012, 0.04, 0.05))
    for sd in (1, -1):
        nose_lamp(P, B, 0.7, sd * 0.64, 1.9, 2.5, 0.075, depth=0.06)
        x2 = surf_x(B, 0.66, sd * 0.56, -1.9, -2.5)
        for k in range(3):
            box(P, "Feux", (x2 - 0.005, 0.66, sd * (0.48 + k * 0.07)), (0.03, 0.12, 0.05))
    fit_bumper(P, B, 0.46, 0.84, 1, h=0.06, d=0.05, wrap=0.16, n=10, attach=0.3)
    fit_bumper(P, B, 0.46, 0.82, -1, h=0.06, d=0.05, wrap=0.16, n=10, attach=0.3)
    global LAST
    LAST = B
    return [P] + wheels4(xf, xr, tr, r, style="disque", width=0.15, hub="Chrome")


CARS = {
    "sedan": (fordor_a, {"Carrosserie": [0.03, 0.03, 0.035], "Carrosserie2": [0.012, 0.012, 0.014]}),
    "taxi": (checker_k, {"Carrosserie": [0.85, 0.65, 0.1], "Carrosserie2": [0.85, 0.65, 0.1]}),
    "silverwraith": (silverwraith, {"Carrosserie": [0.01, 0.01, 0.012]}),
    "aston2l": (aston2l, {"Carrosserie": [0.12, 0.2, 0.3], "Toile": [0.55, 0.5, 0.4]}),
    "porsche356": (porsche356, {"Carrosserie": [0.6, 0.62, 0.62]}),
    "porsche356c": (porsche356c, {"Carrosserie": [0.75, 0.72, 0.62], "Toile": [0.15, 0.15, 0.16]}),
    "aureliab20": (aureliab20, {"Carrosserie": [0.25, 0.28, 0.3]}),
    "police_car": (lambda: fordor_a(True), {"Carrosserie": [0.02, 0.02, 0.025], "Carrosserie2": [0.012, 0.012, 0.014]}),
    "truck": (ford_aa, {"Carrosserie": [0.08, 0.12, 0.07]}),
    "cadillac": (cadillac16, {"Carrosserie": [0.01, 0.01, 0.012]}),
    "ford_v8": (ford32, {"Carrosserie": [0.12, 0.02, 0.02], "Carrosserie2": [0.25, 0.12, 0.08]}),
    "packard": (packard12, {"Carrosserie": [0.06, 0.14, 0.1]}),
    "duesenberg": (duesenberg_j, {"Carrosserie": [0.82, 0.78, 0.66], "Carrosserie2": [0.32, 0.16, 0.1], "Toile": [0.55, 0.5, 0.4]}),
    "rolls_phantom": (rolls_phantom2, {"Carrosserie": [0.05, 0.05, 0.06], "Carrosserie2": [0.35, 0.05, 0.08]}),
    "hispano_j12": (hispano_j12, {"Carrosserie": [0.85, 0.8, 0.68], "Carrosserie2": [0.42, 0.06, 0.08]}),
    "mercedes40": (mercedes540k, {"Carrosserie": [0.1, 0.1, 0.11], "Carrosserie2": [0.55, 0.48, 0.38]}),
    "ford41": (ford41, {"Carrosserie": [0.04, 0.06, 0.1]}),
    "lincoln40": (lincoln40, {"Carrosserie": [0.1, 0.12, 0.2], "Carrosserie2": [0.85, 0.82, 0.72]}),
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
    "delahaye135": (delahaye135m, {"Carrosserie": [0.08, 0.15, 0.35], "Carrosserie2": [0.8, 0.77, 0.68], "Toile": [0.62, 0.58, 0.5]}),
    "talbot150": (talbot_teardrop, {"Carrosserie": [0.45, 0.47, 0.5]}),
    "jaguarxk120": (jaguarxk120, {"Carrosserie": [0.75, 0.73, 0.68], "Toile": [0.5, 0.45, 0.36]}),
    "mercedes300sl": (mercedes300sl, {"Carrosserie": [0.55, 0.57, 0.6]}),
    "ferrari250": (ferrari250, {"Carrosserie": [0.5, 0.02, 0.02]}),
    "continental41": (continental41, {"Carrosserie": [0.02, 0.03, 0.06]}),
    "towncountry46": (towncountry46, {"Carrosserie": [0.12, 0.03, 0.03]}),
    "tucker48": (tucker48, {"Carrosserie": [0.45, 0.05, 0.04]}),
    "bmw327": (bmw327_cab, {"Carrosserie": [0.06, 0.08, 0.16], "Carrosserie2": [0.72, 0.68, 0.58]}),
    "adenauer300": (adenauer300, {"Carrosserie": [0.01, 0.01, 0.012]}),
    "bmw501": (bmw501, {"Carrosserie": [0.3, 0.3, 0.32]}),
    "bmw503": (bmw503, {"Carrosserie": [0.55, 0.56, 0.58]}),
    "bmw507": (bmw507, {"Carrosserie": [0.75, 0.73, 0.68]}),
    "ferrari166": (ferrari166, {"Carrosserie": [0.5, 0.02, 0.02]}),
    "astondb2": (astondb2, {"Carrosserie": [0.1, 0.22, 0.14]}),
    "bentleyrc": (bentleyrc, {"Carrosserie": [0.3, 0.32, 0.35]}),
    "cunninghamc3": (cunninghamc3, {"Carrosserie": [0.75, 0.75, 0.73], "Carrosserie2": [0.1, 0.15, 0.4]}),
    "buickskylark": (buickskylark, {"Carrosserie": [0.6, 0.1, 0.1]}),
    "taxi50": (checker_a2, {"Carrosserie": [0.12, 0.3, 0.16], "Carrosserie2": [0.85, 0.82, 0.7]}),
    "truck50": (ford_f6, {"Carrosserie": [0.1, 0.2, 0.3]}),
    "semi": (semi_aa, {"Carrosserie": [0.3, 0.08, 0.06], "Carrosserie2": [0.85, 0.8, 0.68]}),
    "semi50": (semi_f6, {"Carrosserie": [0.3, 0.08, 0.06], "Carrosserie2": [0.85, 0.8, 0.68]}),
    "rollscloud": (rollscloud, {"Carrosserie": [0.05, 0.05, 0.06], "Carrosserie2": [0.5, 0.48, 0.45]}),
    "eu_2cv": (eu_2cv, {"Carrosserie": [0.56, 0.58, 0.6], "Carrosserie2": [0.12, 0.12, 0.13]}),
    "eu_4cv": (eu_4cv, {"Carrosserie": [0.82, 0.74, 0.5]}),
    "eu_traction": (eu_traction, {"Carrosserie": [0.04, 0.04, 0.05]}),
    "eu_beetle": (eu_beetle, {"Carrosserie": [0.45, 0.5, 0.55]}),
    "eu_mgtd": (eu_mgtd, {"Carrosserie": [0.15, 0.3, 0.2], "Toile": [0.5, 0.45, 0.36]}),
    "eu_landrover": (eu_landrover, {"Carrosserie": [0.33, 0.42, 0.3], "Carrosserie2": [0.55, 0.5, 0.38]}),
    "eu_healey": (eu_healey, {"Carrosserie": [0.6, 0.74, 0.84], "Toile": [0.15, 0.15, 0.16]}),
    "eu_ds": (eu_ds, {"Carrosserie": [0.86, 0.82, 0.7], "Carrosserie2": [0.3, 0.12, 0.2]}),
    "eu_fiat500": (eu_fiat500, {"Carrosserie": [0.55, 0.74, 0.84], "Carrosserie2": [0.12, 0.12, 0.13]}),
    "eu_mini": (eu_mini, {"Carrosserie": [0.72, 0.1, 0.1]}),
    "merc180": (merc180, {"Carrosserie": [0.2, 0.22, 0.25]}),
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
