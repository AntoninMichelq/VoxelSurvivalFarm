extends Node
## Chargement des modeles. Un modele absent donne un cube magenta, jamais une erreur.
var _mesh := {}; var _scene := {}; var mat: ShaderMaterial; var mat_vent: ShaderMaterial
func _ready() -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/voxel.gdshader")
	mat_vent = mat.duplicate(); mat_vent.set_shader_parameter("vent", 0.02)
## Mesh unique d'un modele, ex. mesh("trees/chene_lod0"), mesh("items/hache_fer"), mesh("build/etabli")
func mesh(id: String) -> Mesh:
	if _mesh.has(id): return _mesh[id]
	var m: Mesh = null
	var s := scene(id)
	if s:
		var n := s.instantiate(); var q: Array = [n]
		while q and not m:
			var x: Node = q.pop_front(); if x is MeshInstance3D: m = x.mesh
			q.append_array(x.get_children())
		n.free()
	if m == null:
		var b := BoxMesh.new(); b.size = Vector3.ONE * .5; m = b
	_mesh[id] = m
	return m
func scene(id: String) -> PackedScene:
	if not _scene.has(id):
		var p := "res://models/%s.glb" % id
		_scene[id] = load(p) if ResourceLoader.exists(p) else null
	return _scene[id]
func has(id: String) -> bool: return scene(id) != null
## Instance hierarchique (creatures) avec le materiau commun ; own=true donne un materiau propre (flash de degats).
func instance(id: String, own := false) -> Node3D:
	var s := scene(id); var n: Node3D
	if s: n = s.instantiate()
	else:
		n = Node3D.new(); var mi := MeshInstance3D.new(); mi.mesh = mesh(id); n.add_child(mi)
	var mm: ShaderMaterial = mat.duplicate() if own else mat
	for c in n.find_children("*", "MeshInstance3D", true, false): c.material_override = mm
	n.set_meta("mat", mm)
	return n
var _traits: Array[ShaderMaterial] = []
func brume(fin: float, courbe: float) -> void: ## le trait noir se perd dans le brouillard du monde
	for m in _traits: m.set_shader_parameter("brume", fin); m.set_shader_parameter("courbe", courbe)
## Trait noir de dessin anime, a poser dans une camera. monde : la camera regarde le vrai monde et son brouillard.
func contour(epais := 1.5, monde := false) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); var s := ShaderMaterial.new(); s.shader = load("res://shaders/contour.gdshader"); s.set_shader_parameter("epais", epais); s.render_priority = -100
	if monde: _traits.append(s); q.tree_exited.connect(func(): _traits.erase(s))
	q.name = "Contour"; q.mesh = m; q.material_override = s; q.extra_cull_margin = 16384.0; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.position.z = -1.0; return q
