# Citadels

Versione digitale in italiano di **Citadels** di Bruno Faidutti (edizione 2016), fatta in Godot 4.7.

**Si gioca qui:** https://tannoiser2.github.io/Citadel/

## Cosa c'è

- Il gioco completo da 2 a 8 giocatori, con le regole di 2 e 3 giocatori (due personaggi a testa) e quelle di 7 e 8.
- Tutti i **27 personaggi** (tre per ognuno dei 9 ranghi) e tutti i **30 quartieri speciali**, con nomi e testi tradotti sulla grafica originale delle carte.
- Personaggi classici, a caso o scelti uno per uno; quartieri speciali del gioco base o 14 a caso fra i 30.
- **Menu dei posti** su questo dispositivo: per ogni posto nome, Umano, IA (facile, normale, esperta) o Nessuno. Si può giocare in più umani passandosi il dispositivo (le carte restano coperte fra un turno e l'altro) o lasciare giocare solo le IA. Poi **online** con un codice di 4 lettere, oppure **sulla TV**: lo schermo fa da tavolo e ognuno gioca dal telefono con il QR code (mano e personaggi restano segreti sul telefono).
- **Tutorial** con il primo round guidato, **regolamento illustrato** completo (16 pagine con tutte le carte), pulsante **Consiglio** che mostra la mossa di un esperto e spiega il perché.
- Conteggio finale voce per voce con le città, **replay continuo** della partita, **LOG** completo scaricabile (tutte le decisioni) per allenare la IA.
- La partita si salva da sola nel browser e su Firebase: con il codice di 6 lettere (nel Menu) si riprende da un altro dispositivo.

## Scelte di questa versione

- I nomi italiani di personaggi e quartieri sono tradotti dai testi inglesi del modulo: possono differire dall'edizione italiana.
- La rendita dei quartieri (Re, Vescovo, Mercante, Condottiero...) dimenticata si riscuote da sola alla fine del turno, perché conviene sempre.
- Il Quartiere Infestato e la Scuola di Magia contano automaticamente come il tipo più conveniente.
- L'Esattore riceve una moneta per turno da chi costruisce (non una per quartiere).
- Costruire con lo Stregone la carta presa a un altro giocatore non conta nel limite di costruzioni.

## Com'è fatto

| Cartella | Contenuto |
| --- | --- |
| `scripts/motore.gd` | tutte le regole: scelta dei personaggi, turni, abilità, punteggio |
| `scripts/ia.gd` | giocatori artificiali e consigli (idee da guide di strategia: bersagli dell'Assassino e del Ladro, quando prendere l'Architetto, protezione del Vescovo...) |
| `scripts/vista.gd` | quello che vede ognuno: la parte pubblica e quella segreta di ogni giocatore |
| `scripts/tavolo.gd`, `carta.gd`, `main.gd`, `ui.gd` | interfaccia |
| `scripts/guida.gd`, `regole.gd` | tutorial e regolamento |
| `web/` | pagina del gioco, telefono, collegamento a Firebase (`citadels/`) |
| `assets/dati/carte.json` | dati delle carte (scritto da `tools/dati_carte.py`) |
| `tools/prepara_grafica.py` | rifà tutta la grafica dal modulo TTS: carte tradotte, gettoni, icone, copertina |
| `tests/` | prove delle regole (`regole.gd`), partite casuali (`caso.gd`), sfide fra IA (`duello.gd`), fotografie (`foto.gd`) |

Costruire: `tools/costruisci_web.sh godot` (risultato in `build/web`). Con `?rete=locale` nell'indirizzo la stanza vive fra le schede dello stesso browser, senza Firebase: serve per le prove.
Prove: `godot --headless --path . -s tests/regole.gd`. Caratteri: `python3 tools/controlla_glifi.py`.

La pubblicazione parte da Actions, "Pubblica", oppure con un commit che contiene `[pubblica]`.

## Crediti

Citadels è di Bruno Faidutti, illustrazioni di Andrew Bosley e altri, edito da Z-Man Games / Asmodee. Progetto amatoriale, non ufficiale.
Font: Cinzel, Cinzel Decorative e Alegreya (licenza OFL).
