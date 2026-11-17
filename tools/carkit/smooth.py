# Carrosseries lisses : une caisse = un profil de côté (stations) + des sections transversales,
# affinée en tranches fines (interpolation monotone), puis vitres, encadrements et joints d'ouvrants
# posés SUR la tôle. Repère du kit : x vers l'avant, y vers le haut, z vers la droite ; sol en y = 0.
import math
import numpy as np
from kit import Part, box, cyl, ell

# ------------------------------------------------------------------ interpolation monotone (pas de dépassement)

def pchip(xs, ys, xq):
    xs = np.asarray(xs, float); ys = np.asarray(ys, float); xq = np.asarray(xq, float)
    n = len(xs)
    if n == 1:
        return np.full_like(xq, ys[0])
    h = np.diff(xs); d = np.diff(ys) / h
    m = np.zeros(n)
    m[0] = d[0]; m[-1] = d[-1]
    for k in range(1, n - 1):
        if d[k - 1] * d[k] <= 0:
            m[k] = 0.0
        else:
            w1 = 2 * h[k] + h[k - 1]; w2 = h[k] + 2 * h[k - 1]
            m[k] = (w1 + w2) / (w1 / d[k - 1] + w2 / d[k])
    out = np.empty_like(xq)
    for i, x in enumerate(xq):
        k = int(np.clip(np.searchsorted(xs, x) - 1, 0, n - 2))
        t = (x - xs[k]) / h[k]
        t = min(max(t, 0.0), 1.0)
        h00 = 2 * t ** 3 - 3 * t ** 2 + 1; h10 = t ** 3 - 2 * t ** 2 + t
        h01 = -2 * t ** 3 + 3 * t ** 2; h11 = t ** 3 - t ** 2
        out[i] = h00 * ys[k] + h10 * h[k] * m[k] + h01 * ys[k + 1] + h11 * h[k] * m[k + 1]
    return out


# ------------------------------------------------------------------ la caisse

