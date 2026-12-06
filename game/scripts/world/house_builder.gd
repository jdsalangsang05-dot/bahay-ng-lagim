extends Node3D
class_name BahayHouseBuilder

## Phase 3 Vertical Slice Bahay na Bato builder:
## - Applies tileable PBR Albedo + Normal + Roughness maps (triplanar mapped).
## - Places Blender 4.5 GLB heritage props: Aparadors, Balete Tree, Santo Altar, Capiz Windows.
## - Defines NavMesh patrol waypoints, Tiyanak ambush spots, and 4 randomized solvable item presets.

var mat_wood_floor: StandardMaterial3D
var mat_stone_wall: StandardMaterial3D
var mat_plaster_wall: StandardMaterial3D
var mat_dark_wood: StandardMaterial3D
var mat_courtyard_earth: StandardMaterial3D
var mat_gate: StandardMaterial3D
var mat_creak_plank: StandardMaterial3D

var escape_gate: EscapeGate = null
var vehicle_escape: VehicleEscape = null
var altar_ritual: AltarRitual = null
var manananggal_torso: ManananggalTorso = null

var patrol_waypoints: Array[Vector3] = []
var tiyanak_ambush_spots: Array[Vector3] = []
var manananggal_flight_points: Array[Vector3] = []
var player_spawn_pos: Vector3 = Vector3(-7.0, 3.7, -3.5)
var aswang_spawn_pos: Vector3 = Vector3(6.5, 0.1, 5.0)
var tiyanak_spawn_pos: Vector3 = Vector3(-2.0, -2.9, 4.8)
var kapre_perch_pos: Vector3 = Vector3(5.5, 3.3, 13.5)


func build_house(nav_region: NavigationRegion3D, interactables_root: Node3D) -> void:
	_create_pbr_materials()
	_build_ground_floor(nav_region)
	_build_second_floor(nav_region)
	_build_silong_basement(nav_region)
	_build_courtyard_and_balete(nav_region, interactables_root)
	_build_capiz_windows(interactables_root)
	_build_doors_and_gate(interactables_root)
	_build_hiding_spots(interactables_root)
	_build_creak_zones(interactables_root)
	_build_atmospheric_lights(interactables_root)
	_define_waypoints()


func _create_pbr_materials() -> void:
	mat_wood_floor = _make_pbr_mat("narra_planks", Color(0.75, 0.65, 0.58), 0.72, Vector3(0.45, 0.45, 0.45))
	mat_stone_wall = _make_pbr_mat("adobe_stone", Color(0.85, 0.85, 0.85), 0.9, Vector3(0.4, 0.4, 0.4))
	mat_plaster_wall = _make_pbr_mat("colonial_plaster", Color(0.82, 0.8, 0.76), 0.88, Vector3(0.35, 0.35, 0.35))
	mat_dark_wood = _make_pbr_mat("dark_wood_trim", Color(0.85, 0.78, 0.72), 0.65, Vector3(0.6, 0.6, 0.6))
	mat_courtyard_earth = _make_pbr_mat("courtyard_earth", Color(0.85, 0.85, 0.82), 0.94, Vector3(0.35, 0.35, 0.35))
	mat_gate = _make_pbr_mat("dark_wood_trim", Color(0.6, 0.45, 0.42), 0.6, Vector3(0.7, 0.7, 0.7))
	mat_creak_plank = _make_pbr_mat("narra_planks", Color(1.0, 0.78, 0.58), 0.68, Vector3(0.55, 0.55, 0.55))


