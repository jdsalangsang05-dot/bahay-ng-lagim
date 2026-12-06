extends CanvasLayer

## Gameplay HUD, Mobile Touch Controls (virtual joystick + touch look + action buttons),
## Night Transition Banner, Pause Menu, Victory (with Leaderboard submit), and Game Over screens.

@onready var night_label: Label = %NightLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var prompt_label: Label = %PromptLabel
@onready var toast_label: Label = %ToastLabel
@onready var held_item_label: Label = %HeldItemLabel
@onready var state_label: Label = %StateLabel
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var pause_btn: Button = %PauseButton
@onready var danger_overlay: ColorRect = %DangerOverlay

@onready var touch_overlay: Control = %TouchOverlay
@onready var joy_zone: Control = %JoyZone
@onready var joy_knob: ColorRect = %JoyKnob
@onready var btn_interact: Button = %TouchInteract
@onready var btn_crouch: Button = %TouchCrouch
@onready var btn_lamp: Button = %TouchLamp
@onready var btn_use: Button = %TouchUse
@onready var btn_drop: Button = %TouchDrop

@onready var banner_overlay: ColorRect = %BannerOverlay
@onready var banner_title: Label = %BannerTitle
@onready var banner_sub: Label = %BannerSub

@onready var pause_panel: PanelContainer = %PausePanel
@onready var resume_btn: Button = %ResumeButton
@onready var toggle_touch_btn: Button = %ToggleTouchButton
@onready var quality_btn: Button = %QualityButton
@onready var restart_btn: Button = %RestartButton
@onready var menu_btn: Button = %MenuButton

@onready var end_panel: PanelContainer = %EndPanel
@onready var end_title: Label = %EndTitle
@onready var end_details: Label = %EndDetails
@onready var leaderboard_row: HBoxContainer = %LeaderboardRow
@onready var player_name_input: LineEdit = %PlayerNameInput
@onready var submit_score_btn: Button = %SubmitScoreButton
@onready var end_retry_btn: Button = %EndRetryButton
@onready var end_menu_btn: Button = %EndMenuButton

var _player: PlayerController = null
var _level: Node = null
var _toast_timer: float = 0.0
var _banner_timer: float = 0.0
var _jumpscare_flash_timer: float = 0.0
var _is_paused: bool = false
var _last_escape_route: String = ""
var _last_elapsed_sec: int = 0

var _gate_done: int = 0
var _vehicle_done: int = 0
var _orasyon_done: int = 0

# Touch tracking
var _joy_touch_id: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _look_touch_id: int = -1


func _ready() -> void:
	pause_panel.visible = false
	end_panel.visible = false
	banner_overlay.visible = false
	toast_label.text = ""
	prompt_label.text = ""

	pause_btn.pressed.connect(_toggle_pause)
	resume_btn.pressed.connect(_toggle_pause)
	toggle_touch_btn.pressed.connect(_on_toggle_touch_controls)
	quality_btn.pressed.connect(_on_cycle_quality)
	restart_btn.pressed.connect(_on_restart_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)

	end_retry_btn.pressed.connect(_on_restart_pressed)
	end_menu_btn.pressed.connect(_on_menu_pressed)
	submit_score_btn.pressed.connect(_on_submit_score)

	btn_interact.pressed.connect(func() -> void:
		if _player: _player.trigger_interact()
	)
	btn_crouch.pressed.connect(func() -> void:
		if _player: _player.toggle_crouch()
	)
	btn_lamp.pressed.connect(func() -> void:
		if _player: _player.toggle_light()
	)
	btn_use.pressed.connect(func() -> void:
		if _player: _player.trigger_use_item()
	)
	btn_drop.pressed.connect(func() -> void:
		if _player: _player.trigger_drop_item()
	)

	_refresh_touch_visibility()
	_refresh_quality_button()
	_update_night_label(GameState.current_night, GameState.max_nights)
	_refresh_objectives_label()


func bind_level(level: Node) -> void:
	_level = level


