class_name Motore
extends RefCounted
## Tutte le regole di Citadels (edizione 2016): scelta dei personaggi da 2 a 8 giocatori, turni, abilità
## dei 27 personaggi e dei 30 quartieri speciali, fine partita e punteggio.
##
## Lo stato S è un dizionario semplice (si salva in JSON e viaggia su Firebase). Il motore va avanti da solo
## finché serve una decisione: allora S.pend dice chi deve scegliere, che cosa e fra quali opzioni.
## Ogni opzione è un dizionario: t testo, q carta quartiere, p personaggio, g giocatore, d spiegazione.
## La risposta (rispondi) è la lista degli indici delle opzioni scelte.

const TIPI := ["nobile", "religioso", "commerciale", "militare", "speciale"]
const TIPI_PL := ["nobili", "religiosi", "commerciali", "militari", "speciali"]
const BASE := ["assassino", "ladro", "mago", "re", "vescovo", "mercante", "architetto", "condottiero"]
const RANGO9 := ["regina", "artista", "esattore"]

static var Q := []          # quartieri: id, nome, tipo, costo, copie, testo
static var P := []          # personaggi: id, nome, rango, testo
static var QI := {}          # id -> indice
static var PI := {}
static var SPECIALI_BASE := []

var S := {}

static func carica() -> void:
	if not Q.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/carte.json"))
	Q = d.quartieri
	P = d.personaggi
	for k in Q.size():
		Q[k].tipo = int(Q[k].tipo)
		Q[k].costo = int(Q[k].costo)
		Q[k].copie = int(Q[k].copie)
		QI[Q[k].id] = k
	for k in P.size():
		P[k].rango = int(P[k].rango)
		PI[P[k].id] = k
	SPECIALI_BASE = d.speciali_base

## JSON trasforma gli interi in decimali: si rimettono a posto
static func intero(v: Variant) -> Variant:
	if v is float and v == floor(v):
		return int(v)
	if v is Array:
		return v.map(func(x): return intero(x))
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = intero(v[k])
		return o
	return v

static func nq(q: int) -> String:
	return Q[q].nome
static func np(p: int) -> String:
	return P[p].nome
static func pid(p: int) -> String:
	return P[p].id
static func rango(p: int) -> int:
	return P[p].rango
static func tipo_q(q: int) -> int:
	return Q[q].tipo
static func articolo(n: String) -> String:
	## "il Re", "l'Assassino", "la Strega", "lo Studioso"
	var f := ["Strega", "Spia", "Regina", "Veggente"]
	if n in f:
		return "la " + n
	if n[0] in "AEIOU":
		return "l'" + n
	if n.begins_with("St") or n.begins_with("Sp"):
		return "lo " + n
	return "il " + n

static func del_(n: String) -> String:
	## "del Re", "dell'Assassino", "della Strega", "dello Studioso"
	var a := articolo(n)
	if a.begins_with("l'"):
		return "dell'" + n
	return "d" + {"il": "el", "la": "ella", "lo": "ello"}[a.split(" ")[0]] + " " + n

# ---------------------------------------------------------------- preparazione

## gg: [{nome, uid, ia, liv, col, volto}], o: {pers: [id per rango], speciali: [id], corona}
func nuova(gg: Array, o := {}) -> void:
	carica()
	var n := gg.size()
	S = {"g": [], "fase": "scelta", "round": 0, "corona": int(o.get("corona", randi() % n)), "set": [], "maz": [], "speciali": [],
		"su": [], "giu": [], "pila": [], "chiamato": -1, "riv": {}, "ucciso": -1, "derubato": -1, "stregato": -1, "minacce": {}, "mandati": {},
		"tassa": 0, "tc": {}, "completi": [], "coda": [], "pend": null, "nd": 0, "ev": 0, "log": [], "storia": [], "priv": {}, "fine": false,
		"punti": [], "classifica": [], "mosse": [], "ultimo_rango": {}, "strega": {}, "obiettivo": 8 if n <= 3 else 7}
	for k in n:
		var g: Dictionary = gg[k]
		S.g.append({"nome": g.get("nome", "Giocatore %d" % (k + 1)), "uid": g.get("uid", ""), "ia": g.get("ia", false), "liv": int(g.get("liv", 2)),
			"col": int(g.get("col", k)), "volto": int(g.get("volto", k)), "oro": 2, "mano": [], "citta": [], "museo": [], "pers": []})
	# personaggi in gioco: uno per rango
	var pers: Array = o.get("pers", [])
	if pers.is_empty():
		pers = BASE.duplicate()
		if n == 3 or n == 8 or (o.get("rango9", false) and n >= 4):
			pers.append("regina" if n >= 5 else "artista")
	for id in pers:
		S.set.append(PI[id])
	S.set.sort_custom(func(a, b): return rango(a) < rango(b))
	# mazzo: 54 quartieri base e 14 speciali
	var sp: Array = o.get("speciali", SPECIALI_BASE)
	for id in sp:
		S.speciali.append(QI[id])
	for q in Q.size():
		if Q[q].tipo < 4:
			for c in Q[q].copie:
				S.maz.append(q)
	S.maz += S.speciali
	S.maz.shuffle()
	for g in S.g:
		g.mano = _pesca(4)
	if o.has("pila"):
		S.pila_tutorial = o.pila
	if o.has("mani"):
		# tutorial: mani e cima del mazzo preparate, tolte dal mazzo vero
		for g in S.g:
			S.maz += g.mano
			g.mano = []
		var cima := []
		for k in S.g.size():
			for id in o.mani[k]:
				S.maz.erase(QI[id])
				S.g[k].mano.append(QI[id])
		for id in o.get("mazzo", []):
			S.maz.erase(QI[id])
			cima.append(QI[id])
		S.maz = cima + S.maz
	_log("Comincia la partita: %d giocatori, la città è completa con %d quartieri." % [n, S.obiettivo])
	_log("%s ha la corona." % S.g[S.corona].nome)
	_storia("Inizio")
	S.coda = [{"f": "round"}]
	_avanza()

static func set_valido(ids: Array, n: int) -> String:
	## controlla che la scelta dei personaggi rispetti le regole per il numero di giocatori
	var ranghi := {}
	for id in ids:
		ranghi[rango(PI[id])] = id
	for r in range(1, 9):
		if not ranghi.has(r):
			return "Manca il personaggio di rango %d" % r
	if (n == 3 or n == 8) and not ranghi.has(9):
		return "Con %d giocatori serve il personaggio di rango 9" % n
	if n == 2 and ranghi.has(9):
		return "In due non si usa il rango 9"
	if n == 2 and ranghi[4] == "imperatore":
		return "In due non si usa l'Imperatore"
	if n < 5 and ranghi.get(9, "") == "regina":
		return "La Regina si usa solo da 5 giocatori in su"
	return ""

# ---------------------------------------------------------------- motore a compiti

func _avanza() -> void:
	var giri := 0
	while S.pend == null and not S.fine and not S.coda.is_empty():
		giri += 1
		if giri > 5000:
			push_error("motore bloccato")
			return
		var t: Dictionary = S.coda.pop_front()
		call("_t_" + t.f, t)
	S.ev += 1

func _prima(l: Array) -> void:
	## mette i compiti in testa alla coda, nell'ordine dato
	S.coda = l + S.coda

func _chiedi(i: int, scopo: String, testo: String, opz: Array, ctx := {}, mi := 1, ma := 1) -> void:
	S.nd += 1
	S.pend = {"i": i, "scopo": scopo, "nd": S.nd, "t": testo, "o": opz, "min": mi, "max": ma, "ctx": ctx}

## La risposta di un giocatore alla decisione in corso. Ritorna false se non è valida.
func rispondi(i: int, sc: Array) -> bool:
	var d: Variant = S.pend
	if d == null or d.i != i:
		return false
	sc = sc.map(func(x): return int(x))
	if sc.size() < d.min or sc.size() > d.max:
		return false
	var visti := {}
	for x in sc:
		if x < 0 or x >= d.o.size() or visti.has(x) or d.o[x].get("no", false):
			return false
		visti[x] = true
	S.pend = null
	S.priv.erase(str(i))
	S.mosse.append({"r": S.round, "g": i, "s": d.scopo, "o": sc.map(func(x): return d.o[x].get("t", "")), "nd": d.nd})
	call("_r_" + d.scopo, i, sc, d.ctx, d.o)
	_avanza()
	return true

# ---------------------------------------------------------------- utilità

func _log(t: String) -> void:
	S.log.append([S.round, t])
	if S.log.size() > 400:
		S.log = S.log.slice(-400)

