class_name Mondo
extends Node3D
## Il tavolo in 3D: le tessere originali della strada, le auto del modulo (Doom Buggy, Avenger, Eliminator),
## gli elicotteri, i relitti, i gettoni dei pericoli. Telecamera che si sposta, ruota e zooma con mouse e dita.

signal cella_toccata(k: int)
signal cella_sopra(k: int)

const SCALA := 0.01
const PASSO_TESSERA := 1960.0
const Y0 := 235.0
const H_RIGA := 227.5

var m: Motore
var cam: Camera3D
var bersaglio := Vector3.ZERO
var imbardata := 0.0
var beccheggio := deg_to_rad(58.0)
var distanza := 26.0
var tessere := {}
var auto := {}
var elicotteri := {}
var gettoni := {}
var luci := []
var evidenzia := []
var evid_dati := {}
var traguardo: MeshInstance3D
var modelli := {}
var tex := {}
var tocchi := {}
var ultimo_pinch := 0.0
var ultimo_angolo := 0.0
var trascina := false
var ruota := false
var mosso_mouse := 0.0
var animazioni := 0
var sopra := -999
var segue := true
var _tw_cam: Tween

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.11, 0.08, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.58, 0.55)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.9
	env.environment = e
	add_child(env)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-58, -35, 0)
	sole.light_energy = 0.55
	sole.light_color = Color(1.0, 0.94, 0.86)
	sole.shadow_enabled = true
	add_child(sole)
	var riempi := DirectionalLight3D.new()
	riempi.rotation_degrees = Vector3(-35, 150, 0)
	riempi.light_energy = 0.2
	add_child(riempi)
	cam = Camera3D.new()
	cam.fov = 40
	cam.far = 400
	add_child(cam)
	# piano del tavolo (deserto scuro)
	var tavolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 400)
	tavolo.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.2, 0.14, 0.11)
	mt.roughness = 1.0
	tavolo.material_override = mt
	tavolo.position = Vector3(1500, -0.05, 0)
	add_child(tavolo)
	for k in ["piccola", "media", "grande", "elicottero", "relitto"]:
		modelli[k] = load("res://assets/modelli/%s.glb" % k)
	_aggiorna_cam()

# ------------------------------------------------------------------ coordinate

static func centro_px(r: int, c: int) -> Vector2:
	var x0 := 20.0 if r % 2 == 0 else 117.0
	return Vector2(x0 + 122.0 + 245.0 * c, Y0 + H_RIGA * r + H_RIGA / 2.0)

static func pos_cella(k: int) -> Vector3:
	var t := Motore.ct(k)
	var p := centro_px(Motore.cr(k), Motore.cc(k))
	return Vector3((t * PASSO_TESSERA + p.x) * SCALA, 0.0, (p.y - 800.0) * SCALA)

func pos_partenza(v: Dictionary) -> Vector3:
	var b := int(m.s.base)
	var gi := max(0, int(v.g))
	var i := Dati.TAGLIE.find(v.taglia)
	return Vector3(b * PASSO_TESSERA * SCALA - 1.6 - i * 2.0, 0.0, -6.5 + gi * 3.6 + (i % 2) * 0.9)

func posizione(v: Dictionary) -> Vector3:
	var k := int(v.pos)
	if k == Motore.PARTENZA:
		return pos_partenza(v)
	if k < 0:
		return Vector3(-500, -50, 0)
	return pos_cella(k)

func cella_da_punto(p: Vector3) -> int:
	if m == null:
		return -1
	var migliore := -1
	var dmin := 1.35
	for k in m.celle_visibili():
		var c := pos_cella(k)
		var d := Vector2(c.x - p.x, c.z - p.z).length()
		if d < dmin:
			dmin = d
			migliore = k
	# oltre la testa (uscita davanti)
	return migliore

# ------------------------------------------------------------------ texture e materiali

func texture(percorso: String) -> Texture2D:
	if not tex.has(percorso):
		tex[percorso] = load(percorso)
	return tex[percorso]

func _materiale_tessera(lato: String) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = texture("res://assets/tessere/%s.webp" % lato)
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mt.alpha_scissor_threshold = 0.5
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mt

# ------------------------------------------------------------------ sincronizzazione con lo stato

