class_name Dati
extends RefCounted
## Dati fissi di Thunder Road: Vendetta (edizione Maximum Chrome) in italiano:
## dadi, gettoni, carte, capisquadra, plance. Le mappe delle tessere stanno in assets/dati/tessere.json.

# ------------------------------------------------------------------ squadre

const COLORI := ["azzurro", "bianco", "arancio", "verde"]
const NOMI_COLORI := {"azzurro": "Azzurri", "bianco": "Bianchi", "arancio": "Arancioni", "verde": "Verdi"}
const RGB := {"azzurro": Color8(115, 195, 214), "bianco": Color8(210, 209, 206), "arancio": Color8(247, 139, 30), "verde": Color8(4, 150, 135)}
const TAGLIE := ["S", "M", "L"]
const NOMI_TAGLIE := {"S": "Piccola", "M": "Media", "L": "Grande"}
const MODELLI := {"S": "Doom Buggy", "M": "Avenger", "L": "Eliminator"}
## correzione dell'orientamento dei modelli 3D del modulo (gradi attorno all'asse verticale)
const ROTAZIONE_MODELLO := {"piccola": 0.0, "media": 0.0, "grande": 0.0, "relitto": 0.0}

# ------------------------------------------------------------------ direzioni
# 0 avanti, 1 avanti-sinistra, 2 avanti-destra, 3 indietro, 4 indietro-sinistra, 5 indietro-destra
const NOMI_DIR := ["avanti", "avanti a sinistra", "avanti a destra", "indietro", "indietro a sinistra", "indietro a destra"]
const SIGLE_DIR := ["A", "AS", "AD", "I", "IS", "ID"]

# ------------------------------------------------------------------ dadi FX
## dado di tiro: L grande, M media, MS media o piccola, Q qualsiasi
const DADO_TIRO := ["L", "M", "MS", "L", "L", "Q"]
const NOMI_TIRO := {"L": "Grande", "M": "Media", "MS": "Media o piccola", "Q": "Qualsiasi"}

## German Engineering: le 18 carte di ogni mazzo nell'ordine del foglio originale, [mosse, tiro]
const CARTE_TEDESCHE := {
	"bianco": [[1, "L"], [1, "L"], [1, "M"], [6, "MS"], [6, "L"], [6, "M"], [4, "L"], [4, "L"], [4, "MS"], [2, "MS"], [2, "L"], [2, "Q"], [5, "Q"], [5, "L"], [5, "L"], [3, "Q"], [3, "L"], [3, "M"]],
	"azzurro": [[1, "L"], [1, "L"], [1, "M"], [3, "M"], [3, "L"], [3, "Q"], [5, "L"], [5, "L"], [5, "Q"], [6, "MS"], [6, "M"], [6, "L"], [4, "L"], [4, "L"], [4, "MS"], [2, "L"], [2, "Q"], [2, "MS"]],
	"verde": [[3, "Q"], [3, "L"], [3, "M"], [5, "Q"], [5, "L"], [5, "L"], [4, "L"], [4, "L"], [4, "MS"], [6, "MS"], [6, "L"], [6, "M"], [2, "MS"], [2, "L"], [2, "Q"], [1, "L"], [1, "L"], [1, "M"]],
	"arancio": [[5, "Q"], [1, "L"], [1, "L"], [1, "M"], [2, "MS"], [2, "L"], [2, "Q"], [3, "Q"], [3, "M"], [3, "L"], [6, "MS"], [6, "L"], [6, "M"], [4, "L"], [4, "L"], [4, "MS"], [5, "L"], [5, "L"]],
}
## titoli tedeschi delle carte (restano in tedesco, come nell'originale) e la loro traduzione
const TITOLI_TEDESCHI := {1: ["In Zeitlupe", "Al rallentatore"], 2: ["Schrittgeschwindigkeit", "A passo d'uomo"],
	3: ["Entspanntes Bummeln", "Passeggiata rilassata"], 4: ["Richtgeschwindigkeit", "Velocità consigliata"],
	5: ["Durchgedrücktes Gaspedal", "Gas a tavoletta"], 6: ["Ordentliches Heizen", "Bella sgasata"]}
