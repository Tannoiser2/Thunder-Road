class_name Menu
extends Control
## Menu principale: nuova corsa (squadre umane, BOT, online/telefono), espansioni, tutorial, online, regole.

signal nuova(conf: Dictionary)
signal continua
signal tutorial
signal entra(codice: String, nome: String)

var c_e_salvataggio := false
var corpo: VBoxContainer
var scroll: ScrollContainer
var righe := []
var carn: CheckButton
var offi: CheckButton
var ted: CheckButton
var partenza: OptionButton
var stato_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.05, 0.05)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	# strisce delle illustrazioni delle tessere come sfondo
	var arte := VBoxContainer.new()
	arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arte.add_theme_constant_override("separation", 0)
	arte.modulate = Color(0.55, 0.5, 0.48)
	add_child(arte)
	for lato in ["9a", "1b", "5b", "7b", "2b", "10b"]:
		var at := AtlasTexture.new()
		at.atlas = load("res://assets/tessere/%s.webp" % lato)
		at.region = Rect2(70, 0, 1330, 150)
		var tr := TextureRect.new()
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		arte.add_child(tr)
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.03, 0.03, 0.55)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cc)
	corpo = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 14)
	cc.add_child(corpo)
	get_viewport().size_changed.connect(aggiorna)
	aggiorna()

func _pulisci() -> void:
	for c in corpo.get_children():
		c.queue_free()

func _larghezza() -> float:
	return minf(980.0, get_viewport_rect().size.x - 40)

func _testata() -> void:
	corpo.add_child(Control.new())
	var t := UI.etichetta("THUNDER ROAD", 104 if _larghezza() > 700 else 64, UI.ARANCIO, UI.titolo_font())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 14)
	t.add_theme_color_override("font_outline_color", Color(0.15, 0.03, 0.02))
	corpo.add_child(t)
	var s := UI.etichetta("V E N D E T T A", 48 if _larghezza() > 700 else 34, UI.ROSSO.lightened(0.1), UI.corsivo())
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_constant_override("outline_size", 8)
	corpo.add_child(s)
	var d := UI.etichetta("Corse e carneficine nel deserto: tre auto, un elicottero, quattro dadi e nessuna pietà.", 24, UI.SABBIA, UI.testo_font(), _larghezza())
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(d)

func aggiorna() -> void:
	if corpo == null:
		return
	_pulisci()
	_testata()
	var w := minf(520.0, _larghezza())
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 12)
	bv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	corpo.add_child(bv)
	var voci := [["Nuova corsa", _schermata_nuova, Color(0.62, 0.18, 0.1)]]
	if c_e_salvataggio:
		voci.append(["Continua la corsa salvata", func(): continua.emit(), Color(0.2, 0.42, 0.2)])
	voci += [["Tutorial guidato", func(): tutorial.emit(), Color(0.55, 0.38, 0.08)],
		["Gioca online / entra in una stanza", _schermata_online, Color(0.15, 0.32, 0.45)],
		["Regole in breve", _schermata_regole, Color(0.3, 0.22, 0.2)]]
	for v in voci:
		var b := UI.pulsante(v[0], 30, v[2], w)
		b.pressed.connect(v[1])
		bv.add_child(b)
	var nota := UI.etichetta("Thunder Road: Vendetta, edizione Maximum Chrome (Restoration Games). Versione digitale per la ludoteca, con il gioco base e le espansioni Carneficina a Devil's Run e Officina del Chopper.", 18, Color(0.7, 0.65, 0.6), UI.testo_font(), _larghezza())
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(nota)

func _indietro() -> Button:
	var b := UI.pulsante("Indietro", 24, Color(0.3, 0.22, 0.2))
	b.pressed.connect(aggiorna)
	return b

func _schermata_nuova() -> void:
	_pulisci()
	var w := _larghezza()
	corpo.add_child(UI.etichetta("Nuova corsa", 52, UI.ARANCIO, UI.titolo_font()))
	var p := UI.pannello()
	p.custom_minimum_size.x = w
	corpo.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	vb.add_child(UI.etichetta("Squadre (da 2 a 4). Online/telefono: il posto si prende dal telefono o da un altro computer con il codice della stanza.", 22, UI.SABBIA, UI.testo_font(), w - 40))
	righe = []
	var nomi := ["Stefano", "BOT Furioso", "BOT Ruggine", "BOT Polvere"]
	var tipi_def := [0, 2, 2, 2]
	for i in 4:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		vb.add_child(r)
		var col: String = Dati.COLORI[i]
		var att := CheckBox.new()
		att.button_pressed = i < 2
		att.disabled = i < 2
		att.add_theme_font_override("font", UI.grassetto())
		att.add_theme_font_size_override("font_size", 22)
		att.text = Dati.NOMI_COLORI[col]
		att.add_theme_color_override("font_color", Dati.RGB[col].lightened(0.2))
		att.add_theme_color_override("font_pressed_color", Dati.RGB[col].lightened(0.2))
		att.custom_minimum_size.x = 150
		r.add_child(att)
		var nome := LineEdit.new()
		nome.text = nomi[i]
		nome.max_length = 16
		nome.custom_minimum_size = Vector2(minf(260, w * 0.3), 48)
		nome.add_theme_font_override("font", UI.grassetto())
		nome.add_theme_font_size_override("font_size", 22)
		r.add_child(nome)
		var tipo := OptionButton.new()
		for t in ["Umano (qui)", "BOT facile", "BOT normale", "BOT esperto", "Online / telefono"]:
			tipo.add_item(t)
		tipo.selected = tipi_def[i]
		tipo.add_theme_font_override("font", UI.grassetto())
		tipo.add_theme_font_size_override("font_size", 22)
		tipo.custom_minimum_size = Vector2(minf(240, w * 0.3), 48)
		tipo.get_popup().add_theme_font_override("font", UI.grassetto())
		tipo.get_popup().add_theme_font_size_override("font_size", 24)
		r.add_child(tipo)
		righe.append({"att": att, "nome": nome, "tipo": tipo, "colore": col})
	vb.add_child(HSeparator.new())
	carn = CheckButton.new()
	carn.text = "Carneficina a Devil's Run (fuoco, melma, rampe, vetro, saline, effetti duraturi)"
	offi = CheckButton.new()
	offi.text = "Officina del Chopper (capisquadra, gettoni comando, potenziamenti)"
	ted = CheckButton.new()
	ted.text = "Ingegneria tedesca (carte al posto dei dadi di movimento e di tiro)"
	for c in [carn, offi, ted]:
		c.add_theme_font_override("font", UI.grassetto())
		c.add_theme_font_size_override("font_size", 22)
		c.add_theme_color_override("font_color", UI.CREMA)
		c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.custom_minimum_size.x = w - 60
		vb.add_child(c)
	var hp := HBoxContainer.new()
	vb.add_child(hp)
	hp.add_child(UI.etichetta("Tessera di partenza:", 22, UI.CREMA, UI.grassetto()))
	partenza = OptionButton.new()
	for t in ["A caso", "Il Parcheggio", "La Pista della Rovina"]:
		partenza.add_item(t)
	partenza.add_theme_font_override("font", UI.grassetto())
	partenza.add_theme_font_size_override("font_size", 22)
	partenza.get_popup().add_theme_font_size_override("font_size", 24)
	hp.add_child(partenza)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	corpo.add_child(hb)
	var via := UI.pulsante("Al via!", 32, Color(0.2, 0.5, 0.2))
	via.pressed.connect(_avvia)
	hb.add_child(via)
	hb.add_child(_indietro())

