extends SceneTree
## Il tutorial si gioca fino in fondo seguendo le mosse guidate
func _init() -> void:
	Motore.carica()
	var g := Guida.new()
	var m := Motore.new()
	m.nuova(g.giocatori("Prova", 0), g.opzioni())
	var lim := 4000
	var passi_visti := 0
	while not m.S.fine and lim > 0:
		lim -= 1
		while g.ferma(m):
			g.avanti()
			passi_visti += 1
		var d: Dictionary = m.S.pend
		var r: Array = []
		if d.i == 0:
			r = g.mossa(d)
			if r.is_empty():
				r = IA.scegli(m, 0)
			if not m.rispondi(0, r):
				print("rifiutata ", d.scopo)
				break
			g.fatto(d.scopo)
		else:
			r = g.copione(m)
			if r.is_empty():
				r = IA.scegli(m, d.i)
			m.rispondi(d.i, r)
	print("fine=%s round=%d passo=%d/%d" % [m.S.fine, m.S.round, g.q, Guida.PASSI.size()])
	print("\n".join(m.S.log.slice(0, 40).map(func(x): return x[1])))
	quit()
