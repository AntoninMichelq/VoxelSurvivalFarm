extends RefCounted
## Inventaire : 36 cases (0..8 = barre rapide) et 4 emplacements d'equipement.
## Une case vaut null ou {id, n, dur?, data?}. Une reference de case est un int (0..35) ou un nom d'equipement ("casque", ...).
signal changed
const SIZE := 36
const BAR := 9
const EQUIP: Array[String] = ["casque", "plastron", "jambieres", "cape"]
var slots: Array = []
var equip := {"casque": null, "plastron": null, "jambieres": null, "cape": null}
func _init() -> void: slots.resize(SIZE)

static func make(id: String, n := 1) -> Dictionary:
	var it: Dictionary = Data.items.get(id, {})
	var s := {"id": id, "n": n}
	if int(it.get("dur", 0)) > 0: s.dur = int(it.dur)
	if it.has("cap"): s.data = {"eau": 0}
	return s
## Une case venue du reseau ou d'un fichier, remise en forme ; null si elle ne vaut rien.
static func propre(s: Variant) -> Variant:
	if not s is Dictionary or not s.get("id") is String or not Data.items.has(s.id) or not typeof(s.get("n")) in [TYPE_INT, TYPE_FLOAT] or not s.n >= 1: return null
	var c := make(s.id, mini(int(s.n), 9999)); var u: Variant = s.get("dur"); var e: Variant = s.data.get("eau") if s.get("data") is Dictionary else null
	if c.has("dur") and typeof(u) in [TYPE_INT, TYPE_FLOAT] and u > 0: c.dur = minf(u, c.dur)
	if c.has("data") and typeof(e) in [TYPE_INT, TYPE_FLOAT]: c.data.eau = clampi(int(e), 0, int(Data.items[s.id].cap))
	return c
static func stack(id: String) -> int: return maxi(1, int(Data.items.get(id, {}).get("s", 99)))
## Deux cases se cumulent si elles n'ont ni usure ni donnees propres.
static func mergeable(a: Dictionary, b: Dictionary) -> bool:
	return a.id == b.id and stack(a.id) > 1 and not a.has("dur") and not b.has("dur") and a.get("data") == b.get("data")

func at(ref: Variant) -> Variant:
	if ref is String: return equip.get(ref)
	return slots[ref] if ref >= 0 and ref < SIZE else null
func put(ref: Variant, s: Variant) -> void:
	if ref is String: equip[ref] = s
	elif ref >= 0 and ref < SIZE: slots[ref] = s
	changed.emit()
## Vrai si la case accepte cet objet (l'equipement est restreint a son emplacement).
func accepts(ref: Variant, s: Variant) -> bool:
	if s == null or ref is int: return true
	return Data.items.get(s.id, {}).get("slot", "") == ref

## Ajoute n objets neufs ; rend le reste qui n'est pas entre.
func add(id: String, n := 1) -> int:
	if not Data.items.has(id) or n <= 0: return maxi(n, 0) if Data.items.has(id) else 0
	var left := n
	while left > 0:
		var k := mini(left, stack(id))
		var rest := _insert(make(id, k))
		left -= k - rest
		if rest > 0: break
	changed.emit()
	return left
## Range une case complete (usure et donnees gardees) ; rend le nombre restant.
func add_slot(s: Dictionary) -> int:
	var r := _insert(s.duplicate(true)); changed.emit(); return r
func _insert(s: Dictionary) -> int:
	var m := stack(s.id)
	for i in SIZE:
		var o = slots[i]
		if s.n > 0 and o != null and o.n < m and mergeable(o, s):
			var k := mini(m - o.n, s.n); o.n += k; s.n -= k
	while s.n > 0:
		var i := slots.find(null)
		if i < 0: break
		var c := s.duplicate(true); c.n = mini(m, s.n); slots[i] = c; s.n -= c.n
	return s.n
func count(id: String) -> int:
	var c := 0
	for s in slots: if s != null and s.id == id: c += int(s.n)
	return c
func has(id: String, n := 1) -> bool: return count(id) >= n
func has_all(d: Dictionary, times := 1) -> bool:
	for k in d: if count(k) < int(d[k]) * times: return false
	return true
## Place disponible pour cet objet.
func room(id: String) -> int:
	var c := 0; var m := stack(id)
	for s in slots:
		if s == null: c += m
		elif s.id == id and m > 1: c += maxi(0, m - s.n)
	return c