func _storia(t: String) -> void:
	S.storia.append({"r": S.round, "t": t, "c": S.g.map(func(g): return g.citta.map(func(c): return c.q)), "o": S.g.map(func(g): return g.oro), "k": S.corona})

func _pesca(n: int) -> Array:
	var o := []
	for k in n:
		if S.maz.is_empty():
			break
		o.append(S.maz.pop_front())
	return o

func _in_fondo(l: Array) -> void:
	for q in l:
		S.maz.append(q)

func chi_ha(p: int) -> int:
	for k in S.g.size():
		if S.g[k].pers.has(p):
			return k
	return -1

func del_rango(r: int) -> int:
	for p in S.set:
		if rango(p) == r:
			return p
	return -1

func ha(i: int, id: String) -> bool:
	for c in S.g[i].citta:
		if Q[c.q].id == id:
			return true
	return false

func conta_tipo(i: int, t: int, scuola := true) -> int:
	var n := 0
	for c in S.g[i].citta:
		if Q[c.q].tipo == t or (scuola and Q[c.q].id == "scuola_magia"):
			n += 1
	return n

func dimensione(i: int) -> int:
	var n := 0
	for c in S.g[i].citta:
		n += 2 if Q[c.q].id == "monumento" else 1
	return n

func completa(i: int) -> bool:
	return dimensione(i) >= S.obiettivo

func valore(c: Dictionary) -> int:
	return Q[c.q].costo + int(c.get("b", 0))

func vicini(i: int) -> Array:
	var n: int = S.g.size()
	return [(i + n - 1) % n, (i + 1) % n]

func _dai_oro(da: int, a: int, n: int) -> int:
	n = mini(n, S.g[da].oro)
	S.g[da].oro -= n
	if a >= 0:
		S.g[a].oro += n
	return n

func _monete(n: int) -> String:
	return "1 moneta" if n == 1 else "%d monete" % n
func _carte(n: int) -> String:
	return "1 carta" if n == 1 else "%d carte" % n

func ricchezza_max() -> int:
	var m := 0
	for g in S.g:
		m = maxi(m, g.oro)
	return m

# ---------------------------------------------------------------- fase di scelta

func _t_round(_t: Dictionary) -> void:
	S.round += 1
	S.fase = "scelta"
	S.chiamato = -1
	S.riv = {}
	S.ucciso = -1
	S.derubato = -1
	S.stregato = -1
	S.minacce = {}
	S.mandati = {}
	S.strega = {}
	S.su = []
	S.giu = []
	for g in S.g:
		g.pers = []
	var n: int = S.g.size()
	var pila: Array = S.set.duplicate()
	pila.shuffle()
	if S.has("pila_tutorial") and S.round == 1:
		# tutorial: ordine preparato (il primo coperto, poi gli scoperti)
		pila = S.pila_tutorial.map(func(id): return PI[id])
	S.giu.append(pila.pop_front())
	var nove: bool = S.set.size() == 9
	var su := 0
	if n >= 4:
		su = ([2, 1, 0, 0][n - 4] + (1 if nove and n <= 6 else 0)) if n <= 7 else 0
	for k in su:
		# il rango 4 non si scarta mai scoperto
		var x: int = pila.pop_front()
		while rango(x) == 4:
			pila.append(x)
			x = pila.pop_front()
		S.su.append(x)
	if not (S.has("pila_tutorial") and S.round == 1):
		pila.shuffle()
	S.pila = pila
	_log("— Round %d —" % S.round)
	if not S.su.is_empty():
		_log("Scartati scoperti: %s." % ", ".join(S.su.map(func(p): return np(p))))
	var c: int = S.corona
	var L := []
	if n == 2:
		L = [{"f": "scegli", "i": c}, {"f": "scegli", "i": (c + 1) % 2, "scarta": true}, {"f": "scegli", "i": c, "scarta": true}, {"f": "scegli", "i": (c + 1) % 2, "scarta": true}]
	elif n == 3:
		for k in 3:
			L.append({"f": "scegli", "i": (c + k) % 3, "scarta": k == 2})
		for k in 3:
			L.append({"f": "scegli", "i": (c + k) % 3})
	else:
		for k in n:
			L.append({"f": "scegli", "i": (c + k) % n, "ultimo": k == n - 1 and ((n == 7 and not nove) or (n == 8 and nove))})
	L.append({"f": "fine_scelta"})
	_prima(L)
	_storia("Round %d" % S.round)

func _t_scegli(t: Dictionary) -> void:
	var i: int = t.i
	if t.get("ultimo", false) and not S.giu.is_empty():
		# 7 giocatori: l'ultimo riceve anche la carta scartata coperta all'inizio
		S.pila.append(S.giu.pop_front())
	var o := []
	for p in S.pila:
		o.append({"t": np(p), "p": p})
	# quello che il giocatore ha visto passare (lo sa solo lui: serve alla IA per indovinare chi ha chi)
	S.g[i]["visti"] = S.g[i].get("visti", []) + S.pila.duplicate() if S.g[i].pers.size() > 0 else S.pila.duplicate()
	S.g[i]["dopo"] = S.coda.filter(func(x): return x.f == "scegli").map(func(x): return x.i)
	_chiedi(i, "scelta", "Scegli il tuo personaggio" if S.g.size() > 3 or S.g[i].pers.is_empty() else "Scegli il tuo secondo personaggio", o, {"scarta": t.get("scarta", false)})
	S.fase = "scelta"

