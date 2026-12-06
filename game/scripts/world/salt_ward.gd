extends Area3D
class_name SaltWard

## Temporary Asin (Rock Salt) folklore ward placed on the floor.
## Repels & stuns creatures that cross it, dissolving after lifetime_sec.

@export var lifetime_sec: float = 20.0
@export var stun_duration: float = 5.5

var _timer: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4 # Layer 3: Creatures
	_timer = lifetime_sec

	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.25
	cyl.height = 1.2
	shape.shape = cyl
	add_child(shape)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.05
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.52, 0.65)
	ring.material_override = mat
	add_child(ring)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("creatures") and body.has_method("apply_stun"):
		body.call("apply_stun", stun_duration)
		queue_free()