func imposta(motore: Motore) -> void:
	m = motore
	for n in tessere.values() + auto.values() + elicotteri.values() + gettoni.values():
		n.queue_free()
	tessere.clear()
	auto.clear()
	elicotteri.clear()
	gettoni.clear()
	sincronizza(true)

func sincronizza(sposta_cam := false) -> void:
	if m == null:
		return
	var b := int(m.s.base)
	var visibili := {}
	for t in range(b, m.testa() + 1):
		visibili[t] = true
		if not tessere.has(t) or tessere[t].get_meta("lato") != m.s.tessere[t]:
			if tessere.has(t):
				tessere[t].queue_free()
			var mi := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(21.0, 16.0)
			mi.mesh = pm
			mi.material_override = _materiale_tessera(m.s.tessere[t])
			mi.position = Vector3((t * PASSO_TESSERA + 1050.0) * SCALA, 0.002 * (t % 2), 0.0)
			mi.set_meta("lato", m.s.tessere[t])
			add_child(mi)
			tessere[t] = mi
	for t in tessere.keys():
		if not visibili.has(t):
			tessere[t].queue_free()
			tessere.erase(t)
	# traguardo
	if int(m.s.finale) >= 0:
		if traguardo == null:
			traguardo = MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(3.4, 17.0)
			traguardo.mesh = q
			var mt := StandardMaterial3D.new()
			mt.albedo_texture = texture("res://assets/img/traguardo_a.webp")
			mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			traguardo.material_override = mt
			traguardo.rotation_degrees = Vector3(-90, 0, 0)
			add_child(traguardo)
		traguardo.position = Vector3(((int(m.s.finale) + 1) * PASSO_TESSERA + 160.0) * SCALA, 0.01, 0.0)
		traguardo.visible = true
	elif traguardo != null:
		traguardo.visible = false
	# veicoli
	for v in m.s.veicoli:
		var id := int(v.id)
		if v.stato == "elim":
			if auto.has(id):
				auto[id].queue_free()
				auto.erase(id)
			continue
		if not auto.has(id):
			auto[id] = _crea_auto(v)
			add_child(auto[id])
		var n: Node3D = auto[id]
		if not n.has_meta("anim"):
			n.position = posizione(v)
		_stile_auto(n, v)
	# impilati (durante uno scontro): uno sopra l'altro
	var per_cella := {}
	for v in m.s.veicoli:
		if v.stato != "elim" and int(v.pos) >= 0:
			per_cella[int(v.pos)] = per_cella.get(int(v.pos), []) + [v]
	for k in per_cella:
		var l: Array = per_cella[k]
		if l.size() > 1:
			l.sort_custom(func(a, c): return int(a.alto) < int(c.alto))
			for i in l.size():
				if auto.has(int(l[i].id)) and not auto[int(l[i].id)].has_meta("anim"):
					auto[int(l[i].id)].position.y = i * 0.75
	# elicotteri
	for g in m.s.giocatori:
		var gi := int(g.i)
		var k := int(g.elicottero)
		if k < 0:
			if elicotteri.has(gi):
				elicotteri[gi].visible = false
			continue
		if not elicotteri.has(gi):
			elicotteri[gi] = _crea_elicottero(g)
			add_child(elicotteri[gi])
		elicotteri[gi].visible = true
		if not elicotteri[gi].has_meta("anim"):
			elicotteri[gi].position = pos_cella(k)
	# gettoni dei pericoli (coperti o scoperti) e quelli rimasti come terreno
	var visti := {}
	for kk in m.s.pericoli:
		var k := int(kk)
		var p: Dictionary = m.s.pericoli[kk]
		var chiave := "%d|%s|%s" % [k, p.t, str(p.su)]
		visti[chiave] = true
		if not gettoni.has(chiave):
			gettoni[chiave] = _crea_gettone(k, p.t if p.su else "")
			add_child(gettoni[chiave])
	for kk in m.s.get("fissi", {}):
		var k := int(kk)
		var chiave := "%d|fisso|%s" % [k, m.s.fissi[kk]]
		visti[chiave] = true
		if not gettoni.has(chiave):
			gettoni[chiave] = _crea_gettone(k, m.s.fissi[kk], true)
			add_child(gettoni[chiave])
	for c in gettoni.keys():
		if not visti.has(c):
			gettoni[c].queue_free()
			gettoni.erase(c)
	if sposta_cam or segue:
		centra(not sposta_cam)

