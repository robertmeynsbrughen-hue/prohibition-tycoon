extends RefCounted
## Les armes : une seule définition (vue de profil) sert au modèle 3D tenu en main et à l'icône des menus.
## Repère : z vers l'avant (canon), y vers le haut, la poignée est à l'origine. Unités : mètres.

const P := preload("res://scripts/props.gd")

const KIND := {
	"poing": "knuckles", "revolver": "revolver", "pompe": "shotgun", "thompson": "tommy", "bar": "bar",
	"colt1911": "pistol", "garand": "rifle", "carbine": "carbine", "thompson_m1": "smg", "grease": "grease", "bar_a2": "bar",
	"model10": "revolver", "detective": "snub", "ppk": "pistol_small", "silencieux": "silenced", "lupara": "sawed",
	"auto5": "shotgun", "carbine_sp": "carbine", "m3_sp": "grease",
	"python": "revolver", "model29": "revolver", "hs22": "silenced", "ithaca": "shotgun", "m14": "rifle", "m16": "m16",
}
const LONG := ["shotgun", "tommy", "bar", "rifle", "carbine", "smg", "grease", "sawed", "m16"]

# ["b", matière, z0, z1, y centre, hauteur, largeur] · ["c", matière, z0, z1, y, rayon] (cylindre le long de z) · ["d", matière, z, y, rayon, épaisseur] (disque)
# matières : M = acier bruni, W = bois, C = acier clair
const PARTS := {
	"pistol": [["b", "M", -0.05, 0.17, 0.035, 0.035, 0.028], ["b", "M", -0.03, 0.12, 0.008, 0.022, 0.026], ["b", "W", -0.055, -0.015, -0.045, 0.09, 0.03], ["b", "M", 0.0, 0.035, -0.012, 0.012, 0.01]],
	"pistol_small": [["b", "M", -0.04, 0.12, 0.03, 0.03, 0.024], ["b", "M", -0.025, 0.08, 0.008, 0.018, 0.022], ["b", "M", -0.045, -0.012, -0.035, 0.07, 0.026]],
	"silenced": [["b", "M", -0.04, 0.12, 0.03, 0.03, 0.024], ["b", "M", -0.025, 0.08, 0.008, 0.018, 0.022], ["b", "M", -0.045, -0.012, -0.035, 0.07, 0.026], ["c", "C", 0.12, 0.3, 0.03, 0.014]],
	"revolver": [["c", "M", 0.03, 0.17, 0.042, 0.009], ["c", "C", -0.012, 0.035, 0.035, 0.02], ["b", "M", -0.03, 0.035, 0.028, 0.045, 0.026], ["b", "W", -0.065, -0.025, -0.03, 0.075, 0.03], ["b", "M", -0.005, 0.02, -0.005, 0.012, 0.01]],
	"snub": [["c", "M", 0.03, 0.075, 0.042, 0.009], ["c", "C", -0.012, 0.035, 0.035, 0.02], ["b", "M", -0.03, 0.035, 0.028, 0.045, 0.026], ["b", "W", -0.06, -0.025, -0.025, 0.06, 0.03]],
	"knuckles": [["b", "C", -0.05, 0.05, 0.0, 0.035, 0.03], ["d", "C", -0.03, 0.025, 0.012, 0.03], ["d", "C", 0.0, 0.025, 0.012, 0.03], ["d", "C", 0.03, 0.025, 0.012, 0.03]],
	"shotgun": [["b", "W", -0.36, -0.06, -0.025, 0.065, 0.04], ["b", "M", -0.06, 0.12, 0.012, 0.05, 0.035], ["c", "M", 0.12, 0.62, 0.025, 0.011], ["c", "M", 0.12, 0.5, 0.0, 0.01], ["b", "W", 0.2, 0.36, 0.0, 0.032, 0.036]],
	"sawed": [["b", "W", -0.13, -0.03, -0.035, 0.065, 0.035], ["b", "M", -0.03, 0.06, 0.012, 0.045, 0.04], ["c", "M", 0.06, 0.32, 0.02, 0.011], ["c", "M", 0.06, 0.32, 0.042, 0.011], ["b", "W", 0.06, 0.18, 0.0, 0.022, 0.04]],
	"tommy": [["b", "W", -0.34, -0.08, -0.005, 0.06, 0.035], ["b", "M", -0.08, 0.2, 0.025, 0.05, 0.035], ["c", "M", 0.2, 0.44, 0.028, 0.011], ["c", "M", 0.2, 0.33, 0.028, 0.018], ["b", "W", 0.22, 0.27, -0.025, 0.07, 0.03], ["b", "W", -0.03, 0.01, -0.03, 0.075, 0.03], ["d", "M", 0.1, -0.035, 0.055, 0.035]],
	"smg": [["b", "W", -0.33, -0.08, -0.005, 0.06, 0.035], ["b", "M", -0.08, 0.18, 0.025, 0.05, 0.035], ["c", "M", 0.18, 0.4, 0.028, 0.011], ["b", "W", 0.18, 0.32, 0.005, 0.03, 0.036], ["b", "W", -0.03, 0.01, -0.03, 0.075, 0.03], ["b", "M", 0.07, 0.1, -0.06, 0.12, 0.022]],
	"grease": [["c", "M", -0.05, 0.2, 0.02, 0.022], ["c", "M", 0.2, 0.3, 0.02, 0.008], ["b", "C", -0.3, -0.05, 0.03, 0.008, 0.02], ["b", "C", -0.3, -0.05, -0.012, 0.008, 0.02], ["b", "C", -0.31, -0.29, 0.01, 0.05, 0.02], ["b", "M", -0.035, -0.005, -0.035, 0.07, 0.026], ["b", "M", 0.1, 0.125, -0.06, 0.12, 0.022]],
	"rifle": [["b", "W", -0.45, 0.32, -0.004, 0.042, 0.035], ["b", "W", -0.45, -0.24, -0.025, 0.075, 0.036], ["b", "M", -0.05, 0.12, 0.028, 0.03, 0.03], ["c", "M", 0.3, 0.68, 0.022, 0.009], ["b", "W", 0.12, 0.42, 0.028, 0.02, 0.03]],
	"m16": [["b", "M", -0.4, -0.1, -0.005, 0.06, 0.03], ["b", "M", -0.1, 0.18, 0.02, 0.06, 0.035], ["b", "M", -0.05, 0.12, 0.07, 0.035, 0.02], ["c", "M", 0.18, 0.5, 0.028, 0.01], ["b", "M", 0.18, 0.36, 0.025, 0.05, 0.04], ["b", "M", 0.02, 0.07, -0.05, 0.1, 0.022], ["b", "M", -0.06, -0.03, -0.035, 0.07, 0.026], ["b", "M", 0.42, 0.44, 0.06, 0.06, 0.012]],
	"carbine": [["b", "W", -0.36, 0.26, -0.004, 0.04, 0.033], ["b", "W", -0.36, -0.2, -0.022, 0.065, 0.034], ["b", "M", -0.04, 0.1, 0.026, 0.028, 0.03], ["c", "M", 0.24, 0.48, 0.02, 0.008], ["b", "M", 0.04, 0.08, -0.04, 0.05, 0.02]],
	"bar": [["b", "W", -0.42, -0.1, -0.012, 0.07, 0.04], ["b", "M", -0.1, 0.26, 0.015, 0.06, 0.04], ["c", "M", 0.26, 0.72, 0.03, 0.013], ["b", "M", 0.05, 0.11, -0.055, 0.08, 0.03], ["b", "C", 0.6, 0.615, -0.06, 0.15, 0.012], ["b", "W", -0.03, 0.01, -0.035, 0.07, 0.03]],
}


