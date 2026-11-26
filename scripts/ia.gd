class_name IA
extends RefCounted
## Giocatori guidati dal computer. Per ogni decisione in sospeso (m.s.attesa) sceglie un'opzione.
## Il movimento si pianifica con una ricerca su tutti i percorsi possibili (con memoria), valutando
## avanzamento, rischi (pericoli coperti, scontri, fango, fuoco, coda del tabellone) e bersagli a tiro.
## livello: 1 facile (sbaglia apposta ogni tanto), 2 normale, 3 esperto (guarda anche i colpi nemici).

const TAGLIA_N := {"S": 0, "M": 1, "L": 2}

static func decidi(m: Motore, livello := 2) -> Dictionary:
	var a: Dictionary = m.s.attesa
	var op: Array = a.opzioni
	if op.size() == 1:
		return {"i": 0}
	var g := int(a.g)
	if livello <= 1 and m.rng.randf() < 0.15 and a.tipo in ["assegna", "comando", "spara"]:
		return {"i": m.rng.randi_range(0, op.size() - 1)}
	var punti := []
	for o in op:
		punti.append(_valuta(m, a, o, g, livello))
	var best := 0
	for i in punti.size():
		if punti[i] > punti[best]:
			best = i
	return {"i": best}

# ------------------------------------------------------------------ valutazione delle opzioni

static func _valuta(m: Motore, a: Dictionary, o: Dictionary, g: int, liv: int) -> float:
	match a.tipo:
		"capo":
			var ord := ["wong", "joe", "asha", "abigail", "boudreaux", "cris", "vamp", "betty", "emberco", "bumpo", "cruft"]
			return 20.0 - ord.find(o.id)
		"draft":
			var ord := ["mitragliatrice", "computer", "telaio", "spingarda", "booster", "corazza", "deformabile", "cannone", "posteriori",
				"pomello", "battistrada", "radar", "rollbar", "stealth", "fumogeno", "stabilita", "sacchi", "paraurti", "fantasma", "spoiler",
				"sospensioni", "rampino", "mine", "olio", "spazzaneve", "cingoli", "bottone"]
			return 40.0 - ord.find(o.id)
		"monta":
			var v: Dictionary = m.s.veicoli[int(o.v)]
			var difesa := ["telaio", "corazza", "computer", "deformabile", "stealth", "fumogeno", "rollbar", "sacchi"]
			var base: float = TAGLIA_N[v.taglia]
			if o.id in difesa:
				return base
			return 2.0 - base
		"assegna":
			if int(o.v) < 0:
				return 0.0
			return _valuta_assegna(m, g, o, liv)
		"comando":
			return _valuta_comando(m, g, o, liv)
		"gettone":
			var sc := _valuta_comando(m, g, o, liv)
			if o.c == "":
				return 2.0
			return sc - 4.0
		"passo":
			return _valuta_passo(m, a, o, liv)
		"bonus":
			return _valuta_bonus(m, a, o, liv)
		"spara":
			if int(o.w) < 0:
				return 0.1
			var w: Dictionary = m.s.veicoli[int(o.w)]
			var p := m.probabilita_colpo(g, w)
			if int(w.g) == g:
				return -5.0
			if int(w.g) < 0:
				return 0.2
			if w.stato == "ko":
				return 0.3 * p
			return p * (2.0 + 0.5 * w.danni.size() + _avanti(m, w) * 0.05)
		"elicottero":
			return _valuta_elicottero(m, g, int(o.k))
		"ripara":
			if int(o.v) < 0:
				return 0.0
			var v: Dictionary = m.s.veicoli[int(o.v)]
			var d: Dictionary = v.danni[int(o.j)]
			var sc := 5.0
			if v.stato == "ko":
				sc += 20.0
			if str(d.get("carta", "")) != "":
				sc += 6.0
			sc += TAGLIA_N[v.taglia]
			return sc
		"ritira":
			return _valuta_ritira(m, a, o, g)
		"danno":
			var ord := ["ammaccatura", "lieve", "sbandata0", "fiamme", "sbandata1", "sbandata2", "stordito", "schegge", "decollo", "sbandata3", "sbandata4", "sbandata5", "duraturo"]
			return 20.0 - max(0, ord.find(o.id))
		"spazio", "spargi":
			var k := int(o.get("k", -1))
			if k < 0:
				return 0.5
			if a.tipo == "spargi":
				# meglio dietro di sé, dove passeranno gli inseguitori
				var v = m.s.veicoli[m.s.veicolo_turno] if int(m.s.veicolo_turno) >= 0 else null
				if v == null:
					return 1.0
				return 2.0 if Motore.colonna(k) < Motore.colonna(int(v.pos)) else 1.0
			return 1.0 + Motore.colonna(k) * 0.01
		"si_no":
			if a.has("v"):
				# grosso bottone rosso: sì se fa saltare qualche nemico
				var v: Dictionary = m.s.veicoli[int(a.v)]
				var nemici := 0
				for n in m.adiacenti(int(v.pos)):
					for w in m.veicoli_in(n):
						if int(w.g) != g and int(w.g) >= 0:
							nemici += 1
						elif int(w.g) == g:
							nemici -= 2
				return 1.0 if bool(o.si) == (nemici > 0) else 0.0
			# rampino: scambia se così si va avanti
			return 1.0 if bool(o.si) else 0.5
		"sbircia":
			if int(o.k) < 0:
				return 0.0
			return 1.0 - abs(Motore.colonna(int(o.k)) - _colonna_media(m, g)) * 0.05
		"spettacolo", "dolore", "rattoppa":
			if int(o.get("v", -1)) < 0:
				return 1.0 if a.tipo == "spettacolo" else 0.0
			if a.tipo == "dolore":
				var da: Dictionary = m.s.veicoli[int(o.v)]
				var to: Dictionary = m.s.veicoli[int(o.w)]
				return (10.0 if da.stato == "ko" else 1.0) - to.danni.size() * 3.0
			return 0.5
	return 0.0

