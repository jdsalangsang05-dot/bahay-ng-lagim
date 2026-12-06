extends Node

## Manages difficulty selection, run lifecycle, night counter, and offline local saves.

enum Difficulty {
	EASY,
	NORMAL,
	HARD,
	NIGHTMARE,
}

const APP_VERSION: String = "0.1.0-alpha"
const SETTINGS_PATH: String = "user://settings.cfg"
const STATS_PATH: String = "user://local_stats.json"

signal difficulty_changed(new_difficulty: Difficulty)
signal night_changed(current_night: int, max_nights: int)
signal run_started(difficulty: Difficulty, active_creatures: Array[String])
signal run_ended(outcome: String, details: Dictionary)

var current_difficulty: Difficulty = Difficulty.NORMAL
var current_night: int = 1
var max_nights: int = 5
var run_active: bool = false
var run_start_unix: float = 0.0
var active_creatures: Array[String] = []
var last_killer: String = ""
var escape_route_used: String = ""

# User settings
var master_volume_db: float = 0.0
var mouse_sensitivity: float = 0.0025
var touch_sensitivity: float = 0.004
var force_touch_controls: bool = false
var graphics_quality: String = "medium" # low, medium, high

var local_stats: Dictionary = {
	"total_runs": 0,
	"total_escapes": 0,
	"best_times": {},
}


func _ready() -> void:
	load_settings()
	load_local_stats()


func set_difficulty(diff: Difficulty) -> void:
	current_difficulty = diff
	difficulty_changed.emit(diff)


func get_difficulty_key(diff: Difficulty = current_difficulty) -> String:
	match diff:
		Difficulty.EASY:
			return "easy"
		Difficulty.NORMAL:
			return "normal"
		Difficulty.HARD:
			return "hard"
		Difficulty.NIGHTMARE:
			return "nightmare"
	return "normal"


func get_difficulty_label(diff: Difficulty = current_difficulty) -> String:
	match diff:
		Difficulty.EASY:
			return "Easy"
		Difficulty.NORMAL:
			return "Normal"
		Difficulty.HARD:
			return "Hard"
		Difficulty.NIGHTMARE:
			return "Nightmare"
	return "Normal"


func is_mobile_platform() -> bool:
	return force_touch_controls or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()


func get_platform_tag() -> String:
	if OS.has_feature("android"):
		return "android"
	if OS.has_feature("ios"):
		return "ios"
	if OS.has_feature("web"):
		return "web_ios" if DisplayServer.is_touchscreen_available() else "web"
	if OS.has_feature("windows"):
		return "windows"
	return OS.get_name().to_lower()


func start_new_run(diff: Difficulty = current_difficulty) -> void:
	current_difficulty = diff
	var config: Dictionary = HauntingDirector.get_difficulty_config(diff)
	max_nights = int(config.get("max_nights", 5))
	current_night = 1
	run_active = true
	run_start_unix = Time.get_unix_time_from_system()
	last_killer = ""
	escape_route_used = ""
	active_creatures = HauntingDirector.roll_run_creatures(diff)
	local_stats["total_runs"] = int(local_stats.get("total_runs", 0)) + 1
	save_local_stats()
	night_changed.emit(current_night, max_nights)
	run_started.emit(diff, active_creatures)


func on_player_caught(creature_id: String) -> bool:
	## Advances to the next night. Returns true if the player has nights remaining, false on final Game Over.
	last_killer = creature_id
	if current_night < max_nights:
		current_night += 1
		night_changed.emit(current_night, max_nights)
		return true
	end_run("died", "", creature_id)
	return false


func end_run(outcome: String, route: String = "", killer: String = "") -> void:
	if not run_active:
		return
	run_active = false
	escape_route_used = route
	if killer != "":
		last_killer = killer

	var duration_sec: int = maxi(1, int(round(Time.get_unix_time_from_system() - run_start_unix)))
	var diff_key: String = get_difficulty_key()

	if outcome == "escaped":
		local_stats["total_escapes"] = int(local_stats.get("total_escapes", 0)) + 1
		var best_times: Dictionary = local_stats.get("best_times", {})
		if not best_times.has(diff_key) or duration_sec < int(best_times[diff_key]):
			best_times[diff_key] = duration_sec
			local_stats["best_times"] = best_times
	save_local_stats()

	var payload: Dictionary = {
		"platform": get_platform_tag(),
		"difficulty": diff_key,
		"active_creatures": active_creatures,
		"outcome": outcome,
		"escape_route": route if route != "" else null,
		"killed_by_creature": last_killer if outcome == "died" and last_killer != "" else null,
		"nights_survived": current_night,
		"duration_seconds": duration_sec,
		"app_version": APP_VERSION,
	}
	SupabaseClient.submit_game_run(payload)
	run_ended.emit(outcome, payload)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume_db", master_volume_db)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "touch_sensitivity", touch_sensitivity)
	cfg.set_value("controls", "force_touch_controls", force_touch_controls)
	cfg.set_value("graphics", "quality", graphics_quality)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume_db = float(cfg.get_value("audio", "master_volume_db", 0.0))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", 0.0025))
	touch_sensitivity = float(cfg.get_value("controls", "touch_sensitivity", 0.004))
	force_touch_controls = bool(cfg.get_value("controls", "force_touch_controls", false))
	graphics_quality = str(cfg.get_value("graphics", "quality", "medium"))


func save_local_stats() -> void:
	var file := FileAccess.open(STATS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(local_stats, "\t"))


func load_local_stats() -> void:
	if not FileAccess.file_exists(STATS_PATH):
		return
	var file := FileAccess.open(STATS_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		local_stats = parsed
