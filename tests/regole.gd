extends SceneTree
## Prove mirate delle regole. godot --headless --path . -s tests/regole.gd
var errori := 0

func ok(c: bool, t: String) -> void:
	if not c:
		errori += 1
		print("ERRORE: ", t)
	else:
		print("ok: ", t)

func giocatori(n: int) -> Array:
	var gg := []
	for k in n:
		gg.append({"nome": "G%d" % k, "ia": true})
	return gg

func q(id: String) -> int:
	return Motore.QI[id]
func p(id: String) -> int:
	return Motore.PI[id]

## sceglie l'opzione con il personaggio dato (o la prima)
func scegli_pers(m: Motore, id: String) -> void:
	var d: Dictionary = m.S.pend
	for k in d.o.size():
		if d.o[k].has("p") and Motore.pid(d.o[k].p) == id:
			m.rispondi(d.i, [k])
			return
	m.rispondi(d.i, [0])

func azione(m: Motore, a: String) -> bool:
	var d: Dictionary = m.S.pend
	for k in d.o.size():
		if d.o[k].get("a", "") == a:
			return m.rispondi(d.i, [k])
	return false

func _init() -> void:
	Motore.carica()
	# --- scarti per numero di giocatori
	for n in [4, 5, 6, 7]:
		var m := Motore.new()
		m.nuova(giocatori(n))
		ok(m.S.su.size() == [2, 1, 0, 0][n - 4] and m.S.giu.size() == 1, "%d giocatori: %d scoperti e 1 coperto" % [n, [2, 1, 0, 0][n - 4]])
		ok(not m.S.su.any(func(x): return Motore.rango(x) == 4), "%d giocatori: il rango 4 non è scartato scoperto" % n)
	var m := Motore.new()
	m.nuova(giocatori(8))
	ok(m.S.set.size() == 9, "8 giocatori: 9 personaggi")
	# l'ultimo dei 7 riceve anche lo scartato coperto
	m = Motore.new()
	m.nuova(giocatori(7))
	for k in 6:
		m.rispondi(m.S.pend.i, [0])
	ok(m.S.pend.o.size() == 2, "7 giocatori: l'ultimo sceglie fra 2 personaggi")
	# 2 e 3 giocatori: due personaggi a testa
	for n in [2, 3]:
		m = Motore.new()
		m.nuova(giocatori(n))
		while m.S.fase == "scelta" and m.S.pend != null and m.S.pend.scopo in ["scelta", "scarto"]:
			m.rispondi(m.S.pend.i, [0])
		ok(m.S.g.all(func(g): return g.pers.size() == 2), "%d giocatori: due personaggi ciascuno" % n)
		ok(m.S.obiettivo == 8, "%d giocatori: città completa con 8 quartieri" % n)
	# --- Ladro e Assassino
	m = Motore.new()
	m.nuova(giocatori(4), {"corona": 0})
	m.S.pila = [p("ladro"), p("mercante"), p("assassino"), p("re")]
	# si rifà la scelta con una pila nota
	m.S.pend = null
	m.S.coda = [{"f": "scegli", "i": 0}, {"f": "scegli", "i": 1}, {"f": "scegli", "i": 2}, {"f": "scegli", "i": 3}, {"f": "fine_scelta"}]
	m.S.su = []
	m._avanza()
	scegli_pers(m, "ladro")
	scegli_pers(m, "mercante")
	scegli_pers(m, "assassino")
	scegli_pers(m, "re")
	m.S.g[1].oro = 7
	# l'Assassino (G2) uccide il Re
	ok(m.S.pend.i == 2 and m.S.pend.scopo == "azione", "l'Assassino gioca per primo")
	azione(m, "ab")
	scegli_pers(m, "re")
	ok(m.S.ucciso == p("re"), "l'Assassino uccide il Re")
	azione(m, "oro")
	azione(m, "fine")
	# il Ladro (G0) deruba il Mercante
	azione(m, "ab")
	scegli_pers(m, "mercante")
	azione(m, "oro")
	azione(m, "fine")
	ok(m.S.g[0].oro == 2 + 2 + 7, "il Ladro prende tutto l'oro del Mercante (11)")
	ok(m.S.g[1].oro == 0 or m.S.pend.i == 1, "il Mercante resta senza oro")
	# il Mercante gioca, poi il Re salta e alla fine prende la corona
	while m.S.round == 1 and m.S.pend != null and m.S.pend.scopo == "azione":
		if not azione(m, "fine"):
			azione(m, "oro")
	ok(m.S.corona == 3, "il Re assassinato prende la corona come erede")
	# --- punteggio
	m = Motore.new()
	m.nuova(giocatori(4))
	m.S.g[0].citta = [{"q": q("maniero")}, {"q": q("tempio")}, {"q": q("taverna")}, {"q": q("caserma")}, {"q": q("porta_drago")}, {"q": q("castello")}, {"q": q("palazzo")}]
	m.S.completi = [0]
	var pt := m.punteggio(0)
	ok(pt.quartieri == 3 + 1 + 1 + 3 + 6 + 4 + 5 and pt.tipi == 3 and pt.primo == 4 and pt.speciali == 2, "punteggio: costi 23 + 5 tipi 3 + primo 4 + Porta del Drago 2 (tot %d)" % pt.tot)
	m.S.g[1].citta = [{"q": q("infestato")}, {"q": q("tempio")}, {"q": q("taverna")}, {"q": q("caserma")}, {"q": q("statua")}]
	ok(m.punteggio(1).tipi == 3, "il Quartiere Infestato completa i 5 tipi")
	# --- protezione dal Condottiero
	m = Motore.new()
	m.nuova(giocatori(4))
	m.S.tc = {"i": 0, "p": p("condottiero")}
	m.S.g[0].oro = 10
	m.S.g[1].citta = [{"q": q("torrione")}, {"q": q("tempio")}]
	m.S.g[2].citta = [{"q": q("maniero")}]
	m.S.g[2].pers = [p("vescovo")]
	m.S.g[3].citta = []
	for k in 7:
		m.S.g[3].citta.append({"q": q("taverna")})
	var b := m._bersagli_8(0, "condottiero")
	ok(not b.any(func(x): return x.q == q("torrione")), "il Torrione non si distrugge")
	ok(not b.any(func(x): return x.g == 2), "i quartieri del Vescovo sono protetti")
	ok(not b.any(func(x): return x.g == 3), "una città completa è protetta")
	ok(b.any(func(x): return x.q == q("tempio") and x.v == 0), "il Tempio costa 0 da distruggere")
	print("errori: %d" % errori)
	quit(1 if errori else 0)
