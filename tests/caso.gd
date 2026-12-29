extends SceneTree
## Partite con scelte a caso, per tutti i numeri di giocatori e tutti i personaggi: cerca errori e blocchi.
func _init() -> void:
	Motore.carica()
	var tutti_r := {}
	for p in Motore.P:
		if not tutti_r.has(p.rango):
			tutti_r[p.rango] = []
		tutti_r[p.rango].append(p.id)
	var errori := 0
	var partite := 0
	for n in range(2, 9):
		for rip in int(OS.get_environment("RIP") if OS.get_environment("RIP") != "" else "25"):
			var gg := []
			for k in n:
				gg.append({"nome": "G%d" % k, "ia": true})
			var pers := []
			while true:
				pers = []
				for r in range(1, 10):
					if r == 9 and not (n == 3 or n == 8 or (n >= 4 and randf() < .5)):
						continue
					pers.append(tutti_r[r].pick_random())
				if Motore.set_valido(pers, n) == "":
					break
			var sp: Array = Motore.Q.filter(func(q): return q.tipo == 4).map(func(q): return q.id)
			sp.shuffle()
			var m := Motore.new()
			m.nuova(gg, {"pers": pers, "speciali": sp.slice(0, 14)})
			var passi := 0
			while not m.S.fine and passi < 6000:
				passi += 1
				var d = m.S.pend
				if d == null:
					print("BLOCCO senza decisione n=%d round %d coda %s" % [n, m.S.round, m.S.coda])
					errori += 1
					break
				var ok := []
				for k in d.o.size():
					if not d.o[k].get("no", false):
						ok.append(k)
				ok.shuffle()
				var q := randi_range(d.min, mini(d.max, ok.size()))
				var sc := ok.slice(0, q)
				# per non girare a vuoto, a volte si termina il turno
				if d.scopo == "azione" and randf() < .25:
					for k in d.o.size():
						if d.o[k].get("a", "") == "fine":
							sc = [k]
				if not m.rispondi(d.i, sc):
					print("RISPOSTA RIFIUTATA ", d.scopo, " ", sc, " ", d)
					errori += 1
					break
				if m.S.round > 60:
					break
			partite += 1
			print("n=%d round=%d passi=%d" % [n, m.S.round, passi])
			if not m.S.fine:
				print("non finita n=%d round=%d" % [n, m.S.round])
				errori += 1
			else:
				var j := JSON.stringify(m.S)
				var m2 := Motore.new()
				m2.S = Motore.intero(JSON.parse_string(j))
	print("partite %d, errori %d" % [partite, errori])
	quit(1 if errori else 0)
