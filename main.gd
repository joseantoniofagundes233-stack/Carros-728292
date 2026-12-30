extends Node3D

const N := 240
const LARGURA := 7.0
var pts: Array[Vector3] = []
var carro: Node3D
var cam: Camera3D
var hud: Label
var rodas: Array[Node3D] = []
var dedos := {}
var vel := 0.0
var dire := 0.0
var idx := 0
var volta := 1
var meio := false
var tempo := 0.0
var melhor := 0.0

func _ready():
	for i in N:
		var a := TAU * i / N
		var r := 220.0 + 50.0 * sin(3 * a) + 25.0 * cos(5 * a)
		pts.append(Vector3(cos(a) * r, 0, sin(a) * r))
	ambiente()
	pista()
	arvores()
	criar_carro()
	cam = Camera3D.new()
	cam.far = 900
	add_child(cam)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Label.new()
	hud.position = Vector2(40, 30)
	hud.add_theme_font_size_override("font_size", 36)
	hud.add_theme_constant_override("outline_size", 8)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	ui.add_child(hud)
	var t := pts[1] - pts[0]
	dire = atan2(-t.x, -t.z)
	carro.position = pts[0]
	carro.rotation.y = dire
	cam.position = pts[0] + carro.basis.z * 7 + Vector3.UP * 2.6

func ambiente():
	var sm := ShaderMaterial.new()
	sm.shader = load("res://sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_hdr_threshold = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.75, 0.62, 0.52)
	e.fog_density = 0.0018
	e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-22, 40, 0)
	sol.light_color = Color(1.0, 0.86, 0.66)
	sol.light_energy = 1.6
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 90
	add_child(sol)

func mat(cor: Color, rug := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rug
	m.metallic = metal
	return m

func ruido(m: StandardMaterial3D, escala: float, forca: float):
	var fn := FastNoiseLite.new()
	fn.frequency = 0.08
	var tx := NoiseTexture2D.new()
	tx.noise = fn
	tx.seamless = true
	tx.as_normal_map = true
	tx.bump_strength = 4.0
	m.normal_enabled = true
	m.normal_texture = tx
	m.normal_scale = forca
	m.uv1_scale = Vector3(escala, escala, 1)

func pbr(m: StandardMaterial3D, nome: String, escala: Vector3):
	if not ResourceLoader.exists("res://" + nome + "_cor.jpg"):
		return
	m.albedo_color = Color.WHITE
	m.albedo_texture = load("res://" + nome + "_cor.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://" + nome + "_normal.jpg")
	m.normal_scale = 1.0
	m.roughness = 1.0
	m.roughness_texture = load("res://" + nome + "_rug.jpg")
	m.uv1_scale = escala
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func faixa(de: float, ate: float, y: float, m: Material, zebra := false):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dist := 0.0
	for i in N:
		var j := (i + 1) % N
		var a := pts[i]
		var b := pts[j]
		var ra := (pts[(i + 1) % N] - pts[(i - 1 + N) % N]).normalized().cross(Vector3.UP)
		var rb := (pts[(j + 1) % N] - pts[i]).normalized().cross(Vector3.UP)
		var fim := dist + a.distance_to(b)
		var q := [a + ra * de, b + rb * de, b + rb * ate, a + ra * ate]
		var uv := [Vector2(0, dist / 8), Vector2(0, fim / 8), Vector2(1, fim / 8), Vector2(1, dist / 8)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.7, 0.03, 0.02) if zebra and i % 2 == 0 else Color.WHITE)
			st.set_uv(uv[k])
			st.add_vertex(q[k] + Vector3.UP * y)
		dist = fim
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func pista():
	var asfalto := mat(Color(0.055, 0.055, 0.062), 0.42)
	ruido(asfalto, 4.0, 0.6)
	pbr(asfalto, "asfalto", Vector3(5, 3, 1))
	faixa(-LARGURA, LARGURA, 0.02, asfalto)
	var branco := mat(Color(0.8, 0.8, 0.75), 0.5)
	faixa(-6.6, -6.3, 0.03, branco)
	faixa(6.3, 6.6, 0.03, branco)
	var z := mat(Color.WHITE, 0.5)
	z.vertex_color_use_as_albedo = true
	faixa(-8.4, -LARGURA, 0.04, z, true)
	faixa(LARGURA, 8.4, 0.04, z, true)
	var grama := mat(Color(0.09, 0.16, 0.04), 0.95)
	ruido(grama, 180.0, 1.0)
	pbr(grama, "grama", Vector3(180, 180, 1))
	var p := PlaneMesh.new()
	p.size = Vector2(900, 900)
	var g := MeshInstance3D.new()
	g.mesh = p
	g.material_override = grama
	add_child(g)