func centra(morbido := true) -> void:
	if m == null:
		return
	var b := int(m.s.base)
	# segue il gruppo: fra la media delle auto e il centro delle tessere
	var x := ((b + 1) * PASSO_TESSERA + 1050.0) * SCALA
	var somma := 0.0
	var n := 0
	for v in m.s.veicoli:
		if v.stato != "elim" and int(v.pos) >= 0:
			somma += pos_cella(int(v.pos)).x
			n += 1
	if n > 0:
		x = lerp(x, somma / n, 0.35)
	else:
		x = (b * PASSO_TESSERA + 900.0) * SCALA
	var dest := Vector3(x + distanza * 0.12, 0, 1.2)
	if morbido:
		if _tw_cam and _tw_cam.is_valid():
			_tw_cam.kill()
		_tw_cam = create_tween()
		_tw_cam.tween_property(self, "bersaglio", dest, 0.6).set_trans(Tween.TRANS_SINE)
	else:
		bersaglio = dest
		_aggiorna_cam()

func centra_su(k: int) -> void:
	if k < 0:
		return
	var p := pos_cella(k)
	var dest := Vector3(p.x + 3.0 + distanza * 0.08, 0, p.z * 0.5 + 1.0)
	if _tw_cam and _tw_cam.is_valid():
		_tw_cam.kill()
	_tw_cam = create_tween()
	_tw_cam.tween_property(self, "bersaglio", dest, 0.45).set_trans(Tween.TRANS_SINE)

func _crea_auto(v: Dictionary) -> Node3D:
	var radice := Node3D.new()
	var nome: String = {"S": "piccola", "M": "media", "L": "grande"}[v.taglia]
	if int(v.g) < 0:
		nome = "relitto"
	var sc: Node3D = modelli[nome].instantiate()
	radice.add_child(sc)
	# il modello è a Z in su: lo si mette in piedi e lo si orienta lungo la strada (+X)
	var aabb := _aabb(sc)
	var lungo := maxf(aabb.size.x, aabb.size.z)
	var s := 1.75 / lungo
	if nome == "relitto":
		s = 1.7 / lungo
	sc.scale = Vector3.ONE * s
	if aabb.size.z > aabb.size.x:
		radice.set_meta("ruota_base", 90.0)
	else:
		radice.set_meta("ruota_base", 0.0)
	var c := aabb.get_center()
	sc.position = Vector3(-c.x * s, -aabb.position.y * s, -c.z * s)
	var perno := Node3D.new()
	radice.remove_child(sc)
	perno.add_child(sc)
	radice.add_child(perno)
	radice.set_meta("perno", perno)
	perno.rotation_degrees.y = radice.get_meta("ruota_base") + Dati.ROTAZIONE_MODELLO.get(nome, 0.0)
	var col: Color = Dati.RGB[m.s.giocatori[int(v.g)].colore] if int(v.g) >= 0 else Color(0.25, 0.22, 0.2)
	for mi in _mesh(sc):
		for i in mi.mesh.get_surface_count():
			var mt := StandardMaterial3D.new()
			var nm := str(mi.name).to_lower() + str(mi.get_parent().name).to_lower()
			if "colore" in nm:
				mt.albedo_color = col
				mt.roughness = 0.55
				mt.metallic = 0.25
			else:
				mt.albedo_color = Color(0.16, 0.15, 0.17)
				mt.roughness = 0.7
				mt.metallic = 0.3
			mi.set_surface_override_material(i, mt)
	# alone del colore della squadra sotto l'auto
	if int(v.g) >= 0:
		var alone := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.95
		cy.bottom_radius = 0.95
		cy.height = 0.02
		alone.mesh = cy
		var ma := StandardMaterial3D.new()
		ma.albedo_color = Color(col.r, col.g, col.b, 0.55)
		ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		alone.material_override = ma
		alone.position.y = 0.02
		radice.add_child(alone)
		radice.set_meta("alone", alone)
	# fuoco
	var f := CPUParticles3D.new()
	f.amount = 26
	f.lifetime = 0.7
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.35
	f.direction = Vector3.UP
	f.spread = 18
	f.initial_velocity_min = 0.8
	f.initial_velocity_max = 1.6
	f.gravity = Vector3(0, 1.2, 0)
	f.scale_amount_min = 0.15
	f.scale_amount_max = 0.3
	var fm := SphereMesh.new()
	fm.radius = 0.5
	fm.height = 1.0
	var fmt := StandardMaterial3D.new()
	fmt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmt.albedo_color = Color(1.0, 0.45, 0.08)
	fmt.vertex_color_use_as_albedo = true
	fm.material = fmt
	f.mesh = fm
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.3))
	grad.set_color(1, Color(0.8, 0.1, 0.0, 0.0))
	f.color_ramp = grad
	f.position.y = 0.6
	f.emitting = false
	f.visible = false
	radice.add_child(f)
	radice.set_meta("fuoco", f)
	return radice

