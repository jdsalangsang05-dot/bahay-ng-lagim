extends Node

## Lightweight, offline-safe HTTPS client for the dedicated Bahay ng Lagim Supabase project.
## Reads res://supabase_config.cfg if present (gitignored). Never blocks or crashes when offline.

const CONFIG_PATH: String = "res://supabase_config.cfg"

signal leaderboard_loaded(entries: Array)
signal request_completed(endpoint: String, ok: bool)

var supabase_url: String = ""
var supabase_anon_key: String = ""
var enabled: bool = false


func _ready() -> void:
	_load_config()


func _load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		enabled = false
		return
	supabase_url = str(cfg.get_value("supabase", "url", "")).strip_edges().trim_suffix("/")
	supabase_anon_key = str(cfg.get_value("supabase", "anon_key", "")).strip_edges()
	enabled = supabase_url != "" and supabase_anon_key != ""


func submit_game_run(payload: Dictionary) -> void:
	if not enabled:
		return
	_post_json("/rest/v1/game_runs", payload)


func submit_leaderboard_entry(player_name: String, difficulty: String, escape_route: String, duration_seconds: int, platform: String) -> void:
	if not enabled:
		return
	var clean_name: String = player_name.strip_edges().substr(0, 24)
	if clean_name == "":
		clean_name = "Anonymous"
	var payload: Dictionary = {
		"player_name": clean_name,
		"difficulty": difficulty,
		"escape_route": escape_route,
		"duration_seconds": maxi(1, duration_seconds),
		"platform": platform,
	}
	_post_json("/rest/v1/leaderboard_entries", payload)


func submit_bug_report(message: String, difficulty: String = "") -> void:
	if not enabled:
		return
	var payload: Dictionary = {
		"platform": GameState.get_platform_tag(),
		"difficulty": difficulty if difficulty != "" else GameState.get_difficulty_key(),
		"message": message.strip_edges().substr(0, 1000),
		"app_version": GameState.APP_VERSION,
	}
	_post_json("/rest/v1/bug_reports", payload)


func fetch_leaderboard(difficulty: String = "normal", limit: int = 10) -> void:
	if not enabled:
		leaderboard_loaded.emit([])
		return
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		var entries: Array = []
		if response_code >= 200 and response_code < 300:
			var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Array:
				entries = parsed
		leaderboard_loaded.emit(entries)
		req.queue_free()
	)
	var url: String = "%s/rest/v1/leaderboard_entries?difficulty=eq.%s&order=duration_seconds.asc&limit=%d" % [supabase_url, difficulty, limit]
	var headers := PackedStringArray([
		"apikey: " + supabase_anon_key,
		"Authorization: Bearer " + supabase_anon_key,
		"Accept: application/json",
	])
	if req.request(url, headers, HTTPClient.METHOD_GET) != OK:
		leaderboard_loaded.emit([])
		req.queue_free()


func _post_json(endpoint: String, payload: Dictionary) -> void:
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		var ok: bool = response_code >= 200 and response_code < 300
		request_completed.emit(endpoint, ok)
		req.queue_free()
	)
	var headers := PackedStringArray([
		"apikey: " + supabase_anon_key,
		"Authorization: Bearer " + supabase_anon_key,
		"Content-Type: application/json",
		"Prefer: return=minimal",
	])
	var err: Error = req.request(supabase_url + endpoint, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		request_completed.emit(endpoint, false)
		req.queue_free()