func _make_pbr_mat(tex_base: String, tint: Color, fallback_rough: float, uv_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = fallback_rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = uv_scale

	var base_path: String = "res://assets/textures/pbr/" + tex_base
	if ResourceLoader.exists(base_path + "_albedo.png"):
		m.albedo_texture = load(base_path + "_albedo.png")
	if ResourceLoader.exists(base_path + "_normal.png"):
		m.normal_enabled = true
		m.normal_texture = load(base_path + "_normal.png")
		m.normal_scale = 1.15
	if ResourceLoader.exists(base_path + "_roughness.png"):
		m.roughness_texture = load(base_path + "_roughness.png")
	return m


func _add_box(parent: Node3D, box_name: String, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = box_name
	body.collision_layer = 1 # World
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg

	var mesh_inst := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_inst.mesh = mesh
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body


func _spawn_glb(parent: Node3D, glb_path: String, node_name: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scale_vec: Vector3 = Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(glb_path):
		return null
	var scene: PackedScene = load(glb_path) as PackedScene
	if not scene:
		return null
	var inst: Node3D = scene.instantiate() as Node3D
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = scale_vec
	parent.add_child(inst)
	return inst


func _build_ground_floor(nav: Node3D) -> void:
	# Main Ground Floor slabs (leaving cutout at East-South X:6.2..9.2, Z:2.2..7.6 for Silong ramp)
	_add_box(nav, "GF_Floor_Main", Vector3(-1.9, -0.15, 0.0), Vector3(16.2, 0.3, 16.0), mat_stone_wall)
	_add_box(nav, "GF_Floor_EastNorth", Vector3(8.1, -0.15, -2.9), Vector3(3.8, 0.3, 10.2), mat_stone_wall)

	# Outer Adobe Stone Walls (Ground Floor height 3.6m)
	_add_box(nav, "GF_Wall_N_Left", Vector3(-5.7, 1.8, -8.0), Vector3(8.6, 3.6, 0.4), mat_stone_wall)
	_add_box(nav, "GF_Wall_N_Right", Vector3(5.7, 1.8, -8.0), Vector3(8.6, 3.6, 0.4), mat_stone_wall)
	_add_box(nav, "GF_Wall_N_Lintel", Vector3(0.0, 3.1, -8.0), Vector3(2.8, 1.0, 0.4), mat_stone_wall)

	_add_box(nav, "GF_Wall_W", Vector3(-10.0, 1.8, 0.0), Vector3(0.4, 3.6, 16.0), mat_stone_wall)
	_add_box(nav, "GF_Wall_E", Vector3(10.0, 1.8, 0.0), Vector3(0.4, 3.6, 16.0), mat_stone_wall)

	_add_box(nav, "GF_Wall_S_Left", Vector3(-5.6, 1.8, 8.0), Vector3(8.8, 3.6, 0.4), mat_stone_wall)
	_add_box(nav, "GF_Wall_S_Right", Vector3(5.6, 1.8, 8.0), Vector3(8.8, 3.6, 0.4), mat_stone_wall)
	_add_box(nav, "GF_Wall_S_Lintel", Vector3(0.0, 3.1, 8.0), Vector3(2.4, 1.0, 0.4), mat_stone_wall)

	# Interior Colonial Plaster Partitions
	_add_box(nav, "GF_Part_Parlor_N", Vector3(-4.0, 1.8, -6.2), Vector3(0.3, 3.6, 3.6), mat_plaster_wall)
	_add_box(nav, "GF_Part_Parlor_S", Vector3(-4.0, 1.8, 2.8), Vector3(0.3, 3.6, 10.4), mat_plaster_wall)
	_add_box(nav, "GF_Part_Kusina_N", Vector3(4.0, 1.8, -6.2), Vector3(0.3, 3.6, 3.6), mat_plaster_wall)
	_add_box(nav, "GF_Part_Kusina_S", Vector3(4.0, 1.8, 2.8), Vector3(0.3, 3.6, 10.4), mat_plaster_wall)

	# Exposed narra support beams overhead in foyer
	_add_box(nav, "GF_Beam_1", Vector3(0.0, 3.35, -4.0), Vector3(8.0, 0.25, 0.28), mat_dark_wood)
	_add_box(nav, "GF_Beam_2", Vector3(0.0, 3.35, 1.5), Vector3(8.0, 0.25, 0.28), mat_dark_wood)

	# Kusina counter & Parlor table
	_add_box(nav, "Kusina_Counter", Vector3(8.6, 0.5, -5.2), Vector3(1.6, 1.0, 4.2), mat_dark_wood)
	_add_box(nav, "Parlor_Table", Vector3(-7.0, 0.45, -3.5), Vector3(2.2, 0.9, 1.4), mat_dark_wood)

	# Grand Staircase Ramp (Ground Y=0 -> 2nd Floor Y=3.6)
	_add_box(nav, "Grand_Stair_Ramp", Vector3(-2.6, 1.65, 2.0), Vector3(2.1, 0.3, 8.1), mat_dark_wood, Vector3(27.2, 0.0, 0.0))


func _build_second_floor(nav: Node3D) -> void:
	# 2nd Floor Narra Hardwood Slabs
	_add_box(nav, "F2_Floor_West", Vector3(-6.9, 3.45, 0.0), Vector3(6.2, 0.3, 16.0), mat_wood_floor)
	_add_box(nav, "F2_Floor_NorthLanding", Vector3(-2.6, 3.45, -4.9), Vector3(2.6, 0.3, 6.2), mat_wood_floor)
	_add_box(nav, "F2_Floor_EastHalf", Vector3(4.3, 3.45, 0.0), Vector3(11.4, 0.3, 16.0), mat_wood_floor)
	_add_box(nav, "F2_Floor_SouthAzoteaLink", Vector3(-2.6, 3.45, 7.1), Vector3(2.6, 0.3, 1.8), mat_wood_floor)

	# Stairwell balustrade
	_add_box(nav, "F2_Stair_Rail", Vector3(-1.45, 4.15, 2.2), Vector3(0.15, 1.1, 7.8), mat_dark_wood)

	# Outer Colonial Plaster Walls (2nd Floor)
	_add_box(nav, "F2_Wall_N", Vector3(0.0, 5.4, -8.0), Vector3(20.0, 3.6, 0.35), mat_plaster_wall)
	_add_box(nav, "F2_Wall_W", Vector3(-10.0, 5.4, 0.0), Vector3(0.35, 3.6, 16.0), mat_plaster_wall)
	_add_box(nav, "F2_Wall_E", Vector3(10.0, 5.4, 0.0), Vector3(0.35, 3.6, 16.0), mat_plaster_wall)
	_add_box(nav, "F2_Azotea_Parapet", Vector3(0.0, 4.25, 8.0), Vector3(20.0, 1.3, 0.35), mat_plaster_wall)

	# Dark timber roof rafters & ceiling
	_add_box(nav, "Roof_Main", Vector3(0.0, 7.25, -1.8), Vector3(20.4, 0.35, 12.6), mat_dark_wood)

	# Interior Partitions
	_add_box(nav, "F2_Part_Bed_N", Vector3(-4.0, 5.4, -7.1), Vector3(0.28, 3.6, 1.8), mat_plaster_wall)
	_add_box(nav, "F2_Part_Bed_S", Vector3(-4.0, 5.4, 2.2), Vector3(0.28, 3.6, 11.6), mat_plaster_wall)
	_add_box(nav, "F2_Part_Altar_N", Vector3(4.0, 5.4, -6.2), Vector3(0.28, 3.6, 3.6), mat_plaster_wall)
	_add_box(nav, "F2_Part_Altar_S", Vector3(4.0, 5.4, 2.8), Vector3(0.28, 3.6, 10.4), mat_plaster_wall)

	# Bedroom Papag Bed
	_add_box(nav, "Bedroom_Papag", Vector3(-8.4, 0.4 + 3.6, -5.8), Vector3(2.1, 0.7, 1.4), mat_dark_wood)

	# Family Altar Ritual (Escape Route 3) + detailed Blender Santo Altar GLB
	var altar := StaticBody3D.new()
	altar.name = "SantoAltarRitual"
	altar.set_script(load("res://scripts/world/altar_ritual.gd"))
	altar.position = Vector3(8.9, 4.15, -3.0)
	var acol := CollisionShape3D.new()
	var ashape := BoxShape3D.new()
	ashape.size = Vector3(1.2, 1.3, 2.9)
	acol.shape = ashape
	altar.add_child(acol)
	nav.add_child(altar)
	altar_ritual = altar as AltarRitual
	_spawn_glb(nav, "res://assets/models/altar_santo.glb", "AltarSantoModel", Vector3(8.9, 3.6, -3.0))


func _build_silong_basement(nav: Node3D) -> void:
	_add_box(nav, "Silong_Floor", Vector3(2.0, -3.15, 4.5), Vector3(16.0, 0.3, 7.0), mat_stone_wall)
	_add_box(nav, "Silong_Wall_N", Vector3(2.0, -1.5, 1.0), Vector3(16.0, 3.2, 0.4), mat_stone_wall)
	_add_box(nav, "Silong_Wall_S", Vector3(2.0, -1.5, 8.0), Vector3(16.0, 3.2, 0.4), mat_stone_wall)
	_add_box(nav, "Silong_Wall_W", Vector3(-6.0, -1.5, 4.5), Vector3(0.4, 3.2, 7.0), mat_stone_wall)
	_add_box(nav, "Silong_Wall_E", Vector3(10.0, -1.5, 4.5), Vector3(0.4, 3.2, 7.0), mat_stone_wall)

	_add_box(nav, "Silong_Ramp", Vector3(7.7, -1.65, 4.7), Vector3(2.2, 0.3, 6.0), mat_dark_wood, Vector3(-31.0, 0.0, 0.0))
	_add_box(nav, "Silong_Pillar_1", Vector3(1.5, -1.5, 4.5), Vector3(0.8, 3.0, 0.8), mat_stone_wall)
	_add_box(nav, "Silong_Crate_1", Vector3(-3.5, -2.5, 6.2), Vector3(1.2, 1.0, 1.2), mat_dark_wood)


func _build_courtyard_and_balete(nav: Node3D, props_root: Node3D) -> void:
	_add_box(nav, "Courtyard_Ground", Vector3(0.0, -0.15, 13.0), Vector3(20.4, 0.3, 10.4), mat_courtyard_earth)
	_add_box(nav, "Yard_Wall_S", Vector3(0.0, 1.6, 18.0), Vector3(20.4, 3.4, 0.5), mat_stone_wall)
	_add_box(nav, "Yard_Wall_W", Vector3(-10.0, 1.6, 13.0), Vector3(0.5, 3.4, 10.0), mat_stone_wall)
	_add_box(nav, "Yard_Wall_E", Vector3(10.0, 1.6, 13.0), Vector3(0.5, 3.4, 10.0), mat_stone_wall)

	# Balete Tree trunk collision cylinder + Detailed Blender Balete Tree GLB
	var trunk_body := StaticBody3D.new()
	trunk_body.name = "Balete_Trunk_Collider"
	trunk_body.collision_layer = 1
	trunk_body.position = Vector3(5.5, 2.5, 14.0)
	var tcol := CollisionShape3D.new()
	var tcyl := CylinderShape3D.new()
	tcyl.radius = 1.05
	tcyl.height = 5.0
	tcol.shape = tcyl
	trunk_body.add_child(tcol)
	nav.add_child(trunk_body)
	_spawn_glb(props_root, "res://assets/models/balete_tree.glb", "BaleteTreeModel", Vector3(5.5, 0.0, 14.0))

	# Back Shed / Garage + Interactive Lumang Tricycle (Escape Route 2)
	_add_box(nav, "Shed_Wall_N", Vector3(-6.5, 1.5, 12.2), Vector3(5.5, 3.0, 0.3), mat_dark_wood)
	_add_box(nav, "Shed_Roof", Vector3(-6.5, 3.1, 15.0), Vector3(6.0, 0.25, 5.8), mat_dark_wood)

	var veh := StaticBody3D.new()
	veh.name = "LumangTricycle"
	veh.set_script(load("res://scripts/world/vehicle_escape.gd"))
	veh.position = Vector3(-6.8, 0.0, 15.4)
	var vcol := CollisionShape3D.new()
	var vshape := BoxShape3D.new()
	vshape.size = Vector3(2.1, 1.8, 2.3)
	vcol.shape = vshape
	vcol.position = Vector3(0.0, 0.9, 0.0)
	veh.add_child(vcol)
	_spawn_glb(veh, "res://assets/models/tricycle_vehicle.glb", "TricycleModel", Vector3.ZERO)
	props_root.add_child(veh)
	vehicle_escape = veh as VehicleEscape


func _build_capiz_windows(root: Node3D) -> void:
	# Authentic translucent Filipino capiz windows mounted along 2nd floor walls
	_spawn_glb(root, "res://assets/models/capiz_window.glb", "Capiz_North_1", Vector3(-7.0, 5.3, -7.78))
	_spawn_glb(root, "res://assets/models/capiz_window.glb", "Capiz_North_2", Vector3(0.0, 5.3, -7.78))
	_spawn_glb(root, "res://assets/models/capiz_window.glb", "Capiz_North_3", Vector3(7.0, 5.3, -7.78))
	_spawn_glb(root, "res://assets/models/capiz_window.glb", "Capiz_West_1", Vector3(-9.78, 5.3, -2.5), Vector3(0, 90, 0))
	_spawn_glb(root, "res://assets/models/capiz_window.glb", "Capiz_East_1", Vector3(9.78, 5.3, -5.8), Vector3(0, 90, 0))


func _build_doors_and_gate(root: Node3D) -> void:
	var gate := StaticBody3D.new()
	gate.name = "TarangkahanGate"
	gate.set_script(load("res://scripts/world/escape_gate.gd"))
	gate.position = Vector3(0.0, 1.4, -7.85)

	var gate_mesh := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(2.6, 2.8, 0.28)
	gate_mesh.mesh = gbox
	gate_mesh.material_override = mat_gate
	gate.add_child(gate_mesh)

	var gate_col := CollisionShape3D.new()
	var gshape := BoxShape3D.new()
	gshape.size = Vector3(2.6, 2.8, 0.28)
	gate_col.shape = gshape
	gate.add_child(gate_col)

	var seal_mesh := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.7, 0.7, 0.34)
	seal_mesh.mesh = sbox
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.65, 0.08, 0.08)
	smat.emission_enabled = true
	smat.emission = Color(0.65, 0.06, 0.06)
	seal_mesh.material_override = smat
	gate.add_child(seal_mesh)

	root.add_child(gate)
	escape_gate = gate as EscapeGate

	_spawn_door(root, "Door_Bedroom", Vector3(-4.0, 3.6, -4.4), 90.0, "Bedroom Door")
	_spawn_door(root, "Door_Altar", Vector3(4.0, 3.6, -2.4), -90.0, "Altar Room Door")
	_spawn_door(root, "Door_Parlor", Vector3(-4.0, 0.0, -2.4), 90.0, "Parlor Door")
	_spawn_door(root, "Door_Kusina", Vector3(4.0, 0.0, -2.4), -90.0, "Kusina Door")


func _spawn_door(root: Node3D, door_name: String, hinge_pos: Vector3, yaw_deg: float, label: String) -> void:
	var door := StaticBody3D.new()
	door.name = door_name
	door.set_script(load("res://scripts/world/door.gd"))
	door.set("door_label", label)
	door.position = hinge_pos
	door.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)

	var mesh_inst := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(1.15, 2.3, 0.12)
	mesh_inst.mesh = dbox
	mesh_inst.position = Vector3(0.58, 1.15, 0.0)
	mesh_inst.material_override = mat_dark_wood
	door.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.15, 2.3, 0.12)
	col.shape = shape
	col.position = Vector3(0.58, 1.15, 0.0)
	door.add_child(col)

	root.add_child(door)


