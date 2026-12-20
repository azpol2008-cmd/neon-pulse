extends Node

const SAVE_PATH := "user://neon_pulse_save.cfg"

var best_score: int = 0
var best_time: float = 0.0
var total_kills: int = 0
var best_level: int = 1
var muted: bool = false
var crt_enabled: bool = true

func _ready() -> void:
	load_data()

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("stats", "best_score", 0))
		best_time = float(cfg.get_value("stats", "best_time", 0.0))
		total_kills = int(cfg.get_value("stats", "total_kills", 0))
		best_level = int(cfg.get_value("stats", "best_level", 1))
		muted = bool(cfg.get_value("settings", "muted", false))
		crt_enabled = bool(cfg.get_value("settings", "crt_enabled", true))

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "best_score", best_score)
	cfg.set_value("stats", "best_time", best_time)
	cfg.set_value("stats", "total_kills", total_kills)
	cfg.set_value("stats", "best_level", best_level)
	cfg.set_value("settings", "muted", muted)
	cfg.set_value("settings", "crt_enabled", crt_enabled)
	cfg.save(SAVE_PATH)

func record_run(score: int, time_sec: float, kills: int, level: int) -> bool:
	var is_new_record := false
	if score > best_score:
		best_score = score
		is_new_record = true
	if time_sec > best_time:
		best_time = time_sec
	if level > best_level:
		best_level = level
	total_kills += kills
	save_data()
	return is_new_record
