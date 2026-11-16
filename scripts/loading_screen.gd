extends Control

# chargés à l'exécution (et non par preload) : le script compile même si Godot n'a pas encore importé
# l'image ou les polices, et on retombe sur le fichier brut ou la police par défaut au besoin
const BACKDROP_PATH := "res://assets/ui/loading-state-street.webp"
var BACKDROP: Texture2D = _texture(BACKDROP_PATH)
var TITLE_FONT: Font = _font("res://assets/fonts/Limelight-Regular.ttf")
var DETAIL_FONT: Font = _font("res://assets/fonts/PoiretOne-Regular.ttf")
const GOLD := Color("e2bf80")
const CREAM := Color("f3e6ce")
const BRASS := Color("8d6842")
const OCTANE_BLUE := "#008ff0"
const OCTANE_MARK_SIZE := Vector2(50, 44)
const OCTANE_MARK_SVG := """
<svg xmlns="http://www.w3.org/2000/svg" width="50" height="44" viewBox="-4 -4 274 242">
  <path fill="%s" d="M75 203 104 101 141 67H243L266 98 258 126H212L217 107H145L121 195H193L199 175H244L237 201 198 234H98Z"/>
  <path fill="#f1f3f6" d="M0 149 33 37 76 0H174L199 31 189 68H147L155 37H87L67 54 42 140H138L127 180H22Z"/>
  <path fill="#f7c632" d="M156 122H183L175 149H148Z"/>
</svg>
"""
const BACKDROP_SHADER := """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D artwork : source_color, filter_linear;
uniform float viewport_aspect = 1.777778;
uniform float artwork_aspect = 1.902874;

void fragment() {
	const vec3 ink = vec3(0.032, 0.049, 0.074);
	float ratio = viewport_aspect / artwork_aspect;
	vec2 span = vec2(max(1.0, ratio), max(1.0, 1.0 / ratio));
	vec2 sample_uv = (UV - vec2(0.5)) * span + vec2(0.5);
	vec3 picture = texture(artwork, clamp(sample_uv, vec2(0.0), vec2(1.0))).rgb;
	vec2 edge = min(sample_uv, vec2(1.0) - sample_uv);
	float frame = smoothstep(0.0, 0.045, edge.x) * smoothstep(0.0, 0.045, edge.y);
	float title_band = smoothstep(0.20, 0.31, UV.y) * (1.0 - smoothstep(0.54, 0.67, UV.y));
	float reveal = smoothstep(0.08, mix(0.37, 0.52, title_band), UV.x);
	vec3 grade = pow(picture, vec3(0.86)) * vec3(1.06, 1.01, 1.08) + vec3(0.008, 0.014, 0.022);
	COLOR = vec4(mix(ink, grade, frame * reveal), COLOR.a);
}
"""

var show_progress := true
var _progress := 0.0
var _message := "Chargement…"
var _background_material := ShaderMaterial.new()
var _octane_mark: ImageTexture
var _studio_credit_font := FontVariation.new()


static func _texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	var img := Image.load_from_file(path)
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


static func _font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Font:
			return res
	var ff := FontFile.new()
	if ff.load_dynamic_font(path) == OK:
		return ff
	return ThemeDB.fallback_font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP if show_progress else Control.MOUSE_FILTER_IGNORE
	_studio_credit_font.base_font = DETAIL_FONT
	_studio_credit_font.variation_embolden = 0.3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mark := Image.new()
	if mark.load_svg_from_string(OCTANE_MARK_SVG % OCTANE_BLUE, 4.0) == OK:
		mark.fix_alpha_edges()
		mark.generate_mipmaps()
		_octane_mark = ImageTexture.create_from_image(mark)
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.show_behind_parent = true
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = BACKDROP_SHADER
	_background_material.shader = shader
	if BACKDROP != null:
		_background_material.set_shader_parameter("artwork", BACKDROP)
		_background_material.set_shader_parameter("artwork_aspect", float(BACKDROP.get_width()) / maxf(1.0, float(BACKDROP.get_height())))
		background.material = _background_material
	else:
		background.color = Color(0.05, 0.04, 0.035)
	add_child(background)
	resized.connect(_update_layout)
	_update_layout()