func bind_player(player: PlayerController) -> void:
	_player = player
	_player.prompt_changed.connect(func(txt: String) -> void: prompt_label.text = txt)
	_player.held_item_changed.connect(_on_held_item_changed)
	_player.stamina_changed.connect(func(ratio: float) -> void: stamina_bar.value = ratio * 100.0)
	_player.state_changed.connect(_on_player_state_changed)
	_player.status_message.connect(show_status_toast)
	_player.danger_proximity_changed.connect(_on_danger_proximity_changed)


func _on_danger_proximity_changed(intensity: float) -> void:
	if danger_overlay and _jumpscare_flash_timer <= 0.0:
		var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012)
		danger_overlay.color = Color(0.45, 0.02, 0.02, clampf(intensity * 0.34 * pulse, 0.0, 0.38))


func trigger_jumpscare_flash() -> void:
	_jumpscare_flash_timer = 0.68
	if danger_overlay:
		danger_overlay.color = Color(0.75, 0.02, 0.02, 0.78)


func _process(delta: float) -> void:
	if _jumpscare_flash_timer > 0.0:
		_jumpscare_flash_timer -= delta
		if danger_overlay:
			danger_overlay.color = Color(0.75, 0.02, 0.02, clampf(_jumpscare_flash_timer, 0.0, 0.75))
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_label.text = ""
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_overlay.visible = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not end_panel.visible:
		_toggle_pause()
		return

	if not touch_overlay.visible or _is_paused or end_panel.visible or not _player:
		return

	# Multi-touch virtual joystick (left side) + touch swipe look (right side)
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var half_x: float = get_viewport().get_visible_rect().size.x * 0.45
		if touch.pressed:
			if touch.position.x <= half_x and _joy_touch_id == -1:
				_joy_touch_id = touch.index
				_joy_center = touch.position
			elif touch.position.x > half_x and _look_touch_id == -1:
				_look_touch_id = touch.index
		else:
			if touch.index == _joy_touch_id:
				_joy_touch_id = -1
				_player.touch_move_vec = Vector2.ZERO
				_player.touch_sprint = false
				_reset_joy_knob()
			elif touch.index == _look_touch_id:
				_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_touch_id:
			var offset: Vector2 = drag.position - _joy_center
			var max_radius: float = 75.0
			var clamped: Vector2 = offset.limit_length(max_radius)
			var norm: Vector2 = clamped / max_radius
			_player.touch_move_vec = norm
			_player.touch_sprint = norm.length() > 0.85
			joy_knob.position = (joy_zone.size * 0.5) + clamped * 0.65 - (joy_knob.size * 0.5)
		elif drag.index == _look_touch_id:
			_player.apply_look_delta(drag.relative * GameState.touch_sensitivity)


func _reset_joy_knob() -> void:
	joy_knob.position = (joy_zone.size * 0.5) - (joy_knob.size * 0.5)


func _refresh_touch_visibility() -> void:
	var show_touch: bool = GameState.is_mobile_platform()
	touch_overlay.visible = show_touch
	toggle_touch_btn.text = "Touch Controls: %s" % ("ON" if show_touch else "OFF")


func _on_toggle_touch_controls() -> void:
	GameState.force_touch_controls = not GameState.force_touch_controls
	GameState.save_settings()
	_refresh_touch_visibility()


func _refresh_quality_button() -> void:
	if quality_btn:
		quality_btn.text = "Graphics: %s" % GameState.graphics_quality.capitalize()


func _on_cycle_quality() -> void:
	match GameState.graphics_quality:
		"low":
			GameState.graphics_quality = "medium"
		"medium":
			GameState.graphics_quality = "high"
		_:
			GameState.graphics_quality = "low"
	GameState.save_settings()
	_refresh_quality_button()
	if _level and _level.has_method("apply_graphics_quality"):
		_level.call("apply_graphics_quality")


func _update_night_label(night: int, max_n: int) -> void:
	night_label.text = "GABI %d / %d  ·  %s" % [night, max_n, GameState.get_difficulty_label().to_upper()]


func update_gate_objectives(chains_cut: bool, seal_broken: bool, padlock_open: bool) -> void:
	_gate_done = int(chains_cut) + int(seal_broken) + int(padlock_open)
	_refresh_objectives_label()


