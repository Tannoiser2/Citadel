class_name Tavolo
extends Control
## Il tavolo di gioco: barra in alto, fila dei personaggi chiamati, le città di tutti i giocatori e, per chi gioca
## su questo schermo, la sua mano con le azioni. Le carte sono i comandi: si tocca una carta per sceglierla
## o costruirla; tenendo premuto si vede grande.

signal opzione(sc: Array)
signal lente(tipo: String, id: int)
signal comando(nome: String)

var v := {}
var io := -1
var mia := {}
var ctx := {}
var sel := []
var _nd := -1

func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func _dim() -> Vector2:
	return get_viewport_rect().size

func mostra(vv: Dictionary, ii: int, mm: Dictionary, cc: Dictionary) -> void:
	v = vv
	io = ii
	mia = mm
	ctx = cc
	var d = mia.get("pend")
	var nd: int = int(d.nd) if d != null else -1
	if nd != _nd:
		sel = []
		_nd = nd
	_disegna()

func _pend() -> Variant:
	if ctx.get("attesa", false):
		return null
	return mia.get("pend")

func _disegna() -> void:
	UI.svuota(self)
	if v.is_empty():
		return
	var W := _dim().x
	var H := _dim().y
	var locale: bool = io >= 0 and not ctx.get("tv", false)
	var mano_h := clampf(H * .29, 230, 330) if locale else 0.0
	_barra(Rect2(0, 0, W, 58))
	var th := clampf(H * .135, 110, 150)
	_traccia(Rect2(0, 64, W, th))
	var top := 64 + th + 8
	var area := Rect2(10, top, W - 20, H - top - mano_h - 10)
	_giocatori(area)
	if locale:
		_mano(Rect2(0, H - mano_h, W, mano_h))
	var d = _pend()
	var area_d := area
	if ctx.has("guida") and not ctx.guida.is_empty():
		# la spiegazione del tutorial resta a destra, la scelta a sinistra
		area_d = Rect2(area.position, Vector2(area.size.x - minf(620.0, area.size.x * .42) - 16, area.size.y))
	if d != null and str(d.scopo) != "azione" and str(d.scopo) != "risorse":
		_decisione(d, area_d)
	elif d != null and str(d.scopo) == "risorse" and not locale:
		_decisione(d, area_d)
	if not mia.get("priv", {}).is_empty() and locale:
		_privato(mia.priv, area)
	if ctx.has("guida") and not ctx.guida.is_empty():
		_guida(ctx.guida, area)
	if v.get("chi", -1) >= 0 and (d == null or ctx.get("tv", false)) and not v.fine:
		_attesa(area)

# ---------------------------------------------------------------- barra in alto

func _barra(r: Rect2) -> void:
	var p := UI.pannello(UI.riquadro(Color(UI.LEGNO, .95), Color(UI.ORO_SCURO, .8), 0, 0, 0))
	UI.metti(self, p, r)
	var linea := ColorRect.new()
	linea.color = UI.ORO_SCURO
	linea.mouse_filter = MOUSE_FILTER_IGNORE
	UI.metti(self, linea, Rect2(0, r.size.y - 2, r.size.x, 2))
	var t := "Round %d" % v.round
	UI.metti(self, UI.titolo(t, 30, UI.ORO), Rect2(18, 4, 190, 50))
	var fase := ""
	if v.fine:
		fase = "Fine della partita"
	elif v.fase == "scelta":
		fase = "Scelta dei personaggi"
	else:
		fase = "Si chiamano i personaggi"
	UI.metti(self, UI.adatta(fase, 360, 24, UI.CARTA, UI.font_titoli), Rect2(200, 4, 360, 50))
	var ult: String = v.log[-1][1] if not v.log.is_empty() else ""
	var lw := r.size.x - 560 - 640
	if lw > 200:
		var l := UI.adatta(ult, lw, 23, Color(UI.CARTA, .85), UI.font_corsivo)
		UI.metti(self, l, Rect2(560, 4, lw, 50))
	var x := r.size.x - 14
	for b in [["Menu", "menu", 110], ["Diario", "diario", 120], ["Regole", "regole", 130]]:
		x -= b[2] + 8
		var n := UI.bottone_barra(b[0], func(): comando.emit(b[1]), b[2])
		UI.metti(self, n, Rect2(x, 6, b[2], 46))
	if _pend() != null and not ctx.get("tv", false) and not v.fine:
		x -= 158
		var c := UI.bottone_barra("Consiglio", func(): comando.emit("consiglio"), 150)
		c.add_theme_stylebox_override("normal", UI.riquadro(Color(UI.VERDE, .55), UI.ORO, 2, 8, 4))
		UI.metti(self, c, Rect2(x, 6, 150, 46))

