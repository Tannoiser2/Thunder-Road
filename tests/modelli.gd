extends SceneTree
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var w := Node3D.new()
	root.add_child(w)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(0, 6, 9)
	cam.look_at(Vector3(0, 0, 0))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, -30, 0)
	w.add_child(l)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.3, 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.6)
	env.environment = e
	w.add_child(env)
	var x := -6.0
	for n in ["piccola", "media", "grande", "elicottero", "relitto"]:
		var sc: Node3D = load("res://assets/modelli/%s.glb" % n).instantiate()
		w.add_child(sc)
		sc.scale = Vector3.ONE * 0.07
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			var mt := StandardMaterial3D.new()
			mt.cull_mode = BaseMaterial3D.CULL_DISABLED
			mt.albedo_color = Color(0.8, 0.4, 0.2) if "colore" in str(mi.name) else Color(0.2, 0.2, 0.22)
			mi.material_override = mt
		sc.position = Vector3(x, 0, 0)
		x += 3.0
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png("/tmp/modelli.png")
	quit()