const FACCIA_TIRO := {"L": 0, "M": 1, "MS": 2, "Q": 5}
## dado strada (bonus a chi resta sulla strada)
const DADO_STRADA := [3, 2, 2, 4, 1, 3]
## dado acrobazia
const DADO_ACRO := [1, 1, 3, 2, 1, 2]
## dado scontro: chi si sposta (2 facce sopra, 4 sotto)
const DADO_SCONTRO := ["sotto", "sopra", "sotto", "sotto", "sopra", "sotto"]
## dado del fuoco: eliminato, si spegne x2, +2 x2, +1
const DADO_FUOCO := ["elim", "spento", "+2", "+2", "spento", "+1"]

# ------------------------------------------------------------------ terreni
const TERRENI := {
	"R": {"nome": "Strada", "testo": "Costa 1 mossa. Chi parte e resta sulla strada può usare il dado strada."},
	"O": {"nome": "Fuoristrada", "testo": "Costa 1 mossa."},
	"M": {"nome": "Fango", "testo": "Costa 2 mosse (si entra anche con 1 sola mossa rimasta)."},
	"X": {"nome": "Ostacolo", "testo": "Invalicabile: chi ci entra è eliminato."},
	"G": {"nome": "Melma tossica", "testo": "Chi ci entra si ferma e perde le mosse rimaste."},
	"V": {"nome": "Vetro del deserto", "testo": "Chi ci entra scivola subito di uno spazio nella stessa direzione, gratis."},
	"P": {"nome": "Rampa", "testo": "Si entra solo da dietro: tira il dado acrobazia e salta avanti di tanti spazi. Da altri lati si è eliminati."},
	"F": {"nome": "Fuoco", "testo": "Chi ci entra prende fuoco."},
	"S": {"nome": "Saline", "testo": "Chi ci entra può usare il dado strada in questo turno, comunque si sia mosso."},
	"T": {"nome": "Trappola", "testo": "Fossa scoperta: invalicabile."},
}

# ------------------------------------------------------------------ pericoli
## base: 26 gettoni; carneficina: 22 in più
const PERICOLI := {
	"fango": {"nome": "Fango", "n": 6, "esp": "", "resta": true, "img": "pericolo_fango",
		"testo": "Lo spazio diventa fango."},
	"olio": {"nome": "Chiazza d'olio", "n": 6, "esp": "", "resta": true, "img": "pericolo_olio",
		"testo": "Tira il dado direzione e scivola di uno spazio, gratis; poi continua. Lo spazio diventa strada."},
	"strada": {"nome": "Strada", "n": 6, "esp": "", "resta": true, "img": "pericolo_strada",
		"testo": "Lo spazio diventa strada."},
	"relitto": {"nome": "Relitto", "n": 4, "esp": "", "resta": false, "img": "pericolo_relitto",
		"testo": "Compare un relitto: ci finisci sopra e c'è uno scontro."},
	"mina": {"nome": "Mina", "n": 4, "esp": "", "resta": false, "img": "pericolo_mina",
		"testo": "Prendi un danno e perdi le mosse rimaste."},
	"verme": {"nome": "Verme delle sabbie", "n": 1, "esp": "carneficina", "resta": false, "img": "pericolo_verme",
		"testo": "Elimina il veicolo più indietro sul tabellone (tutti, se sono pari)."},
	"terremoto": {"nome": "Terremoto", "n": 2, "esp": "carneficina", "resta": false, "img": "pericolo_terremoto",
		"testo": "Tira il dado direzione: tutti i veicoli su strada si spostano di uno spazio in quella direzione."},
	"fuoco": {"nome": "Fuoco", "n": 6, "esp": "carneficina", "resta": true, "img": "pericolo_fuoco",
		"testo": "Lo spazio diventa fuoco: chi ci entra prende fuoco."},
	"rampa": {"nome": "Rampa", "n": 5, "esp": "carneficina", "resta": true, "img": "pericolo_rampa",
		"testo": "Lo spazio diventa una rampa."},
	"trappola": {"nome": "Fossa", "n": 4, "esp": "carneficina", "resta": true, "img": "pericolo_trappola",
		"testo": "Tira il dado di tiro contro il veicolo: se colpisce è eliminato. La fossa resta: invalicabile."},
	"vetro": {"nome": "Vetro del deserto", "n": 4, "esp": "carneficina", "resta": true, "img": "pericolo_vetro",
		"testo": "Lo spazio diventa vetro del deserto."},
}
## terreno lasciato dai pericoli che restano sul tabellone
const PERICOLO_TERRENO := {"fango": "M", "olio": "R", "strada": "R", "fuoco": "F", "rampa": "P", "vetro": "V", "trappola": "T"}

