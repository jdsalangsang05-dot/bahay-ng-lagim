extends RigidBody3D
class_name PickupItem

## Physical world item that can be picked up, dropped (making noise), and used.

@export var item_id: String = "iron_key"
@export var display_name: String = "Heavy Iron Key"

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var highlight_light: OmniLight3D = $SubtleGlint

var _impact_armed: bool = false
var _armed_timer: float = 0.0


func _ready() -> void:
	collision_layer = 8 # Layer 4: Interactables
	collision_mask = 1  # Collide with World
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_body_entered)
	_apply_visual_style()
	_armed_timer = 0.25


func _physics_process(delta: float) -> void:
	if _armed_timer > 0.0:
		_armed_timer -= delta
		if _armed_timer <= 0.0:
			_impact_armed = true


func configure(new_id: String, new_name: String) -> void:
	item_id = new_id
	display_name = new_name
	if is_inside_tree():
		_apply_visual_style()


func _apply_visual_style() -> void:
	if not mesh_instance:
		return
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.45
	mat.metallic = 0.2

	match item_id:
		"bolt_cutter":
			var box := BoxMesh.new()
			box.size = Vector3(0.45, 0.09, 0.14)
			mesh_instance.mesh = box
			mat.albedo_color = Color(0.75, 0.18, 0.14)
			mat.metallic = 0.65
		"iron_key":
			var box := BoxMesh.new()
			box.size = Vector3(0.24, 0.05, 0.09)
			mesh_instance.mesh = box
			mat.albedo_color = Color(0.85, 0.72, 0.35)
			mat.metallic = 0.8
			mat.emission_enabled = true
			mat.emission = Color(0.25, 0.18, 0.05)
		"asin":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.11
			cyl.bottom_radius = 0.14
			cyl.height = 0.22
			mesh_instance.mesh = cyl
			mat.albedo_color = Color(0.92, 0.92, 0.96)
			mat.emission_enabled = true
			mat.emission = Color(0.18, 0.2, 0.25)
		"buntot_pagi":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.025
			cyl.bottom_radius = 0.05
			cyl.height = 0.65
			mesh_instance.mesh = cyl
			mesh_instance.rotation_degrees = Vector3(0, 0, 82)
			mat.albedo_color = Color(0.32, 0.24, 0.18)
			mat.roughness = 0.75
		"bawang":
			var sph := SphereMesh.new()
			sph.radius = 0.11
			sph.height = 0.18
			mesh_instance.mesh = sph
			mat.albedo_color = Color(0.95, 0.91, 0.8)
			mat.roughness = 0.6
			mat.emission_enabled = true
			mat.emission = Color(0.24, 0.22, 0.14)
		"battery":
			var box := BoxMesh.new()
			box.size = Vector3(0.32, 0.24, 0.22)
			mesh_instance.mesh = box
			mat.albedo_color = Color(0.14, 0.16, 0.2)
			mat.metallic = 0.45
			mat.emission_enabled = true
			mat.emission = Color(0.08, 0.14, 0.22)
		"spark_plug":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.035
			cyl.bottom_radius = 0.045
			cyl.height = 0.18
			mesh_instance.mesh = cyl
			mat.albedo_color = Color(0.88, 0.9, 0.92)
			mat.metallic = 0.7
		"gas_can":
			var box := BoxMesh.new()
			box.size = Vector3(0.24, 0.34, 0.16)
			mesh_instance.mesh = box
			mat.albedo_color = Color(0.72, 0.12, 0.1)
			mat.roughness = 0.5
		"ignition_key":
			var box := BoxMesh.new()
			box.size = Vector3(0.2, 0.04, 0.08)
			mesh_instance.mesh = box
			mat.albedo_color = Color(0.75, 0.82, 0.9)
			mat.metallic = 0.85
			mat.emission_enabled = true
			mat.emission = Color(0.14, 0.2, 0.26)
		"orasyon_page":
			var box := BoxMesh.new()
			box.size = Vector3(0.26, 0.025, 0.34)
			mesh_instance.mesh = box
			mat.albedo_color = Color(0.92, 0.84, 0.64)
			mat.roughness = 0.82
			mat.emission_enabled = true
			mat.emission = Color(0.32, 0.24, 0.1)
		_:
			var box := BoxMesh.new()
			box.size = Vector3(0.25, 0.2, 0.25)
			mesh_instance.mesh = box
			mat.albedo_color = Color(0.8, 0.75, 0.6)

	mesh_instance.material_override = mat


func _on_body_entered(_body: Node) -> void:
	if _impact_armed and linear_velocity.length() > 1.2:
		_impact_armed = false
		HauntingDirector.emit_noise(global_position, 14.0, 0.9, "item_impact")


func get_prompt(_player: Node) -> String:
	return "[E] Pick up %s" % display_name


func interact(player: Node) -> void:
	if player.has_method("pickup_item"):
		if player.call("pickup_item", item_id, display_name, scene_file_path):
			queue_free()
