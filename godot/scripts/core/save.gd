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
## fond : l'ecriture sur le disque se fait a cote du jeu, sans a-coup (enregistrement automatique).
func write(fond := false) -> bool:
	if Game.slot == "" or not Game.running: return false
	_attend()
	DirAccess.make_dir_recursive_absolute(DIR)
	var bon: bool
	if Game.slot == "invite": # chez un ami : seul son personnage est garde, meme si l'hote vient de partir
		var mine := {}
		for k in _p: if _p[k][2]: mine[k] = _p[k][0].call()
		bon = _garde(DIR + "invite_%d.dat" % Game.seed_, mine, fond)
	else: bon = _garde(DIR + Game.slot + ".dat", snapshot(), fond)
	if not bon: _rate()
	return bon
func _rate() -> void: Game.toast.emit("La partie n'a pas pu être enregistrée. Le disque est peut-être plein.", "mal")
var _tache := -1 ## ecriture en cours
func _garde(p: String, d: Dictionary, fond: bool) -> bool:
	var o := var_to_bytes(d)
	if not fond: return _store(p, o)
	_tache = WorkerThreadPool.add_task(func() -> void: if not _store(p, o): _rate.call_deferred()); return true
func _attend() -> void: ## jamais deux ecritures a la fois, ni de lecture d'un fichier a moitie ecrit
	if _tache >= 0: WorkerThreadPool.wait_for_task_completion(_tache); _tache = -1
func _exit_tree() -> void: _attend()
## Fichier : taille, donnees (comme store_var), puis empreinte pour reconnaitre un fichier abime. L'ancien devient la copie de secours.
func _store(p: String, o: PackedByteArray) -> bool:
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_32(o.size()); f.store_buffer(o); f.store_buffer(_empreinte(o)); f.close()
	if _octets(p + ".tmp") != o: DirAccess.remove_absolute(p + ".tmp"); return false # ecriture incomplete : l'ancien fichier reste en place
	if _octets(p): DirAccess.rename_absolute(p, p + ".bak")
	return DirAccess.rename_absolute(p + ".tmp", p) == OK
func _empreinte(o: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new(); h.start(HashingContext.HASH_MD5); h.update(o); return h.finish()
func _octets(p: String) -> PackedByteArray: ## vide si le fichier manque ou est abime
	var o := FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()
	var n := o.decode_u32(0) if o.size() > 8 else 0
	if n == 0 or o.size() < n + 4: return PackedByteArray()
	var c := o.slice(4, n + 4)
	return c if o.size() == n + 4 or o.slice(n + 4) == _empreinte(c) else PackedByteArray() # avant la 0.3, pas d'empreinte
func _lit(p: String) -> Dictionary:
	_attend(); var o := _octets(p); var d: Variant = bytes_to_var(o) if o else null
	return d if d is Dictionary else {}
var secours := false ## la derniere lecture vient de la copie de secours
func read(slot: String) -> Dictionary:
	var d := _lit(DIR + slot + ".dat"); secours = d.is_empty()
	return _lit(DIR + slot + ".dat.bak") if secours else d
func jouable(d: Dictionary) -> bool: return d.get("meta") is Dictionary and d.meta.has_all(["seed", "time", "day", "weather"])
func guest(seed_: int) -> Dictionary: return read("invite_%d" % seed_)
## Parties jouables, la plus recente d'abord. abimees : noms de celles dont ni le fichier ni la copie de secours ne se lisent.
var abimees: Array[String] = []
func list() -> Array:
	var r := []; abimees.clear(); var noms := {}
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		if (f.ends_with(".dat") or f.ends_with(".dat.bak")) and not f.begins_with("invite_"): noms[f.trim_suffix(".bak").trim_suffix(".dat")] = true
	for s: String in noms:
		var d := read(s)
		if jouable(d): r.append({"slot": s, "meta": d.meta, "niveau": d.get("player", {}).get("level", 1)})
		else: abimees.append(s)
	r.sort_custom(func(a, b): return str(a.meta.get("date", "")) > str(b.meta.get("date", "")))
	return r
func remove(slot: String) -> void:
	_attend()
	for e in [".dat", ".dat.bak", ".dat.tmp"]: if FileAccess.file_exists(DIR + slot + e): DirAccess.remove_absolute(DIR + slot + e)
