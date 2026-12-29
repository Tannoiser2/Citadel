class_name UI
## Stile dell'interfaccia: legno scuro, pergamena, oro e inchiostro, come le carte di Citadels.

static var font_titoli: Font
static var font_titoli_forte: Font
static var font_testo: Font
static var font_medio: Font
static var font_grasso: Font
static var font_corsivo: Font
static var font_logo: Font
static var cache := {}

const INCHIOSTRO := Color(0.17, 0.11, 0.07)
const CARTA := Color(0.96, 0.91, 0.79)
const CARTA2 := Color(0.88, 0.80, 0.63)
const ORO := Color(0.93, 0.74, 0.27)
const ORO_SCURO := Color(0.62, 0.43, 0.12)
const ROSSO := Color(0.62, 0.13, 0.10)
const LEGNO := Color(0.20, 0.12, 0.07)
const LEGNO2 := Color(0.32, 0.20, 0.11)
const GRIGIO := Color(0.42, 0.36, 0.30)
const VERDE := Color(0.22, 0.48, 0.20)
const BLU := Color(0.16, 0.30, 0.52)
## colori dei giocatori (gli stessi degli stemmi)
const COLORI := [Color(0.16, 0.35, 0.67), Color(0.75, 0.16, 0.16), Color(0.16, 0.51, 0.27), Color(0.82, 0.63, 0.12), Color(0.47, 0.24, 0.59), Color(0.12, 0.55, 0.59), Color(0.82, 0.39, 0.12), Color(0.35, 0.35, 0.39)]
## colori dei tipi di quartiere
const TIPO_COL := [Color(0.90, 0.72, 0.10), Color(0.20, 0.45, 0.80), Color(0.25, 0.62, 0.22), Color(0.80, 0.18, 0.15), Color(0.58, 0.25, 0.65)]
const R_QUARTIERE := 560.0 / 878.0
const R_PERSONAGGIO := 520.0 / 901.0

static func prepara() -> void:
	if font_titoli == null:
		font_titoli = load("res://assets/font/Cinzel_700.ttf")
		font_titoli_forte = load("res://assets/font/Cinzel_900.ttf")
		font_testo = load("res://assets/font/Alegreya_500.ttf")
		font_medio = load("res://assets/font/Alegreya_700.ttf")
		font_grasso = load("res://assets/font/Alegreya_800.ttf")
		font_corsivo = load("res://assets/font/Alegreya_500i.ttf")
		font_logo = load("res://assets/font/CinzelDecorative_900.ttf")
static func tema() -> Theme:
	prepara()
	var t := Theme.new()
	t.default_font = font_medio
	t.default_font_size = 26
	return t
static func img(p: String) -> Texture2D:
	var q := "res://assets/img/" + p
	if not cache.has(q):
		cache[q] = load(q) if ResourceLoader.exists(q) else null
	return cache[q]
static func quartiere(q: int) -> Texture2D:
	return img("carte/%s.webp" % Motore.Q[q].id)
static func personaggio(p: int) -> Texture2D:
	return img("personaggi/%s.webp" % Motore.P[p].id)
static func gettone(p: int) -> Texture2D:
	return img("gettoni/%s.webp" % Motore.P[p].id)
static func dorso_q() -> Texture2D:
	return img("carte/dorso.webp")
static func dorso_p() -> Texture2D:
	return img("personaggi/dorso.webp")
static func icona(n: String) -> Texture2D:
	return img("icone/%s.png" % n)
static func stemma(k: int) -> Texture2D:
	return img("stemmi/%d.png" % (k % 8))

