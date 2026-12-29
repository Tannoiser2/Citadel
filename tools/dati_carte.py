#!/usr/bin/env python3
"""Dati di tutte le carte di Citadels (edizione 2016) in italiano.

Indice nel foglio del modulo TTS (ordine alfabetico inglese), nome italiano, tipo, costo, copie e testi.
Tipi dei quartieri: 0 nobile, 1 religioso, 2 commerciale, 3 militare, 4 speciale.
Nei testi **parola** va in grassetto maiuscoletto (come i tipi stampati sulle carte originali).
Il segno | divide i due riquadri del testo dei personaggi (abilità e rendita).
Uso: python3 tools/dati_carte.py  (scrive assets/dati/carte.json)
"""
import json, os

# id, nome inglese, nome italiano, tipo, costo, copie, indice nel foglio, testo
QUARTIERI = [
    ("maniero", "Manor", "Maniero", 0, 3, 5, 22, ""),
    ("castello", "Castle", "Castello", 0, 4, 4, 4, ""),
    ("palazzo", "Palace", "Palazzo", 0, 5, 3, 30, ""),
    ("tempio", "Temple", "Tempio", 1, 1, 3, 41, ""),
    ("chiesa", "Church", "Chiesa", 1, 2, 3, 6, ""),
    ("monastero", "Monastery", "Monastero", 1, 3, 3, 25, ""),
    ("cattedrale", "Cathedral", "Cattedrale", 1, 5, 2, 5, ""),
    ("taverna", "Tavern", "Taverna", 2, 1, 5, 40, ""),
    ("mercato", "Market", "Mercato", 2, 2, 4, 24, ""),
    ("emporio", "Trading Post", "Emporio", 2, 2, 3, 45, ""),
    ("molo", "Docks", "Molo", 2, 3, 3, 7, ""),
    ("porto", "Harbor", "Porto", 2, 4, 3, 15, ""),
    ("municipio", "Town Hall", "Municipio", 2, 5, 2, 44, ""),
    ("torre_guardia", "Watchtower", "Torre di Guardia", 3, 1, 3, 46, ""),
    ("prigione", "Prison", "Prigione", 3, 2, 3, 33, ""),
    ("caserma", "Barracks", "Caserma", 3, 3, 3, 1, ""),
    ("fortezza", "Fortress", "Fortezza", 3, 5, 2, 11, ""),
    # speciali
    ("armeria", "Armory", "Armeria", 4, 3, 1, 0, "Durante il tuo turno, distruggi l'Armeria per distruggere 1 quartiere a tua scelta."),
    ("basilica", "Basilica", "Basilica", 4, 4, 1, 2, "A fine partita, 1 punto in più per ogni quartiere della tua città con costo dispari."),
    ("campidoglio", "Capitol", "Campidoglio", 4, 5, 1, 3, "Se a fine partita hai almeno 3 quartieri dello stesso tipo, 3 punti in più."),
    ("porta_drago", "Dragon Gate", "Porta del Drago", 4, 6, 1, 8, "A fine partita, 2 punti in più."),
    ("fabbrica", "Factory", "Fabbrica", 4, 5, 1, 9, "Paghi 1 moneta in meno per costruire ogni altro quartiere **speciale**."),
    ("impalcatura", "Framework", "Impalcatura", 4, 3, 1, 12, "Puoi costruire un quartiere distruggendo l'Impalcatura invece di pagarne il costo."),
    ("miniera", "Gold Mine", "Miniera d'Oro", 4, 6, 1, 13, "Se prendi oro quando raccogli le risorse, ricevi 1 moneta in più."),
    ("muraglia", "Great Wall", "Grande Muraglia", 4, 6, 1, 14, "Il personaggio di rango 8 paga 1 moneta in più per agire sugli altri quartieri della tua città."),
    ("infestato", "Haunted Quarter", "Quartiere Infestato", 4, 2, 1, 16, "A fine partita, conta come un tipo di quartiere a tua scelta."),
    ("tesoro", "Imperial Treasury", "Tesoro Imperiale", 4, 5, 1, 17, "A fine partita, 1 punto in più per ogni moneta che possiedi."),
    ("torre_avorio", "Ivory Tower", "Torre d'Avorio", 4, 5, 1, 18, "Se a fine partita è l'unico quartiere **speciale** della tua città, 5 punti in più."),
    ("torrione", "Keep", "Torrione", 4, 3, 1, 19, "Il personaggio di rango 8 non può usare la sua abilità sul Torrione."),
    ("laboratorio", "Laboratory", "Laboratorio", 4, 5, 1, 20, "Una volta per turno, scarta 1 carta dalla mano per ricevere 2 monete."),
    ("biblioteca", "Library", "Biblioteca", 4, 6, 1, 21, "Se peschi carte quando raccogli le risorse, le tieni tutte."),
    ("sala_mappe", "Map Room", "Sala delle Mappe", 4, 5, 1, 23, "A fine partita, 1 punto in più per ogni carta che hai in mano."),
    ("monumento", "Monument", "Monumento", 4, 4, 1, 26, "Non puoi costruirlo se hai 5 o più quartieri. Conta come 2 quartieri per completare la città."),
    ("museo", "Museum", "Museo", 4, 4, 1, 27, "Una volta per turno, metti 1 carta della mano coperta sotto il Museo. A fine partita, 1 punto per ognuna."),
    ("necropoli", "Necropolis", "Necropoli", 4, 5, 1, 28, "Puoi costruirla distruggendo 1 quartiere della tua città invece di pagarne il costo."),
    ("osservatorio", "Observatory", "Osservatorio", 4, 4, 1, 29, "Se peschi carte quando raccogli le risorse, ne peschi 3 invece di 2."),
    ("parco", "Park", "Parco", 4, 6, 1, 31, "Se a fine turno non hai carte in mano, ne peschi 2."),
    ("ospizio", "Poor House", "Ospizio", 4, 4, 1, 32, "Se a fine turno non hai monete, ne ricevi 1."),
    ("cava", "Quarry", "Cava", 4, 5, 1, 34, "Puoi costruire quartieri uguali a quelli che hai già nella tua città."),
    ("scuola_magia", "School of Magic", "Scuola di Magia", 4, 6, 1, 35, "Per le abilità che danno risorse per i quartieri, conta come il tipo che preferisci."),
    ("cripta", "Secret Vault", "Cripta Segreta", 4, 0, 1, 36, "Non si può costruire. A fine partita, se ce l'hai in mano, mostrala: 3 punti in più."),
    ("fucina", "Smithy", "Fucina", 4, 5, 1, 37, "Una volta per turno, paga 2 monete per pescare 3 carte."),
    ("scuderie", "Stables", "Scuderie", 4, 2, 1, 38, "Costruire le Scuderie non conta nel limite di costruzioni del turno."),
    ("statua", "Statue", "Statua", 4, 3, 1, 39, "Se a fine partita hai la corona, 5 punti in più."),
    ("teatro", "Theater", "Teatro", 4, 6, 1, 42, "Alla fine di ogni fase di scelta, puoi scambiare il tuo personaggio con quello di un avversario."),
    ("covo_ladri", "Thieves' Den", "Covo dei Ladri", 4, 6, 1, 43, "Paga tutto o parte del costo con carte della mano invece che con l'oro: 1 carta per 1 moneta."),
    ("pozzo", "Wishing Well", "Pozzo dei Desideri", 4, 5, 1, 47, "A fine partita, 1 punto in più per ogni quartiere **speciale** della tua città, compreso questo."),
]

