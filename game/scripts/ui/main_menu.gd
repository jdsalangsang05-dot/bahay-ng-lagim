extends Control

@onready var difficulty_option: OptionButton = %DifficultyOption
@onready var difficulty_summary: Label = %DifficultySummary
@onready var status_label: Label = %StatusLabel
@onready var play_button: Button = %PlayButton
@onready var dossier_button: Button = %DossierButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton

@onready var dossier_panel: PanelContainer = %DossierPanel
@onready var dossier_close: Button = %DossierClose

@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var volume_slider: HSlider = %VolumeSlider
@onready var sens_slider: HSlider = %SensSlider
@onready var quality_option: OptionButton = %QualityOption
@onready var touch_check: CheckButton = %TouchCheck
@onready var settings_close: Button = %SettingsClose


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	dossier_panel.visible = false
	settings_panel.visible = false

	difficulty_option.clear()
	difficulty_option.add_item("Easy", GameState.Difficulty.EASY)
	difficulty_option.add_item("Normal", GameState.Difficulty.NORMAL)
	difficulty_option.add_item("Hard", GameState.Difficulty.HARD)
	difficulty_option.add_item("Nightmare", GameState.Difficulty.NIGHTMARE)
	difficulty_option.select(GameState.current_difficulty)
	difficulty_option.item_selected.connect(_on_difficulty_selected)

	play_button.pressed.connect(_on_play_pressed)
	dossier_button.pressed.connect(func() -> void:
		settings_panel.visible = false
		dossier_panel.visible = true
	)
	dossier_close.pressed.connect(func() -> void: dossier_panel.visible = false)

	settings_button.pressed.connect(func() -> void:
		dossier_panel.visible = false
		settings_panel.visible = true
	)
	settings_close.pressed.connect(_on_settings_close)

	quit_button.pressed.connect(_on_quit_pressed)
	if OS.has_feature("web"):
		quit_button.visible = false

	_init_settings_controls()
	_refresh_difficulty_summary()
	AudioManager.set_master_volume_db(GameState.master_volume_db)

	var escapes: int = int(GameState.local_stats.get("total_escapes", 0))
	status_label.text = "v%s · Platform: %s · Escapes: %d · Supabase: %s" % [
		GameState.APP_VERSION,
		GameState.get_platform_tag(),
		escapes,
		"Connected" if SupabaseClient.enabled else "Offline / Local Save",
	]


func _init_settings_controls() -> void:
	volume_slider.value = GameState.master_volume_db
	volume_slider.value_changed.connect(func(v: float) -> void:
		GameState.master_volume_db = v
		AudioManager.set_master_volume_db(v)
	)
	sens_slider.value = GameState.mouse_sensitivity * 1000.0
	sens_slider.value_changed.connect(func(v: float) -> void:
		GameState.mouse_sensitivity = v / 1000.0
	)
	quality_option.clear()
	quality_option.add_item("Low (Fastest Mobile)", 0)
	quality_option.add_item("Medium (Balanced)", 1)
	quality_option.add_item("High (Full Shadows)", 2)
	var q_idx: int = 1
	if GameState.graphics_quality == "low":
		q_idx = 0
	elif GameState.graphics_quality == "high":
		q_idx = 2
	quality_option.select(q_idx)
	quality_option.item_selected.connect(func(idx: int) -> void:
		GameState.graphics_quality = ["low", "medium", "high"][idx]
	)
	touch_check.button_pressed = GameState.force_touch_controls
	touch_check.toggled.connect(func(on: bool) -> void:
		GameState.force_touch_controls = on
	)


func _on_settings_close() -> void:
	GameState.save_settings()
	settings_panel.visible = false


func _on_difficulty_selected(index: int) -> void:
	var diff: GameState.Difficulty = difficulty_option.get_item_id(index) as GameState.Difficulty
	GameState.set_difficulty(diff)
	_refresh_difficulty_summary()


func _refresh_difficulty_summary() -> void:
	var cfg: Dictionary = HauntingDirector.get_difficulty_config(GameState.current_difficulty)
	difficulty_summary.text = str(cfg.get("summary", ""))


func _on_play_pressed() -> void:
	GameState.start_new_run(GameState.current_difficulty)
	get_tree().change_scene_to_file("res://scenes/levels/bahay_house.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
