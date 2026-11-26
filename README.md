# Thunder Road: Vendetta - versione digitale

Versione digitale in **Godot 4.7** (web, `gl_compatibility`) di *Thunder Road: Vendetta*, edizione Maximum Chrome
(Restoration Games), per la ludoteca: https://tannoiser2.github.io/

Gioca: https://tannoiser2.github.io/Thunder-Road/

## Cosa c'è

- **Gioco base completo**: tre auto e un elicottero per squadra, 4 dadi per round, comandi (attacco aereo, nitro,
  derapata, ripara), dado strada, inerzia, pericoli coperti, scontri con dado scontro e direzione (e il ritiro di chi è
  più grande), tiro con il dado di tiro, segnalini danno con i loro effetti, auto fuori uso, cambio di tessera, traguardo.
- **Carneficina a Devil's Run**: 5 nuove tessere (10 lati), melma tossica, vetro del deserto, rampe, fuoco, saline,
  11 nuovi pericoli (verme delle sabbie, terremoto, fosse...), danni in fiamme ed effetti duraturi (21 carte), dado del fuoco.
- **Officina del Chopper**: 11 capisquadra con poteri e plance di comandi propri, gettoni comando, 27 potenziamenti
  scelti passandosi le carte (Ms. Betty ne ha uno in più).
- **Ingegneria tedesca (German Engineering)**: 4 mazzi da 18 carte con la grafica originale al posto dei dadi di
  movimento e del dado di tiro; mano di 5 carte, scarti, rimescolo; le carte dei BOT restano coperte.
- **Grafica originale** dal modulo TTS: le 20 facce delle tessere, le auto e gli elicotteri 3D, i gettoni, le plance,
  le carte; tutti i testi rifatti in italiano sulla grafica originale (`tools/grafica_italiana.py`).
- **BOT** in tre livelli (`scripts/ia.gd`): cercano il percorso migliore fra tutte le combinazioni di dadi e auto.
- **Online** (Firebase, progetto condiviso della ludoteca, radice `thunderroad`): chi ospita mette «Online / telefono»
  sui posti degli amici. Chi inquadra il QR code gioca **dal telefono** (`telefono.html`: dadi, comandi e una mini-mappa
  con le tessere originali per scegliere gli spazi); chi ha un computer entra con il codice e vede il tavolo completo.
- **Tutorial a turni guidati**: una corsa vera contro un BOT, con le scelte guidate nei primi due round e una
  spiegazione ogni volta che succede qualcosa di nuovo.
- Salvataggio automatico nel browser a ogni mossa e copia su Firebase (`thunderroad/salvataggi/<utente>`).

## Comandi

Mouse: trascina per spostare la vista, rotella per lo zoom, tasto destro per ruotare. iPad e telefono: un dito
sposta, due dita pizzicano per lo zoom e ruotano. Si tocca uno spazio evidenziato per muovere.

## Struttura

- `scripts/motore.gd` le regole (pila di compiti, stato fatto di soli dati, salvabile), `scripts/dati.gd` dadi, gettoni,
  carte e capisquadra, `assets/dati/tessere.json` le mappe dei terreni delle 20 facce.
- `scripts/mondo.gd` il tavolo 3D, `scripts/interfaccia.gd` l'interfaccia, `scripts/main.gd` la regia, `scripts/menu.gd`,
  `scripts/tutorial.gd`, `scripts/rete.gd` + `web/js/` il collegamento con Firebase e i telefoni.
- `tests/partite.gd` partite automatiche fra BOT (anche con scelte a caso: `-- 50 caso`), `tests/foto.gd` screenshot.

## Pubblicazione

Solo a mano: Actions -> *Pubblica* -> Run workflow, oppure un commit con `[pubblica]` nel messaggio.
Il workflow controlla i caratteri dei testi, gioca 12 partite fra BOT, esporta e pubblica su GitHub Pages.
La copia sulla ludoteca privata (Cloudflare) la fa la ludoteca, prendendo il pacchetto di Pages.

## Da fare

- Big Rig e i Final Five (autotreno e moto) ed Extra Ammo (5 mazzetti di carte): nel modulo TTS non ci sono né i
  modelli né le plance né le carte, e i testi non si trovano in rete. Servono foto o scansioni dei componenti.