func remove(id: String, n := 1) -> bool:
	if count(id) < n: return false
	for i in range(SIZE - 1, -1, -1):
		var s = slots[i]
		if s == null or s.id != id or n <= 0: continue
		var k := mini(n, s.n); s.n -= k; n -= k
		if s.n <= 0: slots[i] = null
	changed.emit()
	return true
## Retire n objets d'une case et rend la case retiree (n < 0 : tout).
func take(ref: Variant, n := -1) -> Variant:
	var s = at(ref)
	if s == null: return null
	if n < 0 or n >= s.n: put(ref, null); return s
	var c: Dictionary = s.duplicate(true); c.n = n; s.n -= n; changed.emit()
	return c
## Deplace a vers b : cumul, echange ou depot simple.
func move(a: Variant, b: Variant) -> bool:
	if typeof(a) == typeof(b) and a == b: return false
	var x = at(a); var y = at(b)
	if x == null or not accepts(b, x) or not accepts(a, y): return false
	if y != null and mergeable(x, y) and y.n < stack(y.id):
		var k := mini(stack(y.id) - y.n, x.n); y.n += k; x.n -= k
		put(a, x if x.n > 0 else null)
	else:
		if b is String: equip[b] = x
		else: slots[b] = x
		put(a, y)
	return true
## Depose n objets de a dans b (vide ou meme objet) ; sans b, la moitie part dans une case vide.
func split(a: Variant, b: Variant = -1, n := -1) -> bool:
	var x = at(a)
	if x == null or x.n < 2: return false
	if b is int and b < 0: b = slots.find(null)
	if b is int and b < 0: return false
	var y = at(b)
	if n < 0: n = x.n / 2
	n = mini(n, x.n)
	if y != null:
		if not mergeable(x, y): return false
		n = mini(n, stack(y.id) - y.n)
	elif not accepts(b, x): return false
	if n <= 0: return false
	if y == null:
		y = x.duplicate(true); y.n = 0
	y.n += n; x.n -= n
	if b is String: equip[b] = y
	else: slots[b] = y
	put(a, x if x.n > 0 else null)
	return true
## Trie le sac (cases 9..35), la barre rapide ne bouge pas.
func sort() -> void:
	var order := ["tool", "ammo", "armor", "heal", "drink", "food", "seed", "build", "mat"]
	var l: Array = slots.slice(BAR).filter(func(s): return s != null)
	for i in range(BAR, SIZE): slots[i] = null
	var out: Array = []
	for s in l:
		for o in out:
			if s.n > 0 and mergeable(o, s) and o.n < stack(o.id):
				var k := mini(stack(o.id) - o.n, s.n); o.n += k; s.n -= k
		if s.n > 0: out.append(s)
	out.sort_custom(func(a, b):
		var ka := order.find(Data.items[a.id].k); var kb := order.find(Data.items[b.id].k)
		if ka != kb: return ka < kb
		if a.id != b.id: return Data.items[a.id].n.naturalnocasecmp_to(Data.items[b.id].n) < 0
		return a.n > b.n)
	for i in out.size(): slots[BAR + i] = out[i]
	changed.emit()
## Use un outil ; vrai s'il vient de casser.
func wear(ref: Variant, amount := 1.0) -> bool:
	var s = at(ref)
	if s == null or not s.has("dur"): return false
	s.dur -= amount
	if s.dur > 0: changed.emit(); return false
	put(ref, null)
	return true
func armor_sum(key: String) -> float:
	var t := 0.0
	for e in EQUIP: if equip[e] != null: t += float(Data.items[equip[e].id].get(key, 0))
	return t
func worn(id: String) -> bool:
	for e in EQUIP: if equip[e] != null and equip[e].id == id: return true
	return false
## Vide le sac et rend les cases non vides (mort).
func dump() -> Array:
	var l := slots.filter(func(s): return s != null)
	slots.fill(null); changed.emit()
	return l
func to_save() -> Dictionary: return {"slots": slots.duplicate(true), "equip": equip.duplicate(true)}
func from_save(d: Dictionary) -> void:
	var l: Array = d.get("slots", [])
	for i in SIZE:
		var s = l[i] if i < l.size() else null
		slots[i] = propre(s)
	for e in EQUIP:
		var s = d.get("equip", {}).get(e)
		equip[e] = propre(s)
	changed.emit()
