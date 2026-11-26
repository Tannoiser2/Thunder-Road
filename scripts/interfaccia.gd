class_name Interfaccia
extends Control
## L'interfaccia della corsa: barra in alto, squadre con plance originali e dadi, pannello delle decisioni,
## registro, dadi FX che rotolano, avvisi, visore delle carte. Si adatta a schermi orizzontali e verticali.

signal scelta(i: int)
signal menu_chiesto
signal registro_chiesto

var m: Motore
## squadre di cui le carte in mano (German Engineering) si vedono coperte: BOT e giocatori sul telefono
var mani_coperte: Array = []
var mondo: Mondo
var mio := -1            # giocatore che sta decidendo su questo schermo (-1 = nessuno)
var umani := []          # giocatori che decidono su questo schermo
var barra: PanelContainer
var info: Label
var squadre_box: BoxContainer
var squadre_scroll: ScrollContainer
var decisione: PanelContainer
var dec_testo: Label
var dec_opzioni: HFlowContainer
var dec_chi: Label
var avvisi: VBoxContainer
var dado_pop: PanelContainer
var visore: Control
var registro: PanelContainer
var reg_testo: RichTextLabel
var suggerimento: Label
var tutorial_box: PanelContainer
var tutorial_testo: RichTextLabel
var tutorial_ok: Button
var verticale := false
var attesa_corrente = null
var opzioni_per_cella := {}
var schede := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# barra in alto
	barra = UI.pannello(Color(0.08, 0.06, 0.06, 0.92))
	barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(barra)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	barra.add_child(hb)
	var bm := UI.pulsante("Menu", 22, Color(0.3, 0.22, 0.2))
	bm.pressed.connect(func(): menu_chiesto.emit())
	hb.add_child(bm)
	var logo := UI.etichetta("THUNDER ROAD", 30, UI.ARANCIO, UI.titolo_font())
	logo.name = "logo"
	hb.add_child(logo)
	info = UI.etichetta("", 24, UI.CREMA, UI.grassetto())
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.clip_text = true
	info.custom_minimum_size.x = 200
	hb.add_child(info)
	var br := UI.pulsante("Registro", 22, Color(0.3, 0.22, 0.2))
	br.pressed.connect(_mostra_registro)
	hb.add_child(br)
	var bv := UI.pulsante("Centra", 22, Color(0.3, 0.22, 0.2))
	bv.pressed.connect(func():
		mondo.segue = true
		mondo.vista_iniziale())
	hb.add_child(bv)
	var bz1 := UI.pulsante("+", 26, Color(0.3, 0.22, 0.2))
	bz1.pressed.connect(func(): mondo.zoom(0.8))
	hb.add_child(bz1)
	var bz2 := UI.pulsante("-", 26, Color(0.3, 0.22, 0.2))
	bz2.pressed.connect(func(): mondo.zoom(1.25))
	hb.add_child(bz2)
	# squadre
	squadre_scroll = ScrollContainer.new()
	squadre_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(squadre_scroll)
	squadre_box = BoxContainer.new()
	squadre_box.add_theme_constant_override("separation", 8)
	squadre_scroll.add_child(squadre_box)
	# decisione
	decisione = UI.pannello(Color(0.1, 0.07, 0.06, 0.95), UI.ARANCIO)
	add_child(decisione)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	decisione.add_child(vb)
	dec_chi = UI.etichetta("", 22, UI.SABBIA, UI.grassetto())
	vb.add_child(dec_chi)
	dec_testo = UI.etichetta("", 26, UI.CREMA, UI.grassetto(), 400)
	vb.add_child(dec_testo)
	suggerimento = UI.etichetta("", 20, Color(0.85, 0.8, 0.7), UI.testo_font(), 400)
	vb.add_child(suggerimento)
	dec_opzioni = HFlowContainer.new()
	dec_opzioni.add_theme_constant_override("h_separation", 10)
	dec_opzioni.add_theme_constant_override("v_separation", 10)
	vb.add_child(dec_opzioni)
	decisione.visible = false
	# avvisi
	avvisi = VBoxContainer.new()
	avvisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avvisi.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(avvisi)
	# dado FX
	dado_pop = UI.pannello(Color(0.08, 0.06, 0.05, 0.92), UI.ARANCIO)
	dado_pop.visible = false
	dado_pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dado_pop)
	# registro
	registro = UI.pannello(Color(0.07, 0.05, 0.05, 0.96))
	registro.visible = false
	add_child(registro)
	var rv := VBoxContainer.new()
	registro.add_child(rv)
	var rh := HBoxContainer.new()
	rv.add_child(rh)
	var rt := UI.etichetta("Registro della corsa", 28, UI.ARANCIO, UI.titolo_font())
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(rt)
	var rc := UI.pulsante("Chiudi", 22)
	rc.pressed.connect(func(): registro.visible = false)
	rh.add_child(rc)
	reg_testo = RichTextLabel.new()
	reg_testo.bbcode_enabled = true
	reg_testo.scroll_following = true
	reg_testo.add_theme_font_override("normal_font", UI.testo_font())
	reg_testo.add_theme_font_override("bold_font", UI.grassetto())
	reg_testo.add_theme_font_size_override("normal_font_size", 22)
	reg_testo.add_theme_font_size_override("bold_font_size", 22)
	reg_testo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reg_testo.custom_minimum_size = Vector2(420, 300)
	rv.add_child(reg_testo)
	# tutorial
	tutorial_box = UI.pannello(Color(0.12, 0.09, 0.05, 0.97), Color(1.0, 0.8, 0.3))
	tutorial_box.visible = false
	add_child(tutorial_box)
	var tv := VBoxContainer.new()
	tutorial_box.add_child(tv)
	var tt := UI.etichetta("TUTORIAL", 26, UI.ARANCIO, UI.titolo_font())
	tv.add_child(tt)
	tutorial_testo = RichTextLabel.new()
	tutorial_testo.bbcode_enabled = true
	tutorial_testo.fit_content = true
	tutorial_testo.scroll_active = false
	tutorial_testo.custom_minimum_size = Vector2(420, 40)
	tutorial_testo.add_theme_font_override("normal_font", UI.testo_font())
	tutorial_testo.add_theme_font_override("bold_font", UI.grassetto())
	tutorial_testo.add_theme_font_size_override("normal_font_size", 23)
	tutorial_testo.add_theme_font_size_override("bold_font_size", 23)
	tutorial_testo.add_theme_color_override("default_color", UI.CREMA)
	tv.add_child(tutorial_testo)
	tutorial_ok = UI.pulsante("Avanti", 24, Color(0.2, 0.45, 0.2))
	tutorial_ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	tv.add_child(tutorial_ok)
	get_viewport().size_changed.connect(_disponi)
	_disponi()

