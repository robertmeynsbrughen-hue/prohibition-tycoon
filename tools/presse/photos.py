# Photos d'illustration du journal « Minuit Chicago » : petites scènes 3D (vrais modèles de voitures du jeu + figurants)
# rendues par le moteur logiciel de carkit, puis passées en noir et blanc tramé façon presse des années 30-50.
#   python3 tools/presse/photos.py   ->  assets/ui/presse/<nom>.png
import sys, os, math, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "carkit"))
from kit import Part, box, cyl, ell
import carshots as CS
from PIL import Image, ImageFilter, ImageOps, ImageDraw

CARS = os.path.join(ROOT, "assets", "models", "cars")
OUT = os.path.join(ROOT, "assets", "ui", "presse")
M = {}
def mat(n, col, met=0.0, rough=0.8, em=(0, 0, 0)):
    M[n] = {"name": n, "col": np.array(col, float), "met": met, "rough": rough, "em": np.array(em, float)}
mat("sol", (0.3, 0.3, 0.3), rough=0.95); mat("trottoir", (0.55, 0.55, 0.53)); mat("brique", (0.45, 0.3, 0.25))
mat("pierre", (0.72, 0.7, 0.66)); mat("vitre", (0.12, 0.13, 0.15), 0.3, 0.2); mat("bois", (0.4, 0.28, 0.16))
mat("manteau", (0.12, 0.12, 0.13)); mat("manteau2", (0.32, 0.28, 0.24)); mat("uniforme", (0.08, 0.1, 0.18))
mat("peau", (0.78, 0.62, 0.5)); mat("chapeau", (0.06, 0.06, 0.06)); mat("clair", (0.7, 0.66, 0.6)); mat("ruban", (0.85, 0.8, 0.3))
mat("fleurs", (0.85, 0.85, 0.82)); mat("fer", (0.08, 0.08, 0.08), 0.5, 0.4); mat("lampe", (1, 1, 0.9), em=(1, 1, 0.8)); mat("tonneau", (0.42, 0.3, 0.18))


class Scene:
    def __init__(self):
        self.P = Part("s"); self.extra = []
    def b(self, m, c, s): box(self.P, m, c, s)
    def c(self, m, c, r, h, ax="y", n=12): cyl(self.P, m, c, r, h, ax, n)
    def e(self, m, c, r): ell(self.P, m, c, r, 10, 6)
    def car(self, name, pos, ang, col, col2=None):
        t, mats, _ = CS.load_glb(os.path.join(CARS, name + ".glb"))
        mats = CS.recolor(mats, col, col2)
        for V, N, mi in CS.rotY(t, ang):
            self.extra.append((V + np.array(pos), N, mats[mi]))
    def man(self, x, z, coat="manteau", hat="fedora", face=0.0, h=1.0):
        # un figurant : jambes, manteau, tête, chapeau (feutre, casquette de police ou tête nue)
        for dz in (-0.1, 0.1):
            self.b("manteau", (x, 0.42 * h, z + dz), (0.14, 0.84 * h, 0.14))
        self.c(coat, (x, 1.12 * h, z), 0.24, 0.85 * h, "y", 10)
        self.c(coat, (x, 0.82 * h, z), 0.27, 0.3 * h, "y", 10)
        self.e("peau", (x, 1.68 * h, z), (0.12, 0.14, 0.12))
        if hat == "fedora":
            self.c("chapeau", (x, 1.79 * h, z), 0.24, 0.02, "y", 14); self.c("chapeau", (x, 1.86 * h, z), 0.13, 0.13, "y", 10)
        elif hat == "flic":
            self.c("uniforme", (x, 1.8 * h, z), 0.15, 0.1, "y", 10); self.b("chapeau", (x + 0.12, 1.76 * h, z), (0.1, 0.02, 0.22))
            self.b("ruban", (x + 0.15, 1.81 * h, z), (0.01, 0.05, 0.05))
    def facade(self, mat_="brique", z=-3.0, w=22.0, h=9.0, door_x=None, windows=True):
        self.b(mat_, (0, h / 2, z), (w, h, 0.4))
        if windows:
            for fy in (3.6, 6.4):
                for fx in np.arange(-w / 2 + 1.5, w / 2 - 1, 2.2):
                    self.b("vitre", (fx, fy, z + 0.21), (1.0, 1.4, 0.04)); self.b("pierre", (fx, fy - 0.78, z + 0.25), (1.2, 0.12, 0.1))
        if door_x is not None:
            self.b("bois", (door_x, 1.15, z + 0.21), (1.2, 2.3, 0.05))
    def street(self, w=22.0):
        self.b("sol", (0, -0.05, 4.0), (w, 0.1, 10.0)); self.b("trottoir", (0, 0.07, -1.6), (w, 0.14, 2.8))
    def tris(self):
        out = []
        for m, ts in self.P.tris.items():
            V = np.array([[a, b, c] for a, b, c in ts], float)
            n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); n /= (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)
            out.append((V, np.repeat(n[:, None, :], 3, axis=1), M[m]))
        return out + self.extra