static func _colonna_media(m: Motore, g: int) -> float:
	var tot := 0.0
	var n := 0
	for v in m.s.veicoli:
		if int(v.g) == g and v.stato == "ok" and m.sul_tabellone(int(v.pos)):
			tot += Motore.colonna(int(v.pos))
			n += 1
	return tot / max(1, n)

static func _avanti(m: Motore, v: Dictionary) -> float:
	if not m.sul_tabellone(int(v.pos)):
		return 0.0
	return Motore.colonna(int(v.pos)) - int(m.s.base) * 8

# ------------------------------------------------------------------ valore di una posizione

## valore di un'auto ferma in k a fine movimento
static func valore_pos(m: Motore, v: Dictionary, k: int, liv: int) -> float:
	if k == Motore.FUORI_LATO or k == Motore.FUORI_DIETRO:
		return -1000.0
	var base := int(m.s.base)
	var col := Motore.colonna(k)
	var sc := (col - base * 8) * 6.0
	if Motore.ct(k) > m.testa():
		return sc + 6.0
	# sulla tessera di coda si rischia di restare indietro
	var testa_col := 0
	for w in m.s.veicoli:
		if w.stato == "ok" and m.sul_tabellone(int(w.pos)) and int(w.id) != int(v.id):
			testa_col = max(testa_col, Motore.colonna(int(w.pos)))
	if Motore.ct(k) == base:
		sc -= 14.0
		if testa_col >= (base + 2) * 8 + 4:
			sc -= 30.0
	if m.elicottero_in(k) >= 0:
		sc -= 1000.0
	var tr := m.terreno(k)
	if tr == "M":
		sc -= 2.0
	if tr == "R":
		sc += 1.0
	# a fine turno si spara: bersagli nell'arco frontale
	if int(m.s.round) >= 1:
		var migliore := 0.0
		for n in m.spazi_tiro(int(v.g), int(v.id), k):
			for w in m.veicoli_in(int(n), int(v.id)):
				if int(w.g) >= 0 and int(w.g) != int(v.g) and w.stato == "ok":
					migliore = max(migliore, m.probabilita_colpo(int(v.g), w) * 6.0)
		sc += migliore
	# esposizione ai colpi nemici (chi ha l'auto dietro di noi ci può sparare)
	if liv >= 2:
		var rischio := 0.0
		for w in m.veicoli_in_gara():
			if int(w.g) == int(v.g) or int(w.g) < 0 or w.stato != "ok" or w.mosso:
				continue
			if k in [m.vicino(int(w.pos), 0), m.vicino(int(w.pos), 1), m.vicino(int(w.pos), 2)]:
				rischio += m.probabilita_colpo(int(w.g), v) * 4.0
		sc -= rischio
	return sc

## chi resta sulla tessera di coda quando si esce davanti viene eliminato
static func _cambio_tessera(m: Motore, g: int) -> float:
	var sc := 0.0
	for w in m.s.veicoli:
		if w.stato == "elim":
			continue
		var dietro: bool = int(w.pos) == Motore.PARTENZA or (int(w.pos) >= 0 and Motore.ct(int(w.pos)) == int(m.s.base))
		if not dietro:
			continue
		if int(w.g) == g:
			sc -= 45.0 if w.stato == "ok" else 10.0
		elif int(w.g) >= 0 and w.stato == "ok":
			sc += 25.0
	return sc

