extends StaticBody3D
class_name HidingSpot

## Aparador (antique wardrobe) or Papag (under-bed) hiding spot.

@export var spot_id: String = "aparador_1"
@export var spot_label: String = "Antique Aparador"
@export var hide_offset: Vector3 = Vector3(0.0, 1.35, 0.0)
@export var peek_facing_yaw_deg: float = 0.0


func _ready() -> void:
	add_to_group("hiding_spots")
	collision_layer = 17 # Layer 1 (World) + Layer 5 (HideZones = 16)


func get_prompt(player: Node) -> String:
	if player.get("is_hidden"):
		return "[E] Leave %s" % spot_label
	return "[E] Hide inside %s" % spot_label


func interact(player: Node) -> void:
	if player.has_method("enter_hiding_spot"):
		var hide_xform := global_transform
		hide_xform.origin = to_global(hide_offset)
		hide_xform.basis = Basis.from_euler(Vector3(0.0, global_rotation.y + deg_to_rad(peek_facing_yaw_deg), 0.0))
		player.call("enter_hiding_spot", self, hide_xform, spot_id)
