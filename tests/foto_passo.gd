extends SceneTree
## Screenshot di una decisione di movimento nel tutorial: -- <nome> <w> <h> <tipo attesa da aspettare> [n]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var w := int(a[1]); var h := int(a[2])
	var tipo: String = a[3]
	var quante := int(a[4]) if a.size() > 4 else 1
	root.size = Vector2i(w, h)
	DisplayServer.window_set_size(Vector2i(w, h))
	var sc: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(sc)
	await process_frame
	sc._scala_interfaccia()
	sc._avvia_tutorial()
	for i in 4:
		await create_timer(0.2).timeout
		sc.tutorial.avanti()
	var visti := 0
	for giro in 400:
		await create_timer(0.25).timeout
		var at = sc.m.s.attesa
		if at == null or sc.occupato:
			continue
		if sc.tipi[int(at.g)] != "umano":
			continue
		if at.tipo == tipo:
			visti += 1
			if visti >= quante:
				break
		sc._scelta_locale(sc.tutorial.consigliata)
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png("/tmp/%s.png" % a[0])
	print("salvata")
	quit()
