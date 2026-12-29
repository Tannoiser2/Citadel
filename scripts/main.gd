extends Control
## Copertina, menu, partita, giocatori IA, rete, tutorial e finestre.

const NOMI_IA := ["Ginevra", "Baldovino", "Ser Ferrante", "Donna Isotta", "Mastro Elia", "Brunilde", "Guelfo", "Conte Ulrico", "Fra Cipolla", "Madonna Lisa"]

var rete: Rete
var tav: Tavolo
var sfondo: TextureRect
var strato: Control
var avvisi: Control
var suoni := {}
var modo := ""                 # ia, tv, online, ospite, tutorial
var m: Motore
var io := -1
var v := {}
var mia := {}
var scelte := {"ia": 3, "liv": 2, "nome": "Forestiero", "audio": true, "svelta": false, "volto": 0, "pers_modo": "base", "pers": {}, "rango9": false, "speciali": "base"}
var posti := []
var url_stanza := ""
var errore := ""
var schermata := "copertina"
var finestra := ""
var guida: Guida
var salvata := ""
var codice_partita := ""
var cons := {}
var consigli := {}
var inviata := -1
var _num := -1
var _pausa := 0.0
var _pubblica := 0.0
var _salva := 0.0
var _remoto := 0.0
var _log_visto := 0
var _finale_visto := false
var _pag := 0
var _replay := -1
var _replay_t := 0.0

func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.tema()
	Motore.carica()
	sfondo = TextureRect.new()
	sfondo.texture = UI.img("tavolo.webp")
	sfondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sfondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sfondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sfondo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sfondo)
	tav = Tavolo.new()
	add_child(tav)
	tav.opzione.connect(_invia)
	tav.lente.connect(_lente)
	tav.comando.connect(_comando)
	strato = Control.new()
	strato.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(strato)
	avvisi = Control.new()
	avvisi.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	avvisi.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(avvisi)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento)
	for n in ["carta", "tocca", "moneta", "turno", "fine", "chiama"]:
		var p := "res://assets/suoni/%s.wav" % n
		if ResourceLoader.exists(p):
			var a := AudioStreamPlayer.new()
			a.stream = load(p)
			a.volume_db = -10
			add_child(a)
			suoni[n] = a
	var t := rete.carica("citadels_scelte")
	var j: Variant = JSON.parse_string(t) if t != "" else null
	if j is Dictionary:
		scelte.merge(Motore.intero(j), true)
	salvata = rete.carica("citadels_partita")
	resized.connect(_ridisegna)
	var q := rete.parametri()
	if q.has("s"):
		modo = "ospite"
		_entra(str(q.s))
	else:
		_copertina()

func suona(n: String) -> void:
	if scelte.audio and suoni.has(n):
		suoni[n].play()
func _dim() -> Vector2:
	return get_viewport_rect().size
func _ridisegna() -> void:
	match schermata:
		"copertina": _copertina()
		"menu": _menu()
		"prepara": _prepara(modo)
		"stanza": _stanza()
		"gioco":
			_mostra()
			if finestra != "":
				_apri(finestra)

# ---------------------------------------------------------------- copertina e menu

func _pagina() -> Control:
	UI.svuota(strato)
	finestra = ""
	tav.visible = false
	var c := Control.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	return c

func _copertina() -> void:
	schermata = "copertina"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var im := UI.quadro(UI.img("copertina.webp"), Vector2(W, H), true)
	c.add_child(im)
	var lw := minf(W * .62, 1100.0)
	var lo := UI.quadro(UI.img("logo.webp"), Vector2(lw, lw * .3))
	lo.position = Vector2((W - lw) / 2, H * .08)
	c.add_child(lo)
	var sott := UI.titolo("Costruisci la città più splendida del regno", int(clampf(W * .02, 20, 38)), UI.CARTA)
	sott.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sott.add_theme_color_override("font_outline_color", Color(0, 0, 0, .9))
	sott.add_theme_constant_override("outline_size", 10)
	UI.metti(c, sott, Rect2(0, H * .08 + lw * .3, W, 60))
	var b := UI.bottone("Entra in città", _menu, 420, 36)
	UI.metti(c, b, Rect2((W - 420) / 2, H * .78, 420, 84))
	b.grab_focus()
	var cr := UI.testo("Un gioco di Bruno Faidutti", 22, UI.CARTA, UI.font_corsivo)
	cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr.add_theme_color_override("font_outline_color", Color(0, 0, 0, .9))
	cr.add_theme_constant_override("outline_size", 8)
	UI.metti(c, cr, Rect2(0, H - 50, W, 40))
	# un tocco ovunque porta al menu
	im.mouse_filter = MOUSE_FILTER_STOP
	im.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_menu())

func _menu() -> void:
	schermata = "menu"
	m = null
	guida = null
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var sw := W * .5
	var im := UI.quadro(UI.img("copertina.webp"), Vector2(sw, H), true)
	im.clip_contents = true
	c.add_child(im)
	var bordo := UI.pannello(UI.riquadro(UI.ORO_SCURO))
	UI.metti(c, bordo, Rect2(sw, 0, 6, H))
	var lw := minf(sw * .9, 700.0)
	var lo := UI.quadro(UI.img("logo.webp"), Vector2(lw, lw * .3))
	lo.position = Vector2((sw - lw) / 2, H * .05)
	c.add_child(lo)
	var x := sw + W * .04
	var w := W - x - W * .035
	var B := []
	if salvata != "":
		B.append(["Riprendi la partita", "Continua da dove eri rimasto", func(): _riprendi(salvata)])
	B.append(["Tutorial guidato", "Impara giocando, un turno alla volta", _avvia_tutorial])
	B.append(["Gioca su questo dispositivo", "Scegli i posti: umani, IA di varia forza, anche solo IA", func(): _prepara("ia")])
	B.append(["Tavolo sulla TV", "Lo schermo è il tavolo, si gioca dai telefoni col QR code", func(): _prepara("tv")])
	B.append(["Partita online", "Apri una stanza e invita gli amici", func(): _prepara("online")])
	B.append(["Entra in una stanza", "Con il codice di 4 lettere", _chiedi_stanza])
	B.append(["Riprendi con il codice", "Da un altro dispositivo, con 6 lettere", _chiedi_codice])
	B.append(["Regolamento illustrato", "Tutte le regole, i personaggi e i quartieri", func(): _apri("regole")])
	var y := H * .06
	var h := minf(118.0, (H - y - 70) / B.size())
	var primo: Button = null
	for b in B:
		var n := UI.bottone_carta("", b[2], w, 28)
		UI.metti(c, n, Rect2(x, y, w, h - 12))
		if primo == null:
			primo = n
		var hh := h - 12
		UI.metti(n, UI.adatta(b[0], w - 50, int(hh * .40), UI.ROSSO, UI.font_titoli), Rect2(26, hh * .06, w - 50, hh * .52))
		UI.metti(n, UI.adatta(b[1], w - 50, int(hh * .27), UI.GRIGIO, UI.font_corsivo), Rect2(26, hh * .56, w - 50, hh * .36))
		y += h
	var au := UI.testo(errore if errore != "" else "Citadels di Bruno Faidutti, edizione 2016 con tutti i personaggi e i quartieri", 20, UI.ROSSO if errore != "" else UI.CARTA, UI.font_corsivo)
	au.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	au.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.metti(c, au, Rect2(x, H - 62, w, 54))
	errore = ""
	primo.grab_focus()