func _build_hiding_spots(root: Node3D) -> void:
	_spawn_aparador(root, "aparador_bedroom", "Bedroom Aparador", Vector3(-9.1, 3.6, 0.6), 90.0)
	_spawn_aparador(root, "aparador_altar", "Altar Aparador", Vector3(9.1, 3.6, 0.6), -90.0)
	_spawn_aparador(root, "aparador_parlor", "Parlor Aparador", Vector3(-9.1, 0.0, 0.8), 90.0)
	_spawn_aparador(root, "aparador_silong", "Silong Aparador", Vector3(-5.0, -3.0, 2.3), 90.0)


func _spawn_aparador(root: Node3D, spot_id: String, label: String, pos: Vector3, yaw_deg: float) -> void:
	var spot := StaticBody3D.new()
	spot.name = spot_id
	spot.set_script(load("res://scripts/world/hiding_spot.gd"))
	spot.set("spot_id", spot_id)
	spot.set("spot_label", label)
	spot.set("hide_offset", Vector3(0.0, 1.48, 0.0))
	spot.set("peek_facing_yaw_deg", 0.0)
	spot.position = pos
	spot.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)

	# Use Blender GLB antique aparador model
	var model := _spawn_glb(spot, "res://assets/models/aparador.glb", "AparadorModel", Vector3.ZERO)
	if model == null:
		var mesh_inst := MeshInstance3D.new()
		var abox := BoxMesh.new()
		abox.size = Vector3(1.25, 2.2, 0.85)
		mesh_inst.mesh = abox
		mesh_inst.position = Vector3(0.0, 1.1, 0.0)
		mesh_inst.material_override = mat_dark_wood
		spot.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.25, 2.25, 0.85)
	col.shape = shape
	col.position = Vector3(0.0, 1.12, 0.0)
	spot.add_child(col)

	root.add_child(spot)