# ------------------------------------------------------------------ ricerca del percorso

## restituisce [punteggio, primo_passo_dir] del miglior movimento
static func miglior_percorso(m: Motore, v: Dictionary, da: int, mosse: int, st: Dictionary, liv: int) -> Array:
	var memo := {}
	return _cerca(m, v, da, mosse, st.get("solo_strada", true), st.get("partenza_strada", false), st.get("bonus", false),
		st.get("deriva", false), st.get("saline", false), st.get("costa", false), memo, liv, 0)

static func _cerca(m: Motore, v: Dictionary, k: int, mosse: int, solo: bool, ps: bool, bonus_usato: bool, deriva: bool, saline: bool,
		costa: bool, memo: Dictionary, liv: int, prof: int) -> Array:
	if mosse <= 0 or prof > 14:
		var fine := valore_pos(m, v, k, liv)
		# bonus strada
		var puo: bool = not costa and not bonus_usato and ((ps and solo) or saline or (ps and m.ha_pot(v, "sospensioni")))
		if puo and prof <= 14:
			var val := 2 if m.ha_pot(v, "spoiler") else int(m.s.strada)
			var r := _cerca(m, v, k, val, solo, ps, true, deriva, saline, costa, memo, liv, prof + 1)
			if r[0] > fine:
				return [r[0], -2]
		return [fine, -1]
	var chiave := "%d|%d|%d|%d|%d|%d" % [k, mosse, int(solo), int(bonus_usato), int(deriva), int(saline)]
	if memo.has(chiave):
		return memo[chiave]
	var best := [-99999.0, -1]
	var dirs := []
	if k == Motore.PARTENZA:
		for r in 6:
			dirs.append([Motore.cella(int(m.s.base), r, 0), 0])
	else:
		for d in [0, 1, 2]:
			dirs.append([m.vicino(k, d), d])
	for dk in dirs:
		var nk: int = dk[0]
		var d: int = dk[1]
		var res := _passo(m, v, k, nk, d, mosse, solo, ps, bonus_usato, deriva, saline, costa, memo, liv, prof)
		var sc: float = res
		if sc > best[0]:
			best = [sc, d if k != Motore.PARTENZA else nk]
	if m.ha_pot(v, "pomello") and k != Motore.PARTENZA:
		var fermo := valore_pos(m, v, k, liv)
		if fermo > best[0]:
			best = [fermo, -3]
	memo[chiave] = best
	return best

static func _passo(m: Motore, v: Dictionary, k: int, nk: int, d: int, mosse: int, solo: bool, ps: bool, bonus_usato: bool,
		deriva: bool, saline: bool, costa: bool, memo: Dictionary, liv: int, prof: int) -> float:
	if nk == Motore.FUORI_LATO or nk == Motore.FUORI_DIETRO:
		return -1000.0
	if Motore.ct(nk) > m.testa():
		if int(m.s.finale) >= 0 and m.testa() == int(m.s.finale):
			return 100000.0
		return valore_pos(m, v, nk, liv) + mosse * 4.0 + _cambio_tessera(m, int(v.g))
	var tr := m.terreno(nk)
	var pen := 0.0
	if tr == "X" or tr == "T":
		return -1000.0
	if tr == "P":
		if d != 0:
			return -1000.0
		var dest := nk
		for i in 2:
			dest = m.vicino(dest, 0)
		if not m.sul_tabellone(dest) and Motore.ct(dest) <= m.testa():
			return -500.0
		var tr2 := m.terreno(dest) if m.sul_tabellone(dest) else "R"
		if tr2 == "X" or tr2 == "T":
			return -200.0
		return valore_pos(m, v, dest, liv) - 4.0
	var p = m.pericolo(nk)
	var fermati := false
	if p != null:
		if p.su:
			if p.t == "mina":
				pen -= 14.0
				fermati = true
			elif p.t == "olio":
				pen -= 4.0
		else:
			var visto = m.s.giocatori[int(v.g)].visti.get(str(nk))
			if visto != null:
				if visto in ["mina", "relitto", "trappola"]:
					pen -= 18.0
					fermati = true
				elif visto in ["terremoto", "verme"]:
					pen -= 4.0
			else:
				if m.ha_duraturo(v, "airbag"):
					return -1000.0
				pen -= 7.0 if liv >= 2 else 3.0
	if tr == "F" and not v.fuoco:
		pen -= 12.0
	if tr == "G":
		fermati = true
		pen -= 3.0
	var altri := m.veicoli_in(nk, int(v.id))
	var deriva2 := deriva
	if not altri.is_empty():
		if deriva and mosse - 1 > 0:
			deriva2 = false
		else:
			var w: Dictionary = altri[0]
			var mia: int = TAGLIA_N[v.taglia]
			var sua: int = TAGLIA_N[w.taglia]
			pen -= 9.0 - (mia - sua) * 2.5
			if int(w.g) == int(v.g):
				pen -= 4.0
			fermati = true
	var c := m.costo(v, nk)
	var resto: int = max(0, mosse - c)
	var solo2 := solo and m.e_strada(v, nk)
	var sal2 := saline or tr == "S"
	if fermati:
		return valore_pos(m, v, nk, liv) + pen
	if tr == "V":
		var nk2 := m.vicino(nk, d)
		if nk2 == Motore.FUORI_LATO or nk2 == Motore.FUORI_DIETRO:
			return -1000.0
		if m.sul_tabellone(nk2):
			var t2 := m.terreno(nk2)
			if t2 == "X" or t2 == "T":
				return -1000.0
			nk = nk2
	if resto <= 0 and m.elicottero_in(nk) >= 0 and bonus_usato:
		return -1000.0
	var r := _cerca(m, v, nk, resto, solo2, ps, bonus_usato, deriva2, sal2, costa, memo, liv, prof + 1)
	return float(r[0]) + pen

