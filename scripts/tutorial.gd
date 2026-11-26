class_name Tutorial
extends RefCounted
## Tutorial a turni guidati: una corsa vera contro un BOT, con spiegazioni passo passo.
## Nei primi due round ogni tua scelta è guidata (si può premere solo la mossa consigliata, spiegata);
## poi si corre liberi, con il consiglio evidenziato e una spiegazione ogni volta che succede qualcosa di nuovo.

var main
var m: Motore
var hud: Interfaccia
var intro := 0
var visti := {}
var attesa = null
var consigliata := -1
var guidato := true

const INTRO := [
	"[b]Benvenuto sulla Thunder Road![/b]\nÈ una corsa nel deserto dove vale tutto: tamponare, sparare, chiamare l'elicottero. Tu guidi la squadra [b]arancione[/b], il BOT quella [b]azzurra[/b].\nSi vince portando per primi un'auto oltre il traguardo, oppure restando gli unici con almeno un'auto in grado di correre.",
	"[b]Le tue tre auto[/b]\nHai un'auto [b]piccola[/b] (Doom Buggy), una [b]media[/b] (Avenger) e una [b]grande[/b] (Eliminator). A destra vedi le loro plance: le piccole sono difficili da colpire ma negli scontri valgono poco, le grandi il contrario.\nOgni auto regge due danni: al secondo è [b]fuori uso[/b].",
	"[b]Il tabellone[/b]\nSi corre su tre tessere alla volta, da sinistra verso destra. Ogni spazio è a forma di freccia. Il [b]grigio[/b] è strada, la [b]sabbia[/b] è fuoristrada, il [b]marrone[/b] è fango (costa 2 mosse). Gli spazi con il doppio bordo giallo sono ostacoli: chi ci entra è eliminato.\nTrascina per spostare la vista, rotella o due dita per lo zoom, tasto destro o due dita ruotate per girare.",
	"[b]Il round[/b]\nA inizio round tutti tirano [b]quattro dadi[/b]. Poi si fanno tre turni a testa, alternandosi. In ogni turno assegni un dado a un'auto (le mosse che farà) e, una volta per round, puoi usare un altro dado per un [b]comando[/b].\nCon due squadre la [b]quinta tessera[/b] avrà il traguardo. Pronti? Si parte!",
]

func prepara() -> void:
	pass

func inizia() -> void:
	intro = 0
	hud.mostra_tutorial(INTRO[0])

func avanti() -> void:
	if intro >= 0 and intro < INTRO.size() - 1:
		intro += 1
		hud.mostra_tutorial(INTRO[intro])
		return
	if intro == INTRO.size() - 1:
		intro = -1
		hud.nascondi_tutorial()
		main.tutorial_prosegui()
		return
	hud.nascondi_tutorial()

func ammessa(i: int) -> bool:
	if guidato and consigliata >= 0:
		return i == consigliata
	return true

func _spiega(chiave: String, testo: String, bloccante := false) -> void:
	if visti.has(chiave):
		return
	visti[chiave] = true
	hud.mostra_tutorial(testo, true)

func decisione(a: Dictionary) -> void:
	attesa = a
	guidato = int(m.s.round) <= 2
	consigliata = int(IA.decidi(m, 3).i)
	var testo := _testo_decisione(a)
	if testo != "":
		hud.mostra_tutorial(testo, false)
	elif intro < 0:
		hud.nascondi_tutorial()
	hud.mostra_decisione(a, consigliata, consigliata if guidato else -1)

