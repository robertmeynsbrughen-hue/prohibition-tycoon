import math

from kit import Part, box, ell, interp, wheels4


AXLES = (1.10, -1.10)
TIRE_RADIUS = 0.335
TRACK = 0.595
PAINT = "Carrosserie"

# x, demi-largeur, bas de caisse, sommet des ailes, tablier, sommet du pavillon.
# À l'arrière le pavillon rejoint le capot moteur dans les mêmes sections.
PROFILE = (
    (-1.955, 0.46, 0.385, 0.500, 0.518, 0.518),
    (-1.925, 0.56, 0.365, 0.562, 0.599, 0.599),
    (-1.845, 0.66, 0.335, 0.650, 0.690, 0.724),
    (-1.740, 0.72, 0.298, 0.722, 0.740, 0.825),
    (-1.575, 0.77, 0.266, 0.778, 0.780, 0.965),
    (-1.370, 0.79, 0.239, 0.816, 0.801, 1.097),
    (-1.140, 0.78, 0.221, 0.831, 0.817, 1.229),
    (-0.910, 0.775, 0.218, 0.840, 0.826, 1.318),
    (-0.685, 0.775, 0.218, 0.842, 0.842, 1.370),
    (-0.450, 0.775, 0.218, 0.852, 0.849, 1.385),
    (-0.190, 0.777, 0.221, 0.856, 0.852, 1.375),
    (0.025, 0.780, 0.224, 0.860, 0.853, 1.339),
    (0.140, 0.782, 0.225, 0.863, 0.856, 1.265),
    (0.285, 0.785, 0.228, 0.867, 0.857, 1.099),
    (0.410, 0.787, 0.234, 0.873, 0.857, 0.967),
    (0.540, 0.795, 0.238, 0.880, 0.846, 0.870),
    (0.780, 0.803, 0.240, 0.879, 0.821, 0.821),
    (1.060, 0.803, 0.258, 0.862, 0.793, 0.793),
    (1.325, 0.787, 0.273, 0.817, 0.749, 0.749),
    (1.535, 0.747, 0.282, 0.795, 0.717, 0.717),
    (1.720, 0.700, 0.299, 0.738, 0.668, 0.668),
    (1.845, 0.627, 0.320, 0.645, 0.566, 0.566),
    (1.913, 0.532, 0.344, 0.538, 0.486, 0.486),
    (1.944, 0.383, 0.376, 0.417, 0.422, 0.422),
)


def wheel_opening(x, sill):
    opening = sill
    for axle, width, height in ((AXLES[0], 0.380, 0.368), (AXLES[1], 0.331, 0.292)):
        # Coupe les arches à la hauteur du bas de caisse, sans retour vertical.
        offset = (x - axle) / width
        if abs(offset) < 1:
            arch = (TIRE_RADIUS + height) * math.sqrt(1 - offset * offset)
            opening = max(opening, arch)
    return opening


def cross_section(x, side):
    width, sill, fender, deck, roof = (interp(PROFILE, x, j) for j in range(1, 6))
    opening = wheel_opening(x, sill)
    rise = roof - deck
    crown = min(rise * 0.23, 0.060)
    shoulder = fender - 0.095
    if shoulder < deck and fender < deck:
        shoulder = deck - 0.065
    return [(x, roof, 0.0),
            (x, roof - crown, side * width * 0.565),
            (x, deck + rise * 0.54 - crown * 0.38, side * width * 0.695),
            (x, deck, side * width * 0.797),
            (x, fender, side * width * 0.856),
            (x, max(shoulder, opening + 0.063), side * width * 0.956),
            (x, max(sill + (fender - sill) * 0.44, opening + 0.025), side * width),
            (x, opening, side * width * 0.961),
            (x, opening + 0.014, side * width * 0.895)]


def outer_shell(part):
    positions = {row[0] for row in PROFILE}
    for axle, width in ((AXLES[0], 0.380), (AXLES[1], 0.331)):
        positions.update(axle + width * math.cos(math.pi * i / 12) for i in range(13))
    positions = sorted(positions)
    surfaces = {}
    for side in (-1, 1):
        rows = [cross_section(x, side) for x in positions]
        surfaces[side] = []
        for rear, front in zip(rows, rows[1:]):
            for band in range(len(rear) - 1):
                quad = (rear[band], rear[band + 1], front[band + 1], front[band])
                if side < 0:
                    quad = tuple(reversed(quad))
                a, b, c, d = quad
                for tri in ((a, b, c), (a, c, d)):
                    part.tri(PAINT, *tri)
                    surfaces[side].append((band, tri))
        for rear, front in zip(rows, rows[1:]):
            x, y, z = rear[-1]
            xx, yy, zz = front[-1]
            floor = ((x, y, z), (xx, yy, zz), (xx, yy, 0), (x, y, 0))
            part.quad("Noir", *(floor if side < 0 else reversed(floor)))
        for end, sign in ((rows[0], -1), (rows[-1], 1)):
            center = (end[0][0], end[-1][1], 0)
            for first, second in zip(end, end[1:]):
                tri = (center, first, second) if side * sign > 0 else (center, second, first)
                part.tri(PAINT, *tri)
                surfaces[side].append((8, tri))
    return surfaces


