class_name Vista
## Quello che si vede della partita. La parte pubblica è uguale per tutti (tavolo sulla TV, ospiti, telefoni);
## ogni giocatore umano riceve in più la sua parte segreta: mano, personaggi scelti, decisione in corso.

static func fai(m: Motore) -> Dictionary:
	var S := m.S
	var v := {"n": S.ev, "round": S.round, "fase": S.fase, "corona": S.corona, "chiamato": S.chiamato, "maz": S.maz.size(), "tassa": S.tassa,
		"set": [], "su": S.su, "log": S.log.slice(-80), "fine": S.fine, "obiettivo": S.obiettivo, "completi": S.completi, "g": [], "mani": {},
		"chi": -1, "cosa": ""}
	if S.pend != null:
		v.chi = S.pend.i
		v.cosa = _cosa(S.pend)
	var tc_p: int = S.tc.get("p", -1) if not S.tc.is_empty() else -1
	for p in S.set:
		var x := {"p": p, "r": Motore.rango(p), "su": S.su.has(p), "riv": int(S.riv.get(str(p), -1)), "ucciso": p == S.ucciso and S.fase == "turni",
			"derubato": p == S.derubato, "stregato": p == S.stregato, "minaccia": S.minacce.has(str(p)), "mandato": S.mandati.has(str(p)), "ora": p == tc_p}
		v.set.append(x)
	for i in S.g.size():
		var g: Dictionary = S.g[i]
		var riv := []
		for p in g.pers:
			if S.riv.has(str(p)) or S.fine:
				riv.append(p)
		v.g.append({"nome": g.nome, "uid": g.uid, "ia": g.ia, "col": g.col, "volto": g.volto, "oro": g.oro, "nmano": g.mano.size(),
			"citta": g.citta, "museo": g.museo.size(), "npers": g.pers.size(), "riv": riv, "visti": m.dimensione(i), "punti": _punti_visibili(m, i),
			"mano": g.mano if S.fine else []})
		if not g.ia:
			var u: String = g.uid if g.uid != "" else "io"
			var x := {"i": i, "mano": g.mano, "pers": g.pers, "pend": S.pend if S.pend != null and S.pend.i == i else null, "priv": S.priv.get(str(i), {})}
			v.mani[u] = x
	if S.fine:
		v.punti = S.punti
		v.classifica = S.classifica
		v.storia = S.storia
	# durante la scelta, chi sceglie vede i personaggi scartati coperti? No: solo il numero
	v.giu = S.giu.size()
	return v

static func _punti_visibili(m: Motore, i: int) -> int:
	var t := 0
	for c in m.S.g[i].citta:
		t += m.valore(c)
	return t

static func _cosa(d: Dictionary) -> String:
	match str(d.scopo):
		"scelta": return "sceglie un personaggio"
		"scarto": return "scarta un personaggio coperto"
		"teatro", "teatro2": return "decide se usare il Teatro"
		"azione": return "gioca il suo turno"
		"risorse": return "raccoglie le risorse"
		"tieni": return "sceglie quale carta tenere"
		"riscatto": return "decide se pagare il riscatto"
		"svela_minaccia": return "decide se rivelare la minaccia"
		"svela_mandato": return "decide se rivelare il mandato"
		"assassina": return "sceglie chi assassinare"
		"strega": return "sceglie chi stregare"
		"deruba": return "sceglie chi derubare"
	return "sta decidendo"
