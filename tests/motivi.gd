extends SceneTree
func _init() -> void:
	var motivi := {}
	var fine := {}
	for p in 12:
		var ng := 2 + p % 3
		var gg := []
		for i in ng:
			gg.append({"nome": "IA%d" % i, "tipo": "ia"})
		var m := Motore.nuova({"giocatori": gg, "carneficina": p % 2 == 1, "officina": (p / 2) % 2 == 1, "seme": 77 + p})
		m.avanza()
		var passi := 0
		while m.s.fase != "fine" and passi < 20000:
			passi += 1
			var az := IA.decidi(m, 2)
			var tx: String = m.s.attesa.opzioni[az.i].testo
			if "eliminata" in tx:
				var alt: Array = m.s.attesa.opzioni.filter(func(o): return not ("eliminata" in o.testo))
				print("SCELTA SUICIDA: ", tx, " alternative ", alt.map(func(o): return o.testo), " mosse ", m.s.attesa.get("mosse"))
			m.applica(az)
			for e in m.preleva_eventi():
				if e.t == "eliminato":
					motivi[e.perche] = int(motivi.get(e.perche, 0)) + 1
				if e.t == "msg" and false:
					print(e.testo)
		fine["traguardo" if "traguardo" in m.s.fine_testo else "ultima"] = int(fine.get("traguardo" if "traguardo" in m.s.fine_testo else "ultima", 0)) + 1
	print(motivi)
	print(fine)
	quit()
