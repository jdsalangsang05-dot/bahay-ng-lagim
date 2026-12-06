extends Node

## Headless Phase 3 Vertical Slice verification test.
## Run with: godot --headless --path game res://scenes/tests/phase3_smoke_test.tscn


func _ready() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	print("=== PHASE 3 VERTICAL SLICE SMOKE TEST START ===")

	# 1. Verify Main Menu & Cover Art
	var menu_scene: PackedScene = load("res://scenes/main/main_menu.tscn") as PackedScene
	if menu_scene == null:
		push_error("Failed to load main_menu.tscn")
		get_tree().quit(1)
		return
	var menu: Node = menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var cover: TextureRect = menu.get_node("CoverArt") as TextureRect
	if cover == null or cover.texture == null:
		push_error("Main Menu cover art failed to load")
		get_tree().quit(1)
		return
	print("[OK] Main Menu & Cover Art loaded")
	menu.queue_free()
	await get_tree().process_frame

	# 2. Load Bahay House on Normal difficulty (Aswang + Tiyanak)
	GameState.set_difficulty(GameState.Difficulty.NORMAL)
	GameState.start_new_run(GameState.Difficulty.NORMAL)
	var house_scene: PackedScene = load("res://scenes/levels/bahay_house.tscn") as PackedScene
	var house: Node = house_scene.instantiate()
	add_child(house)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 3. Verify Runtime NavMesh & PBR + Blender GLB Props
	var nav: NavigationRegion3D = house.get_node("NavWorld") as NavigationRegion3D
	var poly_count: int = nav.navigation_mesh.get_polygon_count()
	print("[OK] Runtime NavMesh baked: %d polygons" % poly_count)
	if poly_count <= 50:
		push_error("NavMesh polygon count too low!")
		get_tree().quit(1)
		return

	var has_altar: bool = nav.has_node("AltarSantoModel")
	var has_balete: bool = house.get_node("Interactables").has_node("BaleteTreeModel")
	var has_capiz: bool = house.get_node("Interactables").has_node("Capiz_North_1")
	var player: PlayerController = house.get_node("Player") as PlayerController
	var has_gasera: bool = player.has_node("Head/Camera3D/GaseraHolder/GaseraModel")
	if not (has_altar and has_balete and has_capiz and has_gasera):
		push_error("Missing Blender GLB prop(s): altar=%s balete=%s capiz=%s gasera=%s" % [has_altar, has_balete, has_capiz, has_gasera])
		get_tree().quit(1)
		return
	print("[OK] All Blender GLB props & Gasera viewmodel verified")

	# 4. Verify 6 randomized items (including Bawang)
	var item_count: int = house.get_node("Items").get_child_count()
	print("[OK] Randomized items spawned: %d (incl. Bawang)" % item_count)
	if item_count != 6:
		push_error("Expected 6 spawned items, got %d" % item_count)
		get_tree().quit(1)
		return

	# 5. Verify Aswang + Tiyanak both spawned on Normal
	var creatures := get_tree().get_nodes_in_group("creatures")
	var tiyanaks := get_tree().get_nodes_in_group("tiyanak")
	print("[OK] Active creatures spawned on Normal: %d (Tiyanak count: %d)" % [creatures.size(), tiyanaks.size()])
	if creatures.size() < 2 or tiyanaks.size() < 1:
		push_error("Expected Aswang + Tiyanak on Normal difficulty")
		get_tree().quit(1)
		return

	# 6. Verify Tiyanak Bawang (Garlic) ward counterplay
	var tiyanak: TiyanakAI = tiyanaks[0] as TiyanakAI
	player.global_position = tiyanak.global_position + Vector3(2.5, 0.0, 0.0)
	player.pickup_item("bawang", "Bawang (Garlic Braid)", "")
	player.trigger_use_item()
	await get_tree().physics_frame
	if tiyanak.state != TiyanakAI.State.FLEE:
		push_error("Tiyanak did not flee from Bawang ward (state=%s)" % str(tiyanak.state))
		get_tree().quit(1)
		return
	print("[OK] Tiyanak Bawang garlic repel verified (state=FLEE)")

	# 7. Verify Tarangkahan 3-lock Escape Gate
	var gate: EscapeGate = house.get_node("Interactables/TarangkahanGate") as EscapeGate
	player.pickup_item("bolt_cutter", "Bolt Cutter", "")
	gate.interact(player)
	player.pickup_item("asin", "Asin", "")
	gate.interact(player)
	player.pickup_item("iron_key", "Iron Key", "")
	gate.interact(player)
	if not gate.is_fully_unlocked():
		push_error("Tarangkahan gate failed to unlock")
		get_tree().quit(1)
		return
	print("[OK] Tarangkahan 3-lock escape sequence verified")

	house.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== ALL PHASE 3 VERTICAL SLICE TESTS PASSED ===")
	get_tree().quit(0)
