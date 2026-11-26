class_name DadoDisegnato
extends Control
## Dado a sei facce disegnato con i pallini (il colore è quello della squadra).

var valore := 1
var colore := Color.WHITE
var usato := false
var evidenziato := false

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c := colore if not usato else colore.darkened(0.6)
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(size.x * 0.18))
	sb.border_color = Color(1, 0.85, 0.3) if evidenziato else c.darkened(0.45)
	sb.set_border_width_all(4 if evidenziato else 2)
	draw_style_box(sb, r)
	var pal := Color(0.08, 0.08, 0.1) if c.get_luminance() > 0.45 else Color(0.97, 0.95, 0.9)
	if usato:
		pal.a = 0.5
	var p := {1: [[0.5, 0.5]], 2: [[0.27, 0.27], [0.73, 0.73]], 3: [[0.25, 0.25], [0.5, 0.5], [0.75, 0.75]],
		4: [[0.27, 0.27], [0.73, 0.27], [0.27, 0.73], [0.73, 0.73]], 5: [[0.25, 0.25], [0.75, 0.25], [0.5, 0.5], [0.25, 0.75], [0.75, 0.75]],
		6: [[0.27, 0.22], [0.73, 0.22], [0.27, 0.5], [0.73, 0.5], [0.27, 0.78], [0.73, 0.78]]}
	var v := clampi(valore, 1, 6)
	for q in p[v]:
		draw_circle(Vector2(q[0], q[1]) * size, size.x * 0.085, pal)
	if valore > 6:
		draw_string(UI.grassetto(), Vector2(size.x * 0.62, size.y * 0.98), str(valore), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.x * 0.4), pal)
