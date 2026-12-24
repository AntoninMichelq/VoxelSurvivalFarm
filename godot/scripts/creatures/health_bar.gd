class_name CreatureBar extends Node3D
## Barre de vie flottante : nom francais et jauge en segments, visible quelques secondes apres un coup.
const CODE := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled, fog_disabled;
uniform float part = 1.0; uniform float retard = 1.0; uniform float alpha_ = 1.0; uniform vec3 teinte : source_color = vec3(.86,.25,.16);
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(INV_VIEW_MATRIX[0].xyz) * length(MODEL_MATRIX[0].xyz), 0.0), vec4(normalize(INV_VIEW_MATRIX[1].xyz) * length(MODEL_MATRIX[1].xyz), 0.0), vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]);
}
void fragment(){
	vec2 u = UV; float b = step(.02, u.x) * step(u.x, .98) * step(.16, u.y) * step(u.y, .84);
	float x = (u.x - .02) / .96; float seg = step(.10, fract(x * 20.0));
	vec3 c = x < part ? teinte * (u.y < .42 ? 1.25 : .9) : (x < retard ? vec3(.95,.85,.55) : vec3(.10,.09,.08));
	ALBEDO = mix(vec3(.04,.035,.03), c, b * mix(.72, 1.0, seg)); ALPHA = alpha_ * .95;
}
"""
static var _sh: Shader
var _mat: ShaderMaterial; var _lab: Label3D; var _q: MeshInstance3D
var _show := 0.0; var _ratio := 1.0; var _late := 1.0
func setup(c: Creature) -> void:
	if _sh == null: _sh = Shader.new(); _sh.code = CODE
	var w := clampf(c.height * .5, .95, 2.8)
	_mat = ShaderMaterial.new(); _mat.shader = _sh; _mat.render_priority = 5
	if c.alpha: _mat.set_shader_parameter("teinte", Color("c2269a"))
	_q = MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(1, .11); _q.mesh = m; _q.material_override = _mat; _q.scale = Vector3(w, w, w); add_child(_q)
	_lab = Label3D.new(); _lab.text = c.title(); _lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _lab.no_depth_test = true
	_lab.font_size = 48; _lab.outline_size = 14; _lab.pixel_size = w * .0032; _lab.render_priority = 6; _lab.outline_render_priority = 5
	_lab.position.y = w * .13; _lab.modulate = Color("ffb3ec") if c.alpha else Color("fff3d8"); add_child(_lab)
	_late = c.hp / c.max_hp; _ratio = _late
func ping(ratio: float) -> void:
	var c := get_parent() as Creature # un compagnon porte son nom, et une jauge verte
	if c and c.mgr and c.mgr.allie(c.id): _lab.text = Game.dressage.titre(c); _lab.modulate = Color("d8f5c0"); _mat.set_shader_parameter("teinte", Color("5fa83e"))
	elif c and _lab.text != c.title(): _lab.text = c.title(); _lab.modulate = Color("ffb3ec") if c.alpha else Color("fff3d8"); _mat.set_shader_parameter("teinte", Color("c2269a") if c.alpha else Color(.86, .25, .16)) # relache
	_show = 6.0; _ratio = clampf(ratio, 0, 1); visible = true
func _process(dt: float) -> void:
	if not visible: return
	_show -= dt; _late = move_toward(_late, _ratio, dt * .5)
	var a := clampf(_show, 0, 1)
	_mat.set_shader_parameter("part", _ratio); _mat.set_shader_parameter("retard", _late); _mat.set_shader_parameter("alpha_", a); _lab.modulate.a = a; _lab.outline_modulate.a = a
	if _show <= 0: visible = false