func _build_creak_zones(root: Node3D) -> void:
	_spawn_creak_plank(root, "Creak_Sala_Center", Vector3(1.0, 3.62, -2.5), Vector3(2.8, 0.15, 2.2))
	_spawn_creak_plank(root, "Creak_Sala_North", Vector3(0.2, 3.62, -6.0), Vector3(3.0, 0.15, 1.8))
	_spawn_creak_plank(root, "Creak_Altar_Entry", Vector3(6.2, 3.62, -3.0), Vector3(2.2, 0.15, 2.0))


func _spawn_creak_plank(root: Node3D, zname: String, pos: Vector3, size: Vector3) -> void:
	var area := Area3D.new()
	area.name = zname
	area.set_script(load("res://scripts/world/creak_zone.gd"))
	area.position = pos

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 0.6, size.z)
	col.shape = shape
	col.position = Vector3(0.0, 0.3, 0.0)
	area.add_child(col)

	var visual := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, 0.025, size.z)
	visual.mesh = box
	visual.material_override = mat_creak_plank
	area.add_child(visual)

	root.add_child(area)


func _build_atmospheric_lights(root: Node3D) -> void:
	var altar_light := OmniLight3D.new()
	altar_light.name = "AltarCandleLight"
	altar_light.position = Vector3(8.1, 5.1, -3.0)
	altar_light.light_color = Color(1.0, 0.42, 0.18)
	altar_light.light_energy = 1.45
	altar_light.omni_range = 7.8
	root.add_child(altar_light)

	var gate_light := OmniLight3D.new()
	gate_light.name = "GateLanternLight"
	gate_light.position = Vector3(0.0, 2.6, -6.9)
	gate_light.light_color = Color(0.95, 0.65, 0.38)
	gate_light.light_energy = 0.9
	gate_light.omni_range = 6.8
	root.add_child(gate_light)

	var balete_light := OmniLight3D.new()
	balete_light.name = "BaleteMoonGlow"
	balete_light.position = Vector3(5.5, 4.4, 12.8)
	balete_light.light_color = Color(0.42, 0.58, 0.88)
	balete_light.light_energy = 1.0
	balete_light.omni_range = 12.0
	root.add_child(balete_light)

	# Eerie dim damp glow in Silong basement so players notice the stairs down
	var silong_light := OmniLight3D.new()
	silong_light.name = "SilongDimGlow"
	silong_light.position = Vector3(2.0, -1.2, 4.5)
	silong_light.light_color = Color(0.45, 0.55, 0.5)
	silong_light.light_energy = 0.45
	silong_light.omni_range = 9.0
	root.add_child(silong_light)