# ---------------------------------------------------------------- fila dei personaggi

func _traccia(r: Rect2) -> void:
	var L: Array = v.set
	var n := L.size()
	var h := r.size.y - 8
	var w := h * .84
	var gap := minf(16.0, (r.size.x - 400 - n * w) / maxf(1, n - 1))
	var tot := n * w + (n - 1) * gap
	var x0 := (r.size.x - tot) / 2
	for k in n:
		var x: Dictionary = L[k]
		var rr := Rect2(x0 + k * (w + gap), r.position.y + 2, w, h)
		var c := Carta.crea(UI.gettone(x.p), rr)
		c.raggio = .12
		c.lente.connect(func(): lente.emit("p", x.p))
		if x.su:
			c.spenta = true
			c.segno = "Scartato"
			c.segno_col = UI.GRIGIO
		elif x.ucciso:
			c.segno = "Ucciso"
		elif x.stregato:
			c.segno = "Stregato"
			c.segno_col = UI.BLU
		if x.ora:
			c.luce = UI.ORO
		elif v.fase == "turni" and v.chiamato >= 0 and k < v.chiamato and x.riv < 0 and not x.su:
			c.spenta = true
		add_child(c)
		if x.riv >= 0:
			var s := UI.scudo(v.g[x.riv], w * .5)
			s.position = rr.position + Vector2(w * .55, h * .58)
			add_child(s)
		var segni := []
		if x.derubato:
			segni.append("derubato")
		if x.minaccia:
			segni.append("minaccia")
		if x.mandato:
			segni.append("mandato")
		for q in segni.size():
			var nome: String = segni[q]
			var ic: Texture2D = UI.img("gettoni/%s.webp" % nome) if nome != "derubato" else UI.icona("oro")
			var t := UI.quadro(ic, Vector2(w * .42, w * .42))
			t.position = rr.position + Vector2(-w * .08 + q * w * .32, -2)
			add_child(t)
		if Motore.P[x.p].id == "esattore" and v.tassa > 0:
			var cc := UI.conto("oro", v.tassa, w * .36)
			cc.position = rr.position + Vector2(w * .05, h * .70)
			add_child(cc)
	# mazzo e carte scartate coperte
	var mz := UI.quadro(UI.dorso_q(), Vector2(h * .62 * UI.R_QUARTIERE / .62 * .62, h * .9))
	var dw := h * .9 * UI.R_QUARTIERE
	mz.size = Vector2(dw, h * .9)
	mz.position = Vector2(24, r.position.y + 6)
	add_child(mz)
	var cm := UI.conto("carta", v.maz, 38)
	cm.position = Vector2(24 + dw + 10, r.position.y + h * .5 - 19)
	add_child(cm)
	UI.metti(self, UI.testo("nel mazzo", 18, Color(UI.CARTA, .7), UI.font_corsivo), Rect2(24 + dw + 8, r.position.y + h * .5 + 18, 120, 26))

# ---------------------------------------------------------------- città

func _ordine() -> Array:
	var n: int = v.g.size()
	var base := io if io >= 0 else 0
	var L := []
	for k in n:
		L.append((base + k) % n)
	return L