class Body:
    """keys : [(x, yb, belt, yt, wb, wbelt, tumble, eu, el)]
    yb bas de caisse, belt ligne de ceinture (là où la caisse est la plus large), yt le haut (toit, capot ou malle),
    wb demi-largeur en bas, wbelt demi-largeur à la ceinture, tumble rentrée du haut des flancs (0..0,4),
    eu / el exposants de superellipse au-dessus / en dessous de la ceinture (2 = rond, 6 = carré)."""

    def __init__(self, keys, step=0.12, nu=6, nl=4, arches=None, arch_gap=0.07, mat="Carrosserie", matfn=None):
        keys = sorted([tuple(k) + (0.0,) * (10 - len(k)) for k in keys], key=lambda k: k[0])
        kx = [k[0] for k in keys]
        for i in range(1, len(kx)):          # x strictement croissants
            if kx[i] <= kx[i - 1] + 0.005:
                kx[i] = kx[i - 1] + 0.02
        xs = []
        for i, (a, b) in enumerate(zip(kx, kx[1:])):
            # plus de tranches là où la caisse change vite (pare-brise, lunette, auvent)
            dy = max(abs(keys[i + 1][3] - keys[i][3]), abs(keys[i + 1][2] - keys[i][2]), abs(keys[i + 1][5] - keys[i][5]))
            m = max(1, int(math.ceil((b - a) / step)), int(math.ceil(dy / 0.08)))
            xs += [a + (b - a) * i / m for i in range(m)]
        xs.append(kx[-1])
        self.xs = np.array(xs)
        cols = list(zip(*keys))
        self.v = [pchip(kx, cols[c], self.xs) for c in range(1, 10)]
        if arches:
            yb, belt = self.v[0], self.v[1]
            for wx, r in arches:
                R = r + arch_gap
                for i, x in enumerate(self.xs):
                    dx = x - wx
                    if abs(dx) < R:
                        top = r + math.sqrt(R * R - dx * dx) * 0.96
                        yb[i] = min(max(yb[i], top), belt[i] - 0.07)
        self.nu, self.nl, self.mat, self.matfn = nu, nl, mat, matfn

    def prm(self, x):
        return [float(np.interp(x, self.xs, c)) for c in self.v]

    SH = 0.06      # hauteur de l'épaulement (caisse ponton : ceinture -> pied du pavillon)
    US = 0.3       # part de u consacrée à l'épaulement

    def P(self, x, u, s=1.0):
        # point SUR le maillage : interpolation entre les deux tranches voisines (comme les quads construits),
        # pour que vitres, cadres et joints épousent exactement la tôle
        xs = self.xs
        if x <= xs[0] or x >= xs[-1]:
            return self.Praw(min(max(x, xs[0]), xs[-1]), u, s)
        i = int(np.searchsorted(xs, x)) - 1
        t = (x - xs[i]) / (xs[i + 1] - xs[i])
        return self.Praw(xs[i], u, s) * (1 - t) + self.Praw(xs[i + 1], u, s) * t

    def Praw(self, x, u, s=1.0):
        yb, belt, yt, wb, wbelt, tum, eu, el, wg = self.prm(x)
        if u >= 0 and wg > 0.02:
            if u < self.US:
                a = u / self.US * math.pi / 2
                z = wg + (wbelt - wg) * math.cos(a) ** 0.8
                y = belt + self.SH * math.sin(a) ** 0.8
            else:
                a = min((u - self.US) / (1 - self.US), 1.0) * math.pi / 2
                c = max(math.cos(a), 0.0) ** (2.0 / eu); sy = math.sin(a) ** (2.0 / eu)
                z = wg * c * (1 - tum * sy); y = belt + self.SH + max(0.0, yt - belt - self.SH) * sy
        elif u >= 0:
            a = min(u, 1.0) * math.pi / 2
            c = max(math.cos(a), 0.0) ** (2.0 / eu); sy = math.sin(a) ** (2.0 / eu)
            z = wbelt * c * (1 - tum * sy); y = belt + (yt - belt) * sy
        else:
            a = min(-u, 1.0) * math.pi / 2
            c = max(math.cos(a), 0.0) ** (2.0 / el); sl = math.sin(a) ** (2.0 / el)
            z = wbelt * c * (1 - (1 - wb / max(wbelt, 1e-6)) * sl); y = belt - (belt - yb) * sl
        return np.array([x, y, s * z])

    def N(self, x, u, s=1.0):
        e = 0.004
        tx = self.P(x + e, u, s) - self.P(x - e, u, s)
        tu = self.P(x, min(u + e, 1.0), s) - self.P(x, max(u - e, -1.0), s)
        n = np.cross(tu, tx) * s
        L = np.linalg.norm(n)
        if L < 1e-9:
            return np.array([0.0, 1.0 if u > 0 else -1.0, 0.0])
        n /= L
        p = self.P(x, u, s); yb, belt, yt = self.prm(x)[:3]
        if np.dot(n, p - np.array([x, (yb + belt) / 2 if u < 0 else belt, 0.0])) < 0:
            n = -n
        return n

    def x_where_top(self, y, xa, xb):
        """x entre xa et xb où le haut de la caisse vaut y (pente du pare-brise ou de la lunette)."""
        ya = self.prm(xa)[2] - y
        for _ in range(30):
            m = (xa + xb) / 2
            if (self.prm(m)[2] - y) * ya > 0:
                xa = m
            else:
                xb = m
        return (xa + xb) / 2

    def center_line(self, part, mat, x0, x1, n=20, w=0.012):
        self.ribbon(part, mat, [(x0 + (x1 - x0) * i / n, 1.0, 1.0) for i in range(n + 1)], w=w)

    def u_of_y(self, x, y):
        yb, belt, yt = self.prm(x)[:3]
        lo, hi = (0.0, 1.0) if y >= belt else (-1.0, 0.0)
        for _ in range(28):
            m = (lo + hi) / 2
            if self.P(x, m)[1] < y:
                lo = m
            else:
                hi = m
        return (lo + hi) / 2

    def u_of_z(self, x, z):
        """sur le dessus : u tel que la demi-largeur vaille z (z décroît quand u monte vers l'axe)."""
        lo, hi = 0.0, 1.0
        for _ in range(28):
            m = (lo + hi) / 2
            if self.P(x, m)[2] > z:
                lo = m
            else:
                hi = m
        return (lo + hi) / 2

    def ring_us(self):
        us = [-1.0 + i / self.nl for i in range(self.nl)] + [i / self.nu for i in range(self.nu + 1)]
        # tour complet : flanc droit de bas en haut, puis flanc gauche de haut en bas
        return [(u, 1.0) for u in us] + [(u, -1.0) for u in reversed(us[1:-1])]

    def build(self, part):
        ring = self.ring_us()
        R = [[self.Praw(x, u, s) for u, s in ring] for x in self.xs]
        n = len(ring)
        for i in range(len(self.xs) - 1):
            A, B = R[i], R[i + 1]
            for k in range(n):
                k2 = (k + 1) % n
                m = self.mat
                if self.matfn:
                    xm = (self.xs[i] + self.xs[i + 1]) / 2
                    um = (ring[k][0] + ring[k2][0]) / 2 if ring[k][1] == ring[k2][1] else 1.0
                    m = self.matfn(xm, um) or self.mat
                part.quad(m, A[k], A[k2], B[k2], B[k])
        for S, rev in ((R[0], True), (R[-1], False)):
            ctr = sum(S) / len(S)
            for k in range(n):
                a, b = S[k], S[(k + 1) % n]
                if rev:
                    part.tri(self.mat, ctr, b, a)
                else:
                    part.tri(self.mat, ctr, a, b)
        return self

    # -------------------------------------------------------------- éléments posés sur la tôle

    def grid(self, part, mat, rows, off=0.012):
        """rows : liste de rangées de (x, u, s) de même longueur -> maillage collé à la tôle."""
        V = [[self.P(x, u, s) + self.N(x, u, s) * off for x, u, s in row] for row in rows]
        for i in range(len(V) - 1):
            for k in range(len(V[i]) - 1):
                part.quad(mat, V[i][k], V[i][k + 1], V[i + 1][k + 1], V[i + 1][k])

    def ribbon(self, part, mat, pts, w=0.011, off=0.009, closed=False):
        """trait collé à la tôle le long d'une polyligne de (x, u, s)."""
        P = [self.P(x, u, s) + self.N(x, u, s) * off for x, u, s in pts]
        N = [self.N(x, u, s) for x, u, s in pts]
        if closed:
            P.append(P[0]); N.append(N[0])
        L = []
        for i, p in enumerate(P):
            a = P[max(i - 1, 0)] if not (closed and i == 0) else P[-2]
            b = P[min(i + 1, len(P) - 1)] if not (closed and i == len(P) - 1) else P[1]
            T = b - a; T /= (np.linalg.norm(T) + 1e-9)
            W = np.cross(T, N[i]); W /= (np.linalg.norm(W) + 1e-9)
            L.append((p - W * w, p + W * w))
        for i in range(len(L) - 1):
            part.quad(mat, L[i][0], L[i + 1][0], L[i + 1][1], L[i][1])

    def side_window(self, part, x_front, x_back, y0, y1, s, slope_f=0.0, slope_b=0.0, frame="Chrome", nx=5, ny=3, r=0.04):
        """vitre latérale entre y0 et y1 ; slope_f / slope_b : recul du montant avant / arrière en haut (m)."""
        def edge(t, j):
            y = y0 + (y1 - y0) * j / ny
            f = x_front - slope_f * j / ny
            b = x_back + slope_b * j / ny
            x = f + (b - f) * t
            return (x, self.u_of_y(x, y), s)
        rows = [[edge(i / nx, j) for j in range(ny + 1)] for i in range(nx + 1)]
        self.grid(part, "Verre", rows, 0.01)
        if frame:
            loop = [rows[0][j] for j in range(ny + 1)] + [rows[i][ny] for i in range(1, nx + 1)] + \
                   [rows[nx][j] for j in range(ny - 1, -1, -1)] + [rows[i][0] for i in range(nx - 1, 0, -1)]
            self.ribbon(part, frame, loop, w=0.014, off=0.012, closed=True)

    def top_window(self, part, xa, xb, hwa, hwb, frame="Chrome", nx=6, nz=5, round_=0.6, uband=None, fill="Verre", fw=0.016):
        """pare-brise / lunette : région du dessus entre xa et xb, demi-largeur hwa -> hwb, coins arrondis.
        uband : limite basse en u (sinon donnée par la demi-largeur)."""
        rows = []
        for i in range(nx + 1):
            t = i / nx
            x = xa + (xb - xa) * t
            hw = (hwa + (hwb - hwa) * t) * (1 - (abs(2 * t - 1) * 0.9) ** 6) ** (0.5 * round_)   # coins arrondis, jamais en pointe
            hw = min(hw, 0.97 * self.P(x, 0.35)[2])
            u0 = self.u_of_z(x, hw) if uband is None else uband
            u0 = min(u0, 0.985)
            row = [(x, u0 + (1 - u0) * k / nz, 1.0) for k in range(nz + 1)] + \
                  [(x, 1 - (1 - u0) * k / nz, -1.0) for k in range(1, nz + 1)]
            rows.append(row)
        if fill:
            self.grid(part, fill, rows, 0.012)
        if frame:
            loop = list(rows[0]) + [rows[i][-1] for i in range(1, nx + 1)] + list(reversed(rows[nx][:-1])) + [rows[i][0] for i in range(nx - 1, 0, -1)]
            self.ribbon(part, frame, loop, w=fw, off=0.014, closed=True)
        return rows

    def top_outline(self, part, pts_xz, mat="Noir", n=5):
        """contour fermé sur le dessus (capot, malle) : demi-contour (x, z>=0) d'un bout de l'axe à l'autre."""
        P = np.array(pts_xz, float)
        dense = []
        for i in range(len(P) - 1):
            for k in range(n):
                dense.append(P[i] + (P[i + 1] - P[i]) * k / n)
        dense.append(P[-1])
        right = [(x, self.u_of_z(x, z) if z > 1e-4 else 1.0, 1.0) for x, z in dense]
        left = [(x, u, -1.0) for x, u, _ in reversed(right[1:-1])]
        self.ribbon(part, mat, right + left, closed=True)

    def side_line(self, part, pts_xy, s, mat="Noir", n=3, w=0.011, closed=False):
        """trait sur le flanc le long de points (x, y) : joints de portes, baguettes."""
        P = np.array(pts_xy, float)
        dense = []
        rng = len(P) if closed else len(P) - 1
        for i in range(rng):
            a, b = P[i], P[(i + 1) % len(P)]
            for k in range(n):
                dense.append(a + (b - a) * k / n)
        if not closed:
            dense.append(P[-1])
        pts = [(x, self.u_of_y(x, y), s) for x, y in dense]
        self.ribbon(part, mat, pts, w=w, closed=closed)

    def door(self, part, xf, xb, y0, y1, s, lean=0.0, handle=True, round_top=0.0):
        """contour de portière : bord avant xf, arrière xb, du bas y0 au haut y1 (lean : recul en haut)."""
        pts = [(xf, y0), (xf - lean * 0.5, (y0 + y1) / 2), (xf - lean, y1 - round_top), (xf - lean - round_top, y1),
               (xb + round_top, y1), (xb, y1 - round_top), (xb, y0)]
        self.side_line(part, pts, s, closed=True)
        if handle:
            hx = xb + 0.12 if xb < xf else xb - 0.12
            yh = y0 + (y1 - y0) * 0.62
            if y1 > self.prm(hx)[1] + 0.05:
                yh = self.prm(hx)[1] - 0.06
            p = self.P(hx, self.u_of_y(hx, yh), s)
            box(part, "Chrome", (p[0], p[1], p[2] + s * 0.012), (0.12, 0.022, 0.025))

    def band(self, part, mat, x0, x1, y0, y1, s, nx=8, ny=3, off=0.008):
        """aplat de couleur collé au flanc (bande bicolore, panneau de bois, damier)."""
        rows = [[(x0 + (x1 - x0) * i / nx, self.u_of_y(x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny), s) for j in range(ny + 1)] for i in range(nx + 1)]
        self.grid(part, mat, rows, off)

    def surface_pt(self, x, y, s, off=0.0):
        u = self.u_of_y(x, y)
        return self.P(x, u, s) + self.N(x, u, s) * off


