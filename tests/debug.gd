extends SceneTree
func _init() -> void:
	var m := Motore.nuova({"giocatori": [{"nome": "A"}, {"nome": "B"}], "seme": 5})
	print("creato")
	m.avanza()
	print("attesa ", m.s.attesa)
	for i in 30:
		if m.s.attesa == null: break
		var az := {"i": m.rng.randi_range(0, m.s.attesa.opzioni.size() - 1)}
		print(i, " ", m.s.attesa.tipo, " -> ", m.s.attesa.opzioni[az.i].testo)
		m.applica(az)
		for e in m.preleva_eventi():
			if e.t == "msg": print("   ", e.testo)
			elif e.t in ["muovi","pericolo"]: print("      ev ", e)
	quit()