static func riquadro(col: Color, bordo := Color(0, 0, 0, 0), spess := 0, raggio := 10, margine := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = bordo
	s.set_border_width_all(spess)
	s.set_corner_radius_all(raggio)
	s.set_content_margin_all(margine)
	return s
## Pergamena con il bordo d'inchiostro e l'ombra
static func foglio(raggio := 12, margine := 14, col := Color(0.95, 0.89, 0.75), bordo := INCHIOSTRO, spess := 3) -> StyleBoxFlat:
	var f := riquadro(col, bordo, spess, raggio, margine)
	f.shadow_color = Color(0, 0, 0, .45)
	f.shadow_size = 8
	f.shadow_offset = Vector2(2, 5)
	return f
## Pannello di legno scuro con filetto d'oro
static func legno(raggio := 12, margine := 10, alfa := .92) -> StyleBoxFlat:
	var s := riquadro(Color(LEGNO, alfa), Color(ORO_SCURO, .9), 2, raggio, margine)
	s.shadow_color = Color(0, 0, 0, .5)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s
static func testo(t: String, px := 26, col := INCHIOSTRO, f: Font = null) -> Label:
	prepara()
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f != null else font_medio)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
static func titolo(t: String, px := 40, col := INCHIOSTRO) -> Label:
	prepara()
	return testo(t, px, col, font_titoli)
## Testo che va a capo: ha sempre una larghezza minima, così non si schiaccia in colonna
static func paragrafo(t: String, larghezza: float, px := 26, col := INCHIOSTRO, f: Font = null) -> Label:
	var l := testo(t, px, col, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size.x = larghezza
	l.size.x = larghezza
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
## Testo su una riga che si rimpicciolisce finché sta nella larghezza
static func adatta(t: String, w: float, px: int, col := INCHIOSTRO, f: Font = null) -> Label:
	prepara()
	var ff: Font = f if f != null else font_medio
	while px > 12 and ff.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	var l := testo(t, px, col, ff)
	l.clip_text = true
	return l
static func _colori_testo(b: Button, c: Color, spento: Color) -> void:
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, c)
	b.add_theme_color_override("font_disabled_color", spento)
## Pulsante principale: rosso ceralacca con il bordo d'oro
static func bottone(t: String, azione: Callable, larg := 220.0, px := 28, col := ROSSO) -> Button:
	prepara()
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(larg, px * 2.0)
	b.add_theme_font_override("font", font_titoli)
	b.add_theme_font_size_override("font_size", px)
	b.clip_text = true
	_colori_testo(b, CARTA, Color(CARTA, .5))
	for s in [["normal", 0.0], ["hover", .14], ["pressed", -.2]]:
		var st := riquadro(col.lightened(s[1]) if s[1] >= 0 else col.darkened(-s[1]), ORO, 3, 12, 6)
		st.shadow_color = Color(0, 0, 0, .45)
		st.shadow_size = 5
		st.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(s[0], st)
	b.add_theme_stylebox_override("disabled", riquadro(Color(GRIGIO, .55), Color(ORO_SCURO, .4), 2, 12, 6))
	var f := riquadro(Color(1, 1, 1, 0), Color(1, .9, .5), 4, 14, 6)
	f.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus", f)
	if azione.is_valid():
		b.pressed.connect(azione)
	return b
## Pulsante chiaro di pergamena
static func bottone_carta(t: String, azione: Callable, larg := 160.0, px := 26, acceso := false) -> Button:
	var b := bottone(t, azione, larg, px)
	_colori_testo(b, CARTA if acceso else INCHIOSTRO, Color(GRIGIO, .6))
	b.add_theme_font_override("font", font_medio)
	b.add_theme_stylebox_override("normal", riquadro(ROSSO if acceso else Color(0.95, 0.89, 0.75), ORO_SCURO, 3, 10, 6))
	b.add_theme_stylebox_override("hover", riquadro(ROSSO.lightened(.12) if acceso else Color(1, .97, .87), ROSSO, 3, 10, 6))
	b.add_theme_stylebox_override("pressed", riquadro(ROSSO.darkened(.2) if acceso else CARTA2, ROSSO, 3, 10, 6))
	b.add_theme_stylebox_override("disabled", riquadro(Color(CARTA, .35), Color(INCHIOSTRO, .2), 2, 10, 6))
	return b