func _define_waypoints() -> void:
	patrol_waypoints = [
		Vector3(0.0, 0.2, -5.5),
		Vector3(-6.8, 0.2, -1.0),
		Vector3(6.8, 0.2, -5.5),
		Vector3(0.5, 0.2, 5.5),
		Vector3(0.0, 0.2, 11.5),
		Vector3(0.5, 3.8, -5.0),
		Vector3(6.5, 3.8, -1.5),
		Vector3(0.5, 3.8, 5.0),
		Vector3(-1.5, -2.8, 4.5),
	]
	tiyanak_ambush_spots = [
		Vector3(-2.0, -2.8, 4.8),  # Silong basement shadows
		Vector3(-7.2, 0.2, 4.2),   # Parlor dark back corner
		Vector3(7.2, 0.2, -1.2),   # Kusina doorway ambush
		Vector3(5.5, 3.8, 3.5),    # 2nd Floor Altar side hall
	]
	manananggal_flight_points = [
		Vector3(-5.0, 6.2, 6.8),   # Above Azotea West
		Vector3(5.0, 6.4, 6.8),    # Above Azotea East
		Vector3(6.0, 5.4, 12.5),   # Above Balete Courtyard
		Vector3(-5.5, 5.2, 13.0),  # Above Back Shed
	]


