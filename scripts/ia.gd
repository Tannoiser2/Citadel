class_name IA
## I giocatori artificiali di Citadels e il pulsante Consiglio.
##
## Usano solo quello che saprebbe un giocatore al tavolo: la propria mano, le città, l'oro e le carte in mano
## degli altri (il numero), i personaggi scartati scoperti e quelli visti passare durante la scelta.
## Idee prese da guide e discussioni di giocatori esperti:
## - l'Assassino colpisce i personaggi che creano valore (Mercante, Architetto) del giocatore in testa;
##   uccidere il Re rende poco, perché la corona la prende lo stesso a fine round;
## - il Ladro punta al personaggio di chi ha molto oro (spesso Mercante, Re, Architetto);
## - chi accumula oro non deve trovare l'Architetto: lo si prende o lo si scarta;
## - il Condottiero distrugge quartieri economici del giocatore in testa, soprattutto vicino alla fine;
## - se si è vicini a completare la città, conviene il Vescovo (protezione) o un personaggio che costruisce;
## - si pescano carte quando la mano è povera, si prende oro quando c'è già qualcosa da costruire.
## Livelli: 1 facile (sbaglia spesso), 2 normale, 3 esperto (pesa meglio rischi e bersagli).

static func liv(m: Motore, i: int) -> int:
	return int(m.S.g[i].get("liv", 2))

static func _caso(m: Motore, i: int, p: float) -> bool:
	## il livello facile a volte fa una scelta qualsiasi
	return liv(m, i) == 1 and randf() < p

## Decide la risposta alla decisione in corso del giocatore i
static func scegli(m: Motore, i: int) -> Array:
	var d: Dictionary = m.S.pend
	var o: Array = d.o
	var validi := []
	for k in o.size():
		if not o[k].get("no", false):
			validi.append(k)
	if validi.is_empty():
		return []
	var f := "_s_" + str(d.scopo)
	var r: Array = []
	if _ha(f):
		r = (load("res://scripts/ia.gd") as Script).call(f, m, i, d)
	if r.size() < d.min or r.size() > d.max or r.any(func(x): return not validi.has(x)):
		r = validi.slice(0, d.min)
	return r

static var _metodi := {}
static func _ha(f: String) -> bool:
	if _metodi.is_empty():
		for x in (load("res://scripts/ia.gd") as Script).get_script_method_list():
			_metodi[x.name] = true
	return _metodi.has(f)

# ---------------------------------------------------------------- valutazioni di base

## Punti visibili adesso (quartieri e bonus quasi certi): serve per capire chi è in testa
static func punti_visti(m: Motore, j: int) -> float:
	var g: Dictionary = m.S.g[j]
	var t := 0.0
	var tipi := {}
	for c in g.citta:
		t += m.valore(c)
		tipi[Motore.Q[c.q].tipo] = true
	if tipi.size() == 5:
		t += 3
	# la vicinanza alla fine pesa molto
	t += m.dimensione(j) * 1.5 + g.oro * .35 + g.mano.size() * .5
	return t

static func capo(m: Motore, i: int) -> int:
	## l'avversario più pericoloso
	var b := -1
	var bv := -1e9
	for j in m.S.g.size():
		if j == i:
			continue
		var v := punti_visti(m, j)
		if v > bv:
			bv = v
			b = j
	return b

static func minaccia(m: Motore, i: int, j: int) -> float:
	## quanto conviene danneggiare j (più è avanti, più conviene)
	if j == i:
		return -2.0
	var media := 0.0
	for k in m.S.g.size():
		media += punti_visti(m, k)
	media /= m.S.g.size()
	return clampf(1.0 + (punti_visti(m, j) - media) / 6.0, .3, 3.0)

