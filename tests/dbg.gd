extends SceneTree
func _init() -> void:
	root.size = Vector2i(1920, 1080)
	var sc: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(sc)
	for i in 10:
		await process_frame
	print("vp ", root.get_visible_rect(), " cs ", root.content_scale_size, " win ", DisplayServer.window_get_size())
	print("menu ", sc.menu.get_global_rect(), " vis ", sc.menu.visible, " corpo ", sc.menu.corpo.get_child_count(), " ", sc.menu.scroll.get_global_rect())
	quit()
