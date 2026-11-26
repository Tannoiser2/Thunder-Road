extends Node
## Regia del gioco: menu, corsa in locale, partita online (chi ospita / chi entra / telefoni), tutorial,
## salvataggi (nel browser e su Firebase), animazioni degli eventi del motore.

const CHIAVE_SALVA := "thunderroad_partita"

var mondo: Mondo
var hud: Interfaccia
var menu: Menu
var rete: Rete
var m: Motore
var tipi := []           # per giocatore: "umano", "ia", "remoto"
var livelli := []
var modo := "locale"     # locale, host, ospite
var mio_posto := -1
var posti_uid := {}      # host: posto -> uid
var occupato := false
var veloce := false
var tutorial: Tutorial = null
var lobby: Control
var conf_attesa := {}
var ultimo_stato := ""
var in_gioco := false

func _ready() -> void:
	_scala_interfaccia()
	get_viewport().size_changed.connect(_scala_interfaccia)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento_rete)
	mondo = Mondo.new()
	add_child(mondo)
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = Interfaccia.new()
	cl.add_child(hud)
	hud.visible = false
	hud.scelta.connect(_scelta_locale)
	hud.menu_chiesto.connect(_torna_menu)
	hud.tutorial_ok.pressed.connect(func():
		if tutorial:
			tutorial.avanti())
	mondo.cella_toccata.connect(func(k): hud.tocca_cella(k))
	mondo.cella_sopra.connect(func(k): hud.sopra_cella(k))
	var cl2 := CanvasLayer.new()
	cl2.layer = 5
	add_child(cl2)
	menu = Menu.new()
	cl2.add_child(menu)
	menu.nuova.connect(_nuova_dal_menu)
	menu.continua.connect(_continua)
	menu.tutorial.connect(_avvia_tutorial)
	menu.entra.connect(_entra_online)
	menu.c_e_salvataggio = rete.carica(CHIAVE_SALVA) != ""
	menu.aggiorna()
	# link diretto a una stanza (?stanza=ABCD) da computer: si entra con il gioco completo
	var par := rete.parametri()
	if par.has("stanza"):
		menu.chiedi_nome_e_entra(str(par.stanza))

## l'interfaccia si ingrandisce sugli schermi piccoli (telefoni, iPad): niente testi minuscoli
func _scala_interfaccia() -> void:
	var win := get_window()
	var fis := Vector2(DisplayServer.window_get_size())
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("JSON.stringify([window.innerWidth, window.innerHeight])")
		if r != null:
			var a = JSON.parse_string(str(r))
			if a is Array and a.size() == 2:
				fis = Vector2(float(a[0]), float(a[1]))
	var corto := minf(fis.x, fis.y)
	var base := 1080.0
	if corto < 500:
		base = 600.0
	elif corto < 820:
		base = 760.0
	elif corto < 1000:
		base = 900.0
	var asp := fis.x / maxf(1.0, fis.y)
	if asp >= 1.0:
		win.content_scale_size = Vector2i(int(base * asp), int(base))
	else:
		win.content_scale_size = Vector2i(int(base), int(base / asp))

func _input(ev: InputEvent) -> void:
	if not in_gioco or menu.visible:
		return
	if hud.visore != null or (hud.registro.visible and ev is InputEventMouseButton):
		return

func _unhandled_input(ev: InputEvent) -> void:
	if in_gioco and not menu.visible:
		if mondo.gestisci_input(ev):
			get_viewport().set_input_as_handled()

# ================================================================== avvio delle partite

func _nuova_dal_menu(conf: Dictionary) -> void:
	tipi = []
	livelli = []
	var remoti := 0
	for g in conf.giocatori:
		tipi.append(g.tipo_ui)
		livelli.append(int(g.get("livello", 2)))
		if g.tipo_ui == "remoto":
			remoti += 1
		g.tipo = "ia" if g.tipo_ui == "ia" else "umano"
	tutorial = null
	if remoti > 0:
		modo = "host"
		conf_attesa = conf
		_apri_lobby()
		return
	modo = "locale"
	_inizia(conf)

func _inizia(conf: Dictionary) -> void:
	m = Motore.nuova(conf)
	_entra_in_gioco()
	m.avanza()
	await _riproduci()
	_salva()
	_prossimo()