def cross(a, b, p):
    return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])


class Decals:
    """Découpe les contours sur les vrais triangles de carrosserie, puis les relève."""

    def __init__(self, part, surface, axes, depth, facing):
        self.part = part
        self.axes = axes
        self.depth = depth
        self.facing = facing
        self.faces = []
        for triangle in surface:
            projected = [tuple(point[a] for a in axes) for point in triangle]
            area = cross(*projected)
            # La projection doit suivre la face tournée vers la vue utilisée.
            normal_sign = -1 if axes == (0, 2) else 1
            if area * normal_sign * facing > 1e-8:
                self.faces.append((triangle, projected, area))

    def fill(self, material, contour, offset=0.002):
        if cross(*contour[:3]) < 0:
            contour = contour[::-1]
        u, v = self.axes
        for triangle, projected, area in self.faces:
            clipped = projected
            for a, b in zip(contour, contour[1:] + contour[:1]):
                if not clipped:
                    break
                polygon = []
                for start, end in zip(clipped, clipped[1:] + clipped[:1]):
                    d0, d1 = cross(a, b, start), cross(a, b, end)
                    inside_start, inside_end = d0 >= 0, d1 >= 0
                    if inside_start != inside_end:
                        t = d0 / (d0 - d1)
                        polygon.append((start[0] + (end[0] - start[0]) * t,
                                        start[1] + (end[1] - start[1]) * t))
                    if inside_end:
                        polygon.append(end)
                clipped = polygon
            points = []
            for p in clipped:
                a = cross(projected[1], projected[2], p) / area
                b = cross(projected[2], projected[0], p) / area
                coord = [0.0, 0.0, 0.0]
                coord[u], coord[v] = p
                coord[self.depth] = sum(weight * vertex[self.depth] for weight, vertex in
                                        zip((a, b, 1 - a - b), triangle)) + offset * self.facing
                points.append(coord)
            for i in range(1, len(points) - 1):
                self.part.tri(material, points[0], points[i], points[i + 1])

    def trim(self, contour, material, inset, border="Joint"):
        self.fill(border, contour)
        cx = sum(u for u, _ in contour) / len(contour)
        cy = sum(v for _, v in contour) / len(contour)
        inner = [(cx + (u - cx) * inset[0], cy + (v - cy) * inset[1]) for u, v in contour]
        self.fill(material, inner, 0.005)

    def stroke(self, contour, width, material):
        for (u, v), (x, y) in zip(contour, contour[1:]):
            length = math.hypot(x - u, y - v)
            du, dv = (v - y) * width / length, (x - u) * width / length
            self.fill(material, [(u + du, v + dv), (u - du, v - dv),
                                 (x - du, y - dv), (x + du, y + dv)], 0.007)


def oval(u, v, ru, rv, sides=14):
    angles = (i * math.tau / sides for i in range(sides))
    return [(u + ru * math.cos(a), v + rv * math.sin(a)) for a in angles]


def fit_windows(part, surfaces):
    upper = [tri for side in surfaces.values() for band, tri in side if band < 4]
    roof = Decals(part, upper, (0, 2), 1, 1)
    # La légère arête du vitrage est dessinée par les deux demi-pare-brise.
    for half in (-1, 1):
        contour = [(0.061, half * 0.006), (0.051, half * 0.325), (0.073, half * 0.404),
                   (0.139, half * 0.430), (0.389, half * 0.452), (0.453, half * 0.409),
                   (0.472, half * 0.320), (0.495, half * 0.006)]
        roof.trim(contour, "Verre", (0.93, 0.96))
    roof.stroke([(0.071, 0), (0.490, 0)], 0.006, "Chrome")
    roof.trim(oval(-1.080, 0, 0.185, 0.381, 16), "Verre", (0.95, 0.955))
    for side, surface in surfaces.items():
        cabin = Decals(part, [tri for band, tri in surface if 0 < band < 4], (0, 1), 2, side)
        cabin.trim([(-0.401, 0.924), (0.375, 0.920), (0.376, 0.958),
                    (0.124, 1.251), (0.025, 1.309), (-0.132, 1.326),
                    (-0.415, 1.335)], "Verre", (0.975, 0.96))
        cabin.trim([(-0.968, 0.941), (-0.871, 0.915), (-0.443, 0.923),
                    (-0.457, 1.331), (-0.599, 1.320), (-0.769, 1.245),
                    (-0.908, 1.103), (-0.978, 0.993)], "Verre", (0.965, 0.96))


