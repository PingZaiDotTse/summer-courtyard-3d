class_name Vehicles3D
extends Node3D

var scooter_root: Node3D
var scooter_headlight: SpotLight3D
var scooter_wheels: Array[MeshInstance3D] = []
var scooter_speed: float = 0.0

var boat_root: Node3D
var boat_oar: Node3D
var boat_speed: float = 0.0
var _bob_time: float = 0.0

const SCOOTER_HOME_POS := Vector3(2.8, 0.0, -4.6)
const BOAT_HOME_POS := Vector3(11.6, 0.14, -1.6)

func build_vehicles(toon_shader: Shader) -> void:
	_build_scooter(toon_shader)
	_build_rowboat(toon_shader)

func _make_mat(shader: Shader, col: Color, rim: float = 0.24, rough: float = 0.55) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("roughness_val", rough)
	return m

func _build_scooter(shader: Shader) -> void:
	scooter_root = Node3D.new()
	scooter_root.name = "ElectricScooter"
	scooter_root.position = SCOOTER_HOME_POS
	scooter_root.rotation_degrees.y = -40.0
	add_child(scooter_root)

	var body_mat := _make_mat(shader, Color(0.14, 0.15, 0.18), 0.35, 0.35)
	var seat_mat := _make_mat(shader, Color(0.28, 0.22, 0.18), 0.18, 0.72)
	var chrome_mat := _make_mat(shader, Color(0.84, 0.87, 0.90), 0.45, 0.25)
	var tire_mat := _make_mat(shader, Color(0.10, 0.10, 0.11), 0.12, 0.88)
	var basket_mat := _make_mat(shader, Color(0.72, 0.56, 0.32), 0.16, 0.85)
	var lamp_mat := _make_mat(shader, Color(1.0, 0.96, 0.78), 0.2, 0.2)
	lamp_mat.set_shader_parameter("emissive_color", Color(1.0, 0.92, 0.62))
	lamp_mat.set_shader_parameter("emissive_strength", 1.2)

	# Footboard & main chassis
	var chassis := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.56, 0.22, 1.38)
	chassis.mesh = cm
	chassis.material_override = body_mat
	chassis.position = Vector3(0.0, 0.42, 0.0)
	scooter_root.add_child(chassis)

	# Front leg shield
	var shield := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.54, 0.78, 0.26)
	shield.mesh = sm
	shield.material_override = body_mat
	shield.position = Vector3(0.0, 0.82, -0.58)
	shield.rotation_degrees.x = 12.0
	scooter_root.add_child(shield)

	# Padded seat
	var seat := MeshInstance3D.new()
	var seatm := BoxMesh.new()
	seatm.size = Vector3(0.46, 0.18, 0.74)
	seat.mesh = seatm
	seat.material_override = seat_mat
	seat.position = Vector3(0.0, 0.86, 0.24)
	scooter_root.add_child(seat)

	# Rear woven bamboo basket for farm harvest!
	var basket := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.48, 0.32, 0.38)
	basket.mesh = bm
	basket.material_override = basket_mat
	basket.position = Vector3(0.0, 0.96, 0.78)
	scooter_root.add_child(basket)

	# Handlebars
	var bar := MeshInstance3D.new()
	var barm := CylinderMesh.new()
	barm.top_radius = 0.025
	barm.bottom_radius = 0.025
	barm.height = 0.76
	bar.mesh = barm
	bar.material_override = chrome_mat
	bar.position = Vector3(0.0, 1.18, -0.55)
	bar.rotation_degrees.z = 90.0
	scooter_root.add_child(bar)

	# Front round headlight + night SpotLight3D
	var lamp := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.11
	lm.height = 0.22
	lamp.mesh = lm
	lamp.material_override = lamp_mat
	lamp.position = Vector3(0.0, 1.05, -0.74)
	scooter_root.add_child(lamp)

	scooter_headlight = SpotLight3D.new()
	scooter_headlight.position = Vector3(0.0, 1.05, -0.82)
	scooter_headlight.light_color = Color(1.0, 0.93, 0.72)
	scooter_headlight.spot_range = 18.0
	scooter_headlight.spot_angle = 38.0
	scooter_headlight.light_energy = 0.0
	scooter_root.add_child(scooter_headlight)

	# Front & rear wheels
	for wz in [-0.56, 0.56]:
		var wheel := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.26
		wm.bottom_radius = 0.26
		wm.height = 0.14
		wheel.mesh = wm
		wheel.material_override = tire_mat
		wheel.position = Vector3(0.0, 0.26, wz)
		wheel.rotation_degrees.z = 90.0
		scooter_root.add_child(wheel)
		scooter_wheels.append(wheel)