# ------------------------------------------------------------------ decisioni del turno

static func _compito_turno(m: Motore) -> Dictionary:
	for i in range(m.s.compiti.size() - 1, -1, -1):
		if m.s.compiti[i].tipo == "turno":
			return m.s.compiti[i]
	return {}

static func _compito_movimento(m: Motore) -> Dictionary:
	for i in range(m.s.compiti.size() - 1, -1, -1):
		if m.s.compiti[i].tipo == "movimento":
			return m.s.compiti[i]
	return {}

static func _valuta_assegna(m: Motore, g: int, o: Dictionary, liv: int) -> float:
	var v: Dictionary = m.s.veicoli[int(o.v)]
	var mosse := int(o.val)
	if o.costa:
		mosse = 1
	elif m.ha_duraturo(v, "perdita_nitro"):
		mosse = 6
	if not o.costa and m.capo(g) == "cris" and mosse == 6:
		mosse = 7
	if not o.costa and m.ha_pot(v, "booster"):
		mosse += 1
	if m.ha_duraturo(v, "cambio"):
		mosse = 3
	var st := {"partenza_strada": int(v.pos) != Motore.PARTENZA and m.e_strada(v, int(v.pos)), "costa": o.costa}
	var r := miglior_percorso(m, v, int(v.pos), mosse, st, liv)
	var adesso := valore_pos(m, v, int(v.pos), liv) if m.sul_tabellone(int(v.pos)) else -20.0
	var guadagno: float = float(r[0]) - adesso
	# conserva i dadi alti per le auto più indietro / per i comandi: piccolo costo per il valore usato
	var costo_dado := int(o.val) * 0.6
	# muovere prima chi è più indietro (rischia la coda)
	var urgenza := 0.0
	if int(v.pos) == Motore.PARTENZA or (m.sul_tabellone(int(v.pos)) and Motore.ct(int(v.pos)) == int(m.s.base)):
		urgenza = 14.0
	return guadagno - costo_dado + urgenza

