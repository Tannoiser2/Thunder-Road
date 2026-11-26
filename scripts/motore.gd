class_name Motore
extends RefCounted
## Le regole di Thunder Road: Vendetta (base, Carneficina a Devil's Run, Officina del Chopper), senza grafica.
## Lo stato `s` è fatto di soli dati: si salva e si ricarica così com'è (var_to_str).
## Il gioco è una pila di compiti (s.compiti): turni, movimenti, scontri, danni, spari...
## Quando serve una decisione il compito in cima scrive `s.attesa` = {tipo, g, testo, opzioni:[...]} e si ferma;
## `applica({"i": indice})` la riceve e il gioco riparte. Quello che succede finisce in `eventi` per la grafica.

const PARTENZA := -1
const FUORI := -2
const FUORI_LATO := -10
const FUORI_DIETRO := -11

var s: Dictionary = {}
var eventi: Array = []
var rng := RandomNumberGenerator.new()
## dadi truccati (tutorial): {"tipo": [facce...]} usati in ordine prima di tirare davvero
var truccati: Dictionary = {}

# ================================================================== creazione

## conf: {giocatori: [{nome, colore, tipo, uid}], carneficina: bool, officina: bool, partenza: "1a"|"1b"|"", seme}
static func nuova(conf: Dictionary) -> Motore:
	var m := Motore.new()
	if conf.has("seme"):
		m.rng.seed = int(conf.seme)
	else:
		m.rng.randomize()
	var esp := {"carneficina": bool(conf.get("carneficina", false)), "officina": bool(conf.get("officina", false)),
		"tedesca": bool(conf.get("tedesca", false))}
	m.s = {"versione": 1, "esp": esp, "fase": "preparazione", "round": 1, "primo": 0, "strada": 1, "prossimo": 0,
		"giocatori": [], "veicoli": [], "tessere": [], "base": 0, "finale": -1, "pila_tessere": [],
		"pericoli": {}, "terreno": {}, "fissi": {}, "sacco_pericoli": [], "scarti_pericoli": [], "sacco_danni": [],
		"mazzo_duraturi": [], "scarti_duraturi": [], "mazzo_pot": [], "compiti": [], "attesa": null, "n": 0,
		"vincitore": -1, "fine_testo": "", "alto": 0, "di_turno": -1, "veicolo_turno": -1, "storia": []}
	var giocatori: Array = conf.giocatori
	for i in giocatori.size():
		var c: Dictionary = giocatori[i]
		var col: String = c.get("colore", Dati.COLORI[i])
		var g := {"i": i, "nome": c.get("nome", "Squadra %d" % (i + 1)), "colore": col, "tipo": c.get("tipo", "ia"),
			"uid": c.get("uid", ""), "fuori": false, "capo": "", "gettoni": 0, "elicottero": FUORI, "dadi": [],
			"comando_usato": false, "turni": 0, "mano": [], "presi": [], "visti": {}, "livello": int(c.get("livello", 2))}
		if esp.tedesca:
			g.ge_mazzo = range(18)
			g.ge_scarti = []
			m._mescola(g.ge_mazzo)
		m.s.giocatori.append(g)
		for t in Dati.TAGLIE:
			m.s.veicoli.append({"id": m.s.veicoli.size(), "g": i, "taglia": t, "pos": PARTENZA, "stato": "ok", "danni": [],
				"fuoco": false, "mosso": false, "coste": 0, "pot": [], "spargi": 3, "alto": 0, "perdi": false})
	# sacchetti
	for k in Dati.PERICOLI:
		var p: Dictionary = Dati.PERICOLI[k]
		if p.esp == "" or esp.carneficina:
			for n in int(p.n):
				m.s.sacco_pericoli.append(k)
	for k in Dati.DANNI:
		var d: Dictionary = Dati.DANNI[k]
		if d.esp == "" or esp.carneficina:
			for n in int(d.n):
				m.s.sacco_danni.append(k)
	m._mescola(m.s.sacco_pericoli)
	m._mescola(m.s.sacco_danni)
	if esp.carneficina:
		for k in Dati.DURATURI:
			for n in int(Dati.DURATURI[k].n):
				m.s.mazzo_duraturi.append(k)
		m._mescola(m.s.mazzo_duraturi)
	# tessere: la partenza, poi le altre mescolate, ognuna su un lato a caso
	var partenza: String = conf.get("partenza", "")
	if partenza == "":
		partenza = ["1a", "1b"][m.rng.randi_range(0, 1)]
	var fisiche := ["2", "3", "4", "5"]
	if esp.carneficina:
		fisiche += ["6", "7", "8", "9", "10"]
	m._mescola(fisiche)
	for f in fisiche:
		m.s.pila_tessere.append(Dati.tessere().tessere[f][m.rng.randi_range(0, 1)])
	m.s.tessere.append(partenza)
	m._metti_pericoli(0)
	for n in 2:
		m.s.tessere.append(m.s.pila_tessere.pop_front())
		m._metti_pericoli(m.s.tessere.size() - 1)
	if esp.officina:
		for k in Dati.POTENZIAMENTI_ORDINE:
			m.s.mazzo_pot.append(k)
		m._mescola(m.s.mazzo_pot)
	m._spingi({"tipo": "inizio"})
	return m

static func da_salvataggio(testo: String) -> Motore:
	var d = str_to_var(testo)
	if not (d is Dictionary) or not d.has("veicoli"):
		return null
	var m := Motore.new()
	m.s = d
	m.rng.randomize()
	if d.has("rng"):
		m.rng.seed = int(d.rng[0])
		m.rng.state = int(d.rng[1])
	return m

func salva() -> String:
	s["rng"] = [rng.seed, rng.state]
	return var_to_str(s)

# ================================================================== utilità