func imposta(motore: Motore, mondo_: Mondo) -> void:
	m = motore
	mondo = mondo_
	for c in squadre_box.get_children():
		c.queue_free()
	schede.clear()
	for g in m.s.giocatori:
		var sc := _crea_scheda(g)
		squadre_box.add_child(sc)
		schede[int(g.i)] = sc
	aggiorna()

# ------------------------------------------------------------------ disposizione

func _disponi() -> void:
	var vs := get_viewport_rect().size
	verticale = vs.y > vs.x * 1.05
	var logo := barra.find_child("logo", true, false)
	if logo:
		logo.visible = vs.x >= 1300
	barra.position = Vector2(0, 0)
	barra.size = Vector2(vs.x, 0)
	var alto := 72.0
	if verticale:
		squadre_box.vertical = false
		squadre_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		squadre_scroll.position = Vector2(0, vs.y - 250)
		squadre_scroll.size = Vector2(vs.x, 250)
		squadre_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		decisione.custom_minimum_size = Vector2(vs.x - 20, 0)
		dec_testo.custom_minimum_size.x = vs.x - 60
		suggerimento.custom_minimum_size.x = vs.x - 60
	else:
		squadre_box.vertical = true
		var largo := 360.0
		squadre_scroll.position = Vector2(vs.x - largo - 6, alto)
		squadre_scroll.size = Vector2(largo, vs.y - alto - 6)
		squadre_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		# niente scorrimento laterale: le schede prendono la larghezza della colonna (prima restavano larghe e tagliate)
		squadre_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		squadre_box.size = Vector2(largo, squadre_box.size.y)
		var w := minf(980.0, vs.x - largo - 40)
		decisione.custom_minimum_size = Vector2(w, 0)
		dec_testo.custom_minimum_size.x = w - 40
		suggerimento.custom_minimum_size.x = w - 40
	# il contenitore non si riordina da solo quando cambia verso: senza questo le schede restavano larghe e tagliate
	squadre_box.queue_sort()
	_posiziona_decisione()
	_posiziona_avvisi()
	registro.position = Vector2(20, alto + 10)
	registro.size = Vector2(minf(760, vs.x - 40), vs.y - alto - 280 if verticale else vs.y - alto - 30)
	reg_testo.custom_minimum_size = Vector2(minf(700, vs.x - 80), 200)
	var tw := minf(640.0, vs.x - 40)
	tutorial_box.custom_minimum_size = Vector2(tw, 0)
	tutorial_testo.custom_minimum_size.x = tw - 40
	tutorial_box.position = Vector2(20, alto + 10)

func _posiziona_avvisi() -> void:
	var vs := get_viewport_rect().size
	var y := 82.0
	if tutorial_box.visible:
		y = tutorial_box.position.y + tutorial_box.size.y + 8
	if verticale:
		avvisi.position = Vector2(10, maxf(y, vs.y * 0.3))
		avvisi.size = Vector2(vs.x - 20, 200)
	elif vs.x < 1300:
		avvisi.position = Vector2(20, y)
		avvisi.size = Vector2(vs.x - 420, 200)
	else:
		avvisi.position = Vector2(minf(700, vs.x * 0.36) if not tutorial_box.visible else 20, y if tutorial_box.visible else 82.0)
		avvisi.size = Vector2(minf(700, vs.x - 40), 300)