# ------------------------------------------------------------------ danni
const DANNI := {
	"ammaccatura": {"nome": "Ammaccatura", "n": 3, "esp": "", "img": "danno_ammaccatura", "testo": "Nessun effetto."},
	"decollo": {"nome": "Decollo", "n": 5, "esp": "", "img": "danno_decollo",
		"testo": "Tira dado direzione e dado acrobazia: salta di tanti spazi in quella direzione."},
	"schegge": {"nome": "Schegge", "n": 3, "esp": "", "img": "danno_schegge",
		"testo": "Tira il dado direzione: il primo veicolo in linea retta in quella direzione prende un danno."},
	"stordito": {"nome": "Stordito", "n": 3, "esp": "", "img": "danno_stordito",
		"testo": "Tira il dado acrobazia: ti muovi di tanti spazi, tirando il dado direzione per ognuno."},
	"sbandata0": {"nome": "Sbandata in avanti", "n": 1, "esp": "", "img": "danno_sbandata0", "dir": 0, "testo": "Ti sposti di uno spazio in avanti."},
	"sbandata1": {"nome": "Sbandata avanti a sinistra", "n": 1, "esp": "", "img": "danno_sbandata1", "dir": 1, "testo": "Ti sposti di uno spazio avanti a sinistra."},
	"sbandata2": {"nome": "Sbandata avanti a destra", "n": 1, "esp": "", "img": "danno_sbandata2", "dir": 2, "testo": "Ti sposti di uno spazio avanti a destra."},
	"sbandata3": {"nome": "Sbandata all'indietro", "n": 1, "esp": "", "img": "danno_sbandata3", "dir": 3, "testo": "Ti sposti di uno spazio indietro."},
	"sbandata4": {"nome": "Sbandata indietro a sinistra", "n": 1, "esp": "", "img": "danno_sbandata4", "dir": 4, "testo": "Ti sposti di uno spazio indietro a sinistra."},
	"sbandata5": {"nome": "Sbandata indietro a destra", "n": 1, "esp": "", "img": "danno_sbandata5", "dir": 5, "testo": "Ti sposti di uno spazio indietro a destra."},
	"fiamme": {"nome": "In fiamme", "n": 5, "esp": "carneficina", "img": "danno_fiamme",
		"testo": "L'auto prende fuoco."},
	"duraturo": {"nome": "Effetto duraturo", "n": 5, "esp": "carneficina", "img": "danno_duraturo",
		"testo": "Pesca una carta effetto duraturo: vale finché questo danno non viene riparato."},
	"lieve": {"nome": "Danno lieve", "n": 0, "esp": "", "img": "danno_lieve", "testo": "Nessun effetto."},
}

# ------------------------------------------------------------------ carte effetto duraturo (21: 10 doppie + 1)
const DURATURI := {
	"airbag": {"nome": "Airbag difettoso", "n": 2, "testo": "Se quest'auto entra in uno spazio con un pericolo coperto, è eliminata. Il pericolo non si gira."},
	"cavi": {"nome": "Cavi allentati", "n": 2, "testo": "Prima che quest'auto si muova, tira il dado direzione e spostala di uno spazio in quella direzione."},
	"volano": {"nome": "Volano incrinato", "n": 1, "testo": "Quest'auto deve essere la prima che muovi in ogni round, se puoi."},
	"alternatore": {"nome": "Alternatore guasto", "n": 2, "testo": "Quando un'altra auto esce dalla tessera di testa, quest'auto è eliminata."},
	"esposto": {"nome": "Meccanica esposta", "n": 2, "testo": "Chi spara a quest'auto può ritirare il dado di tiro."},
	"attrezzi": {"nome": "Attrezzi persi", "n": 2, "testo": "Quest'auto non si può riparare se un'altra tua auto non le è adiacente."},
	"parabrezza": {"nome": "Parabrezza in frantumi", "n": 2, "testo": "Se quest'auto finisce fuori uso, è eliminata."},
	"perdita_nitro": {"nome": "Perdita di nitro", "n": 2, "testo": "Quando assegni un dado a quest'auto, vale 6. Se è coinvolta in uno scontro, è eliminata."},
	"gomme": {"nome": "Gomme lisce", "n": 2, "testo": "Quando il dado direzione sposta quest'auto, spostala di uno spazio in più nella stessa direzione."},
	"cambio": {"nome": "Cambio rotto", "n": 2, "testo": "Prima che si muova, il dado di quest'auto vale 3. Non può guadagnare altre mosse."},
	"telaio": {"nome": "Telaio storto", "n": 2, "testo": "Se un'altra auto la tampona, si sposta quest'auto (senza tirare il dado scontro)."},
}
## posizione nel foglio delle carte del modulo (10x7)
const DURATURI_ORDINE := ["airbag", "cavi", "volano", "alternatore", "esposto", "attrezzi", "parabrezza", "perdita_nitro", "gomme", "cambio", "telaio"]

