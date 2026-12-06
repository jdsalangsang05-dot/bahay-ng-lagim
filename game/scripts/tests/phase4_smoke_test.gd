extends Node

## Headless Phase 4 Full Folklore Roster & 3-Escape-Route verification test.
## Run with: godot --headless --path game res://scenes/tests/phase4_smoke_test.tscn


func _ready() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	print("=== PHASE 4 NIGHTMARE FULL-ROSTER SMOKE TEST START ===")

	# 1. Verify Main Menu + Folklore Dossier + Settings
	var menu: Node = (load("res://scenes/main/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await get_tree().process_frame
	if not (menu.has_node("DossierPanel") and menu.has_node("SettingsPanel")):
		push_error("Main Menu missing DossierPanel or SettingsPanel")
		get_tree().quit(1)
		return
	print("[OK] Main Menu, Folklore Dossier & Settings verified")
	menu.queue_free()
	await get_tree().process_frame

	# 2. Load Bahay House on NIGHTMARE (full folklore roster!)
	GameState.set_difficulty(GameState.Difficulty.NIGHTMARE)
	GameState.start_new_run(GameState.Difficulty.NIGHTMARE)
	var house: Node = (load("res://scenes/levels/bahay_house.tscn") as PackedScene).instantiate()
	add_child(house)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	var player: PlayerController = house.get_node("Player") as PlayerController

	# 3. Verify Full Folklore Roster Spawned (Aswang + Tiyanak + Manananggal + Kapre + Duwende)
	var creatures := get_tree().get_nodes_in_group("creatures")
	var tiyanaks := get_tree().get_nodes_in_group("tiyanak")
	var manananggals := get_tree().get_nodes_in_group("manananggal")
	var kapres := get_tree().get_nodes_in_group("kapre")
	print("[OK] Nightmare creatures spawned: total=%d (Tiyanak=%d, Manananggal=%d, Kapre=%d, Duwende=%s)" % [
		creatures.size(), tiyanaks.size(), manananggals.size(), kapres.size(), str(GameState.active_creatures.has("duwende"))
	])
	if creatures.size() < 4 or tiyanaks.is_empty() or manananggals.is_empty() or kapres.is_empty():
		push_error("Nightmare did not spawn full folklore roster!")
		get_tree().quit(1)
		return

	# 4. Verify all 13 randomized items spawned
	var item_count: int = house.get_node("Items").get_child_count()
	print("[OK] Randomized multi-route items spawned: %d" % item_count)
	if item_count != 13:
		push_error("Expected 13 spawned items, got %d" % item_count)
		get_tree().quit(1)
		return

	# 5. Verify Manananggal Hidden Lower Torso Salting Banishment
	var torso: ManananggalTorso = house.get_node("Interactables/ManananggalLowerTorso") as ManananggalTorso
	var man: ManananggalAI = manananggals[0] as ManananggalAI
	if torso == null:
		push_error("ManananggalLowerTorso missing!")
		get_tree().quit(1)
		return
	player.pickup_item("asin", "Asin (Rock Salt)", "")
	torso.interact(player)
	if not torso.is_salted or man.state != ManananggalAI.State.BANISHED:
		push_error("Manananggal torso salting failed to banish Manananggal!")
		get_tree().quit(1)
		return
	print("[OK] Manananggal torso salting permanently banished Manananggal")

	# 6. Verify Kapre Naliligaw courtyard disorientation
	var kapre: KapreAI = kapres[0] as KapreAI
	kapre.state = KapreAI.State.WATCHING
	kapre.disorient_cooldown = 0.0
	player.global_position = Vector3(3.0, 0.2, 12.0)
	player.is_crouching = false
	player.light_on = true
	await get_tree().process_frame
	await get_tree().process_frame
	if player.disorient_timer <= 0.0:
		push_error("Kapre WATCHING did not trigger Naliligaw disorientation!")
		get_tree().quit(1)
		return
	print("[OK] Kapre Naliligaw disorientation verified (timer=%.1fs)" % player.disorient_timer)

	# 7. Verify Escape Route 2: Back Shed Lumang Tricycle (4 parts)
	var veh: VehicleEscape = house.get_node("Interactables/LumangTricycle") as VehicleEscape
	if veh == null:
		push_error("LumangTricycle missing!")
		get_tree().quit(1)
		return
	for pair in [["battery", "Battery"], ["spark_plug", "Spark Plug"], ["gas_can", "Gas Can"], ["ignition_key", "Ignition Key"]]:
		player.pickup_item(pair[0], pair[1], "")
		veh.interact(player)
	if not veh.is_ready_to_drive():
		push_error("LumangTricycle not ready after 4 parts!")
		get_tree().quit(1)
		return
	print("[OK] Escape Route 2 (Back Shed Tricycle 4/4) verified")

	# 8. Verify Escape Route 3: Santo Altar Orasyon Banishment (3 pages)
	var altar: AltarRitual = house.get_node("NavWorld/SantoAltarRitual") as AltarRitual
	if altar == null:
		push_error("SantoAltarRitual missing!")
		get_tree().quit(1)
		return
	for _i in range(3):
		player.pickup_item("orasyon_page", "Torn Orasyon Page", "")
		altar.interact(player)
	if not altar.is_ritual_ready():
		push_error("SantoAltarRitual not ready after 3 Orasyon pages!")
		get_tree().quit(1)
		return
	print("[OK] Escape Route 3 (Santo Altar Orasyon 3/3 True Ending) verified")

	# 9. Verify Escape Route 1: Tarangkahan Main Gate (3 locks)
	var gate: EscapeGate = house.get_node("Interactables/TarangkahanGate") as EscapeGate
	for pair in [["bolt_cutter", "Bolt Cutter"], ["asin", "Asin"], ["iron_key", "Iron Key"]]:
		player.pickup_item(pair[0], pair[1], "")
		gate.interact(player)
	if not gate.is_fully_unlocked():
		push_error("TarangkahanGate not unlocked!")
		get_tree().quit(1)
		return
	print("[OK] Escape Route 1 (Tarangkahan Main Gate 3/3) verified")

	house.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== ALL PHASE 4 NIGHTMARE FULL-ROSTER TESTS PASSED ===")
	get_tree().quit(0)