func _mescola(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

func _msg(testo: String, tipo := "info", g := -1) -> void:
	eventi.append({"t": "msg", "testo": testo, "tipo": tipo, "g": g})
	s.storia.append(testo)
	if s.storia.size() > 400:
		s.storia = s.storia.slice(s.storia.size() - 300)

func preleva_eventi() -> Array:
	var e := eventi
	eventi = []
	return e

func _tira(tipo: String) -> int:
	var i := rng.randi_range(0, 5)
	if truccati.has(tipo) and truccati[tipo].size() > 0:
		i = int(truccati[tipo].pop_front())
	eventi.append({"t": "dado", "tipo": tipo, "faccia": i})
	return i

func _dado_dir(motivo: String) -> int:
	var d := _tira("direzione")
	_msg("Dado direzione (%s): %s." % [motivo, Dati.NOMI_DIR[d]], "dado")
	return d

func nome_v(v: Dictionary) -> String:
	if int(v.g) < 0:
		return "il relitto"
	return "la %s di %s" % [Dati.NOMI_TAGLIE[v.taglia].to_lower(), s.giocatori[int(v.g)].nome]

func Nome_v(v: Dictionary) -> String:
	var n := nome_v(v)
	return n.substr(0, 1).to_upper() + n.substr(1)

## preposizione articolata: a, su, di, da, con + veicolo
func prep(p: String, v: Dictionary) -> String:
	var n := nome_v(v)
	var tab := {"a": ["alla ", "al "], "su": ["sulla ", "sul "], "di": ["della ", "del "], "da": ["dalla ", "dal "], "con": ["con la ", "con il "]}
	if n.begins_with("la "):
		return tab[p][0] + n.substr(3)
	return tab[p][1] + n.substr(3)

func nome_v_breve(v: Dictionary) -> String:
	if int(v.g) < 0:
		return "Relitto"
	return "%s %s" % [Dati.NOMI_TAGLIE[v.taglia], s.giocatori[int(v.g)].nome]

func giocatore(i: int) -> Dictionary:
	return s.giocatori[i]

func veicolo(id: int) -> Dictionary:
	return s.veicoli[id]

func ha_pot(v: Dictionary, k: String) -> bool:
	return v.stato == "ok" and k in v.pot

func ha_duraturo(v: Dictionary, k: String) -> bool:
	for d in v.danni:
		if str(d.get("carta", "")) == k:
			return true
	return false

func capo(g: int) -> String:
	if g < 0:
		return ""
	return s.giocatori[g].capo

func comandi_di(g: int) -> Array:
	var c := capo(g)
	if c != "":
		return Dati.CAPI[c].comandi
	return Dati.PLANCIA_BASE

func n_giocatori() -> int:
	return s.giocatori.size()

# ================================================================== tabellone

static func cella(t: int, r: int, c: int) -> int:
	return t * 100 + r * 10 + c

static func ct(k: int) -> int:
	return k / 100

static func cr(k: int) -> int:
	return (k % 100) / 10

static func cc(k: int) -> int:
	return k % 10

static func colonna(k: int) -> int:
	return ct(k) * 8 + cc(k)

func testa() -> int:
	return s.tessere.size() - 1

func sul_tabellone(k: int) -> bool:
	return k >= 0 and ct(k) >= int(s.base) and ct(k) <= testa()

## spazio vicino in una direzione (0 A, 1 AS, 2 AD, 3 I, 4 IS, 5 ID). Può stare oltre la testa (uscita davanti).
func vicino(k: int, d: int) -> int:
	if k == PARTENZA:
		return FUORI_DIETRO
	var r := cr(k)
	var g := colonna(k)
	var dispari := r % 2 == 1
	match d:
		0: g += 1
		3: g -= 1
		1:
			r -= 1
			g += 1 if dispari else 0
		2:
			r += 1
			g += 1 if dispari else 0
		4:
			r -= 1
			g -= 0 if dispari else 1
		5:
			r += 1
			g -= 0 if dispari else 1
	if r < 0 or r > 5:
		return FUORI_LATO
	if g < int(s.base) * 8:
		return FUORI_DIETRO
	return cella(g / 8, r, g % 8)

func adiacenti(k: int) -> Array:
	var l := []
	for d in 6:
		var n := vicino(k, d)
		if sul_tabellone(n):
			l.append(n)
	return l

func lato_di(t: int) -> String:
	return s.tessere[t]

func terreno(k: int) -> String:
	var o = s.terreno.get(str(k))
	if o != null:
		return o
	var l: Dictionary = Dati.lato(lato_di(ct(k)))
	return l.righe[cr(k)][cc(k)]

func pericolo(k: int):
	return s.pericoli.get(str(k))

func veicoli_in(k: int, escludi := -1) -> Array:
	var l := []
	for v in s.veicoli:
		if int(v.pos) == k and v.stato != "elim" and int(v.id) != escludi:
			l.append(v)
	l.sort_custom(func(a, b): return int(a.alto) > int(b.alto))
	return l

func veicoli_in_gara() -> Array:
	return s.veicoli.filter(func(v): return v.stato != "elim" and int(v.pos) >= 0)

func elicottero_in(k: int) -> int:
	for g in s.giocatori:
		if int(g.elicottero) == k:
			return int(g.i)
	return -1

func vuoto(k: int) -> bool:
	if not sul_tabellone(k):
		return false
	if veicoli_in(k).size() > 0 or elicottero_in(k) >= 0 or pericolo(k) != null:
		return false
	var t := terreno(k)
	return t != "X" and t != "T"

func celle_visibili() -> Array:
	var l := []
	for t in range(int(s.base), testa() + 1):
		for r in 6:
			for c in 8:
				l.append(cella(t, r, c))
	return l

func _metti_pericoli(t: int) -> void:
	var l: Dictionary = Dati.lato(lato_di(t))
	var hz = l.pericoli
	var chiavi := []
	if hz is Dictionary:
		for k in hz:
			if int(hz[k]) >= n_giocatori() or n_giocatori() <= 1:
				chiavi.append(k)
	else:
		chiavi = hz
	for k in chiavi:
		var c := cella(t, int(str(k)[0]), int(str(k)[1]))
		if s.terreno.has(str(c)):
			continue
		var p := _pesca_pericolo()
		if p != "":
			s.pericoli[str(c)] = {"t": p, "su": false}

func _pesca_pericolo() -> String:
	if s.sacco_pericoli.is_empty():
		s.sacco_pericoli = s.scarti_pericoli
		s.scarti_pericoli = []
		_mescola(s.sacco_pericoli)
	if s.sacco_pericoli.is_empty():
		return ""
	return s.sacco_pericoli.pop_back()

func _scarta_pericolo(k: int) -> void:
	var p = pericolo(k)
	if p != null:
		s.scarti_pericoli.append(p.t)
		s.pericoli.erase(str(k))
		eventi.append({"t": "pericolo", "k": k})

# ================================================================== pila dei compiti

func _spingi(t: Dictionary) -> Dictionary:
	s.n = int(s.n) + 1
	t["n"] = s.n
	if not t.has("fase"):
		t["fase"] = ""
	s.compiti.append(t)
	return t

func _chiedi(t: Dictionary, tipo: String, g: int, testo: String, opzioni: Array, extra := {}) -> void:
	var a := {"tipo": tipo, "g": g, "testo": testo, "opzioni": opzioni, "compito": int(t.n)}
	for k in extra:
		a[k] = extra[k]
	s.attesa = a
	eventi.append({"t": "attesa"})

## fa andare avanti il gioco finché non serve una decisione o la partita finisce
func avanza() -> void:
	var guardia := 0
	while s.attesa == null and s.fase != "fine" and not s.compiti.is_empty():
		guardia += 1
		if guardia > 20000:
			push_error("Thunder Road: pila dei compiti in loop")
			_msg("Errore interno: partita ferma.", "errore")
			s.fase = "fine"
			return
		var t: Dictionary = s.compiti.back()
		if t.has("risposta") and t.risposta == null:
			t.erase("risposta")
		_esegui(t)
		if t.get("fatto", false):
			var idx := -1
			for i in range(s.compiti.size() - 1, -1, -1):
				if int(s.compiti[i].n) == int(t.n):
					idx = i
					break
			if idx >= 0:
				s.compiti.remove_at(idx)

func applica(az: Dictionary) -> bool:
	if s.attesa == null:
		return false
	var i := int(az.get("i", -1))
	if i < 0 or i >= s.attesa.opzioni.size():
		return false
	var cn := int(s.attesa.compito)
	var t = null
	for c in s.compiti:
		if int(c.n) == cn:
			t = c
	if t == null:
		s.attesa = null
		avanza()
		return true
	t["risposta"] = s.attesa.opzioni[i]
	s.attesa = null
	avanza()
	return true

func _esegui(t: Dictionary) -> void:
	match t.tipo:
		"inizio": _c_inizio(t)
		"capo": _c_capo(t)
		"draft": _c_draft(t)
		"monta": _c_monta(t)
		"round": _c_round(t)
		"turni": _c_turni(t)
		"turno": _c_turno(t)
		"movimento": _c_movimento(t)
		"scontro": _c_scontro(t)
		"danno": _c_danno(t)
		"sparo": _c_sparo(t)
		"elicottero": _c_elicottero(t)
		"ripara": _c_ripara(t)
		"dolore": _c_dolore(t)
		"rattoppa": _c_rattoppa(t)
		"spettacolo": _c_spettacolo(t)
		"spinta": _c_spinta(t)
		"bottone": _c_bottone(t)
		"rampino": _c_rampino(t)
		"spazzaneve": _c_spazzaneve(t)
		"terzo_occhio": _c_terzo_occhio(t)
		"radar": _c_radar(t)
		_:
			push_error("compito sconosciuto " + str(t.tipo))
			t.fatto = true

# ================================================================== preparazione

func _c_inizio(t: Dictionary) -> void:
	match t.fase:
		"":
			t.fatto = true
			# ordine inverso: in cima alla pila va quello che succede prima
			_spingi({"tipo": "round", "primo_round": true})
			if s.esp.officina:
				_spingi({"tipo": "monta"})
				_spingi({"tipo": "draft", "giro": 0})
				_spingi({"tipo": "capo", "g": 0})
				# due capisquadra a testa
				var capi: Array = Dati.CAPI_ORDINE.duplicate()
				_mescola(capi)
				for g in s.giocatori:
					g["offerta"] = [capi.pop_back(), capi.pop_back()]
			_msg("Si parte da «%s». Le tessere in gioco: %s." % [Dati.lato(lato_di(0)).it, ", ".join(s.tessere.map(func(x): return Dati.lato(x).it))], "titolo")

func _c_capo(t: Dictionary) -> void:
	var g: Dictionary = s.giocatori[int(t.g)]
	if t.has("risposta"):
		g.capo = t.risposta.id
		g.gettoni = int(Dati.CAPI[g.capo].stelle)
		_msg("%s sceglie come caposquadra %s, %s." % [g.nome, Dati.CAPI[g.capo].nome, Dati.CAPI[g.capo].titolo.to_lower()], "info", int(g.i))
		t.erase("risposta")
		t.g = int(t.g) + 1
		if int(t.g) >= n_giocatori():
			t.fatto = true
		return
	var op := []
	for c in g.offerta:
		var d: Dictionary = Dati.CAPI[c]
		op.append({"id": c, "testo": "%s - %s: %s" % [d.nome, d.potere, d.testo], "img": d.img})
	_chiedi(t, "capo", int(g.i), "Scegli il tuo caposquadra", op)

func _c_draft(t: Dictionary) -> void:
	# 4 carte a testa; si sceglie a turno, poi si passa la mano a sinistra, fino a 3 (4 per Ms. Betty)
	if int(t.giro) == 0 and not t.has("dato"):
		t.dato = true
		for g in s.giocatori:
			g.mano = []
			for n in 4:
				if not s.mazzo_pot.is_empty():
					g.mano.append(s.mazzo_pot.pop_back())
		t.chi = 0
	if t.has("risposta"):
		var g: Dictionary = s.giocatori[int(t.chi)]
		g.presi.append(t.risposta.id)
		g.mano.erase(t.risposta.id)
		t.erase("risposta")
		t.chi = int(t.chi) + 1
		if int(t.chi) >= n_giocatori():
			t.chi = 0
			t.giro = int(t.giro) + 1
			# passa a sinistra
			var mani := []
			for g2 in s.giocatori:
				mani.append(g2.mano)
			for i in n_giocatori():
				s.giocatori[(i + 1) % n_giocatori()].mano = mani[i]
			if int(t.giro) >= 3:
				for g2 in s.giocatori:
					for c in g2.mano:
						s.mazzo_pot.append(c)
					g2.mano = []
					if g2.capo == "betty" and not s.mazzo_pot.is_empty():
						_mescola(s.mazzo_pot)
						g2.presi.append(s.mazzo_pot.pop_back())
				_mescola(s.mazzo_pot)
				t.fatto = true
				return
	var g: Dictionary = s.giocatori[int(t.chi)]
	var op := []
	for c in g.mano:
		op.append({"id": c, "testo": "%s: %s" % [Dati.POTENZIAMENTI[c].nome, Dati.POTENZIAMENTI[c].testo], "img": "pot_" + c})
	_chiedi(t, "draft", int(g.i), "Scegli un potenziamento (scelta %d di 3)" % (int(t.giro) + 1), op)

func _c_monta(t: Dictionary) -> void:
	# ogni giocatore assegna i potenziamenti alle auto (uno per auto; Betty: due sulla grande)
	if not t.has("g"):
		t.g = 0
	while int(t.g) < n_giocatori() and s.giocatori[int(t.g)].presi.is_empty():
		t.g = int(t.g) + 1
	if int(t.g) >= n_giocatori():
		t.fatto = true
		for g in s.giocatori:
			for v in s.veicoli:
				if int(v.g) == int(g.i) and not v.pot.is_empty():
					_msg("%s monta %s." % [Nome_v(v), ", ".join(v.pot.map(func(x): return Dati.POTENZIAMENTI[x].nome))], "info", int(g.i))
		return
	var g: Dictionary = s.giocatori[int(t.g)]
	if t.has("risposta"):
		var r: Dictionary = t.risposta
		s.veicoli[int(r.v)].pot.append(r.id)
		g.presi.erase(r.id)
		t.erase("risposta")
		return
	var c: String = g.presi[0]
	var op := []
	for v in s.veicoli:
		if int(v.g) != int(g.i):
			continue
		var max_pot := 2 if (g.capo == "betty" and v.taglia == "L") else 1
		if v.pot.size() < max_pot:
			op.append({"id": c, "v": int(v.id), "testo": "Sull'auto %s" % Dati.NOMI_TAGLIE[v.taglia].to_lower()})
	_chiedi(t, "monta", int(g.i), "Su quale auto monti «%s»?" % Dati.POTENZIAMENTI[c].nome, op, {"carta": c})

# ================================================================== round e turni

func _c_round(t: Dictionary) -> void:
	match t.fase:
		"":
			for g in s.giocatori:
				g.comando_usato = false
				g.turni = 0
				if _ted():
					_ge_mano(g)
				else:
					g.dadi = []
					if not g.fuori:
						for n in 4:
							g.dadi.append({"v": _tira("movimento") + 1, "u": false})
			for v in s.veicoli:
				v.mosso = false
				v.coste = 0
			if t.get("primo_round", false):
				# chi ha il totale più basso comincia (si ritira in caso di parità)
				var guardia := 0
				while true:
					guardia += 1
					var tot := []
					for g in s.giocatori:
						var somma := 0
						for d in g.dadi:
							somma += int(d.v)
						tot.append(somma)
					var minimo: int = tot.min()
					if tot.count(minimo) == 1 or guardia > 50:
						s.primo = tot.find(minimo)
						break
					for g in s.giocatori:
						if _ted():
							_ge_rimescola_tutto(g)
							_ge_mano(g)
						else:
							for d in g.dadi:
								d.v = _tira("movimento") + 1
				s.fase = "gara"
				_msg("Comincia %s (totale %s più basso)." % [s.giocatori[int(s.primo)].nome, "delle carte" if _ted() else "dei dadi"], "titolo", int(s.primo))
			s.strada = Dati.DADO_STRADA[_tira("strada")]
			_msg("— Round %d — %s tira il dado strada: %d." % [int(s.round), s.giocatori[int(s.primo)].nome, int(s.strada)], "titolo", int(s.primo))
			eventi.append({"t": "round"})
			s.prossimo = int(s.primo)
			t.fase = "occhio"
		"occhio":
			t.fatto = true
			_spingi({"tipo": "turni"})
			for g in s.giocatori:
				if g.capo == "boudreaux" and not g.fuori:
					_spingi({"tipo": "terzo_occhio", "g": int(g.i)})

func _c_terzo_occhio(t: Dictionary) -> void:
	var g: Dictionary = s.giocatori[int(t.g)]
	if t.has("risposta"):
		var k := int(t.risposta.k)
		if k >= 0 and pericolo(k) != null:
			g.visti[str(k)] = pericolo(k).t
			eventi.append({"t": "sbircia", "g": int(g.i), "k": k, "p": pericolo(k).t})
			_msg("%s sbircia un pericolo coperto." % g.nome, "info", int(g.i))
		t.fatto = true
		return
	var op := []
	for k in s.pericoli:
		if not s.pericoli[k].su and not g.visti.has(k):
			op.append({"k": int(k), "testo": "Spazio %s" % k})
	if op.is_empty():
		t.fatto = true
		return
	op.append({"k": -1, "testo": "Nessuno"})
	_chiedi(t, "sbircia", int(g.i), "Terzo occhio: quale pericolo coperto vuoi sbirciare?", op)

# ------------------------------------------------------------------ German Engineering (carte al posto dei dadi)

func _ted() -> bool:
	return bool(s.esp.get("tedesca", false))

## "dado" o "carta", per i testi
func unita() -> String:
	return "carta" if _ted() else "dado"

func carta_tedesca(g: Dictionary, c: int) -> Array:
	return Dati.CARTE_TEDESCHE[g.colore][c]

func _ge_pesca(g: Dictionary) -> int:
	if g.ge_mazzo.is_empty():
		if g.ge_scarti.is_empty():
			return -1
		g.ge_mazzo = g.ge_scarti
		g.ge_scarti = []
		_mescola(g.ge_mazzo)
		_msg("%s rimescola gli scarti e forma un nuovo mazzo." % g.nome, "info", int(g.i))
	return int(g.ge_mazzo.pop_back())

## fine round: le carte giocate vanno negli scarti, quelle rimaste restano in mano; si pesca fino a 5
func _ge_mano(g: Dictionary) -> void:
	var mano := []
	for d in g.dadi:
		if d.has("c"):
			if d.u:
				g.ge_scarti.append(int(d.c))
			else:
				mano.append(int(d.c))
	if not g.fuori:
		while mano.size() < 5:
			var c := _ge_pesca(g)
			if c < 0:
				break
			mano.append(c)
	else:
		g.ge_scarti.append_array(mano)
		mano = []
	g.dadi = []
	for c in mano:
		g.dadi.append({"v": int(carta_tedesca(g, c)[0]), "u": false, "c": c})

func _ge_rimescola_tutto(g: Dictionary) -> void:
	for d in g.dadi:
		g.ge_mazzo.append(int(d.c))
	g.ge_mazzo.append_array(g.ge_scarti)
	g.ge_scarti = []
	g.dadi = []
	_mescola(g.ge_mazzo)

## il tiro di un attacco della squadra gi: dado di tiro, oppure la prima carta del mazzo
func _tiro_squadra(gi: int) -> int:
	if not _ted():
		return _tira("tiro")
	var g: Dictionary = s.giocatori[gi]
	var c := _ge_pesca(g)
	if c < 0:
		return _tira("tiro")
	g.ge_scarti.append(c)
	var f: int = Dati.FACCIA_TIRO[carta_tedesca(g, c)[1]]
	eventi.append({"t": "dado", "tipo": "carta", "faccia": f, "c": c, "colore": g.colore})
	return f

func _in_gara(g: Dictionary) -> bool:
	return not g.fuori

func _c_turni(t: Dictionary) -> void:
	if s.fase == "fine":
		t.fatto = true
		return
	var n := n_giocatori()
	for k in n:
		var p: int = (int(s.prossimo) + k) % n
		var g: Dictionary = s.giocatori[p]
		if _in_gara(g) and int(g.turni) < 3:
			g.turni = int(g.turni) + 1
			s.prossimo = (p + 1) % n
			_spingi({"tipo": "turno", "g": p})
			return
	# fine del round: il dado strada passa a sinistra
	t.fatto = true
	var nuovo: int = int(s.primo)
	for k in range(1, n + 1):
		var p: int = (int(s.primo) + k) % n
		if _in_gara(s.giocatori[p]):
			nuovo = p
			break
	s.primo = nuovo
	s.round = int(s.round) + 1
	_spingi({"tipo": "round"})

func _dadi_liberi(g: Dictionary) -> Array:
	var l := []
	for i in g.dadi.size():
		if not g.dadi[i].u:
			l.append(i)
	return l

func _opzioni_assegna(g: Dictionary) -> Array:
	var op := []
	var liberi := _dadi_liberi(g)
	var valori_visti := {}
	var nessuno_mosso := true
	for v in s.veicoli:
		if int(v.g) == int(g.i) and v.mosso:
			nessuno_mosso = false
	var mie := []
	for v in s.veicoli:
		if int(v.g) == int(g.i) and v.stato == "ok" and not v.mosso:
			mie.append(v)
	# volano incrinato: quell'auto deve muovere per prima
	if nessuno_mosso:
		for v in mie:
			if ha_duraturo(v, "volano"):
				mie = [v]
				break
	for v in mie:
		valori_visti = {}
		for i in liberi:
			var val := int(g.dadi[i].v)
			if valori_visti.has(val):
				continue
			valori_visti[val] = true
			op.append({"d": i, "v": int(v.id), "costa": false, "val": val,
				"testo": "%s: %s %d" % [Dati.NOMI_TAGLIE[v.taglia], unita(), val]})
	if op.is_empty():
		for v in s.veicoli:
			if int(v.g) == int(g.i) and v.stato == "ok" and v.mosso and int(v.coste) < 2 and int(v.pos) != FUORI:
				if not liberi.is_empty():
					op.append({"d": liberi[0], "v": int(v.id), "costa": true, "val": int(g.dadi[liberi[0]].v),
						"testo": "%s: per inerzia (1 spazio)" % Dati.NOMI_TAGLIE[v.taglia]})
	return op

func _opzioni_comando(g: Dictionary, gia: Array) -> Array:
	var op := []
	var liberi := _dadi_liberi(g)
	for c in comandi_di(int(g.i)):
		if c[0] in gia:
			continue
		var visti := {}
		for i in liberi:
			var val := int(g.dadi[i].v)
			if val >= int(c[1]) and val <= int(c[2]) and int(c[1]) > 0 and not visti.has(val):
				visti[val] = true
				op.append({"c": c[0], "d": i, "val": val, "testo": "%s con %s %d" % [Dati.COMANDI[c[0]].nome, "la carta" if _ted() else "il dado", val]})
	return op

func _c_turno(t: Dictionary) -> void:
	var g: Dictionary = s.giocatori[int(t.g)]
	if s.fase == "fine":
		t.fatto = true
		return
	match t.fase:
		"":
			s.di_turno = int(g.i)
			eventi.append({"t": "turno", "g": int(g.i)})
			t.comandi = []
			t.extra = 0
			t.fase = "assegna"
			_c_turno(t)
		"assegna":
			if g.fuori:
				t.fatto = true
				return
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				if int(r.get("v", -1)) < 0:
					_msg("%s non ha auto da muovere." % g.nome, "info", int(g.i))
					t.v = -1
					t.fase = "comando"
					_c_turno(t)
					return
				t.v = int(r.v)
				t.dado = int(r.d)
				t.costa = bool(r.costa)
				t.val = int(g.dadi[t.dado].v)
				g.dadi[t.dado].u = true
				var v: Dictionary = s.veicoli[t.v]
				s.veicolo_turno = int(v.id)
				if ha_duraturo(v, "perdita_nitro") and not t.costa:
					t.val = 6
				eventi.append({"t": "assegna", "g": int(g.i), "v": int(v.id), "d": int(t.dado), "costa": t.costa})
				if t.costa:
					_msg("%s muove %s per inerzia (%s %d)." % [g.nome, nome_v(v), unita(), int(g.dadi[t.dado].v)], "info", int(g.i))
				else:
					_msg("%s assegna %s %d %s." % [g.nome, "la carta" if _ted() else "il dado", int(t.val), prep("a", v)], "info", int(g.i))
				t.fase = "comando"
				_c_turno(t)
				return
			var op := _opzioni_assegna(g)
			if op.is_empty():
				op.append({"v": -1, "d": -1, "costa": false, "testo": "Nessuna auto può muovere"})
			_chiedi(t, "assegna", int(g.i), "Gioca una carta su un'auto" if _ted() else "Assegna un dado a un'auto", op)
		"comando":
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				if r.get("c", "") != "":
					g.dadi[int(r.d)].u = true
					g.comando_usato = true
					t.comandi.append({"c": r.c, "val": int(r.val)})
					_msg("%s attiva %s (%s %d)." % [g.nome, Dati.COMANDI[r.c].nome, unita(), int(r.val)], "info", int(g.i))
					eventi.append({"t": "comando", "g": int(g.i), "c": r.c, "d": int(r.d)})
				t.fase = "gettone"
				_c_turno(t)
				return
			if t.get("costa", false) or g.comando_usato:
				t.fase = "gettone"
				_c_turno(t)
				return
			var op := _opzioni_comando(g, [])
			if op.is_empty():
				t.fase = "gettone"
				_c_turno(t)
				return
			op.append({"c": "", "testo": "Nessun comando"})
			_chiedi(t, "comando", int(g.i), "Attivi un comando? (uno per round)", op)
		"gettone":
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				if r.get("c", "") != "":
					g.gettoni = int(g.gettoni) - 1
					t.comandi.append({"c": r.c, "val": int(r.val)})
					_msg("%s usa un gettone comando: %s." % [g.nome, Dati.COMANDI[r.c].nome], "info", int(g.i))
					eventi.append({"t": "comando", "g": int(g.i), "c": r.c, "d": -1})
				t.fase = "esegui"
				t.ci = 0
				_c_turno(t)
				return
			if not s.esp.officina or int(g.gettoni) <= 0 or t.get("costa", false):
				t.fase = "esegui"
				t.ci = 0
				_c_turno(t)
				return
			var gia: Array = t.comandi.map(func(x): return x.c)
			var op := []
			for c in comandi_di(int(g.i)):
				if not (c[0] in gia):
					op.append({"c": c[0], "val": max(1, int(c[1])), "testo": "Gettone su %s" % Dati.COMANDI[c[0]].nome})
			op.append({"c": "", "testo": "Nessun gettone (te ne restano %d)" % int(g.gettoni)})
			_chiedi(t, "gettone", int(g.i), "Usi un gettone comando?", op)
		"esegui":
			if int(t.ci) >= t.comandi.size():
				t.fase = "muovi"
				_c_turno(t)
				return
			var cm: Dictionary = t.comandi[int(t.ci)]
			t.ci = int(t.ci) + 1
			_esegui_comando(t, g, cm)
		"muovi":
			t.fase = "dopo"
			if int(t.get("v", -1)) < 0:
				return
			var v: Dictionary = s.veicoli[int(t.v)]
			if v.stato != "ok" or int(v.pos) == FUORI:
				return
			var mosse := 1
			var bloccato := ha_duraturo(v, "cambio")
			if not t.costa:
				mosse = int(t.val)
				if bloccato:
					mosse = 3
				elif mosse == 6 and capo(int(g.i)) == "cris":
					mosse = 7
				if not bloccato:
					mosse += int(t.extra)
					if ha_pot(v, "booster"):
						mosse += 1
			var mt := {"tipo": "movimento", "v": int(v.id), "mosse": mosse, "costa": t.costa,
				"deriva": t.get("deriva", false), "botto": t.get("botto", false), "dado": int(t.get("val", 1)),
				"bloccato": bloccato}
			_spingi(mt)
			if ha_duraturo(v, "cavi"):
				_spingi({"tipo": "spinta", "v": int(v.id), "dir": _dado_dir("cavi allentati"), "quanti": 1, "motivo": "cavi"})
		"dopo":
			t.fase = "spara"
			var v = s.veicoli[int(t.v)] if int(t.get("v", -1)) >= 0 else null
			if v != null and v.stato == "ok" and sul_tabellone(int(v.pos)) and int(v.spargi) > 0 and (ha_pot(v, "mine") or ha_pot(v, "olio")):
				var op := []
				var tipo := "mina" if ha_pot(v, "mine") else "olio"
				for k in adiacenti(int(v.pos)):
					if vuoto(k):
						op.append({"k": k, "testo": "Spazio %d" % k})
				if not op.is_empty():
					op.append({"k": -1, "testo": "No"})
					t.fase = "spargi"
					_chiedi(t, "spargi", int(g.i), "Lasci %s in uno spazio adiacente? (ne restano %d)" % ["una mina" if tipo == "mina" else "una chiazza d'olio", int(v.spargi)], op, {"pericolo": tipo})
					return
			_c_turno(t)
		"spargi":
			var v: Dictionary = s.veicoli[int(t.v)]
			if t.has("risposta"):
				var k := int(t.risposta.k)
				t.erase("risposta")
				if k >= 0:
					var tipo := "mina" if ha_pot(v, "mine") else "olio"
					s.pericoli[str(k)] = {"t": tipo, "su": true, "extra": true}
					v.spargi = int(v.spargi) - 1
					eventi.append({"t": "pericolo", "k": k})
					_msg("%s lascia %s sulla strada." % [g.nome, "una mina" if tipo == "mina" else "una chiazza d'olio"], "info", int(g.i))
			t.fase = "spara"
			_c_turno(t)
		"spara":
			t.fase = "fine"
			if int(t.get("v", -1)) < 0 or int(s.round) <= 1:
				_c_turno(t)
				return
			var v: Dictionary = s.veicoli[int(t.v)]
			if v.stato == "ok" and sul_tabellone(int(v.pos)):
				_spingi({"tipo": "sparo", "g": int(g.i), "da": int(v.id), "k": int(v.pos), "mira": t.get("mira", false),
					"fiamme": t.get("fiamme", false)})
				return
			_c_turno(t)
		"fine":
			if int(t.get("v", -1)) >= 0:
				var v: Dictionary = s.veicoli[int(t.v)]
				v.mosso = true
				if t.costa:
					v.coste = int(v.coste) + 1
			# chi finisce il turno nello spazio di un elicottero è eliminato
			for v in s.veicoli:
				if v.stato != "elim" and sul_tabellone(int(v.pos)) and elicottero_in(int(v.pos)) >= 0:
					if ha_pot(v, "radar") and not t.get("radar_" + str(v.id), false):
						t["radar_" + str(v.id)] = true
						_spingi({"tipo": "radar", "v": int(v.id)})
						return
					_elimina(v, "finisce il turno sotto un elicottero")
			_controlla_fuori()
			eventi.append({"t": "fine_turno", "g": int(g.i)})
			s.veicolo_turno = -1
			t.fatto = true

func _c_radar(t: Dictionary) -> void:
	var v: Dictionary = s.veicoli[int(t.v)]
	if t.has("risposta"):
		var k := int(t.risposta.k)
		if k >= 0:
			_metti(v, k)
			_msg("Il radar antiaereo salva %s dall'elicottero." % nome_v(v), "info", int(v.g))
		t.fatto = true
		return
	var op := []
	for k in adiacenti(int(v.pos)):
		if vuoto(k):
			op.append({"k": k, "testo": "Spazio %d" % k})
	if op.is_empty():
		t.fatto = true
		return
	op.append({"k": -1, "testo": "Resta qui"})
	_chiedi(t, "spazio", int(v.g), "Radar antiaereo: sposti l'auto in uno spazio vuoto adiacente?", op)

func _esegui_comando(t: Dictionary, g: Dictionary, cm: Dictionary) -> void:
	var gi := int(g.i)
	match cm.c:
		"attacco":
			_spingi({"tipo": "elicottero", "g": gi, "spara": int(s.round) > 1})
		"nitro":
			var v = s.veicoli[int(t.v)] if int(t.get("v", -1)) >= 0 else null
			if v != null and not ha_duraturo(v, "cambio"):
				t.extra = int(t.extra) + int(cm.val)
				eventi.append({"t": "nitro", "v": int(v.id)})
		"derapata":
			t.deriva = true
			var v = s.veicoli[int(t.v)] if int(t.get("v", -1)) >= 0 else null
			if v != null and ha_pot(v, "fantasma"):
				t.extra = int(t.extra) + 2
				_msg("Modalità fantasma: +2 mosse.", "info", gi)
		"ripara":
			_spingi({"tipo": "ripara", "g": gi, "motivo": "comando"})
		"dolore":
			_spingi({"tipo": "dolore", "g": gi})
		"rattoppa":
			_spingi({"tipo": "rattoppa", "g": gi})
		"botto":
			t.botto = true
		"velocita":
			for d in g.dadi:
				if not d.u:
					d.v = int(cm.val)
			_msg("Bisogno di velocità: %s di %s valgono tutti %d." % ["le carte in mano" if _ted() else "i dadi liberi", g.nome, int(cm.val)], "info", gi)
			eventi.append({"t": "dadi", "g": gi})
		"spettacolo":
			_spingi({"tipo": "spettacolo", "g": gi})
		"lanciafiamme":
			t.fiamme = true
		"mira":
			t.mira = true

# ================================================================== movimento

func _testo_cella(v: Dictionary, k: int, d: int) -> String:
	if k == FUORI_LATO:
		return "%s: fuori dal bordo (eliminata!)" % Dati.NOMI_DIR[d].capitalize()
	if k == FUORI_DIETRO:
		return "Fuori dal retro (eliminata!)"
	var nome: String = Dati.NOMI_DIR[d].capitalize()
	if ct(k) > testa():
		return "%s: nuova tessera" % nome
	var tr := terreno(k)
	var parti := [Dati.TERRENI[tr].nome.to_lower()]
	if tr == "X" or tr == "T":
		parti = ["ostacolo (eliminata!)"]
	elif tr == "P" and d != 0:
		parti = ["rampa di lato (eliminata!)"]
	var p = pericolo(k)
	if p != null:
		parti.append("pericolo " + (Dati.PERICOLI[p.t].nome.to_lower() if p.su else "coperto"))
	var vv := veicoli_in(k, int(v.id))
	if not vv.is_empty():
		parti.append("scontro con " + nome_v_breve(vv[0]))
	if elicottero_in(k) >= 0:
		parti.append("elicottero")
	return "%s: %s" % [nome, ", ".join(parti)]

func costo(v: Dictionary, k: int) -> int:
	if not sul_tabellone(k):
		return 1
	var tr := terreno(k)
	if tr == "M" and not ha_pot(v, "battistrada"):
		return 2
	return 1

func e_strada(v: Dictionary, k: int) -> bool:
	if not sul_tabellone(k):
		return true
	var tr := terreno(k)
	return tr == "R" or (tr == "M" and ha_pot(v, "battistrada"))

func _c_movimento(t: Dictionary) -> void:
	var v: Dictionary = s.veicoli[int(t.v)]
	if s.fase == "fine":
		t.fatto = true
		return
	if v.stato != "ok" or int(v.pos) == FUORI:
		t.fatto = true
		return
	match t.fase:
		"":
			v.perdi = false
			t.partenza_strada = int(v.pos) != PARTENZA and e_strada(v, int(v.pos))
			t.solo_strada = true
			t.saline = false
			t.bonus = false
			t.deriva_usata = false
			t.passi = 0
			t.fase = "passi"
			if v.fuoco:
				var f := _tira("fuoco")
				var r: String = Dati.DADO_FUOCO[f]
				match r:
					"elim":
						if capo(int(v.g)) == "emberco":
							_msg("Il fuoco divampa, ma Emberco se ne infischia.", "info", int(v.g))
						else:
							_msg("Il fuoco divora %s!" % nome_v(v), "male", int(v.g))
							_elimina(v, "bruciata")
							t.fatto = true
							return
					"spento":
						v.fuoco = false
						_msg("Il fuoco %s si spegne." % prep("di", v), "info", int(v.g))
						eventi.append({"t": "fuoco", "v": int(v.id)})
					_:
						var n := int(r.substr(1))
						if not t.get("bloccato", false):
							t.mosse = int(t.mosse) + n
						_msg("Le fiamme spingono %s: +%d mosse." % [nome_v(v), n], "info", int(v.g))
		"passi":
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				if bool(r.get("stop", false)):
					t.mosse = 0
					t.fase = "bonus"
					return
				var k := int(r.k)
				var d := int(r.dir)
				t.passi = int(t.passi) + 1
				if sul_tabellone(k):
					t.mosse = max(0, int(t.mosse) - costo(v, k))
					if not e_strada(v, k):
						t.solo_strada = false
					if terreno(k) == "S":
						t.saline = true
				else:
					t.mosse = int(t.mosse) - 1
				_entra(v, k, d, t)
				return
			if v.perdi or int(t.mosse) <= 0:
				t.fase = "bonus"
				_c_movimento(t)
				return
			var op := []
			if int(v.pos) == PARTENZA:
				for r in 6:
					var k := cella(int(s.base), r, 0)
					op.append({"k": k, "dir": 0, "testo": "Corsia %d: %s" % [r + 1, _testo_cella(v, k, 0).split(": ", true, 1)[1]]})
			else:
				for d in [1, 0, 2]:
					var k := vicino(int(v.pos), d)
					op.append({"k": k, "dir": d, "testo": _testo_cella(v, k, d)})
			if ha_pot(v, "pomello"):
				op.append({"stop": true, "k": -1, "dir": -1, "testo": "Fermati qui (pomello a teschio)"})
			_chiedi(t, "passo", int(v.g), "Muovi %s: %d mosse rimaste" % [nome_v(v), int(t.mosse)], op, {"v": int(v.id), "mosse": int(t.mosse)})
		"bonus":
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				t.bonus = true
				if bool(r.si):
					var val := 2 if ha_pot(v, "spoiler") else int(s.strada)
					t.mosse = val
					t.fase = "passi"
					_msg("%s usa il dado strada: +%d mosse." % [Nome_v(v), val], "info", int(v.g))
					eventi.append({"t": "strada", "v": int(v.id)})
					return
				t.fase = "fine"
				_c_movimento(t)
				return
			var puo: bool = not t.costa and not t.bonus and not v.perdi and sul_tabellone(int(v.pos)) and not t.get("bloccato", false)
			puo = puo and ((t.partenza_strada and t.solo_strada) or t.saline or (t.partenza_strada and ha_pot(v, "sospensioni")))
			if puo:
				var val := 2 if ha_pot(v, "spoiler") else int(s.strada)
				_chiedi(t, "bonus", int(v.g), "Bonus strada: usi altre %d mosse? (vanno usate tutte)" % val,
					[{"si": true, "testo": "Sì, altre %d mosse" % val}, {"si": false, "testo": "No, mi fermo"}], {"v": int(v.id)})
				return
			t.fase = "fine"
			_c_movimento(t)
		"fine":
			t.fatto = true
			# cingoli: finendo su un pericolo coperto, lo si gira
			var p = pericolo(int(v.pos))
			if p != null and v.stato == "ok":
				_entra_pericolo(v, int(v.pos), 0, null)

## mette un veicolo in uno spazio (senza effetti)
func _metti(v: Dictionary, k: int) -> void:
	var da := int(v.pos)
	v.pos = k
	s.alto = int(s.alto) + 1
	v.alto = int(s.alto)
	eventi.append({"t": "muovi", "v": int(v.id), "da": da, "a": k})

## entra in uno spazio con tutti gli effetti. mt = compito di movimento (o null se è uno spostamento forzato).
## Ritorna true se il veicolo può continuare a muoversi.
func _entra(v: Dictionary, k: int, d: int, mt) -> bool:
	if k == FUORI_LATO or k == FUORI_DIETRO:
		_msg("%s esce dal bordo!" % Nome_v(v), "male", int(v.g))
		_elimina(v, "fuori dal tabellone")
		return false
	if ct(k) > testa():
		if not _oltre_la_testa(v):
			return false
	_metti(v, k)
	if v.stato == "elim":
		return false
	# pericoli
	var p = pericolo(k)
	if p != null:
		if not _entra_pericolo(v, k, d, mt):
			return false
	if not _effetto_terreno(v, k, d, mt):
		return false
	if v.stato == "elim" or int(v.pos) != k:
		return false
	# veicoli
	var altri := veicoli_in(k, int(v.id))
	if not altri.is_empty():
		var w: Dictionary = altri[0]
		if mt != null and mt.get("deriva", false) and not mt.get("deriva_usata", false) and int(mt.mosse) > 0:
			mt.deriva_usata = true
			_msg("%s derapa attraverso %s." % [Nome_v(v), nome_v(w)], "info", int(v.g))
			return true
		if mt != null and ha_pot(v, "spazzaneve") and (int(w.g) < 0 or w.stato == "ko"):
			_spingi({"tipo": "spazzaneve", "v": int(v.id), "w": int(w.id), "mt": int(mt.n)})
			return true
		if mt != null:
			mt.mosse = 0
		v.perdi = true
		_spingi({"tipo": "scontro", "sopra": int(v.id), "sotto": int(w.id), "botto": mt != null and mt.get("botto", false) and not mt.get("botto_usato", false)})
		if mt != null and mt.get("botto", false):
			mt.botto_usato = true
		return false
	return true

## ritorna false se il veicolo non deve proseguire con gli effetti dello spazio
func _entra_pericolo(v: Dictionary, k: int, d: int, mt) -> bool:
	var p: Dictionary = pericolo(k)
	if not p.su:
		if ha_duraturo(v, "airbag") and v.stato == "ok":
			_msg("L'airbag difettoso esplode: %s è eliminata!" % nome_v(v), "male", int(v.g))
			_elimina(v, "airbag")
			return false
		if mt != null and ha_pot(v, "cingoli") and int(mt.get("dado", 6)) <= 3 and int(mt.mosse) > 0:
			return true
		if capo(int(v.g)) == "cruft" and int(v.g) >= 0:
			s.giocatori[int(v.g)].gettoni = int(s.giocatori[int(v.g)].gettoni) + 1
			_msg("Cruft trasforma i rottami in oro: un gettone comando.", "info", int(v.g))
		p.su = true
		eventi.append({"t": "pericolo", "k": k})
		_msg("Pericolo scoperto: %s!" % Dati.PERICOLI[p.t].nome, "pericolo", int(v.g))
	match p.t:
		"relitto":
			_scarta_pericolo(k)
			var w := {"id": s.veicoli.size(), "g": -1, "taglia": "S", "pos": k, "stato": "ko", "danni": [], "fuoco": false,
				"mosso": true, "coste": 0, "pot": [], "spargi": 0, "alto": int(v.alto) - 1, "perdi": false}
			s.veicoli.append(w)
			eventi.append({"t": "relitto", "v": int(w.id), "k": k})
			return true
		"mina":
			_scarta_pericolo(k)
			if mt != null:
				mt.mosse = 0
			v.perdi = true
			_spingi({"tipo": "danno", "v": int(v.id), "motivo": "mina"})
			eventi.append({"t": "esplosione", "k": k})
			return false
		"verme":
			_scarta_pericolo(k)
			var minimo := 99999
			for w in s.veicoli:
				if w.stato != "elim" and int(w.pos) != FUORI:
					var col := -1 if int(w.pos) == PARTENZA else colonna(int(w.pos))
					minimo = min(minimo, col)
			for w in s.veicoli.duplicate():
				if w.stato != "elim" and int(w.pos) != FUORI:
					var col := -1 if int(w.pos) == PARTENZA else colonna(int(w.pos))
					if col == minimo:
						_msg("Il verme delle sabbie inghiotte %s!" % nome_v(w), "male", int(w.g))
						_elimina(w, "verme")
			return v.stato != "elim"
		"terremoto":
			_scarta_pericolo(k)
			var dir := _dado_dir("terremoto")
			eventi.append({"t": "terremoto"})
			# chi sta più avanti nella direzione si sposta per primo
			var lista := []
			for w in s.veicoli:
				if w.stato != "elim" and sul_tabellone(int(w.pos)):
					lista.append(w)
			var avanti := dir in [0, 1, 2]
			lista.sort_custom(func(a, b): return colonna(int(a.pos)) > colonna(int(b.pos)) if avanti else colonna(int(a.pos)) < colonna(int(b.pos)))
			for i in range(lista.size() - 1, -1, -1):
				_spingi({"tipo": "spinta", "v": int(lista[i].id), "dir": dir, "quanti": 1, "motivo": "terremoto"})
			if mt != null:
				mt.mosse = 0
			return false
		"trappola":
			s.terreno[str(k)] = "T"
			_scarta_pericolo_resta(k)
			var f := _tira("tiro")
			if colpisce(Dati.DADO_TIRO[f], v):
				_msg("%s precipita nella fossa!" % Nome_v(v), "male", int(v.g))
				_elimina(v, "fossa")
				return false
			_msg("%s salta la fossa per un pelo." % Nome_v(v), "info", int(v.g))
			return false
		"olio":
			s.terreno[str(k)] = "R"
			_scarta_pericolo_resta(k)
			var dir := _dado_dir("chiazza d'olio")
			_spingi({"tipo": "spinta", "v": int(v.id), "dir": dir, "quanti": 1, "motivo": "olio"})
			return false
		_:
			s.terreno[str(k)] = Dati.PERICOLO_TERRENO[p.t]
			_scarta_pericolo_resta(k)
			if p.t == "fango" and mt != null and costo(v, k) == 2:
				mt.mosse = max(0, int(mt.mosse) - 1)
			return true

## il pericolo resta come terreno: il gettone esce dal sacco per sempre
func _scarta_pericolo_resta(k: int) -> void:
	var p = pericolo(k)
	if p != null:
		if not s.has("fissi"):
			s.fissi = {}
		s.fissi[str(k)] = p.t
	s.pericoli.erase(str(k))
	eventi.append({"t": "pericolo", "k": k})
	eventi.append({"t": "terreno", "k": k})

func _effetto_terreno(v: Dictionary, k: int, d: int, mt) -> bool:
	var tr := terreno(k)
	match tr:
		"X", "T":
			_msg("%s si schianta contro un ostacolo!" % Nome_v(v), "male", int(v.g))
			_elimina(v, "ostacolo")
			return false
		"G":
			if mt != null:
				mt.mosse = 0
			v.perdi = true
			_msg("%s si impantana nella melma tossica." % Nome_v(v), "info", int(v.g))
			return false
		"V":
			if d >= 0:
				_msg("%s scivola sul vetro del deserto." % Nome_v(v), "info", int(v.g))
				_spingi({"tipo": "spinta", "v": int(v.id), "dir": d, "quanti": 1, "motivo": "vetro"})
				return false
		"P":
			if d != 0:
				_msg("%s prende la rampa di lato e si ribalta!" % Nome_v(v), "male", int(v.g))
				_elimina(v, "rampa")
				return false
			var n: int = Dati.DADO_ACRO[_tira("acrobazia")]
			if mt != null:
				mt.mosse = 0
			v.perdi = true
			var dest := k
			for i in n:
				dest = vicino(dest, 0)
			_msg("%s vola dalla rampa: %d spazi!" % [Nome_v(v), n], "info", int(v.g))
			eventi.append({"t": "salto", "v": int(v.id)})
			_spingi({"tipo": "spinta", "v": int(v.id), "dir": 0, "quanti": 1, "salto": dest, "motivo": "rampa"})
			return false
		"F":
			_accendi(v)
		"S":
			if mt != null:
				mt.saline = true
	return true

func _accendi(v: Dictionary) -> void:
	if v.fuoco or v.stato != "ok" or int(v.g) < 0:
		return
	v.fuoco = true
	_msg("%s prende fuoco!" % Nome_v(v), "male", int(v.g))
	eventi.append({"t": "fuoco", "v": int(v.id)})

## spostamento forzato (scontri, sbandate, olio, terremoti...). n spazi uno alla volta.
func _c_spinta(t: Dictionary) -> void:
	var v: Dictionary = s.veicoli[int(t.v)]
	if v.stato == "elim" or not sul_tabellone(int(v.pos)) or s.fase == "fine":
		t.fatto = true
		return
	if t.has("salto"):
		t.fatto = true
		var dest := int(t.salto)
		if dest == FUORI_LATO or dest == FUORI_DIETRO:
			_entra(v, dest, int(t.dir), null)
		else:
			# un salto può andare oltre la testa: si contano le colonne
			_entra(v, dest, int(t.dir), null)
		return
	if int(t.get("fatti", 0)) >= int(t.quanti):
		t.fatto = true
		return
	t.fatti = int(t.get("fatti", 0)) + 1
	var dir := int(t.dir)
	if t.get("ogni_passo_dado", false):
		dir = _dado_dir("stordito")
		t.dir = dir
	var k := vicino(int(v.pos), dir)
	var ok := _entra(v, k, dir, null)
	# gomme lisce: il dado direzione la sposta di uno in più
	if t.get("da_dado", false) and ha_duraturo(v, "gomme") and v.stato != "elim" and not t.get("gomme", false):
		t.gomme = true
		t.quanti = int(t.quanti) + 1
	if not ok:
		t.fatto = true

func _c_spazzaneve(t: Dictionary) -> void:
	var v: Dictionary = s.veicoli[int(t.v)]
	var w: Dictionary = s.veicoli[int(t.w)]
	var mt = null
	for c in s.compiti:
		if int(c.n) == int(t.mt):
			mt = c
	if t.has("risposta"):
		t.fatto = true
		var k := int(t.risposta.k)
		if k >= 0:
			_metti(w, k)
			_msg("Lo spazzaneve butta da parte %s." % nome_v(w), "info", int(v.g))
			return
		if mt != null:
			mt.mosse = 0
		v.perdi = true
		_spingi({"tipo": "scontro", "sopra": int(v.id), "sotto": int(w.id)})
		return
	var op := []
	for k in adiacenti(int(v.pos)):
		if vuoto(k):
			op.append({"k": k, "testo": "Spazio %d" % k})
	op.append({"k": -1, "testo": "No, scontro"})
	_chiedi(t, "spazio", int(v.g), "Spazzaneve: sposti %s in uno spazio vuoto adiacente?" % nome_v(w), op)

func _oltre_la_testa(v: Dictionary) -> bool:
	# esce dal davanti della tessera di testa
	if int(s.finale) >= 0 and testa() == int(s.finale):
		_vince(int(v.g), "%s taglia il traguardo!" % Nome_v(v))
		return false
	for w in s.veicoli:
		if int(w.id) != int(v.id) and ha_duraturo(w, "alternatore") and w.stato != "elim":
			_msg("L'alternatore guasto %s cede: eliminata!" % prep("di", w), "male", int(w.g))
			_elimina(w, "alternatore")
	var b := int(s.base)
	s.cambio_tessera = true
	# chi è sulla tessera di coda o ancora in partenza è eliminato
	for w in s.veicoli:
		if w.stato != "elim" and (int(w.pos) == PARTENZA or (int(w.pos) >= 0 and ct(int(w.pos)) == b)):
			if int(w.id) == int(v.id):
				continue
			_msg("%s resta indietro ed è eliminata." % Nome_v(w), "male", int(w.g))
			_elimina(w, "rimasta indietro")
	for kk in s.pericoli.keys():
		if ct(int(kk)) == b:
			s.scarti_pericoli.append(s.pericoli[kk].t)
			s.pericoli.erase(kk)
	for kk in s.get("fissi", {}).keys():
		if ct(int(kk)) == b:
			s.scarti_pericoli.append(s.fissi[kk])
			s.fissi.erase(kk)
	for kk in s.terreno.keys():
		if ct(int(kk)) == b:
			s.terreno.erase(kk)
	for g in s.giocatori:
		if int(g.elicottero) >= 0 and ct(int(g.elicottero)) == b:
			g.elicottero = FUORI
			eventi.append({"t": "elicottero", "g": int(g.i), "k": FUORI})
	# la tessera di coda torna in fondo alla pila, girata
	var via: String = s.tessere[b]
	if via != "1a" and via != "1b":
		var fis := via.substr(0, via.length() - 1)
		var altro: String = fis + ("b" if via.ends_with("a") else "a")
		s.pila_tessere.append(altro)
	s.base = b + 1
	var nuova: String = s.pila_tessere.pop_front()
	s.tessere.append(nuova)
	_metti_pericoli(testa())
	eventi.append({"t": "tessere"})
	_msg("Nuova tessera: «%s»." % Dati.lato(nuova).it, "titolo")
	s.cambio_tessera = false
	if n_giocatori() == 2 and s.tessere.size() >= 5 and int(s.finale) < 0:
		s.finale = testa()
		_msg("È la quinta tessera: c'è il traguardo!", "titolo")
		eventi.append({"t": "traguardo"})
	_controlla_fuori()
	if n_giocatori() >= 3 and int(s.finale) < 0:
		for g in s.giocatori:
			if g.fuori:
				s.finale = testa()
				_msg("Ora la tessera di testa è l'ultima: c'è il traguardo!", "titolo")
				eventi.append({"t": "traguardo"})
				break
	return s.fase != "fine"

# ================================================================== scontri

func _c_scontro(t: Dictionary) -> void:
	var a: Dictionary = s.veicoli[int(t.sopra)]
	var b: Dictionary = s.veicoli[int(t.sotto)]
	if s.fase == "fine" or a.stato == "elim" or b.stato == "elim" or int(a.pos) != int(b.pos):
		t.fatto = true
		return
	match t.fase:
		"":
			eventi.append({"t": "scontro", "k": int(a.pos)})
			_msg("SCONTRO! %s piomba %s." % [Nome_v(a), prep("su", b)], "scontro", int(a.g))
			for x in [a, b]:
				if ha_duraturo(x, "perdita_nitro"):
					_msg("La perdita di nitro fa esplodere %s!" % nome_v(x), "male", int(x.g))
					_elimina(x, "nitro")
			if a.stato == "elim" or b.stato == "elim":
				t.fatto = true
				return
			t.solo_dir = false
			if t.get("botto", false):
				t.chi = "sotto"
				t.solo_dir = true
				_msg("Botto! Si sposta l'altra auto.", "info", int(a.g))
			elif ha_duraturo(b, "telaio") and int(a.g) >= 0:
				t.chi = "sotto"
				t.solo_dir = true
			else:
				t.chi = Dati.DADO_SCONTRO[_tira("scontro")]
			t.dir = _tira("direzione")
			t.ritirato = false
			t.fase = "ritira"
			_c_scontro(t)
		"ritira":
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				t.ritirato = true
				if bool(r.si):
					if not t.solo_dir:
						t.chi = Dati.DADO_SCONTRO[_tira("scontro")]
					t.dir = _tira("direzione")
					_msg("%s fa ritirare i dadi dello scontro." % s.giocatori[int(r.g)].nome, "info", int(r.g))
			var mossa: Dictionary = a if t.chi == "sopra" else b
			if not t.ritirato and not t.solo_dir:
				# chi ha il veicolo più grande può far ritirare entrambi i dadi
				var grande = _piu_grande(a, b)
				if grande != null and int(grande.g) >= 0:
					var altro: Dictionary = b if int(grande.id) == int(a.id) else a
					if not ha_pot(altro, "sacchi") or int(altro.g) == int(grande.g):
						_chiedi(t, "ritira", int(grande.g), "Scontro: si sposta %s verso %s. Fai ritirare dado scontro e dado direzione?" % [nome_v(mossa), Dati.NOMI_DIR[int(t.dir)]],
							[{"si": true, "g": int(grande.g), "testo": "Sì, ritira"}, {"si": false, "g": int(grande.g), "testo": "No, va bene così"}],
							{"chi": t.chi, "dir": int(t.dir), "mossa": int(mossa.id)})
						return
			t.fase = "stabilita"
			_c_scontro(t)
		"stabilita":
			var mossa: Dictionary = a if t.chi == "sopra" else b
			var fermo: Dictionary = b if t.chi == "sopra" else a
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				t.stab = true
				if bool(r.si):
					t.dir = _tira("direzione")
					_msg("Si ritira il dado direzione: %s." % Dati.NOMI_DIR[int(t.dir)], "info", int(mossa.g))
			if not t.get("stab", false) and int(mossa.g) >= 0 and (ha_pot(mossa, "stabilita") or capo(int(mossa.g)) == "bumpo"):
				if not ha_pot(fermo, "sacchi") or int(fermo.g) == int(mossa.g):
					_chiedi(t, "ritira", int(mossa.g), "%s si sposta %s. Ritiri il dado direzione?" % [Nome_v(mossa), Dati.NOMI_DIR[int(t.dir)]],
						[{"si": true, "g": int(mossa.g), "testo": "Sì, ritira la direzione"}, {"si": false, "g": int(mossa.g), "testo": "No"}],
						{"chi": t.chi, "dir": int(t.dir), "mossa": int(mossa.id)})
					return
			t.fase = "rollbar"
			_c_scontro(t)
		"rollbar":
			var mossa: Dictionary = a if t.chi == "sopra" else b
			var fermo: Dictionary = b if t.chi == "sopra" else a
			var dir := int(t.dir)
			var dest := vicino(int(mossa.pos), dir)
			if t.has("risposta"):
				var k := int(t.risposta.k)
				t.erase("risposta")
				t.fatto = true
				if k >= 0:
					_metti(mossa, k)
					_msg("Il roll-bar salva %s." % nome_v(mossa), "info", int(mossa.g))
					return
				_sposta_scontro(mossa, fermo, dir)
				return
			if ha_pot(mossa, "rollbar") and sul_tabellone(dest) and not veicoli_in(dest, int(mossa.id)).is_empty():
				var op := []
				for k in adiacenti(int(mossa.pos)):
					if vuoto(k):
						op.append({"k": k, "testo": "Spazio %d" % k})
				if not op.is_empty():
					op.append({"k": -1, "testo": "No, avanti con lo scontro"})
					_chiedi(t, "spazio", int(mossa.g), "Roll-bar: metti %s in uno spazio vuoto adiacente?" % nome_v(mossa), op)
					return
			t.fatto = true
			_sposta_scontro(mossa, fermo, dir)

func _piu_grande(a: Dictionary, b: Dictionary):
	var ord := {"S": 0, "M": 1, "L": 2}
	var x: int = ord[a.taglia]
	var y: int = ord[b.taglia]
	if x > y:
		return a
	if y > x:
		return b
	return null

func _sposta_scontro(mossa: Dictionary, fermo: Dictionary, dir: int) -> void:
	_msg("L'urto sposta %s %s." % [nome_v(mossa), Dati.NOMI_DIR[dir]], "info", int(mossa.g))
	var n := 1
	if ha_pot(fermo, "paraurti"):
		n += 1
	_spingi({"tipo": "spinta", "v": int(mossa.id), "dir": dir, "quanti": n, "da_dado": true, "motivo": "scontro"})

# ================================================================== danni

func capienza(v: Dictionary) -> int:
	return 3 if "telaio" in v.pot else 2

func _c_danno(t: Dictionary) -> void:
	var v: Dictionary = s.veicoli[int(t.v)]
	if s.fase == "fine" or v.stato == "elim":
		t.fatto = true
		return
	if int(v.g) < 0:
		_msg("Il relitto va in pezzi.", "info")
		_elimina(v, "relitto")
		t.fatto = true
		return
	if v.stato == "ko":
		t.fatto = true
		return
	match t.fase:
		"":
			if ha_pot(v, "deformabile") and s.sacco_danni.size() >= 2:
				t.pescati = [s.sacco_danni.pop_back(), s.sacco_danni.pop_back()]
				t.fase = "scegli"
				_c_danno(t)
				return
			t.token = _pesca_danno()
			t.fase = "effetto"
			_c_danno(t)
		"scegli":
			if t.has("risposta"):
				t.token = t.risposta.id
				var altro: String = t.pescati[1] if t.pescati[0] == t.token else t.pescati[0]
				s.sacco_danni.append(altro)
				_mescola(s.sacco_danni)
				t.erase("risposta")
				t.fase = "effetto"
				_c_danno(t)
				return
			var op := []
			for p in t.pescati:
				op.append({"id": p, "testo": "%s: %s" % [Dati.DANNI[p].nome, Dati.DANNI[p].testo], "img": Dati.DANNI[p].img})
			_chiedi(t, "danno", int(v.g), "Zone a deformazione: quale danno tieni?", op, {"v": int(v.id)})
		"effetto":
			t.fatto = true
			var tok: String = t.token
			var d := {"t": tok, "carta": ""}
			v.perdi = true
			var ignora := ha_pot(v, "computer") or capo(int(v.g)) == "asha"
			if tok == "duraturo" and not ignora:
				d.carta = _pesca_duraturo()
			v.danni.append(d)
			eventi.append({"t": "danno", "v": int(v.id), "tok": tok})
			var dd: Dictionary = Dati.DANNI[tok]
			if ignora:
				_msg("%s prende un danno (%s) ma lo ignora." % [Nome_v(v), dd.nome], "male", int(v.g))
			elif d.carta != "":
				_msg("%s prende un danno: %s - %s." % [Nome_v(v), dd.nome, Dati.DURATURI[d.carta].nome], "male", int(v.g))
			else:
				_msg("%s prende un danno: %s." % [Nome_v(v), dd.nome], "male", int(v.g))
			_controlla_ko(v)
			if ignora:
				return
			match tok:
				"schegge":
					var dir := _dado_dir("schegge")
					var k := int(v.pos)
					for i in 40:
						k = vicino(k, dir)
						if not sul_tabellone(k):
							break
						var vv := veicoli_in(k)
						if not vv.is_empty():
							_msg("Le schegge colpiscono %s." % nome_v(vv[0]), "male", int(vv[0].g))
							_spingi({"tipo": "danno", "v": int(vv[0].id), "motivo": "schegge"})
							break
				"stordito":
					var n: int = Dati.DADO_ACRO[_tira("acrobazia")]
					_msg("%s è stordita: %d spazi a caso." % [Nome_v(v), n], "info", int(v.g))
					_spingi({"tipo": "spinta", "v": int(v.id), "dir": 0, "quanti": n, "ogni_passo_dado": true, "da_dado": true, "motivo": "stordito"})
				"decollo":
					var dir := _dado_dir("decollo")
					var n: int = Dati.DADO_ACRO[_tira("acrobazia")]
					var dest := int(v.pos)
					for i in n:
						if dest == FUORI_LATO or dest == FUORI_DIETRO:
							break
						dest = vicino(dest, dir)
					if ha_duraturo(v, "gomme") and dest >= 0:
						dest = vicino(dest, dir)
					_msg("%s decolla: %d spazi %s!" % [Nome_v(v), n, Dati.NOMI_DIR[dir]], "info", int(v.g))
					_spingi({"tipo": "spinta", "v": int(v.id), "dir": dir, "quanti": 1, "salto": dest, "motivo": "decollo"})
				"fiamme":
					_accendi(v)
				_:
					if dd.has("dir"):
						_spingi({"tipo": "spinta", "v": int(v.id), "dir": int(dd.dir), "quanti": 1, "motivo": "sbandata"})

func _pesca_danno() -> String:
	if s.sacco_danni.is_empty():
		return "lieve"
	return s.sacco_danni.pop_back()

func _pesca_duraturo() -> String:
	if s.mazzo_duraturi.is_empty():
		s.mazzo_duraturi = s.scarti_duraturi
		s.scarti_duraturi = []
		_mescola(s.mazzo_duraturi)
	if s.mazzo_duraturi.is_empty():
		return ""
	return s.mazzo_duraturi.pop_back()

func _controlla_ko(v: Dictionary) -> void:
	if v.stato == "ok" and v.danni.size() >= capienza(v):
		v.stato = "ko"
		v.fuoco = false
		_msg("%s è fuori uso!" % Nome_v(v), "male", int(v.g))
		eventi.append({"t": "ko", "v": int(v.id)})
		if ha_duraturo(v, "parabrezza"):
			_msg("Il parabrezza in frantumi la finisce: eliminata.", "male", int(v.g))
			_elimina(v, "parabrezza")
		elif "bottone" in v.pot:
			_spingi({"tipo": "bottone", "v": int(v.id)})
		_controlla_fuori()
	elif v.stato == "ko" and v.danni.size() < capienza(v):
		v.stato = "ok"
		_msg("%s torna in gara!" % Nome_v(v), "bene", int(v.g))
		eventi.append({"t": "riparata", "v": int(v.id)})

func _c_bottone(t: Dictionary) -> void:
	var v: Dictionary = s.veicoli[int(t.v)]
	if v.stato == "elim":
		t.fatto = true
		return
	if t.has("risposta"):
		t.fatto = true
		if bool(t.risposta.si):
			var k := int(v.pos)
			_msg("%s preme il grosso bottone rosso: BOOM!" % s.giocatori[int(v.g)].nome, "scontro", int(v.g))
			eventi.append({"t": "esplosione", "k": k})
			_elimina(v, "bottone")
			for n in adiacenti(k):
				for w in veicoli_in(n):
					_elimina(w, "esplosione")
				var e := elicottero_in(n)
				if e >= 0:
					s.giocatori[e].elicottero = FUORI
					eventi.append({"t": "elicottero", "g": e, "k": FUORI})
			_controlla_fuori()
		return
	_chiedi(t, "si_no", int(v.g), "%s è fuori uso: premi il grosso bottone rosso? (esplode e distrugge tutto attorno)" % Nome_v(v),
		[{"si": true, "testo": "Sì, BOOM"}, {"si": false, "testo": "No"}], {"v": int(v.id)})

func _elimina(v: Dictionary, perche: String) -> void:
	if v.stato == "elim":
		return
	var da := int(v.pos)
	v.stato = "elim"
	v.fuoco = false
	v.pos = FUORI
	for d in v.danni:
		if d.t != "lieve":
			s.sacco_danni.append(d.t)
		if str(d.get("carta", "")) != "":
			s.scarti_duraturi.append(d.carta)
	v.danni = []
	_mescola(s.sacco_danni)
	eventi.append({"t": "eliminato", "v": int(v.id), "da": da, "perche": perche})
	if int(v.g) >= 0:
		_msg("%s è ELIMINATA (%s)." % [Nome_v(v), perche], "male", int(v.g))
	_controlla_fuori()

func _controlla_fuori() -> void:
	if s.fase == "fine":
		return
	var vivi := []
	for g in s.giocatori:
		if g.fuori:
			continue
		var ok := false
		for v in s.veicoli:
			if int(v.g) == int(g.i) and v.stato == "ok":
				ok = true
		if not ok:
			g.fuori = true
			g.elicottero = FUORI
			eventi.append({"t": "elicottero", "g": int(g.i), "k": FUORI})
			_msg("%s è fuori dalla corsa!" % g.nome, "male", int(g.i))
			if n_giocatori() >= 3 and int(s.finale) < 0 and not s.get("cambio_tessera", false):
				s.finale = testa()
				_msg("Ora la tessera di testa è l'ultima: c'è il traguardo!", "titolo")
				eventi.append({"t": "traguardo"})
		else:
			vivi.append(int(g.i))
	if n_giocatori() >= 2 and vivi.size() == 1:
		_vince(vivi[0], "%s è l'ultima squadra rimasta!" % s.giocatori[vivi[0]].nome)
	elif vivi.is_empty():
		s.fase = "fine"
		s.vincitore = -1
		s.fine_testo = "Nessuno sopravvive alla Thunder Road."
		_msg(s.fine_testo, "titolo")
		eventi.append({"t": "fine"})
	elif n_giocatori() == 1 and vivi.is_empty():
		pass

func _vince(g: int, testo: String) -> void:
	if s.fase == "fine":
		return
	s.fase = "fine"
	s.vincitore = g
	s.fine_testo = testo
	s.attesa = null
	_msg(testo + " Vince %s!" % s.giocatori[g].nome, "titolo", g)
	eventi.append({"t": "fine", "g": g})

# ================================================================== tiro

func colpisce(faccia: String, v: Dictionary) -> bool:
	var tg: String = v.taglia
	match faccia:
		"L": return tg == "L"
		"M": return tg == "M"
		"MS": return tg == "M" or tg == "S"
		"Q": return not ha_pot(v, "corazza")
	return false

## spazi da cui si può colpire: arco frontale e portate speciali
func spazi_tiro(gi: int, da: int, k: int) -> Array:
	var l := {}
	for d in [0, 1, 2]:
		var n := vicino(k, d)
		if sul_tabellone(n):
			l[n] = true
	var v = s.veicoli[da] if da >= 0 else null
	var lunga: bool = capo(gi) == "wong" or (v != null and ha_pot(v, "spingarda"))
	if lunga:
		for n in l.keys():
			for d in [0, 1, 2]:
				var m := vicino(int(n), d)
				if sul_tabellone(m):
					l[m] = true
	if v != null and ha_pot(v, "cannone"):
		var n := k
		for i in 3:
			n = vicino(n, 0)
			if sul_tabellone(n):
				l[n] = true
	if v != null and ha_pot(v, "posteriori"):
		for n in adiacenti(k):
			l[n] = true
	return l.keys()

func bersagli(gi: int, da: int, k: int) -> Array:
	var l := []
	for n in spazi_tiro(gi, da, k):
		for w in veicoli_in(int(n)):
			if int(w.id) == da:
				continue
			if ha_pot(w, "fumogeno") and vicino(int(w.pos), 3) == k:
				continue
			l.append(w)
	var senza_stealth := l.filter(func(w): return not ha_pot(w, "stealth"))
	if not senza_stealth.is_empty() and senza_stealth.size() < l.size():
		return senza_stealth
	return l

func probabilita_colpo(gi: int, w: Dictionary) -> float:
	var n := 0
	for f in Dati.DADO_TIRO:
		if colpisce(f, w):
			n += 1
	return n / 6.0

func _c_sparo(t: Dictionary) -> void:
	if s.fase == "fine":
		t.fatto = true
		return
	var gi := int(t.g)
	var g: Dictionary = s.giocatori[gi]
	match t.fase:
		"":
			if int(t.da) >= 0:
				var v: Dictionary = s.veicoli[int(t.da)]
				if v.stato != "ok" or not sul_tabellone(int(v.pos)):
					t.fatto = true
					return
				t.k = int(v.pos)
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				if int(r.w) < 0:
					t.fatto = true
					return
				t.w = int(r.w)
				t.fase = "tiro"
				_c_sparo(t)
				return
			var bb := bersagli(gi, int(t.da), int(t.k))
			if bb.is_empty():
				t.fatto = true
				return
			var op := []
			for w in bb:
				var p := probabilita_colpo(gi, w)
				var nota := ""
				if t.get("mira", false) or _vedetta(gi, w):
					nota = " - colpo sicuro"
				op.append({"w": int(w.id), "testo": "Spara a %s (%d%%)%s" % [nome_v_breve(w), int(round(p * 100)), nota]})
			op.append({"w": -1, "testo": "Non sparare"})
			var chi := "con l'elicottero" if int(t.da) < 0 else prep("con", s.veicoli[int(t.da)])
			_chiedi(t, "spara", gi, "Fase di tiro: spari %s?" % chi, op, {"da": int(t.da), "k": int(t.k)})
		"tiro":
			var w: Dictionary = s.veicoli[int(t.w)]
			if w.stato == "elim":
				t.fatto = true
				return
			eventi.append({"t": "spara", "g": gi, "da": int(t.da), "k": int(t.k), "w": int(w.id)})
			if t.get("mira", false) or _vedetta(gi, w):
				_msg("%s spara %s: colpo sicuro!" % [g.nome, prep("a", w)], "scontro", gi)
				t.fase = "colpito"
				_c_sparo(t)
				return
			var f := _tiro_squadra(gi)
			t.faccia = Dati.DADO_TIRO[f]
			_msg("%s spara %s: " % [g.nome, prep("a", w)] + ("gira la carta: %s." if _ted() else "esce %s.") % Dati.NOMI_TIRO[t.faccia].to_upper(), "dado", gi)
			t.fase = "esito"
			_c_sparo(t)
		"esito":
			var w: Dictionary = s.veicoli[int(t.w)]
			if t.has("risposta"):
				var r: Dictionary = t.risposta
				t.erase("risposta")
				t.ritirato = true
				if bool(r.si):
					var f := _tiro_squadra(gi)
					t.faccia = Dati.DADO_TIRO[f]
					_msg(("Gira un'altra carta: %s." if _ted() else "Si ritira: esce %s.") % Dati.NOMI_TIRO[t.faccia].to_upper(), "dado", gi)
			if colpisce(t.faccia, w):
				t.fase = "colpito"
				_c_sparo(t)
				return
			var puo_ritirare: bool = capo(gi) == "joe" or ha_duraturo(w, "esposto")
			if int(t.da) >= 0:
				puo_ritirare = puo_ritirare or ha_pot(s.veicoli[int(t.da)], "mitragliatrice")
			if puo_ritirare and not t.get("ritirato", false):
				_chiedi(t, "ritira", gi, "Mancato! Giri un'altra carta?" if _ted() else "Mancato! Ritiri il dado di tiro?", [{"si": true, "testo": "Sì, ritira"}, {"si": false, "testo": "No"}], {"w": int(w.id)})
				return
			_msg("Mancato.", "info", gi)
			eventi.append({"t": "mancato", "w": int(w.id)})
			t.fatto = true
		"colpito":
			var w: Dictionary = s.veicoli[int(t.w)]
			eventi.append({"t": "colpito", "w": int(w.id)})
			t.fatto = true
			# l'ordine è inverso: prima il danno, poi gli effetti dopo il colpo
			if int(w.g) >= 0 and int(w.id) != int(t.da):
				if capo(gi) == "vamp":
					_spingi({"tipo": "ripara", "g": gi, "motivo": "succhiaanime"})
				if int(t.da) >= 0 and ha_pot(s.veicoli[int(t.da)], "rampino"):
					_spingi({"tipo": "rampino", "da": int(t.da), "w": int(w.id)})
				if t.get("fiamme", false):
					_accendi(w)
			_spingi({"tipo": "danno", "v": int(w.id), "motivo": "colpo"})

func _vedetta(gi: int, w: Dictionary) -> bool:
	if capo(gi) != "abigail":
		return false
	for n in adiacenti(int(w.pos)):
		for x in veicoli_in(n):
			if int(x.g) == gi and x.stato == "ok" and int(x.id) != int(w.id):
				return true
	return false

func _c_rampino(t: Dictionary) -> void:
	var v: Dictionary = s.veicoli[int(t.da)]
	var w: Dictionary = s.veicoli[int(t.w)]
	if v.stato == "elim" or w.stato == "elim" or not sul_tabellone(int(v.pos)) or not sul_tabellone(int(w.pos)):
		t.fatto = true
		return
	if t.has("risposta"):
		t.fatto = true
		if bool(t.risposta.si):
			var a := int(v.pos)
			var b := int(w.pos)
			_metti(v, b)
			_metti(w, a)
			_msg("Il rampino scambia di posto %s e %s." % [nome_v(v), nome_v(w)], "info", int(v.g))
		return
	_chiedi(t, "si_no", int(v.g), "Rampino: scambi di posto %s?" % prep("con", w), [{"si": true, "testo": "Sì, scambia"}, {"si": false, "testo": "No"}])

# ================================================================== comandi con scelte

func _c_elicottero(t: Dictionary) -> void:
	var gi := int(t.g)
	var g: Dictionary = s.giocatori[gi]
	if t.has("risposta"):
		var k := int(t.risposta.k)
		t.fatto = true
		g.elicottero = k
		eventi.append({"t": "elicottero", "g": gi, "k": k})
		_msg("L'elicottero di %s piomba sullo spazio %s." % [g.nome, _nome_spazio(k)], "info", gi)
		if t.get("spara", false):
			_spingi({"tipo": "sparo", "g": gi, "da": -1, "k": k})
		return
	var op := []
	for k in celle_visibili():
		if vuoto(k):
			op.append({"k": k, "testo": _nome_spazio(k)})
	if op.is_empty():
		t.fatto = true
		return
	_chiedi(t, "elicottero", gi, "Attacco aereo: dove fai atterrare l'elicottero?" + ("" if t.get("spara", false) else " (nel primo round non spara)"), op)

func _nome_spazio(k: int) -> String:
	return "tessera %d, corsia %d, spazio %d" % [ct(k) - int(s.base) + 1, cr(k) + 1, cc(k) + 1]

func _c_ripara(t: Dictionary) -> void:
	var gi := int(t.g)
	if t.has("risposta"):
		t.fatto = true
		var r: Dictionary = t.risposta
		if int(r.v) < 0:
			return
		var v: Dictionary = s.veicoli[int(r.v)]
		var d: Dictionary = v.danni[int(r.j)]
		v.danni.remove_at(int(r.j))
		if d.t != "lieve":
			s.sacco_danni.append(d.t)
			_mescola(s.sacco_danni)
		if str(d.get("carta", "")) != "":
			s.scarti_duraturi.append(d.carta)
		_msg("%s ripara %s (via %s)." % [s.giocatori[gi].nome, nome_v(v), Dati.DANNI[d.t].nome.to_lower()], "bene", gi)
		eventi.append({"t": "ripara", "v": int(v.id)})
		_controlla_ko(v)
		return
	var op := []
	for v in s.veicoli:
		if int(v.g) != gi or v.stato == "elim" or v.danni.is_empty():
			continue
		if ha_duraturo(v, "attrezzi"):
			var vicina := false
			for n in adiacenti(int(v.pos)):
				for x in veicoli_in(n):
					if int(x.g) == gi and x.stato != "elim":
						vicina = true
			if not vicina:
				continue
		for j in v.danni.size():
			var d: Dictionary = v.danni[j]
			var nome: String = Dati.DANNI[d.t].nome
			if str(d.get("carta", "")) != "":
				nome += " (" + Dati.DURATURI[d.carta].nome + ")"
			op.append({"v": int(v.id), "j": j, "testo": "%s: togli %s%s" % [Dati.NOMI_TAGLIE[v.taglia], nome, " - torna in gara" if v.stato == "ko" else ""]})
	if op.is_empty():
		t.fatto = true
		_msg("Non c'è niente da riparare.", "info", gi)
		return
	op.append({"v": -1, "j": -1, "testo": "Niente"})
	_chiedi(t, "ripara", gi, "Quale danno ripari?", op)

func _c_dolore(t: Dictionary) -> void:
	var gi := int(t.g)
	if t.has("risposta"):
		t.fatto = true
		var r: Dictionary = t.risposta
		if int(r.v) < 0:
			return
		var a: Dictionary = s.veicoli[int(r.v)]
		var b: Dictionary = s.veicoli[int(r.w)]
		var d: Dictionary = a.danni[int(r.j)]
		a.danni.remove_at(int(r.j))
		b.danni.append(d)
		_msg("Trasfusione di dolore: un danno passa %s %s." % [prep("da", a), prep("a", b)], "info", gi)
		eventi.append({"t": "ripara", "v": int(a.id)})
		_controlla_ko(a)
		_controlla_ko(b)
		return
	var op := []
	for a in s.veicoli:
		if int(a.g) != gi or a.stato == "elim":
			continue
		for j in a.danni.size():
			for b in s.veicoli:
				if int(b.g) == gi and b.stato == "ok" and int(b.id) != int(a.id):
					op.append({"v": int(a.id), "j": j, "w": int(b.id), "testo": "%s (%s) -> %s" % [Dati.NOMI_TAGLIE[a.taglia], Dati.DANNI[a.danni[j].t].nome, Dati.NOMI_TAGLIE[b.taglia]]})
	if op.is_empty():
		t.fatto = true
		return
	op.append({"v": -1, "testo": "Niente"})
	_chiedi(t, "dolore", gi, "Trasfusione di dolore: quale danno sposti?", op)

func _c_rattoppa(t: Dictionary) -> void:
	var gi := int(t.g)
	if t.has("risposta"):
		t.fatto = true
		var r: Dictionary = t.risposta
		if int(r.v) < 0 or s.mazzo_pot.is_empty():
			return
		var v: Dictionary = s.veicoli[int(r.v)]
		v.pot.erase(r.id)
		s.mazzo_pot.push_front(r.id)
		var nuovo: String = s.mazzo_pot.pop_back()
		v.pot.append(nuovo)
		_msg("Rattoppo: %s cambia %s con %s." % [nome_v(v), Dati.POTENZIAMENTI[r.id].nome, Dati.POTENZIAMENTI[nuovo].nome], "info", gi)
		return
	var op := []
	for v in s.veicoli:
		if int(v.g) == gi and v.stato != "elim":
			for c in v.pot:
				op.append({"v": int(v.id), "id": c, "testo": "%s: via %s" % [Dati.NOMI_TAGLIE[v.taglia], Dati.POTENZIAMENTI[c].nome]})
	if op.is_empty() or s.mazzo_pot.is_empty():
		t.fatto = true
		return
	op.append({"v": -1, "testo": "Niente"})
	_chiedi(t, "rattoppa", gi, "Rattoppo: quale potenziamento cambi?", op)

func _c_spettacolo(t: Dictionary) -> void:
	var gi := int(t.g)
	if t.has("risposta"):
		t.fatto = true
		if int(t.risposta.v) >= 0:
			_accendi(s.veicoli[int(t.risposta.v)])
		return
	var op := []
	for v in s.veicoli:
		if int(v.g) == gi and v.stato == "ok" and not v.fuoco:
			op.append({"v": int(v.id), "testo": "Dai fuoco all'auto %s" % Dati.NOMI_TAGLIE[v.taglia].to_lower()})
	if op.is_empty():
		t.fatto = true
		return
	op.append({"v": -1, "testo": "Nessuna"})
	_chiedi(t, "spettacolo", gi, "Si va in scena: quale auto incendi?", op)

# ================================================================== vista per i telefoni

## il tabellone in breve (per i telefoni): tessere, veicoli, elicotteri, pericoli
func tavolo() -> Dictionary:
	var vv := []
	for v in s.veicoli:
		if v.stato != "elim":
			vv.append([int(v.id), int(v.g), v.taglia, int(v.pos), v.stato, v.fuoco])
	var pp := {}
	for k in s.pericoli:
		pp[k] = s.pericoli[k].t if s.pericoli[k].su else ""
	var el := []
	for g in s.giocatori:
		el.append(int(g.elicottero))
	return {"tessere": s.tessere.slice(int(s.base)), "base": int(s.base), "veicoli": vv, "pericoli": pp, "fissi": s.get("fissi", {}),
		"elicotteri": el, "finale": int(s.finale), "colori": s.giocatori.map(func(g): return g.colore)}

## riassunto leggero dello stato (per i telefoni e il registro)
func vista(per: int = -1) -> Dictionary:
	var gg := []
	for g in s.giocatori:
		var vv := []
		for v in s.veicoli:
			if int(v.g) == int(g.i):
				vv.append({"id": int(v.id), "taglia": v.taglia, "stato": v.stato, "fuoco": v.fuoco, "mosso": v.mosso,
					"danni": v.danni.map(func(d): return {"t": d.t, "carta": d.get("carta", "")}), "pot": v.pot, "coste": int(v.coste)})
		gg.append({"i": int(g.i), "nome": g.nome, "colore": g.colore, "fuori": g.fuori, "capo": g.capo, "gettoni": int(g.gettoni),
			"dadi": g.dadi, "comando_usato": g.comando_usato, "turni": int(g.turni), "veicoli": vv})
	var a = null
	if s.attesa != null:
		a = s.attesa.duplicate(true)
	return {"round": int(s.round), "strada": int(s.strada), "di_turno": int(s.di_turno), "fase": s.fase, "vincitore": int(s.vincitore),
		"fine": s.fine_testo, "giocatori": gg, "attesa": a, "registro": s.storia.slice(max(0, s.storia.size() - 12))}