# ------------------------------------------------------------------ ailes séparées (années 30-40, Coccinelle)

def _cos_interp(xs, ys, x):
    for i in range(len(xs) - 1):
        a, b = xs[i], xs[i + 1]
        if (a - x) * (b - x) <= 0:
            t = 0.0 if b == a else (x - a) / (b - a)
            t = (1 - math.cos(t * math.pi)) / 2
            return ys[i] + (ys[i + 1] - ys[i]) * t
    return ys[0] if (x - xs[0]) * (xs[-1] - xs[0]) < 0 else ys[-1]


def fender(part, wx, r, side, ctrl, zin, depth=0.14, gap=0.06, mat="Carrosserie", N=16, ny=5, skirt=False, board_y=0.47):
    """aile bombée : ctrl = [(x, haut, z_ext)] de l'avant vers l'arrière ; l'arche suit la roue (wx, r).
    depth : épaisseur visible de l'aile hors de l'arche ; skirt : jupe (roue arrière carénée)."""
    cs = sorted(ctrl, key=lambda c: c[0])
    xs = [c[0] for c in cs]; ys = [c[1] for c in cs]; zo = [c[2] for c in cs]
    # courbe continue (interpolation monotone) : plus de méplats ni de décrochés aux points de contrôle
    dense_x = np.linspace(xs[0], xs[-1], N)
    top_d = pchip(xs, ys, dense_x); zo_d = pchip(xs, zo, dense_x)
    st = []
    R = r + gap
    for i in range(N):
        x = float(dense_x[i])
        top = float(top_d[i])
        zout = float(zo_d[i])
        base = top - min(depth, max(0.035, (top - board_y) * 0.85))   # l'aile s'amincit et se pose sur le marchepied
        d = x - wx
        if abs(d) < R and not skirt:
            base = max(base, r + math.sqrt(R * R - d * d) * 0.97)
        base = min(base, top - 0.03)
        half = []
        for k in range(ny + 1):
            a = k / ny * math.pi
            z = zin + (zout - zin) * (1 - math.cos(a)) / 2
            b = base if k > ny // 2 else max(base, top - 0.16)      # le bord intérieur reste sous la tôle
            y = b + (top - b) * math.sin(a) ** 0.7
            half.append(np.array([x, y, side * z]))
        st.append(half)
    for i in range(N - 1):
        A, B = st[i], st[i + 1]
        for k in range(ny):
            if side < 0:                     # stations rangées d'arrière en avant
                part.quad(mat, A[k], A[k + 1], B[k + 1], B[k])
            else:
                part.quad(mat, A[k], B[k], B[k + 1], A[k + 1])
    for S, rev in ((st[0], True), (st[-1], False)):
        ctr = sum(S) / len(S)
        for k in range(ny):
            part.tri(mat, ctr, S[k], S[k + 1])