func _entra_in_gioco() -> void:
	menu.visible = false
	hud.visible = true
	in_gioco = true
	mondo.imposta(m)
	mondo.vista_iniziale()
	hud.imposta(m, mondo)
	hud.mani_coperte = []
	for i in tipi.size():
		if (modo == "ospite" and i != mio_posto) or (modo != "ospite" and tipi[i] != "umano"):
			hud.mani_coperte.append(i)
	hud.reg_testo.clear()
	for t in m.s.storia:
		hud.registra(t, "info")

func _continua() -> void:
	var t := rete.carica(CHIAVE_SALVA)
	if t == "":
		return
	var d = JSON.parse_string(t)
	if not (d is Dictionary) or not d.has("s"):
		return
	m = Motore.da_salvataggio(d.s)
	if m == null:
		return
	tipi = d.tipi
	livelli = d.livelli
	for i in tipi.size():
		if tipi[i] == "remoto":
			tipi[i] = "ia"
	modo = "locale"
	tutorial = null
	_entra_in_gioco()
	_prossimo()

func _salva() -> void:
	if m == null or modo == "ospite" or tutorial != null:
		return
	var t := JSON.stringify({"s": m.salva(), "tipi": tipi, "livelli": livelli})
	rete.salva(CHIAVE_SALVA, t)
	if int(m.s.round) != int(get_meta("ultimo_round_remoto", -1)):
		set_meta("ultimo_round_remoto", int(m.s.round))
		rete.salva_remoto(t)

func _torna_menu() -> void:
	_salva()
	in_gioco = false
	hud.nascondi_decisione()
	hud.nascondi_tutorial()
	hud.chiudi_visore()
	hud.visible = false
	menu.c_e_salvataggio = rete.carica(CHIAVE_SALVA) != ""
	menu.visible = true
	menu.aggiorna()
	if modo != "locale":
		rete.chiudi()
		modo = "locale"
	tutorial = null

# ================================================================== il giro delle decisioni

func _prossimo() -> void:
	if m == null or not in_gioco:
		return
	hud.aggiorna()
	if m.s.fase == "fine":
		_fine_partita()
		return
	var a = m.s.attesa
	if a == null:
		return
	var g := int(a.g)
	var vk := -1
	if a.has("v") and int(a.v) >= 0 and int(a.v) < m.s.veicoli.size():
		vk = int(m.s.veicoli[int(a.v)].pos)
	elif a.has("k") and a.tipo == "spara":
		vk = int(a.k)
	if vk >= 0 and (modo == "ospite" and g == mio_posto or modo != "ospite" and tipi[g] != "ia"):
		mondo.centra_su(vk)
	if modo == "ospite":
		if g == mio_posto:
			hud.mostra_decisione(a)
		else:
			hud.attendi("Tocca a %s..." % m.s.giocatori[g].nome)
		return
	match tipi[g]:
		"ia":
			hud.attendi("%s ci pensa..." % m.s.giocatori[g].nome)
			var pausa := 0.15 if a.tipo in ["passo", "bonus"] else 0.45
			if tutorial != null:
				pausa += 0.4
			await get_tree().create_timer(pausa).timeout
			if m == null or m.s.attesa == null or int(m.s.attesa.compito) != int(a.compito):
				return
			_applica(IA.decidi(m, livelli[g]))
		"umano":
			if tutorial != null:
				tutorial.decisione(a)
			else:
				hud.mostra_decisione(a)
		"remoto":
			hud.attendi("Tocca a %s (online)..." % m.s.giocatori[g].nome)

func _scelta_locale(i: int) -> void:
	if modo == "ospite":
		var a = m.s.attesa
		if a == null:
			return
		rete.azione("scelta", {"i": i, "c": int(a.compito)})
		hud.attendi("Mossa inviata...")
		return
	if tutorial != null and not tutorial.ammessa(i):
		return
	_applica({"i": i})

func _applica(az: Dictionary) -> void:
	if occupato or m == null:
		return
	occupato = true
	if not m.applica(az):
		occupato = false
		return
	hud.nascondi_decisione()
	await _riproduci()
	occupato = false
	_salva()
	_pubblica()
	_prossimo()

# ================================================================== eventi -> animazioni