func spawn_manananggal_torso(props_root: Node3D) -> ManananggalTorso:
	var spots: Array[Vector3] = [
		Vector3(0.2, -3.0, 6.4),   # Hidden behind Silong pillar
		Vector3(7.8, 0.0, 15.8),   # Behind Balete roots in Courtyard
		Vector3(-8.8, 0.0, 16.4),  # Shadowed Back Shed corner
	]
	var chosen: Vector3 = spots[randi() % spots.size()]
	var torso := StaticBody3D.new()
	torso.name = "ManananggalLowerTorso"
	torso.set_script(load("res://scripts/world/manananggal_torso.gd"))
	torso.position = chosen
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.42
	cyl.height = 1.15
	col.shape = cyl
	col.position = Vector3(0.0, 0.58, 0.0)
	torso.add_child(col)
	_spawn_glb(torso, "res://assets/models/manananggal_torso.glb", "TorsoModel", Vector3.ZERO)
	props_root.add_child(torso)
	manananggal_torso = torso as ManananggalTorso
	return manananggal_torso


func spawn_randomized_items(items_root: Node3D) -> void:
	for child in items_root.get_children():
		child.queue_free()

	var item_scene: PackedScene = load("res://scenes/world/pickup_item.tscn") as PackedScene
	if not item_scene:
		return

	# 4 curated presets covering all 3 Escape Routes (Tarangkahan, Tricycle, Orasyon) + Folklore Wards
	var presets: Array = [
		{
			"bolt_cutter": Vector3(-3.0, -2.2, 6.2),
			"iron_key": Vector3(8.3, 4.9, -2.4),
			"asin_1": Vector3(8.4, 1.2, -5.5),
			"asin_2": Vector3(-7.0, 1.2, -3.5),
			"buntot_pagi": Vector3(-7.8, 4.6, -5.8),
			"bawang": Vector3(8.4, 1.2, -3.9),
			"battery": Vector3(-4.2, -2.6, 3.2),
			"spark_plug": Vector3(7.6, 0.5, -6.5),
			"gas_can": Vector3(-5.0, 0.5, 13.5),
			"ignition_key": Vector3(0.8, 4.0, 6.4),
			"orasyon_1": Vector3(-6.2, 1.2, -3.5),
			"orasyon_2": Vector3(2.2, -2.6, 6.0),
			"orasyon_3": Vector3(3.5, 0.5, 12.2),
		},
		{
			"bolt_cutter": Vector3(-5.8, 1.0, 13.8),
			"iron_key": Vector3(-7.0, 1.2, -3.5),
			"asin_1": Vector3(8.4, 1.2, -4.4),
			"asin_2": Vector3(8.3, 4.9, -3.6),
			"buntot_pagi": Vector3(1.2, 4.1, 6.2),
			"bawang": Vector3(-7.8, 4.6, -5.4),
			"battery": Vector3(8.2, 1.2, -6.2),
			"spark_plug": Vector3(-3.2, -2.2, 6.2),
			"gas_can": Vector3(2.8, -2.6, 4.0),
			"ignition_key": Vector3(7.4, 4.0, -5.8),
			"orasyon_1": Vector3(-7.6, 4.5, -5.2),
			"orasyon_2": Vector3(-5.2, 0.5, 13.2),
			"orasyon_3": Vector3(7.2, 0.5, -1.8),
		},
		{
			"bolt_cutter": Vector3(8.4, 1.2, -5.2),
			"iron_key": Vector3(-3.5, -2.2, 6.2),
			"asin_1": Vector3(8.3, 4.9, -2.8),
			"asin_2": Vector3(-5.5, 1.0, 14.0),
			"buntot_pagi": Vector3(-7.0, 1.2, -3.5),
			"bawang": Vector3(1.2, 4.1, 6.0),
			"battery": Vector3(-4.6, 0.5, 13.6),
			"spark_plug": Vector3(-7.6, 4.5, -5.6),
			"gas_can": Vector3(8.4, 1.2, -4.2),
			"ignition_key": Vector3(0.5, -2.6, 5.2),
			"orasyon_1": Vector3(-2.6, -2.6, 3.8),
			"orasyon_2": Vector3(1.4, 4.0, -5.8),
			"orasyon_3": Vector3(4.2, 0.5, 11.8),
		},
		{
			"bolt_cutter": Vector3(-7.0, 1.2, -3.5),
			"iron_key": Vector3(1.5, 4.1, 6.4),
			"asin_1": Vector3(-3.2, -2.2, 6.2),
			"asin_2": Vector3(8.4, 1.2, -5.0),
			"buntot_pagi": Vector3(8.3, 4.9, -3.0),
			"bawang": Vector3(-5.5, 1.0, 13.8),
			"battery": Vector3(7.6, 0.5, -6.2),
			"spark_plug": Vector3(3.0, 0.5, 12.6),
			"gas_can": Vector3(-4.0, -2.6, 4.6),
			"ignition_key": Vector3(-8.0, 4.5, -5.8),
			"orasyon_1": Vector3(7.2, 0.5, -3.2),
			"orasyon_2": Vector3(-6.4, 0.5, 13.5),
			"orasyon_3": Vector3(2.2, -2.6, 5.5),
		},
	]

	var chosen: Dictionary = presets[randi() % presets.size()]
	var defs: Array = [
		["bolt_cutter", "Rusted Bolt Cutter", chosen["bolt_cutter"]],
		["iron_key", "Heavy Iron Key", chosen["iron_key"]],
		["asin", "Asin (Rock Salt)", chosen["asin_1"]],
		["asin", "Asin (Rock Salt)", chosen["asin_2"]],
		["buntot_pagi", "Buntot Pagi (Stingray Tail)", chosen["buntot_pagi"]],
		["bawang", "Bawang (Garlic Braid)", chosen["bawang"]],
		["battery", "Car Battery", chosen["battery"]],
		["spark_plug", "Spark Plug", chosen["spark_plug"]],
		["gas_can", "Gasoline Can", chosen["gas_can"]],
		["ignition_key", "Tricycle Ignition Key", chosen["ignition_key"]],
		["orasyon_page", "Torn Orasyon Page", chosen["orasyon_1"]],
		["orasyon_page", "Torn Orasyon Page", chosen["orasyon_2"]],
		["orasyon_page", "Torn Orasyon Page", chosen["orasyon_3"]],
	]

	for entry in defs:
		var inst: Node3D = item_scene.instantiate() as Node3D
		items_root.add_child(inst)
		inst.global_position = entry[2]
		if inst.has_method("configure"):
			inst.call("configure", entry[0], entry[1])
