class_name CreatureBar extends Node3D
## Barre de vie flottante : nom francais et jauge arrondie au trait noir, visible quelques secondes apres un coup.
const CODE := "uniform float part = 1.0; uniform float retard = 1.0; uniform float alpha_ = 1.0; uniform vec3 teinte : source_color = vec3(.86,.25,.16);\n"
static var _sh: Shader
var _mat: ShaderMaterial; var _lab: Label3D; var _q: MeshInstance3D
var _show := 0.0; var _ratio := 1.0; var _late := 1.0
func setup(c: Creature) -> void:
	if _sh == null: _sh = Formes.shader(Formes.jauge(CODE, "part", "retard", "teinte", "alpha_"))
	var w := clampf(c.height * .5, .95, 2.8)
	_mat = ShaderMaterial.new(); _mat.shader = _sh; _mat.render_priority = 5
	if c.alpha: _mat.set_shader_parameter("teinte", Color("c2269a"))
	_q = MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(1, .118); _q.mesh = m; _q.material_override = _mat; _q.scale = Vector3(w, w, w); add_child(_q)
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
