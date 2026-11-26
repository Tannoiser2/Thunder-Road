extends SceneTree
## German Engineering: ogni squadra ha sempre 18 carte (mazzo + scarti + mano), mai piu di 5 in mano
func _init():
	var err := 0
	for p in 15:
		var gg := []
		for i in 2 + p % 3:
			gg.append({"nome": "IA%d" % i, "tipo": "ia", "livello": 2})
		var m := Motore.nuova({"giocatori": gg, "tedesca": true, "carneficina": p % 2 == 1, "seme": 50 + p})
		m.avanza()
		var passi := 0
		while m.s.fase != "fine" and m.s.attesa != null and passi < 5000:
			passi += 1
			m.applica(IA.decidi(m, 2))
			m.preleva_eventi()
			for g in m.s.giocatori:
				var tot: int = g.ge_mazzo.size() + g.ge_scarti.size() + g.dadi.size()
				var tutte := {}
				for c in g.ge_mazzo + g.ge_scarti: tutte[c] = true
				for d in g.dadi: tutte[d.c] = true
				if tot != 18 or tutte.size() != 18 or (not g.fuori and g.dadi.size() > 5):
					err += 1
					if err < 5: print("ERR ", p, " ", g.nome, " tot ", tot, " uniche ", tutte.size(), " mano ", g.dadi.size())
		print("partita ", p, " round ", m.s.round, " ", m.s.fine_testo)
	print("ERRORI ", err)
	quit()
