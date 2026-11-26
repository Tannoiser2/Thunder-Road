extends SceneTree
## Screenshot di prova: godot --path . -s tests/foto.gd -- <nome> <larghezza> <altezza> <secondi> [menu|corsa|tutorial]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var nome: String = a[0] if a.size() > 0 else "foto"
	var w := int(a[1]) if a.size() > 1 else 1920
	var h := int(a[2]) if a.size() > 2 else 1080
	var sec := float(a[3]) if a.size() > 3 else 6.0
	var cosa: String = a[4] if a.size() > 4 else "corsa"
	root.size = Vector2i(w, h)
	DisplayServer.window_set_size(Vector2i(w, h))
	var sc: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(sc)
	await process_frame
	await process_frame
	if cosa == "corsa":
		var conf := {"giocatori": [{"nome": "Stefano", "colore": "arancio", "tipo_ui": "ia", "livello": 2},
			{"nome": "BOT Furioso", "colore": "azzurro", "tipo_ui": "ia", "livello": 2},
			{"nome": "BOT Ruggine", "colore": "verde", "tipo_ui": "ia", "livello": 2}], "carneficina": a.size() > 5 and a[5] == "si", "officina": a.size() > 5 and a[5] == "si", "partenza": "1a", "seme": 11}
		sc._nuova_dal_menu(conf)
		sc.veloce = true
	elif cosa == "tutorial":
		sc._avvia_tutorial()
		var n := int(a[5]) if a.size() > 5 else 0
		for i in n:
			await create_timer(0.3).timeout
			sc.tutorial.avanti()
	elif cosa == "nuova":
		sc.menu._schermata_nuova()
	var t := 0.0
	while t < sec:
		await create_timer(0.5).timeout
		t += 0.5
	if a.size() > 6 and a[6] == "zoom":
		var v = sc.m.s.veicoli[0]
		for x in sc.m.s.veicoli:
			if int(x.pos) >= 0:
				v = x
				break
		sc.mondo.segue = false
		sc.mondo.bersaglio = sc.mondo.posizione(v)
		sc.mondo.distanza = 7.0
		sc.mondo.beccheggio = deg_to_rad(35)
		sc.mondo.imbardata = deg_to_rad(30)
		await create_timer(0.5).timeout
	var img := root.get_texture().get_image()
	img.save_png("/tmp/%s.png" % nome)
	print("salvata /tmp/%s.png" % nome)
	quit()
