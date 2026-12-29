extends SceneTree
## Carica tutti gli script per scoprire gli errori di sintassi
func _init() -> void:
	for f in ["motore", "ia", "vista", "ui", "carta", "tavolo", "guida", "regole", "rete", "qr", "main", "tocco_testo"]:
		var s = load("res://scripts/%s.gd" % f)
		print(f, " ", "ok" if s != null and s.can_instantiate() else "ERRORE")
	quit()