func _giocatori(area: Rect2) -> void:
	var n: int = v.g.size()
	var cols := n if n <= 3 else int(ceil(n / 2.0))
	var rows := int(ceil(n / float(cols)))
	var gw := (area.size.x - (cols - 1) * 10) / cols
	var gh := (area.size.y - (rows - 1) * 10) / rows
	var L := _ordine()
	for k in n:
		var cx := k % cols
		var cy := k / cols
		_pannello(L[k], Rect2(area.position.x + cx * (gw + 10), area.position.y + cy * (gh + 10), gw, gh))

func _pannello(i: int, r: Rect2) -> void:
	var g: Dictionary = v.g[i]
	var di_turno: bool = v.get("chi", -1) == i and not v.fine
	var st := UI.legno(10, 8, .88)
	st.border_color = UI.ORO if di_turno else Color(UI.COLORI[g.col % 8], .9)
	st.set_border_width_all(4 if di_turno else 2)
	var p := UI.pannello(st)
	UI.metti(self, p, r)
	var hh := clampf(r.size.y * .22, 40, 60)
	var s := UI.scudo(g, hh)
	s.position = r.position + Vector2(8, 6)
	add_child(s)
	var nome: String = g.nome + ("  (tu)" if i == io and not ctx.get("tv", false) else "")
	var corona: bool = v.corona == i
	var xn := r.position.x + hh + 14
	var spazio_dx := 230.0
	UI.metti(self, UI.adatta(nome, r.size.x - hh - spazio_dx - 40 - (hh if corona else 0), int(hh * .52), UI.CARTA, UI.font_titoli), Rect2(xn, r.position.y + 4, r.size.x - hh - spazio_dx - 30, hh * .62))
	var co := UI.conto("oro", g.oro, hh * .5)
	co.position = Vector2(xn, r.position.y + 6 + hh * .55)
	add_child(co)
	var cc := UI.conto("carta", g.nmano, hh * .5)
	cc.position = Vector2(xn + co.size.x + 14, r.position.y + 6 + hh * .55)
	add_child(cc)
	var compl := ""
	if v.completi.has(i):
		compl = "  ·  prima a completare!" if v.completi[0] == i else "  ·  città completa"
	var pt := UI.testo("%d punti  ·  %d/%d quartieri%s" % [g.punti, g.visti, v.obiettivo, compl], int(hh * .36), UI.ORO if compl != "" else Color(UI.CARTA, .8))
	UI.metti(self, pt, Rect2(xn + co.size.x + cc.size.x + 30, r.position.y + 6 + hh * .5, 520, hh * .6))
	# personaggi: rivelati (gettone) o coperti
	var tx := r.end.x - 10
	var tw := hh * 1.05 * .84
	for p2 in g.riv:
		tx -= tw + 4
		var t := Carta.crea(UI.gettone(p2), Rect2(tx, r.position.y + 6, tw, hh * 1.05))
		t.raggio = .12
		t.lente.connect(func(): lente.emit("p", p2))
		add_child(t)
	var coperti: int = g.npers - g.riv.size()
	if v.fase == "turni" or v.fase == "scelta":
		for k in coperti:
			tx -= tw * .62 + 4
			var b := UI.quadro(UI.dorso_p(), Vector2(tw * .62, hh * 1.05))
			b.position = Vector2(tx, r.position.y + 6)
			add_child(b)
	if corona:
		var ic := UI.quadro(UI.icona("corona"), Vector2(hh * .95, hh * .95))
		ic.position = Vector2(tx - hh - 4, r.position.y + 4)
		add_child(ic)
	# la città
	var cy := r.position.y + hh + 16
	var ch := r.end.y - cy - 8
	var city: Array = g.citta
	var nq := city.size()
	var cw := ch * UI.R_QUARTIERE
	var aw := r.size.x - 20
	if nq * (cw + 6) > aw:
		cw = minf(cw, aw / maxf(1, nq) - 6)
		if cw < ch * UI.R_QUARTIERE * .6:
			cw = ch * UI.R_QUARTIERE * .6
	var ch2 := cw / UI.R_QUARTIERE
	var passo := cw + 6
	if nq * passo > aw:
		passo = (aw - cw) / maxf(1, nq - 1)
	if nq == 0:
		var l := UI.testo("Nessun quartiere costruito", int(clampf(ch * .12, 16, 24)), Color(UI.CARTA, .45), UI.font_corsivo)
		UI.metti(self, l, Rect2(r.position.x + 14, cy, aw, ch))
	for k in nq:
		var q: int = city[k].q
		var c := Carta.crea(UI.quartiere(q), Rect2(r.position.x + 10 + k * passo, cy + (ch - ch2) / 2, cw, ch2))
		if int(city[k].get("b", 0)) > 0:
			c.badge = "+1"
		c.lente.connect(func(): lente.emit("q", q))
		add_child(c)
	if g.museo > 0:
		var mu := UI.conto("carta", g.museo, 26)
		mu.position = Vector2(r.end.x - 70, cy + 4)
		add_child(mu)