func update_vehicle_objectives(done_count: int, _total_count: int) -> void:
	_vehicle_done = done_count
	_refresh_objectives_label()


func update_orasyon_objectives(placed_count: int, _required_count: int) -> void:
	_orasyon_done = placed_count
	_refresh_objectives_label()


func _refresh_objectives_label() -> void:
	var lines: Array[String] = [
		"ESCAPE ROUTES (Choose 1):",
		"• Tarangkahan Gate: %d / 3" % _gate_done,
		"• Shed Tricycle: %d / 4" % _vehicle_done,
		"• Santo Altar Orasyon: %d / 3" % _orasyon_done,
	]
	objective_label.text = "\n".join(lines)


func _on_held_item_changed(_item_id: String, display_name: String) -> void:
	held_item_label.text = "HELD: %s" % (display_name if display_name != "" else "Empty Hands")


func _on_player_state_changed(is_crouching: bool, is_hidden: bool, light_on: bool) -> void:
	var posture: String = "HIDDEN" if is_hidden else ("CROUCHING (Quiet)" if is_crouching else "STANDING")
	var lamp: String = "GASERA: ON" if light_on else "GASERA: OFF"
	state_label.text = "%s  ·  %s" % [posture, lamp]


func show_status_toast(text: String) -> void:
	toast_label.text = text
	_toast_timer = 3.5


func show_night_banner(night: int, max_n: int) -> void:
	_update_night_label(night, max_n)
	banner_title.text = "GABI %d" % night
	banner_sub.text = "Bago Mag-Umaga — Escape the Bahay na Bato"
	banner_overlay.visible = true
	_banner_timer = 2.6


func show_caught_transition(next_night: int, max_n: int) -> void:
	_update_night_label(next_night, max_n)
	banner_title.text = "YOU WERE CAUGHT..."
	banner_sub.text = "Waking up on GABI %d / %d" % [next_night, max_n]
	banner_overlay.visible = true
	_banner_timer = 2.4


func show_victory(route_id: String, elapsed_sec: int) -> void:
	_last_escape_route = route_id
	_last_elapsed_sec = elapsed_sec
	var mins: int = elapsed_sec / 60
	var secs: int = elapsed_sec % 60
	var route_title: String = "Tarangkahan Main Gate"
	if route_id == "vehicle":
		route_title = "Back Shed Lumang Tricycle"
	elif route_id == "orasyon":
		route_title = "Dawn Orasyon Banishment (True Ending!)"
	end_title.text = "NAKALIGTAS KA BAGO MAG-UMAGA!"
	end_details.text = "Ending: %s\nDifficulty: %s · Time: %02d:%02d (%d / %d nights used)." % [
		route_title,
		GameState.get_difficulty_label(),
		mins,
		secs,
		GameState.current_night,
		GameState.max_nights,
	]
	leaderboard_row.visible = SupabaseClient.enabled
	submit_score_btn.disabled = false
	submit_score_btn.text = "Submit Time"
	end_panel.visible = true


func show_game_over(killer_id: String) -> void:
	end_title.text = "KINAIN NG DILIM"
	end_details.text = "You did not survive the 5 nights.\nClaimed by: %s (%s)" % [
		killer_id.capitalize(),
		GameState.get_difficulty_label(),
	]
	leaderboard_row.visible = false
	end_panel.visible = true


func _on_submit_score() -> void:
	SupabaseClient.submit_leaderboard_entry(
		player_name_input.text,
		GameState.get_difficulty_key(),
		_last_escape_route,
		_last_elapsed_sec,
		GameState.get_platform_tag()
	)
	submit_score_btn.disabled = true
	submit_score_btn.text = "Submitted!"


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	get_tree().paused = _is_paused
	pause_panel.visible = _is_paused
	if _player:
		if _is_paused:
			_player.release_mouse()
		else:
			_player.capture_mouse_if_desktop()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	GameState.start_new_run(GameState.current_difficulty)
	get_tree().change_scene_to_file("res://scenes/levels/bahay_house.tscn")


func _on_menu_pressed() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if GameState.run_active:
		GameState.end_run("abandoned")
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