## Valore di una carta della mano per chi la tiene
static func valore_carta(m: Motore, i: int, q: int) -> float:
	var g: Dictionary = m.S.g[i]
	var c: Dictionary = Motore.Q[q]
	if c.id == "cripta":
		return 6.0
	if m.ha(i, c.id) and not m.ha(i, "cava"):
		return .3
	var v: float = c.costo
	var tipi := {}
	for x in g.citta:
		tipi[Motore.Q[x.q].tipo] = true
	if not tipi.has(c.tipo):
		v += 1.6 if tipi.size() < 4 else 3.0
	if c.tipo == 4:
		v += _bonus_speciale(m, i, c.id)
	# carte troppo care rispetto all'oro valgono meno
	var manca: int = maxi(0, c.costo - g.oro)
	v -= manca * .35
	if c.id == "monumento" and m.dimensione(i) >= 5:
		return .2
	return v

static func _bonus_speciale(m: Motore, i: int, id: String) -> float:
	var resto = 8 - m.S.round
	match id:
		"porta_drago": return 2.0
		"biblioteca", "osservatorio", "miniera", "fucina", "laboratorio", "scuola_magia": return clampf(resto * .5, 0, 3)
		"tesoro": return m.S.g[i].oro * .4
		"sala_mappe": return m.S.g[i].mano.size() * .7
		"pozzo", "basilica": return 1.5
		"statua": return 2.0 if m.S.corona == i else 1.0
		"monumento": return 3.0
		"torrione", "muraglia": return 1.0
		"campidoglio": return 1.5
	return .5

static func migliore_costruzione(m: Motore, i: int) -> Dictionary:
	## la carta migliore che si può costruire adesso, con il suo indice fra le opzioni
	var d: Dictionary = m.S.pend
	var best := {}
	var bv := -1e9
	for k in d.o.size():
		var x: Dictionary = d.o[k]
		if x.get("a", "") != "costr":
			continue
		var v = valore_carta(m, i, x.q) + Motore.Q[x.q].costo * .4
		# vicini alla fine conta solo il punteggio
		if m.S.completi.size() > 0 or m.dimensione(i) >= m.S.obiettivo - 2:
			v += Motore.Q[x.q].costo * .6 + 3
		if v > bv:
			bv = v
			best = {"k": k, "q": x.q, "v": v}
	return best

# ---------------------------------------------------------------- scelta dei personaggi

## Chi potrebbe avere il personaggio p, secondo quello che i ha visto: {giocatore: probabilità}
static func chi_forse(m: Motore, i: int, p: int) -> Dictionary:
	var g: Dictionary = m.S.g[i]
	var out := {}
	if m.S.riv.has(str(p)):
		out[int(m.S.riv[str(p)])] = 1.0
		return out
	if g.pers.has(p) or m.S.su.has(p):
		return out
	var visti: Array = g.get("visti", [])
	var dopo: Array = g.get("dopo", [])
	var prima := []
	var n: int = m.S.g.size()
	for k in n:
		if k != i and not dopo.has(k):
			prima.append(k)
	if visti.has(p):
		# l'ho visto passare: ce l'ha qualcuno dopo di me, oppure è scartato coperto
		var cand := dopo.filter(func(x): return x != i)
		var tot := cand.size() + 1.0
		for k in cand:
			out[k] = 1.0 / tot
	else:
		var cand := prima if not prima.is_empty() else range(n).filter(func(x): return x != i)
		var tot := cand.size() + .6
		for k in cand:
			out[k] = 1.0 / tot
	return out