# ---------------------------------------------------------------- la mia mano

func _mano(r: Rect2) -> void:
	var p := UI.pannello(UI.riquadro(Color(0.10, 0.06, 0.03, .93), UI.ORO_SCURO, 0, 0, 0))
	UI.metti(self, p, r)
	var linea := ColorRect.new()
	linea.color = UI.ORO_SCURO
	linea.mouse_filter = MOUSE_FILTER_IGNORE
	UI.metti(self, linea, Rect2(0, r.position.y, r.size.x, 3))
	var d = _pend()
	var azione: bool = d != null and str(d.scopo) in ["azione", "risorse"]
	var cons: Array = ctx.get("cons", {}).get("r", [])
	# i miei personaggi a sinistra
	var ch := r.size.y - 40
	var x := 14.0
	var pers: Array = mia.get("pers", [])
	for p2 in pers:
		var pw := ch * UI.R_PERSONAGGIO
		var c := Carta.crea(UI.personaggio(p2), Rect2(x, r.position.y + 28, pw, ch))
		c.lente.connect(func(): lente.emit("p", p2))
		add_child(c)
		x += pw + 10
	if pers.is_empty():
		UI.metti(self, UI.paragrafo("Il tuo personaggio comparirà qui", 150, 20, Color(UI.CARTA, .5), UI.font_corsivo), Rect2(x, r.position.y + 60, 150, 100))
		x += 160
	UI.metti(self, UI.testo("Il tuo personaggio" if pers.size() < 2 else "I tuoi personaggi", 18, Color(UI.ORO, .9), UI.font_titoli), Rect2(14, r.position.y + 4, 300, 24))
	# pulsanti delle azioni a destra
	var bw := 330.0
	var bx := r.size.x - bw - 16
	var bottoni := []
	var costruisci := {}
	if azione:
		for k in d.o.size():
			var o: Dictionary = d.o[k]
			if o.get("a", "") == "costr":
				costruisci[int(o.h)] = k
			else:
				bottoni.append(k)
	var by := r.position.y + 10
	var bh := minf(66.0, (r.size.y - 20) / maxf(1, bottoni.size()) - 6)
	if azione:
		UI.metti(self, UI.adatta(d.t, bw, 20, UI.ORO, UI.font_titoli), Rect2(bx, r.position.y + 4, bw, 24))
		by += 22
		bh = minf(66.0, (r.size.y - 36) / maxf(1, bottoni.size()) - 6)
	for k in bottoni:
		var o: Dictionary = d.o[k]
		var b := UI.bottone(o.t, func(): opzione.emit([k]), bw, int(clampf(bh * .36, 16, 24)), UI.VERDE.darkened(.15) if cons.has(k) else (UI.ROSSO if o.get("a", "") != "fine" else UI.LEGNO2))
		b.tooltip_text = o.get("d", "")
		UI.metti(self, b, Rect2(bx, by, bw, bh))
		if o.get("d", "") != "" and bh >= 48:
			b.text = ""
			UI.metti(b, UI.adatta(o.t, bw - 20, int(bh * .34), UI.CARTA, UI.font_titoli), Rect2(10, 2, bw - 20, bh * .55))
			UI.metti(b, UI.adatta(o.d, bw - 20, int(bh * .26), Color(UI.CARTA, .85), UI.font_corsivo), Rect2(10, bh * .52, bw - 20, bh * .42))
		by += bh + 6
	if d == null and not v.fine:
		var chi: int = v.get("chi", -1)
		var t := "Attendi il tuo turno"
		if ctx.get("attesa", false):
			t = "Mossa inviata..."
		elif chi >= 0:
			t = "%s %s" % [v.g[chi].nome, v.get("cosa", "")]
		UI.metti(self, UI.paragrafo(t, bw, 24, Color(UI.CARTA, .75), UI.font_corsivo), Rect2(bx, r.position.y + 30, bw, r.size.y - 40))
	# la mano
	var mano: Array = mia.get("mano", [])
	var hx := maxf(x + 20, 250.0)
	var hw := bx - hx - 20
	UI.metti(self, UI.testo("La tua mano: %d carte" % mano.size() if mano.size() != 1 else "La tua mano: 1 carta", 18, Color(UI.ORO, .9), UI.font_titoli), Rect2(hx + 10, r.position.y + 4, 400, 24))
	var cw := ch * UI.R_QUARTIERE
	var passo := cw + 10
	if mano.size() * passo > hw:
		passo = (hw - cw) / maxf(1, mano.size() - 1)
	for h in mano.size():
		var q: int = mano[h]
		var c := Carta.crea(UI.quartiere(q), Rect2(hx + h * passo, r.position.y + 28, cw, ch))
		c.lente.connect(func(): lente.emit("q", q))
		if costruisci.has(h):
			var k: int = costruisci[h]
			c.comando = true
			c.luce = UI.VERDE.lightened(.2) if cons.has(k) else UI.ORO
			c.premuta.connect(func(): opzione.emit([k]))
			c.tooltip_text = "Tocca per costruire: " + d.o[k].d
		elif azione and d.t.begins_with("Turno") and _risorse_fatte(d):
			c.spenta = true
		add_child(c)
	if ctx.get("cons", {}).get("t", "") != "" and d != null:
		var tp := UI.pannello(UI.foglio(10, 8))
		var tw := minf(hw, 700.0)
		UI.metti(self, tp, Rect2(hx, r.position.y - 64, tw, 56))
		var l := UI.paragrafo(ctx.cons.t, tw - 20, 20)
		UI.metti(tp, l, Rect2(10, 6, tw - 20, 46))

