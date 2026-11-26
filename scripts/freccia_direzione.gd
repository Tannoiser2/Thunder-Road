class_name FrecciaDirezione
extends Control
## Faccia del dado direzione: lo spazio dell'auto al centro e lo spazio di arrivo evidenziato
## (le auto corrono verso destra, come sul tabellone).

var dir := 0

func _draw() -> void:
	var c := size / 2.0
	var w := size.x * 0.27
	var h := size.y * 0.24
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.29, 0.6))
	# 0 A, 1 AS, 2 AD, 3 I, 4 IS, 5 ID
	var off := [Vector2(1, 0), Vector2(0.55, -1), Vector2(0.55, 1), Vector2(-1, 0), Vector2(-0.45, -1), Vector2(-0.45, 1)]
	for i in 6:
		var p: Vector2 = c + Vector2(off[i].x * w, off[i].y * h)
		_chevron(p, w * 0.92, h * 0.9, Color(1.0, 0.95, 0.8) if i == dir else Color(0.33, 0.2, 0.45), i == dir)
	_chevron(c, w * 0.92, h * 0.9, Color(0.2, 0.12, 0.28), false)
	draw_string(UI.grassetto(), c + Vector2(-w * 0.3, h * 0.2), "AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.5), Color(1, 0.95, 0.8))

func _chevron(p: Vector2, w: float, h: float, col: Color, pieno: bool) -> void:
	var pts := PackedVector2Array([p + Vector2(-w / 2, -h / 2), p + Vector2(w * 0.35, -h / 2), p + Vector2(w / 2, 0),
		p + Vector2(w * 0.35, h / 2), p + Vector2(-w / 2, h / 2), p + Vector2(-w * 0.35, 0)])
	draw_colored_polygon(pts, col)