func _posiziona_decisione() -> void:
	var vs := get_viewport_rect().size
	decisione.reset_size()
	var sz := decisione.get_combined_minimum_size()
	if verticale:
		decisione.position = Vector2(10, vs.y - 260 - sz.y)
	else:
		var largo := 366.0
		var w := minf(980.0, vs.x - 360.0 - 40)
		decisione.custom_minimum_size.x = w
		dec_testo.custom_minimum_size.x = w - 40
		suggerimento.custom_minimum_size.x = w - 40
		decisione.reset_size()
		sz = decisione.get_combined_minimum_size()
		if vs.y - sz.y - 14 < 78 and decisione.custom_minimum_size.x < vs.x - 20:
			# finestra bassa: il pannello prende tutta la larghezza (sopra le schede) invece di uscire dall'alto
			decisione.custom_minimum_size.x = vs.x - 20
			dec_testo.custom_minimum_size.x = vs.x - 60
			suggerimento.custom_minimum_size.x = vs.x - 60
			decisione.reset_size()
			sz = decisione.get_combined_minimum_size()
		decisione.position = Vector2(maxf(10, (vs.x - largo - sz.x) / 2.0), maxf(76, vs.y - sz.y - 14))

# ------------------------------------------------------------------ schede delle squadre

func _crea_scheda(g: Dictionary) -> PanelContainer:
	var col: Color = Dati.RGB[g.colore]
	var p := UI.pannello(Color(0.1, 0.08, 0.07, 0.93), col.darkened(0.2))
	p.custom_minimum_size = Vector2(340, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	p.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var nome := UI.etichetta(g.nome, 26, col.lightened(0.2), UI.corsivo())
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	nome.custom_minimum_size.x = 120
	hb.add_child(nome)
	var extra := UI.etichetta("", 20, UI.SABBIA, UI.grassetto())
	hb.add_child(extra)
	var dadi := HBoxContainer.new()
	dadi.add_theme_constant_override("separation", 6)
	vb.add_child(dadi)
	var plance := HBoxContainer.new()
	plance.add_theme_constant_override("separation", 4)
	vb.add_child(plance)
	var stato := UI.etichetta("", 18, Color(0.85, 0.8, 0.72), UI.testo_font(), 320)
	vb.add_child(stato)
	p.set_meta("extra", extra)
	p.set_meta("dadi", dadi)
	p.set_meta("plance", plance)
	p.set_meta("stato", stato)
	p.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			mostra_squadra(int(g.i)))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