func _riproduci() -> void:
	var ev := m.preleva_eventi()
	var mosse := 0
	for e in ev:
		if not in_gioco:
			return
		if tutorial != null:
			tutorial.evento(e)
		match e.t:
			"msg":
				hud.registra(e.testo, e.tipo)
				if e.tipo in ["scontro", "male", "titolo", "pericolo", "bene"]:
					hud.avviso(e.testo, e.tipo)
			"dado":
				if e.tipo != "movimento":
					rete.suono("dado")
					if e.tipo == "carta":
						hud.mostra_carta_tiro(e.colore, int(e.c), int(e.faccia), 0.6 if veloce else 1.0)
					else:
						hud.mostra_dado(e.tipo, int(e.faccia), 0.45 if veloce else 0.75)
					await _aspetta(0.5 if veloce else 0.95)
			"muovi":
				mosse += 1
				mondo.anima_muovi(int(e.v), int(e.da), int(e.a), 0.2)
				if mosse % 3 == 1:
					rete.suono("motore")
				await _aspetta(0.21)
			"scontro":
				rete.suono("botto")
				mondo.sincronizza()
				mondo.botto(int(e.k))
				await _aspetta(0.5)
			"esplosione":
				rete.suono("botto")
				mondo.botto(int(e.k), Color(1.0, 0.35, 0.1))
				await _aspetta(0.4)
			"eliminato":
				var da := int(e.da)
				if da >= 0:
					mondo.botto(da, Color(0.9, 0.1, 0.05))
				rete.suono("botto")
				await _aspetta(0.35)
				mondo.sincronizza()
				hud.aggiorna()
			"spara":
				var p0: Vector3 = mondo.pos_cella(int(e.k))
				var w: Dictionary = m.s.veicoli[int(e.w)]
				if int(w.pos) >= 0:
					mondo.colpo(p0, mondo.pos_cella(int(w.pos)))
				rete.suono("nero")
				await _aspetta(0.3)
			"colpito":
				var w: Dictionary = m.s.veicoli[int(e.w)]
				if int(w.pos) >= 0:
					mondo.botto(int(w.pos), Color(1, 0.8, 0.3))
			"elicottero":
				mondo.sincronizza()
				mondo.anima_elicottero(int(e.g), int(e.k))
				if int(e.k) >= 0:
					rete.suono("gomme")
					await _aspetta(0.8)
			"tessere", "traguardo", "relitto", "pericolo", "terreno", "fuoco", "ko", "riparata", "ripara", "danno", "round", "dadi":
				mondo.sincronizza()
				hud.aggiorna()
				if e.t == "tessere":
					await _aspetta(0.6)
				if e.t == "danno":
					hud.avviso("%s: %s" % [m.Nome_v(m.s.veicoli[int(e.v)]), Dati.DANNI[e.tok].nome], "male")
			"turno":
				hud.aggiorna()
				if tipi.size() > int(e.g) and tipi[int(e.g)] == "umano" and modo != "ospite":
					rete.suono("tocca")
			"fine":
				rete.suono("arrivo")
	while mondo.animazioni > 0:
		await get_tree().process_frame
	mondo.sincronizza()
	hud.aggiorna()

func _aspetta(t: float) -> void:
	await get_tree().create_timer(t * (0.5 if veloce else 1.0)).timeout

func _fine_partita() -> void:
	hud.nascondi_decisione()
	var vb := hud._nuovo_visore("Fine della corsa")
	var testo: String = m.s.fine_testo
	if int(m.s.vincitore) >= 0:
		testo += "\n\nVince %s!" % m.s.giocatori[int(m.s.vincitore)].nome
	vb.add_child(UI.etichetta(testo, 34, UI.ARANCIO, UI.grassetto(), 600))
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var b := UI.pulsante("Torna al menu", 26)
	b.pressed.connect(func():
		hud.chiudi_visore()
		rete.salva(CHIAVE_SALVA, "")
		_torna_menu())
	hb.add_child(b)
	var b2 := UI.pulsante("Guarda il tabellone", 26, Color(0.3, 0.22, 0.2))
	b2.pressed.connect(hud.chiudi_visore)
	hb.add_child(b2)
	if tutorial != null:
		tutorial.fine()

# ================================================================== tutorial

