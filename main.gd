extends Node3D

const Perso = preload("res://personnage.gd")
const NOMS = {"riz": "Riz", "arachide": "Arachide", "feuille": "Feuille", "poisson": "Poisson", "bissap": "Bissap"}
const COUTS = {"riz": 3000, "arachide": 3000, "feuille": 3000, "poisson": 7000, "bissap": 1500}
const TEINTES = {"riz": Color("f4f1e6"), "arachide": Color("b5651d"), "feuille": Color("2f6b2f"), "poisson": Color("d98b3a"), "bissap": Color("8e1238")}
const PLATS = [[["riz", "arachide"], 15000], [["riz", "feuille"], 15000], [["riz", "arachide", "poisson"], 28000], [["riz", "feuille", "poisson"], 28000], [["bissap"], 5000]]
const STATIONS = {"riz": -1.6, "arachide": -0.8, "feuille": 0.0, "poisson": 0.8, "bissap": 1.6, "achat": -2.5, "poubelle": 2.5}
const SAVE = "user://partie.json"

var money := 150000
var stock := {"riz": 0, "arachide": 0, "feuille": 0, "poisson": 0, "bissap": 3}
var cooked := 0
var cook := 0.0
var plate: Array = []
var clients: Array = []
var numero := 0
var attente := 1.0
var yaw := 0.0
var pitch := -0.4
var stick := Vector2.ZERO
var stick_id := -1
var stick_origin := Vector2.ZERO
var look_id := -1
var cible = null
var msg := "Achetez à gauche, cuisez le riz, puis servez."
var cam := Camera3D.new()
var plateau := Node3D.new()
var hud := Label.new()
var bouton := Button.new()
var contenus := {}
var etiquettes := {}

func _ready() -> void:
	charger()
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9ecbee")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.6)
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	box(Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("b5633b"))
	box(Vector3(60, 0.02, 3.5), Vector3(0, 0.01, -5), Color("44444c"))
	var murs = ["e9c46a", "2a9d8f", "e76f51", "8ab6d6", "e9ecef"]
	var noms = ["", "PHARMACIE", "CHEZ BINTA", "TÉLÉCENTRE", ""]
	for i in 5:
		var x := (i - 2) * 5.0
		box(Vector3(4.4, 3.5, 3), Vector3(x, 1.75, -9), Color(murs[i]))
		box(Vector3(4.7, 0.25, 3.3), Vector3(x, 3.6, -9), Color("8c2f1f"))
		box(Vector3(1, 2, 0.1), Vector3(x, 1, -7.48), Color("4a2f1b"))
		for d in [-1.4, 1.4]:
			box(Vector3(0.8, 0.8, 0.1), Vector3(x + d, 1.9, -7.48), Color("35506b"))
		texte(self, noms[i], Vector3(x, 3, -7.3))
	box(Vector3(4.2, 0.08, 0.85), Vector3(0, 0.86, 0), Color("c98b4b"))
	box(Vector3(4.2, 0.22, 0.04), Vector3(0, 0.71, 0.43), Color("ce1126"))
	box(Vector3(4.2, 0.14, 0.04), Vector3(0, 0.53, 0.43), Color("fcd116"))
	box(Vector3(4.2, 0.14, 0.04), Vector3(0, 0.39, 0.43), Color("009460"))
	for cle in STATIONS:
		var x: float = STATIONS[cle]
		if cle == "achat":
			box(Vector3(0.6, 1.0, 0.6), Vector3(x, 0.5, 0), Color("a8763e"))
		elif cle == "poubelle":
			cylindre(0.28, 1.0, Vector3(x, 0.5, 0), Color("4b5563"))
		else:
			cylindre(0.32, 0.17, Vector3(x, 0.98, 0), Color("9ca3af"))
			contenus[cle] = cylindre(0.27, 0.05, Vector3(x, 1.08, 0), TEINTES[cle])
		etiquettes[cle] = texte(self, "", Vector3(x, 1.38, 0))
	cam.position = Vector3(0, 1.6, 1.6)
	add_child(cam)
	cam.add_child(plateau)
	plateau.position = Vector3(0, -0.32, -0.65)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud.position = Vector2(20, 16)
	hud.add_theme_font_size_override("font_size", 28)
	hud.add_theme_constant_override("outline_size", 8)
	ui.add_child(hud)
	var viseur := Label.new()
	viseur.text = "•"
	viseur.add_theme_font_size_override("font_size", 36)
	viseur.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ui.add_child(viseur)
	bouton.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bouton.offset_left = -350
	bouton.offset_top = -150
	bouton.offset_right = -30
	bouton.offset_bottom = -30
	bouton.add_theme_font_size_override("font_size", 28)
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(agir)
	ui.add_child(bouton)