static func valore_personaggio(m: Motore, i: int, p: int) -> float:
	var g: Dictionary = m.S.g[i]
	var id := Motore.pid(p)
	var v := 1.0
	var r := m.rendita(i, p)
	var inc := 0.0
	if r.has("oro"):
		inc = r.oro
	elif r.has("carte"):
		inc = r.carte * .8
	elif r.has("scelta"):
		inc = r.scelta
	v += inc
	var piu_ricco := 0
	var piu_carte := 0
	for j in m.S.g.size():
		if j != i:
			piu_ricco = maxi(piu_ricco, m.S.g[j].oro)
			piu_carte = maxi(piu_carte, m.S.g[j].mano.size())
	var vicino_fine: bool = m.dimensione(i) >= m.S.obiettivo - 2
	var costruibili = g.mano.filter(func(q): return Motore.Q[q].costo <= g.oro + 2 and not m.ha(i, Motore.Q[q].id)).size()
	match id:
		"assassino": v += 2.2
		"strega": v += 2.0
		"magistrato": v += 1.6
		"ladro": v += piu_ricco * .45
		"ricattatore": v += piu_ricco * .3
		"spia": v += 1.4
		"mago": v += 2.5 if g.mano.size() <= 1 and piu_carte >= 3 else (1.2 if g.mano.size() > 0 else 0.6)
		"stregone": v += 1.8
		"veggente": v += 1.6
		"re", "patrizio": v += 1.6 + (0.8 if m.S.g.size() >= 5 else 0)
		"imperatore": v += 1.0
		"vescovo": v += 1.0 + (3.0 if vicino_fine else 0.0) + m.S.g[i].citta.size() * .2
		"abate": v += .8
		"cardinale": v += .8
		"mercante": v += .5
		"alchimista": v += costruibili * 1.2
		"commerciante": v += g.mano.filter(func(q): return Motore.Q[q].tipo == 2).size() * 1.2
		"architetto": v += (2.0 + mini(costruibili, 2) * 1.5) if g.oro >= 3 else 1.5
		"navigatore": v += 3.0 if costruibili == 0 else .5
		"studioso": v += 1.5 + mini(costruibili, 1)
		"condottiero": v += 1.6 + (1.5 if m.S.completi.is_empty() and _qualcuno_vicino(m, i) else 0.0)
		"diplomatico": v += 1.2
		"maresciallo": v += 1.4
		"regina": v += 1.5
		"artista": v += 1.0 if g.oro >= 3 else .2
		"esattore": v += m.S.tassa + 1.0
	if vicino_fine and id in ["architetto", "studioso", "veggente", "commerciante"]:
		v += 2.0
	# chi è in testa viene preso di mira: i personaggi "ricchi" sono più rischiosi
	var rischio := minaccia(m, -1, i) if liv(m, i) >= 3 else 1.0
	if id in ["mercante", "architetto", "re", "patrizio"] and rischio > 1.3:
		v -= 1.0
	return v

static func _qualcuno_vicino(m: Motore, i: int) -> bool:
	for j in m.S.g.size():
		if j != i and m.dimensione(j) >= m.S.obiettivo - 2:
			return true
	return false

static func _s_scelta(m: Motore, i: int, d: Dictionary) -> Array:
	if _caso(m, i, .45):
		return [randi() % d.o.size()]
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		var v := valore_personaggio(m, i, d.o[k].p) + randf() * (1.4 if liv(m, i) == 2 else .5)
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_scarto(m: Motore, i: int, d: Dictionary) -> Array:
	## si scarta il personaggio che farebbe più comodo agli altri
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		var id := Motore.pid(d.o[k].p)
		var v = {"assassino": 3.0, "architetto": 2.6, "ladro": 2.0, "condottiero": 2.2, "mercante": 1.8, "strega": 2.5}.get(id, 1.0) + randf() * .6
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_teatro(m: Motore, i: int, d: Dictionary) -> Array:
	## si scambia di rado: solo se il proprio personaggio è debole
	var mio: float = valore_personaggio(m, i, m.S.g[i].pers[0]) if not m.S.g[i].pers.is_empty() else 0.0
	if mio < 2.5 and d.o.size() > 1:
		var c := capo(m, i)
		for k in d.o.size():
			if d.o[k].get("g", -1) == c:
				return [k]
	return [0]

static func _s_teatro2(m: Motore, i: int, d: Dictionary) -> Array:
	var best := 0
	var bv := 1e9
	for k in d.o.size():
		var v := valore_personaggio(m, i, d.o[k].p)
		if v < bv:
			bv = v
			best = k
	return [best]

