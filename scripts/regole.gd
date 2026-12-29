class_name Regole
## Il regolamento completo, illustrato con le carte. Ogni pagina ha due colonne (s e d) di blocchi:
## h titoletto, p testo, n nota in riquadro, c carte quartiere, k carte personaggio, g gettoni (con l'altezza).

static func pagine() -> Array:
	var P := [
{"t": "Il gioco in breve", "s": [
	["p", "Il vecchio Re cerca un nuovo [b]Maestro Costruttore[/b]. Chi costruirà la città più splendida del regno avrà il titolo e la gloria."],
	["h", "Che cosa si fa"],
	["p", "Ogni giocatore costruisce la sua città davanti a sé, mettendo in gioco carte [b]quartiere[/b]. Ogni quartiere costa monete d'oro e a fine partita vale altrettanti punti."],
	["p", "All'inizio di ogni round tutti scelgono in segreto un [b]personaggio[/b]. I personaggi agiscono in ordine di rango, ognuno con il suo potere: c'è chi ruba, chi uccide, chi riscuote tasse e chi costruisce più in fretta."],
	["h", "Chi vince"],
	["p", "Quando un giocatore costruisce il [b]settimo quartiere[/b] (l'ottavo in 2 o 3 giocatori) si finisce il round in corso e si contano i punti. Vince chi ne ha di più."],
	], "d": [
	["k", ["assassino", "ladro", "mago", "re"], 230],
	["c", ["castello", "chiesa", "mercato", "fortezza", "biblioteca"], 190],
	["n", "Il bluff è metà del gioco: nessuno sa chi ha scelto chi finché il personaggio non viene chiamato. Indovinare chi ha preso il Mercante o l'Architetto è la chiave per colpire nel segno."],
	["p", "Si gioca da 2 a 8. Con tutti i 27 personaggi e i 30 quartieri speciali dell'edizione 2016 nessuna partita è uguale all'altra."],
	]},
{"t": "Preparazione", "s": [
	["h", "I personaggi"],
	["p", "Si sceglie [b]un personaggio per ogni rango[/b], dall'1 all'8; il rango 9 si aggiunge se si vuole (è obbligatorio con 3 e con 8 giocatori). Gli altri restano nella scatola."],
	["p", "Per la prima partita si usano i personaggi classici: Assassino, Ladro, Mago, Re, Vescovo, Mercante, Architetto e Condottiero."],
	["h", "Il mazzo dei quartieri"],
	["p", "Ai [b]54 quartieri base[/b] si aggiungono [b]14 quartieri speciali[/b] (viola) di costi diversi, e si mescola tutto."],
	["p", "Ognuno riceve [b]4 carte[/b] e [b]2 monete[/b]. Il giocatore più anziano prende la [b]corona[/b] {corona}."],
	], "d": [
	["g", ["assassino", "ladro", "mago", "re", "vescovo", "mercante", "architetto", "condottiero"], 120],
	["h", "I cinque tipi di quartiere"],
	["p", "{nobile} [b]Nobile[/b] (giallo): Maniero, Castello, Palazzo."],
	["p", "{religioso} [b]Religioso[/b] (blu): Tempio, Chiesa, Monastero, Cattedrale."],
	["p", "{commerciale} [b]Commerciale[/b] (verde): Taverna, Mercato, Emporio, Molo, Porto, Municipio."],
	["p", "{militare} [b]Militare[/b] (rosso): Torre di Guardia, Prigione, Caserma, Fortezza."],
	["p", "{speciale} [b]Speciale[/b] (viola): ognuno ha un effetto suo."],
	["n", "Qui puoi scegliere i personaggi classici, una serie a caso o sceglierli uno per uno; i quartieri speciali possono essere quelli consigliati o 14 a caso fra i 30."],
	]},
{"t": "La scelta dei personaggi", "s": [
	["p", "Chi ha la corona mescola i personaggi e ne scarta alcuni: [b]uno coperto[/b] (nessuno sa quale) e, secondo il numero di giocatori, alcuni [b]scoperti[/b] (si sa che non li ha nessuno)."],
	["p", "Poi guarda quelli rimasti, ne tiene uno in segreto e passa gli altri a sinistra. Ognuno fa lo stesso. L'ultimo personaggio rimasto si scarta coperto."],
	["n", "Il personaggio di [b]rango 4[/b] (Re, Imperatore o Patrizio) non si scarta mai scoperto: se esce, se ne scarta un altro e lui torna nel mazzetto."],
	["h", "Quanti scartati"],
	["p", "Con 8 personaggi: 4 giocatori, 2 scoperti; 5 giocatori, 1 scoperto; 6 e 7 giocatori, nessuno scoperto. Sempre 1 coperto."],
	["p", "Con 9 personaggi (rango 9): 4 giocatori, 3 scoperti; 5 giocatori, 2; 6 giocatori, 1; 7 e 8 giocatori, nessuno. Sempre 1 coperto."],
	], "d": [
	["k", ["dorso", "vescovo", "mercante"], 220],
	["h", "L'ultimo giocatore"],
	["p", "Con 7 giocatori e 8 personaggi, o con 8 giocatori e 9 personaggi, al settimo (o all'ottavo) resterebbe una carta sola: riceve anche il personaggio scartato coperto all'inizio e sceglie fra i due."],
	["h", "Si chiamano i personaggi"],
	["p", "Chi ha la corona chiama i personaggi in ordine: 1, 2, 3... Chi ha il personaggio chiamato lo rivela e gioca il suo turno. Se nessuno risponde, si passa al successivo."],
	["p", "Il personaggio [b]assassinato[/b] non risponde e salta il turno: si rivela solo alla fine del round."],
	]},
{"t": "Partite a 2 e 3 giocatori", "s": [
	["p", "In 2 e 3 giocatori ognuno ha [b]due personaggi[/b] per round e gioca due turni, uno per ciascuno. L'oro, la mano e la città sono gli stessi per entrambi; il potere di un personaggio vale solo nel suo turno."],
	["p", "La città è completa con [b]8 quartieri[/b]."],
	["h", "In due"],
	["p", "Si usano i ranghi da 1 a 8, senza Imperatore. Si scarta 1 personaggio coperto; chi ha la corona ne prende 1 fra 7 e passa. Da lì in poi ognuno ne tiene 1, ne scarta 1 coperto e passa il resto."],
	], "d": [
	["h", "In tre"],
	["p", "Si usano 9 personaggi (il rango 9 è obbligatorio, ma non la Regina). Si scarta 1 personaggio coperto. Il primo ne tiene 1 fra 8, il secondo 1 fra 7; il terzo ne tiene 1 e ne scarta 1 coperto. Poi si fa un secondo giro: ognuno prende il secondo personaggio e l'ultimo rimasto si scarta coperto."],
	["n", "Con pochi giocatori il bluff conta ancora di più: sai che l'avversario ha due dei personaggi che non hai visto passare."],
	["k", ["re", "architetto"], 240],
	]},
{"t": "Il turno di un personaggio", "s": [
	["h", "1. Raccogli le risorse (obbligatorio)"],
	["p", "Prendi [b]2 monete[/b] {oro} dalla banca, oppure [b]pesca 2 carte[/b], tienine una e metti l'altra in fondo al mazzo."],
	["h", "2. Costruisci (facoltativo)"],
	["p", "Puoi costruire [b]un quartiere[/b] della tua mano pagando il suo costo. Il quartiere entra nella tua città. Alcuni personaggi possono costruirne di più (Architetto 3, Studioso e Veggente 2), il Navigatore nessuno."],
	["n", "Non si possono avere due quartieri con lo stesso nome nella propria città (salvo la Cava e lo Stregone)."],
	], "d": [
	["h", "3. Usa il potere (facoltativo)"],
	["p", "Ogni potere si usa [b]una volta per turno[/b], nel momento scritto sulla carta; se non è scritto, quando vuoi."],
	["p", "Molti personaggi danno [b]una moneta o una carta per ogni quartiere[/b] di un tipo: conviene usarli [b]dopo[/b] aver costruito un quartiere di quel tipo."],
	["n", "In questa versione la rendita dei quartieri non si perde: se te ne dimentichi viene riscossa da sola alla fine del turno, perché conviene sempre."],
	["c", ["maniero", "castello", "palazzo"], 200],
	]},
{"t": "Fine della partita", "s": [
	["p", "Quando un giocatore ha [b]7 quartieri[/b] (8 in 2 e 3 giocatori) la sua città è completa: si finisce il round in corso e poi si contano i punti. Una città può superare i 7 quartieri."],
	["h", "Il punteggio"],
	["p", "- 1 punto per ogni moneta del costo dei tuoi quartieri;"],
	["p", "- [b]3 punti[/b] se hai almeno un quartiere di ognuno dei 5 tipi;"],
	["p", "- [b]4 punti[/b] al primo che ha completato la città, [b]2 punti[/b] a chi l'ha completata dopo, nello stesso round;"],
	["p", "- i punti extra dei quartieri speciali."],
	], "d": [
	["p", "In caso di parità vince chi ha rivelato il personaggio di rango più alto nell'ultimo round."],
	["n", "Il Quartiere Infestato conta come il tipo che ti conviene di più: lo sceglie il gioco per te. Gli abbellimenti dell'Artista aggiungono 1 al costo, e quindi 1 punto."],
	["c", ["porta_drago", "pozzo", "basilica", "statua"], 220],
	]},
	]
	# i personaggi, tre ranghi per pagina
	for gruppo in [[1, 2, 3], [4, 5, 6], [7, 8, 9]]:
		var s := []
		var d := []
		for r in gruppo:
			var col: Array = s if r == gruppo[0] or (r == gruppo[1] and false) else d
			if r == gruppo[1]:
				col = s
			col.append(["h", "Rango %d" % r])
			var ids := Motore.P.filter(func(p): return p.rango == r).map(func(p): return p.id)
			col.append(["g", ids, 100])
			for p in Motore.P:
				if p.rango == r:
					col.append(["p", "[b]%s[/b]: %s" % [p.nome, p.testo]])
		P.append({"t": "Personaggi: ranghi %d-%d" % [gruppo[0], gruppo[2]], "s": s, "d": d})
	# i quartieri speciali, dieci per pagina
	var sp := Motore.Q.filter(func(q): return q.tipo == 4)
	sp.sort_custom(func(a, b): return a.nome < b.nome)
	for k in 3:
		var parte := sp.slice(k * 10, k * 10 + 10)
		var s := [["c", parte.slice(0, 5).map(func(q): return q.id), 190]]
		var d := [["c", parte.slice(5, 10).map(func(q): return q.id), 190]]
		for j in parte.size():
			var q: Dictionary = parte[j]
			(s if j < 5 else d).append(["p", "[b]%s[/b] (%d): %s" % [q.nome, q.costo, q.testo]])
		P.append({"t": "Quartieri speciali %d" % (k + 1), "s": s, "d": d})
	P.append({"t": "I quartieri base", "s": [
		["p", "Il mazzo base ha 54 quartieri: 12 nobili, 11 religiosi, 20 commerciali e 11 militari. Il numero fra parentesi dice quante copie ci sono."],
		["c", ["maniero", "castello", "palazzo"], 170],
		["p", "{nobile} Maniero 3 (5), Castello 4 (4), Palazzo 5 (3)."],
		["c", ["tempio", "chiesa", "monastero", "cattedrale"], 170],
		["p", "{religioso} Tempio 1 (3), Chiesa 2 (3), Monastero 3 (3), Cattedrale 5 (2)."],
		], "d": [
		["c", ["taverna", "mercato", "emporio", "molo", "porto", "municipio"], 150],
		["p", "{commerciale} Taverna 1 (5), Mercato 2 (4), Emporio 2 (3), Molo 3 (3), Porto 4 (3), Municipio 5 (2)."],
		["c", ["torre_guardia", "prigione", "caserma", "fortezza"], 170],
		["p", "{militare} Torre di Guardia 1 (3), Prigione 2 (3), Caserma 3 (3), Fortezza 5 (2)."],
		]})
	P.append({"t": "Domande e casi particolari", "s": [
		["p", "[b]Si può nominare un personaggio scartato?[/b] L'Assassino e il Ladro possono nominare qualsiasi personaggio, anche uno che nessuno ha; qui quelli scartati scoperti sono segnati come inutili."],
		["p", "[b]Il Ladro[/b] non può derubare il rango 1, il personaggio assassinato né quello stregato. Ruba nel momento in cui il derubato si rivela, prima che raccolga le risorse."],
		["p", "[b]Il Re assassinato[/b] salta il turno, ma alla fine del round prende comunque la corona come erede."],
		["p", "[b]Il Condottiero, il Diplomatico e il Maresciallo[/b] non possono agire su una città completa, sul Torrione né sui quartieri del Vescovo (se il Vescovo non è stato assassinato)."],
		["p", "[b]I quartieri distrutti[/b] vanno in fondo al mazzo."],
		], "d": [
		["p", "[b]La Strega[/b] raccoglie le risorse e sospende il turno. Quando il personaggio stregato viene chiamato, il suo giocatore raccoglie le risorse e basta; poi la Strega gioca il resto del turno con il potere di quel personaggio, con la sua mano, il suo oro e la sua città."],
		["p", "[b]Il Magistrato[/b] può confiscare solo il primo quartiere pagato nel turno del personaggio col mandato; il costruttore riprende l'oro speso."],
		["p", "[b]Il Ricattatore[/b]: chi è minacciato, appena rivelato, sceglie se pagare metà del suo oro (per difetto). Se non paga, il Ricattatore può girare la minaccia: con il fiore prende tutto."],
		["p", "[b]L'Esattore[/b]: chi costruisce nel suo turno mette 1 moneta sul gettone; l'Esattore la prende quando gioca."],
		]})
	P.append({"t": "Consigli di strategia", "s": [
		["p", "[b]Non tenere troppo oro[/b]: il Ladro e il Ricattatore puntano a chi è ricco. Spendi, oppure prendi tu il Ladro."],
		["p", "[b]Indovina chi ha chi[/b]: ricorda quali personaggi hai visto passare. Quelli che non hai visto li ha preso chi sceglieva prima di te."],
		["p", "[b]L'Assassino[/b] rende di più contro i personaggi che creano ricchezza, come il Mercante e l'Architetto. Uccidere il Re rende poco: la corona la prende lo stesso."],
		["p", "[b]Varia i tipi di quartiere[/b]: i 3 punti dei 5 tipi valgono quanto un quartiere."],
		], "d": [
		["p", "[b]Vicino alla fine[/b] il Vescovo protegge la città dal Condottiero; e chi sta per completarla diventa il bersaglio di tutti."],
		["p", "[b]Architetto[/b]: prendilo quando hai oro e carte da costruire; se un avversario ha molto oro, non lasciarglielo."],
		["p", "[b]Carte o oro?[/b] Pesca quando la mano è povera, prendi l'oro quando hai già qualcosa da costruire."],
		["n", "Il pulsante [b]Consiglio[/b] mostra in verde la mossa che farebbe un giocatore esperto e spiega il perché."],
		]})
	P.append({"t": "Come si gioca qui", "s": [
		["p", "[b]Le carte sono i comandi[/b]: tocca un personaggio per sceglierlo, un quartiere della mano col bordo d'oro per costruirlo, una carta in una finestra per sceglierla. Tieni premuto (o tasto destro) per vederla grande."],
		["p", "[b]Contro la IA[/b]: da 1 a 7 avversari, tre livelli di bravura."],
		["p", "[b]Tavolo sulla TV[/b]: lo schermo grande mostra il tavolo; ognuno inquadra il QR code e gioca dal telefono, dove vede la sua mano e i suoi personaggi."],
		["p", "[b]Online[/b]: apri una stanza e dai il codice di 4 lettere agli amici."],
		], "d": [
		["p", "[b]Salvataggi[/b]: la partita si salva da sola nel browser e su Firebase. Con il codice di 6 lettere del Menu la riprendi da un altro dispositivo."],
		["p", "[b]Fine partita[/b]: conteggio dei punti voce per voce, replay continuo di come sono cresciute le città e il LOG completo da scaricare, utile per allenare la IA."],
		["n", "I nomi italiani dei personaggi e dei quartieri sono tradotti dall'edizione inglese del modulo e possono differire da quelli dell'edizione italiana."],
		]})
	return P