func _plancia_mini(v: Dictionary, g: Dictionary, larghezza := 104.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(larghezza, larghezza * 0.61)
	var img := TextureRect.new()
	img.texture = load("res://assets/carte/plancia_%s_%s.webp" % [g.colore, v.taglia])
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(img)
	if v.stato != "ok":
		img.modulate = Color(0.45, 0.42, 0.42) if v.stato == "ko" else Color(0.25, 0.22, 0.22)
	if v.mosso and v.stato == "ok":
		img.modulate = Color(0.72, 0.72, 0.72)
	# danni sui due spazi rossi
	for j in v.danni.size():
		var d: Dictionary = v.danni[j]
		var t := TextureRect.new()
		t.texture = load("res://assets/carte/danno_retro.webp")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = Vector2(larghezza * 0.22, larghezza * 0.22)
		t.position = Vector2(larghezza * (0.06 + j * 0.62), larghezza * 0.33)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(t)
	if v.fuoco:
		var f := TextureRect.new()
		f.texture = load("res://assets/carte/gettone_fuoco.webp")
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		f.size = Vector2(larghezza * 0.3, larghezza * 0.24)
		f.position = Vector2(larghezza * 0.68, 0)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(f)
	if v.stato != "ok":
		var l := UI.etichetta("ELIMINATA" if v.stato == "elim" else "FUORI USO", int(larghezza * 0.16), UI.ROSSO, UI.grassetto())
		l.position = Vector2(4, larghezza * 0.18)
		l.size = Vector2(larghezza - 8, larghezza * 0.25)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.rotation = -0.12
		c.add_child(l)
	elif int(v.coste) > 0:
		var l := UI.etichetta("inerzia %d/2" % int(v.coste), int(larghezza * 0.13), UI.SABBIA, UI.grassetto())
		l.position = Vector2(larghezza * 0.55, larghezza * 0.45)
		c.add_child(l)
	if not v.pot.is_empty():
		var l := UI.etichetta("+%d" % v.pot.size(), int(larghezza * 0.14), Color(1, 0.8, 0.3), UI.grassetto())
		l.position = Vector2(larghezza * 0.04, 0)
		c.add_child(l)
	return c

func aggiorna() -> void:
	if m == null:
		return
	var g_t = m.s.giocatori[int(m.s.di_turno)] if int(m.s.di_turno) >= 0 else null
	var t := "Round %d   -   Dado strada: %d" % [int(m.s.round), int(m.s.strada)]
	if g_t != null:
		t += "   -   Tocca a %s" % g_t.nome
	var restano: int = m.s.tessere.size()
	if int(m.s.finale) >= 0:
		t += "   -   TRAGUARDO in vista"
	elif m.n_giocatori() == 2:
		t += "   -   Tessera %d di 5" % restano
	info.text = t
	squadre_box.queue_sort()
	for g in m.s.giocatori:
		var p: PanelContainer = schede[int(g.i)]
		var ex: Label = p.get_meta("extra")
		var testo := ""
		if g.capo != "":
			testo = Dati.CAPI[g.capo].nome
		if m.s.esp.officina:
			testo += "  gettoni %d" % int(g.gettoni)
		if g.fuori:
			testo = "FUORI CORSA"
		ex.text = testo
		var dadi: HBoxContainer = p.get_meta("dadi")
		for c in dadi.get_children():
			c.queue_free()
		var col: Color = Dati.RGB[g.colore]
		for d in g.dadi:
			if d.has("c"):
				dadi.add_child(UI.carta_tedesca(g.colore, int(d.c), 50, d.u, not d.u and int(g.i) in mani_coperte))
			else:
				dadi.add_child(UI.dado(int(d.v), col, 38, d.u))
		var lc := UI.etichetta("turni %d/3" % int(g.turni), 18, UI.SABBIA, UI.grassetto())
		lc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dadi.add_child(lc)
		if not m.s.esp.officina or not g.comando_usato:
			pass
		var pl: HBoxContainer = p.get_meta("plance")
		for c in pl.get_children():
			c.queue_free()
		for v in m.s.veicoli:
			if int(v.g) == int(g.i):
				pl.add_child(_plancia_mini(v, g))
		var st: Label = p.get_meta("stato")
		var parti := []
		if g.comando_usato:
			parti.append("comando usato")
		if int(g.elicottero) >= 0:
			parti.append("elicottero in volo")
		st.text = ", ".join(parti)
		var di_turno: bool = int(m.s.di_turno) == int(g.i)
		p.add_theme_stylebox_override("panel", UI.stile(Color(0.16, 0.11, 0.07, 0.95) if di_turno else Color(0.1, 0.08, 0.07, 0.9),
			Color(1, 0.8, 0.3) if di_turno else col.darkened(0.3), 12, 4 if di_turno else 2))

# ------------------------------------------------------------------ decisioni

func nascondi_decisione() -> void:
	decisione.visible = false
	attesa_corrente = null
	opzioni_per_cella.clear()
	if mondo:
		mondo.togli_spazi()

func attendi(testo: String) -> void:
	decisione.visible = true
	attesa_corrente = null
	dec_chi.text = ""
	dec_testo.text = testo
	suggerimento.text = ""
	for c in dec_opzioni.get_children():
		c.queue_free()
	opzioni_per_cella.clear()
	mondo.togli_spazi()
	_posiziona_decisione.call_deferred()

## mostra una decisione da prendere su questo schermo. consigliata: indice suggerito (tutorial) o -1.
## solo: se >= 0 l'unica opzione ammessa (tutorial guidato)
func mostra_decisione(a: Dictionary, consigliata := -1, solo := -1) -> void:
	attesa_corrente = a
	decisione.visible = true
	var g: Dictionary = m.s.giocatori[int(a.g)]
	dec_chi.text = "Tocca a %s" % g.nome
	dec_chi.add_theme_color_override("font_color", Dati.RGB[g.colore].lightened(0.25))
	dec_testo.text = a.testo
	suggerimento.text = _aiuto(a)
	for c in dec_opzioni.get_children():
		c.queue_free()
	opzioni_per_cella.clear()
	if a.tipo == "assegna" and not a.opzioni.is_empty() and int(a.opzioni[0].get("v", -1)) >= 0 and not a.opzioni[0].get("costa", false):
		_assegna_compatto(a, consigliata, solo)
		_posiziona_decisione.call_deferred()
		mondo.togli_spazi()
		return
	var spaziali: bool = a.tipo in ["passo", "elicottero", "spazio", "spargi", "sbircia"]
	var celle := []
	var op: Array = a.opzioni
	for i in op.size():
		var o: Dictionary = op[i]
		var k := int(o.get("k", -1))
		if spaziali and k >= 0 and m.sul_tabellone(k):
			var col := Color(0.2, 1.0, 0.35)
			var tx: String = o.get("testo", "")
			if "eliminata" in tx:
				col = Color(1.0, 0.15, 0.1)
			elif "pericolo" in tx or "scontro" in tx or "fango" in tx or "fuoco" in tx or "rampa" in tx or "melma" in tx:
				col = Color(1.0, 0.8, 0.15)
			if solo >= 0 and i != solo:
				continue
			celle.append({"k": k, "colore": col, "testo": tx})
			opzioni_per_cella[k] = i
			if a.tipo != "passo":
				continue
		if a.tipo == "elicottero":
			continue
		var b := _bottone_opzione(a, o, i)
		if solo >= 0 and i != solo:
			b.disabled = true
		if i == consigliata:
			b.add_theme_stylebox_override("normal", UI.stile(Color(0.15, 0.45, 0.15), Color(1, 0.9, 0.4), 8, 3))
		dec_opzioni.add_child(b)
	mondo.mostra_spazi(celle)
	if a.tipo == "elicottero":
		var l := UI.etichetta("Tocca uno degli spazi verdi sul tabellone.", 22, UI.SABBIA, UI.grassetto())
		dec_opzioni.add_child(l)
	if spaziali and a.tipo != "passo" and a.tipo != "elicottero":
		var l := UI.etichetta("Puoi anche toccare lo spazio sul tabellone.", 20, UI.SABBIA)
		dec_opzioni.add_child(l)
	_posiziona_decisione.call_deferred()

## assegnazione: una riga per auto, con la plancia e i dadi da toccare
func _assegna_compatto(a: Dictionary, consigliata: int, solo: int) -> void:
	var g: Dictionary = m.s.giocatori[int(a.g)]
	var col: Color = Dati.RGB[g.colore]
	var righe := {}
	var ordine := []
	for i in a.opzioni.size():
		var o: Dictionary = a.opzioni[i]
		var v := int(o.v)
		if not righe.has(v):
			righe[v] = []
			ordine.append(v)
		righe[v].append(i)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	dec_opzioni.add_child(vb)
	for v in ordine:
		var veic: Dictionary = m.s.veicoli[v]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		vb.add_child(r)
		var pm := TextureRect.new()
		pm.texture = load("res://assets/carte/plancia_%s_%s.webp" % [g.colore, veic.taglia])
		pm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pm.custom_minimum_size = Vector2(96, 58)
		r.add_child(pm)
		var l := UI.etichetta(Dati.NOMI_TAGLIE[veic.taglia], 24, UI.CREMA, UI.grassetto())
		l.custom_minimum_size.x = 80
		r.add_child(l)
		for i in righe[v]:
			var o: Dictionary = a.opzioni[i]
			var b := Button.new()
			var carta: bool = g.dadi[int(o.d)].has("c")
			b.custom_minimum_size = Vector2(58, 82) if carta else Vector2(64, 64)
			b.focus_mode = Control.FOCUS_NONE
			var sb := UI.stile(Color(0.25, 0.2, 0.18), Color(0.5, 0.4, 0.3), 10, 2)
			if i == consigliata:
				sb = UI.stile(Color(0.15, 0.45, 0.15), Color(1, 0.9, 0.4), 10, 3)
			b.add_theme_stylebox_override("normal", sb)
			b.add_theme_stylebox_override("hover", UI.stile(Color(0.4, 0.3, 0.2), Color(1, 0.85, 0.4), 10, 3))
			b.add_theme_stylebox_override("pressed", sb)
			b.add_theme_stylebox_override("disabled", UI.stile(Color(0.15, 0.13, 0.12), Color(0.3, 0.25, 0.2), 10, 2))
			var d: Control = UI.carta_tedesca(g.colore, int(g.dadi[int(o.d)].c), 70) if carta else UI.dado(int(o.val), col, 48)
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
			d.position = Vector2(6, 6) if carta else Vector2(8, 8)
			b.add_child(d)
			b.tooltip_text = o.testo
			if solo >= 0 and i != solo:
				b.disabled = true
				d.modulate = Color(1, 1, 1, 0.35)
			b.pressed.connect(func(): _sceglie(i))
			r.add_child(b)

func _bottone_opzione(a: Dictionary, o: Dictionary, i: int) -> Button:
	var testo: String = o.get("testo", "?")
	var b := UI.pulsante("", 22, _colore_opzione(a, o), 0)
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 8)
	b.add_child(hb)
	var g: Dictionary = m.s.giocatori[int(a.g)]
	if o.has("val") and a.tipo in ["assegna", "comando"]:
		var dd: Control = UI.dado(int(o.val), Dati.RGB[g.colore], 36)
		if int(o.get("d", -1)) >= 0 and g.dadi[int(o.d)].has("c"):
			dd = UI.carta_tedesca(g.colore, int(g.dadi[int(o.d)].c), 48)
		dd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(dd)
	if a.tipo == "assegna" and int(o.get("v", -1)) >= 0:
		var v: Dictionary = m.s.veicoli[int(o.v)]
		var pm := TextureRect.new()
		pm.texture = load("res://assets/carte/plancia_%s_%s.webp" % [g.colore, v.taglia])
		pm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pm.custom_minimum_size = Vector2(64, 40)
		pm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(pm)
	var l := UI.etichetta(testo, 22, UI.CREMA, UI.grassetto())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if testo.length() > 46:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380
	hb.add_child(l)
	var lw := UI.grassetto().get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		lw = 380
	var largo := lw + 36.0
	var alto := 52.0
	for c in hb.get_children():
		if c != l:
			largo += c.custom_minimum_size.x + 8
			alto = maxf(alto, c.custom_minimum_size.y + 14)
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		alto = maxf(alto, 22 * 1.3 * ceil(UI.grassetto().get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x / 380.0) + 18)
	b.custom_minimum_size = Vector2(largo, alto)
	hb.position = Vector2(14, 7)
	b.resized.connect(func(): hb.position = Vector2(14, (b.size.y - hb.get_combined_minimum_size().y) / 2.0))
	b.pressed.connect(func(): _sceglie(i))
	var img: String = o.get("img", "")
	if img != "":
		b.mouse_entered.connect(func(): _anteprima_carta(img))
	return b