func set_progress(value: float, message: String) -> void:
	_progress = clampf(value, 0.0, 1.0)
	_message = message
	queue_redraw()


func _update_layout() -> void:
	_background_material.set_shader_parameter("viewport_aspect", size.x / maxf(size.y, 1.0))
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var unit := minf(size.x / 1600.0, size.y / 900.0)
	var canvas := size / unit
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	_draw_frame(canvas)
	var left := canvas.x * 0.088
	var top := canvas.y * (0.318 if show_progress else 0.235)
	_draw_tracked(Vector2(left, top), "CHICAGO  /  1950", 22, 3.5, GOLD)
	var title := "STATE STREET"
	var title_size := 73
	draw_string(TITLE_FONT, Vector2(left - 3, top + 84), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, CREAM)
	var title_width := TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var baseline := top + 131
	_draw_tracked(Vector2(left + 1, baseline), "CRIME TYCOON", 28, 6.0, GOLD)
	var rule := Vector2(left + 337, baseline - 10)
	draw_line(rule, Vector2(left + title_width - 4, rule.y), BRASS, 1.0, true)
	_diamond(Vector2(left + title_width, rule.y), 4.5, GOLD)
	draw_string(DETAIL_FONT, Vector2(left + 1, top + 181), "Du bar clandestin à l’empire familial.",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 29, CREAM)
	var credit := Vector2(left + 1, top + 204)
	if _octane_mark != null:
		draw_texture_rect(_octane_mark, Rect2(credit, OCTANE_MARK_SIZE), false)
	var credit_text := credit + Vector2(62, 28)
	var prefix := "By "
	draw_string(DETAIL_FONT, credit_text, prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, CREAM)
	credit_text.x += DETAIL_FONT.get_string_size(prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	draw_string(_studio_credit_font, credit_text, "Octane Code Games", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(OCTANE_BLUE))
	if show_progress:
		_draw_progress(Vector2(left + 1, canvas.y - 110), minf(432.0, canvas.x - left * 2.0))


func _draw_frame(canvas: Vector2) -> void:
	var edge := Color(GOLD, 0.58)
	draw_rect(Rect2(Vector2(31, 31), canvas - Vector2(62, 62)), edge, false, 1.0, true)
	draw_rect(Rect2(Vector2(37, 37), canvas - Vector2(74, 74)), Color(GOLD, 0.22), false, 1.0, true)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var origin := Vector2(31 if sx > 0 else canvas.x - 31, 31 if sy > 0 else canvas.y - 31)
			var corner := PackedVector2Array([origin + Vector2(0, 62 * sy), origin + Vector2(0, 10 * sy),
				origin + Vector2(10 * sx, 10 * sy), origin + Vector2(10 * sx, 0), origin + Vector2(62 * sx, 0)])
			draw_polyline(corner, GOLD, 2.0, true)
			_diamond(origin + Vector2(15 * sx, 15 * sy), 3.5, GOLD)


func _draw_progress(origin: Vector2, width: float) -> void:
	var count := "%d %%" % roundi(_progress * 100.0)
	draw_string(ThemeDB.fallback_font, origin, _message, HORIZONTAL_ALIGNMENT_LEFT, width - 73.0, 21, CREAM)
	draw_string(ThemeDB.fallback_font, origin, count, HORIZONTAL_ALIGNMENT_RIGHT, width, 20, GOLD)
	var track := origin + Vector2(0, 23)
	draw_line(track, track + Vector2(width, 0), BRASS, 1.0, true)
	if _progress > 0.0:
		var tip := track + Vector2(width * _progress, 0)
		draw_line(track, tip, GOLD, 3.0, true)
		_diamond(tip, 6.0, CREAM)


func _draw_tracked(at: Vector2, value: String, font_size: int, tracking: float, color: Color) -> void:
	for index in range(value.length()):
		var letter := value[index]
		draw_string(DETAIL_FONT, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		at.x += DETAIL_FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + tracking


func _diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([center - Vector2(0, radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center - Vector2(radius, 0)]), color)
