extends Node

## Central AI & Unpredictability Coordinator ("Haunting Director").
## Controls difficulty scaling, randomized creature rosters, sound propagation,
## tension pacing, and dynamic environmental haunt events.

enum TensionPhase {
	CALM,
	BUILDUP,
	STALK,
	PEAK,
}

signal noise_emitted(world_position: Vector3, radius: float, intensity: float, source_tag: String)
signal haunt_event_triggered(event_id: String, metadata: Dictionary)
signal tension_phase_changed(new_phase: TensionPhase)

const DIFFICULTY_PRESETS: Dictionary = {
	GameState.Difficulty.EASY: {
		"max_nights": 5,
		"speed_mult": 0.75,
		"hearing_mult": 0.75,
		"darkness_level": 0.35,
		"hiding_memory": 0.15,
		"dynamic_events_enabled": false,
		"duwende_enabled": false,
		"summary": "5 Nights · 1 randomized threat · Slower stalkers · Forgiving hearing & brighter moonlight",
	},
	GameState.Difficulty.NORMAL: {
		"max_nights": 5,
		"speed_mult": 1.0,
		"hearing_mult": 1.0,
		"darkness_level": 0.6,
		"hiding_memory": 0.45,
		"dynamic_events_enabled": true,
		"duwende_enabled": false,
		"summary": "5 Nights · 1 primary + 1 secondary randomized threat · Balanced stealth & dynamic scares",
	},
	GameState.Difficulty.HARD: {
		"max_nights": 4,
		"speed_mult": 1.2,
		"hearing_mult": 1.25,
		"darkness_level": 0.8,
		"hiding_memory": 0.75,
		"dynamic_events_enabled": true,
		"duwende_enabled": true,
		"summary": "4 Nights · 2 threats + Kapre yard hazard · Brownouts, Duwende mischief & smart hiding checks",
	},
	GameState.Difficulty.NIGHTMARE: {
		"max_nights": 3,
		"speed_mult": 1.35,
		"hearing_mult": 1.45,
		"darkness_level": 0.95,
		"hiding_memory": 0.95,
		"dynamic_events_enabled": true,
		"duwende_enabled": true,
		"summary": "3 Nights · Full folklore roster active · Pitch-black interior · Relentless adaptive AI",
	},
}

const HAUNT_EVENTS: Array[String] = [
	"alulong_dog_howl",
	"capiz_window_rattle",
	"lamp_flicker",
	"brownout_surge",
	"phantom_footsteps_upstairs",
	"santo_head_turn",
	"distant_whisper",
]

var rng := RandomNumberGenerator.new()
var current_phase: TensionPhase = TensionPhase.CALM
var phase_timer: float = 0.0
var event_timer: float = 25.0
var hiding_spot_usage: Dictionary = {} # spot_id -> count


func _ready() -> void:
	rng.randomize()


func _process(delta: float) -> void:
	if not GameState.run_active:
		return

	var config: Dictionary = get_difficulty_config(GameState.current_difficulty)
	phase_timer -= delta
	if phase_timer <= 0.0:
		_advance_tension_phase()

	if bool(config.get("dynamic_events_enabled", false)):
		event_timer -= delta
		if event_timer <= 0.0:
			_trigger_random_haunt_event()
			var base_cooldown: float = 32.0 if GameState.current_difficulty == GameState.Difficulty.NORMAL else 20.0
			event_timer = rng.randf_range(base_cooldown * 0.65, base_cooldown * 1.35)


func get_difficulty_config(diff: GameState.Difficulty) -> Dictionary:
	return DIFFICULTY_PRESETS.get(diff, DIFFICULTY_PRESETS[GameState.Difficulty.NORMAL])


func roll_run_creatures(diff: GameState.Difficulty) -> Array[String]:
	rng.randomize()
	hiding_spot_usage.clear()
	current_phase = TensionPhase.CALM
	phase_timer = 18.0

	match diff:
		GameState.Difficulty.EASY:
			var pool: Array[String] = ["aswang", "manananggal"]
			return [pool[rng.randi_range(0, pool.size() - 1)]]
		GameState.Difficulty.NORMAL:
			var primaries: Array[String] = ["aswang", "manananggal"]
			var primary: String = primaries[rng.randi_range(0, primaries.size() - 1)]
			var secondaries: Array[String] = ["tiyanak"]
			if primary == "aswang":
				secondaries.append("manananggal")
			else:
				secondaries.append("aswang")
			var secondary: String = secondaries[rng.randi_range(0, secondaries.size() - 1)]
			return [primary, secondary]
		GameState.Difficulty.HARD:
			var roster: Array[String] = ["aswang", "manananggal", "tiyanak"]
			roster.shuffle()
			return [roster[0], roster[1], "kapre", "duwende"]
		GameState.Difficulty.NIGHTMARE:
			return ["aswang", "manananggal", "tiyanak", "kapre", "duwende"]
	return ["aswang", "tiyanak"]


func emit_noise(world_position: Vector3, base_radius: float, intensity: float = 1.0, source_tag: String = "generic") -> void:
	var config: Dictionary = get_difficulty_config(GameState.current_difficulty)
	var scaled_radius: float = base_radius * float(config.get("hearing_mult", 1.0))
	noise_emitted.emit(world_position, scaled_radius, intensity, source_tag)


func record_hiding_spot_use(spot_id: String) -> float:
	## Returns suspicion score (0.0 to 1.0) indicating how likely a stalker is to check this spot.
	var uses: int = int(hiding_spot_usage.get(spot_id, 0)) + 1
	hiding_spot_usage[spot_id] = uses
	var memory_weight: float = float(get_difficulty_config(GameState.current_difficulty).get("hiding_memory", 0.45))
	return clampf(float(uses - 1) * 0.3 * memory_weight, 0.0, 0.95)


func _advance_tension_phase() -> void:
	match current_phase:
		TensionPhase.CALM:
			current_phase = TensionPhase.BUILDUP
			phase_timer = rng.randf_range(20.0, 35.0)
		TensionPhase.BUILDUP:
			current_phase = TensionPhase.STALK
			phase_timer = rng.randf_range(25.0, 45.0)
		TensionPhase.STALK:
			current_phase = TensionPhase.PEAK
			phase_timer = rng.randf_range(15.0, 25.0)
		TensionPhase.PEAK:
			current_phase = TensionPhase.CALM
			phase_timer = rng.randf_range(18.0, 30.0)
	tension_phase_changed.emit(current_phase)


func _trigger_random_haunt_event() -> void:
	var event_id: String = HAUNT_EVENTS[rng.randi_range(0, HAUNT_EVENTS.size() - 1)]
	haunt_event_triggered.emit(event_id, {"phase": current_phase, "night": GameState.current_night})
