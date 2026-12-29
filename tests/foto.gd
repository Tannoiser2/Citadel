extends SceneTree
## Fotografie dell'interfaccia per controllarla a varie risoluzioni.
## xvfb-run godot --path . -s tests/foto.gd -- LARGxALT cartella scena [avversari] [seme]
var main
var cart := ""
var pref := ""

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	pref = a[0]
	DirAccess.make_dir_recursive_absolute(cart)
	RenderingServer.render_loop_enabled = false
	_giro.call_deferred(a)

func scatta(n: String) -> void:
	# si disegna solo prima della foto (serve --fixed-fps; da togliere se il gioco avrà particelle GPU)
	for i in 20:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [cart, pref, n], .88)
	RenderingServer.render_loop_enabled = false

## fa giocare la IA finché la decisione è mia e del tipo chiesto
func avanza(scopo: String, round_min := 1) -> void:
	var lim := 3000
	while lim > 0 and not main.m.S.fine:
		lim -= 1
		var d: Dictionary = main.m.S.pend
		if d.i == 0 and str(d.scopo) == scopo and main.m.S.round >= round_min:
			break
		main.m.rispondi(d.i, IA.scegli(main.m, d.i))
	main._cambiato()

func _giro(a: Array) -> void:
	seed(int(a[4]) if a.size() > 4 else 7)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var p: PackedStringArray = a[0].split("x")
	DisplayServer.window_set_size(Vector2i(int(p[0]), int(p[1])))
	root.size = Vector2i(int(p[0]), int(p[1]))
	await process_frame
	var sc: String = a[2]
	var n := int(a[3]) if a.size() > 3 else 3
	main.scelte.ia = n
	main.scelte.nome = "Stefano"
	match sc:
		"copertina":
			main._copertina()
			await scatta("copertina")
		"menu":
			main._menu()
			await scatta("menu")
			main._prepara("ia")
			await scatta("prepara")
		"gioco":
			main.modo = "ia"
			main._avvia_partita()
			await scatta("scelta")
			avanza("azione")
			await scatta("turno")
			avanza("azione", 3)
			main.m.rispondi(0, [0])
			main._cambiato()
			await scatta("turno_dopo")
			main._lente("p", 4)
			await scatta("lente")
		"bersaglio":
			main.scelte.pers_modo = "base"
			main.modo = "ia"
			main._avvia_partita()
			# si forza l'Assassino per vedere la scelta del bersaglio
			var lim := 2000
			while lim > 0:
				lim -= 1
				var d: Dictionary = main.m.S.pend
				if d.i == 0 and d.scopo == "assassina":
					break
				if d.i == 0 and d.scopo == "scelta":
					var k := 0
					for j in d.o.size():
						if Motore.pid(d.o[j].p) == "assassino":
							k = j
					main.m.rispondi(0, [k])
					continue
				if d.i == 0 and d.scopo == "azione":
					var ab := IA._trova(d, "ab")
					main.m.rispondi(0, [ab if ab >= 0 else IA.scegli(main.m, 0)[0]])
					continue
				main.m.rispondi(d.i, IA.scegli(main.m, d.i))
			main._cambiato()
			await scatta("bersaglio")
		"finale":
			main.modo = "ia"
			main._avvia_partita()
			var lim := 5000
			while not main.m.S.fine and lim > 0:
				lim -= 1
				var d: Dictionary = main.m.S.pend
				main.m.rispondi(d.i, IA.scegli(main.m, d.i))
			main._cambiato()
			await scatta("tavolo_fine")
			main._apri("finale")
			await scatta("finale")
			main._apri("replay")
			main._replay = 12
			main._finestra_replay()
			await scatta("replay")
		"posti":
			main.scelte.posti = main._posti_predefiniti()
			main.scelte.posti[0].tipo = "ia"
			main.scelte.posti[0].liv = 3
			main.scelte.posti[4].tipo = "umano"
			main.scelte.posti[5].tipo = "ia"
			main._prepara_posti()
			await scatta("posti")
			# due umani: il sipario
			main.scelte.posti[0].tipo = "umano"
			main.modo = "ia"
			main._avvia_partita()
			var lim := 200
			while lim > 0 and main.m.S.g[main.m.S.pend.i].ia:
				lim -= 1
				main.m.rispondi(main.m.S.pend.i, IA.scegli(main.m, main.m.S.pend.i))
			main._cambiato()
			await scatta("sipario")
			main._confermato = main.m.S.g[main.m.S.pend.i].uid
			main.finestra = ""
			main._aggiorna()
			await scatta("sipario_dopo")
			# solo IA
			for x in main.scelte.posti:
				if x.tipo == "umano":
					x.tipo = "ia"
			main._prepara_posti()
			await scatta("posti_soloia")
			main._avvia_partita()
			for k in 60:
				var d: Dictionary = main.m.S.pend
				main.m.rispondi(d.i, IA.scegli(main.m, d.i))
			main._cambiato()
			await scatta("soloia")
		"regole":
			main._menu()
			for k in [0, 2, 6, 9, 12, 15]:
				main._pag = k
				main._apri("regole")
				await scatta("regole_%d" % k)
		"tutorial":
			main._avvia_tutorial()
			await scatta("tut0")
			for k in 3:
				main._comando("guida")
			await scatta("tut_scelta")
		"tv":
			main.modo = "tv"
			main.posti = []
			for k in n + 1:
				main.posti.append({"uid": "" if k > 0 else "x1", "nome": main.NOMI_IA[k], "ia": k > 0, "volto": k})
			main._avvia_partita()
			avanza("azione", 2)
			main.m.rispondi(0, [0])
			main._cambiato()
			await scatta("tv")
	quit()