def press(img, out, w=640, h=420, seed=0):
    # noir et blanc contrasté, léger flou, trame de points, grain, bords sombres : une photo de presse tirée sur papier journal
    g = ImageOps.grayscale(img)
    g = ImageOps.autocontrast(g, cutoff=1)
    g = ImageOps.fit(g, (w * 2, h * 2), Image.LANCZOS, centering=(0.5, 0.55))
    a = np.asarray(g, float) / 255.0
    a = np.clip((a - 0.5) * 1.25 + 0.52, 0, 1)
    yy, xx = np.mgrid[0:h * 2, 0:w * 2]
    cx, cy = w, h * 1.05
    vig = 1.0 - 0.45 * (((xx - cx) / (w * 1.2)) ** 2 + ((yy - cy) / (h * 1.2)) ** 2)
    a = a * np.clip(vig, 0.4, 1.0)
    rng = np.random.default_rng(seed)
    a = np.clip(a + rng.normal(0, 0.05, a.shape), 0, 1)
    # trame : cellules de 5 px tournées de 45°, rayon du point selon l'obscurité
    cell = 5.0
    u = (xx + yy) / math.sqrt(2); v = (xx - yy) / math.sqrt(2)
    fu = (u / cell) % 1.0 - 0.5; fv = (v / cell) % 1.0 - 0.5
    d = np.sqrt(fu ** 2 + fv ** 2)
    dark = 1.0 - a
    dot = (d < np.sqrt(dark) * 0.62).astype(float)
    tone = 0.92 - dot * 0.84
    im = Image.fromarray((np.clip(tone * 0.55 + a * 0.45, 0, 1) * 255).astype(np.uint8))
    im = im.filter(ImageFilter.GaussianBlur(0.7)).resize((w, h), Image.LANCZOS)
    im = ImageOps.colorize(im, (22, 20, 18), (232, 228, 214))
    im.save(out)


VIEW = (-0.42, -0.13, -1.0)
def shoot(sc, name, ppm=70, seed=0, crop=(0.16, 0.42, 0.84, 0.97)):
    img, _ = CS.render(sc.tris(), None, VIEW, (0, 1, 0), ppm, ss=2, bg=(200, 200, 196), shadow=True)
    W_, H_ = img.size
    img = img.crop((int(crop[0] * W_), int(crop[1] * H_), int(crop[2] * W_), int(crop[3] * H_)))     # cadrage serré sur la scène
    press(img, os.path.join(OUT, name + ".png"), seed=seed)
    print("ok", name, img.size)