func _colore_opzione(a: Dictionary, o: Dictionary) -> Color:
	var tx: String = o.get("testo", "")
	if "eliminata" in tx:
		return Color(0.55, 0.08, 0.06)
	if o.get("si", true) == false or tx.begins_with("Nessun") or tx.begins_with("No") or tx == "Niente" or int(o.get("w", 0)) < 0:
		return Color(0.28, 0.24, 0.22)
	return Color(0.5, 0.2, 0.1)

func _sceglie(i: int) -> void:
	if attesa_corrente == null:
		return
	nascondi_decisione()
	scelta.emit(i)

func tocca_cella(k: int) -> void:
	if attesa_corrente != null and opzioni_per_cella.has(k):
		_sceglie(int(opzioni_per_cella[k]))
	elif attesa_corrente == null and m != null:
		_info_cella(k)

func sopra_cella(k: int) -> void:
	if attesa_corrente != null and opzioni_per_cella.has(k):
		suggerimento.text = attesa_corrente.opzioni[int(opzioni_per_cella[k])].get("testo", "")
	elif attesa_corrente != null:
		suggerimento.text = _aiuto(attesa_corrente)

func _info_cella(k: int) -> void:
	if not m.sul_tabellone(k):
		return
	var tr := m.terreno(k)
	var t: String = Dati.TERRENI[tr].nome + ": " + Dati.TERRENI[tr].testo
	var p = m.pericolo(k)
	if p != null:
		t += "  -  Pericolo " + (Dati.PERICOLI[p.t].nome + ": " + Dati.PERICOLI[p.t].testo if p.su else "coperto")
	for v in m.veicoli_in(k):
		t += "  -  " + m.Nome_v(v)
	avviso(t, "info")

