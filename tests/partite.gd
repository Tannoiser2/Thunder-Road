extends SceneTree
## Partite automatiche fra IA (o a caso con "caso"): controlla che finiscano sempre e senza errori.
## Uso: godot --headless --path . -s tests/partite.gd -- [n] [caso]
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 20
	var caso := args.size() > 1 and args[1] == "caso"
	var vinte := {}
	var round_tot := 0
	var errori := 0
	var t0 := Time.get_ticks_msec()
	for p in n:
		var ng := 2 + p % 3
		var gg := []
		for i in ng:
			gg.append({"nome": "IA%d" % i, "tipo": "ia"})
		var conf := {"giocatori": gg, "carneficina": p % 2 == 1, "officina": (p / 2) % 2 == 1, "tedesca": (p / 4) % 2 == 1, "seme": 1000 + p}
		var m := Motore.nuova(conf)
		m.avanza()
		var passi := 0
		while m.s.fase != "fine" and passi < 20000:
			passi += 1
			if m.s.attesa == null:
				print("ERRORE: partita ferma senza attesa ", p, " compiti ", m.s.compiti.size())
				errori += 1
				break
			var az: Dictionary
			if caso:
				az = {"i": m.rng.randi_range(0, m.s.attesa.opzioni.size() - 1)}
			else:
				az = IA.decidi(m, 2)
			if not m.applica(az):
				print("ERRORE: azione rifiutata ", m.s.attesa)
				errori += 1
				break
			m.preleva_eventi()
			# prova salva/carica ogni tanto
			if passi % 97 == 0:
				var m2 := Motore.da_salvataggio(m.salva())
				if m2 == null:
					print("ERRORE salvataggio")
					errori += 1
				else:
					m2.rng = m.rng
					m = m2
		if m.s.fase != "fine":
			print("ERRORE: partita %d non finita dopo %d passi (round %d)" % [p, passi, m.s.round])
			errori += 1
		var w := int(m.s.vincitore)
		vinte[w] = int(vinte.get(w, 0)) + 1
		round_tot += int(m.s.round)
		print("partita %d: %d giocatori, carn %s, off %s, ted %s -> round %d, tessere %d, vince %d (%s) passi %d" % [p, ng, conf.carneficina, conf.officina, conf.tedesca, m.s.round, m.s.tessere.size(), w, m.s.fine_testo, passi])
	print("FATTO: %d partite, errori %d, round medi %.1f, vittorie %s, %d ms" % [n, errori, float(round_tot) / n, vinte, Time.get_ticks_msec() - t0])
	quit(1 if errori else 0)
