extends SceneTree
## Screenshot di una partita con German Engineering: -- <nome> <w> <h> <tipo attesa> [n]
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
	sc._nuova_dal_menu({"giocatori": [{"nome": "Stefano", "colore": "arancio", "tipo_ui": "umano"},
		{"nome": "Bot", "colore": "verde", "tipo_ui": "ia", "livello": 2}], "tedesca": true, "seme": 7, "partenza": "1a"})
	var visti := 0
	for giro in 600:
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
		sc._scelta_locale(0)
	await create_timer(1.0).timeout
	print("scroll ", sc.hud.squadre_scroll.size, " box ", sc.hud.squadre_box.size, " min ", sc.hud.squadre_box.get_combined_minimum_size())
	for p in sc.hud.squadre_box.get_children():
		print("pannello ", p.size, " min ", p.get_combined_minimum_size(), " vb ", p.get_child(0).get_combined_minimum_size())
		for c in p.get_child(0).get_children():
			print("   ", c.get_class(), " ", c.get_combined_minimum_size())
	root.get_texture().get_image().save_png("/tmp/%s.png" % a[0])
	print("salvata")
	quit()