func _avvia_tutorial() -> void:
	modo = "locale"
	tutorial = Tutorial.new()
	tutorial.main = self
	tipi = ["umano", "ia"]
	livelli = [2, 1]
	var conf := {"giocatori": [{"nome": "Tu", "colore": "arancio", "tipo": "umano"}, {"nome": "Il Bot", "colore": "azzurro", "tipo": "ia"}],
		"carneficina": false, "officina": false, "partenza": "1a", "seme": 4242}
	m = Motore.nuova(conf)
	tutorial.m = m
	tutorial.hud = hud
	tutorial.prepara()
	_entra_in_gioco()
	tutorial.inizia()

func tutorial_prosegui() -> void:
	## chiamato dal tutorial quando il giocatore ha letto la spiegazione iniziale
	m.avanza()
	await _riproduci()
	_prossimo()

# ================================================================== online

func _apri_lobby() -> void:
	posti_uid = {}
	menu.visible = false
	lobby = UI.pannello(Color(0.08, 0.06, 0.05, 0.97), UI.ARANCIO)
	var cl: CanvasLayer = menu.get_parent()
	cl.add_child(lobby)
	var vs := get_viewport().get_visible_rect().size
	lobby.position = Vector2(30, 30)
	lobby.custom_minimum_size = Vector2(minf(1100, vs.x - 60), 0)
	var vb := VBoxContainer.new()
	vb.name = "vb"
	vb.add_theme_constant_override("separation", 12)
	lobby.add_child(vb)
	vb.add_child(UI.etichetta("Stanza online", 40, UI.ARANCIO, UI.titolo_font()))
	var st := UI.etichetta("Apro la stanza su Firebase...", 26, UI.CREMA, UI.grassetto(), minf(1000, vs.x - 100))
	st.name = "stato"
	vb.add_child(st)
	var hb := HBoxContainer.new()
	hb.name = "hb"
	hb.add_theme_constant_override("separation", 24)
	vb.add_child(hb)
	var qr := TextureRect.new()
	qr.name = "qr"
	qr.custom_minimum_size = Vector2(300, 300)
	qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hb.add_child(qr)
	var posti := VBoxContainer.new()
	posti.name = "posti"
	hb.add_child(posti)
	var bb := HBoxContainer.new()
	vb.add_child(bb)
	var via := UI.pulsante("Si parte!", 30, Color(0.2, 0.5, 0.2))
	via.name = "via"
	via.disabled = true
	via.pressed.connect(_parti_online)
	bb.add_child(via)
	var bot := UI.pulsante("Posti vuoti ai BOT e si parte", 24, Color(0.3, 0.22, 0.2))
	bot.pressed.connect(func():
		for i in tipi.size():
			if tipi[i] == "remoto" and not posti_uid.has(i):
				tipi[i] = "ia"
				conf_attesa.giocatori[i].tipo = "ia"
				conf_attesa.giocatori[i].nome = "BOT " + conf_attesa.giocatori[i].nome
		_parti_online())
	bb.add_child(bot)
	var ann := UI.pulsante("Annulla", 24, Color(0.3, 0.22, 0.2))
	ann.pressed.connect(func():
		rete.chiudi()
		lobby.queue_free()
		lobby = null
		menu.visible = true)
	bb.add_child(ann)
	_aggiorna_lobby()
	if rete.web:
		rete.avvia()
	else:
		st.text = "Il gioco online funziona solo nella versione web (browser)."

func _aggiorna_lobby() -> void:
	if lobby == null:
		return
	var posti: VBoxContainer = lobby.get_node("vb/hb/posti")
	for c in posti.get_children():
		c.queue_free()
	var tutti := true
	for i in tipi.size():
		var g: Dictionary = conf_attesa.giocatori[i]
		var t := ""
		match tipi[i]:
			"umano": t = "%s: su questo schermo" % g.nome
			"ia": t = "%s: BOT" % g.nome
			"remoto":
				if posti_uid.has(i):
					t = "%s: collegato" % g.nome
				else:
					t = "Posto %d (%s): libero, in attesa..." % [i + 1, Dati.NOMI_COLORI[g.colore]]
					tutti = false
		posti.add_child(UI.etichetta(t, 26, Dati.RGB[g.colore].lightened(0.2), UI.grassetto()))
	var via: Button = lobby.get_node("vb/HBoxContainer/via") if lobby.has_node("vb/HBoxContainer/via") else null
	for c in lobby.get_node("vb").get_children():
		if c is HBoxContainer and c.has_node("via"):
			via = c.get_node("via")
	if via:
		via.disabled = not tutti