# ---------------------------------------------------------------- turno

static func _trova(d: Dictionary, a: String) -> int:
	for k in d.o.size():
		if d.o[k].get("a", "") == a:
			return k
	return -1

static func _s_azione(m: Motore, i: int, d: Dictionary) -> Array:
	var tc: Dictionary = m.S.tc
	var g: Dictionary = m.S.g[i]
	var id := Motore.pid(tc.p)
	var ab := _trova(d, "ab")
	# abilità da usare subito
	if ab >= 0 and id in ["assassino", "magistrato", "ladro", "ricattatore", "spia", "stregone", "veggente", "navigatore", "studioso", "imperatore"]:
		if id != "imperatore" or tc.ris:
			return [ab]
	if ab >= 0 and id == "mago" and _mago_conviene(m, i) >= 0:
		return [ab]
	if not tc.ris:
		# rendita prima delle risorse solo se dà carte (aiutano a decidere)
		var ren := _trova(d, "rendita")
		var rr := m.rendita(i, tc.p)
		if ren >= 0 and rr.has("carte"):
			return [ren]
		if _caso(m, i, .3):
			return [_trova(d, "oro") if randf() < .5 else _trova(d, "carte")]
		return [_trova(d, "oro") if _vuole_oro(m, i) else _trova(d, "carte")]
	# laboratorio, fucina, museo
	var lab := _trova(d, "lab")
	if lab >= 0 and _carta_inutile(m, i) >= 0 and g.oro < 6:
		return [lab]
	var fuc := _trova(d, "fuc")
	if fuc >= 0 and g.mano.size() <= 1 and g.oro >= 5 and m.S.completi.is_empty():
		return [fuc]
	# costruzione (la rendita del tipo costruito si prende dopo)
	var b := migliore_costruzione(m, i)
	if not b.is_empty():
		var tieni_per_ab = id == "condottiero" and _bersaglio_condottiero(m, i).get("utile", 0.0) > 4.0 and g.oro - Motore.Q[b.q].costo < 1
		if not tieni_per_ab:
			return [b.k]
	var ren := _trova(d, "rendita")
	if ren >= 0:
		return [ren]
	if ab >= 0:
		match id:
			"condottiero":
				if _bersaglio_condottiero(m, i).get("utile", 0.0) > 1.0:
					return [ab]
			"maresciallo":
				return [ab]
			"diplomatico":
				return [ab]
			"artista":
				if g.oro >= 1:
					return [ab]
	var mus := _trova(d, "mus")
	if mus >= 0 and _carta_inutile(m, i) >= 0:
		return [mus]
	var arm := _trova(d, "arm")
	if arm >= 0 and _bersaglio_armeria(m, i) >= 0:
		return [arm]
	var fine := _trova(d, "fine")
	return [fine if fine >= 0 else 0]

static func _vuole_oro(m: Motore, i: int) -> bool:
	var g: Dictionary = m.S.g[i]
	var tc: Dictionary = m.S.tc
	if g.mano.is_empty():
		return false
	var utili = g.mano.filter(func(q): return valore_carta(m, i, q) > 1.0)
	if utili.is_empty():
		return false
	if tc.lim == 0:
		return g.mano.size() >= 3
	var piu_cara := 0
	for q in utili:
		piu_cara = maxi(piu_cara, Motore.Q[q].costo)
	# se con l'oro di adesso si costruisce già, e la mano è povera, meglio le carte
	if g.oro >= piu_cara and g.mano.size() <= 1:
		return false
	return true

static func _carta_inutile(m: Motore, i: int) -> int:
	var g: Dictionary = m.S.g[i]
	var peggio := -1
	var pv := 1.2
	for h in g.mano.size():
		var v := valore_carta(m, i, g.mano[h])
		if v < pv:
			pv = v
			peggio = h
	return peggio

