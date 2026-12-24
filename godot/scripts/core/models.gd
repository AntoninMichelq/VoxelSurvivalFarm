extends Node
## Chargement des modeles voxel. Un modele absent donne un cube magenta, jamais une erreur.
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
## Instance hierarchique (creatures) avec le materiau voxel ; own=true donne un materiau propre (flash de degats).
func instance(id: String, own := false) -> Node3D:
	var s := scene(id); var n: Node3D
	if s: n = s.instantiate()
	else:
		n = Node3D.new(); var mi := MeshInstance3D.new(); mi.mesh = mesh(id); n.add_child(mi)
	var mm: ShaderMaterial = mat.duplicate() if own else mat
	for c in n.find_children("*", "MeshInstance3D", true, false): c.material_override = mm
	n.set_meta("mat", mm)
	return n