func _aiuto(a: Dictionary) -> String:
	match a.tipo:
		"assegna" when m._ted(): return "Il numero sulla carta sono le mosse dell'auto. Le carte che non giochi restano in mano per il round dopo; a fine round si pesca fino a 5."
		"assegna": return "Il numero del dado sono le mosse dell'auto. Le auto già mosse in questo round non possono ricevere un altro dado (al massimo vanno avanti per inerzia di 1 spazio)."
		"comando" when m._ted(): return "Una volta per round puoi giocare un'altra carta su un comando della tua plancia: il valore deve stare nell'intervallo indicato."
		"comando": return "Una volta per round puoi mettere un altro dado su un comando della tua plancia: il valore deve stare nell'intervallo indicato."
		"passo": return "Si va sempre in uno dei tre spazi davanti. Verde: via libera. Giallo: attenzione (pericolo, fango, scontro...). Rosso: eliminata!"
		"bonus": return "Sei partita dalla strada e sei rimasta sulla strada: puoi aggiungere il dado strada, ma devi usare tutte le mosse."
		"spara": return "Puoi colpire un veicolo nei tre spazi davanti a te. Il dado di tiro deve mostrare la taglia del bersaglio."
		"ritira": return "Chi ha il veicolo più grande in uno scontro può far ritirare una volta entrambi i dadi."
		"elicottero": return "L'elicottero si posa su uno spazio vuoto e spara davanti a sé. Chi finisce il turno sotto un elicottero è eliminato."
	return ""

# ------------------------------------------------------------------ avvisi, dadi, registro

func avviso(testo: String, tipo := "info") -> void:
	var col := UI.CREMA
	var size := 24
	match tipo:
		"scontro":
			col = Color(1.0, 0.6, 0.2)
			size = 30
		"male":
			col = Color(1.0, 0.4, 0.35)
			size = 27
		"titolo":
			col = UI.ARANCIO
			size = 30
		"bene":
			col = Color(0.5, 1.0, 0.5)
		"pericolo":
			col = Color(1.0, 0.85, 0.3)
			size = 28
	_posiziona_avvisi()
	var p := UI.pannello(Color(0.06, 0.04, 0.04, 0.85), col.darkened(0.3))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.etichetta(testo, size, col, UI.grassetto(), minf(640, avvisi.size.x - 30))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	avvisi.add_child(p)
	var vs := get_viewport_rect().size
	var massimo := 1 if (verticale or vs.x < 1300) else 3
	while avvisi.get_child_count() > massimo:
		var c := avvisi.get_child(0)
		avvisi.remove_child(c)
		c.queue_free()
	var tw := p.create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.finished.connect(p.queue_free)

