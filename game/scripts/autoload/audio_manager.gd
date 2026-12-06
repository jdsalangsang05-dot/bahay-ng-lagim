extends Node

## Audio management & Philippine folklore sound helpers.
## Includes the signature Tiktik/Aswang inverted volume formula:
## louder when far away, eerily quieter when dangerously close.


func set_master_volume_db(db: float) -> void:
	var idx: int = AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, db)


func compute_tiktik_volume_db(distance_meters: float, min_dist: float = 2.0, max_dist: float = 24.0) -> float:
	## Folklore twist: closer Tiktik = softer whisper (-22 dB); farther Tiktik = louder call (-2 dB).
	## Beyond max_dist it fades back out so distant patrols stay believable.
	if distance_meters <= max_dist:
		var t: float = clampf((distance_meters - min_dist) / maxf(0.01, max_dist - min_dist), 0.0, 1.0)
		return lerpf(-22.0, -2.0, t)
	var fade_t: float = clampf((distance_meters - max_dist) / 18.0, 0.0, 1.0)
	return lerpf(-2.0, -40.0, fade_t)