# speciali del gioco base consigliati per la prima partita
SPECIALI_BASE = ["porta_drago", "fabbrica", "infestato", "tesoro", "torrione", "laboratorio", "biblioteca",
                 "sala_mappe", "cava", "scuola_magia", "fucina", "statua", "covo_ladri", "pozzo"]

# id, nome inglese, nome italiano, rango, indice nel foglio, testo
PERSONAGGI = [
    ("assassino", "Assassin", "Assassino", 1, 4, "Nomina un personaggio da assassinare. Il personaggio ucciso salta il turno."),
    ("strega", "Witch", "Strega", 1, 25, "Raccogli le risorse e nomina un personaggio da stregare. Quando viene chiamato, riprendi il tuo turno come quel personaggio."),
    ("magistrato", "Magistrate", "Magistrato", 1, 12, "Assegna i mandati coperti ai gettoni personaggio. Rivela quello firmato per confiscare il primo quartiere che quel giocatore costruisce: gli rendi l'oro pagato."),
    ("ladro", "Thief", "Ladro", 2, 22, "Nomina un personaggio da derubare. Quando viene rivelato, prendi tutto il suo oro."),
    ("ricattatore", "Blackmailer", "Ricattatore", 2, 6, "Assegna le minacce coperte ai gettoni personaggio. Chi è minacciato può darti metà del suo oro per toglierla. Se riveli il fiore, prendi tutto il suo oro."),
    ("spia", "Spy", "Spia", 2, 20, "Nomina un tipo di quartiere e guarda la mano di un giocatore. Per ogni carta di quel tipo, prendi 1 sua moneta e pesca 1 carta."),
    ("mago", "Magician", "Mago", 3, 11, "Scambia la tua mano con quella di un altro giocatore, oppure scarta quante carte vuoi e pescane altrettante."),
    ("stregone", "Wizard", "Stregone", 3, 26, "Guarda la mano di un giocatore e prendi 1 carta: costruiscila subito pagandola o aggiungila alla tua mano.|Puoi costruire quartieri uguali."),
    ("veggente", "Seer", "Veggente", 3, 19, "Prendi a caso 1 carta dalla mano di ogni giocatore, poi dai 1 carta della tua mano a ciascuno di loro.|Puoi costruire fino a 2 quartieri."),
    ("re", "King", "Re", 4, 10, "Prendi la corona.|Ricevi 1 moneta per ogni tuo quartiere **nobile**."),
    ("imperatore", "Emperor", "Imperatore", 4, 9, "Dai la corona a un altro giocatore e prendi 1 sua moneta o 1 sua carta.|Ricevi 1 moneta per ogni tuo quartiere **nobile**."),
    ("patrizio", "Patrician", "Patrizio", 4, 16, "Prendi la corona.|Pesca 1 carta per ogni tuo quartiere **nobile**."),
    ("vescovo", "Bishop", "Vescovo", 5, 5, "Il personaggio di rango 8 non può usare la sua abilità sui tuoi quartieri.|Ricevi 1 moneta per ogni tuo quartiere **religioso**."),
    ("abate", "Abbot", "Abate", 5, 0, "Il giocatore più ricco ti dà 1 moneta.|Ricevi 1 moneta o 1 carta per ogni tuo quartiere **religioso**."),
    ("cardinale", "Cardinal", "Cardinale", 5, 7, "Se ti manca oro per costruire, prendilo da un giocatore dandogli 1 tua carta per ogni moneta.|Pesca 1 carta per ogni tuo quartiere **religioso**."),
    ("mercante", "Merchant", "Mercante", 6, 14, "Ricevi 1 moneta in più.|Ricevi 1 moneta per ogni tuo quartiere **commerciale**."),
    ("alchimista", "Alchemist", "Alchimista", 6, 1, "A fine turno, riprendi tutto l'oro che hai pagato per costruire quartieri in questo turno."),
    ("commerciante", "Trader", "Commerciante", 6, 23, "Puoi costruire quanti quartieri **commerciali** vuoi.|Ricevi 1 moneta per ogni tuo quartiere **commerciale**."),
    ("architetto", "Architect", "Architetto", 7, 2, "Pesca 2 carte in più.|Puoi costruire fino a 3 quartieri."),
    ("navigatore", "Navigator", "Navigatore", 7, 15, "Ricevi 4 monete in più oppure 4 carte in più.|Non puoi costruire quartieri."),
    ("studioso", "Scholar", "Studioso", 7, 18, "Pesca 7 carte, tienine 1 e rimescola le altre nel mazzo.|Puoi costruire fino a 2 quartieri."),
    ("condottiero", "Warlord", "Condottiero", 8, 24, "Distruggi 1 quartiere pagando 1 moneta in meno del suo costo.|Ricevi 1 moneta per ogni tuo quartiere **militare**."),
    ("diplomatico", "Diplomat", "Diplomatico", 8, 8, "Scambia 1 tuo quartiere con 1 quartiere di un altro giocatore, pagandogli la differenza di costo.|Ricevi 1 moneta per ogni tuo quartiere **militare**."),
    ("maresciallo", "Marshal", "Maresciallo", 8, 13, "Prendi un quartiere di costo 3 o meno dalla città di un altro giocatore, pagandogli il suo costo.|Ricevi 1 moneta per ogni tuo quartiere **militare**."),
    ("regina", "Queen", "Regina", 9, 17, "Se sei seduto accanto al personaggio di rango 4, ricevi 3 monete."),
    ("artista", "Artist", "Artista", 9, 3, "Abbellisci fino a 2 tuoi quartieri assegnando a ciascuno 1 tua moneta. Un quartiere si abbellisce una volta sola."),
    ("esattore", "Tax Collector", "Esattore", 9, 21, "Dopo aver costruito, ogni giocatore mette 1 sua moneta sul gettone dell'Esattore.|Prendi tutto l'oro dal gettone dell'Esattore."),
]

TIPI = ["nobile", "religioso", "commerciale", "militare", "speciale"]

if __name__ == "__main__":
    R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    d = {
        "tipi": TIPI,
        "quartieri": [{"id": q[0], "en": q[1], "nome": q[2], "tipo": q[3], "costo": q[4], "copie": q[5], "testo": q[7].replace("**", "")} for q in QUARTIERI],
        "personaggi": [{"id": p[0], "en": p[1], "nome": p[2], "rango": p[3], "testo": p[5].replace("**", "").replace("|", " ")} for p in PERSONAGGI],
        "speciali_base": SPECIALI_BASE,
    }
    os.makedirs(R + "/assets/dati", exist_ok=True)
    with open(R + "/assets/dati/carte.json", "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, indent=1)
    print(len(d["quartieri"]), "quartieri,", sum(q["copie"] for q in d["quartieri"] if q["tipo"] < 4), "base;", len(d["personaggi"]), "personaggi")