static func spiega_personaggio(id: String) -> String:
	return {
		"assassino": "Si usa subito: il personaggio nominato, se qualcuno lo ha, non risponderà alla chiamata.",
		"strega": "Prima raccogli le risorse; poi il tuo turno si ferma. Se il personaggio stregato non è in gioco, non riprendi il turno.",
		"magistrato": "Tre mandati su tre personaggi diversi, uno solo firmato. Nessuno sa quale.",
		"ladro": "Non puoi derubare il rango 1, l'assassinato o lo stregato.",
		"ricattatore": "Due minacce, una con il fiore. Non puoi minacciare il rango 1, l'assassinato o lo stregato.",
		"spia": "Vedi tutta la mano del giocatore scelto.",
		"mago": "Se scambi la mano con un giocatore che non ha carte, gli dai le tue e resti senza.",
		"stregone": "Costruire la carta presa non conta nel limite di costruzioni.",
		"veggente": "Le carte si prendono a caso; poi ne ridai una a ciascuno, a tua scelta.",
		"re": "Prende la corona appena viene chiamato; se è assassinato la prende alla fine del round.",
		"imperatore": "Dare la corona è obbligatorio: se non lo fai, te lo chiede il gioco a fine turno.",
		"patrizio": "Prende la corona appena viene chiamato.",
		"vescovo": "La protezione vale per tutto il round, se non sei stato assassinato.",
		"abate": "Il più ricco ti dà 1 moneta solo se tu non sei fra i più ricchi.",
		"cardinale": "Prendi solo le monete che ti mancano per costruire, dando 1 carta per moneta.",
		"mercante": "La moneta in più arriva anche se hai pescato carte.",
		"alchimista": "Riprendi solo l'oro speso per costruire, non quello pagato per altri motivi.",
		"commerciante": "I quartieri commerciali non contano nel limite di costruzioni.",
		"architetto": "Le 2 carte arrivano appena vieni chiamato, comunque tu raccolga le risorse.",
		"navigatore": "Non puoi costruire nemmeno le Scuderie.",
		"studioso": "Se il mazzo ha meno di 7 carte, peschi quelle che ci sono.",
		"condottiero": "Il Torrione, le città complete e i quartieri del Vescovo sono al sicuro. La Grande Muraglia aumenta il prezzo di 1.",
		"diplomatico": "Non puoi prendere un quartiere uguale a uno che hai già, né dare un doppione all'altro.",
		"maresciallo": "Il quartiere preso entra nella tua città; paghi il suo costo al vecchio proprietario.",
		"regina": "Le 3 monete arrivano anche se il rango 4 è stato assassinato, purché qualcuno lo abbia.",
		"artista": "Un quartiere abbellito vale 1 punto in più e costa 1 in più da distruggere.",
		"esattore": "Si paga una volta per turno, solo se si ha almeno una moneta dopo aver costruito.",
	}.get(id, "")

static func spiega_quartiere(id: String) -> String:
	return {
		"cripta": "Resta nella mano fino alla fine: i 3 punti li dà solo se è ancora in mano.",
		"monumento": "Con il Monumento bastano 6 carte per completare la città.",
		"infestato": "A fine partita il gioco lo conta come il tipo che ti dà più punti.",
		"scuola_magia": "Il gioco la conta come il tipo giusto per la rendita del tuo personaggio.",
		"teatro": "Lo scambio avviene alla cieca, dopo la scelta di tutti.",
		"armeria": "Si può usare su qualsiasi quartiere che non sia in una città completa, anche del Vescovo.",
		"impalcatura": "Distrutta l'Impalcatura, il quartiere che costruisci al suo posto è gratis.",
		"necropoli": "Distruggi uno dei tuoi quartieri invece di pagare.",
		"covo_ladri": "Le carte date vanno in fondo al mazzo.",
		"museo": "Le carte sotto il Museo sono coperte e valgono 1 punto ciascuna.",
	}.get(id, "")