func _stile_auto(n: Node3D, v: Dictionary) -> void:
	var perno: Node3D = n.get_meta("perno")
	var base: float = n.get_meta("ruota_base") + Dati.ROTAZIONE_MODELLO.get({"S": "piccola", "M": "media", "L": "grande"}[v.taglia] if int(v.g) >= 0 else "relitto", 0.0)
	# fuori uso: girata all'indietro
	perno.rotation_degrees.y = base + (180.0 if v.stato == "ko" and int(v.g) >= 0 else 0.0)
	var f: CPUParticles3D = n.get_meta("fuoco")
	f.visible = v.fuoco
	f.emitting = v.fuoco
	if n.has_meta("alone"):
		var a: MeshInstance3D = n.get_meta("alone")
		var mt: StandardMaterial3D = a.material_override
		mt.albedo_color.a = 0.22 if v.stato == "ko" else 0.6

func _crea_elicottero(g: Dictionary) -> Node3D:
	var radice := Node3D.new()
	var sc: Node3D = modelli["elicottero"].instantiate()
	var aabb := _aabb(sc)
	var s := 3.2 / maxf(aabb.size.x, aabb.size.z)
	sc.scale = Vector3.ONE * s
	var c := aabb.get_center()
	sc.position = Vector3(-c.x * s, -aabb.position.y * s, -c.z * s)
	radice.add_child(sc)
	var col: Color = Dati.RGB[g.colore]
	for mi in _mesh(sc):
		for i in mi.mesh.get_surface_count():
			var mt := StandardMaterial3D.new()
			var nm := str(mi.name).to_lower() + str(mi.get_parent().name).to_lower()
			mt.albedo_color = col if "colore" in nm else Color(0.15, 0.15, 0.17)
			mt.roughness = 0.6
			mi.set_surface_override_material(i, mt)
			if "nero" in nm:
				radice.set_meta("elica", mi)
	# ombra a terra
	var ombra := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.0
	cy.bottom_radius = 1.0
	cy.height = 0.02
	ombra.mesh = cy
	var mo := StandardMaterial3D.new()
	mo.albedo_color = Color(col.r, col.g, col.b, 0.5)
	mo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ombra.material_override = mo
	ombra.position.y = 0.02
	radice.add_child(ombra)
	return radice

func _crea_gettone(k: int, tipo: String, fisso := false) -> Node3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.3, 1.95)
	mi.mesh = q
	var mt := StandardMaterial3D.new()
	var img := "res://assets/carte/pericolo_retro.webp" if tipo == "" else "res://assets/carte/pericolo_%s.webp" % tipo
	mt.albedo_texture = texture(img)
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mt.alpha_scissor_threshold = 0.4
	mi.material_override = mt
	mi.rotation_degrees = Vector3(-90, 0, 0)
	mi.position = pos_cella(k) + Vector3(0, 0.012, 0)
	if fisso:
		mt.albedo_color = Color(1, 1, 1, 1)
	return mi

func _aabb(n: Node3D) -> AABB:
	var tot := AABB()
	var primo := true
	for mi in _mesh(n):
		var a: AABB = mi.mesh.get_aabb()
		var tr := Transform3D()
		var p: Node = mi
		var lista := []
		while p != null and p != n.get_parent():
			if p is Node3D:
				lista.append(p)
			p = p.get_parent()
		for i in range(lista.size() - 1, -1, -1):
			tr = tr * lista[i].transform
		a = tr * a
		if primo:
			tot = a
			primo = false
		else:
			tot = tot.merge(a)
	return tot

func _mesh(n: Node) -> Array:
	var l := []
	if n is MeshInstance3D:
		l.append(n)
	for c in n.get_children():
		l += _mesh(c)
	return l