def running_board(part, x0, x1, y, zin, zout, mat="Noir", edge="Carrosserie"):
    for s in (1, -1):
        box(part, mat, ((x0 + x1) / 2, y, s * (zin + zout) / 2), (x0 - x1, 0.035, zout - zin))
        box(part, edge, ((x0 + x1) / 2, y - 0.03, s * (zin + zout) / 2), (x0 - x1, 0.03, zout - zin + 0.01))


# ------------------------------------------------------------------ pare-chocs galbés

def bumper(part, x, y, hw, h=0.1, d=0.08, wrap=0.12, sign=1.0, mat="Chrome", n=18, ends=0.0):
    """lame de pare-chocs qui s'enroule sur les côtés : x de face, wrap = recul aux extrémités, sign = +1 avant, -1 arrière."""
    secs = []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        z = hw * t
        xc = x - sign * wrap * abs(t) ** 2.6
        hh = h * (1 - 0.25 * abs(t) ** 6)
        ring = []
        for k in range(6):
            a = 2 * math.pi * k / 6
            ca, sa = math.cos(a), math.sin(a)
            px = xc + sign * (d / 2) * math.copysign(abs(ca) ** 0.5, ca)
            py = y + (hh / 2) * math.copysign(abs(sa) ** 0.5, sa)
            ring.append(np.array([px, py, z]))
        secs.append(ring)
    for i in range(n):
        for k in range(6):
            k2 = (k + 1) % 6
            part.quad(mat, secs[i][k], secs[i][k2], secs[i + 1][k2], secs[i + 1][k])
    for S in (secs[0], secs[-1]):
        ctr = sum(S) / len(S)
        for k in range(6):
            part.tri(mat, ctr, S[k], S[(k + 1) % 6])
    if ends:
        for zz in (ends, -ends):
            ell(part, mat, (x + sign * 0.02, y + 0.07, zz), (0.05, 0.12, 0.035), 10, 6)


def lamp(part, x, y, z, r=0.1, depth=0.08, rim="Chrome", lens="Optiques", axis="x", sign=1.0):
    """phare encastré : bague chromée + glace bombée, tournés vers l'avant (sign = +1) ou l'arrière."""
    cyl(part, rim, (x, y, z), r, depth, axis, 16)
    ell(part, lens, (x + sign * depth / 2, y, z), (0.03, r * 0.86, r * 0.86), 16, 6)


def taillamp(part, x, y, z, r=0.05, sign=-1.0):
    cyl(part, "Chrome", (x, y, z), r * 1.15, 0.03, "x", 12)
    ell(part, "Feux", (x + sign * 0.02, y, z), (0.025, r, r), 12, 6)
