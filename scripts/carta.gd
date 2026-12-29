class_name Carta
extends Control
## Una carta o un gettone sul tavolo. Toccandola si sceglie (se è un comando); tenendo premuto o con il
## tasto destro si apre grande.
signal premuta
signal lente

var tex: Texture2D
var scelta := false          # selezionata (bordo rosso)
var luce := Color(0, 0, 0, 0) # bordo luminoso: si può toccare
var spenta := false
var segno := ""              # scritta di traverso (Ucciso, Scartato...)
var segno_col := Color(0.62, 0.13, 0.10)
var badge := ""              # piccolo numero in basso a destra (punti, abbellito)
var comando := false         # toccarla è una mossa
var raggio := 0.05
var _giu := -1.0
var _sopra := false

func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _sopra = true; queue_redraw())
	mouse_exited.connect(func(): _sopra = false; _giu = -1.0; queue_redraw())
	set_process(false)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var rag := int(minf(size.x, size.y) * raggio)
	var o := StyleBoxFlat.new()
	o.bg_color = Color(0, 0, 0, .35)
	o.set_corner_radius_all(rag)
	o.shadow_color = Color(0, 0, 0, .45)
	o.shadow_size = int(3 + size.x * .03)
	o.shadow_offset = Vector2(1, 3)
	draw_style_box(o, r.grow(-1))
	if luce.a > 0 or scelta:
		var b := StyleBoxFlat.new()
		var c := UI.ROSSO if scelta else luce
		b.bg_color = c
		b.set_corner_radius_all(rag + 6)
		b.set_expand_margin_all(8 if scelta else (7 if _sopra and comando else 4))
		b.shadow_color = Color(c, .6)
		b.shadow_size = 14 if scelta or (_sopra and comando) else 6
		draw_style_box(b, r)
	if tex:
		draw_texture_rect(tex, r, false, Color(.50, .48, .46) if spenta else Color.WHITE)
	if _sopra and comando and not scelta:
		draw_rect(r, Color(1, .95, .7, .10))
	if segno != "":
		var px := int(clampf(size.x * .2, 12, 40))
		var w := UI.font_titoli_forte.get_string_size(segno, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var h := px * 1.5
		draw_set_transform(size / 2, -0.35, Vector2.ONE)
		draw_rect(Rect2(-w / 2 - 10, -h / 2, w + 20, h), Color(segno_col, .92))
		draw_string(UI.font_titoli_forte, Vector2(-w / 2, px * .36), segno, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UI.CARTA)
		draw_set_transform(Vector2.ZERO)
	if badge != "":
		var d := clampf(size.x * .34, 18, 46)
		var c := Vector2(size.x - d * .45, size.y - d * .45)
		draw_circle(c, d * .5, UI.ROSSO)
		draw_arc(c, d * .5, 0, TAU, 24, UI.ORO, 2.0)
		UI.numero(self, c, badge, int(d * .55), UI.CARTA, UI.INCHIOSTRO)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			lente.emit()
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_giu = 0.0
				set_process(true)
			elif _giu >= 0.0:
				_giu = -1.0
				set_process(false)
				if Rect2(Vector2.ZERO, size).has_point(e.position):
					if comando:
						premuta.emit()
					else:
						lente.emit()
			accept_event()

func _process(dt: float) -> void:
	if _giu < 0.0:
		set_process(false)
		return
	_giu += dt
	if _giu > .55:
		_giu = -1.0
		set_process(false)
		lente.emit()

static func crea(t: Texture2D, r: Rect2) -> Carta:
	var c := Carta.new()
	c.tex = t
	c.position = r.position
	c.size = r.size
	return c