# ------------------------------------------------------------------ animazioni

func anima_muovi(id: int, da: int, a: int, durata := 0.22) -> void:
	if not auto.has(id):
		return
	var n: Node3D = auto[id]
	var v: Dictionary = m.s.veicoli[id]
	var p0 := n.position
	var p1: Vector3 = pos_cella(a) if a >= 0 else (pos_partenza(v) if a == Motore.PARTENZA else p0 + Vector3(0, -3, 0))
	n.set_meta("anim", true)
	animazioni += 1
	var tw := create_tween()
	var salto := 0.35 if da >= 0 and a >= 0 and absf(p1.x - p0.x) > 3.0 else 0.0
	tw.tween_method(func(t: float):
		n.position = p0.lerp(p1, t) + Vector3(0, sin(t * PI) * (0.25 + salto * 6.0), 0), 0.0, 1.0, durata).set_trans(Tween.TRANS_SINE)
	tw.finished.connect(func():
		n.remove_meta("anim")
		animazioni -= 1)

func anima_elicottero(g: int, k: int) -> void:
	if not elicotteri.has(g):
		return
	var n: Node3D = elicotteri[g]
	if k < 0:
		n.visible = false
		return
	n.visible = true
	n.set_meta("anim", true)
	var p1 := pos_cella(k)
	var p0 := p1 + Vector3(-6, 8, 0)
	n.position = p0
	var tw := create_tween()
	tw.tween_property(n, "position", p1, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func(): n.remove_meta("anim"))

func botto(k: int, colore := Color(1.0, 0.6, 0.15)) -> void:
	if k < 0:
		return
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.amount = 40
	f.lifetime = 0.7
	f.explosiveness = 0.95
	f.direction = Vector3.UP
	f.spread = 75
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 5.0
	f.gravity = Vector3(0, -6, 0)
	f.scale_amount_min = 0.12
	f.scale_amount_max = 0.3
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = colore
	sm.material = mt
	f.mesh = sm
	f.position = pos_cella(k) + Vector3(0, 0.6, 0)
	add_child(f)
	f.emitting = true
	get_tree().create_timer(1.5).timeout.connect(f.queue_free)

func colpo(da: Vector3, a: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.05
	cy.bottom_radius = 0.05
	cy.height = 1.0
	mi.mesh = cy
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1.0, 0.9, 0.4)
	mi.material_override = mt
	add_child(mi)
	var p0 := da + Vector3(0, 0.8, 0)
	var p1 := a + Vector3(0, 0.7, 0)
	var dir := p1 - p0
	mi.position = (p0 + p1) / 2.0
	mi.scale = Vector3(1, dir.length(), 1)
	if dir.length() > 0.01:
		mi.basis = Basis(Quaternion(Vector3.UP, dir.normalized())) * Basis.from_scale(Vector3(1, dir.length(), 1))
	var tw := create_tween()
	tw.tween_property(mt, "albedo_color:a", 0.0, 0.45)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tw.finished.connect(mi.queue_free)

# ------------------------------------------------------------------ spazi evidenziati