func box(size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return Perso.part(self, m, pos, c)

func cylindre(r: float, h: float, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	return Perso.part(self, m, pos, c)

func texte(parent: Node3D, value: String, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = value
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.outline_size = 10
	l.pixel_size = 0.003
	parent.add_child(l)
	return l

func nouveau() -> void:
	var libres = []
	for place in [-1.2, 0.0, 1.2]:
		if clients.all(func(c): return c.part or c.place != place):
			libres.append(place)
	if libres.is_empty():
		return
	numero += 1
	var p = Perso.new()
	add_child(p)
	p.build(Color.from_hsv(randf(), 0.7, 0.8), Color("5a3520").lerp(Color("9a623f"), randf()), numero % 2 == 0)
	p.position = Vector3(-8, 0, -1.1)
	var plat = PLATS.pick_random()
	if numero == 1:
		plat = PLATS[4]
	clients.append({"node": p, "place": libres[0], "plat": plat, "reste": 75.0, "part": false, "n": numero, "tag": texte(p, "", Vector3(0, 2.15, 0))})

func manque() -> String:
	var k := "riz"
	for x in stock:
		if stock[x] < stock[k]:
			k = x
	return k

func libelle() -> String:
	if cible is Dictionary:
		return "Servir le client %d" % cible.n
	if cible == "achat":
		return "Acheter 5 × %s\n%d GNF" % [NOMS[manque()], COUTS[manque()] * 5]
	if cible == "poubelle":
		return "Jeter l'assiette"
	if cible == "riz" and cooked == 0:
		return "Cuisson..." if cook > 0 else "Cuire le riz"
	return "Ajouter : " + NOMS[cible]

func agir() -> void:
	if cible == null:
		return
	if cible is Dictionary:
		var voulu: Array = cible.plat[0].duplicate()
		var mien: Array = plate.duplicate()
		voulu.sort()
		mien.sort()
		if voulu == mien:
			money += cible.plat[1]
			msg = "Merci ! +%d GNF" % cible.plat[1]
			cible.part = true
			cible.tag.text = ""
			cible = null
			plate.clear()
		else:
			msg = "Ce n'est pas sa commande."
	elif cible == "achat":
		var k := manque()
		if money >= COUTS[k] * 5:
			money -= COUTS[k] * 5
			stock[k] += 5
		elif cooked == 0:
			money += 60000
			msg = "Votre tante vous dépanne : +60 000 GNF."
	elif cible == "poubelle":
		plate.clear()
	elif cible == "riz" and cooked == 0:
		if stock.riz > 0 and cook <= 0.0:
			cook = 5.0
			msg = "Le riz cuit..."
	elif not (cible in plate):
		if cible == "riz":
			cooked -= 1
			plate.append(cible)
		elif stock[cible] > 0:
			stock[cible] -= 1
			plate.append(cible)
	dessiner()
	sauver()

func dessiner() -> void:
	for n in plateau.get_children():
		n.queue_free()
	if plate.is_empty():
		return
	var m := CylinderMesh.new()
	m.top_radius = 0.17
	m.bottom_radius = 0.13
	m.height = 0.02
	Perso.part(plateau, m, Vector3.ZERO, Color.WHITE)
	for i in plate.size():
		Perso.part(plateau, Perso.ball(0.05), Vector3((i - 1) * 0.07, 0.03, 0), TEINTES[plate[i]]).scale.y = 0.6

func regarder(rel: Vector2) -> void:
	yaw -= rel.x * 0.004
	pitch = clampf(pitch - rel.y * 0.004, -1.1, 0.5)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if bouton.visible and bouton.get_global_rect().has_point(e.position):
				agir()
			elif e.position.x < get_viewport().get_visible_rect().size.x * 0.4:
				stick_id = e.index
				stick_origin = e.position
			else:
				look_id = e.index
		elif e.index == stick_id:
			stick_id = -1
			stick = Vector2.ZERO
		elif e.index == look_id:
			look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			var d: Vector2 = e.position - stick_origin
			stick = (d / 70.0).limit_length()
		elif e.index == look_id:
			regarder(e.relative)
	elif e is InputEventMouseMotion and e.button_mask != 0:
		regarder(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E:
		agir()

func _process(delta: float) -> void:
	var v := stick
	v.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	v.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var move := Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw) * 2.0 * delta
	cam.position.x = clampf(cam.position.x + move.x, -3.0, 3.0)
	cam.position.z = clampf(cam.position.z + move.z, 0.8, 3.2)
	cam.rotation = Vector3(pitch, yaw, 0)
	if cook > 0.0:
		cook -= delta
		if cook <= 0.0:
			var n: int = mini(5, stock.riz)
			stock.riz -= n
			cooked += n
			msg = "Le riz est prêt !"
			sauver()
	attente -= delta
	if attente <= 0.0:
		nouveau()
		attente = 9.0
	for c in clients.duplicate():
		var p = c.node
		var but: float = 9.0 if c.part else c.place
		var ecart: float = but - p.position.x
		var marche := absf(ecart) > 0.01
		p.position.x = move_toward(p.position.x, but, 1.6 * delta)
		p.rotation.y = (PI / 2 if ecart > 0 else -PI / 2) if marche else 0.0
		p.animate(delta, marche)
		if not marche and not c.part:
			c.reste -= delta
			var liste = c.plat[0].map(func(k): return NOMS[k])
			c.tag.text = "%d : %s (%d s)" % [c.n, " + ".join(liste), c.reste]
			if c.reste <= 0.0:
				c.part = true
				c.tag.text = ""
		if c.part and p.position.x >= 8.9:
			p.queue_free()
			clients.erase(c)
	cible = null
	var meilleur := 0.95
	var avant := -cam.global_transform.basis.z
	for cle in STATIONS:
		var score: float = avant.dot(cam.position.direction_to(Vector3(STATIONS[cle], 1.05, 0)))
		if score > meilleur:
			meilleur = score
			cible = cle
	for c in clients:
		if not c.part:
			var score: float = avant.dot(cam.position.direction_to(c.node.position + Vector3(0, 1.45, 0)))
			if score > meilleur:
				meilleur = score
				cible = c
	for cle in contenus:
		contenus[cle].visible = (cooked if cle == "riz" else stock[cle]) > 0
	for cle in etiquettes:
		if cle == "achat":
			etiquettes[cle].text = "Achats"
		elif cle == "poubelle":
			etiquettes[cle].text = "Poubelle"
		else:
			etiquettes[cle].text = "%s %d" % [NOMS[cle], cooked if cle == "riz" else stock[cle]]
	hud.text = "%d GNF\n%s" % [money, msg]
	bouton.visible = cible != null
	if cible != null:
		bouton.text = libelle()

func sauver() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"money": money, "stock": stock, "cooked": cooked}))

func charger() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if d is Dictionary and d.has_all(["money", "stock", "cooked"]) and d.stock is Dictionary:
		money = int(d.money)
		cooked = int(d.cooked)
		for k in stock:
			stock[k] = int(d.stock.get(k, 0))