func cone(raio: float, alt: float, lados: int, cor: Color) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = raio
	c.height = alt
	c.radial_segments = lados
	c.rings = 1
	c.material = mat(cor, 0.95)
	return c

func lote(malha: Mesh, lista: Array, centro: Vector3, y: float, ini: float, fim: float, sombra: bool):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		var t: Transform3D = lista[i]
		var s := t.basis.get_scale().y
		mm.set_instance_transform(i, Transform3D(t.basis, t.origin - centro + Vector3.UP * y * s))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = centro
	n.visibility_range_begin = ini
	n.visibility_range_end = fim
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func arvores():
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var verde := Color(0.04, 0.11, 0.035)
	var tronco := cone(0.35, 3.0, 6, Color(0.12, 0.07, 0.04))
	var copa := cone(2.2, 4.5, 12, verde)
	var topo := cone(1.6, 3.5, 12, verde.lightened(0.06))
	var longe := cone(2.1, 7.0, 4, verde)
	for s in 16:
		var lista := []
		var centro := pts[s * 15 + 7]
		for k in 80:
			var i := s * 15 + rng.randi_range(0, 14)
			var lado := (pts[(i + 1) % N] - pts[i]).normalized().cross(Vector3.UP)
			var p := pts[i] + lado * rng.randf_range(13, 55) * (1 if rng.randf() < 0.5 else -1)
			var e := rng.randf_range(0.7, 1.5)
			lista.append(Transform3D(Basis().scaled(Vector3(e, e, e)), p))
		lote(tronco, lista, centro, 1.5, 0, 150, false)
		lote(copa, lista, centro, 4.0, 0, 150, true)
		lote(topo, lista, centro, 6.0, 0, 150, false)
		lote(longe, lista, centro, 4.0, 150, 600, false)

func peca(malha: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.position = pos
	mi.material_override = m
	carro.add_child(mi)
	return mi

func caixa(tam: Vector3, pos: Vector3, m: Material):
	var b := BoxMesh.new()
	b.size = tam
	peca(b, pos, m)

func criar_carro():
	carro = Node3D.new()
	add_child(carro)
	if ResourceLoader.exists("res://carro.glb"):
		carregar_modelo()
		return
	var tinta := mat(Color(0.55, 0.01, 0.01), 0.22, 0.75)
	tinta.clearcoat_enabled = true
	tinta.clearcoat_roughness = 0.05
	var preto := mat(Color(0.015, 0.015, 0.018), 0.6)
	var vidro := mat(Color(0.02, 0.03, 0.05), 0.03, 0.9)
	var luz := mat(Color.RED)
	luz.emission_enabled = true
	luz.emission = Color(1, 0.02, 0.0)
	luz.emission_energy_multiplier = 3.0
	var corpo := CapsuleMesh.new()
	corpo.radius = 0.5
	corpo.height = 4.4
	var c := peca(corpo, Vector3(0, 0.62, 0), tinta)
	c.rotation.x = PI / 2
	c.scale = Vector3(1.9, 1, 0.75)
	var cabine := SphereMesh.new()
	cabine.radius = 0.8
	cabine.height = 1.6
	peca(cabine, Vector3(0, 0.82, 0.25), vidro).scale = Vector3(0.95, 0.65, 1.45)
	caixa(Vector3(1.9, 0.18, 4.1), Vector3(0, 0.36, 0), preto)
	caixa(Vector3(1.9, 0.07, 0.4), Vector3(0, 1.15, 2.0), preto)
	for x in [-0.6, 0.6]:
		caixa(Vector3(0.08, 0.35, 0.15), Vector3(x, 0.95, 2.0), preto)
		caixa(Vector3(0.45, 0.09, 0.06), Vector3(x, 0.68, 2.19), luz)
	for x in [-0.95, 0.95]:
		for z in [-1.4, 1.4]:
			var roda := Node3D.new()
			roda.position = Vector3(x, 0.38, z)
			carro.add_child(roda)
			rodas.append(roda)
			for d in [[0.38, 0.32, preto], [0.23, 0.34, mat(Color(0.7, 0.7, 0.72), 0.2, 1.0)]]:
				var cil := CylinderMesh.new()
				cil.top_radius = d[0]
				cil.bottom_radius = d[0]
				cil.height = d[1]
				cil.radial_segments = 20
				var mi := MeshInstance3D.new()
				mi.mesh = cil
				mi.material_override = d[2]
				mi.rotation.z = PI / 2
				roda.add_child(mi)
			var raio := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.36, 0.4, 0.07)
			raio.mesh = b
			raio.material_override = preto
			roda.add_child(raio)