func _avvia() -> void:
	var gg := []
	for r in righe:
		if not r.att.button_pressed:
			continue
		var t: int = r.tipo.selected
		var g := {"nome": r.nome.text.strip_edges() if r.nome.text.strip_edges() != "" else Dati.NOMI_COLORI[r.colore], "colore": r.colore}
		match t:
			0: g.tipo_ui = "umano"
			1:
				g.tipo_ui = "ia"
				g.livello = 1
			2:
				g.tipo_ui = "ia"
				g.livello = 2
			3:
				g.tipo_ui = "ia"
				g.livello = 3
			4: g.tipo_ui = "remoto"
		gg.append(g)
	var conf := {"giocatori": gg, "carneficina": carn.button_pressed, "officina": offi.button_pressed, "tedesca": ted.button_pressed,
		"partenza": ["", "1a", "1b"][partenza.selected]}
	nuova.emit(conf)

func _schermata_online() -> void:
	_pulisci()
	var w := _larghezza()
	corpo.add_child(UI.etichetta("Gioca online", 52, UI.ARANCIO, UI.titolo_font()))
	var p := UI.pannello()
	p.custom_minimum_size.x = w
	corpo.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	vb.add_child(UI.etichetta("Per ospitare una corsa: Nuova corsa, e metti «Online / telefono» sui posti degli amici. Comparirà un QR code: chi lo inquadra col telefono gioca dal telefono, chi ha un computer entra qui sotto con il codice della stanza e vede il tavolo completo.", 22, UI.SABBIA, UI.testo_font(), w - 40))
	vb.add_child(HSeparator.new())
	vb.add_child(UI.etichetta("Entra in una stanza", 30, UI.CREMA, UI.grassetto()))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	var cod := LineEdit.new()
	cod.placeholder_text = "Codice (4 lettere)"
	cod.max_length = 4
	cod.custom_minimum_size = Vector2(220, 52)
	cod.add_theme_font_size_override("font_size", 26)
	hb.add_child(cod)
	var nome := LineEdit.new()
	nome.placeholder_text = "Il tuo nome"
	nome.max_length = 16
	nome.custom_minimum_size = Vector2(240, 52)
	nome.add_theme_font_size_override("font_size", 26)
	hb.add_child(nome)
	var b := UI.pulsante("Entra", 26, Color(0.15, 0.32, 0.45))
	b.pressed.connect(func():
		if cod.text.strip_edges().length() == 4:
			entra.emit(cod.text.strip_edges().to_upper(), nome.text.strip_edges() if nome.text.strip_edges() != "" else "Pilota"))
	hb.add_child(b)
	stato_lbl = UI.etichetta("", 24, UI.CREMA, UI.grassetto(), w - 40)
	vb.add_child(stato_lbl)
	corpo.add_child(_indietro())

func stato_online(t: String) -> void:
	if stato_lbl:
		stato_lbl.text = t

func chiedi_nome_e_entra(codice: String) -> void:
	_schermata_online()
	stato_online("Stanza %s: scrivi il tuo nome e premi Entra." % codice)

func _schermata_regole() -> void:
	_pulisci()
	var w := _larghezza()
	corpo.add_child(UI.etichetta("Regole in breve", 52, UI.ARANCIO, UI.titolo_font()))
	var p := UI.pannello()
	p.custom_minimum_size.x = w
	corpo.add_child(p)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size = Vector2(w - 30, 200)
	r.add_theme_font_override("normal_font", UI.testo_font())
	r.add_theme_font_override("bold_font", UI.grassetto())
	r.add_theme_font_size_override("normal_font_size", 22)
	r.add_theme_font_size_override("bold_font_size", 23)
	r.add_theme_color_override("default_color", UI.CREMA)
	r.text = Regole.TESTO
	p.add_child(r)
	corpo.add_child(_indietro())