def fit_body_details(part, surfaces):
    for side, surface in surfaces.items():
        front = Decals(part, [tri for band, tri in surface if min(p[0] for p in tri) > 1.45],
                       (1, 2), 0, 1)
        lens = oval(0.651, side * 0.526, 0.121, 0.115)
        front.trim(lens, "Optiques", (0.86, 0.86), "Chrome")
        for y in (0.439, 0.476):
            front.stroke([(y, side * 0.141), (y + 0.004, side * 0.297)], 0.006, "Chrome")
        rear = Decals(part, [tri for band, tri in surface if max(p[0] for p in tri) < -1.72],
                      (1, 2), 0, -1)
        rear.trim(oval(0.574, side * 0.451, 0.037, 0.047, 10), "Feux", (0.73, 0.76))
        flank = Decals(part, [tri for band, tri in surface if 3 <= band < 7], (0, 1), 2, side)
        flank.stroke([(-0.665, 0.842), (-0.665, 0.303), (-0.637, 0.280), (0.441, 0.280),
                      (0.473, 0.309), (0.492, 0.830)], 0.0026, "Joint")
        flank.stroke([(-0.603, 0.787), (-0.492, 0.787)], 0.009, "Chrome")
        flank.stroke([(0.563, 0.666), (0.569, 0.778)], 0.005, "Noir")

    body = [tri for surface in surfaces.values() for band, tri in surface if band < 5]
    deck = Decals(part, body, (0, 2), 1, 1)
    lid = [(0.556, -0.397), (0.969, -0.376), (1.385, -0.337), (1.665, -0.270),
           (1.771, -0.216), (1.812, -0.125), (1.825, 0), (1.812, 0.125),
           (1.771, 0.216), (1.665, 0.270), (1.385, 0.337), (0.969, 0.376),
           (0.556, 0.397), (0.556, -0.397)]
    deck.stroke(lid, 0.0027, "Joint")
    deck.stroke([(1.710, -0.045), (1.710, 0.045)], 0.009, "Chrome")
    engine_lid = [(-1.288, -0.239), (-1.351, -0.335), (-1.532, -0.370),
                  (-1.654, -0.302), (-1.702, -0.176), (-1.712, 0.0), (-1.702, 0.176),
                  (-1.654, 0.302), (-1.532, 0.370), (-1.351, 0.335), (-1.288, 0.239),
                  (-1.288, -0.239)]
    deck.stroke(engine_lid, 0.0028, "Joint")
    for i in range(-5, 6):
        z = i * 0.029
        deck.stroke([(-1.524, z), (-1.377, z)], 0.0035, "Joint")
    for sign in (-1, 1):
        box(part, "Noir", (sign * 1.950, 0.452, 0), (0.031, 0.082, 0.245))


def chrome_bumper(part, stations, height):
    # La lame suit le galbe du nez et revient sur chaque aile.
    rails = [(-z, x) for z, x in reversed(stations[1:])] + stations
    sections = [[(x - 0.018, height - 0.021, z), (x + 0.018, height - 0.015, z),
                 (x + 0.018, height + 0.014, z), (x - 0.018, height + 0.021, z)]
                for z, x in rails]
    for a, b in zip(sections, sections[1:]):
        for i in range(4):
            j = (i + 1) % 4
            part.quad("Chrome", a[i], a[j], b[j], b[i])
    part.quad("Chrome", *reversed(sections[0]))
    part.quad("Chrome", *sections[-1])


def gmund_coupe():
    part = Part(PAINT)
    surfaces = outer_shell(part)
    fit_windows(part, surfaces)
    fit_body_details(part, surfaces)
    chrome_bumper(part, [(0, 1.976), (0.31, 1.966), (0.50, 1.935),
                         (0.61, 1.884), (0.685, 1.798), (0.716, 1.700)], 0.355)
    chrome_bumper(part, [(0, -1.974), (0.30, -1.969), (0.48, -1.945),
                         (0.60, -1.894), (0.680, -1.809), (0.730, -1.704)], 0.393)
    width = 0.178
    wheels = wheels4(*AXLES, TRACK, TIRE_RADIUS, width=width, style="disque", n=14)
    for wheel in wheels:
        side = math.copysign(1, wheel.origin[2])
        ell(wheel, "Chrome", (0, 0, side * (width * 0.5 + 0.031)),
            (0.137, 0.137, 0.032), 14, 4)
    return [part, *wheels]
