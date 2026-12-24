class_name Jobs extends RefCounted
## File de travaux triee par priorite, executee dans WorkerThreadPool, resultats rendus sur le fil principal avec un budget de temps.
var _q: Array = [] ; var _run := {} ; var _out: Array = [] ; var _mx := Mutex.new() ; var _dirty := false
var width := clampi(OS.get_processor_count() - 2, 1, 6)
## work() dans un fil -> resultat ; done(resultat ou null si annule) ; stale() -> bool verifie avant de lancer
func add(work: Callable, done: Callable, prio: float, stale := Callable()) -> void:
	_q.append([prio, work, done, stale]); _dirty = true
func pump(budget_us := 2500) -> void:
	var t0 := Time.get_ticks_usec()
	_mx.lock(); var o := _out; _out = []; _mx.unlock()
	while o:
		var r: Array = o.pop_front(); WorkerThreadPool.wait_for_task_completion(r[0]); _run.erase(r[0]); r[1].call(r[2])
		if Time.get_ticks_usec() - t0 > budget_us: break
	if o: _mx.lock(); o.append_array(_out); _out = o; _mx.unlock()
	if _dirty and _q.size() > 40: # deplacement plus rapide que le calcul : ce qui ne sert plus libere la file
		var l := _q; _q = []
		for j: Array in l:
			if j[3].is_valid() and j[3].call(): j[2].call(null)
			else: _q.append(j)
	if _dirty and _q.size() > 1: _q.sort_custom(func(a, b): return a[0] > b[0])
	_dirty = false
	while _run.size() < width * 3 and _q:
		var j: Array = _q.pop_back()
		if j[3].is_valid() and j[3].call(): j[2].call(null); continue
		var box := [0]; var id := WorkerThreadPool.add_task(_exec.bind(j[1], j[2], box), false, "monde"); box[0] = id; _run[id] = true
func _exec(work: Callable, done: Callable, box: Array) -> void:
	var r = work.call()
	while box[0] == 0: OS.delay_usec(20)
	_mx.lock(); _out.append([box[0], done, r]); _mx.unlock()
func pending() -> int: return _q.size() + _run.size()
func flush(until := -1e9) -> void: ## attend tout (fermeture)
	_q.clear()
	for id in _run: WorkerThreadPool.wait_for_task_completion(id)
	_run.clear(); _out.clear()