static func _mago_conviene(m: Motore, i: int) -> int:
	var g: Dictionary = m.S.g[i]
	var best := -1
	var bv = g.mano.size() + 1.5
	for j in m.S.g.size():
		if j != i and m.S.g[j].mano.size() > bv:
			bv = m.S.g[j].mano.size()
			best = j
	if best >= 0:
		return best
	return 99 if _carta_inutile(m, i) >= 0 else -1

static func _bersaglio_condottiero(m: Motore, i: int) -> Dictionary:
	var best := {}
	var bv := 0.0
	for b in m._bersagli_8(i, "condottiero"):
		if b.g == i:
			continue
		var danno: float = Motore.Q[b.q].costo * minaccia(m, i, b.g)
		if m.dimensione(b.g) >= m.S.obiettivo - 1:
			danno += 4.0
		var utile: float = danno - b.v * .9
		if utile > bv:
			bv = utile
			best = {"g": b.g, "k": b.k, "utile": utile}
	return best

static func _bersaglio_armeria(m: Motore, i: int) -> int:
	var d: Dictionary = m.S.pend
	var c := capo(m, i)
	for b in m._bersagli_armeria(i):
		if b.g == c and Motore.Q[b.q].costo >= 4 and minaccia(m, i, c) > 1.2:
			return b.k
	return -1

static func _s_risorse(m: Motore, i: int, d: Dictionary) -> Array:
	return [0 if _vuole_oro(m, i) else 1]

static func _s_tieni(m: Motore, i: int, d: Dictionary) -> Array:
	return [_migliore_carta(m, i, d)]

static func _migliore_carta(m: Motore, i: int, d: Dictionary) -> int:
	if _caso(m, i, .3):
		return randi() % d.o.size()
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		var v := valore_carta(m, i, d.o[k].q)
		if v > bv:
			bv = v
			best = k
	return best

static func _s_studioso(m: Motore, i: int, d: Dictionary) -> Array:
	return [_migliore_carta(m, i, d)]

static func _peggiori(m: Motore, i: int, d: Dictionary, n: int) -> Array:
	var l := range(d.o.size())
	l.sort_custom(func(a, b): return valore_carta(m, i, d.o[a].q) < valore_carta(m, i, d.o[b].q))
	return l.slice(0, n)

static func _s_laboratorio(m: Motore, i: int, d: Dictionary) -> Array:
	return _peggiori(m, i, d, 1)
static func _s_museo(m: Motore, i: int, d: Dictionary) -> Array:
	return _peggiori(m, i, d, 1)
static func _s_veggente_dai(m: Motore, i: int, d: Dictionary) -> Array:
	return _peggiori(m, i, d, 1)
static func _s_covo(m: Motore, i: int, d: Dictionary) -> Array:
	return _peggiori(m, i, d, d.min)
static func _s_cardinale(m: Motore, i: int, d: Dictionary) -> Array:
	return _peggiori(m, i, d, d.min)
static func _s_mago_cambia(m: Motore, i: int, d: Dictionary) -> Array:
	var l := []
	for k in d.o.size():
		if valore_carta(m, i, d.o[k].q) < 2.0:
			l.append(k)
	return l if not l.is_empty() else _peggiori(m, i, d, 1)

static func _s_pagamento(m: Motore, i: int, d: Dictionary) -> Array:
	## si preferisce non perdere l'Impalcatura, se si può pagare
	for k in d.o.size():
		if d.o[k].m == "oro":
			return [k]
	for k in d.o.size():
		if d.o[k].m in ["covo", "cardinale"]:
			return [k]
	return [0]

static func _s_necropoli(m: Motore, i: int, d: Dictionary) -> Array:
	var best := 0
	var bv := 1e9
	for k in d.o.size():
		var v: float = Motore.Q[d.o[k].q].costo
		if v < bv:
			bv = v
			best = k
	return [best]

