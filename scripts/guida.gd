class_name Guida
extends RefCounted
## Il tutorial: una partita vera a quattro, con il primo round preparato e una spiegazione a ogni passo.
## Poi si continua da soli, con un consiglio diverso per ogni tipo di decisione.

const AVVERSARI := ["Ginevra", "Baldovino", "Ser Ferrante"]
## primo coperto (il Mago), poi gli scoperti (Assassino e Condottiero), poi quelli che girano
const PILA := ["mago", "assassino", "condottiero", "mercante", "re", "ladro", "vescovo", "architetto"]
const MANI := [["taverna", "mercato", "maniero", "tempio"], ["castello", "chiesa", "torre_guardia", "emporio"],
	["palazzo", "monastero", "prigione", "taverna"], ["maniero", "molo", "caserma", "tempio"]]
const MAZZO := ["emporio", "cattedrale", "porto", "chiesa", "mercato", "castello", "torre_guardia", "taverna"]
## scelte degli avversari nel primo round: personaggio, poi bersagli
const COPIONE := {1: "re", 2: "ladro", 3: "vescovo"}

const PASSI := [
	{"tit": "Benvenuto in città!", "avanti": true, "t": "Il Re cerca un nuovo [b]Maestro Costruttore[/b]. Ognuno di voi costruisce la sua città, un quartiere alla volta.\n\nQuando qualcuno arriva a [b]7 quartieri[/b] si finisce il round e si contano i punti: ogni quartiere vale quanto è costato."},
	{"tit": "Il tavolo", "avanti": true, "t": "In alto c'è la fila dei [b]personaggi[/b], dal rango 1 al rango 8. Sotto, le città dei quattro giocatori, con l'oro {oro} e le carte in mano {carta}.\n\nIn basso trovi la tua mano: 4 quartieri. Hai anche 2 monete."},
	{"tit": "Ogni round: scegli chi sarai", "avanti": true, "t": "All'inizio di ogni round ognuno sceglie in segreto un [b]personaggio[/b]. Chi ha la corona {corona} sceglie per primo: adesso sei tu.\n\nAlcuni personaggi si scartano: l'Assassino e il Condottiero sono scoperti (e quindi non li ha nessuno), uno è coperto."},
	{"tit": "Scegli il Mercante", "scopo": "scelta", "mossa": "mercante", "t": "Ogni personaggio ha un potere. Il [b]Mercante[/b] riceve 1 moneta in più, più 1 moneta per ogni quartiere [b]commerciale[/b] (verde) della sua città.\n\nNella tua mano ci sono una Taverna e un Mercato, commerciali: tocca la carta del Mercante."},
	{"tit": "Gli altri scelgono", "avanti": true, "dopo": true, "t": "Ora la pila dei personaggi passa agli altri, in senso orario. Ognuno prende il suo in segreto; l'ultimo personaggio rimasto viene scartato coperto.\n\nNessuno sa chi ha preso chi: si scopre solo quando vengono chiamati."},
	{"tit": "Si chiamano i personaggi", "avanti": true, "fase": "turni", "t": "Adesso si chiamano i personaggi [b]in ordine di rango[/b]: 1, 2, 3... Chi ha il personaggio chiamato lo rivela e gioca il suo turno.\n\nGuarda la fila in alto: il personaggio di turno ha il bordo d'oro, e accanto compare lo stemma di chi lo ha."},
	{"tit": "Derubato!", "scopo": "azione", "mossa": "oro", "t": "Il [b]Ladro[/b] aveva nominato il Mercante: appena ti sei rivelato ti ha preso tutto l'oro! Per questo conviene non tenere troppe monete.\n\nOgni turno comincia [b]raccogliendo le risorse[/b]: 2 monete, oppure 2 carte da cui tenerne una. Prendi le 2 monete."},
	{"tit": "Costruisci il Mercato", "scopo": "azione", "mossa": "costr", "t": "Poi puoi [b]costruire un quartiere[/b] pagandone il costo, le monete in alto a sinistra della carta.\n\nLe carte che puoi costruire hanno il bordo d'oro: tocca il [b]Mercato[/b] (costa 2)."},
	{"tit": "Riscuoti", "scopo": "azione", "mossa": "rendita", "t": "Hai costruito un quartiere commerciale: adesso la rendita del Mercante è più ricca. Quando un potere dà risorse per i quartieri, conviene usarlo [b]dopo[/b] aver costruito.\n\nPremi Riscuoti: 1 moneta per il Mercato più 1 moneta in più."},
	{"tit": "Fine del turno", "scopo": "azione", "mossa": "fine", "t": "Hai fatto tutto: termina il turno. Puoi usare il potere del personaggio in qualsiasi momento del turno, ma una volta sola.\n\nSe te ne dimentichi, la rendita si riscuote da sola alla fine."},
	{"tit": "Gli altri turni", "avanti": true, "dopo": true, "t": "Restano l'Architetto (scartato coperto, nessuno risponde) e gli altri giocatori che non hanno ancora giocato.\n\nTenere premuto su una carta, o il tasto destro, la mostra grande con la spiegazione."},
	{"tit": "Un nuovo round", "avanti": true, "fase": "scelta2", "t": "Il Re ha preso la corona: adesso sceglie per primo Ginevra. Da qui giochi da solo.\n\nSe non sai che cosa fare premi [b]Consiglio[/b] in alto: ti segno in verde la mossa che farei io e ti dico perché."},
]