def fusillade():
    s = Scene(); s.street(); s.facade(door_x=-4.0)
    s.c("fer", (5.5, 2.2, -0.6), 0.06, 4.4, "y", 8); s.b("lampe", (5.5, 4.45, -0.6), (0.3, 0.2, 0.3))
    s.car("sedan", (0.0, 0, 1.6), 0.0, (0.05, 0.05, 0.06), (0.03, 0.03, 0.03))
    for k in range(14):                                    # impacts de balles sur la portière et le mur
        s.b("chapeau", (-1.2 + (k * 37 % 23) / 10.0, 0.75 + (k * 13 % 7) / 10.0, 2.55), (0.05, 0.05, 0.02))
        s.b("chapeau", (-3.0 + (k * 29 % 41) / 10.0, 1.4 + (k * 17 % 11) / 10.0, -2.78), (0.07, 0.07, 0.02))
    for x in (-4.5, 3.8):
        s.b("fer", (x, 0.5, 4.2), (0.06, 1.0, 0.06))
    s.b("ruban", (-0.35, 0.95, 4.2), (8.3, 0.06, 0.01))
    s.man(-3.2, 4.8, "uniforme", "flic"); s.man(2.6, 5.0, "uniforme", "flic")
    s.man(4.6, 3.5, "manteau2", "fedora"); s.man(5.3, 3.9, "manteau", "fedora"); s.man(-5.4, 2.6, "manteau2", "fedora")
    shoot(s, "fusillade", seed=1)


def arrestation():
    s = Scene(); s.street(); s.facade(door_x=0.5)
    s.car("police_car", (-2.5, 0, 1.8), 0.0, (0.02, 0.02, 0.025), (0.012, 0.012, 0.014))
    s.man(2.2, 2.2, "manteau", "fedora"); s.man(1.6, 2.4, "uniforme", "flic"); s.man(2.8, 2.5, "uniforme", "flic")
    s.man(4.8, -1.0, "manteau2", "fedora"); s.man(5.5, -0.6, "clair", "fedora")
    s.b("fer", (2.2, 1.1, 2.48), (0.3, 0.06, 0.04))
    shoot(s, "arrestation", seed=2)


