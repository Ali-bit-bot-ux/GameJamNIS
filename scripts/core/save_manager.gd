class_name SaveManagerScript
extends Node

## Persistent JSON storage for chapter completion records, best times, stars, and user settings.
## In Web builds, Godot maps user:// automatically to IndexedDB/localStorage.

signal settings_changed(key: String, value: Variant)

const DEFAULT_SETTINGS: Dictionary = {
	"muted": false,
	"music_enabled": true,
	"master_volume": 0.85,
	"show_vectors": true,
	"touch_mode": "auto",
}

@export var save_path: String = "user://save_data.json"

var _data: Dictionary = _create_empty_data()


func _ready() -> void:
	load_from_disk()


## Records a chapter completion result, preserving best (lowest) time and highest star count.
func record_chapter_result(chapter_id: String, elapsed_time: float, stars: int) -> void:
	if chapter_id.is_empty():
		return

	var safe_time: float = maxf(0.0, elapsed_time) if is_finite(elapsed_time) else 0.0
	var safe_stars: int = clampi(stars, 1, 3)

	var chapters: Dictionary = _ensure_chapters_dict()
	var existing: Dictionary = chapters.get(chapter_id, {}) as Dictionary
	var was_completed: bool = bool(existing.get("completed", false))
	var prev_best: float = float(existing.get("best_time", 0.0))
	var prev_stars: int = int(existing.get("stars", 0))

	var best_time: float = safe_time
	if was_completed and prev_best > 0.0:
		best_time = minf(prev_best, safe_time)

	var best_stars: int = maxi(prev_stars, safe_stars)

	chapters[chapter_id] = {
		"completed": true,
		"best_time": best_time,
		"stars": best_stars,
	}
	save_to_disk()


## Returns a copy of stored progress for the given chapter_id.
func get_chapter_progress(chapter_id: String) -> Dictionary:
	var chapters: Dictionary = _ensure_chapters_dict()
	if chapters.has(chapter_id) and chapters[chapter_id] is Dictionary:
		var entry: Dictionary = chapters[chapter_id] as Dictionary
		return {
			"completed": bool(entry.get("completed", false)),
			"best_time": float(entry.get("best_time", 0.0)),
			"stars": int(entry.get("stars", 0)),
		}
	return {
		"completed": false,
		"best_time": 0.0,
		"stars": 0,
	}


## Returns true if the given chapter has been completed at least once.
func is_chapter_completed(chapter_id: String) -> bool:
	var prog: Dictionary = get_chapter_progress(chapter_id)
	return bool(prog.get("completed", false))


## Returns a stored user setting or the provided fallback default.
func get_setting(key: String, default_val: Variant = null) -> Variant:
	var settings: Dictionary = _ensure_settings_dict()
	if settings.has(key):
		return settings[key]
	if default_val != null:
		return default_val
	if DEFAULT_SETTINGS.has(key):
		return DEFAULT_SETTINGS[key]
	return null


## Updates a user setting, emits settings_changed, and persists to disk.
func set_setting(key: String, val: Variant) -> void:
	var settings: Dictionary = _ensure_settings_dict()
	settings[key] = val
	settings_changed.emit(key, val)
	save_to_disk()


## Serializes current progress and settings to JSON at save_path.
func save_to_disk() -> bool:
	if save_path.is_empty():
		return false

	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false

	file.store_string(JSON.stringify(_data, "\t"))
	file.close()
	return true


## Loads progress and settings from save_path if present and valid JSON.
func load_from_disk() -> bool:
	if save_path.is_empty() or not FileAccess.file_exists(save_path):
		return false

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false

	var raw_text: String = file.get_as_text()
	file.close()

	if raw_text.is_empty():
		return false

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return false

	var parsed_dict: Dictionary = parsed as Dictionary
	var next_data: Dictionary = _create_empty_data()

	if parsed_dict.has("chapters") and parsed_dict["chapters"] is Dictionary:
		var raw_chapters: Dictionary = parsed_dict["chapters"] as Dictionary
		var target_chapters: Dictionary = next_data["chapters"] as Dictionary
		for cid: Variant in raw_chapters.keys():
			var key_str: String = str(cid)
			var val: Variant = raw_chapters[cid]
			if val is Dictionary:
				var entry: Dictionary = val as Dictionary
				target_chapters[key_str] = {
					"completed": bool(entry.get("completed", false)),
					"best_time": maxf(0.0, float(entry.get("best_time", 0.0))),
					"stars": clampi(int(entry.get("stars", 0)), 0, 3),
				}

	if parsed_dict.has("settings") and parsed_dict["settings"] is Dictionary:
		var raw_settings: Dictionary = parsed_dict["settings"] as Dictionary
		var target_settings: Dictionary = next_data["settings"] as Dictionary
		for skey: Variant in raw_settings.keys():
			target_settings[str(skey)] = raw_settings[skey]

	_data = next_data
	return true


## Clears all in-memory chapter progress and restores default settings.
func reset_progress() -> void:
	_data = _create_empty_data()


static func _create_empty_data() -> Dictionary:
	return {
		"chapters": {},
		"settings": DEFAULT_SETTINGS.duplicate(true),
	}


func _ensure_chapters_dict() -> Dictionary:
	if not _data.has("chapters") or not (_data["chapters"] is Dictionary):
		_data["chapters"] = {}
	return _data["chapters"] as Dictionary


func _ensure_settings_dict() -> Dictionary:
	if not _data.has("settings") or not (_data["settings"] is Dictionary):
		_data["settings"] = DEFAULT_SETTINGS.duplicate(true)
	return _data["settings"] as Dictionary