func _prepara(q: String) -> void:
	if q == "ia":
		_prepara_posti()
		return
	modo = q
	schermata = "prepara"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var mx := W * .05
	UI.metti(c, UI.nastro({"ia": "Gioca contro la IA", "tv": "Tavolo sulla TV", "online": "Partita online"}[q], Rect2(mx, 24, 760, 76), 40), Rect2(mx, 24, 760, 76))
	var pw := W - mx * 2
	var p := UI.pannello(UI.foglio(16, 0))
	var y0 := 120.0
	var hp := H - y0 - 130
	UI.metti(c, p, Rect2(mx, y0, pw, hp))
	var R := []
	if q == "ia":
		R.append(["Quanti avversari?", "ia"])
	R.append(["Quanto sono bravi i giocatori artificiali?", "liv"])
	if q != "tv":
		R.append(["Come ti chiami?", "nome"])
		R.append(["Il tuo stemma", "volto"])
	R.append(["Personaggi", "pers"])
	R.append(["Quartieri speciali (14 nel mazzo)", "spec"])
	var rh := minf(hp / R.size(), 150.0)
	var yy := (hp - rh * R.size()) / 2
	for z in R:
		UI.metti(p, UI.titolo(z[0], 28, UI.ROSSO), Rect2(36, yy + 4, pw - 72, 40))
		var by := yy + 48
		var bh := minf(64.0, rh - 58)
		match z[1]:
			"ia":
				for k in range(1, 8):
					UI.metti(p, UI.bottone_carta(str(k), func():
						scelte.ia = k
						_prepara(modo), 80, 30, scelte.ia == k), Rect2(36 + (k - 1) * 92, by, 80, bh))
			"liv":
				var D := ["Facile", "Normale", "Esperto"]
				for k in 3:
					UI.metti(p, UI.bottone_carta(D[k], func():
						scelte.liv = k + 1
						_prepara(modo), 200, 28, scelte.liv == k + 1), Rect2(36 + k * 216, by, 200, bh))
			"nome":
				var e := _campo("Il tuo nome", scelte.nome, 14, 30)
				e.text_changed.connect(func(t): scelte.nome = t)
				UI.metti(p, e, Rect2(36, by, minf(520, pw - 72), bh))
			"volto":
				for k in 8:
					var b := Button.new()
					for s in ["normal", "hover", "pressed", "focus"]:
						b.add_theme_stylebox_override(s, UI.riquadro(Color(UI.ROSSO, .25) if scelte.volto == k else Color(0, 0, 0, 0), UI.ROSSO if scelte.volto == k else Color(0, 0, 0, 0), 3, 10, 0))
					b.pressed.connect(func():
						scelte.volto = k
						_prepara(modo))
					UI.metti(p, b, Rect2(36 + k * (bh + 16), by - 4, bh + 8, bh + 8))
					var s := UI.quadro(UI.stemma(k), Vector2(bh, bh))
					s.position = Vector2(4, 4)
					b.add_child(s)
			"pers":
				var D := [["Classici", "base"], ["A caso", "caso"], ["Li scelgo io", "scelti"]]
				for k in 3:
					UI.metti(p, UI.bottone_carta(D[k][0], func():
						scelte.pers_modo = D[k][1]
						if D[k][1] == "scelti":
							_apri("personaggi")
						else:
							_prepara(modo), 230, 26, scelte.pers_modo == D[k][1]), Rect2(36 + k * 246, by, 230, bh))
				var r9 := UI.bottone_carta("Rango 9: %s" % ("sì" if scelte.rango9 else "no"), func():
					scelte.rango9 = not scelte.rango9
					_prepara(modo), 230, 24, scelte.rango9)
				r9.tooltip_text = "Il rango 9 (Regina, Artista o Esattore) è obbligatorio con 3 e 8 giocatori, facoltativo da 4 a 7"
				UI.metti(p, r9, Rect2(36 + 3 * 246 + 20, by, 230, bh))
			"spec":
				var D := [["Quelli del gioco base", "base"], ["14 a caso fra i 30", "caso"]]
				for k in 2:
					UI.metti(p, UI.bottone_carta(D[k][0], func():
						scelte.speciali = D[k][1]
						_prepara(modo), 320, 26, scelte.speciali == D[k][1]), Rect2(36 + k * 336, by, 320, bh))
		yy += rh
	# a destra i personaggi della partita
	var px0 := 36 + 3 * 246 + 270.0
	var aw := pw - px0 - 30
	if aw > 300:
		var n: int = scelte.ia + 1 if q == "ia" else 5
		var ids: Array = _set_personaggi(n) if scelte.pers_modo != "caso" else []
		UI.metti(p, UI.titolo("I personaggi" if not ids.is_empty() else "Personaggi a sorpresa", 26, UI.ROSSO), Rect2(px0, 20, aw, 40))
		var cols := 3
		var gw := minf(aw / cols - 14, (hp - 90) / 3 * .84)
		var gh := gw / .84
		for k in 9:
			var r := Rect2(px0 + (k % cols) * (gw + 14), 70 + (k / cols) * (gh + 10), gw, gh)
			if k < ids.size():
				var cc := Carta.crea(UI.gettone(Motore.PI[ids[k]]), r)
				cc.raggio = .12
				var pi: int = Motore.PI[ids[k]]
				cc.lente.connect(func(): _lente("p", pi))
				p.add_child(cc)
			elif ids.is_empty() or k == 8:
				var dq := UI.quadro(UI.dorso_p(), r.size)
				dq.position = r.position
				dq.modulate.a = .35 if not ids.is_empty() else 1.0
				p.add_child(dq)
	var by := H - 104
	UI.metti(c, UI.bottone_carta("Indietro", _menu, 220, 28), Rect2(mx, by, 220, 76))
	var g := UI.bottone("Si comincia" if q == "ia" else "Apri la stanza", func(): _comincia(), 380, 34)
	UI.metti(c, g, Rect2(W - mx - 380, by, 380, 76))
	g.grab_focus()

## I posti al tavolo su questo dispositivo: nome e tipo (Umano, IA con la sua forza, Nessuno)
const TIPI_POSTO := [["Umano", "umano", 0], ["IA facile", "ia", 1], ["IA normale", "ia", 2], ["IA esperta", "ia", 3], ["Nessuno", "nessuno", 0]]

func _posti_predefiniti() -> Array:
	var L := []
	var nomi := NOMI_IA.duplicate()
	for k in 8:
		if k == 0:
			L.append({"nome": scelte.nome, "tipo": "umano", "liv": 2, "volto": scelte.volto})
		else:
			L.append({"nome": nomi[k - 1], "tipo": "ia" if k <= scelte.ia else "nessuno", "liv": scelte.liv, "volto": (scelte.volto + k) % 8})
	return L