## Pulsante scuro per la barra in alto
static func bottone_barra(t: String, azione: Callable, larg := 130.0) -> Button:
	var b := bottone(t, azione, larg, 22)
	b.custom_minimum_size.y = 46
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", riquadro(Color(1, 1, 1, .08), Color(ORO, .55), 2, 8, 4))
	b.add_theme_stylebox_override("hover", riquadro(ROSSO, ORO, 2, 8, 4))
	b.add_theme_stylebox_override("pressed", riquadro(ROSSO.darkened(.2), ORO, 2, 8, 4))
	return b
static func quadro(t: Texture2D, d: Vector2, copri := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if copri else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = d
	r.size = d
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
static func svuota(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
static func metti(p: Node, n: Control, r: Rect2) -> Control:
	n.position = r.position
	n.size = r.size
	p.add_child(n)
	return n
static func pannello(st: StyleBox) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
## Testo con le icone fra graffe: "ricevi 2 {oro}"
static func ricco(t: String, larg: float, px := 26, col := INCHIOSTRO) -> RichTextLabel:
	prepara()
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = larg
	r.size.x = larg
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", font_testo)
	r.add_theme_font_override("bold_font", font_grasso)
	r.add_theme_font_override("italics_font", font_corsivo)
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		r.add_theme_font_size_override(k, px)
	r.add_theme_color_override("default_color", col)
	r.text = icone_bb(t, px)
	return r
static func icone_bb(t: String, px: int) -> String:
	var o := ""
	var i := 0
	while i < t.length():
		if t[i] == "{":
			var j := t.find("}", i)
			o += "[img height=%d]res://assets/img/icone/%s.png[/img]" % [int(px * 1.15), t.substr(i + 1, j - i - 1)]
			i = j + 1
		else:
			o += t[i]
			i += 1
	return o
## Stemma del giocatore
static func scudo(g: Dictionary, d: float) -> TextureRect:
	return quadro(stemma(int(g.get("volto", g.get("col", 0)))), Vector2(d, d))
## Numero con il contorno, centrato
static func numero(c: CanvasItem, p: Vector2, t: String, px: int, col: Color, bordo: Color, f: Font = null) -> void:
	prepara()
	var ff: Font = f if f != null else font_titoli_forte
	var w := ff.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var o := p + Vector2(-w / 2, px * .34)
	c.draw_string_outline(ff, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(3, px / 5), bordo)
	c.draw_string(ff, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
## Icona con il numero accanto (oro, carte)
static func conto(ic: String, n: Variant, px: float, col := CARTA) -> Control:
	var c := Conto.new()
	c.ic = icona(ic)
	c.n = str(n)
	c.col = col
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prepara()
	c.custom_minimum_size = Vector2(px * 1.1 + font_titoli_forte.get_string_size(c.n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * .8)).x + 4, px)
	c.size = c.custom_minimum_size
	return c
class Conto extends Control:
	var ic: Texture2D
	var n := ""
	var col := Color.WHITE
	func _draw() -> void:
		var px := size.y
		draw_texture_rect(ic, Rect2(0, 0, px, px), false)
		var t := int(px * .8)
		var f: Font = UI.font_titoli_forte
		var o := Vector2(px * 1.1, px * .5 + t * .36)
		draw_string_outline(f, o, n, HORIZONTAL_ALIGNMENT_LEFT, -1, t, maxi(3, t / 6), Color(0, 0, 0, .8))
		draw_string(f, o, n, HORIZONTAL_ALIGNMENT_LEFT, -1, t, col)
## Riga di titolo su nastro rosso
static func nastro(t: String, r: Rect2, px: int) -> Control:
	var p := pannello(riquadro(ROSSO, ORO, 3, 6, 4))
	p.position = r.position
	p.size = r.size
	var l := adatta(t, r.size.x - 30, px, CARTA, font_titoli)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	metti(p, l, Rect2(15, 0, r.size.x - 30, r.size.y))
	return p
