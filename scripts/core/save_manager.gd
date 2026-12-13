class_name SaveManagerScript
extends Node

## Persistent JSON storage for chapter completion records, best times, stars,
## achievements, time-trial leaderboards, daily challenges, and user settings.
## In Web builds, Godot maps user:// automatically to IndexedDB/localStorage.

signal settings_changed(key: String, value: Variant)
signal achievement_unlocked(achievement_id: String)

const ACHIEVEMENT_ORDER: Array[String] = [
	"first_step",
	"gravity_tamer",
	"brick_breaker",
	"magician",
	"buoyancy_master",
	"optic_surgeon",
	"wind_rider",
	"exam_ace",
	"formula_hacker",
	"origami_master",
	"ghost_duo",
	"gold_speedrunner",
	"honors_student",
	"professor_margins",
]

const MAIN_CHAPTER_IDS: Array[String] = [
	"chapter_0",
	"chapter_1",
	"chapter_2",
	"chapter_3",
	"chapter_4",
	"chapter_5",
	"chapter_6",
	"chapter_7",
	"chapter_8",
	"chapter_9",
	"chapter_10",
	"chapter_11",
]

const STORY_CHAPTER_ACHIEVEMENTS: Dictionary = {
	"chapter_1": "gravity_tamer",
	"chapter_2": "brick_breaker",
	"chapter_3": "magician",
	"chapter_4": "buoyancy_master",
	"chapter_5": "optic_surgeon",
	"chapter_6": "wind_rider",
	"chapter_7": "wind_rider",
	"chapter_8": "exam_ace",
	"chapter_9": "formula_hacker",
	"chapter_10": "origami_master",
	"chapter_11": "ghost_duo",
}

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
	"tutorial_banner_dismissed": false,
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


## Computes a Time Trial rank ("gold", "silver", "bronze", or "") from elapsed_time and par_time.
static func compute_time_rank(elapsed_time: float, par_time: float) -> String:
	if not is_finite(elapsed_time) or not is_finite(par_time) or par_time <= 0.0:
		return ""
	var safe_time: float = maxf(0.0, elapsed_time)
	if safe_time <= par_time * 0.72:
		return "gold"
	if safe_time <= par_time:
		return "silver"
	return "bronze"