## German Engineering: la carta girata al posto del dado di tiro
func mostra_carta_tiro(colore: String, c: int, faccia: int, durata := 1.0) -> void:
	for x in dado_pop.get_children():
		x.queue_free()
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dado_pop.add_child(vb)
	vb.add_child(UI.etichetta("Carta di tiro", 24, UI.SABBIA, UI.grassetto()))
	var tr := UI.carta_tedesca(colore, c, 220, false, false, false)
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(tr)
	var l := UI.etichetta(Dati.NOMI_TIRO[Dati.DADO_TIRO[faccia]], 24, UI.CREMA, UI.grassetto())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l)
	_mostra_pop(durata)

func _mostra_pop(durata: float) -> void:
	dado_pop.visible = true
	dado_pop.reset_size()
	var vs := get_viewport_rect().size
	dado_pop.position = Vector2((vs.x - dado_pop.size.x) / 2.0 - (180 if not verticale else 0), vs.y * 0.24)
	dado_pop.scale = Vector2(0.6, 0.6)
	dado_pop.pivot_offset = dado_pop.size / 2.0
	var tw := dado_pop.create_tween()
	tw.tween_property(dado_pop, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(durata)
	tw.tween_callback(func(): dado_pop.visible = false)

func mostra_dado(tipo: String, faccia: int, durata := 0.9) -> void:
	for c in dado_pop.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dado_pop.add_child(vb)
	var nomi := {"direzione": "Dado direzione", "strada": "Dado strada", "tiro": "Dado di tiro", "acrobazia": "Dado acrobazia",
		"scontro": "Dado scontro", "fuoco": "Dado del fuoco"}
	vb.add_child(UI.etichetta(nomi.get(tipo, "Dado"), 24, UI.SABBIA, UI.grassetto()))
	var c := Control.new()
	c.custom_minimum_size = Vector2(150, 150)
	vb.add_child(c)
	if tipo == "direzione":
		var fr := FrecciaDirezione.new()
		fr.dir = faccia
		fr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.add_child(fr)
	else:
		var at := AtlasTexture.new()
		var tx: Texture2D = load("res://assets/img/dado_%s.webp" % tipo)
		at.atlas = tx
		var w := tx.get_width() / 3.0
		var h := tx.get_height() / 3.0
		at.region = Rect2((faccia % 3) * w, h + (faccia / 3) * h, w, h)
		var tr := TextureRect.new()
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if faccia >= 3:
			tr.flip_h = true
			tr.flip_v = true
		c.add_child(tr)
	var testo := ""
	match tipo:
		"direzione": testo = Dati.NOMI_DIR[faccia]
		"strada": testo = "+%d" % Dati.DADO_STRADA[faccia]
		"tiro": testo = Dati.NOMI_TIRO[Dati.DADO_TIRO[faccia]]
		"acrobazia": testo = "%d spazi" % Dati.DADO_ACRO[faccia]
		"scontro": testo = "si sposta chi sta " + ("SOPRA" if Dati.DADO_SCONTRO[faccia] == "sopra" else "SOTTO")
		"fuoco": testo = {"elim": "eliminata!", "spento": "si spegne", "+2": "+2 mosse", "+1": "+1 mossa"}[Dati.DADO_FUOCO[faccia]]
	var l := UI.etichetta(testo, 24, UI.CREMA, UI.grassetto())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l)
	dado_pop.visible = true
	dado_pop.reset_size()
	var vs := get_viewport_rect().size
	dado_pop.position = Vector2((vs.x - dado_pop.size.x) / 2.0 - (180 if not verticale else 0), vs.y * 0.28)
	dado_pop.scale = Vector2(0.6, 0.6)
	dado_pop.pivot_offset = dado_pop.size / 2.0
	var tw := dado_pop.create_tween()
	tw.tween_property(dado_pop, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(durata)
	tw.tween_callback(func(): dado_pop.visible = false)

func registra(testo: String, tipo: String) -> void:
	var col := "#f2e6cc"
	match tipo:
		"titolo": col = "#ff9a3c"
		"male": col = "#ff7a6a"
		"scontro": col = "#ffb347"
		"bene": col = "#8af08a"
		"dado": col = "#d8c8a8"
		"pericolo": col = "#ffd75a"
	reg_testo.append_text("[color=%s]%s[/color]\n" % [col, testo.replace("[", "(").replace("]", ")")])

func _mostra_registro() -> void:
	registro.visible = not registro.visible

# ------------------------------------------------------------------ visore delle carte e della squadra

func _anteprima_carta(img: String) -> void:
	pass

func chiudi_visore() -> void:
	if visore:
		visore.queue_free()
		visore = null

func _nuovo_visore(titolo: String) -> VBoxContainer:
	chiudi_visore()
	visore = Control.new()
	visore.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(visore)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.72)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed:
			chiudi_visore())
	visore.add_child(fondo)
	var sc := ScrollContainer.new()
	var vs := get_viewport_rect().size
	sc.position = Vector2(20, 80)
	sc.size = Vector2(vs.x - 40, vs.y - 100)
	visore.add_child(sc)
	var p := UI.pannello(Color(0.1, 0.07, 0.06, 0.97), UI.ARANCIO)
	p.custom_minimum_size = Vector2(minf(1300, vs.x - 60), 0)
	sc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var t := UI.etichetta(titolo, 32, UI.ARANCIO, UI.titolo_font())
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
	var c := UI.pulsante("Chiudi", 22)
	c.pressed.connect(chiudi_visore)
	hb.add_child(c)
	return vb

