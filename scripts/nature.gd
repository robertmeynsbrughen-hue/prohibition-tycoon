extends RefCounted
## Matériaux « nature » partagés : eau animée, herbe nuancée, gravier, feuillage low-poly qui ondule au vent
## et change de couleur avec les saisons. Utilisés par le parc, le port, les jardins et le bois de la villa.

static var _cache := {}

const WATER := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.07, 0.2, 0.28);
uniform vec3 shallow : source_color = vec3(0.22, 0.45, 0.52);
uniform float scale = 0.6;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) {
	return sin(p.x * 1.3 + TIME * 1.1) * 0.5 + sin(p.y * 1.7 - TIME * 0.9) * 0.5
		+ sin((p.x + p.y) * 2.3 + TIME * 1.7) * 0.25 + sin((p.x - p.y) * 3.1 - TIME * 1.3) * 0.2;
}
void fragment() {
	vec2 p = wpos.xz * scale;
	float e = 0.05;
	float hx = h(p + vec2(e, 0.0)) - h(p - vec2(e, 0.0));
	float hz = h(p + vec2(0.0, e)) - h(p - vec2(0.0, e));
	vec3 nw = normalize(vec3(-hx * 0.35, 1.0, -hz * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float n = h(p * 0.33) * 0.25 + 0.5;
	ALBEDO = mix(deep, shallow, clamp(n * 0.6 + fres * 0.6, 0.0, 1.0));
	ROUGHNESS = 0.06;
	SPECULAR = 0.75;
}
"""

const GRASS := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.24, 0.42, 0.18);
uniform float flowers = 1.0;
uniform float snow = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = wpos.xz;
	float n = noise(p * 0.35) * 0.6 + noise(p * 1.4) * 0.3 + noise(p * 7.0) * 0.1;
	vec3 c = base * (0.8 + 0.45 * n);
	c = mix(c, c * vec3(1.12, 1.1, 0.75), smoothstep(0.55, 0.85, noise(p * 0.11)));
	vec2 cell = floor(p * 3.0);
	if (flowers > 0.5 && hash(cell) > 0.985) {
		vec2 f = fract(p * 3.0) - 0.5;
		if (length(f) < 0.13) { c = hash(cell + 3.1) > 0.5 ? vec3(0.96, 0.96, 0.92) : vec3(0.97, 0.84, 0.3); }
	}
	ALBEDO = mix(c, vec3(0.93, 0.95, 0.98), snow);
	ROUGHNESS = 0.95;
}
"""

const GRAVEL := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.66, 0.6, 0.5);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = wpos.xz;
	float a = hash(floor(p * 14.0));
	float b = hash(floor(p * 5.0) + 7.0);
	vec3 c = base * (0.88 + 0.22 * b);
	if (a > 0.82) { c *= 0.72; } else if (a < 0.12) { c *= 1.15; }
	ALBEDO = c;
	ROUGHNESS = 0.97;
}
"""

const FOLIAGE := """
shader_type spatial;
instance uniform vec4 tint : source_color = vec4(0.2, 0.4, 0.15, 1.0);
uniform vec3 autumn : source_color = vec3(0.78, 0.42, 0.12);
uniform float season_mix = 0.0;
uniform float wind = 1.0;
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = (sin(TIME * 1.3 + w.x * 0.4 + w.z * 0.3) * 0.05 + sin(TIME * 2.3 + w.z * 0.8) * 0.025) * wind;
	float k = clamp(VERTEX.y + 1.0, 0.0, 2.0);
	VERTEX.x += sway * k;
	VERTEX.z += sway * 0.6 * k;
	wpos = w;
}
void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(fn, VIEW) < 0.0 ? -fn : fn;      // facettes : normale plate, toujours tournée vers la caméra
	float v = fract(sin(dot(floor(wpos * 1.6), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	vec3 c = tint.rgb * (0.82 + 0.34 * v);
	c = mix(c, autumn * (0.75 + 0.45 * v), season_mix);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
"""


static func _shader_mat(key: String, code: String) -> ShaderMaterial:
	if _cache.has(key) and is_instance_valid(_cache[key]):
		return _cache[key]
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	_cache[key] = m
	return m


static func water(deep := Color(0.07, 0.2, 0.28), shallow := Color(0.22, 0.45, 0.52), key := "water") -> ShaderMaterial:
	var m := _shader_mat(key, WATER)
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("shallow", shallow)
	return m


static func grass(base: Color, flowers := true, key := "") -> ShaderMaterial:
	var k := key if key != "" else "grass_%s_%s" % [base.to_html(false), flowers]
	var m := _shader_mat(k, GRASS)
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("flowers", 1.0 if flowers else 0.0)
	return m


static func gravel(base: Color) -> ShaderMaterial:
	var m := _shader_mat("gravel_" + base.to_html(false), GRAVEL)
	m.set_shader_parameter("base", base)
	return m


static func foliage(evergreen := false) -> ShaderMaterial:
	return _shader_mat("conifer" if evergreen else "foliage", FOLIAGE)


## une boule de feuillage low-poly (facettes), à la couleur donnée
static func leaf(parent: Node, r: float, pos: Vector3, col: Color, evergreen := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 5
	mi.mesh = sm
	mi.position = pos
	mi.material_override = foliage(evergreen)
	mi.set_instance_shader_parameter("tint", col)
	parent.add_child(mi)
	return mi


## un étage de sapin (cône à facettes)
static func cone(parent: Node, r: float, h: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = 0.05
	cm.height = h
	cm.radial_segments = 7
	mi.mesh = cm
	mi.position = pos
	mi.material_override = foliage(true)
	mi.set_instance_shader_parameter("tint", col)
	parent.add_child(mi)
	return mi


## couleurs des saisons : appelé une fois par jour par main.gd
static func set_season(season: String) -> void:
	var m := foliage(false)
	var mix := 0.0
	match season:
		"automne":
			mix = 0.75
		"hiver":
			mix = 0.45
	m.set_shader_parameter("season_mix", mix)
	m.set_shader_parameter("autumn", Color(0.5, 0.42, 0.3) if season == "hiver" else Color(0.8, 0.42, 0.12))