## Records a chapter completion result, preserving best (lowest) time, top-3 times,
## best time rank, highest star count, flawless status, minimal law switches, and achievements.
func record_chapter_result(
	chapter_id: String,
	elapsed_time: float,
	stars: int,
	law_switches: int = -1,
	flawless: bool = false,
	par_time: float = 0.0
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
	var prev_top_times: Array = existing.get("best_times", []) as Array
	var prev_rank: String = str(existing.get("best_time_rank", ""))

	var best_time: float = safe_time
	if was_completed and prev_best > 0.0:
		best_time = minf(prev_best, safe_time)

	var best_stars: int = maxi(prev_stars, safe_stars)
	var best_flawless: bool = prev_flawless or flawless
	var best_switches: int = prev_switches
	if law_switches >= 0:
		best_switches = law_switches if prev_switches < 0 else mini(prev_switches, law_switches)
	var grade: String = compute_grade(best_stars, best_flawless)

	var next_top_times: Array[float] = _merge_top_times(prev_top_times, safe_time)
	var run_rank: String = compute_time_rank(safe_time, par_time)
	var best_rank: String = _pick_better_rank(prev_rank, run_rank)

	chapters[chapter_id] = {
		"completed": true,
		"best_time": best_time,
		"stars": best_stars,
		"grade": grade,
		"flawless": best_flawless,
		"best_switches": best_switches,
		"best_times": next_top_times,
		"best_time_rank": best_rank,
	}

	var newly_unlocked: Array[String] = []
	if _unlock_achievement_internal("first_step"):
		newly_unlocked.append("first_step")

	var story_ach: String = str(STORY_CHAPTER_ACHIEVEMENTS.get(chapter_id, ""))
	if not story_ach.is_empty() and _unlock_achievement_internal(story_ach):
		newly_unlocked.append(story_ach)

	if run_rank == "gold" or best_rank == "gold":
		if _unlock_achievement_internal("gold_speedrunner"):
			newly_unlocked.append("gold_speedrunner")

	var main_completed_count: int = 0
	var honors_count: int = 0
	for cid: String in MAIN_CHAPTER_IDS:
		var prog: Dictionary = chapters.get(cid, {}) as Dictionary
		if bool(prog.get("completed", false)):
			main_completed_count += 1
			if int(prog.get("stars", 0)) >= 3 and bool(prog.get("flawless", false)):
				honors_count += 1
	if honors_count >= 3 and _unlock_achievement_internal("honors_student"):
		newly_unlocked.append("honors_student")
	if main_completed_count >= MAIN_CHAPTER_IDS.size() and _unlock_achievement_internal("professor_margins"):
		newly_unlocked.append("professor_margins")

	save_to_disk()
	for ach_id: String in newly_unlocked:
		achievement_unlocked.emit(ach_id)


## Updates Time Trial top-3 times and best rank for chapter_id and unlocks gold_speedrunner on gold.
func record_time_trial(chapter_id: String, elapsed_time: float, par_time: float) -> String:
	if chapter_id.is_empty() or not is_finite(elapsed_time):
		return ""
	var safe_time: float = maxf(0.0, elapsed_time)
	var rank: String = compute_time_rank(safe_time, par_time)

	var chapters: Dictionary = _ensure_chapters_dict()
	var existing: Dictionary = chapters.get(chapter_id, {}) as Dictionary
	var prev_top: Array = existing.get("best_times", []) as Array
	var prev_rank: String = str(existing.get("best_time_rank", ""))

	existing["best_times"] = _merge_top_times(prev_top, safe_time)
	existing["best_time_rank"] = _pick_better_rank(prev_rank, rank)
	chapters[chapter_id] = existing

	var unlocked_gold: bool = false
	if rank == "gold":
		unlocked_gold = _unlock_achievement_internal("gold_speedrunner")

	save_to_disk()
	if unlocked_gold:
		achievement_unlocked.emit("gold_speedrunner")
	return rank


## Returns Time Trial leaderboard {"top_times": Array[float], "best_rank": String} for chapter_id.
func get_time_trial_leaderboard(chapter_id: String) -> Dictionary:
	var chapters: Dictionary = _ensure_chapters_dict()
	var entry: Dictionary = chapters.get(chapter_id, {}) as Dictionary
	var raw_top: Array = entry.get("best_times", []) as Array
	var clean_top: Array[float] = _normalize_top_times(raw_top)
	var best_rank: String = _normalize_rank(str(entry.get("best_time_rank", "")))
	return {
		"top_times": clean_top,
		"best_rank": best_rank,
	}


## Unlocks an achievement stamp if valid and not yet unlocked; persists and emits achievement_unlocked.
func unlock_achievement(ach_id: String) -> bool:
	if not _unlock_achievement_internal(ach_id):
		return false
	save_to_disk()
	achievement_unlocked.emit(ach_id)
	return true


## Returns true if the given achievement ID is currently unlocked.
func is_achievement_unlocked(ach_id: String) -> bool:
	var achievements: Dictionary = _ensure_achievements_dict()
	var entry: Variant = achievements.get(ach_id, null)
	if entry is Dictionary:
		return bool((entry as Dictionary).get("unlocked", false))
	if entry is bool:
		return bool(entry)
	return false


## Returns an ordered Array[String] of all unlocked achievement IDs.
func get_unlocked_achievements() -> Array[String]:
	var out: Array[String] = []
	for ach_id: String in ACHIEVEMENT_ORDER:
		if is_achievement_unlocked(ach_id):
			out.append(ach_id)
	return out


## Returns all 14 achievements with localized title/desc keys and unlock status.
func get_achievements_summary() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ach_id: String in ACHIEVEMENT_ORDER:
		out.append({
			"id": ach_id,
			"unlocked": is_achievement_unlocked(ach_id),
			"title_key": "ach.%s.title" % ach_id,
			"desc_key": "ach.%s.desc" % ach_id,
		})
	return out


## Records completion of a Daily Challenge date ("YYYY-MM-DD"), keeping fastest time and best rank.
func record_daily_result(date_str: String, elapsed_time: float, rank: String) -> void:
	var clean_date: String = date_str.strip_edges()
	if clean_date.is_empty():
		return
	var safe_time: float = maxf(0.0, elapsed_time) if is_finite(elapsed_time) else 0.0
	var clean_rank: String = _normalize_rank(rank)

	var daily: Dictionary = _ensure_daily_dict()
	var records: Dictionary = daily.get("records", {}) as Dictionary
	var prev: Dictionary = records.get(clean_date, {}) as Dictionary
	var prev_time: float = float(prev.get("best_time", 0.0))
	var prev_rank: String = str(prev.get("best_rank", ""))

	var next_time: float = safe_time if prev_time <= 0.0 else minf(prev_time, safe_time)
	var next_rank: String = _pick_better_rank(prev_rank, clean_rank)

	records[clean_date] = {
		"best_time": next_time,
		"best_rank": next_rank,
	}
	daily["records"] = records

	var unlocked_gold: bool = false
	if clean_rank == "gold":
		unlocked_gold = _unlock_achievement_internal("gold_speedrunner")

	save_to_disk()
	if unlocked_gold:
		achievement_unlocked.emit("gold_speedrunner")


## Returns Daily Challenge summary {"completed_dates", "today_completed", "best_today_time", "streak"}.
func get_daily_summary(reference_date: String = "") -> Dictionary:
	var daily: Dictionary = _ensure_daily_dict()
	var records: Dictionary = daily.get("records", {}) as Dictionary

	var completed_dates: Array[String] = []
	for key: Variant in records.keys():
		var dstr: String = str(key)
		if not dstr.is_empty():
			completed_dates.append(dstr)
	completed_dates.sort()

	var today_str: String = reference_date.strip_edges()
	if today_str.is_empty():
		today_str = Time.get_date_string_from_system()

	var today_completed: bool = records.has(today_str)
	var best_today_time: float = 0.0
	if today_completed and records[today_str] is Dictionary:
		best_today_time = float((records[today_str] as Dictionary).get("best_time", 0.0))

	var streak: int = _compute_daily_streak(records, today_str)
	return {
		"completed_dates": completed_dates,
		"today_completed": today_completed,
		"best_today_time": best_today_time,
		"streak": streak,
	}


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
			"best_times": _normalize_top_times(entry.get("best_times", []) as Array),
			"best_time_rank": _normalize_rank(str(entry.get("best_time_rank", ""))),
		}
	return {
		"completed": false,
		"best_time": 0.0,
		"stars": 0,
		"grade": "",
		"flawless": false,
		"best_switches": -1,
		"best_times": [] as Array[float],
		"best_time_rank": "",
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
			"best_times": prog.get("best_times", [] as Array[float]),
			"best_time_rank": str(prog.get("best_time_rank", "")),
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
				var raw_top: Array = entry.get("best_times", []) as Array if entry.get("best_times", []) is Array else []
				target_chapters[key_str] = {
					"completed": completed,
					"best_time": maxf(0.0, float(entry.get("best_time", 0.0))),
					"stars": stars,
					"grade": grade,
					"flawless": flawless,
					"best_switches": best_switches,
					"best_times": _normalize_top_times(raw_top),
					"best_time_rank": _normalize_rank(str(entry.get("best_time_rank", ""))),
				}

	if parsed_dict.has("achievements") and parsed_dict["achievements"] is Dictionary:
		var raw_ach: Dictionary = parsed_dict["achievements"] as Dictionary
		var target_ach: Dictionary = next_data["achievements"] as Dictionary
		for akey: Variant in raw_ach.keys():
			var ach_id: String = str(akey)
			if not ACHIEVEMENT_ORDER.has(ach_id):
				continue
			var aval: Variant = raw_ach[akey]
			if aval is Dictionary:
				var adict: Dictionary = aval as Dictionary
				if bool(adict.get("unlocked", false)):
					target_ach[ach_id] = {
						"unlocked": true,
						"unlocked_at": float(adict.get("unlocked_at", 0.0)),
					}
			elif aval is bool and bool(aval):
				target_ach[ach_id] = {
					"unlocked": true,
					"unlocked_at": 0.0,
				}

	if parsed_dict.has("daily") and parsed_dict["daily"] is Dictionary:
		var raw_daily: Dictionary = parsed_dict["daily"] as Dictionary
		var target_daily: Dictionary = next_data["daily"] as Dictionary
		var raw_records: Variant = raw_daily.get("records", {})
		if raw_records is Dictionary:
			var target_records: Dictionary = target_daily["records"] as Dictionary
			for dkey: Variant in (raw_records as Dictionary).keys():
				var dstr: String = str(dkey).strip_edges()
				var dval: Variant = (raw_records as Dictionary)[dkey]
				if not dstr.is_empty() and dval is Dictionary:
					var ddict: Dictionary = dval as Dictionary
					target_records[dstr] = {
						"best_time": maxf(0.0, float(ddict.get("best_time", 0.0))),
						"best_rank": _normalize_rank(str(ddict.get("best_rank", ""))),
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


## Clears all chapter progress, achievements, top times, and daily records while preserving settings, then saves to disk.
func reset_all_progress() -> void:
	_data["chapters"] = {}
	_data["achievements"] = {}
	if _data.has("top_times"):
		_data["top_times"] = {}
	_data["daily"] = {"records": {}}
	save_to_disk()


func _unlock_achievement_internal(ach_id: String) -> bool:
	if not ACHIEVEMENT_ORDER.has(ach_id):
		return false
	if is_achievement_unlocked(ach_id):
		return false
	var achievements: Dictionary = _ensure_achievements_dict()
	achievements[ach_id] = {
		"unlocked": true,
		"unlocked_at": Time.get_unix_time_from_system(),
	}
	return true


func _emit_all_settings() -> void:
	var settings: Dictionary = _ensure_settings_dict()
	for skey: Variant in settings.keys():
		settings_changed.emit(str(skey), settings[skey])


static func _create_empty_data() -> Dictionary:
	return {
		"chapters": {},
		"achievements": {},
		"daily": {"records": {}},
		"settings": DEFAULT_SETTINGS.duplicate(true),
	}


func _ensure_chapters_dict() -> Dictionary:
	if not _data.has("chapters") or not (_data["chapters"] is Dictionary):
		_data["chapters"] = {}
	return _data["chapters"] as Dictionary


func _ensure_achievements_dict() -> Dictionary:
	if not _data.has("achievements") or not (_data["achievements"] is Dictionary):
		_data["achievements"] = {}
	return _data["achievements"] as Dictionary


func _ensure_daily_dict() -> Dictionary:
	if not _data.has("daily") or not (_data["daily"] is Dictionary):
		_data["daily"] = {"records": {}}
	var daily: Dictionary = _data["daily"] as Dictionary
	if not daily.has("records") or not (daily["records"] is Dictionary):
		daily["records"] = {}
	return daily


func _ensure_settings_dict() -> Dictionary:
	if not _data.has("settings") or not (_data["settings"] is Dictionary):
		_data["settings"] = DEFAULT_SETTINGS.duplicate(true)
	return _data["settings"] as Dictionary


static func _rank_priority(rank: String) -> int:
	match rank:
		"gold":
			return 3
		"silver":
			return 2
		"bronze":
			return 1
		_:
			return 0


static func _normalize_rank(rank: String) -> String:
	var lowered: String = rank.strip_edges().to_lower()
	if lowered == "gold" or lowered == "silver" or lowered == "bronze":
		return lowered
	return ""


static func _pick_better_rank(prev_rank: String, next_rank: String) -> String:
	var clean_prev: String = _normalize_rank(prev_rank)
	var clean_next: String = _normalize_rank(next_rank)
	return clean_next if _rank_priority(clean_next) > _rank_priority(clean_prev) else clean_prev


static func _normalize_top_times(raw_times: Array) -> Array[float]:
	var clean: Array[float] = []
	for item: Variant in raw_times:
		var t: float = float(item)
		if is_finite(t) and t >= 0.0:
			clean.append(t)
	clean.sort()
	if clean.size() > 3:
		clean.resize(3)
	return clean


static func _merge_top_times(prev_times: Array, new_time: float) -> Array[float]:
	var merged: Array = prev_times.duplicate()
	if is_finite(new_time) and new_time >= 0.0:
		merged.append(new_time)
	return _normalize_top_times(merged)


static func _compute_daily_streak(records: Dictionary, today_str: String) -> int:
	if records.is_empty():
		return 0
	var today_days: int = _date_str_to_days(today_str)
	if today_days < 0:
		return 0
	var start_days: int = today_days if records.has(today_str) else (today_days - 1)
	var streak: int = 0
	var cursor: int = start_days
	while true:
		var dstr: String = _days_to_date_str(cursor)
		if not records.has(dstr):
			break
		streak += 1
		cursor -= 1
	return streak


static func _date_str_to_days(date_str: String) -> int:
	var parts: PackedStringArray = date_str.strip_edges().split("-")
	if parts.size() != 3:
		return -1
	var y: int = int(parts[0])
	var m: int = int(parts[1])
	var d: int = int(parts[2])
	if y < 1970 or m < 1 or m > 12 or d < 1 or d > 31:
		return -1
	var adj_y: int = y - (1 if m <= 2 else 0)
	var era: int = int(floorf(float(adj_y) / 400.0))
	var yoe: int = adj_y - era * 400
	var doy: int = int((153 * (m + (9 if m <= 2 else -3)) + 2) / 5) + d - 1
	var doe: int = yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
	return era * 146097 + doe - 719468


static func _days_to_date_str(days_since_epoch: int) -> String:
	var z: int = days_since_epoch + 719468
	var era: int = int(floorf(float(z) / 146097.0))
	var doe: int = z - era * 146097
	var yoe: int = int((doe - int(doe / 1460) + int(doe / 36524) - int(doe / 146096)) / 365)
	var y: int = yoe + era * 400
	var doy: int = doe - (365 * yoe + int(yoe / 4) - int(yoe / 100))
	var mp: int = int((5 * doy + 2) / 153)
	var d: int = doy - int((153 * mp + 2) / 5) + 1
	var m: int = mp + (3 if mp < 10 else -9)
	y += (1 if m <= 2 else 0)
	return "%04d-%02d-%02d" % [y, m, d]