func _mesh_cella() -> ArrayMesh:
	var pts := [Vector2(-122, -110), Vector2(98, -110), Vector2(124, 0), Vector2(98, 110), Vector2(-122, 110), Vector2(-96, 0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3.ZERO
	for i in pts.size():
		var a: Vector2 = pts[i] * SCALA
		var b: Vector2 = pts[(i + 1) % pts.size()] * SCALA
		st.add_vertex(c)
		st.add_vertex(Vector3(b.x, 0, b.y))
		st.add_vertex(Vector3(a.x, 0, a.y))
	return st.commit()

var _mc: ArrayMesh

func mostra_spazi(lista: Array) -> void:
	## lista: [{k, colore, testo}]
	togli_spazi()
	if _mc == null:
		_mc = _mesh_cella()
	for e in lista:
		var k := int(e.k)
		if k < 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = _mc
		var mt := StandardMaterial3D.new()
		var col: Color = e.get("colore", Color(0.2, 1.0, 0.4))
		mt.albedo_color = Color(col.r, col.g, col.b, 0.42)
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mt
		var p := pos_cella(k)
		mi.position = p + Vector3(0, 0.03, 0)
		add_child(mi)
		evidenzia.append(mi)
		evid_dati[k] = e
		var tw := mi.create_tween().set_loops()
		tw.tween_property(mt, "albedo_color:a", 0.2, 0.6)
		tw.tween_property(mt, "albedo_color:a", 0.45, 0.6)

func togli_spazi() -> void:
	for n in evidenzia:
		n.queue_free()
	evidenzia.clear()
	evid_dati.clear()

# ------------------------------------------------------------------ telecamera

func _aggiorna_cam() -> void:
	var dir := Vector3(cos(beccheggio) * sin(imbardata), sin(beccheggio), cos(beccheggio) * cos(imbardata))
	cam.position = bersaglio + dir * distanza
	cam.look_at(bersaglio, Vector3.UP)

func _process(delta: float) -> void:
	_aggiorna_cam()
	for e in elicotteri.values():
		if e.has_meta("elica"):
			var el: Node3D = e.get_meta("elica")
			el.rotate_object_local(Vector3(0, 0, 1), delta * 14.0)

func vista_iniziale() -> void:
	imbardata = 0.0
	beccheggio = deg_to_rad(58.0)
	distanza = 30.0
	centra(false)

func zoom(f: float) -> void:
	distanza = clampf(distanza * f, 6.0, 80.0)

func _punto_terra(pos: Vector2) -> Vector3:
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	if absf(d.y) < 0.0001:
		return Vector3.ZERO
	var t := -o.y / d.y
	return o + d * t

func _pan(rel: Vector2) -> void:
	var f := distanza * 0.0016
	var destra := Vector3(cos(imbardata), 0, -sin(imbardata))
	var avanti := Vector3(-sin(imbardata), 0, -cos(imbardata))
	bersaglio -= destra * rel.x * f
	bersaglio -= avanti * rel.y * f
	segue = false

func gestisci_input(ev: InputEvent) -> bool:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			tocchi[ev.index] = ev.position
			mosso_mouse = 0.0
			if tocchi.size() == 2:
				var p: Array = tocchi.values()
				ultimo_pinch = (p[0] - p[1]).length()
				ultimo_angolo = (p[1] - p[0]).angle()
		else:
			if tocchi.size() == 1 and mosso_mouse < 12.0:
				_tocca(ev.position)
			tocchi.erase(ev.index)
		return true
	if ev is InputEventScreenDrag:
		tocchi[ev.index] = ev.position
		mosso_mouse += ev.relative.length()
		if tocchi.size() == 1:
			_pan(ev.relative)
		elif tocchi.size() == 2:
			var p: Array = tocchi.values()
			var d: float = (p[0] - p[1]).length()
			var ang: float = (p[1] - p[0]).angle()
			if ultimo_pinch > 0:
				zoom(ultimo_pinch / maxf(1.0, d))
			imbardata -= wrapf(ang - ultimo_angolo, -PI, PI)
			ultimo_pinch = d
			ultimo_angolo = ang
			segue = false
		return true
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			zoom(0.9)
			return true
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			zoom(1.11)
			return true
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				trascina = true
				mosso_mouse = 0.0
			else:
				if trascina and mosso_mouse < 6.0 and tocchi.is_empty():
					_tocca(ev.position)
				trascina = false
			return true
		if ev.button_index == MOUSE_BUTTON_RIGHT or ev.button_index == MOUSE_BUTTON_MIDDLE:
			ruota = ev.pressed
			return true
	if ev is InputEventMouseMotion:
		if not tocchi.is_empty():
			return false
		if trascina:
			mosso_mouse += ev.relative.length()
			if mosso_mouse > 6.0:
				_pan(ev.relative)
			return true
		if ruota:
			imbardata -= ev.relative.x * 0.006
			beccheggio = clampf(beccheggio + ev.relative.y * 0.005, deg_to_rad(20), deg_to_rad(88))
			segue = false
			return true
		var k := cella_da_punto(_punto_terra(ev.position))
		if k != sopra:
			sopra = k
			cella_sopra.emit(k)
	if ev is InputEventMagnifyGesture:
		zoom(1.0 / ev.factor)
		return true
	if ev is InputEventPanGesture:
		zoom(1.0 + ev.delta.y * 0.05)
		return true
	return false

func _tocca(pos: Vector2) -> void:
	var k := cella_da_punto(_punto_terra(pos))
	if k >= 0:
		cella_toccata.emit(k)