func _testo_decisione(a: Dictionary) -> String:
	var op: Dictionary = a.opzioni[consigliata] if consigliata >= 0 else {}
	var guida := "\n[color=#9fe39f]Mossa consigliata: %s[/color]" % op.get("testo", "")
	if guidato:
		guida += "\n(In questi primi round puoi premere solo la mossa consigliata, evidenziata in verde.)"
	match a.tipo:
		"assegna":
			if not visti.has("assegna"):
				visti.assegna = true
				return "[b]Assegna un dado[/b]\nOgni pulsante abbina uno dei tuoi dadi a un'auto: il numero sono le mosse che farà in questo turno. Ogni auto si muove una sola volta per round, e i dadi alti servono anche per i comandi (Ripara vuole un 6!).\nNel primo round le auto partono da fuori, dietro la tessera di coda: la prima mossa le porta sul bordo." + guida
			if op.get("costa", false):
				return "[b]Per inerzia[/b]\nTutte le tue auto in corsa si sono già mosse in questo round: una può andare avanti di un solo spazio, qualunque dado usi (al massimo due volte per round). Può comunque sparare." + guida
			return "[b]Assegna un dado[/b]\nScegli auto e dado. Conviene muovere prima le auto rimaste indietro: quando qualcuno esce dalla tessera di testa, chi è sulla tessera di coda viene eliminato." + guida
		"comando":
			if not visti.has("comando"):
				visti.comando = true
				return "[b]Comandi[/b]\nUna volta per round puoi mettere un secondo dado su un comando della plancia arancione (tocca la tua squadra a destra per vederla). [b]Nitro[/b] (1-3) aggiunge mosse, [b]Derapata[/b] (3-5) fa passare attraverso un veicolo, [b]Attacco aereo[/b] (qualsiasi) fa volare l'elicottero, [b]Ripara[/b] (6) toglie un danno." + guida
			return "[b]Comando[/b]: usalo quando serve davvero, ne hai uno solo per round." + guida
		"passo":
			if not visti.has("passo"):
				visti.passo = true
				return "[b]Muovi spazio per spazio[/b]\nSi va sempre in uno dei tre spazi davanti all'auto. Sul tabellone sono colorati: [color=#7f7]verde[/color] libero, [color=#ff7]giallo[/color] attenzione (fango, pericolo coperto, scontro), [color=#f77]rosso[/color] eliminata. Tocca lo spazio o il pulsante. Le mosse vanno usate tutte!" + guida
			if guidato:
				return "[b]Ancora %d mosse[/b]\nScegli il prossimo spazio fra i tre davanti all'auto." % int(a.mosse) + guida
			return ""
		"bonus":
			return "[b]Dado strada[/b]\nSei partita da uno spazio di strada e ti sei mossa solo su strada: puoi aggiungere le mosse del dado strada (ora vale %d). Se accetti devi usarle tutte, anche finendo fuori strada." % int(m.s.strada) + guida
		"spara":
			if not visti.has("spara"):
				visti.spara = true
				return "[b]Fase di tiro[/b]\nDal secondo round, dopo il movimento puoi sparare a un veicolo nei tre spazi davanti. Il dado di tiro ha 3 facce GRANDE, una MEDIA, una MEDIA O PICCOLA e una QUALSIASI: le auto grandi si colpiscono più facilmente. La percentuale è scritta sul pulsante." + guida
			return ""
		"ritira":
			return "[b]Ritirare i dadi[/b]\nIn uno scontro chi ha il veicolo più grande può far ritirare una volta il dado scontro e il dado direzione. Conviene se l'esito è brutto per te." + guida
		"elicottero":
			return "[b]Attacco aereo[/b]\nL'elicottero si posa su uno spazio vuoto e spara davanti a sé. Attenzione: chi finisce il turno nello spazio di un elicottero (anche il tuo!) è eliminato." + guida
		"ripara":
			return "[b]Ripara[/b]\nTogli un segnalino danno: se l'auto era fuori uso torna in corsa." + guida
	if guidato:
		return "[b]%s[/b]%s" % [a.testo, guida]
	return ""

func evento(e: Dictionary) -> void:
	match e.t:
		"pericolo":
			if m.pericolo(int(e.k)) != null and m.pericolo(int(e.k)).su:
				_spiega("pericolo", "[b]Pericoli[/b]\nI gettoni coperti sui triangoli rossi si girano quando ci entri. Alcuni cambiano il terreno (fango, strada, olio), altri sono guai: [b]mina[/b] (un danno), [b]relitto[/b] (uno scontro con un'auto distrutta).")
		"scontro":
			_spiega("scontro", "[b]Scontro![/b]\nChi entra in uno spazio occupato perde le mosse rimaste. Il [b]dado scontro[/b] dice chi si sposta (chi sta sopra, cioè chi arriva, o chi sta sotto), il [b]dado direzione[/b] dove. Se lo spostamento porta fuori dai bordi laterali o dal retro, si è eliminati.")
		"danno":
			_spiega("danno", "[b]Danni[/b]\nUn'auto colpita pesca un segnalino danno a caso: ammaccatura (niente), sbandata (si sposta), schegge (colpiscono il primo veicolo in una direzione), stordito, decollo... Al secondo danno l'auto è fuori uso.")
		"ko":
			_spiega("ko", "[b]Fuori uso[/b]\nL'auto si gira all'indietro: non riceve dadi e non spara, ma resta in pista (e si può ancora tamponare). Con il comando Ripara torna in corsa. Se tutte le auto di una squadra sono fuori uso o eliminate, la squadra è fuori.")
		"tessere":
			_spiega("tessere", "[b]Nuova tessera[/b]\nUn'auto è uscita dal davanti: la tessera di coda è sparita con chi c'era sopra, e ne è arrivata una nuova. Tieni le auto vicine al gruppo!")
		"traguardo":
			_spiega("traguardo", "[b]Il traguardo![/b]\nLa tessera di testa adesso è l'ultima: chi esce dal suo bordo davanti vince la corsa.")
		"elicottero":
			if int(e.k) >= 0:
				_spiega("elicottero_ev", "[b]Elicottero in volo[/b]\nÈ un ostacolo per tutti: si può passare sotto, ma chi ci finisce il turno è eliminato.")
		"eliminato":
			_spiega("eliminato", "[b]Eliminata![/b]\nUn'auto esce dalla corsa se va fuori dai bordi, contro un ostacolo, finisce sotto un elicottero o resta sulla tessera di coda quando questa sparisce.")
		"round":
			if int(m.s.round) == 2:
				_spiega("round2", "[b]Secondo round[/b]\nOra le armi sono pronte: dopo ogni movimento si può sparare. Ognuno ha ritirato i suoi quattro dadi e il dado strada è passato al giocatore successivo.")
			if int(m.s.round) == 3:
				_spiega("round3", "[b]Adesso guidi tu![/b]\nDa qui in poi puoi scegliere liberamente: la mossa consigliata resta evidenziata in verde. Buona corsa!")

func fine() -> void:
	hud.mostra_tutorial("[b]Fine del tutorial![/b]\nOra conosci le regole base. Nel menu puoi aggiungere le espansioni [b]Carneficina a Devil's Run[/b] (fuoco, rampe, vetro, effetti duraturi) e [b]Officina del Chopper[/b] (capisquadra e potenziamenti), giocare fino a quattro squadre, contro i BOT o online.", true)
