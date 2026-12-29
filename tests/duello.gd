extends SceneTree
## Sfide fra giocatori: IA esperta, normale, facile e a caso. Conta le vittorie e i punti medi.
func _init() -> void:
	Motore.carica()
	var vinte := {}
	var punti := {}
	var tot := 0
	var N := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 40
	for rip in N:
		for n in [2, 3, 4, 5, 6]:
			var livelli := [3, 2, 1, 0, 3, 2].slice(0, n)
			livelli.shuffle()
			var gg := []
			for k in n:
				gg.append({"nome": "L%d" % livelli[k], "ia": true, "liv": maxi(1, livelli[k])})
			var m := Motore.new()
			m.nuova(gg)
			var passi := 0
			while not m.S.fine and passi < 5000:
				passi += 1
				var d = m.S.pend
				var i: int = d.i
				var sc: Array
				if livelli[i] == 0:
					var ok := range(d.o.size()).filter(func(k): return not d.o[k].get("no", false))
					ok.shuffle()
					sc = ok.slice(0, d.min)
					if d.scopo == "azione" and randf() < .3:
						for k in d.o.size():
							if d.o[k].get("a", "") == "fine":
								sc = [k]
				else:
					sc = IA.scegli(m, i)
				if not m.rispondi(i, sc):
					print("rifiutata ", d.scopo, sc)
					break
			if not m.S.fine:
				print("non finita ", n, " round ", m.S.round)
				continue
			tot += 1
			var w: int = livelli[m.S.classifica[0]]
			vinte[w] = vinte.get(w, 0) + 1
			for k in n:
				punti[livelli[k]] = punti.get(livelli[k], []) + [m.S.punti[k].tot]
	print("partite ", tot)
	for l in [3, 2, 1, 0]:
		var p: Array = punti.get(l, [0])
		var s := 0.0
		for x in p: s += x
		print("livello %d: vittorie %d, punti medi %.1f" % [l, vinte.get(l, 0), s / p.size()])
	quit()