func caixa_total(n: Node, t: Transform3D, lista: Array):
	if n is Node3D:
		t = t * n.transform
	if n is MeshInstance3D:
		lista.append(t * n.get_aabb())
	for f in n.get_children():
		caixa_total(f, t, lista)

func carregar_modelo():
	var modelo: Node3D = load("res://carro.glb").instantiate()
	var lista := []
	caixa_total(modelo, Transform3D.IDENTITY, lista)
	var total: AABB = lista[0]
	for b in lista:
		total = total.merge(b)
	var e := 4.4 / maxf(total.size.x, total.size.z)
	var meio_base := total.get_center()
	meio_base.y = total.position.y
	var base := Node3D.new()
	base.scale = Vector3(e, e, e)
	base.rotation.y = PI if total.size.z >= total.size.x else PI / 2
	carro.add_child(base)
	modelo.position -= meio_base
	base.add_child(modelo)

func _input(ev):
	if ev is InputEventScreenTouch:
		if ev.pressed:
			dedos[ev.index] = ev.position
		else:
			dedos.erase(ev.index)
	elif ev is InputEventScreenDrag:
		dedos[ev.index] = ev.position

func _physics_process(dt):
	var tela := get_viewport().get_visible_rect().size
	var giro := Input.get_axis("ui_right", "ui_left")
	var acel := Input.is_action_pressed("ui_up")
	var freio := Input.is_action_pressed("ui_down")
	for p in dedos.values():
		if p.x < tela.x * 0.2:
			giro = 1.0
		elif p.x < tela.x * 0.4:
			giro = -1.0
		elif p.x > tela.x * 0.8:
			acel = true
		elif p.x > tela.x * 0.6:
			freio = true
	for k in range(-6, 7):
		var i := (idx + k + N) % N
		if carro.position.distance_squared_to(pts[i]) < carro.position.distance_squared_to(pts[idx]):
			if idx > N - 20 and i < 20 and meio:
				if melhor == 0.0 or tempo < melhor:
					melhor = tempo
				volta += 1
				tempo = 0.0
				meio = false
			idx = i
	if idx > N / 2 - 10 and idx < N / 2 + 10:
		meio = true
	var fora := carro.position.distance_to(pts[idx]) > 10.0
	if acel:
		vel += 18.0 * (1.0 - vel / 80.0) * dt
	if freio:
		vel -= 35.0 * dt
	vel -= (1.5 + vel * (0.6 if fora else 0.04)) * dt
	vel = clampf(vel, 0.0, 80.0)
	dire += giro * 1.7 * clampf(vel / 12.0, 0.0, 1.0) / (1.0 + vel / 55.0) * dt
	carro.rotation.y = dire
	carro.rotation.z = lerpf(carro.rotation.z, -giro * vel * 0.0008, 6 * dt)
	carro.position += Vector3(-sin(dire), 0, -cos(dire)) * vel * dt
	for r in rodas:
		r.rotate_x(-vel / 0.38 * dt)
	tempo += dt
	var alvo := carro.position + Vector3(sin(dire), 0, cos(dire)) * 7.0 + Vector3.UP * 2.6
	cam.position = cam.position.lerp(alvo, 1.0 - exp(-10.0 * dt))
	cam.look_at(carro.position + Vector3.UP)
	cam.fov = 65 + vel * 0.25
	hud.text = "%d km/h   Volta %d   %.1fs   Melhor %.1fs\n◀ ▶ à esquerda  |  FREIO e ACELERA à direita   FPS %d" % [vel * 3.6, volta, tempo, melhor, Engine.get_frames_per_second()]