func _prepara_posti() -> void:
	modo = "ia"
	schermata = "prepara"
	if not scelte.has("posti") or scelte.posti.size() != 8:
		scelte.posti = _posti_predefiniti()
	var P: Array = scelte.posti
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var mx := W * .04
	UI.metti(c, UI.nastro("Gioca su questo dispositivo", Rect2(mx, 20, 820, 72), 38), Rect2(mx, 20, 820, 72))
	var pw := W - mx * 2
	var p := UI.pannello(UI.foglio(16, 0))
	var y0 := 108.0
	var hp := H - y0 - 124
	UI.metti(c, p, Rect2(mx, y0, pw, hp))
	# a sinistra i posti, a destra personaggi e quartieri
	var lw := minf(pw * .66, 1240.0)
	UI.metti(p, UI.titolo("I posti al tavolo", 30, UI.ROSSO), Rect2(28, 12, lw - 56, 44))
	var attivi := P.filter(func(x): return x.tipo != "nessuno").size()
	var umani := P.filter(func(x): return x.tipo == "umano").size()
	var nota := "%d giocatori" % attivi
	if attivi < 2:
		nota = "Servono almeno 2 giocatori"
	elif umani == 0:
		nota += ": partita di sole IA, tu guardi"
	elif umani > 1:
		nota += ": %d umani si passano il dispositivo" % umani
	UI.metti(p, UI.adatta(nota, lw * .55, 22, UI.ROSSO if attivi < 2 else UI.GRIGIO, UI.font_corsivo), Rect2(lw * .42, 18, lw * .55, 36))
	var rh := minf(96.0, (hp - 76) / 8.0)
	var bh := rh - 14
	var nw := clampf(lw * .24, 180, 300)
	var tx := 28 + bh + 12 + nw + 14
	var tw := (lw - tx - 20) / 5.0 - 8
	for k in 8:
		var x: Dictionary = P[k]
		var y := 64 + k * rh
		var vuoto: bool = x.tipo == "nessuno"
		# stemma: toccandolo cambia
		var sb := Button.new()
		for st in ["normal", "hover", "pressed", "focus"]:
			sb.add_theme_stylebox_override(st, UI.riquadro(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 8, 0))
		sb.tooltip_text = "Cambia stemma"
		sb.pressed.connect(func():
			var usati := P.map(func(z): return int(z.volto))
			var nv := (int(x.volto) + 1) % 8
			while usati.has(nv) and nv != int(x.volto):
				nv = (nv + 1) % 8
			x.volto = nv
			_prepara_posti())
		UI.metti(p, sb, Rect2(28, y, bh, bh))
		var si := UI.quadro(UI.stemma(int(x.volto)), Vector2(bh, bh))
		si.modulate.a = .35 if vuoto else 1.0
		sb.add_child(si)
		var e := _campo("Nome", x.nome, 14, int(clampf(bh * .42, 18, 28)))
		e.editable = not vuoto
		e.text_changed.connect(func(t): x.nome = t)
		UI.metti(p, e, Rect2(28 + bh + 12, y, nw, bh))
		for j in 5:
			var T: Array = TIPI_POSTO[j]
			var acceso: bool = x.tipo == T[1] and (T[1] != "ia" or int(x.liv) == T[2])
			var b := UI.bottone_carta(T[0], func():
				x.tipo = T[1]
				if T[1] == "ia":
					x.liv = T[2]
				_prepara_posti(), tw, int(clampf(bh * .34, 15, 22)), acceso)
			UI.metti(p, b, Rect2(tx + j * (tw + 8), y, tw, bh))
	# a destra
	var rx := lw + 10
	var rw := pw - rx - 24
	var yy := 12.0
	UI.metti(p, UI.titolo("Personaggi", 28, UI.ROSSO), Rect2(rx, yy, rw, 40))
	yy += 46
	var D := [["Classici", "base"], ["A caso", "caso"], ["Li scelgo io", "scelti"]]
	var bw := (rw - 16) / 3
	for k in 3:
		UI.metti(p, UI.bottone_carta(D[k][0], func():
			scelte.pers_modo = D[k][1]
			if D[k][1] == "scelti":
				_apri("personaggi")
			else:
				_prepara_posti(), bw, 20, scelte.pers_modo == D[k][1]), Rect2(rx + k * (bw + 8), yy, bw, 54))
	yy += 62
	var r9 := UI.bottone_carta("Rango 9: %s" % ("sì" if scelte.rango9 else "no"), func():
		scelte.rango9 = not scelte.rango9
		_prepara_posti(), rw, 20, scelte.rango9)
	r9.tooltip_text = "Il rango 9 è obbligatorio con 3 e 8 giocatori, facoltativo da 4 a 7"
	UI.metti(p, r9, Rect2(rx, yy, rw, 50))
	yy += 64
	UI.metti(p, UI.titolo("Quartieri speciali", 28, UI.ROSSO), Rect2(rx, yy, rw, 40))
	yy += 46
	var D2 := [["Gioco base", "base"], ["14 a caso fra i 30", "caso"]]
	var bw2 := (rw - 8) / 2
	for k in 2:
		UI.metti(p, UI.bottone_carta(D2[k][0], func():
			scelte.speciali = D2[k][1]
			_prepara_posti(), bw2, 20, scelte.speciali == D2[k][1]), Rect2(rx + k * (bw2 + 8), yy, bw2, 54))
	yy += 72
	var ids: Array = _set_personaggi(maxi(2, attivi)) if scelte.pers_modo != "caso" else []
	var cols := 5
	var gw := minf((rw - (cols - 1) * 8) / cols, (hp - yy - 20) / 2 * .84)
	for k in 10:
		var r := Rect2(rx + (k % cols) * (gw + 8), yy + (k / cols) * (gw / .84 + 8), gw, gw / .84)
		if k < ids.size():
			var pi: int = Motore.PI[ids[k]]
			var cc := Carta.crea(UI.gettone(pi), r)
			cc.raggio = .12
			cc.lente.connect(func(): _lente("p", pi))
			p.add_child(cc)
		elif ids.is_empty() and k < 9:
			var dq := UI.quadro(UI.dorso_p(), r.size)
			dq.position = r.position
			p.add_child(dq)
	var by := H - 100
	UI.metti(c, UI.bottone_carta("Indietro", func():
		_salva_scelte()
		_menu(), 220, 28), Rect2(mx, by, 220, 76))
	UI.metti(c, UI.bottone_carta("Posti come all'inizio", func():
		scelte.posti = _posti_predefiniti()
		_prepara_posti(), 340, 24), Rect2(mx + 240, by, 340, 76))
	var g := UI.bottone("Si comincia", func(): _comincia(), 380, 34)
	g.disabled = attivi < 2
	UI.metti(c, g, Rect2(W - mx - 380, by, 380, 76))