# ------------------------------------------------------------------ potenziamenti (Officina del Chopper)
const POTENZIAMENTI := {
	"sacchi": {"nome": "Sacchi di sabbia", "testo": "Se quest'auto è coinvolta in uno scontro, gli avversari non possono ritirare il dado scontro né il dado direzione."},
	"computer": {"nome": "Computer di bordo", "testo": "Ignora gli effetti dei segnalini danno di quest'auto (mettili coperti)."},
	"cingoli": {"nome": "Cingoli da carro", "testo": "Se il dado assegnato è 3 o meno, non giri i pericoli coperti in cui entri. Se finisci la mossa su un pericolo coperto, giralo."},
	"cannone": {"nome": "Cannone a rotaia", "testo": "Quest'auto può sparare fino a tre spazi dritto davanti a sé."},
	"mitragliatrice": {"nome": "Mitragliatrice pesante", "testo": "Quando spari con quest'auto, puoi ritirare il dado di tiro."},
	"paraurti": {"nome": "Paraurti d'assalto", "testo": "Quando quest'auto sposta un'altra auto in uno scontro, spostala di uno spazio in più nella stessa direzione."},
	"sospensioni": {"nome": "Sospensioni fuoristrada", "testo": "Se quest'auto parte da uno spazio di strada, può usare il dado strada ovunque si muova."},
	"battistrada": {"nome": "Battistrada profondo", "testo": "Per quest'auto gli spazi di fango valgono come strada."},
	"fumogeno": {"nome": "Cortina fumogena", "testo": "Non si può sparare a quest'auto dallo spazio direttamente dietro di lei."},
	"stabilita": {"nome": "Controllo di stabilità", "testo": "Se quest'auto deve spostarsi in uno scontro, puoi ritirare il dado direzione."},
	"stealth": {"nome": "Tecnologia stealth", "testo": "Non si può sparare a quest'auto se c'è un altro veicolo a cui si potrebbe sparare."},
	"telaio": {"nome": "Telaio rinforzato", "testo": "Quest'auto può avere un segnalino danno in più prima di finire fuori uso."},
	"pomello": {"nome": "Pomello a teschio", "testo": "Quest'auto non è obbligata a usare tutte le sue mosse."},
	"deformabile": {"nome": "Zone a deformazione", "testo": "Quando quest'auto prende un danno, pesca due segnalini danno: tienine uno e scarta l'altro."},
	"bottone": {"nome": "Grosso bottone rosso", "testo": "Quando quest'auto finisce fuori uso, puoi eliminarla: se lo fai, elimina anche tutte le auto e gli elicotteri adiacenti."},
	"rampino": {"nome": "Rampino", "testo": "Se quest'auto spara a un'altra auto e la colpisce, dopo il danno può scambiarsi di spazio con lei."},
	"spingarda": {"nome": "Spingarda", "testo": "Quest'auto può sparare fino a due spazi di distanza."},
	"mine": {"nome": "Spargimine", "testo": "Dopo che ti sei mosso, puoi mettere una mina in uno spazio vuoto adiacente alla tua auto (3 volte a partita)."},
	"olio": {"nome": "Spargiolio", "testo": "Dopo che ti sei mosso, puoi mettere una chiazza d'olio in uno spazio vuoto adiacente alla tua auto (3 volte a partita)."},
	"fantasma": {"nome": "Modalità fantasma", "testo": "Quando quest'auto usa la derapata, guadagna +2 mosse."},
	"posteriori": {"nome": "Armi posteriori", "testo": "Quest'auto può sparare a qualsiasi spazio adiacente."},
	"radar": {"nome": "Radar antiaereo", "testo": "Se quest'auto finisce il turno nello spazio di un elicottero, puoi spostarla in uno spazio vuoto adiacente."},
	"spazzaneve": {"nome": "Spazzaneve", "testo": "Quando entra in uno spazio con un relitto o un veicolo fuori uso, puoi spostarlo in uno spazio vuoto adiacente e continuare a muoverti."},
	"spoiler": {"nome": "Spoiler", "testo": "Per quest'auto il dado strada vale sempre 2."},
	"rollbar": {"nome": "Roll-bar", "testo": "Se uno scontro la spingerebbe contro un'altra auto, puoi metterla invece in uno spazio vuoto adiacente."},
	"corazza": {"nome": "Corazzatura", "testo": "Un risultato QUALSIASI contro quest'auto è un colpo mancato."},
	"booster": {"nome": "Interruttore booster", "testo": "Quest'auto guadagna +1 mossa."},
}
## ordine nel foglio delle carte del modulo (10x7)
const POTENZIAMENTI_ORDINE := ["sacchi", "computer", "cingoli", "cannone", "mitragliatrice", "paraurti", "sospensioni", "battistrada",
	"fumogeno", "stabilita", "stealth", "telaio", "pomello", "deformabile", "bottone", "rampino", "spingarda", "mine", "olio",
	"fantasma", "posteriori", "radar", "spazzaneve", "spoiler", "rollbar", "corazza", "booster"]