static func kind(id: String) -> String:
	return String(KIND.get(id, "pistol"))


static func is_long(id: String) -> bool:
	return LONG.has(kind(id))


static func _col(m: String) -> Color:
	match m:
		"W":
			return Color(0.42, 0.24, 0.11)
		"C":
			return Color(0.62, 0.62, 0.6)
	return Color(0.13, 0.13, 0.14)


# ------------------------------------------------------------------ modèle 3D (le canon pointe vers +z)

static func build(parent: Node3D, id: String) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	var mats := {"M": P.metal(_col("M"), 0.35), "W": P.mat(_col("W"), 0.6), "C": P.metal(_col("C"), 0.25)}
	for p in PARTS.get(kind(id), PARTS["pistol"]):
		var m: Material = mats[String(p[1])]
		match String(p[0]):
			"b":
				var z0: float = p[2]
				var z1: float = p[3]
				P.box(g, Vector3(float(p[6]), float(p[5]), z1 - z0), Vector3(0, float(p[4]), (z0 + z1) * 0.5), m)
			"c":
				var cz0: float = p[2]
				var cz1: float = p[3]
				var n := P.cyl(g, float(p[5]), cz1 - cz0, Vector3(0, float(p[4]), (cz0 + cz1) * 0.5), m)
				n.rotation_degrees.x = 90.0
			"d":
				var n2 := P.cyl(g, float(p[4]), float(p[5]), Vector3(0, float(p[3]), float(p[2])), m)
				n2.rotation_degrees.z = 90.0
	return g