func _campo(ph: String, t: String, n: int, px: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.max_length = n
	e.placeholder_text = ph
	e.add_theme_font_override("font", UI.font_medio)
	e.add_theme_font_size_override("font_size", px)
	e.add_theme_color_override("font_color", UI.INCHIOSTRO)
	e.add_theme_color_override("caret_color", UI.ROSSO)
	e.add_theme_color_override("font_placeholder_color", Color(UI.GRIGIO, .5))
	e.add_theme_stylebox_override("normal", UI.riquadro(Color(1, .98, .92), UI.INCHIOSTRO, 3, 10, 10))
	e.add_theme_stylebox_override("focus", UI.riquadro(Color(1, .98, .92), UI.ROSSO, 4, 10, 10))
	return e

func _salva_scelte() -> void:
	rete.salva("citadels_scelte", JSON.stringify(scelte))

func _comincia() -> void:
	if str(scelte.nome).strip_edges() == "":
		scelte.nome = "Forestiero"
	if modo == "ia":
		var primo_umano = scelte.posti.filter(func(x): return x.tipo == "umano")
		if not primo_umano.is_empty():
			scelte.nome = primo_umano[0].nome
			scelte.volto = int(primo_umano[0].volto)
	_salva_scelte()
	posti = []
	if modo == "ia":
		_avvia_partita()
		return
	if not rete.web:
		errore = "Stanze e telefoni funzionano nella versione web"
		_menu()
		return
	errore = ""
	url_stanza = ""
	rete.avvia("")
	_stanza()

## I personaggi della partita secondo le scelte e il numero di giocatori
func _set_personaggi(n: int) -> Array:
	var per_rango := {}
	for p in Motore.P:
		if not per_rango.has(p.rango):
			per_rango[p.rango] = []
		per_rango[p.rango].append(p.id)
	var usa9: bool = n == 3 or n == 8 or (scelte.rango9 and n >= 4)
	for tentativi in 50:
		var l := []
		for r in range(1, 10):
			if r == 9 and not usa9:
				continue
			var id := ""
			match scelte.pers_modo:
				"base":
					id = Motore.BASE[r - 1] if r < 9 else ("regina" if n >= 5 else "artista")
				"caso":
					id = per_rango[r].pick_random()
				"scelti":
					id = str(scelte.pers.get(str(r), Motore.BASE[r - 1] if r < 9 else "artista"))
			l.append(id)
		if Motore.set_valido(l, n) == "":
			return l
		if scelte.pers_modo == "scelti":
			# si corregge da soli quello che le regole non permettono
			if n == 2 and l[3] == "imperatore":
				scelte.pers["4"] = "re"
			if n < 5 and l.size() > 8 and l[8] == "regina":
				scelte.pers["9"] = "artista"
	var b := Motore.BASE.duplicate()
	if usa9:
		b.append("regina" if n >= 5 else "artista")
	return b

func _speciali() -> Array:
	if scelte.speciali == "base":
		return Motore.SPECIALI_BASE
	var l := Motore.Q.filter(func(q): return q.tipo == 4).map(func(q): return q.id)
	l.shuffle()
	return l.slice(0, 14)

# ---------------------------------------------------------------- stanza

func _stanza() -> void:
	schermata = "stanza"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	if modo == "ospite":
		var p := UI.pannello(UI.foglio(20, 0))
		UI.metti(c, p, Rect2(W / 2 - 500, H / 2 - 150, 1000, 300))
		var t := UI.titolo("Stanza %s" % rete.codice if rete.codice != "" else "Mi collego...", 64, UI.ROSSO)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(p, t, Rect2(20, 40, 960, 90))
		var l := UI.testo(errore if errore != "" else "Si comincia quando chi ospita dà il via", 30, UI.ROSSO if errore != "" else UI.INCHIOSTRO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(p, l, Rect2(20, 160, 960, 60))
		UI.metti(c, UI.bottone_carta("Esci", func():
			rete.chiudi()
			_menu(), 200, 28), Rect2(30, H - 100, 200, 70))
		return
	var mx := W * .05
	var lato := minf(H - 400, W * .3)
	var fp := UI.pannello(UI.riquadro(Color.WHITE, UI.ORO, 4, 14, 0))
	UI.metti(c, fp, Rect2(mx, 140, lato, lato))
	var q := QR.new()
	q.dati = rete.qr(url_stanza) if url_stanza != "" else ""
	UI.metti(c, q, Rect2(mx + 12, 152, lato - 24, lato - 24))
	var co := UI.titolo(" ".join(rete.codice.split("")) if rete.codice != "" else "...", 92, UI.ORO)
	co.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(c, co, Rect2(mx, 150 + lato, lato, 110))
	UI.metti(c, UI.paragrafo("Inquadra il codice col telefono, oppure apri il gioco e scrivi le 4 lettere.", lato, 24, UI.CARTA), Rect2(mx, 262 + lato, lato, 80))
	UI.metti(c, UI.nastro("Stanza aperta", Rect2(mx, 40, lato, 70), 36), Rect2(mx, 40, lato, 70))
	var x := mx + lato + W * .05
	var w := W - x - mx
	UI.metti(c, UI.nastro("Chi siede al tavolo?", Rect2(x, 40, minf(w, 700), 70), 36), Rect2(x, 40, minf(w, 700), 70))
	var L := _giocatori_stanza()
	var rh := minf(84.0, (H - 340) / 8)
	for k in 8:
		var pieno := k < L.size()
		var p := UI.pannello(UI.foglio(12, 0) if pieno else UI.riquadro(Color(UI.CARTA, .18), Color(UI.CARTA, .3), 2, 12, 0))
		UI.metti(c, p, Rect2(x, 130 + k * rh, w, rh - 8))
		if pieno:
			var s := UI.quadro(UI.stemma(int(L[k].get("volto", k))), Vector2(rh - 18, rh - 18))
			s.position = Vector2(10, 5)
			p.add_child(s)
		UI.metti(p, UI.titolo(L[k].nome if pieno else "Posto libero", int(rh * .36), UI.INCHIOSTRO if pieno else Color(UI.CARTA, .45)), Rect2(rh + 4, 0, w - rh - 380, rh - 10))
		if pieno and L[k].get("ia", false):
			UI.metti(p, UI.bottone_carta("Togli", func():
				posti.erase(L[k])
				_stanza(), 120, 22), Rect2(w - 136, 8, 120, rh - 26))
			# la forza di ogni giocatore IA, toccando cambia
			var lv := int(L[k].get("liv", scelte.liv))
			UI.metti(p, UI.bottone_carta("IA " + ["facile", "normale", "esperta"][clampi(lv, 1, 3) - 1], func():
				L[k].liv = lv % 3 + 1
				_stanza(), 200, 22, true), Rect2(w - 350, 8, 200, rh - 26))
	var y := 130 + 8 * rh + 6
	var ba := UI.bottone_carta("Aggiungi un giocatore IA", func():
		if _giocatori_stanza().size() < 8:
			var n := _volto_libero()
			posti.append({"uid": "", "nome": NOMI_IA[n], "ia": true, "volto": n, "liv": scelte.liv})
			_stanza(), 420, 26)
	ba.disabled = L.size() >= 8
	UI.metti(c, ba, Rect2(x, H - 104, 420, 76))
	var g := UI.bottone("Si comincia", _avvia_partita, 360, 34)
	g.disabled = L.size() < 2 or rete.codice == ""
	UI.metti(c, g, Rect2(W - mx - 360, H - 104, 360, 76))
	UI.metti(c, UI.bottone_carta("Chiudi", func():
		rete.chiudi()
		_menu(), 180, 26), Rect2(x + 440, H - 104, 180, 76))
	if errore != "":
		UI.metti(c, UI.testo(errore, 24, UI.ROSSO), Rect2(x, H - 146, w, 36))
	(g if not g.disabled else ba).grab_focus()

func _volto_libero() -> int:
	var usati := _giocatori_stanza().map(func(p): return int(p.get("volto", -1)))
	for k in 8:
		if not usati.has(k):
			return k
	return randi() % 8

func _giocatori_stanza() -> Array:
	var L := []
	if modo == "online":
		L.append({"uid": "io", "nome": scelte.nome, "volto": scelte.volto})
	return L + posti

func _avvia_partita() -> void:
	var gg := []
	if modo == "ia":
		if not scelte.has("posti") or scelte.posti.size() != _posti_predefiniti().size():
			scelte.posti = _posti_predefiniti()
		var nu := 0
		for x in scelte.posti:
			if x.tipo == "nessuno":
				continue
			var nome: String = str(x.nome).strip_edges()
			if nome == "":
				nome = "Giocatore %d" % (gg.size() + 1)
			if x.tipo == "umano":
				gg.append({"uid": "io" if nu == 0 else "io%d" % (nu + 1), "nome": nome, "col": int(x.volto), "volto": int(x.volto)})
				nu += 1
			else:
				gg.append({"nome": nome, "ia": true, "liv": int(x.liv), "col": int(x.volto), "volto": int(x.volto)})
	else:
		for p in _giocatori_stanza():
			var vo := int(p.get("volto", gg.size()))
			gg.append({"uid": p.uid, "nome": p.nome, "ia": p.get("ia", false), "liv": int(p.get("liv", scelte.liv)), "col": vo, "volto": vo})
	guida = null
	m = Motore.new()
	m.nuova(gg, {"pers": _set_personaggi(gg.size()), "speciali": _speciali()})
	_nuovo_codice()
	_entra_gioco()

func _avvia_tutorial() -> void:
	modo = "tutorial"
	guida = Guida.new()
	m = Motore.new()
	m.nuova(guida.giocatori(scelte.nome, scelte.volto), guida.opzioni())
	_nuovo_codice()
	_entra_gioco()

func _nuovo_codice() -> void:
	codice_partita = ""
	for k in 6:
		codice_partita += "ABCDEFGHJKLMNPQRSTUVWXYZ"[randi() % 24]

func _entra_gioco() -> void:
	_confermato = ""
	_sipario_per = ""
	schermata = "gioco"
	finestra = ""
	UI.svuota(strato)
	tav.visible = true
	cons = {}
	consigli = {}
	_pausa = 1.0
	_num = -1
	inviata = -1
	_log_visto = m.S.log.size() if m != null else 0
	_finale_visto = false
	_cambiato()

# ---------------------------------------------------------------- partita

func _cambiato() -> void:
	v = Vista.fai(m)
	for u in consigli:
		if v.mani.has(u) and v.mani[u].pend != null and v.mani[u].pend.nd == consigli[u].nd:
			v.mani[u].cons = consigli[u]
	_pubblica = .1
	_salva = .6
	_aggiorna()

var _confermato := ""
var _sipario_per := ""

func _aggiorna() -> void:
	var chiave := "io" if modo in ["online", "tutorial"] else (rete.uid if modo == "ospite" else "-")
	if modo == "ia":
		chiave = _chiave_locale()
	mia = v.mani.get(chiave, {})
	io = int(mia.get("i", -1))
	var nd: int = int(mia.pend.nd) if mia.get("pend") != null else -1
	if nd != _num:
		cons = {}
		_num = nd
		if nd >= 0:
			suona("turno")
	_annunci()
	_mostra()
	if v.fine and not _finale_visto:
		_finale_visto = true
		suona("fine")
		var t := get_tree().create_timer(1.6)
		t.timeout.connect(func():
			if schermata == "gioco" and v.get("fine", false):
				_apri("finale"))

## Su questo dispositivo possono giocare più umani (si passano il dispositivo) o nessuno (solo IA)
func _chiave_locale() -> String:
	var locali := []
	for u in v.mani:
		if str(u).begins_with("io"):
			locali.append(u)
	if locali.is_empty():
		return "-"
	if locali.size() == 1:
		return locali[0]
	var chi: int = v.get("chi", -1)
	var tocca := ""
	if chi >= 0 and locali.has(v.g[chi].uid):
		tocca = v.g[chi].uid
	if v.fine:
		return _confermato if _confermato != "" else locali[0]
	if tocca == "":
		# tocca a una IA: nessuna mano in vista, così nessuno sbircia
		return "-"
	if tocca != _confermato:
		if _sipario_per != tocca:
			_sipario_per = tocca
			_sipario.call_deferred(v.g[chi].nome, tocca)
		return "-"
	return tocca

func _sipario(nome: String, u: String) -> void:
	if schermata != "gioco" or _confermato == u:
		return
	finestra = "sipario"
	var c := _velo()
	c.color = Color(0.08, 0.05, 0.03, .97)
	var W := _dim().x
	var H := _dim().y
	var p := _foglio(c, Rect2(W / 2 - 480, H / 2 - 220, 960, 440))
	var t := UI.titolo("Tocca a %s" % nome, 56, UI.ROSSO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, t, Rect2(20, 40, 920, 90))
	var l := UI.paragrafo("Passa il dispositivo a %s. Le sue carte e i suoi personaggi compariranno quando tocca il pulsante." % nome, 820, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(p, l, Rect2(70, 150, 820, 120))
	var b := UI.bottone("Sono %s: mostra le mie carte" % nome, func():
		_confermato = u
		finestra = ""
		UI.svuota(strato)
		_aggiorna(), 700, 30)
	UI.metti(p, b, Rect2(130, 300, 700, 90))
	b.grab_focus()

func _mostra() -> void:
	if schermata != "gioco":
		return
	var c := {"tv": modo == "tv", "attesa": _num >= 0 and _num == inviata, "cons": cons}
	if guida != null and not v.fine:
		c.guida = guida.per_tavolo(m, mia.get("pend"))
		var gm := guida.mossa(mia.get("pend"))
		if not gm.is_empty() and cons.is_empty():
			c.cons = {"r": gm, "t": ""}
	tav.mostra(v, io, mia, c)

## Le righe nuove del diario compaiono un momento in alto, ben leggibili da lontano
func _annunci() -> void:
	var L: Array = v.get("log", [])
	var tot: int = L.size()
	if modo != "ospite" and m != null:
		tot = m.S.log.size()
	var nuove := []
	if tot > _log_visto:
		var quante := mini(tot - _log_visto, L.size())
		nuove = L.slice(L.size() - quante)
	_log_visto = tot
	for r in nuove:
		var t: String = r[1]
		if t.begins_with("Si chiama") or t.find("uccide") >= 0 or t.find("ruba") >= 0 or t.find("distrugge") >= 0 or t.find("costruisce") >= 0 or t.begins_with("—") or t.find("completa") >= 0 or t.find("corona") >= 0:
			_avviso(t)
			if t.begins_with("Si chiama"):
				suona("chiama")
			elif t.find("costruisce") >= 0:
				suona("carta")

var _coda_avvisi := []
func _avviso(t: String) -> void:
	# niente avvisi sopra le finestre o sopra una decisione da prendere
	var d: Variant = mia.get("pend")
	if finestra != "" or schermata != "gioco" or (d != null and str(d.scopo) not in ["azione", "risorse"] and modo != "tv"):
		_coda_avvisi = []
		UI.svuota(avvisi)
		return
	_coda_avvisi.append(t)
	if _coda_avvisi.size() > 2:
		_coda_avvisi.pop_front()
	_disegna_avvisi()

func _disegna_avvisi() -> void:
	UI.svuota(avvisi)
	var W := _dim().x
	var y := _dim().y * .40
	for k in _coda_avvisi.size():
		var t: String = _coda_avvisi[k]
		var w := minf(UI.font_medio.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 60, W * .8)
		var p := UI.pannello(UI.legno(12, 6, .94))
		UI.metti(avvisi, p, Rect2((W - w) / 2, y, w, 52))
		var l := UI.adatta(t, w - 40, 28, UI.CARTA)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.metti(p, l, Rect2(20, 0, w - 40, 52))
		y += 58
		var tw := p.create_tween()
		tw.tween_interval(2.6 + k * .4)
		tw.tween_property(p, "modulate:a", 0.0, .6)
		tw.tween_callback(func():
			_coda_avvisi.erase(t))

func _invia(sc: Array) -> void:
	var d: Variant = mia.get("pend")
	if d == null or _num == inviata:
		return
	suona("tocca")
	if modo == "ospite":
		inviata = int(d.nd)
		rete.azione("a", {"nd": d.nd, "sc": sc})
		_mostra()
		return
	if m.rispondi(io, sc):
		if guida != null:
			guida.fatto(d.scopo)
		_pausa = _ritmo(1.2)
		_cambiato()

func _comando(q: String) -> void:
	match q:
		"consiglio":
			if mia.get("pend") == null:
				return
			if modo == "ospite":
				rete.azione("cons", {})
				return
			cons = IA.consiglio(m, io)
			_mostra()
		"guida":
			if guida != null:
				guida.avanti()
				_mostra()
		"esci_guida":
			guida = null
			_menu()
		_:
			_apri(q)

func _ritmo(s: float) -> float:
	return s * (.4 if scelte.svelta else 1.0)

func _process(dt: float) -> void:
	if _replay >= 0:
		_replay_t -= dt
		if _replay_t <= 0:
			_replay_t = .75
			_replay += 1
			if finestra == "replay":
				_finestra_replay()
	if m == null or schermata != "gioco" or modo == "ospite":
		return
	if _pubblica > 0:
		_pubblica -= dt
		if _pubblica <= 0 and modo in ["tv", "online"]:
			rete.stato(v)
	if _salva > 0:
		_salva -= dt
		if _salva <= 0:
			_scrivi_salvataggio()
	if _remoto > 0:
		_remoto -= dt
		if _remoto <= 0 and rete.web and salvata != "":
			rete.salva_campionato(codice_partita, salvata)
	if m.S.fine or finestra in ["regole", "menu"]:
		return
	if guida != null and guida.ferma(m):
		return
	_pausa -= dt
	if _pausa > 0:
		return
	var d: Variant = m.S.pend
	if d == null:
		return
	var i: int = d.i
	if not m.S.g[i].ia:
		return
	var r: Array = guida.copione(m) if guida != null else []
	if r.is_empty():
		r = IA.scegli(m, i)
	if not m.rispondi(i, r):
		m.rispondi(i, IA.scegli(m, i))
	var lento: bool = str(d.scopo) in ["azione", "scelta"]
	_pausa = _ritmo(randf_range(1.1, 1.7) if lento else .8)
	_cambiato()

func _scrivi_salvataggio() -> void:
	if modo == "tutorial":
		return
	if m.S.fine:
		salvata = ""
		rete.salva("citadels_partita", "")
		return
	salvata = JSON.stringify({"S": m.S, "modo": modo, "codice": codice_partita, "stanza": rete.codice})
	rete.salva("citadels_partita", salvata)
	if _remoto <= 0:
		_remoto = 4.0

func _riprendi(j: String) -> void:
	var d: Variant = JSON.parse_string(j) if j != "" else null
	if not d is Dictionary or not d.has("S"):
		errore = "Non trovo questa partita"
		salvata = ""
		_menu()
		return
	guida = null
	m = Motore.new()
	m.S = Motore.intero(d.S)
	modo = d.modo
	codice_partita = d.codice
	if modo in ["tv", "online"] and rete.web:
		rete.avvia(d.get("stanza", ""))
	_entra_gioco()

## Il LOG completo della partita, per addestrare la IA
func _scarica_log() -> void:
	var d := {"gioco": "Citadels", "versione": 1, "data": Time.get_datetime_string_from_system(), "giocatori": m.S.g.map(func(g): return {"nome": g.nome, "ia": g.ia, "liv": g.liv}),
		"personaggi": m.S.set.map(func(p): return Motore.pid(p)), "speciali": m.S.speciali.map(func(q): return Motore.Q[q].id),
		"mosse": m.S.mosse, "diario": m.S.log, "storia": m.S.storia, "punti": m.S.punti, "classifica": m.S.classifica}
	var t := Time.get_datetime_dict_from_system()
	var nome := "citadels_log_%04d%02d%02d_%02d%02d.json" % [t.year, t.month, t.day, t.hour, t.minute]
	var dove := rete.scarica(nome, JSON.stringify(d, " "))
	if dove != "":
		_avviso("LOG salvato in " + dove)

# ---------------------------------------------------------------- rete

func _chiedi_stanza() -> void:
	_domanda("Entra in una stanza", "4 lettere", 4, func(t):
		modo = "ospite"
		_domanda("Come ti chiami?", "Il tuo nome", 14, func(nome):
			scelte.nome = nome
			_salva_scelte()
			_entra(t), scelte.nome))

func _chiedi_codice() -> void:
	_domanda("Riprendi una partita", "6 lettere", 6, func(t):
		if not rete.web:
			errore = "I codici funzionano nella versione web"
		else:
			rete.chiedi_campionato(t.to_upper())
			errore = "Cerco la partita..."
		_menu())

func _domanda(t: String, ph: String, n: int, f: Callable, gia := "") -> void:
	var c := _pagina()
	schermata = "domanda"
	var W := _dim().x
	var H := _dim().y
	var p := UI.pannello(UI.foglio(20, 0))
	UI.metti(c, p, Rect2(W / 2 - 400, H / 2 - 210, 800, 420))
	UI.metti(p, UI.titolo(t, 44, UI.ROSSO), Rect2(50, 30, 700, 70))
	var e := _campo(ph, gia, n, 52)
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if n < 10:
		e.add_theme_font_override("font", UI.font_grasso)
		e.text_changed.connect(func(x):
			var q := e.caret_column
			e.text = x.to_upper()
			e.caret_column = q)
	UI.metti(p, e, Rect2(50, 130, 700, 110))
	UI.metti(p, UI.bottone_carta("Indietro", _menu, 260, 28), Rect2(50, 294, 260, 80))
	var ok := func():
		if e.text.length() == n or (n > 10 and e.text.strip_edges() != ""):
			f.call(e.text.strip_edges())
	UI.metti(p, UI.bottone("Vai", ok, 400, 32), Rect2(350, 294, 400, 80))
	e.text_submitted.connect(func(_x): ok.call())
	e.grab_focus()

func _entra(cod: String) -> void:
	if not rete.web:
		errore = "Le stanze funzionano nella versione web"
		_menu()
		return
	errore = ""
	m = null
	rete.entra(cod, scelte.nome, scelte.volto)
	_stanza()

func _evento(e: Dictionary) -> void:
	match e.get("e", ""):
		"stanza":
			url_stanza = rete.url
			if schermata == "stanza":
				_stanza()
			elif schermata == "gioco":
				rete.stato(v)
		"dentro":
			if schermata == "stanza":
				_stanza()
		"entra":
			var u: String = e.uid
			if m != null and schermata == "gioco":
				rete.stato(v)
				return
			for p in posti:
				if p.uid == u:
					p.nome = str(e.nome).substr(0, 14)
					var vo := int(e.get("volto", -1)) if e.get("volto") != null else -1
					if vo >= 0 and not _giocatori_stanza().any(func(x): return x != p and int(x.get("volto", -1)) == vo % 8):
						p.volto = vo % 8
					_stanza()
					return
			if schermata == "stanza" and _giocatori_stanza().size() < 8:
				var vo := int(e.get("volto", -1)) if e.get("volto") != null else -1
				# due giocatori non possono avere lo stesso stemma
				if vo < 0 or _giocatori_stanza().any(func(x): return int(x.get("volto", -1)) == vo % 8):
					vo = _volto_libero()
				posti.append({"uid": u, "nome": str(e.nome).substr(0, 14), "volto": vo % 8})
				suona("moneta")
				_stanza()
		"esce":
			if schermata == "stanza":
				posti = posti.filter(func(p): return p.uid != e.uid)
				_stanza()
		"azione":
			var p: Variant = JSON.parse_string(str(e.get("p", "")))
			if m == null or not p is Dictionary or schermata != "gioco":
				return
			p = Motore.intero(p)
			if e.k == "a" and p.get("sc") is Array:
				var d: Variant = m.S.pend
				if d != null and m.S.g[d.i].uid == e.uid and e.uid != "" and d.nd == p.get("nd"):
					if m.rispondi(d.i, p.sc):
						_pausa = _ritmo(.8)
						_cambiato()
			elif e.k == "cons":
				var d: Variant = m.S.pend
				if d != null and m.S.g[d.i].uid == e.uid:
					var c := IA.consiglio(m, d.i)
					consigli[e.uid] = {"nd": d.nd, "r": c.r, "t": c.t}
					_cambiato()
			elif e.k == "posto":
				# un telefono nuovo prende il posto di un giocatore IA
				if m.S.g.any(func(g): return g.uid == e.uid) or not p.get("i") is int or p.i < 0 or p.i >= m.S.g.size():
					return
				var g: Dictionary = m.S.g[p.i]
				if g.ia:
					g.ia = false
					g.uid = e.uid
					g.nome = str(p.get("nome", g.nome)).substr(0, 14)
					_cambiato()
		"stato":
			var d: Variant = JSON.parse_string(str(e.j))
			if modo != "ospite" or not d is Dictionary:
				return
			d = Motore.intero(d)
			if d.has("attesa"):
				_stanza()
				return
			v = d
			if schermata != "gioco":
				schermata = "gioco"
				finestra = ""
				UI.svuota(strato)
				tav.visible = true
				_num = -1
				inviata = -1
				_finale_visto = false
				_log_visto = 0
			if not v.fine:
				_finale_visto = false
			var c: Variant = v.mani.get(rete.uid, {}).get("cons")
			if c is Dictionary and c.get("nd", -2) == v.mani[rete.uid].get("pend", {}).get("nd", -1) if v.mani.get(rete.uid, {}).get("pend") != null else false:
				cons = c
			_aggiorna()
		"campionato":
			if schermata == "menu":
				if e.get("dati", "") == "":
					errore = "Nessuna partita con il codice %s" % e.get("codice", "")
					_menu()
				else:
					_riprendi(e.dati)
		"errore":
			errore = str(e.get("msg", ""))
			if modo == "ospite":
				_menu()
			elif schermata == "stanza":
				errore = "Non riesco a collegarmi: " + errore
				_stanza()

# ---------------------------------------------------------------- finestre

func _chiudi_finestra() -> void:
	finestra = ""
	_replay = -1
	if schermata == "menu":
		_menu()
		return
	if schermata == "prepara":
		_prepara(modo)
		return
	UI.svuota(strato)

func _velo() -> Control:
	UI.svuota(strato)
	var c := ColorRect.new()
	c.color = Color(0, 0, 0, .72)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and finestra not in ["finale", "replay", "sipario"]:
			_chiudi_finestra())
	return c

func _apri(q: String) -> void:
	finestra = q
	_coda_avvisi = []
	UI.svuota(avvisi)
	match q:
		"regole": _regole()
		"diario": _diario()
		"menu": _menu_partita()
		"finale": _finale()
		"replay":
			_replay = 0
			_replay_t = 1.2
			_finestra_replay()
		"personaggi": _scegli_personaggi()
		"sipario":
			_sipario_per = ""
			_aggiorna()

func _foglio(c: Control, r: Rect2) -> Panel:
	var p := UI.pannello(UI.foglio(16, 0))
	p.mouse_filter = MOUSE_FILTER_STOP
	UI.metti(c, p, r)
	return p

func _menu_partita() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var stanza: bool = modo in ["tv", "online"] and url_stanza != ""
	var w := 1240.0 if stanza else 760.0
	var p := _foglio(c, Rect2((W - w) / 2, (H - 780) / 2, w, 780))
	UI.metti(p, UI.titolo("Menu", 48, UI.ROSSO), Rect2(50, 20, 500, 70))
	var B := [["Continua", _chiudi_finestra, true],
		["Suoni: %s" % ("sì" if scelte.audio else "no"), func():
			scelte.audio = not scelte.audio
			_salva_scelte()
			_apri("menu"), false],
		["Ritmo della IA: %s" % ("svelto" if scelte.svelta else "tranquillo"), func():
			scelte.svelta = not scelte.svelta
			_salva_scelte()
			_apri("menu"), false],
		["Schermo intero", func(): rete.schermo_intero(), false],
		["Torna al menu principale", func():
			if modo == "ospite" or modo in ["tv", "online"]:
				rete.chiudi()
			if modo != "ospite" and m != null and not m.S.fine:
				_scrivi_salvataggio()
			_menu(), false]]
	var y := 110.0
	for b in B:
		UI.metti(p, UI.bottone(b[0], b[1], 660, 28) if b[2] else UI.bottone_carta(b[0], b[1], 660, 26), Rect2(50, y, 660, 72))
		y += 88
	if modo in ["ia", "tv", "online"]:
		UI.metti(p, UI.testo("Per riprendere da un altro dispositivo:", 24, UI.GRIGIO), Rect2(50, y + 8, 440, 50))
		UI.metti(p, UI.titolo(codice_partita, 40, UI.ROSSO), Rect2(480, y + 4, 240, 56))
	if stanza:
		var q := QR.new()
		q.dati = rete.qr(url_stanza)
		UI.metti(p, q, Rect2(760, 110, 430, 430))
		UI.metti(p, UI.titolo("Stanza %s" % rete.codice, 44, UI.ROSSO), Rect2(760, 556, 430, 66))
		UI.metti(p, UI.paragrafo("Chi entra adesso può prendere il posto di un giocatore IA.", 430, 24), Rect2(760, 626, 430, 110))

func _diario() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var p := _foglio(c, Rect2(W * .08, 40, W * .84, H - 80))
	UI.metti(p, UI.titolo("Diario della partita", 44, UI.ROSSO), Rect2(40, 16, 800, 64))
	UI.metti(p, UI.bottone_carta("Chiudi", _chiudi_finestra, 200, 26), Rect2(W * .84 - 240, 20, 200, 60))
	# due colonne con le ultime righe: niente barre di scorrimento
	var righe := int((H - 80 - 120) / 32)
	var L: Array = v.log.slice(-righe * 2)
	var cw := (W * .84 - 100) / 2
	for q in L.size():
		var x := 40 + (q / righe) * (cw + 20)
		var y := 96 + (q % righe) * 32
		var t: String = L[q][1]
		var l := UI.adatta(t, cw, 21, UI.ROSSO if t.begins_with("—") else UI.INCHIOSTRO, UI.font_titoli if t.begins_with("—") else UI.font_testo)
		UI.metti(p, l, Rect2(x, y, cw, 30))

func _lente(tipo: String, id: int) -> void:
	if id < 0:
		return
	var prima := finestra
	var c := ColorRect.new()
	c.color = Color(0, 0, 0, .82)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			finestra = prima
			c.queue_free())
	var W := _dim().x
	var H := _dim().y
	var h := minf(H * .84, 900.0)
	var r := UI.R_PERSONAGGIO if tipo == "p" else UI.R_QUARTIERE
	var w := h * r
	var tw := minf(700.0, W - w - 120)
	var x := (W - w - tw - 50) / 2
	var im := UI.quadro(UI.personaggio(id) if tipo == "p" else UI.quartiere(id), Vector2(w, h))
	im.position = Vector2(x, (H - h) / 2)
	c.add_child(im)
	var p := UI.pannello(UI.foglio(16, 0))
	UI.metti(c, p, Rect2(x + w + 50, (H - h) / 2, tw, h))
	var t := ""
	if tipo == "p":
		var d: Dictionary = Motore.P[id]
		UI.metti(p, UI.titolo(d.nome, 52, UI.ROSSO), Rect2(34, 20, tw - 60, 70))
		t = "[b]Rango %d[/b]: è chiamato %s.\n\n%s" % [d.rango, ["per primo", "per secondo", "per terzo", "per quarto", "per quinto", "per sesto", "per settimo", "per ottavo", "per ultimo"][d.rango - 1], d.testo]
		t += "\n\n" + Regole.spiega_personaggio(d.id)
	else:
		var d: Dictionary = Motore.Q[id]
		UI.metti(p, UI.titolo(d.nome, 52, UI.ROSSO), Rect2(34, 20, tw - 60, 70))
		t = "Quartiere [b]%s[/b], costa %s e a fine partita vale altrettanti punti." % [Motore.TIPI[d.tipo], "1 moneta" if d.costo == 1 else "%d monete" % d.costo]
		if d.testo != "":
			t += "\n\n" + d.testo
		t += "\n\n" + Regole.spiega_quartiere(d.id)
	var px := 30
	while px > 18 and UI.font_testo.get_multiline_string_size(t.replace("[b]", "").replace("[/b]", ""), HORIZONTAL_ALIGNMENT_LEFT, tw - 80, px).y * 1.12 > h - 170:
		px -= 1
	UI.metti(p, UI.ricco(t, tw - 68, px), Rect2(34, 100, tw - 68, h - 160))
	UI.metti(p, UI.testo("Tocca per chiudere", 22, UI.GRIGIO, UI.font_corsivo), Rect2(34, h - 54, tw - 68, 40))

func _scegli_personaggi() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var p := _foglio(c, Rect2(30, 20, W - 60, H - 40))
	UI.metti(p, UI.titolo("Scegli un personaggio per rango", 40, UI.ROSSO), Rect2(40, 14, 900, 60))
	UI.metti(p, UI.bottone("Fatto", func():
		_salva_scelte()
		_chiudi_finestra(), 200, 26), Rect2(W - 60 - 240, 16, 200, 60))
	var cols := 9
	var cw := (W - 60 - 80) / cols
	var gh := (H - 40 - 140) / 3
	var gw := minf(cw - 16, gh * .84)
	for r in range(1, 10):
		var opz := Motore.P.filter(func(x): return x.rango == r)
		var attuale: String = str(scelte.pers.get(str(r), Motore.BASE[r - 1] if r < 9 else "artista"))
		UI.metti(p, UI.titolo("%d" % r, 30, UI.INCHIOSTRO), Rect2(40 + (r - 1) * cw, 80, cw, 36))
		for k in opz.size():
			var id: String = opz[k].id
			var rr := Rect2(40 + (r - 1) * cw + (cw - gw) / 2, 120 + k * gh, gw, gh - 30)
			var cc := Carta.crea(UI.gettone(Motore.PI[id]), rr)
			cc.raggio = .12
			cc.comando = true
			cc.scelta = attuale == id
			cc.spenta = attuale != id
			cc.premuta.connect(func():
				scelte.pers[str(r)] = id
				_scegli_personaggi())
			cc.lente.connect(func(): _lente("p", Motore.PI[id]))
			p.add_child(cc)
			var l := UI.adatta(opz[k].nome, cw, 18, UI.INCHIOSTRO)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UI.metti(p, l, Rect2(40 + (r - 1) * cw, rr.end.y + 2, cw, 24))

func _finale() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var p := _foglio(c, Rect2(40, 30, W - 80, H - 60))
	var w := W - 80
	var cl: Array = v.classifica
	var vince: Dictionary = v.g[cl[0]]
	UI.metti(p, UI.titolo("Vince %s!" % vince.nome, 54, UI.ROSSO), Rect2(40, 16, w - 80, 76))
	var cols := [["Giocatore", 110], ["La città", w * .29], ["Quartieri", w * .64], ["5 tipi", w * .725], ["Completa", w * .80], ["Speciali", w * .875], ["Totale", w * .94]]
	var y := 104.0
	for k in cols.size():
		UI.metti(p, UI.testo(cols[k][0], 20, UI.GRIGIO, UI.font_titoli), Rect2(cols[k][1], y, 200, 34))
	y += 40
	var rh := minf(150.0, (H - 60 - 270) / cl.size())
	for pos in cl.size():
		var i: int = cl[pos]
		var g: Dictionary = v.g[i]
		var pt: Dictionary = v.punti[i]
		var riga := UI.pannello(UI.riquadro(Color(UI.ORO, .28) if pos == 0 else Color(UI.CARTA2, .35), Color(0, 0, 0, 0), 0, 8, 0))
		UI.metti(p, riga, Rect2(30, y, w - 60, rh - 6))
		UI.metti(p, UI.titolo("%d" % (pos + 1), int(minf(rh * .42, 48)), UI.ROSSO), Rect2(40, y, 60, rh - 6))
		var s := UI.scudo(g, minf(rh - 20, 64))
		s.position = Vector2(100, y + (rh - 6 - minf(rh - 20, 64)) / 2)
		p.add_child(s)
		UI.metti(p, UI.adatta(g.nome, w * .29 - 190, int(minf(rh * .32, 34)), UI.INCHIOSTRO, UI.font_titoli), Rect2(175, y, w * .29 - 190, rh - 6))
		# la città finale, in piccolo
		var ch := rh - 16
		var cw := ch * UI.R_QUARTIERE
		var cit: Array = g.citta
		var spazio := w * .64 - w * .29 - 20
		var passo := minf(cw + 4, (spazio - cw) / maxf(1, cit.size() - 1))
		for j in cit.size():
			var q: int = cit[j].q
			var cc := Carta.crea(UI.quartiere(q), Rect2(w * .29 + j * passo, y + 5, cw, ch))
			cc.lente.connect(func(): _lente("q", q))
			p.add_child(cc)
		var vals := [pt.quartieri, pt.tipi, pt.primo + pt.completa, pt.speciali, pt.tot]
		for k in vals.size():
			UI.metti(p, UI.titolo(str(vals[k]), int(minf(rh * (.44 if k == 4 else .34), 52 if k == 4 else 40)), UI.ROSSO if k == 4 else UI.INCHIOSTRO), Rect2(cols[k + 2][1], y, 120, rh - 6))
		y += rh
	var by := H - 60 - 96
	var B := [["Replay della partita", func(): _apri("replay")], ["Scarica il LOG", _scarica_log], ["Guarda il tavolo", _chiudi_finestra]]
	if modo != "ospite":
		B.append(["Nuova partita", func():
			if modo == "ia": _prepara("ia")
			elif modo in ["tv", "online"]: _rivincita()
			else: _menu()])
	B.append(["Menu", func():
		if modo in ["tv", "online", "ospite"]:
			rete.chiudi()
		_menu()])
	var bw := (w - 80 - (B.size() - 1) * 14) / B.size()
	for k in B.size():
		UI.metti(p, UI.bottone(B[k][0], B[k][1], bw, 22) if k == 0 else UI.bottone_carta(B[k][0], B[k][1], bw, 22), Rect2(40 + k * (bw + 14), by, bw, 72))

func _rivincita() -> void:
	posti = []
	for g in m.S.g:
		if g.uid != "io":
			posti.append({"uid": g.uid, "nome": g.nome, "ia": g.ia, "volto": g.volto})
	m = null
	_stanza()
	rete.stato({"attesa": true})

## Replay continuo: le città crescono da sole, una mossa dopo l'altra, senza fermarsi
func _finestra_replay() -> void:
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var st: Array = v.get("storia", [])
	if st.is_empty():
		_chiudi_finestra()
		return
	var k := mini(_replay, st.size() - 1)
	var f: Dictionary = st[k]
	var p := _foglio(c, Rect2(30, 20, W - 60, H - 40))
	UI.metti(p, UI.titolo("Replay — round %d" % f.r, 38, UI.ROSSO), Rect2(40, 10, 700, 56))
	UI.metti(p, UI.adatta(f.t, W - 60 - 520, 28, UI.INCHIOSTRO, UI.font_medio), Rect2(500, 14, W - 60 - 760, 50))
	UI.metti(p, UI.bottone_carta("Chiudi", func(): _apri("finale"), 180, 24), Rect2(W - 60 - 220, 12, 180, 56))
	var n: int = v.g.size()
	var rh := (H - 40 - 100) / n
	for i in n:
		var y := 80 + i * rh
		var s := UI.scudo(v.g[i], minf(rh - 10, 60))
		s.position = Vector2(30, y + 4)
		p.add_child(s)
		UI.metti(p, UI.adatta(v.g[i].nome, 200, 24, UI.INCHIOSTRO, UI.font_titoli), Rect2(100, y, 200, rh * .5))
		if f.k == i:
			var cr := UI.quadro(UI.icona("corona"), Vector2(36, 36))
			cr.position = Vector2(100, y + rh * .5)
			p.add_child(cr)
		var co := UI.conto("oro", f.o[i], 30)
		co.position = Vector2(150, y + rh * .5)
		p.add_child(co)
		var ch := rh - 10
		var cw := ch * UI.R_QUARTIERE
		var cit: Array = f.c[i]
		var passo := minf(cw + 6, (W - 60 - 360) / maxf(1, cit.size()))
		for j in cit.size():
			var q := UI.quadro(UI.quartiere(cit[j]), Vector2(cw, ch))
			q.position = Vector2(330 + j * passo, y + 4)
			p.add_child(q)
	var barra := UI.pannello(UI.riquadro(UI.ROSSO))
	UI.metti(p, barra, Rect2(40, H - 40 - 22, (W - 140) * (k + 1) / st.size(), 10))
	if _replay >= st.size() + 3:
		_replay = 0

func _regole() -> void:
	finestra = "regole"
	var c := _velo()
	var W := _dim().x
	var H := _dim().y
	var f := _foglio(c, Rect2(16, 12, W - 32, H - 24))
	var P: Array = Regole.pagine()
	_pag = clampi(_pag, 0, P.size() - 1)
	var iw := 380.0
	var h := (H - 80) / P.size()
	for q in P.size():
		var b := UI.bottone_carta(P[q].t, func():
			_pag = q
			suona("tocca")
			_regole(), iw - 20, int(clampf(h * .48, 15, 22)), q == _pag)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_stylebox_override("normal", UI.riquadro(UI.ROSSO if q == _pag else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 8, 6))
		b.add_theme_stylebox_override("hover", UI.riquadro(UI.ROSSO if q == _pag else Color(UI.ROSSO, .15), Color(0, 0, 0, 0), 0, 8, 6))
		b.focus_mode = FOCUS_NONE
		UI.metti(f, b, Rect2(20, 26 + q * h, iw - 20, h - 3))
	var x := iw + 30
	var w := W - 32 - x - 30
	var pg: Dictionary = P[_pag]
	UI.metti(f, UI.titolo(pg.t, 46, UI.ROSSO), Rect2(x, 16, w - 220, 64))
	UI.metti(f, UI.bottone("Chiudi", _chiudi_finestra, 180, 26), Rect2(x + w - 180, 20, 180, 58))
	var cw := (w - 40) / 2
	var hd := H - 24 - 100 - 86
	var px := 34
	var sc := 1.4
	while px > 15 and maxf(_misura(pg.s, cw, px, sc), _misura(pg.d, cw, px, sc)) > hd:
		if sc > .6 and sc * 24 > px - 4:
			sc -= .05
		else:
			px -= 1
	_misura(pg.s, cw, px, sc, f, Vector2(x, 96))
	_misura(pg.d, cw, px, sc, f, Vector2(x + cw + 40, 96))
	var by := H - 24 - 76
	if _pag > 0:
		UI.metti(f, UI.bottone_carta("Indietro", func():
			_pag -= 1
			_regole(), 190, 24), Rect2(x, by, 190, 58))
	var np := UI.testo("%d di %d" % [_pag + 1, P.size()], 24, UI.GRIGIO)
	np.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.metti(f, np, Rect2(x + w / 2 - 100, by, 200, 58))
	if _pag < P.size() - 1:
		UI.metti(f, UI.bottone_carta("Avanti", func():
			_pag += 1
			_regole(), 190, 24), Rect2(x + w - 190, by, 190, 58))

var _alte := {}
## Misura (e se p non è nullo disegna) una colonna del regolamento.
## Blocchi: h titoletto, p testo, n nota, c carte quartiere [id], k carte personaggio [id], g gettoni [id]
func _misura(blocchi: Array, w: float, px: int, sc: float, p: Control = null, o := Vector2.ZERO) -> float:
	var y := 0.0
	for b in blocchi:
		match b[0]:
			"h":
				if p:
					UI.metti(p, UI.titolo(b[1], int(px * 1.1), UI.ROSSO), Rect2(o.x, o.y + y, w, px * 1.5))
				y += px * 1.65
			"p", "n":
				var mg := 16.0 if b[0] == "n" else 0.0
				var h := _alto(b[1], w - mg * 2, px)
				if p:
					if b[0] == "n":
						var q := UI.pannello(UI.riquadro(Color(UI.ROSSO, .08), Color(UI.ROSSO, .5), 2, 10, 0))
						UI.metti(p, q, Rect2(o.x, o.y + y, w, h + 18))
					UI.metti(p, UI.ricco(b[1], w - mg * 2, px), Rect2(o.x + mg, o.y + y + (9 if b[0] == "n" else 0), w - mg * 2, h))
				y += h + (30 if b[0] == "n" else 10)
			"c", "k", "g":
				var hc: float = b[2] * sc
				var rr := UI.R_QUARTIERE if b[0] == "c" else (UI.R_PERSONAGGIO if b[0] == "k" else .84)
				var nn: int = b[1].size()
				var larg := nn * (hc * rr + 10) - 10
				if larg > w:
					hc *= w / larg
				if p:
					var x := 0.0
					for id in b[1]:
						var t: Texture2D
						var tipo := "q"
						var idx := -1
						if b[0] == "c":
							if id == "dorso":
								t = UI.dorso_q()
							else:
								idx = Motore.QI[id]
								t = UI.quartiere(idx)
						else:
							tipo = "p"
							idx = Motore.PI.get(id, -1)
							t = (UI.personaggio(idx) if b[0] == "k" else UI.gettone(idx)) if idx >= 0 else UI.dorso_p()
						var cc := Carta.crea(t, Rect2(o + Vector2(x, y), Vector2(hc * rr, hc)))
						if b[0] == "g":
							cc.raggio = .12
						if idx >= 0:
							cc.lente.connect(func(): _lente(tipo, idx))
						p.add_child(cc)
						x += hc * rr + 10
				y += hc + 14
	return y

func _alto(t: String, w: float, px: int) -> float:
	var k := "%s|%d|%d" % [t, w, px]
	if not _alte.has(k):
		var s := t.replace("[b]", "").replace("[/b]", "").replace("[i]", "").replace("[/i]", "")
		_alte[k] = UI.font_testo.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w * .95, px).y + 2
	return _alte[k]