static func _s_abate(m: Motore, i: int, d: Dictionary) -> Array:
	var g: Dictionary = m.S.g[i]
	return [0 if g.mano.size() >= 2 else d.o.size() - 1]

static func _s_navigatore(m: Motore, i: int, d: Dictionary) -> Array:
	return [0 if m.S.g[i].mano.size() >= 3 else 1]

# ---------------------------------------------------------------- bersagli dei personaggi

static func _miglior_bersaglio(m: Motore, i: int, d: Dictionary, valore: Callable) -> int:
	var best := -1
	var bv := -1e9
	for k in d.o.size():
		if d.o[k].get("no", false):
			continue
		var p: int = d.o[k].p
		var tot := 0.0
		var pr := chi_forse(m, i, p)
		for j in pr:
			tot += pr[j] * valore.call(j, p) * minaccia(m, i, j)
		tot += randf() * (2.0 if liv(m, i) == 1 else (.6 if liv(m, i) == 2 else .2))
		if tot > bv:
			bv = tot
			best = k
	return best

static func _danno_turno(m: Motore, j: int, p: int) -> float:
	var id := Motore.pid(p)
	var v := 3.0
	var r := m.rendita(j, p)
	for x in r.values():
		v += x
	v += {"architetto": 4.0, "mercante": 2.0, "condottiero": 2.0, "re": -1.5, "patrizio": -1.0, "ladro": -.5, "vescovo": .5, "navigatore": 2.0, "studioso": 1.5}.get(id, 0.0)
	v += mini(m.S.g[j].oro, 6) * .3
	return v

static func _s_assassina(m: Motore, i: int, d: Dictionary) -> Array:
	return [_miglior_bersaglio(m, i, d, func(j, p): return _danno_turno(m, j, p))]

static func _s_strega(m: Motore, i: int, d: Dictionary) -> Array:
	## la Strega vuole un personaggio forte da usare lei
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		if d.o[k].get("no", false):
			continue
		var p: int = d.o[k].p
		var pr := chi_forse(m, i, p)
		var in_gioco := 0.0
		for j in pr:
			in_gioco += pr[j]
		var v := valore_personaggio(m, i, p) * in_gioco + randf() * .5
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_deruba(m: Motore, i: int, d: Dictionary) -> Array:
	return [_miglior_bersaglio(m, i, d, func(j, p):
		var r := m.rendita(j, p)
		var extra: float = r.get("oro", 0) + (2 if Motore.pid(p) in ["mercante", "re"] else 0)
		return m.S.g[j].oro + extra * .6)]

static func _s_mandati(m: Motore, i: int, d: Dictionary) -> Array:
	var l := range(d.o.size()).filter(func(k): return not d.o[k].get("no", false))
	l.sort_custom(func(a, b): return _costruttore(m, i, d.o[a].p) > _costruttore(m, i, d.o[b].p))
	return l.slice(0, 3)

static func _costruttore(m: Motore, i: int, p: int) -> float:
	var v := {"architetto": 4.0, "alchimista": 3.0, "commerciante": 3.0, "studioso": 2.5, "veggente": 2.0, "mercante": 2.0, "re": 1.5}.get(Motore.pid(p), 1.0)
	return v + randf()

static func _s_mandato_firmato(m: Motore, i: int, d: Dictionary) -> Array:
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		var v := _costruttore(m, i, d.o[k].p)
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_minacce(m: Motore, i: int, d: Dictionary) -> Array:
	var l := range(d.o.size()).filter(func(k): return not d.o[k].get("no", false))
	l.sort_custom(func(a, b): return _oro_atteso(m, i, d.o[a].p) > _oro_atteso(m, i, d.o[b].p))
	return l.slice(0, 2)

static func _oro_atteso(m: Motore, i: int, p: int) -> float:
	var pr := chi_forse(m, i, p)
	var t := 0.0
	for j in pr:
		t += pr[j] * m.S.g[j].oro
	return t + randf() * .5

