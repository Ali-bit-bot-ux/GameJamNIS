class_name SaveManagerScript
extends Node

## Persistent JSON storage for chapter completion records, best times, stars, and user settings.
## In Web builds, Godot maps user:// automatically to IndexedDB/localStorage.

signal settings_changed(key: String, value: Variant)

const DEFAULT_SETTINGS: Dictionary = {
	"muted": false,
	"music_enabled": true,
	"master_volume": 0.85,
	"music_volume": 0.6,
	"sfx_volume": 0.9,
	"show_vectors": true,
	"touch_mode": "auto",
	"large_font": false,
	"colorblind_mode": false,
	"language": "ru",
}

@export var save_path: String = "user://save_data.json"

var _data: Dictionary = _create_empty_data()


func _ready() -> void:
	load_from_disk()


## Computes a school grade string ("5+", "5", "4", "3") from star count and flawless status.
static func compute_grade(stars: int, flawless: bool) -> String:
	if stars >= 3 and flawless:
		return "5+"
	if stars >= 3:
		return "5"
	if stars == 2:
		return "4"
	return "3"


## Records a chapter completion result, preserving best (lowest) time, highest star count,
## flawless status, minimal law switches, and computed school grade.
func record_chapter_result(
	chapter_id: String,
	elapsed_time: float,
	stars: int,
	law_switches: int = -1,
	flawless: bool = false
) -> void:
	if chapter_id.is_empty():
		return

	var safe_time: float = maxf(0.0, elapsed_time) if is_finite(elapsed_time) else 0.0
	var safe_stars: int = clampi(stars, 1, 3)

	var chapters: Dictionary = _ensure_chapters_dict()
	var existing: Dictionary = chapters.get(chapter_id, {}) as Dictionary
	var was_completed: bool = bool(existing.get("completed", false))
	var prev_best: float = float(existing.get("best_time", 0.0))
	var prev_stars: int = int(existing.get("stars", 0))
	var prev_flawless: bool = bool(existing.get("flawless", false))
	var prev_switches: int = int(existing.get("best_switches", -1))

	var best_time: float = safe_time
	if was_completed and prev_best > 0.0:
		best_time = minf(prev_best, safe_time)

	var best_stars: int = maxi(prev_stars, safe_stars)
	var best_flawless: bool = prev_flawless or flawless
	var best_switches: int = prev_switches
	if law_switches >= 0:
		best_switches = law_switches if prev_switches < 0 else mini(prev_switches, law_switches)
	var grade: String = compute_grade(best_stars, best_flawless)

	chapters[chapter_id] = {
		"completed": true,
		"best_time": best_time,
		"stars": best_stars,
		"grade": grade,
		"flawless": best_flawless,
		"best_switches": best_switches,
	}
	save_to_disk()


## Returns a copy of stored progress for the given chapter_id.
func get_chapter_progress(chapter_id: String) -> Dictionary:
	var chapters: Dictionary = _ensure_chapters_dict()
	if chapters.has(chapter_id) and chapters[chapter_id] is Dictionary:
		var entry: Dictionary = chapters[chapter_id] as Dictionary
		var completed: bool = bool(entry.get("completed", false))
		var stars: int = int(entry.get("stars", 0))
		var flawless: bool = bool(entry.get("flawless", false))
		var grade: String = str(entry.get("grade", ""))
		if completed and grade.is_empty():
			grade = compute_grade(stars, flawless)
		return {
			"completed": completed,
			"best_time": float(entry.get("best_time", 0.0)),
			"stars": stars,
			"grade": grade,
			"flawless": flawless,
			"best_switches": int(entry.get("best_switches", -1)),
		}
	return {
		"completed": false,
		"best_time": 0.0,
		"stars": 0,
		"grade": "",
		"flawless": false,
		"best_switches": -1,
	}


## Aggregates progress across the supplied chapter IDs for the "Дневник оценок" screen.
func get_journal_summary(chapter_ids: Array) -> Dictionary:
	var entries: Array[Dictionary] = []
	var completed_count: int = 0
	var total_stars: int = 0
	var flawless_count: int = 0
	var grade_sum: float = 0.0

	for raw_cid: Variant in chapter_ids:
		var cid: String = str(raw_cid)
		var prog: Dictionary = get_chapter_progress(cid)
		var completed: bool = bool(prog.get("completed", false))
		var stars: int = int(prog.get("stars", 0))
		var flawless: bool = bool(prog.get("flawless", false))
		var grade: String = str(prog.get("grade", ""))
		if completed:
			completed_count += 1
			total_stars += stars
			if flawless:
				flawless_count += 1
			if grade == "5+" or grade == "5":
				grade_sum += 5.0
			elif grade == "4":
				grade_sum += 4.0
			else:
				grade_sum += 3.0
		entries.append({
			"chapter_id": cid,
			"completed": completed,
			"best_time": float(prog.get("best_time", 0.0)),
			"stars": stars,
			"grade": grade,
			"flawless": flawless,
			"best_switches": int(prog.get("best_switches", -1)),
		})

	var total_count: int = chapter_ids.size()
	var average_grade: float = (grade_sum / float(completed_count)) if completed_count > 0 else 0.0
	return {
		"completed_count": completed_count,
		"total_count": total_count,
		"total_stars": total_stars,
		"max_stars": total_count * 3,
		"flawless_count": flawless_count,
		"average_grade": average_grade,
		"entries": entries,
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
				var completed: bool = bool(entry.get("completed", false))
				var stars: int = clampi(int(entry.get("stars", 0)), 0, 3)
				var flawless: bool = bool(entry.get("flawless", false))
				var grade: String = str(entry.get("grade", ""))
				if completed and grade.is_empty():
					grade = compute_grade(stars, flawless)
				var best_switches: int = int(entry.get("best_switches", -1))
				if best_switches < -1:
					best_switches = -1
				target_chapters[key_str] = {
					"completed": completed,
					"best_time": maxf(0.0, float(entry.get("best_time", 0.0))),
					"stars": stars,
					"grade": grade,
					"flawless": flawless,
					"best_switches": best_switches,
				}

	if parsed_dict.has("settings") and parsed_dict["settings"] is Dictionary:
		var raw_settings: Dictionary = parsed_dict["settings"] as Dictionary
		var target_settings: Dictionary = next_data["settings"] as Dictionary
		for skey: Variant in raw_settings.keys():
			target_settings[str(skey)] = raw_settings[skey]

	_data = next_data
	_emit_all_settings()
	return true


## Clears all in-memory chapter progress and restores default settings.
func reset_progress() -> void:
	_data = _create_empty_data()
	_emit_all_settings()


## Clears all chapter progress (and achievements/top_times/daily if present) while preserving settings, then saves to disk.
func reset_all_progress() -> void:
	_data["chapters"] = {}
	if _data.has("achievements"):
		_data["achievements"] = {}
	if _data.has("top_times"):
		_data["top_times"] = {}
	if _data.has("daily"):
		_data["daily"] = {}
	save_to_disk()


func _emit_all_settings() -> void:
	var settings: Dictionary = _ensure_settings_dict()
	for skey: Variant in settings.keys():
		settings_changed.emit(str(skey), settings[skey])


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