# ------------------------------------------------------------------ comandi
## valori: [min, max]; [0, 0] = solo con gettone comando
const COMANDI := {
	"attacco": {"nome": "Attacco aereo", "testo": "Metti il tuo elicottero in uno spazio vuoto e spara con lui (non nel primo round)."},
	"nitro": {"nome": "Nitro", "testo": "L'auto che muovi guadagna mosse pari al valore di questo dado."},
	"derapata": {"nome": "Derapata", "testo": "Attraversi senza scontro il primo spazio occupato in cui entri. Se finisci lì, lo scontro c'è lo stesso."},
	"ripara": {"nome": "Ripara", "testo": "Togli un segnalino danno da una delle tue auto: se era fuori uso torna in gara."},
	"dolore": {"nome": "Trasfusione di dolore", "testo": "Sposta un segnalino danno coperto da una tua auto a un'altra tua auto."},
	"rattoppa": {"nome": "Rattoppo", "testo": "Scarta un potenziamento da una tua auto e pescane uno nuovo per lei."},
	"botto": {"nome": "Botto!", "testo": "Al primo scontro di questo turno tira solo il dado direzione: si sposta l'altra auto."},
	"velocita": {"nome": "Bisogno di velocità", "testo": "Tutti i tuoi dadi non assegnati prendono il valore di questo dado."},
	"spettacolo": {"nome": "Si va in scena", "testo": "Dai fuoco a una delle tue auto."},
	"lanciafiamme": {"nome": "Lanciafiamme", "testo": "Se in questo turno spari e colpisci, il bersaglio prende anche fuoco."},
	"mira": {"nome": "Colpo annunciato", "testo": "Se in questo turno spari, colpisci di sicuro."},
}
const PLANCIA_BASE := [["attacco", 1, 6], ["nitro", 1, 3], ["derapata", 3, 5], ["ripara", 6, 6]]