def saisie():
    s = Scene(); s.street(); s.facade(door_x=-1.0)
    s.car("truck", (2.6, 0, 1.9), 0.0, (0.1, 0.1, 0.1))
    for k in range(9):
        s.c("tonneau", (-4.4 + (k % 3) * 0.75, 0.45 + (k // 3) * 0.0, -0.9 + (k // 3) * 0.75), 0.33, 0.9, "y", 12)
    s.b("bois", (-2.2, 0.3, 0.6), (1.2, 0.08, 0.2))
    s.man(-2.6, 1.1, "uniforme", "flic"); s.man(-1.4, 0.4, "uniforme", "flic"); s.man(0.2, 1.4, "manteau", "fedora")
    s.man(-5.6, 2.6, "manteau2", "fedora")
    shoot(s, "saisie", seed=3)


def tribunal():
    s = Scene(); s.b("sol", (0, -0.05, 4.0), (22, 0.1, 12))
    for k in range(5):
        s.b("pierre", (0, 0.15 + k * 0.3, -1.0 - k * 0.5), (14 - k * 0.4, 0.3, 1.0))
    s.b("pierre", (0, 5.0, -4.5), (14, 10, 1.0))
    for k in range(6):
        s.c("clair", (-5.5 + k * 2.2, 4.3, -3.2), 0.38, 7.0, "y", 14)
    s.b("pierre", (0, 8.1, -3.2), (13.6, 0.8, 1.4))
    s.b("vitre", (0, 2.6, -3.95), (2.0, 3.6, 0.05))
    for k in range(7):
        x = -4.5 + k * 1.4
        s.man(x, 2.6 + (k % 2) * 0.6, "manteau" if k % 2 else "manteau2", "fedora")
        s.b("chapeau", (x + 0.25, 1.55, 2.6 + (k % 2) * 0.6), (0.18, 0.14, 0.22))       # appareils photo
    shoot(s, "tribunal", seed=4, crop=(0.12, 0.1, 0.92, 0.95))


def funerailles():
    s = Scene(); s.street(); s.facade("pierre", door_x=-3.0)
    s.b("pierre", (-3.0, 4.6, -2.7), (2.4, 1.6, 0.2))
    s.car("cadillac", (1.5, 0, 1.8), 0.0, (0.02, 0.02, 0.02))
    for k in range(5):
        s.c("fleurs", (-0.6 + k * 0.9, 1.5, 0.9), 0.32, 0.12, "z", 14)
    for k in range(6):
        s.man(-5.8 + k * 0.7, -0.6 + (k % 2) * 0.5, "manteau", "fedora")
    s.man(4.8, -0.4, "manteau", "fedora"); s.man(5.6, -0.8, "manteau", "fedora")
    shoot(s, "funerailles", seed=5)


def famille():
    s = Scene(); s.street(26); s.facade(w=26, door_x=6.0)
    for k, (car, col) in enumerate([("packard", (0.03, 0.03, 0.035)), ("lincoln40", (0.03, 0.03, 0.035)), ("cadillac", (0.03, 0.03, 0.035))]):
        s.car(car, (-7.0 + k * 6.2, 0, 1.8), 0.0, col)
    s.man(-4.2, 3.4, "manteau", "fedora"); s.man(2.2, 3.5, "manteau2", "fedora"); s.man(8.4, 0.6, "manteau", "fedora"); s.man(9.0, 3.4, "clair", "fedora")
    shoot(s, "famille", seed=6, crop=(0.06, 0.45, 0.94, 0.97))


def fbi():
    s = Scene(); s.street(); s.facade("pierre", door_x=1.0)
    s.car("ford41", (-3.2, 0, 1.8), 0.0, (0.03, 0.03, 0.035))
    for k, x in enumerate([0.4, 1.6, 2.8]):
        s.man(x, 0.2 + k * 0.5, "manteau", "fedora")
        s.b("carton" if False else "bois", (x + 0.26, 1.05, 0.45 + k * 0.5), (0.5, 0.36, 0.4))
    s.man(4.6, 2.6, "manteau2", "fedora"); s.man(-6.0, -0.8, "uniforme", "flic")
    shoot(s, "fbi", seed=7)


if __name__ == "__main__" and "--pubs" not in sys.argv:
    os.makedirs(OUT, exist_ok=True)
    for f in [fusillade, arrestation, saisie, tribunal, funerailles, famille, fbi]:
        f()


# ------------------------------------------------------------------ les réclames de voitures de la Gazette
ADS = [("ford_v8", (0.34, 0.34, 0.36), None), ("packard", (0.3, 0.3, 0.32), None), ("lincoln40", (0.32, 0.32, 0.34), (0.7, 0.7, 0.68)),
       ("ford41", (0.36, 0.36, 0.38), None), ("mercury49", (0.33, 0.33, 0.35), None), ("belair55", (0.62, 0.62, 0.6), (0.25, 0.25, 0.27)),
       ("impala58", (0.36, 0.36, 0.38), (0.7, 0.7, 0.68)), ("mustang64", (0.4, 0.4, 0.42), None)]


def ad(name, col, col2):
    t, mats, _ = CS.load_glb(os.path.join(CARS, name + ".glb"))
    mats = CS.recolor(mats, col, col2)
    img, _ = CS.render(t, mats, (-0.75, -0.3, -0.58), (0, 1, 0), 90, ss=2, bg=(240, 238, 230), shadow=True)
    g = ImageOps.autocontrast(ImageOps.grayscale(img), cutoff=1)
    g = ImageOps.pad(g, (int(g.width * 1.08), int(g.width * 1.08 * 0.55)), color=240)
    w, h = 400, 220
    g = g.resize((w * 2, h * 2), Image.LANCZOS)
    a = np.asarray(g, float) / 255.0
    yy, xx = np.mgrid[0:h * 2, 0:w * 2]
    u = (xx + yy) / math.sqrt(2); v = (xx - yy) / math.sqrt(2)
    d = np.sqrt(((u / 4.0) % 1.0 - 0.5) ** 2 + ((v / 4.0) % 1.0 - 0.5) ** 2)
    dot = (d < np.sqrt(1.0 - a) * 0.6).astype(float)
    tone = np.where(a > 0.9, 1.0, 0.95 - dot * 0.85)
    im = Image.fromarray((np.clip(tone * 0.6 + a * 0.4, 0, 1) * 255).astype(np.uint8))
    im = im.filter(ImageFilter.GaussianBlur(0.6)).resize((w, h), Image.LANCZOS)
    ImageOps.colorize(im, (30, 26, 22), (236, 228, 204)).save(os.path.join(OUT, "pub_" + name + ".png"))
    print("ok pub", name)


if __name__ == "__main__" and "--pubs" in sys.argv:
    for n, c1, c2 in ADS:
        ad(n, c1, c2)
