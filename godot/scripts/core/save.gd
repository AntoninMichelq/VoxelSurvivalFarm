extends Node
## Sauvegarde et instantane reseau. Chaque systeme s'inscrit : Save.register("farm", get, set).
## get() -> Variant serialisable ; set(v) -> void, appele apres la creation des noeuds. personal=true : donnees du joueur local, jamais envoyees.
const DIR := "user://parties/"
var _p := {}
func register(key: String, getter: Callable, setter: Callable, personal := false) -> void:
	_p[key] = [getter, setter, personal]
	if Game.pending.has(key): setter.call(Game.pending[key])
func clear() -> void: _p.clear()
func snapshot(with_personal := true) -> Dictionary:
	var d := {"meta": {"seed": Game.seed_, "time": Game.time, "day": Game.day, "weather": Game.weather, "version": Game.VERSION, "date": Time.get_datetime_string_from_system(false, true), "difficulte": Settings.v.difficulte}}
	if Game.world and Game.player: d.meta["biome"] = Game.world.biome_at(Game.player.global_position.x, Game.player.global_position.z).n
	for k in _p: if with_personal or not _p[k][2]: if _p[k][0].is_valid(): d[k] = _p[k][0].call()
	return d
func write() -> bool:
	if Game.slot == "" or not Game.running: return false
	DirAccess.make_dir_recursive_absolute(DIR)
	var p := DIR + Game.slot
	if Net.online and not Net.is_host(): # invite : seul son personnage est garde
		var mine := {}
		for k in _p: if _p[k][2]: mine[k] = _p[k][0].call()
		return _store(DIR + "invite_%d.dat" % Game.seed_, mine)
	return _store(p + ".dat", snapshot())
func _store(p: String, d: Dictionary) -> bool:
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_var(d); f.close()
	if FileAccess.file_exists(p): DirAccess.copy_absolute(p, p + ".bak")
	return DirAccess.rename_absolute(p + ".tmp", p) == OK
func read(slot: String) -> Dictionary:
	for e in [".dat", ".dat.bak"]:
		var f := FileAccess.open(DIR + slot + e, FileAccess.READ)
		if f:
			var d = f.get_var()
			if d is Dictionary: return d
	return {}
func guest(seed_: int) -> Dictionary: return read("invite_%d" % seed_)
func list() -> Array:
	var r := []
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		if f.ends_with(".dat") and not f.begins_with("invite_"):
			var s := f.trim_suffix(".dat"); var d := read(s)
			if d.has("meta"): r.append({"slot": s, "meta": d.meta, "niveau": d.get("player", {}).get("level", 1)})
	r.sort_custom(func(a, b): return a.meta.date > b.meta.date)
	return r
func remove(slot: String) -> void:
	for e in [".dat", ".dat.bak"]: DirAccess.remove_absolute(DIR + slot + e)