static func _valuta_comando(m: Motore, g: int, o: Dictionary, liv: int) -> float:
	if o.c == "":
		return 3.0
	var t := _compito_turno(m)
	var v = m.s.veicoli[int(t.v)] if int(t.get("v", -1)) >= 0 else null
	var val := int(o.val)
	match o.c:
		"nitro":
			if v == null or m.ha_duraturo(v, "cambio"):
				return -1.0
			var base := int(t.get("val", 1)) + int(t.get("extra", 0))
			var st := {"partenza_strada": int(v.pos) != Motore.PARTENZA and m.e_strada(v, int(v.pos))}
			var a := miglior_percorso(m, v, int(v.pos), base, st, liv)
			var b := miglior_percorso(m, v, int(v.pos), base + val, st, liv)
			return float(b[0]) - float(a[0]) - 2.0
		"ripara":
			var sc := -1.0
			for w in m.s.veicoli:
				if int(w.g) == g and w.stato != "elim" and not w.danni.is_empty():
					sc = max(sc, 30.0 if w.stato == "ko" else 6.0)
			return sc
		"attacco":
			if int(m.s.round) <= 1:
				return -1.0
			var best := -1.0
			for k in m.celle_visibili():
				if m.vuoto(k):
					best = max(best, _valuta_elicottero(m, g, k))
			return best * 2.0 - 2.0
		"derapata":
			if v == null:
				return -1.0
			var base := int(t.get("val", 1)) + int(t.get("extra", 0))
			var st := {"partenza_strada": int(v.pos) != Motore.PARTENZA and m.e_strada(v, int(v.pos))}
			var a := miglior_percorso(m, v, int(v.pos), base, st, liv)
			st["deriva"] = true
			var b := miglior_percorso(m, v, int(v.pos), base + (2 if m.ha_pot(v, "fantasma") else 0), st, liv)
			return float(b[0]) - float(a[0]) - 1.0
		"mira", "lanciafiamme":
			return 4.0 if int(m.s.round) > 1 else -1.0
		"velocita":
			var gg: Dictionary = m.s.giocatori[g]
			var guad := 0
			for d in gg.dadi:
				if not d.u:
					guad += val - int(d.v)
			return guad * 1.5
		"dolore":
			for w in m.s.veicoli:
				if int(w.g) == g and w.stato == "ko":
					return 20.0
			return -1.0
		"botto":
			return 1.0
		"rattoppa":
			return 0.5
		"spettacolo":
			return -3.0
	return 0.0

static func _valuta_elicottero(m: Motore, g: int, k: int) -> float:
	var sc := 0.0
	for n in m.spazi_tiro(g, -1, k):
		for w in m.veicoli_in(int(n)):
			if int(w.g) >= 0 and int(w.g) != g and w.stato == "ok":
				sc = max(sc, m.probabilita_colpo(g, w) * 5.0)
	# bloccare la strada davanti a un'auto nemica che deve ancora muovere
	for d in [0]:
		for w in m.s.veicoli:
			if int(w.g) >= 0 and int(w.g) != g and w.stato == "ok" and not w.mosso and m.sul_tabellone(int(w.pos)):
				if m.vicino(int(w.pos), 0) == k:
					sc += 0.8
	return sc

static func _valuta_passo(m: Motore, a: Dictionary, o: Dictionary, liv: int) -> float:
	var v: Dictionary = m.s.veicoli[int(a.v)]
	var mt := _compito_movimento(m)
	if bool(o.get("stop", false)):
		return valore_pos(m, v, int(v.pos), liv)
	var mosse := int(a.mosse)
	var st_solo: bool = mt.get("solo_strada", true)
	var ps: bool = mt.get("partenza_strada", false)
	var memo := {}
	return _passo(m, v, int(v.pos), int(o.k), int(o.dir), mosse, st_solo, ps, mt.get("bonus", false),
		mt.get("deriva", false) and not mt.get("deriva_usata", false), mt.get("saline", false), mt.get("costa", false), memo, liv, 0)

static func _valuta_bonus(m: Motore, a: Dictionary, o: Dictionary, liv: int) -> float:
	var v: Dictionary = m.s.veicoli[int(a.v)]
	var qui := valore_pos(m, v, int(v.pos), liv)
	if not bool(o.si):
		return qui
	var val := 2 if m.ha_pot(v, "spoiler") else int(m.s.strada)
	var r := miglior_percorso(m, v, int(v.pos), val, {"bonus": true}, liv)
	return float(r[0])

static func _valuta_ritira(m: Motore, a: Dictionary, o: Dictionary, g: int) -> float:
	if not a.has("mossa"):
		return 1.0 if bool(o.si) else 0.0
	var v: Dictionary = m.s.veicoli[int(a.mossa)]
	var dest := m.vicino(int(v.pos), int(a.dir))
	var cattivo := dest == Motore.FUORI_LATO or dest == Motore.FUORI_DIETRO
	if not cattivo and m.sul_tabellone(dest):
		var tr := m.terreno(dest)
		cattivo = tr == "X" or tr == "T" or (tr == "P" and int(a.dir) != 0)
	var mio := int(v.g) == g
	# buono per me: la mia auto si salva, o quella nemica finisce male
	var buono := (mio and not cattivo) or (not mio and cattivo)
	if mio and not cattivo and int(a.dir) >= 3:
		buono = false
	if not mio and not cattivo and int(a.dir) <= 2:
		buono = false
	if bool(o.si):
		return 0.0 if buono else 1.0
	return 1.0 if buono else 0.0