static func _s_fiore(m: Motore, i: int, d: Dictionary) -> Array:
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		var v := _oro_atteso(m, i, d.o[k].p)
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_riscatto(m: Motore, i: int, d: Dictionary) -> Array:
	## metà dell'oro sicura contro metà probabilità di perdere tutto: chi ha da costruire paga
	var g: Dictionary = m.S.g[i]
	if g.oro <= 1:
		return [1]
	if liv(m, i) == 1:
		return [randi() % 2]
	var cara := 0
	for q in g.mano:
		if Motore.Q[q].costo <= g.oro:
			cara = maxi(cara, Motore.Q[q].costo)
	return [0 if cara > g.oro - g.oro / 2 or randf() < .5 else 1]

static func _s_svela_minaccia(_m: Motore, _i: int, _d: Dictionary) -> Array:
	return [0]

static func _s_svela_mandato(m: Motore, _i: int, d: Dictionary) -> Array:
	## un mandato su tre è firmato: si rivela per i quartieri che valgono la pena
	var q: int = d.ctx.q
	return [0 if Motore.Q[q].costo >= 3 or randf() < .4 else 1]

static func _s_spia_tipo(m: Motore, i: int, d: Dictionary) -> Array:
	## il tipo più comune nel mazzo base: commerciale
	return [2 if randf() < .6 else randi() % 4]

static func _s_spia_chi(m: Motore, i: int, d: Dictionary) -> Array:
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		var j: int = d.o[k].g
		var v: float = m.S.g[j].mano.size() + mini(m.S.g[j].oro, 4) * .5 + minaccia(m, i, j)
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_mago(m: Motore, i: int, d: Dictionary) -> Array:
	var j := _mago_conviene(m, i)
	for k in d.o.size():
		if d.o[k].get("g", -2) == j:
			return [k]
	for k in d.o.size():
		if d.o[k].get("v", "") == "cambia":
			return [k]
	return [0]

static func _s_stregone(m: Motore, i: int, d: Dictionary) -> Array:
	return _s_spia_chi(m, i, d)

static func _s_stregone_carta(m: Motore, i: int, d: Dictionary) -> Array:
	return [_migliore_carta(m, i, d)]

static func _s_stregone_costruisci(m: Motore, i: int, d: Dictionary) -> Array:
	return [0 if valore_carta(m, i, d.ctx.q) >= 2.5 else 1]

static func _s_imperatore(m: Motore, i: int, d: Dictionary) -> Array:
	## la corona va al giocatore più debole, prendendo dal più ricco possibile
	var best := 0
	var bv := 1e9
	for k in d.o.size():
		var j: int = d.o[k].g
		var v = punti_visti(m, j) - m.S.g[j].oro * .5
		if v < bv:
			bv = v
			best = k
	return [best]

static func _s_imperatore2(m: Motore, i: int, d: Dictionary) -> Array:
	return [0]

static func _s_condottiero(m: Motore, i: int, d: Dictionary) -> Array:
	var b := _bersaglio_condottiero(m, i)
	for k in d.o.size():
		if b.has("g") and d.o[k].get("g", -1) == b.g and d.o[k].get("k", -1) == b.k:
			return [k]
	return [d.o.size() - 1]

static func _s_maresciallo(m: Motore, i: int, d: Dictionary) -> Array:
	var best = d.o.size() - 1
	var bv := 1.0
	for k in d.o.size():
		var x: Dictionary = d.o[k]
		if not x.has("g"):
			continue
		var v = valore_carta(m, i, x.q) + Motore.Q[x.q].costo * minaccia(m, i, x.g) * .5 - x.v * .7
		if m.S.g[i].oro - x.v < 1:
			v -= 1.0
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_diplomatico(m: Motore, i: int, d: Dictionary) -> Array:
	## si offre il quartiere che vale meno
	var best = d.o.size() - 1
	var bv := 1e9
	for k in d.o.size():
		var x: Dictionary = d.o[k]
		if not x.has("k"):
			continue
		var v: float = Motore.Q[x.q].costo
		if v < bv:
			bv = v
			best = k
	return [best]