func _build_rowboat(shader: Shader) -> void:
	boat_root = Node3D.new()
	boat_root.name = "WoodenRowboat"
	boat_root.position = BOAT_HOME_POS
	boat_root.rotation_degrees.y = -20.0
	add_child(boat_root)

	var hull_mat := _make_mat(shader, Color(0.54, 0.36, 0.20), 0.18, 0.82)
	var trim_mat := _make_mat(shader, Color(0.42, 0.27, 0.14), 0.15, 0.85)

	# Hull floor
	var floor_m := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.25, 0.14, 3.1)
	floor_m.mesh = fm
	floor_m.material_override = hull_mat
	floor_m.position = Vector3(0.0, 0.05, 0.0)
	boat_root.add_child(floor_m)

	# Port & starboard gunwales
	for sx in [-0.62, 0.62]:
		var side := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.12, 0.44, 3.2)
		side.mesh = sm
		side.material_override = hull_mat
		side.position = Vector3(sx, 0.28, 0.0)
		side.rotation_degrees.z = -12.0 if sx < 0.0 else 12.0
		boat_root.add_child(side)

	# Tapered wooden bow & stern
	for sz in [-1.62, 1.62]:
		var tip := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.95, 0.42, 0.55)
		tip.mesh = tm
		tip.material_override = trim_mat
		tip.position = Vector3(0.0, 0.30, sz)
		tip.rotation_degrees.x = -18.0 if sz < 0.0 else 18.0
		boat_root.add_child(tip)

	# Wooden rowing bench seats
	for bz in [-0.55, 0.55]:
		var bench := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.16, 0.08, 0.36)
		bench.mesh = bm
		bench.material_override = trim_mat
		bench.position = Vector3(0.0, 0.34, bz)
		boat_root.add_child(bench)

	# Animated wooden oar on starboard side
	boat_oar = Node3D.new()
	boat_oar.position = Vector3(0.68, 0.48, 0.15)
	boat_root.add_child(boat_oar)
	var shaft := MeshInstance3D.new()
	var sh_m := CylinderMesh.new()
	sh_m.top_radius = 0.028
	sh_m.bottom_radius = 0.028
	sh_m.height = 1.95
	shaft.mesh = sh_m
	shaft.material_override = trim_mat
	shaft.position = Vector3(0.55, -0.15, 0.0)
	shaft.rotation_degrees.z = 74.0
	boat_oar.add_child(shaft)

	var blade := MeshInstance3D.new()
	var bl_m := BoxMesh.new()
	bl_m.size = Vector3(0.42, 0.05, 0.18)
	blade.mesh = bl_m
	blade.material_override = hull_mat
	blade.position = Vector3(1.45, -0.40, 0.0)
	blade.rotation_degrees.z = -16.0
	boat_oar.add_child(blade)

func _process(delta: float) -> void:
	_bob_time += delta
	# Natural water buoyancy on the wooden rowboat
	if boat_root:
		boat_root.position.y = 0.14 + sin(_bob_time * 2.1) * 0.045
		boat_root.rotation.x = sin(_bob_time * 1.7) * 0.028
		boat_root.rotation.z = cos(_bob_time * 1.9) * 0.035
		if boat_oar:
			if absf(boat_speed) > 0.25:
				boat_oar.rotation.y = sin(_bob_time * 6.2) * 0.55
				boat_oar.rotation.z = cos(_bob_time * 6.2) * 0.22
			else:
				boat_oar.rotation.y = lerpf(boat_oar.rotation.y, 0.0, delta * 4.0)
				boat_oar.rotation.z = lerpf(boat_oar.rotation.z, 0.0, delta * 4.0)

	# Scooter night headlight & spinning wheels
	if scooter_headlight:
		var night_on := GameState.is_night() or GameState.is_sunset()
		scooter_headlight.light_energy = 3.2 if night_on else 0.0
	if absf(scooter_speed) > 0.1:
		for w in scooter_wheels:
			w.rotate_x(-scooter_speed * delta * 2.8)