func _risorse_fatte(d: Dictionary) -> bool:
	for o in d.o:
		if o.get("a", "") in ["oro", "carte"]:
			return false
	return true

# ---------------------------------------------------------------- decisioni con le carte

func _decisione(d: Dictionary, area: Rect2) -> void:
	var o: Array = d.o
	var carte := []
	var altri := []
	for k in o.size():
		if o[k].has("p") or o[k].has("q"):
			carte.append(k)
		else:
			altri.append(k)
	var multi: bool = d.max > 1
	var cons: Array = ctx.get("cons", {}).get("r", [])
	var W := area.size.x
	var hb := 70.0 if not altri.is_empty() or multi else 0.0
	var titolo_h := 70.0
	var maxh := area.size.y - titolo_h - hb - 60
	var pw := W * .94
	var n := carte.size()
	var ch := minf(maxh, 440.0)
	var r_c := UI.R_PERSONAGGIO
	if n > 0 and o[carte[0]].has("q"):
		r_c = UI.R_QUARTIERE
	# su più righe se servono
	var righe := 1
	if n > 0:
		while true:
			var per := int(ceil(n / float(righe)))
			var cw := minf(ch * r_c, (pw - 40) / per - 14)
			var h := cw / r_c
			if h * righe + (righe - 1) * 30 <= maxh or righe >= 3:
				ch = minf(h, (maxh - (righe - 1) * 30) / righe)
				break
			righe += 1
	var cw := ch * r_c
	var per := int(ceil(n / float(righe))) if n > 0 else 0
	var ph := titolo_h + (ch + 30) * righe + hb + 30
	if n == 0:
		ph = titolo_h + hb + 30 + 20
		pw = minf(W * .7, 900.0)
	var pr := Rect2(area.position.x + (W - pw) / 2, area.position.y + (area.size.y - ph) / 2, pw, ph)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, .5)
	UI.metti(self, velo, Rect2(Vector2(0, area.position.y - 8), Vector2(_dim().x, area.size.y + 16)))
	velo.mouse_filter = MOUSE_FILTER_STOP
	var p := UI.pannello(UI.foglio(14, 10))
	UI.metti(self, p, pr)
	UI.metti(self, UI.adatta(d.t, pw - 40, 36, UI.INCHIOSTRO, UI.font_titoli), Rect2(pr.position.x + 20, pr.position.y + 12, pw - 40, 50))
	if multi:
		var t := "Scegli %d" % d.min if d.min == d.max else "Scegline da %d a %d" % [d.min, d.max]
		UI.metti(self, UI.testo(t, 20, UI.GRIGIO, UI.font_corsivo), Rect2(pr.position.x + 20, pr.position.y + 50, pw - 40, 26))
	for j in n:
		var k: int = carte[j]
		var x: Dictionary = o[k]
		var riga := j / per
		var col := j % per
		var nr := mini(per, n - riga * per)
		var x0 := pr.position.x + (pw - nr * (cw + 14) + 14) / 2
		var rr := Rect2(x0 + col * (cw + 14), pr.position.y + titolo_h + riga * (ch + 30), cw, ch)
		var tex: Texture2D = UI.personaggio(x.p) if x.has("p") else UI.quartiere(x.q)
		var c := Carta.crea(tex, rr)
		var no: bool = x.get("no", false)
		c.comando = not no
		c.spenta = no
		c.scelta = sel.has(k)
		c.luce = UI.VERDE.lightened(.2) if cons.has(k) else (UI.ORO if not no else Color(0, 0, 0, 0))
		c.premuta.connect(func(): _tocca(k, d))
		c.lente.connect(func(): lente.emit("p" if x.has("p") else "q", x.p if x.has("p") else x.q))
		add_child(c)
		var did: String = x.get("d", "")
		if did != "":
			var l := UI.adatta(did, cw + 10, 18, UI.INCHIOSTRO if not no else UI.GRIGIO, UI.font_corsivo)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UI.metti(self, l, Rect2(rr.position.x - 5, rr.end.y + 2, cw + 10, 24))
	var by := pr.end.y - hb - 10
	var bs := altri.duplicate()
	var nb := bs.size() + (1 if multi else 0)
	if nb > 0:
		var bw := minf(360.0, (pw - 40) / nb - 12)
		var bx := pr.position.x + (pw - nb * (bw + 12) + 12) / 2
		for k in bs:
			var x: Dictionary = o[k]
			var b := UI.bottone(x.t, func(): _tocca(k, d), bw, 22, UI.VERDE.darkened(.15) if cons.has(k) else UI.ROSSO)
			b.tooltip_text = x.get("d", "")
			UI.metti(self, b, Rect2(bx, by, bw, 60))
			bx += bw + 12
		if multi:
			var b := UI.bottone("Conferma (%d)" % sel.size(), func():
				if sel.size() >= d.min and sel.size() <= d.max:
					opzione.emit(sel.duplicate()), bw, 22, UI.VERDE.darkened(.1))
			b.disabled = sel.size() < d.min
			UI.metti(self, b, Rect2(bx, by, bw, 60))