func mostra_squadra(gi: int) -> void:
	var g: Dictionary = m.s.giocatori[gi]
	var vb := _nuovo_visore(g.nome)
	var vs := get_viewport_rect().size
	var largo := minf(1240, vs.x - 100)
	var riga := HFlowContainer.new()
	riga.add_theme_constant_override("h_separation", 14)
	riga.add_theme_constant_override("v_separation", 14)
	vb.add_child(riga)
	# plancia dei comandi (caposquadra o base)
	var cimg := "res://assets/carte/capo_%s.webp" % g.capo if g.capo != "" else "res://assets/carte/comandi_%s.webp" % g.colore
	var lato := minf(380, largo * 0.42)
	riga.add_child(UI.immagine(cimg, Vector2(lato * (0.6 if g.capo != "" else 1.0), lato)))
	var colonna := VBoxContainer.new()
	riga.add_child(colonna)
	for v in m.s.veicoli:
		if int(v.g) != gi:
			continue
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		colonna.add_child(r)
		r.add_child(_plancia_mini(v, g, minf(300, largo * 0.3)))
		var info_v := VBoxContainer.new()
		r.add_child(info_v)
		var stato := "in corsa" if v.stato == "ok" else ("fuori uso" if v.stato == "ko" else "eliminata")
		info_v.add_child(UI.etichetta("%s %s - %s%s" % [Dati.NOMI_TAGLIE[v.taglia], Dati.MODELLI[v.taglia], stato, ", in fiamme" if v.fuoco else ""], 22, UI.CREMA, UI.grassetto()))
		var dn := HBoxContainer.new()
		info_v.add_child(dn)
		for d in v.danni:
			var img: String = "res://assets/carte/" + Dati.DANNI[d.t].img + ".webp"
			dn.add_child(UI.immagine(img, Vector2(70, 70)))
			if str(d.get("carta", "")) != "":
				dn.add_child(UI.immagine("res://assets/carte/dur_%s.webp" % d.carta, Vector2(70, 98)))
		for c in v.pot:
			var pr := HBoxContainer.new()
			info_v.add_child(pr)
			pr.add_child(UI.immagine("res://assets/carte/pot_%s.webp" % c, Vector2(80, 112)))
			pr.add_child(UI.etichetta("%s: %s" % [Dati.POTENZIAMENTI[c].nome, Dati.POTENZIAMENTI[c].testo], 20, UI.CREMA, UI.testo_font(), minf(420, largo * 0.35)))
	if g.capo != "":
		var d: Dictionary = Dati.CAPI[g.capo]
		vb.add_child(UI.etichetta("%s, %s. %s: %s" % [d.nome, d.titolo.to_lower(), d.potere, d.testo], 22, UI.SABBIA, UI.testo_font(), largo))
	var cm := []
	for c in m.comandi_di(gi):
		cm.append("%s (%s): %s" % [Dati.COMANDI[c[0]].nome, Dati.valori_testo(int(c[1]), int(c[2])), Dati.COMANDI[c[0]].testo])
	vb.add_child(UI.etichetta("Comandi:\n" + "\n".join(cm), 21, UI.CREMA, UI.testo_font(), largo))

func mostra_carta(img: String, testo: String) -> void:
	var vb := _nuovo_visore("Carta")
	vb.add_child(UI.immagine(img, Vector2(400, 560)))
	vb.add_child(UI.etichetta(testo, 22, UI.CREMA, UI.testo_font(), 600))

# ------------------------------------------------------------------ tutorial

func mostra_tutorial(testo: String, con_avanti := true) -> void:
	tutorial_box.visible = true
	tutorial_testo.text = testo
	tutorial_ok.visible = con_avanti
	tutorial_box.reset_size()

func nascondi_tutorial() -> void:
	tutorial_box.visible = false