static func _s_diplomatico2(m: Motore, i: int, d: Dictionary) -> Array:
	var best = d.o.size() - 1
	var bv := 1.5
	for k in d.o.size():
		var x: Dictionary = d.o[k]
		if not x.has("g"):
			continue
		var v: float = Motore.Q[x.q].costo * (1.0 + minaccia(m, i, x.g) * .3) - x.v * 1.1
		if v > bv:
			bv = v
			best = k
	return [best]

static func _s_artista(m: Motore, i: int, d: Dictionary) -> Array:
	var n: int = d.max
	if m.S.g[i].oro - n < 1 and m.S.completi.is_empty():
		n = maxi(1, n - 1)
	return range(mini(n, d.o.size()))

static func _s_armeria(m: Motore, i: int, d: Dictionary) -> Array:
	var c := capo(m, i)
	var best := 0
	var bv := -1e9
	for k in d.o.size():
		var x: Dictionary = d.o[k]
		var v: float = Motore.Q[x.q].costo * minaccia(m, i, x.g)
		if v > bv:
			bv = v
			best = k
	return [best]

# ---------------------------------------------------------------- consiglio per chi gioca

## La mossa che farebbe un esperto, con il perché in una frase
static func consiglio(m: Motore, i: int) -> Dictionary:
	var g: Dictionary = m.S.g[i]
	var l: int = g.get("liv", 2)
	g.liv = 3
	var r := scegli(m, i)
	g.liv = l
	var d: Dictionary = m.S.pend
	var t := ""
	if r.is_empty():
		return {"r": r, "t": ""}
	var x: Dictionary = d.o[r[0]]
	match str(d.scopo):
		"scelta":
			t = "Prenderei %s: %s." % [Motore.articolo(x.t), _perche_pers(m, i, x.p)]
		"azione":
			match x.get("a", ""):
				"oro": t = "Prendi l'oro: hai già carte da costruire, ti mancano le monete."
				"carte": t = "Pesca: la tua mano è povera di quartieri utili."
				"costr": t = "Costruisci %s: è la carta che rende di più adesso." % Motore.nq(x.q)
				"rendita": t = "Riscuoti adesso la rendita dei tuoi quartieri."
				"ab": t = "Usa l'abilità: %s." % x.get("d", "")
				"fine": t = "Hai fatto tutto quello che conviene: termina il turno."
				_: t = x.t + "."
		"assassina", "deruba":
			var pr := chi_forse(m, i, x.p)
			var chi := []
			for j in pr:
				if pr[j] > .3:
					chi.append(m.S.g[j].nome)
			t = "Nominerei %s%s." % [Motore.articolo(x.t), (": potrebbe averlo " + " o ".join(chi)) if not chi.is_empty() else ""]
		"tieni":
			t = "Terrei %s." % x.t
		_:
			t = "Sceglierei: %s." % x.t
	return {"r": r, "t": t}

static func _perche_pers(m: Motore, i: int, p: int) -> String:
	var id := Motore.pid(p)
	var r := m.rendita(i, p)
	if r.has("oro") and r.oro >= 2:
		return "ti dà %d monete con i tuoi quartieri" % r.oro
	match id:
		"architetto": return "puoi costruire fino a 3 quartieri"
		"assassino": return "agisce per primo e ferma un avversario"
		"ladro": return "c'è chi ha molto oro"
		"vescovo": return "protegge la tua città dal Condottiero"
		"re", "patrizio": return "prendi la corona e sceglierai per primo"
		"mago": return "puoi rinnovare la tua mano"
		"condottiero": return "puoi colpire chi è in testa"
		"navigatore": return "ti dà molte risorse in un colpo"
	return "è il più utile per te in questo round"