# ------------------------------------------------------------------ capisquadra (Officina del Chopper)
const CAPI := {
	"vamp": {"nome": "Vince Vamp", "titolo": "Il Nitromante", "stelle": 1, "img": "capo_vamp",
		"potere": "Succhiaanime", "testo": "Quando spari a un altro veicolo e lo colpisci, togli un segnalino danno da una delle tue auto.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 2], ["derapata", 2, 4], ["dolore", 6, 6]]},
	"joe": {"nome": "Machine Gun Joe, Esq.", "titolo": "Il Re dei Proiettili", "stelle": 2, "img": "capo_joe",
		"potere": "Obiezione!", "testo": "Quando spari, puoi ritirare il dado di tiro.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 1], ["derapata", 2, 5], ["ripara", 6, 6]]},
	"abigail": {"nome": "Abigail", "titolo": "La Sergente di Strada", "stelle": 1, "img": "capo_abigail",
		"potere": "Vedetta", "testo": "Quando spari, se un'altra tua auto in grado di correre è adiacente al bersaglio, colpisci di sicuro.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 3], ["derapata", 3, 4], ["ripara", 5, 5]]},
	"asha": {"nome": "Asha", "titolo": "La Signora della Strada", "stelle": 3, "img": "capo_asha",
		"potere": "Arrangiarsi", "testo": "Ignora gli effetti dei segnalini danno (mettili coperti).",
		"comandi": [["ripara", 1, 1], ["nitro", 2, 3], ["derapata", 3, 4], ["attacco", 5, 6]]},
	"betty": {"nome": "Ms. Betty", "titolo": "La Smanettona", "stelle": 2, "img": "capo_betty",
		"potere": "Tutto cromato", "testo": "Dopo la scelta dei potenziamenti ne peschi uno in più: la tua auto grande può averne due.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 2], ["ripara", 1, 3], ["rattoppa", 5, 6]]},
	"bumpo": {"nome": "Bumpo il Clown", "titolo": "Il Re dei Tamponi", "stelle": 0, "img": "capo_bumpo",
		"potere": "Roba nel bagagliaio", "testo": "Se una tua auto deve spostarsi in uno scontro, puoi ritirare il dado direzione.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 2], ["ripara", 6, 6], ["botto", 6, 6]]},
	"cris": {"nome": "Cris Crass", "titolo": "La Più Veloce dei Veloci", "stelle": 2, "img": "capo_cris",
		"potere": "Fuorigiri", "testo": "Se a una tua auto assegni un dado da 6, vale 7.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 4], ["velocita", 4, 5], ["ripara", 0, 0]]},
	"wong": {"nome": "Wong Lei Hong", "titolo": "Il Tiratore Scelto", "stelle": 3, "img": "capo_wong",
		"potere": "Il braccio lungo della legge", "testo": "Puoi sparare a un bersaglio a due spazi di distanza.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 2], ["derapata", 2, 4], ["ripara", 6, 6]]},
	"emberco": {"nome": "Emberco", "titolo": "L'Incendiario", "stelle": 2, "img": "capo_emberco",
		"potere": "Fumante", "testo": "Ignora la faccia «eliminato» del dado del fuoco.",
		"comandi": [["spettacolo", 1, 6], ["attacco", 1, 6], ["lanciafiamme", 5, 6], ["ripara", 6, 6]]},
	"boudreaux": {"nome": "Madame Boudreaux", "titolo": "La Profetessa", "stelle": 2, "img": "capo_boudreaux",
		"potere": "Terzo occhio", "testo": "All'inizio di ogni round sbirci un pericolo coperto.",
		"comandi": [["attacco", 1, 6], ["nitro", 1, 3], ["ripara", 6, 6], ["mira", 6, 6]]},
	"cruft": {"nome": "Cruft", "titolo": "Il Mercante di Rottami", "stelle": 0, "img": "capo_cruft",
		"potere": "Rottami in oro", "testo": "Quando una tua auto entra in uno spazio con un pericolo coperto, prendi un gettone comando, poi il pericolo si gira.",
		"comandi": [["attacco", 1, 6], ["nitro", 2, 3], ["derapata", 5, 5], ["ripara", 0, 0]]},
}
const CAPI_ORDINE := ["vamp", "joe", "abigail", "asha", "betty", "bumpo", "cris", "wong", "emberco", "boudreaux", "cruft"]

# ------------------------------------------------------------------ tessere

static var _tessere = null

static func tessere() -> Dictionary:
	if _tessere == null:
		_tessere = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/tessere.json"))
	return _tessere

static func lato(id: String) -> Dictionary:
	return tessere().lati[id]

static func nome_comando(id: String) -> String:
	return COMANDI[id].nome

static func valori_testo(a: int, b: int) -> String:
	if a == 0:
		return "gettone"
	if a == 1 and b == 6:
		return "qualsiasi"
	if a == b:
		return str(a)
	return "%d-%d" % [a, b]
