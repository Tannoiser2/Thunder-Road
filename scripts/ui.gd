class_name UI
extends RefCounted
## Mattoncini dell'interfaccia: font, colori, pannelli e pulsanti a tema «strada nel deserto».
## Regola di casa: ogni testo che va a capo ha una larghezza minima (niente colonne di una lettera).

const ARANCIO := Color(0.97, 0.55, 0.12)
const ROSSO := Color(0.86, 0.16, 0.12)
const CREMA := Color(0.95, 0.9, 0.8)
const SABBIA := Color(0.96, 0.75, 0.48)
const SCURO := Color(0.09, 0.07, 0.07, 0.94)
const FERRO := Color(0.2, 0.17, 0.16, 0.96)
const VERDE := Color(0.35, 0.8, 0.4)

static var _f := {}

static func font(nome: String) -> Font:
	if not _f.has(nome):
		_f[nome] = load("res://assets/font/%s.ttf" % nome)
	return _f[nome]

static func titolo_font() -> Font:
	return font("RubikDirt-Regular")

static func testo_font() -> Font:
	return font("BarlowCondensed-Medium")

static func grassetto() -> Font:
	return font("BarlowCondensed-Bold")

static func corsivo() -> Font:
	return font("BarlowCondensed-ExtraBoldItalic")

static func etichetta(testo: String, size := 22, colore := CREMA, f: Font = null, larghezza := 0.0) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_override("font", f if f else testo_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 4 if size >= 26 else 2)
	if larghezza > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = larghezza
	return l

static func stile(colore: Color, bordo := Color(0.45, 0.3, 0.2), raggio := 10, spessore := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = colore
	sb.border_color = bordo
	sb.set_border_width_all(spessore)
	sb.set_corner_radius_all(raggio)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	return sb

static func pannello(colore := SCURO, bordo := Color(0.55, 0.32, 0.18)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stile(colore, bordo, 12, 3))
	return p

static func pulsante(testo: String, size := 24, colore := Color(0.62, 0.18, 0.1), larghezza := 0.0) -> Button:
	var b := Button.new()
	b.text = testo
	b.add_theme_font_override("font", grassetto())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", CREMA)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.5))
	b.add_theme_stylebox_override("normal", stile(colore, colore.lightened(0.35), 8, 2))
	b.add_theme_stylebox_override("hover", stile(colore.lightened(0.15), Color(1, 0.8, 0.4), 8, 3))
	b.add_theme_stylebox_override("pressed", stile(colore.darkened(0.25), Color(1, 0.8, 0.4), 8, 3))
	b.add_theme_stylebox_override("disabled", stile(Color(0.22, 0.2, 0.19), Color(0.35, 0.3, 0.28), 8, 2))
	b.add_theme_stylebox_override("focus", stile(Color(0, 0, 0, 0), Color(1, 0.85, 0.5), 8, 2))
	b.custom_minimum_size = Vector2(maxf(larghezza, 60.0), size * 1.9)
	if larghezza > 0:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	return b

static func immagine(percorso: String, dim: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(percorso)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = dim
	return t

## carta di German Engineering (al posto del dado di movimento)
## coperta: si vede il dorso. Il valore è ripetuto in grande nell'angolo, perché da piccola la carta non si legge.
static func carta_tedesca(colore: String, c: int, alto := 52.0, usata := false, coperta := false, numero := true) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(round(alto * 0.65), alto)
	var t := TextureRect.new()
	t.texture = load("res://assets/carte/tedesche/%s_%s.webp" % [colore, "retro" if coperta else str(c)])
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(t)
	if numero and not coperta:
		var val: int = Dati.CARTE_TEDESCHE[colore][c][0]
		var l := Label.new()
		l.text = str(val)
		l.add_theme_font_override("font", grassetto())
		l.add_theme_font_size_override("font_size", int(alto * 0.5))
		l.add_theme_color_override("font_color", Dati.RGB[colore].lightened(0.25))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", maxi(4, int(alto * 0.1)))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
	if usata:
		box.modulate = Color(0.45, 0.45, 0.45, 0.8)
	return box

## faccia di un dado da movimento disegnata (niente simboli speciali nei font)
static func dado(valore: int, colore: Color, lato := 44.0, usato := false) -> Control:
	var c := DadoDisegnato.new()
	c.valore = valore
	c.colore = colore
	c.usato = usato
	c.custom_minimum_size = Vector2(lato, lato)
	return c