func _parti_online() -> void:
	if lobby:
		lobby.queue_free()
		lobby = null
	for i in tipi.size():
		if posti_uid.has(i):
			conf_attesa.giocatori[i].uid = posti_uid[i]
	_inizia(conf_attesa)
	_pubblica()

func _pubblica() -> void:
	if modo != "host" or m == null:
		return
	var nomi := []
	for g in m.s.giocatori:
		nomi.append(g.nome)
	var d := {"s": m.salva(), "v": m.vista(), "posti": posti_uid, "tavolo": m.tavolo()}
	rete.stato(d)

func _entra_online(codice: String, nome: String) -> void:
	modo = "ospite"
	tutorial = null
	set_meta("nome_ospite", nome)
	menu.stato_online("Entro nella stanza %s..." % codice)
	rete.entra(codice, nome)

func _evento_rete(e: Dictionary) -> void:
	match e.get("e", ""):
		"stanza":
			if lobby:
				var st: Label = lobby.get_node("vb/stato")
				st.text = "Codice stanza: %s\nDal telefono inquadra il QR code (oppure apri %s). Da un computer: menu Gioca online, Entra con il codice." % [e.codice, e.url]
				var bits := rete.qr(str(e.url))
				if bits != "":
					var n := int(sqrt(bits.length()))
					var img := Image.create(n + 4, n + 4, false, Image.FORMAT_RGB8)
					img.fill(Color.WHITE)
					for y in n:
						for x in n:
							if bits[y * n + x] == "1":
								img.set_pixel(x + 2, y + 2, Color.BLACK)
					var qr: TextureRect = lobby.get_node("vb/hb/qr")
					qr.texture = ImageTexture.create_from_image(img)
		"entra":
			if modo == "host":
				var uid: String = e.uid
				var gia := false
				for k in posti_uid:
					if posti_uid[k] == uid:
						gia = true
				if not gia:
					for i in tipi.size():
						if tipi[i] == "remoto" and not posti_uid.has(i):
							posti_uid[i] = uid
							if str(e.get("nome", "")) != "":
								conf_attesa.giocatori[i].nome = str(e.nome).substr(0, 16)
								if m != null:
									m.s.giocatori[i].nome = str(e.nome).substr(0, 16)
							break
				_aggiorna_lobby()
				_pubblica()
		"azione":
			if modo == "host" and m != null and m.s.attesa != null:
				var p = JSON.parse_string(str(e.get("p", "")))
				if not (p is Dictionary):
					return
				var g := int(m.s.attesa.g)
				if tipi[g] != "remoto" or str(posti_uid.get(g, "")) != str(e.uid):
					return
				if int(p.get("c", -1)) != int(m.s.attesa.compito):
					return
				_applica({"i": int(p.i)})
		"dentro":
			menu.stato_online("Dentro! Aspetto che chi ospita faccia partire la corsa...")
		"stato":
			if modo != "ospite":
				return
			var d = JSON.parse_string(str(e.j))
			if not (d is Dictionary) or not d.has("s"):
				return
			if str(d.s) == ultimo_stato:
				return
			ultimo_stato = str(d.s)
			var nuovo := Motore.da_salvataggio(d.s)
			if nuovo == null:
				return
			mio_posto = -1
			for k in d.get("posti", {}):
				if str(d.posti[k]) == rete.uid:
					mio_posto = int(k)
			var primo := m == null or not in_gioco
			m = nuovo
			tipi = []
			for g in m.s.giocatori:
				tipi.append("remoto")
			if primo:
				_entra_in_gioco()
			else:
				mondo.m = m
				hud.m = m
				mondo.sincronizza()
			_prossimo()
		"errore":
			menu.stato_online("Errore: " + str(e.get("msg", "")))
			if lobby:
				var st: Label = lobby.get_node("vb/stato")
				st.text = "Errore: " + str(e.get("msg", ""))