# ------------------------------------------------------------------ icône des menus (vue de profil dessinée)

static func icon(id: String, w := 92.0, h := 34.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parts: Array = PARTS.get(kind(id), PARTS["pistol"])
	c.draw.connect(func(): _draw_icon(c, parts))
	return c


static func _draw_icon(c: Control, parts: Array) -> void:
	var sz := c.size
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.09, 0.07, 0.05, 0.85))
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.55, 0.45, 0.28, 0.6), false, 1.0)
	# bornes de la silhouette
	var zmin := 1e9
	var zmax := -1e9
	var ymin := 1e9
	var ymax := -1e9
	for p in parts:
		var r := _rect2(p)
		zmin = minf(zmin, r.position.x)
		zmax = maxf(zmax, r.end.x)
		ymin = minf(ymin, r.position.y)
		ymax = maxf(ymax, r.end.y)
	var pad := 4.0
	var s := minf((sz.x - 2.0 * pad) / maxf(0.01, zmax - zmin), (sz.y - 2.0 * pad) / maxf(0.01, ymax - ymin))
	var ox := (sz.x - (zmax - zmin) * s) * 0.5
	var oy := (sz.y - (ymax - ymin) * s) * 0.5
	for p in parts:
		var col := _col(String(p[1])).lightened(0.25)
		if String(p[0]) == "d":
			var ctr := Vector2(ox + (float(p[2]) - zmin) * s, oy + (ymax - float(p[3])) * s)
			c.draw_circle(ctr, float(p[4]) * s, col)
			continue
		var r2 := _rect2(p)
		var rr := Rect2(Vector2(ox + (r2.position.x - zmin) * s, oy + (ymax - r2.end.y) * s), r2.size * s)
		c.draw_rect(rr, col)
		c.draw_line(rr.position, Vector2(rr.end.x, rr.position.y), col.lightened(0.3), 1.0)


static func _rect2(p: Array) -> Rect2:
	# rectangle (z, y) de la pièce vue de profil
	match String(p[0]):
		"b":
			return Rect2(float(p[2]), float(p[4]) - float(p[5]) * 0.5, float(p[3]) - float(p[2]), float(p[5]))
		"c":
			return Rect2(float(p[2]), float(p[4]) - float(p[5]), float(p[3]) - float(p[2]), float(p[5]) * 2.0)
	return Rect2(float(p[2]) - float(p[4]), float(p[3]) - float(p[4]), float(p[4]) * 2.0, float(p[4]) * 2.0)