func _r_scelta(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var p: int = o[sc[0]].p
	S.pila.erase(p)
	S.g[i].pers.append(p)
	_log("%s sceglie un personaggio." % S.g[i].nome)
	if ctx.get("scarta", false) and not S.pila.is_empty():
		var oo := []
		for x in S.pila:
			oo.append({"t": np(x), "p": x})
		_chiedi(i, "scarto", "Scarta un personaggio coperto", oo)

func _r_scarto(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var p: int = o[sc[0]].p
	S.pila.erase(p)
	S.giu.append(p)
	_log("%s scarta un personaggio coperto." % S.g[i].nome)

func _t_fine_scelta(_t: Dictionary) -> void:
	S.giu += S.pila
	S.pila = []
	# Teatro: prima della chiamata si può scambiare il proprio personaggio con quello di un avversario
	var L := []
	for i in S.g.size():
		if ha(i, "teatro"):
			L.append({"f": "teatro", "i": i})
	L.append({"f": "chiama", "r": 0})
	_prima(L)

func _t_teatro(t: Dictionary) -> void:
	var i: int = t.i
	var o := [{"t": "Nessuno scambio", "d": "tieni il tuo personaggio"}]
	for j in S.g.size():
		if j != i and not S.g[j].pers.is_empty():
			o.append({"t": "Scambia con %s" % S.g[j].nome, "g": j, "d": "a occhi chiusi"})
	_chiedi(i, "teatro", "Teatro: vuoi scambiare il tuo personaggio con quello di un avversario?", o)

func _r_teatro(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	if not o[sc[0]].has("g"):
		return
	var j: int = o[sc[0]].g
	if S.g[i].pers.size() > 1:
		var oo := []
		for p in S.g[i].pers:
			oo.append({"t": "Dai %s" % articolo(np(p)), "p": p})
		_chiedi(i, "teatro2", "Quale personaggio dai a %s?" % S.g[j].nome, oo, {"j": j})
		return
	var a: int = S.g[i].pers[0]
	var b: int = S.g[j].pers[0]
	S.g[i].pers = [b]
	S.g[j].pers = [a]
	_log("%s usa il Teatro e scambia il personaggio con %s." % [S.g[i].nome, S.g[j].nome])

func _r_teatro2(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var j: int = ctx.j
	var a: int = o[sc[0]].p
	var b: int = S.g[j].pers[randi() % S.g[j].pers.size()]
	S.g[i].pers.erase(a)
	S.g[j].pers.erase(b)
	S.g[i].pers.append(b)
	S.g[j].pers.append(a)
	_log("%s usa il Teatro e scambia un personaggio con %s." % [S.g[i].nome, S.g[j].nome])

# ---------------------------------------------------------------- chiamata dei personaggi

func _t_chiama(t: Dictionary) -> void:
	S.fase = "turni"
	var r: int = t.r
	if r >= S.set.size():
		_prima([{"f": "fine_round"}])
		return
	var p: int = S.set[r]
	S.chiamato = r
	var i := chi_ha(p)
	var segue := {"f": "chiama", "r": r + 1}
	if i < 0:
		_log("Si chiama %s: nessuno risponde." % articolo(np(p)))
		_prima([segue])
		return
	if p == S.ucciso:
		_log("Si chiama %s: è stato assassinato e salta il turno." % articolo(np(p)))
		_prima([segue])
		return
	if p == S.stregato and not S.strega.is_empty():
		# il personaggio stregato raccoglie le risorse e basta; poi la Strega gioca al suo posto
		_prima([{"f": "rivela", "i": i, "p": p, "modo": "stregato"}, {"f": "strega_riprende", "p": p}, segue])
		return
	_prima([{"f": "rivela", "i": i, "p": p, "modo": ""}, segue])

func _t_rivela(t: Dictionary) -> void:
	var i: int = t.i
	var p: int = t.p
	S.riv[str(p)] = i
	S.ultimo_rango[str(i)] = rango(p)
	_log("Si chiama %s: è %s!" % [articolo(np(p)), S.g[i].nome])
	# Ladro
	if p == S.derubato:
		var l := chi_ha(del_rango(2))
		if l >= 0 and l != i:
			var n := _dai_oro(i, l, S.g[i].oro)
			_log("Il Ladro (%s) ruba %s a %s." % [S.g[l].nome, _monete(n), S.g[i].nome])
	var L := []
	if S.minacce.has(str(p)):
		L.append({"f": "minaccia", "i": i, "p": p})
	L.append({"f": "turno", "i": i, "p": p, "modo": t.modo})
	_prima(L)

func _t_minaccia(t: Dictionary) -> void:
	var i: int = t.i
	var r := chi_ha(del_rango(2))
	if r < 0 or r == i or S.g[i].oro == 0:
		S.minacce.erase(str(t.p))
		return
	var meta: int = S.g[i].oro / 2
	_chiedi(i, "riscatto", "Il Ricattatore ti minaccia! Paghi il riscatto?", [
		{"t": "Paga %s" % _monete(meta), "d": "la minaccia viene tolta"},
		{"t": "Non pagare", "d": "se sotto c'è il fiore, il Ricattatore prende tutto il tuo oro"}], {"p": t.p, "r": r})

func _r_riscatto(i: int, sc: Array, ctx: Dictionary, _o: Array) -> void:
	var r: int = ctx.r
	if sc[0] == 0:
		var n := _dai_oro(i, r, S.g[i].oro / 2)
		_log("%s paga il riscatto: %s a %s." % [S.g[i].nome, _monete(n), S.g[r].nome])
		S.minacce.erase(str(ctx.p))
		return
	_log("%s non paga il riscatto." % S.g[i].nome)
	_chiedi(r, "svela_minaccia", "%s non paga. Riveli la minaccia?" % S.g[i].nome, [
		{"t": "Rivela", "d": "se è il fiore prendi tutto il suo oro"}, {"t": "Lascia stare"}], {"p": ctx.p, "v": i})

func _r_svela_minaccia(i: int, sc: Array, ctx: Dictionary, _o: Array) -> void:
	var v: int = ctx.v
	var fiore: bool = S.minacce.get(str(ctx.p), false)
	if sc[0] == 0:
		if fiore:
			var n := _dai_oro(v, i, S.g[v].oro)
			_log("%s rivela il fiore e prende tutto l'oro di %s: %s." % [S.g[i].nome, S.g[v].nome, _monete(n)])
		else:
			_log("%s rivela la minaccia: è vuota." % S.g[i].nome)
	S.minacce.erase(str(ctx.p))

func _t_strega_riprende(t: Dictionary) -> void:
	var w: int = S.strega.get("i", -1)
	S.strega = {}
	if w < 0:
		return
	_log("La Strega (%s) riprende il turno come %s." % [S.g[w].nome, np(t.p)])
	_prima([{"f": "turno", "i": w, "p": t.p, "modo": "strega"}])

# ---------------------------------------------------------------- turno di un personaggio

func _t_turno(t: Dictionary) -> void:
	var i: int = t.i
	var p: int = t.p
	var id := pid(p)
	var modo: String = t.modo
	var lim := 1
	match id:
		"architetto": lim = 3
		"studioso", "veggente": lim = 2
		"navigatore": lim = 0
	S.tc = {"i": i, "p": p, "modo": modo, "ris": modo == "strega", "costr": 0, "lim": lim, "usate": {}, "pagato": 0, "rendita": false,
		"tassa": false, "mandato": S.mandati.has(str(p)), "corona": false}
	if modo == "stregato":
		_log("%s è stregato: raccoglie le risorse e il turno finisce." % S.g[i].nome)
		_prima([{"f": "risorse", "fine": true}])
		return
	# effetti automatici all'inizio
	if id in ["re", "patrizio"]:
		var c := i if modo != "strega" else chi_ha(p)
		if c < 0:
			c = i
		S.corona = c
		S.tc.corona = true
		_log("%s prende la corona." % S.g[c].nome)
	if id == "regina":
		var r4 := chi_ha(del_rango(4))
		if r4 >= 0 and r4 in vicini(i) and r4 != i:
			S.g[i].oro += 3
			_log("La Regina siede accanto al personaggio di rango 4: %s riceve 3 monete." % S.g[i].nome)
	if id == "architetto":
		var c := _pesca(2)
		S.g[i].mano += c
		_log("L'Architetto pesca %s in più." % _carte(c.size()))
	if id == "esattore" and S.tassa > 0:
		_log("L'Esattore (%s) prende %s dal suo gettone." % [S.g[i].nome, _monete(S.tassa)])
		S.g[i].oro += S.tassa
		S.tassa = 0
	if id == "abate":
		_abate(i)
	_prima([{"f": "azioni"}])

func _abate(i: int) -> void:
	var m := ricchezza_max()
	if S.g[i].oro >= m or m == 0:
		return
	for j in S.g.size():
		if j != i and S.g[j].oro == m:
			_dai_oro(j, i, 1)
			_log("%s è il più ricco e dà 1 moneta all'Abate." % S.g[j].nome)
			return

## quante risorse dà la rendita del personaggio in questo momento
func rendita(i: int, p: int) -> Dictionary:
	var id := pid(p)
	match id:
		"re", "imperatore": return {"oro": conta_tipo(i, 0)}
		"patrizio": return {"carte": conta_tipo(i, 0)}
		"vescovo": return {"oro": conta_tipo(i, 1)}
		"abate": return {"scelta": conta_tipo(i, 1)}
		"cardinale": return {"carte": conta_tipo(i, 1)}
		"mercante": return {"oro": conta_tipo(i, 2) + 1}
		"commerciante": return {"oro": conta_tipo(i, 2)}
		"condottiero", "diplomatico", "maresciallo": return {"oro": conta_tipo(i, 3)}
	return {}

func _testo_rendita(r: Dictionary, p: int) -> String:
	if r.has("oro"):
		return "Riscuoti %s" % _monete(r.oro)
	if r.has("carte"):
		return "Pesca %s" % _carte(r.carte)
	return "Riscuoti %s fra monete e carte" % r.scelta

func _t_azioni(_t: Dictionary) -> void:
	var tc: Dictionary = S.tc
	var i: int = tc.i
	var p: int = tc.p
	var id := pid(p)
	var g: Dictionary = S.g[i]
	var o := []
	if id == "strega" and tc.ris:
		_prima([{"f": "stregoneria"}])
		return
	if not tc.ris:
		var oro := 2 + (1 if ha(i, "miniera") else 0)
		var nc := 3 if ha(i, "osservatorio") else 2
		o.append({"t": "Prendi %s" % _monete(oro), "a": "oro", "d": "raccogli le risorse"})
		o.append({"t": "Pesca %s" % _carte(nc), "a": "carte", "d": "e le tieni tutte" if ha(i, "biblioteca") else ("e ne tieni 1" if S.maz.size() > 0 else "il mazzo è vuoto")})
	else:
		for h in g.mano.size():
			var q: int = g.mano[h]
			var e := puo_costruire(i, q)
			if e.ok:
				o.append({"t": "Costruisci %s" % nq(q), "a": "costr", "q": q, "h": h, "d": e.d})
	if not tc.usate.has("ab"):
		var ab := _abilita(i, p)
		if not ab.is_empty():
			o.append(ab)
	if not tc.rendita:
		var r := rendita(i, p)
		if not r.is_empty() and r.values()[0] > 0:
			o.append({"t": _testo_rendita(r, p), "a": "rendita", "d": "per i tuoi quartieri %s" % TIPI_PL[{"re": 0, "imperatore": 0, "patrizio": 0, "vescovo": 1, "abate": 1, "cardinale": 1, "mercante": 2, "commerciante": 2}.get(id, 3)] + (", più 1 moneta" if id == "mercante" else "")})
		elif id == "mercante":
			o.append({"t": "Riscuoti 1 moneta", "a": "rendita", "d": "la moneta in più del Mercante"})
	if ha(i, "laboratorio") and not tc.usate.has("lab") and not g.mano.is_empty():
		o.append({"t": "Laboratorio", "a": "lab", "d": "scarta 1 carta e ricevi 2 monete"})
	if ha(i, "fucina") and not tc.usate.has("fuc") and g.oro >= 2:
		o.append({"t": "Fucina", "a": "fuc", "d": "paga 2 monete e pesca 3 carte"})
	if ha(i, "museo") and not tc.usate.has("mus") and not g.mano.is_empty():
		o.append({"t": "Museo", "a": "mus", "d": "metti 1 carta sotto il Museo: 1 punto a fine partita"})
	if ha(i, "armeria") and not _bersagli_armeria(i).is_empty():
		o.append({"t": "Armeria", "a": "arm", "d": "distruggi l'Armeria e un quartiere a tua scelta"})
	if tc.ris:
		o.append({"t": "Termina il turno", "a": "fine", "d": ""})
	var titolo := ("Turno della Strega come " + np(p)) if tc.modo == "strega" else "Turno " + del_(np(p))
	_chiedi(i, "azione", titolo, o)

func _abilita(i: int, p: int) -> Dictionary:
	var id := pid(p)
	var g: Dictionary = S.g[i]
	match id:
		"assassino": return {"t": "Assassina", "a": "ab", "d": "nomina un personaggio: salterà il turno"}
		"magistrato": return {"t": "Assegna i mandati", "a": "ab", "d": "su tre personaggi, uno è firmato"}
		"ladro": return {"t": "Deruba", "a": "ab", "d": "nomina un personaggio: prenderai tutto il suo oro"}
		"ricattatore": return {"t": "Minaccia", "a": "ab", "d": "due minacce, una con il fiore"}
		"spia": return {"t": "Spia", "a": "ab", "d": "un tipo di quartiere e la mano di un giocatore"} if _altri_con_carte(i).size() > 0 else {}
		"mago": return {"t": "Magia", "a": "ab", "d": "scambia la mano o cambia carte"}
		"stregone": return {"t": "Stregoneria", "a": "ab", "d": "prendi 1 carta dalla mano di un giocatore"} if _altri_con_carte(i).size() > 0 else {}
		"veggente": return {"t": "Preveggenza", "a": "ab", "d": "1 carta a caso da ogni giocatore, poi ne ridai una"} if _altri_con_carte(i).size() > 0 else {}
		"imperatore": return {"t": "Dai la corona", "a": "ab", "d": "obbligatorio: a un altro giocatore, prendendogli 1 moneta o 1 carta"}
		"navigatore": return {"t": "Navigazione", "a": "ab", "d": "4 monete o 4 carte in più"}
		"studioso": return {"t": "Studio", "a": "ab", "d": "pesca 7 carte e tienine 1"} if S.maz.size() > 0 else {}
		"condottiero": return {"t": "Distruggi", "a": "ab", "d": "un quartiere, pagando 1 meno del costo"} if not _bersagli_8(i, "condottiero").is_empty() else {}
		"diplomatico": return {"t": "Scambia un quartiere", "a": "ab", "d": "pagando la differenza"} if not g.citta.is_empty() else {}
		"maresciallo": return {"t": "Requisisci", "a": "ab", "d": "un quartiere di costo 3 o meno, pagandolo"} if not _bersagli_8(i, "maresciallo").is_empty() else {}
		"artista": return {"t": "Abbellisci", "a": "ab", "d": "fino a 2 quartieri, 1 moneta ciascuno"} if g.oro > 0 and g.citta.any(func(c): return int(c.get("b", 0)) == 0) else {}
	return {}

func _altri_con_carte(i: int) -> Array:
	var l := []
	for j in S.g.size():
		if j != i and not S.g[j].mano.is_empty():
			l.append(j)
	return l

func _r_azione(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var a: Dictionary = o[sc[0]]
	var tc: Dictionary = S.tc
	match a.a:
		"oro":
			_prima([{"f": "risorse_oro"}, {"f": "azioni"}])
		"carte":
			_prima([{"f": "risorse_carte"}, {"f": "azioni"}])
		"costr":
			_prima([{"f": "costruisci", "q": a.q}, {"f": "azioni"}])
		"rendita":
			_prima([{"f": "riscuoti"}, {"f": "azioni"}])
		"ab":
			tc.usate.ab = true
			_prima([{"f": "ab_" + pid(tc.p)}, {"f": "azioni"}])
		"lab":
			tc.usate.lab = true
			_chiedi(i, "laboratorio", "Laboratorio: quale carta scarti per 2 monete?", _opz_mano(i), {})
			S.coda.push_front({"f": "azioni"})
		"fuc":
			tc.usate.fuc = true
			S.g[i].oro -= 2
			var c := _pesca(3)
			S.g[i].mano += c
			_log("%s usa la Fucina: paga 2 monete e pesca %s." % [S.g[i].nome, _carte(c.size())])
			_prima([{"f": "azioni"}])
		"mus":
			tc.usate.mus = true
			_chiedi(i, "museo", "Museo: quale carta metti sotto il Museo?", _opz_mano(i), {})
			S.coda.push_front({"f": "azioni"})
		"arm":
			_chiedi(i, "armeria", "Armeria: quale quartiere distruggi?", _bersagli_armeria(i), {})
			S.coda.push_front({"f": "azioni"})
		"fine":
			_prima([{"f": "fine_turno"}])

func _opz_mano(i: int, salta := -1) -> Array:
	var o := []
	for h in S.g[i].mano.size():
		if h != salta:
			o.append({"t": nq(S.g[i].mano[h]), "q": S.g[i].mano[h], "h": h})
	return o

# ---------------------------------------------------------------- risorse

func _t_risorse(t: Dictionary) -> void:
	var i: int = S.tc.i
	var oro := 2 + (1 if ha(i, "miniera") else 0)
	var nc := 3 if ha(i, "osservatorio") else 2
	_chiedi(i, "risorse", "Raccogli le risorse", [{"t": "Prendi %s" % _monete(oro), "a": "oro"}, {"t": "Pesca %s" % _carte(nc), "a": "carte"}], {"fine": t.get("fine", false)})

func _r_risorse(_i: int, sc: Array, ctx: Dictionary, _o: Array) -> void:
	var L := [{"f": "risorse_oro"} if sc[0] == 0 else {"f": "risorse_carte"}]
	if ctx.get("fine", false):
		L.append({"f": "fine_breve"})
	_prima(L)

func _t_fine_breve(_t: Dictionary) -> void:
	S.tc = {}

func _t_risorse_oro(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var n := 2 + (1 if ha(i, "miniera") else 0)
	S.g[i].oro += n
	S.tc.ris = true
	_log("%s prende %s." % [S.g[i].nome, _monete(n)])

func _t_risorse_carte(_t: Dictionary) -> void:
	var i: int = S.tc.i
	S.tc.ris = true
	var c := _pesca(3 if ha(i, "osservatorio") else 2)
	if c.is_empty():
		_log("%s vorrebbe pescare, ma il mazzo è vuoto." % S.g[i].nome)
		return
	if ha(i, "biblioteca") or c.size() == 1:
		S.g[i].mano += c
		_log("%s pesca %s e le tiene." % [S.g[i].nome, _carte(c.size())])
		return
	var o := []
	for q in c:
		o.append({"t": nq(q), "q": q})
	_chiedi(i, "tieni", "Quale carta tieni? Le altre vanno in fondo al mazzo", o, {"c": c})

func _r_tieni(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var q: int = o[sc[0]].q
	S.g[i].mano.append(q)
	var resto: Array = ctx.c.duplicate()
	resto.erase(q)
	_in_fondo(resto)
	_log("%s pesca %s e ne tiene 1." % [S.g[i].nome, _carte(ctx.c.size())])

func _t_riscuoti(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var p: int = S.tc.p
	S.tc.rendita = true
	var r := rendita(i, p)
	if r.has("oro"):
		S.g[i].oro += r.oro
		_log("%s riscuote %s." % [S.g[i].nome, _monete(r.oro)])
	elif r.has("carte"):
		var c := _pesca(r.carte)
		S.g[i].mano += c
		_log("%s pesca %s." % [S.g[i].nome, _carte(c.size())])
	elif r.has("scelta") and r.scelta > 0:
		var o := []
		for k in range(r.scelta, -1, -1):
			o.append({"t": "%s e %s" % [_monete(k), _carte(r.scelta - k)], "v": k})
		_chiedi(i, "abate", "Abate: come dividi le risorse dei quartieri religiosi?", o, {"n": r.scelta})

func _r_abate(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var k: int = o[sc[0]].v
	S.g[i].oro += k
	var c := _pesca(ctx.n - k)
	S.g[i].mano += c
	_log("%s riscuote %s e %s." % [S.g[i].nome, _monete(k), _carte(c.size())])

# ---------------------------------------------------------------- costruzione

func costo(i: int, q: int) -> int:
	var n: int = Q[q].costo
	if Q[q].tipo == 4 and Q[q].id != "fabbrica" and ha(i, "fabbrica"):
		n -= 1
	return maxi(0, n)

## Si può costruire questa carta adesso? Ritorna ok e una spiegazione (prezzo o motivo).
func puo_costruire(i: int, q: int, controlla_limite := true) -> Dictionary:
	var tc: Dictionary = S.tc
	var g: Dictionary = S.g[i]
	var id: String = Q[q].id
	if id == "cripta":
		return {"ok": false, "d": "non si può costruire"}
	if tc.lim == 0:
		return {"ok": false, "d": "il Navigatore non costruisce"}
	var gratis: bool = id == "scuderie" or (pid(tc.p) == "commerciante" and Q[q].tipo == 2)
	if controlla_limite and not gratis and tc.costr >= tc.lim:
		return {"ok": false, "d": "hai già costruito"}
	if id == "monumento" and dimensione(i) >= 5:
		return {"ok": false, "d": "hai già 5 quartieri"}
	if ha(i, id) and not ha(i, "cava") and pid(tc.p) != "stregone":
		return {"ok": false, "d": "ce l'hai già"}
	var c := costo(i, q)
	if g.oro >= c:
		return {"ok": true, "d": "costa %s" % _monete(c)}
	var modi := modi_pagamento(i, q)
	if modi.size() > 0:
		return {"ok": true, "d": modi[0].t.to_lower()}
	return {"ok": false, "d": "costa %s" % _monete(c)}

## I modi alternativi di pagare: Impalcatura, Necropoli, Covo dei Ladri, Cardinale
func modi_pagamento(i: int, q: int) -> Array:
	var g: Dictionary = S.g[i]
	var c := costo(i, q)
	var id: String = Q[q].id
	var o := []
	if g.oro >= c:
		o.append({"t": "Paga %s" % _monete(c), "m": "oro"})
	if ha(i, "impalcatura") and id != "impalcatura":
		o.append({"t": "Distruggi l'Impalcatura", "m": "impalcatura", "d": "invece di pagare"})
	if id == "necropoli" and not g.citta.is_empty():
		o.append({"t": "Distruggi un tuo quartiere", "m": "necropoli", "d": "invece di pagare"})
	if id == "covo_ladri":
		var mano: int = g.mano.size() - 1
		if mano > 0 and g.oro + mano >= c:
			o.append({"t": "Paga anche con le carte", "m": "covo", "d": "1 carta per 1 moneta"})
	if g.oro < c and pid(S.tc.p) == "cardinale" and S.tc.get("modo", "") != "stregato":
		var manca: int = c - g.oro
		if g.mano.size() - 1 >= manca:
			for j in S.g.size():
				if j != i and S.g[j].oro >= manca:
					o.append({"t": "Prendi %s da %s" % [_monete(manca), S.g[j].nome], "m": "cardinale", "g": j, "d": "dandogli %s" % _carte(manca)})
	return o

func _t_costruisci(t: Dictionary) -> void:
	var i: int = S.tc.i
	var q: int = t.q
	var modi := modi_pagamento(i, q)
	if modi.size() == 1 and modi[0].m == "oro":
		_paga_e_costruisci(i, q, "oro", {})
		return
	if modi.is_empty():
		return
	_chiedi(i, "pagamento", "Come paghi %s?" % nq(q), modi, {"q": q})

func _r_pagamento(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var m: Dictionary = o[sc[0]]
	var q: int = ctx.q
	match m.m:
		"oro", "impalcatura":
			_paga_e_costruisci(i, q, m.m, {})
		"necropoli":
			var oo := []
			for k in S.g[i].citta.size():
				oo.append({"t": nq(S.g[i].citta[k].q), "q": S.g[i].citta[k].q, "k": k})
			_chiedi(i, "necropoli", "Quale tuo quartiere distruggi per la Necropoli?", oo, {"q": q})
		"covo":
			var h: int = S.g[i].mano.find(q)
			var c := costo(i, q)
			var oo := _opz_mano(i, h)
			_chiedi(i, "covo", "Covo dei Ladri: scegli le carte da dare al posto delle monete", oo, {"q": q}, maxi(0, c - S.g[i].oro), mini(c, oo.size()))
		"cardinale":
			var c := costo(i, q)
			var manca: int = c - S.g[i].oro
			var h: int = S.g[i].mano.find(q)
			_chiedi(i, "cardinale", "Scegli le %s da dare a %s" % [_carte(manca), S.g[m.g].nome], _opz_mano(i, h), {"q": q, "g": m.g}, manca, manca)

func _r_necropoli(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var k: int = o[sc[0]].k
	var c: Dictionary = S.g[i].citta[k]
	_distruggi(i, k)
	_log("%s distrugge %s della sua città per costruire la Necropoli." % [S.g[i].nome, nq(c.q)])
	_paga_e_costruisci(i, ctx.q, "necropoli", {})

func _r_covo(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var dati := []
	for x in sc:
		dati.append(o[x].q)
	for q in dati:
		S.g[i].mano.erase(q)
	_in_fondo(dati)
	_paga_e_costruisci(i, ctx.q, "covo", {"carte": dati.size()})

func _r_cardinale(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var j: int = ctx.g
	var dati := []
	for x in sc:
		dati.append(o[x].q)
	for q in dati:
		S.g[i].mano.erase(q)
	S.g[j].mano += dati
	var n := _dai_oro(j, i, dati.size())
	_log("Il Cardinale (%s) prende %s da %s e gli dà %s." % [S.g[i].nome, _monete(n), S.g[j].nome, _carte(dati.size())])
	_paga_e_costruisci(i, ctx.q, "oro", {})

func _paga_e_costruisci(i: int, q: int, modo: String, x: Dictionary) -> void:
	var tc: Dictionary = S.tc
	var g: Dictionary = S.g[i]
	var c := costo(i, q)
	var pagato := 0
	match modo:
		"oro":
			pagato = mini(c, g.oro)
		"covo":
			pagato = maxi(0, c - int(x.get("carte", 0)))
		"impalcatura":
			for k in g.citta.size():
				if Q[g.citta[k].q].id == "impalcatura":
					_distruggi(i, k)
					break
			_log("%s distrugge l'Impalcatura per costruire senza pagare." % g.nome)
	g.oro -= pagato
	g.mano.erase(q)
	g.citta.append({"q": q, "b": 0})
	var gratis: bool = Q[q].id == "scuderie" or (pid(tc.p) == "commerciante" and Q[q].tipo == 2)
	if not gratis:
		tc.costr += 1
	tc.pagato += pagato
	_log("%s costruisce %s%s." % [g.nome, nq(q), (" pagando %s" % _monete(pagato)) if pagato > 0 else ""])
	_storia("%s costruisce %s" % [g.nome, nq(q)])
	# Esattore: una moneta sul suo gettone, una volta per turno
	var es := del_rango(9)
	if es >= 0 and pid(es) == "esattore" and not tc.tassa and pid(tc.p) != "esattore" and g.oro > 0 and not S.su.has(es):
		tc.tassa = true
		g.oro -= 1
		S.tassa += 1
		_log("%s mette 1 moneta sul gettone dell'Esattore." % g.nome)
	# Magistrato: il primo quartiere pagato
	if tc.mandato and pagato > 0:
		tc.mandato = false
		var m := chi_ha(del_rango(1))
		if m >= 0 and m != i and pid(del_rango(1)) == "magistrato":
			_prima([{"f": "mandato", "m": m, "i": i, "q": q, "pagato": pagato}])
	_controlla_completa(i)

func _controlla_completa(i: int) -> void:
	if completa(i) and not S.completi.has(i):
		S.completi.append(i)
		if S.completi.size() == 1:
			_log("%s completa la città per primo! La partita finisce alla fine di questo round." % S.g[i].nome)
		else:
			_log("Anche %s completa la città." % S.g[i].nome)

func _t_mandato(t: Dictionary) -> void:
	_chiedi(t.m, "svela_mandato", "%s ha costruito %s. Riveli il mandato?" % [S.g[t.i].nome, nq(t.q)], [
		{"t": "Rivela il mandato", "d": "se è firmato confischi il quartiere"}, {"t": "Lascia stare"}], {"i": t.i, "q": t.q, "pagato": t.pagato})

func _r_svela_mandato(m: int, sc: Array, ctx: Dictionary, _o: Array) -> void:
	if sc[0] != 0:
		return
	var i: int = ctx.i
	var p: int = S.tc.p
	var firmato: bool = S.mandati.get(str(p), false)
	S.mandati = {}
	if not firmato:
		_log("Il Magistrato (%s) rivela il mandato: non è firmato." % S.g[m].nome)
		return
	for k in range(S.g[i].citta.size() - 1, -1, -1):
		if S.g[i].citta[k].q == ctx.q:
			S.g[i].citta.remove_at(k)
			break
	S.g[m].citta.append({"q": ctx.q, "b": 0})
	S.g[i].oro += ctx.pagato
	S.tc.pagato -= ctx.pagato
	S.completi.erase(i)
	_log("Il Magistrato (%s) rivela il mandato firmato e confisca %s! %s riprende %s." % [S.g[m].nome, nq(ctx.q), S.g[i].nome, _monete(ctx.pagato)])
	_storia("%s confisca %s" % [S.g[m].nome, nq(ctx.q)])
	_controlla_completa(m)

func _distruggi(i: int, k: int) -> void:
	var c: Dictionary = S.g[i].citta[k]
	S.g[i].citta.remove_at(k)
	_in_fondo([c.q])
	if Q[c.q].id == "museo":
		_in_fondo(S.g[i].museo)
		S.g[i].museo = []
	if S.completi.has(i) and not completa(i):
		S.completi.erase(i)

# ---------------------------------------------------------------- fine del turno

func _t_fine_turno(_t: Dictionary) -> void:
	var tc: Dictionary = S.tc
	var i: int = tc.i
	var id := pid(tc.p)
	if id == "imperatore" and not tc.usate.has("ab"):
		tc.usate.ab = true
		_prima([{"f": "ab_imperatore"}, {"f": "fine_turno"}])
		return
	# la rendita dimenticata si riscuote da sola: conviene sempre
	if not tc.rendita:
		var r := rendita(i, tc.p)
		if r.has("scelta") and r.scelta > 0:
			_prima([{"f": "riscuoti"}, {"f": "fine_turno"}])
			return
		if not r.is_empty() and r.values()[0] > 0:
			_t_riscuoti({})
	if id == "alchimista" and tc.pagato > 0:
		S.g[i].oro += tc.pagato
		_log("L'Alchimista (%s) riprende %s pagate per costruire." % [S.g[i].nome, _monete(tc.pagato)])
	if ha(i, "ospizio") and S.g[i].oro == 0:
		S.g[i].oro += 1
		_log("Ospizio: %s non ha monete e ne riceve 1." % S.g[i].nome)
	if ha(i, "parco") and S.g[i].mano.is_empty():
		var c := _pesca(2)
		S.g[i].mano += c
		_log("Parco: %s non ha carte e ne pesca %d." % [S.g[i].nome, c.size()])
	S.tc = {}

func _t_fine_round(_t: Dictionary) -> void:
	S.chiamato = -1
	# l'erede del Re: se il rango 4 che prende la corona è stato ucciso, la prende alla fine del round
	var r4 := del_rango(4)
	if r4 >= 0 and r4 == S.ucciso and pid(r4) in ["re", "patrizio"]:
		var c := chi_ha(r4)
		if c >= 0:
			S.corona = c
			_log("%s era %s assassinato: prende la corona come erede." % [S.g[c].nome, articolo(np(r4))])
	var rivelati := []
	for g in S.g:
		for p in g.pers:
			if not S.riv.has(str(p)):
				rivelati.append("%s era %s" % [g.nome, articolo(np(p))])
	if not rivelati.is_empty():
		_log("Fine del round: " + "; ".join(rivelati) + ".")
	if not S.completi.is_empty():
		_fine_partita()
		return
	_prima([{"f": "round"}])

# ---------------------------------------------------------------- abilità

func _scegli_pers(i: int, scopo: String, testo: String, esclusi: Array, ctx := {}, mi := 1, ma := 1) -> void:
	var o := []
	for p in S.set:
		if rango(p) == 1 or esclusi.has(p):
			continue
		var x := {"t": np(p), "p": p}
		if S.su.has(p):
			x.d = "scartato scoperto"
			x.no = true
		elif S.riv.has(str(p)):
			x.d = "già rivelato"
			x.no = true
		o.append(x)
	_chiedi(i, scopo, testo, o, ctx, mi, ma)

func _t_ab_assassino(_t: Dictionary) -> void:
	_scegli_pers(S.tc.i, "assassina", "Chi vuoi assassinare?", [])

func _r_assassina(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	S.ucciso = o[sc[0]].p
	_log("L'Assassino uccide %s." % articolo(np(S.ucciso)))

func _t_stregoneria(_t: Dictionary) -> void:
	S.tc.usate.ab = true
	_scegli_pers(S.tc.i, "strega", "Chi vuoi stregare? Riprenderai il turno quando verrà chiamato", [])

func _r_strega(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	S.stregato = o[sc[0]].p
	S.strega = {"i": i}
	_log("La Strega strega %s e sospende il turno." % articolo(np(S.stregato)))
	# il turno della Strega si ferma qui: si toglie il ritorno alle azioni
	if not S.coda.is_empty() and S.coda[0].f == "azioni":
		S.coda.pop_front()
	S.tc = {}

func _t_ab_magistrato(_t: Dictionary) -> void:
	_scegli_pers(S.tc.i, "mandati", "Scegli tre personaggi su cui mettere un mandato", [], {}, 3, 3)

func _r_mandati(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var l := sc.map(func(x): return o[x].p)
	var oo := l.map(func(p): return {"t": np(p), "p": p})
	_chiedi(i, "mandato_firmato", "Su quale personaggio metti il mandato firmato?", oo, {"l": l})

func _r_mandato_firmato(_i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	S.mandati = {}
	for p in ctx.l:
		S.mandati[str(p)] = p == o[sc[0]].p
	_log("Il Magistrato mette i mandati su %s." % ", ".join(ctx.l.map(func(p): return np(p))))

func _t_ab_ladro(_t: Dictionary) -> void:
	var es := []
	if S.ucciso >= 0:
		es.append(S.ucciso)
	if S.stregato >= 0:
		es.append(S.stregato)
	_scegli_pers(S.tc.i, "deruba", "Chi vuoi derubare?", es)

func _r_deruba(_i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	S.derubato = o[sc[0]].p
	_log("Il Ladro deruba %s." % articolo(np(S.derubato)))

func _t_ab_ricattatore(_t: Dictionary) -> void:
	var es := []
	if S.ucciso >= 0:
		es.append(S.ucciso)
	if S.stregato >= 0:
		es.append(S.stregato)
	_scegli_pers(S.tc.i, "minacce", "Scegli due personaggi da minacciare", es, {}, 2, 2)

func _r_minacce(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var l := sc.map(func(x): return o[x].p)
	_chiedi(i, "fiore", "Dove metti la minaccia con il fiore?", l.map(func(p): return {"t": np(p), "p": p}), {"l": l})

func _r_fiore(_i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	S.minacce = {}
	for p in ctx.l:
		S.minacce[str(p)] = p == o[sc[0]].p
	_log("Il Ricattatore minaccia %s." % " e ".join(ctx.l.map(func(p): return articolo(np(p)))))

func _t_ab_spia(_t: Dictionary) -> void:
	var o := []
	for k in 5:
		o.append({"t": TIPI[k].capitalize(), "v": k, "ic": TIPI[k]})
	_chiedi(S.tc.i, "spia_tipo", "Spia: nomina un tipo di quartiere", o)

func _r_spia_tipo(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var t: int = o[sc[0]].v
	var oo := []
	for j in _altri_con_carte(i):
		oo.append({"t": S.g[j].nome, "g": j, "d": _carte(S.g[j].mano.size())})
	_chiedi(i, "spia_chi", "Di chi guardi la mano?", oo, {"tipo": t})

func _r_spia_chi(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var j: int = o[sc[0]].g
	var n := 0
	for q in S.g[j].mano:
		if Q[q].tipo == ctx.tipo:
			n += 1
	var oro := _dai_oro(j, i, n)
	var c := _pesca(n)
	S.g[i].mano += c
	S.priv[str(i)] = {"t": "La mano di %s" % S.g[j].nome, "q": S.g[j].mano.duplicate()}
	_log("La Spia (%s) nomina i quartieri %s e guarda la mano di %s: %d. Prende %s e pesca %s." % [S.g[i].nome, TIPI_PL[ctx.tipo], S.g[j].nome, n, _monete(oro), _carte(c.size())])

func _t_ab_mago(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var o := []
	for j in S.g.size():
		if j != i:
			o.append({"t": "Scambia la mano con %s" % S.g[j].nome, "g": j, "d": _carte(S.g[j].mano.size())})
	if not S.g[i].mano.is_empty() and not S.maz.is_empty():
		o.append({"t": "Cambia alcune carte", "v": "cambia", "d": "scarta e ripesca"})
	_chiedi(i, "mago", "Mago: che cosa fai?", o)

func _r_mago(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	if o[sc[0]].has("g"):
		var j: int = o[sc[0]].g
		var a: Array = S.g[i].mano
		S.g[i].mano = S.g[j].mano
		S.g[j].mano = a
		_log("Il Mago (%s) scambia la mano con %s." % [S.g[i].nome, S.g[j].nome])
		return
	_chiedi(i, "mago_cambia", "Scegli le carte da cambiare", _opz_mano(i), {}, 1, S.g[i].mano.size())

func _r_mago_cambia(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var via := sc.map(func(x): return o[x].q)
	for q in via:
		S.g[i].mano.erase(q)
	var c := _pesca(via.size())
	_in_fondo(via)
	S.g[i].mano += c
	_log("Il Mago (%s) cambia %s." % [S.g[i].nome, _carte(via.size())])

func _t_ab_stregone(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var o := []
	for j in _altri_con_carte(i):
		o.append({"t": S.g[j].nome, "g": j, "d": _carte(S.g[j].mano.size())})
	_chiedi(i, "stregone", "Stregone: di chi guardi la mano?", o)

func _r_stregone(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var j: int = o[sc[0]].g
	_chiedi(i, "stregone_carta", "La mano di %s: quale carta prendi?" % S.g[j].nome, _opz_mano(j), {"j": j})

func _r_stregone_carta(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var q: int = o[sc[0]].q
	S.g[ctx.j].mano.erase(q)
	S.g[i].mano.append(q)
	_log("Lo Stregone (%s) prende una carta dalla mano di %s." % [S.g[i].nome, S.g[ctx.j].nome])
	var c := costo(i, q)
	if Q[q].id != "cripta" and S.g[i].oro >= c and not (Q[q].id == "monumento" and dimensione(i) >= 5):
		_chiedi(i, "stregone_costruisci", "Hai preso %s. La costruisci subito?" % nq(q), [{"t": "Costruisci per %s" % _monete(c), "q": q, "d": "non conta nel limite"}, {"t": "Tienila in mano"}], {"q": q})

func _r_stregone_costruisci(i: int, sc: Array, ctx: Dictionary, _o: Array) -> void:
	if sc[0] == 0:
		var prima: int = S.tc.costr
		_paga_e_costruisci(i, ctx.q, "oro", {})
		S.tc.costr = prima

func _t_ab_veggente(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var da := []
	for j in S.g.size():
		var jj: int = (i + 1 + j) % S.g.size()
		if jj != i and not S.g[jj].mano.is_empty():
			var q: int = S.g[jj].mano.pick_random()
			S.g[jj].mano.erase(q)
			S.g[i].mano.append(q)
			da.append(jj)
	_log("La Veggente (%s) prende una carta a caso da %s." % [S.g[i].nome, _carte(da.size()).replace("carte", "giocatori").replace("carta", "giocatore")])
	var L := []
	for j in da:
		L.append({"f": "veggente_dai", "j": j})
	_prima(L)

func _t_veggente_dai(t: Dictionary) -> void:
	var i: int = S.tc.i
	if S.g[i].mano.is_empty():
		return
	_chiedi(i, "veggente_dai", "Quale carta dai a %s?" % S.g[t.j].nome, _opz_mano(i), {"j": t.j})

func _r_veggente_dai(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var q: int = o[sc[0]].q
	S.g[i].mano.erase(q)
	S.g[ctx.j].mano.append(q)

func _t_ab_imperatore(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var o := []
	for j in S.g.size():
		if j != i and j != S.corona:
			o.append({"t": "Dai la corona a %s" % S.g[j].nome, "g": j, "d": "%s, %s" % [_monete(S.g[j].oro), _carte(S.g[j].mano.size())]})
	if o.is_empty():
		return
	_chiedi(i, "imperatore", "Imperatore: a chi dai la corona?", o)

func _r_imperatore(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var j: int = o[sc[0]].g
	S.corona = j
	_log("L'Imperatore (%s) dà la corona a %s." % [S.g[i].nome, S.g[j].nome])
	var oo := []
	if S.g[j].oro > 0:
		oo.append({"t": "Prendi 1 moneta", "v": "oro"})
	if not S.g[j].mano.is_empty():
		oo.append({"t": "Prendi 1 carta a caso", "v": "carta"})
	if oo.size() == 1:
		_r_imperatore2(i, [0], {"j": j}, oo)
	elif oo.size() == 2:
		_chiedi(i, "imperatore2", "Che cosa prendi da %s?" % S.g[j].nome, oo, {"j": j})

func _r_imperatore2(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var j: int = ctx.j
	if o[sc[0]].v == "oro":
		_dai_oro(j, i, 1)
		_log("L'Imperatore prende 1 moneta da %s." % S.g[j].nome)
	else:
		var q: int = S.g[j].mano.pick_random()
		S.g[j].mano.erase(q)
		S.g[i].mano.append(q)
		_log("L'Imperatore prende 1 carta da %s." % S.g[j].nome)

func _t_ab_navigatore(_t: Dictionary) -> void:
	_chiedi(S.tc.i, "navigatore", "Navigatore: che cosa prendi?", [{"t": "Prendi 4 monete", "v": "oro"}, {"t": "Pesca 4 carte", "v": "carte"}])

func _r_navigatore(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	if o[sc[0]].v == "oro":
		S.g[i].oro += 4
		_log("Il Navigatore (%s) prende 4 monete." % S.g[i].nome)
	else:
		var c := _pesca(4)
		S.g[i].mano += c
		_log("Il Navigatore (%s) pesca %s." % [S.g[i].nome, _carte(c.size())])

func _t_ab_studioso(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var c := _pesca(7)
	var o := c.map(func(q): return {"t": nq(q), "q": q})
	_chiedi(i, "studioso", "Studioso: quale carta tieni? Le altre tornano nel mazzo", o, {"c": c})

func _r_studioso(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var q: int = o[sc[0]].q
	S.g[i].mano.append(q)
	var resto: Array = ctx.c.duplicate()
	resto.erase(q)
	S.maz += resto
	S.maz.shuffle()
	_log("Lo Studioso (%s) pesca %s e ne tiene 1." % [S.g[i].nome, _carte(ctx.c.size())])

## Quartieri su cui può agire il personaggio di rango 8
func protetto(j: int) -> bool:
	## il Vescovo protegge i suoi quartieri dal rango 8 (se non è stato ucciso)
	var v := del_rango(5)
	if v < 0 or pid(v) != "vescovo" or v == S.ucciso:
		return false
	var b := chi_ha(v)
	if S.stregato == v and not S.strega.is_empty():
		return false
	return b == j

func _bersagli_8(i: int, chi: String) -> Array:
	var o := []
	for j in S.g.size():
		if completa(j) or protetto(j):
			continue
		if j == i and chi != "condottiero":
			continue
		var muro := ha(j, "muraglia")
		for k in S.g[j].citta.size():
			var c: Dictionary = S.g[j].citta[k]
			var id: String = Q[c.q].id
			if id == "torrione":
				continue
			var prezzo := valore(c) + (1 if muro and id != "muraglia" else 0)
			if chi == "condottiero":
				prezzo -= 1
				if prezzo > S.g[i].oro:
					continue
			elif chi == "maresciallo":
				if valore(c) > 3 or (ha(i, id) and not ha(i, "cava")) or prezzo > S.g[i].oro:
					continue
			o.append({"t": nq(c.q), "q": c.q, "g": j, "k": k, "v": prezzo, "d": "%s di %s" % [_monete(prezzo), S.g[j].nome] if j != i else "%s, nella tua città" % _monete(prezzo)})
	return o

func _t_ab_condottiero(_t: Dictionary) -> void:
	var o := _bersagli_8(S.tc.i, "condottiero")
	if o.is_empty():
		return
	o.append({"t": "Rinuncia", "d": "non distruggere niente"})
	_chiedi(S.tc.i, "condottiero", "Condottiero: quale quartiere distruggi?", o)

func _r_condottiero(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var x: Dictionary = o[sc[0]]
	if not x.has("g"):
		S.tc.usate.erase("ab")
		return
	S.g[i].oro -= x.v
	_distruggi(x.g, x.k)
	_log("Il Condottiero (%s) paga %s e distrugge %s di %s." % [S.g[i].nome, _monete(x.v), nq(x.q), S.g[x.g].nome])
	_storia("%s distrugge %s" % [S.g[i].nome, nq(x.q)])

func _t_ab_maresciallo(_t: Dictionary) -> void:
	var o := _bersagli_8(S.tc.i, "maresciallo")
	if o.is_empty():
		return
	o.append({"t": "Rinuncia", "d": "non prendere niente"})
	_chiedi(S.tc.i, "maresciallo", "Maresciallo: quale quartiere prendi?", o)

func _r_maresciallo(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var x: Dictionary = o[sc[0]]
	if not x.has("g"):
		S.tc.usate.erase("ab")
		return
	var c: Dictionary = S.g[x.g].citta[x.k]
	_dai_oro(i, x.g, x.v)
	S.g[x.g].citta.remove_at(x.k)
	S.g[i].citta.append(c)
	_log("Il Maresciallo (%s) prende %s a %s pagandogli %s." % [S.g[i].nome, nq(c.q), S.g[x.g].nome, _monete(x.v)])
	_storia("%s requisisce %s" % [S.g[i].nome, nq(c.q)])
	_controlla_completa(i)

func _t_ab_diplomatico(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var o := []
	for k in S.g[i].citta.size():
		var c: Dictionary = S.g[i].citta[k]
		if Q[c.q].id != "torrione":
			o.append({"t": nq(c.q), "q": c.q, "k": k, "d": "vale %d" % valore(c)})
	if o.is_empty():
		S.tc.usate.erase("ab")
		return
	o.append({"t": "Rinuncia"})
	_chiedi(i, "diplomatico", "Diplomatico: quale tuo quartiere offri in cambio?", o)

func _r_diplomatico(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var x: Dictionary = o[sc[0]]
	if not x.has("k"):
		S.tc.usate.erase("ab")
		return
	var mio: Dictionary = S.g[i].citta[x.k]
	var oo := []
	for b in _bersagli_8(i, "diplomatico"):
		var j: int = b.g
		var c: Dictionary = S.g[j].citta[b.k]
		if (ha(i, Q[c.q].id) and not ha(i, "cava")) or (ha(j, Q[mio.q].id) and Q[mio.q].id != Q[c.q].id):
			continue
		var diff := maxi(0, b.v - valore(mio))
		if diff > S.g[i].oro:
			continue
		b.v = diff
		b.d = "di %s, paghi %s" % [S.g[j].nome, _monete(diff)]
		oo.append(b)
	if oo.is_empty():
		_log("Il Diplomatico non trova scambi possibili.")
		S.tc.usate.erase("ab")
		return
	oo.append({"t": "Rinuncia"})
	_chiedi(i, "diplomatico2", "Con quale quartiere scambi %s?" % nq(mio.q), oo, {"k": x.k})

func _r_diplomatico2(i: int, sc: Array, ctx: Dictionary, o: Array) -> void:
	var x: Dictionary = o[sc[0]]
	if not x.has("g"):
		S.tc.usate.erase("ab")
		return
	var j: int = x.g
	var mio: Dictionary = S.g[i].citta[ctx.k]
	var suo: Dictionary = S.g[j].citta[x.k]
	_dai_oro(i, j, x.v)
	S.g[i].citta[ctx.k] = suo
	S.g[j].citta[x.k] = mio
	_log("Il Diplomatico (%s) scambia %s con %s di %s%s." % [S.g[i].nome, nq(mio.q), nq(suo.q), S.g[j].nome, (" pagando %s" % _monete(x.v)) if x.v > 0 else ""])
	_storia("%s scambia %s con %s" % [S.g[i].nome, nq(mio.q), nq(suo.q)])

func _t_ab_artista(_t: Dictionary) -> void:
	var i: int = S.tc.i
	var o := []
	for k in S.g[i].citta.size():
		var c: Dictionary = S.g[i].citta[k]
		if int(c.get("b", 0)) == 0:
			o.append({"t": nq(c.q), "q": c.q, "k": k, "d": "da %d a %d" % [valore(c), valore(c) + 1]})
	if o.is_empty() or S.g[i].oro == 0:
		return
	_chiedi(i, "artista", "Artista: quali quartieri abbellisci? (1 moneta ciascuno)", o, {}, 1, mini(2, mini(S.g[i].oro, o.size())))

func _r_artista(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var nomi := []
	for x in sc:
		S.g[i].citta[o[x].k].b = 1
		S.g[i].oro -= 1
		nomi.append(o[x].t)
	_log("L'Artista (%s) abbellisce %s." % [S.g[i].nome, " e ".join(nomi)])

# ---------------------------------------------------------------- quartieri speciali

func _r_laboratorio(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var q: int = o[sc[0]].q
	S.g[i].mano.erase(q)
	_in_fondo([q])
	S.g[i].oro += 2
	_log("%s usa il Laboratorio: scarta una carta e riceve 2 monete." % S.g[i].nome)

func _r_museo(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var q: int = o[sc[0]].q
	S.g[i].mano.erase(q)
	S.g[i].museo.append(q)
	_log("%s mette una carta sotto il Museo." % S.g[i].nome)

func _bersagli_armeria(i: int) -> Array:
	var o := []
	for j in S.g.size():
		if completa(j):
			continue
		for k in S.g[j].citta.size():
			var c: Dictionary = S.g[j].citta[k]
			if j == i and Q[c.q].id == "armeria":
				continue
			o.append({"t": nq(c.q), "q": c.q, "g": j, "k": k, "d": "di %s" % S.g[j].nome if j != i else "nella tua città"})
	return o

func _r_armeria(i: int, sc: Array, _ctx: Dictionary, o: Array) -> void:
	var x: Dictionary = o[sc[0]]
	var bq: int = S.g[x.g].citta[x.k].q
	# prima il bersaglio (gli indici cambiano), poi l'Armeria
	_distruggi(x.g, x.k)
	for k in S.g[i].citta.size():
		if Q[S.g[i].citta[k].q].id == "armeria":
			_distruggi(i, k)
			break
	_log("%s distrugge l'Armeria e con lei %s di %s." % [S.g[i].nome, nq(bq), S.g[x.g].nome])
	_storia("%s usa l'Armeria" % S.g[i].nome)

# ---------------------------------------------------------------- fine partita

## Punti di un giocatore, voce per voce (il Quartiere Infestato prende il tipo più conveniente)
func punteggio(i: int) -> Dictionary:
	var g: Dictionary = S.g[i]
	var migliore := {}
	var scelte := [-1]
	if ha(i, "infestato"):
		scelte = [0, 1, 2, 3, 4]
	for inf in scelte:
		var v := _punti_con(i, inf)
		if migliore.is_empty() or v.tot > migliore.tot:
			migliore = v
	return migliore

func _punti_con(i: int, infestato: int) -> Dictionary:
	var g: Dictionary = S.g[i]
	var tipi := [0, 0, 0, 0, 0]
	var quartieri := 0
	for c in g.citta:
		quartieri += valore(c)
		var t: int = Q[c.q].tipo
		if Q[c.q].id == "infestato" and infestato >= 0:
			t = infestato
		tipi[t] += 1
	var v := {"quartieri": quartieri, "tipi": 3 if tipi.min() > 0 else 0, "primo": 0, "completa": 0, "speciali": 0, "dett": []}
	if S.completi.size() > 0 and S.completi[0] == i:
		v.primo = 4
	elif S.completi.has(i):
		v.completa = 2
	var sp := 0
	for c in g.citta:
		var id: String = Q[c.q].id
		var x := 0
		match id:
			"porta_drago": x = 2
			"basilica":
				for d in g.citta:
					if valore(d) % 2 == 1:
						x += 1
			"campidoglio": x = 3 if tipi.max() >= 3 else 0
			"tesoro": x = g.oro
			"torre_avorio": x = 5 if tipi[4] == 1 else 0
			"sala_mappe": x = g.mano.size()
			"museo": x = g.museo.size()
			"statua": x = 5 if S.corona == i else 0
			"pozzo": x = tipi[4]
		if x > 0:
			v.dett.append([c.q, x])
		sp += x
	if g.mano.any(func(q): return Q[q].id == "cripta"):
		sp += 3
		v.dett.append([QI["cripta"], 3])
	v.speciali = sp
	v.tot = v.quartieri + v.tipi + v.primo + v.completa + v.speciali
	return v

func _fine_partita() -> void:
	S.fine = true
	S.fase = "fine"
	S.pend = null
	S.punti = []
	for i in S.g.size():
		S.punti.append(punteggio(i))
	var ord := range(S.g.size())
	ord.sort_custom(func(a, b):
		if S.punti[a].tot != S.punti[b].tot:
			return S.punti[a].tot > S.punti[b].tot
		return int(S.ultimo_rango.get(str(a), 0)) > int(S.ultimo_rango.get(str(b), 0)))
	S.classifica = ord
	_log("Fine della partita! Vince %s con %d punti." % [S.g[ord[0]].nome, S.punti[ord[0]].tot])
	_storia("Fine")