func _tocca(k: int, d: Dictionary) -> void:
	if d.max <= 1:
		opzione.emit([k])
		return
	if sel.has(k):
		sel.erase(k)
	elif sel.size() < d.max:
		sel.append(k)
	_disegna()

func _privato(pv: Dictionary, area: Rect2) -> void:
	var q: Array = pv.get("q", [])
	var ch := 200.0
	var cw := ch * UI.R_QUARTIERE
	var pw := maxf(380.0, q.size() * (cw + 10) + 30)
	var pr := Rect2(area.end.x - pw - 10, area.end.y - ch - 70, pw, ch + 60)
	var p := UI.pannello(UI.foglio(12, 8))
	UI.metti(self, p, pr)
	UI.metti(self, UI.adatta(pv.get("t", ""), pw - 30, 24, UI.INCHIOSTRO, UI.font_titoli), Rect2(pr.position.x + 15, pr.position.y + 6, pw - 30, 34))
	if q.is_empty():
		UI.metti(self, UI.testo("Nessuna carta", 22, UI.GRIGIO, UI.font_corsivo), Rect2(pr.position.x + 15, pr.position.y + 60, pw - 30, 40))
	for k in q.size():
		var c := Carta.crea(UI.quartiere(q[k]), Rect2(pr.position.x + 15 + k * (cw + 10), pr.position.y + 44, cw, ch))
		var qq: int = q[k]
		c.lente.connect(func(): lente.emit("q", qq))
		add_child(c)

