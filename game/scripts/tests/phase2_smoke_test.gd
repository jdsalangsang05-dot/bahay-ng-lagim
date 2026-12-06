extends Node

## Headless Phase 2 verification smoke test.
## Run with: godot --headless --path game res://scenes/tests/phase2_smoke_test.tscn


func _ready() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	print("=== PHASE 2 SMOKE TEST START ===")
	var house_scene: PackedScene = load("res://scenes/levels/bahay_house.tscn") as PackedScene
	if house_scene == null:
		push_error("Failed to load bahay_house.tscn")
		get_tree().quit(1)
		return

	var house: Node = house_scene.instantiate()
	add_child(house)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 1. Verify NavMesh baked cleanly
	var nav: NavigationRegion3D = house.get_node("NavWorld") as NavigationRegion3D
	var poly_count: int = nav.navigation_mesh.get_polygon_count() if (nav and nav.navigation_mesh) else 0
	print("[OK] Runtime NavMesh baked: %d polygons" % poly_count)
	if poly_count <= 10:
		push_error("NavMesh polygon count too low!")
		get_tree().quit(1)
		return

	# 2. Verify randomized items spawned
	var item_count: int = house.get_node("Items").get_child_count()
	print("[OK] Randomized items spawned: %d" % item_count)
	if item_count != 5:
		push_error("Expected 5 spawned items, got %d" % item_count)
		get_tree().quit(1)
		return

	# 3. Verify Player & Hiding Spot interaction
	var player: PlayerController = house.get_node("Player") as PlayerController
	var hiding_spots := get_tree().get_nodes_in_group("hiding_spots")
	print("[OK] Hiding spots registered: %d" % hiding_spots.size())
	hiding_spots[0].call("interact", player)
	if not player.is_hidden:
		push_error("Player failed to enter hiding spot")
		get_tree().quit(1)
		return
	player.exit_hiding_spot()
	if player.is_hidden:
		push_error("Player failed to exit hiding spot")
		get_tree().quit(1)
		return
	print("[OK] Hiding enter/exit verified")

	# 4. Verify Aswang AI noise reaction & stun counterplay
	var creatures := get_tree().get_nodes_in_group("creatures")
	if creatures.is_empty():
		push_error("No creatures spawned")
		get_tree().quit(1)
		return
	var aswang: AswangAI = creatures[0] as AswangAI
	HauntingDirector.emit_noise(aswang.global_position + Vector3(2.0, 0.0, 0.0), 15.0, 1.0, "test_noise")
	await get_tree().physics_frame
	if aswang.state != AswangAI.State.INVESTIGATE:
		push_error("Aswang did not react to nearby noise (state=%s)" % str(aswang.state))
		get_tree().quit(1)
		return
	print("[OK] Aswang noise investigation verified")
	aswang.apply_stun(5.0)
	if aswang.state != AswangAI.State.STUNNED:
		push_error("Aswang stun state failed")
		get_tree().quit(1)
		return
	print("[OK] Aswang Buntot Pagi / Asin stun verified")

	# 5. Verify Tarangkahan 3-lock Escape Gate
	var gate: EscapeGate = house.get_node("Interactables/TarangkahanGate") as EscapeGate
	player.pickup_item("bolt_cutter", "Bolt Cutter", "")
	gate.interact(player)
	player.pickup_item("asin", "Asin", "")
	gate.interact(player)
	player.pickup_item("iron_key", "Iron Key", "")
	gate.interact(player)
	if not gate.is_fully_unlocked():
		push_error("Gate should be unlocked after 3 keys")
		get_tree().quit(1)
		return
	print("[OK] Tarangkahan 3-lock escape sequence verified")

	# 6. Verify Tiktik inverted audio formula
	var close_db: float = AudioManager.compute_tiktik_volume_db(3.0)
	var far_db: float = AudioManager.compute_tiktik_volume_db(20.0)
	if close_db >= far_db:
		push_error("Tiktik audio should be quieter when closer!")
		get_tree().quit(1)
		return
	print("[OK] Tiktik inverted audio verified (close=%.1f dB < far=%.1f dB)" % [close_db, far_db])

	house.queue_free()
	await get_tree().process_frame
	print("=== ALL PHASE 2 SMOKE TESTS PASSED ===")
	get_tree().quit(0)