var q := 0

func giocatori(nome: String, volto: int) -> Array:
	var gg := [{"uid": "io", "nome": nome, "col": volto, "volto": volto}]
	var V := range(8).filter(func(x): return x != volto)
	for k in 3:
		gg.append({"nome": AVVERSARI[k], "ia": true, "liv": 2, "col": V[k], "volto": V[k]})
	return gg

func opzioni() -> Dictionary:
	return {"pers": Motore.BASE.duplicate(), "speciali": Motore.SPECIALI_BASE, "corona": 0, "pila": PILA, "mani": MANI, "mazzo": MAZZO}

func passo() -> Dictionary:
	return PASSI[q] if q < PASSI.size() else {}

func avanti() -> void:
	q += 1

func fatto(scopo: String) -> void:
	var p := passo()
	if p.has("scopo") and p.scopo == scopo:
		q += 1

func _pronto(m: Motore, p: Dictionary) -> bool:
	match p.get("fase", ""):
		"turni":
			return m.S.fase == "turni"
		"scelta2":
			return m.S.round >= 2
	if p.get("dopo", false):
		return true
	return true

## Il tutorial ferma i giocatori artificiali mentre si legge una spiegazione
func ferma(m: Motore) -> bool:
	var p := passo()
	return not p.is_empty() and p.get("avanti", false) and _pronto(m, p)

func per_tavolo(m: Motore, d: Variant) -> Dictionary:
	var p := passo()
	if not p.is_empty():
		if not _pronto(m, p):
			return {}
		if p.get("avanti", false):
			return {"tit": p.tit, "t": p.t, "avanti": true}
		if d != null and d.scopo == p.scopo:
			return {"tit": p.tit, "t": p.t, "avanti": false}
		return {}
	if d == null:
		return {}
	var t: String = {
		"scelta": "Pensa a che cosa ti serve: oro (Mercante, Re, Vescovo con i loro quartieri), carte (Architetto, Mago) o colpire gli altri (Assassino, Ladro, Condottiero).",
		"azione": "Raccogli le risorse, costruisci il quartiere migliore e usa il potere del tuo personaggio al momento giusto.",
		"tieni": "Tieni il quartiere che potrai costruire presto, o quello di un tipo che ancora ti manca: avere tutti e 5 i tipi vale 3 punti.",
		"assassina": "Colpisci il personaggio che renderebbe di più a chi è in testa: spesso il Mercante o l'Architetto.",
		"deruba": "Nomina il personaggio di chi ha più oro.",
		"condottiero": "Distruggere costa il prezzo del quartiere meno 1: conviene colpire chi sta per completare la città.",
	}.get(str(d.scopo), "")
	if t == "":
		return {}
	return {"tit": "Consiglio", "t": t, "avanti": false}

## Le mosse degli avversari nel primo round
func copione(m: Motore) -> Array:
	var d: Dictionary = m.S.pend
	if m.S.round != 1:
		return []
	var i: int = d.i
	match str(d.scopo):
		"scelta":
			if COPIONE.has(i):
				for k in d.o.size():
					if Motore.pid(d.o[k].p) == COPIONE[i]:
						return [k]
		"deruba":
			for k in d.o.size():
				if Motore.pid(d.o[k].p) == "mercante":
					return [k]
	return []

## Mossa suggerita nei passi guidati (si segna in verde)
func mossa(d: Variant) -> Array:
	var p := passo()
	if d == null or p.is_empty() or not p.has("mossa") or d.scopo != p.get("scopo", ""):
		return []
	for k in d.o.size():
		var o: Dictionary = d.o[k]
		if o.has("p") and Motore.pid(o.p) == p.mossa:
			return [k]
		if o.get("a", "") == p.mossa:
			if p.mossa != "costr" or Motore.Q[o.q].id == "mercato":
				return [k]
	return []