func _attesa(area: Rect2) -> void:
	var chi: int = v.chi
	var t := "%s %s" % [v.g[chi].nome, v.cosa]
	if ctx.get("tv", false) and not v.g[chi].ia:
		t += " dal telefono"
	var w := minf(760.0, area.size.x * .6)
	var b := UI.pannello(UI.legno(14, 8, .95))
	UI.metti(self, b, Rect2(area.position.x + (area.size.x - w) / 2, area.end.y - 64, w, 54))
	var s := UI.scudo(v.g[chi], 44)
	s.position = Vector2(area.position.x + (area.size.x - w) / 2 + 10, area.end.y - 59)
	add_child(s)
	UI.metti(self, UI.adatta(t + "...", w - 80, 26, UI.CARTA, UI.font_medio), Rect2(area.position.x + (area.size.x - w) / 2 + 64, area.end.y - 64, w - 80, 54))

func _guida(gd: Dictionary, area: Rect2) -> void:
	var w := minf(620.0, area.size.x * .42)
	var h := 330.0
	var r := Rect2(area.end.x - w - 6, area.position.y + 4, w, h)
	var p := UI.pannello(UI.foglio(14, 12, Color(1, .97, .88), UI.ROSSO, 4))
	UI.metti(self, p, r)
	UI.metti(self, UI.adatta(gd.get("tit", ""), w - 40, 30, UI.ROSSO, UI.font_titoli), Rect2(r.position.x + 20, r.position.y + 10, w - 40, 44))
	var px := 23
	var testo: String = gd.get("t", "")
	while px > 15 and UI.font_testo.get_multiline_string_size(testo.replace("[b]", "").replace("[/b]", ""), HORIZONTAL_ALIGNMENT_LEFT, w - 46, px).y * 1.1 > h - 130:
		px -= 1
	UI.metti(self, UI.ricco(testo, w - 40, px), Rect2(r.position.x + 20, r.position.y + 58, w - 40, h - 130))
	if gd.get("avanti", false):
		UI.metti(self, UI.bottone("Avanti", func(): comando.emit("guida"), 200, 24), Rect2(r.end.x - 220, r.end.y - 66, 200, 54))
	UI.metti(self, UI.bottone_carta("Esci", func(): comando.emit("esci_guida"), 120, 20), Rect2(r.position.x + 16, r.end.y - 62, 120, 48))
