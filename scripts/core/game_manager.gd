class_name GameManager
extends Node

## Root application controller managing MainMenu, 3D chapter loading/unloading,
## GameHUD, ForceVectorOverlay, ResultsModal, SaveManager recording, and page-turn transitions.

const CHAPTER_SCENES: Dictionary = {
	"tutorial": "res://scenes/chapters/tutorial.tscn",
	"chapter_0": "res://scenes/chapters/chapter_0.tscn",
	"chapter_1": "res://scenes/chapters/chapter_1.tscn",
	"chapter_2": "res://scenes/chapters/chapter_2.tscn",
	"chapter_3": "res://scenes/chapters/chapter_3.tscn",
	"chapter_4": "res://scenes/chapters/chapter_4.tscn",
	"chapter_5": "res://scenes/chapters/chapter_5.tscn",
	"chapter_6": "res://scenes/chapters/chapter_6.tscn",
	"chapter_7": "res://scenes/chapters/chapter_7.tscn",
	"chapter_8": "res://scenes/chapters/chapter_8.tscn",
	"chapter_9": "res://scenes/chapters/chapter_9.tscn",
	"chapter_10": "res://scenes/chapters/chapter_10.tscn",
	"chapter_11": "res://scenes/chapters/chapter_11.tscn",
	"chapter_12": "res://scenes/chapters/chapter_12.tscn",
	"chapter_13": "res://scenes/chapters/chapter_13.tscn",
	"daily_challenge": "res://scenes/chapters/daily_challenge.tscn",
	"sandbox": "res://scenes/chapters/sandbox.tscn",
}

const NEXT_CHAPTER_MAP: Dictionary = {
	"tutorial": "chapter_1",
	"chapter_0": "chapter_1",
	"chapter_1": "chapter_2",
	"chapter_2": "chapter_3",
	"chapter_3": "chapter_4",
	"chapter_4": "chapter_5",
	"chapter_5": "chapter_6",
	"chapter_6": "chapter_7",
	"chapter_7": "chapter_8",
	"chapter_8": "chapter_9",
	"chapter_9": "chapter_10",
	"chapter_10": "chapter_11",
	"chapter_11": "chapter_12",
	"chapter_12": "chapter_13",
	"chapter_13": "sandbox",
}

const PAGE_TURN_DURATION: float = 0.34

@onready var _menu_backdrop: Node3D = $MenuBackdrop3D
@onready var _menu_camera: Camera3D = $MenuBackdrop3D/MenuCamera
@onready var _menu_hero: Node3D = $MenuBackdrop3D/MenuHeroBall
@onready var _page_turn_sheet: Node3D = get_node_or_null("PageTurnSheet3D") as Node3D
@onready var _chapter_host: Node3D = $ChapterHost

@onready var _vignette_overlay: TextureRect = get_node_or_null("UILayer/VignetteOverlay") as TextureRect
@onready var _vector_overlay: ForceVectorOverlay = $UILayer/ForceVectorOverlay
@onready var _main_menu: MainMenuUI = $UILayer/MainMenu
@onready var _hud: GameHUD = $UILayer/GameHUD
@onready var _results_modal: ResultsModal = $UILayer/ResultsModal
@onready var _page_turn_overlay: ColorRect = $UILayer/PageTurnOverlay

var _current_chapter: ChapterController = null
var _current_chapter_id: String = ""
var _in_menu: bool = true
var _shaders_prewarmed: bool = false
var _page_turn_tween: Tween = null
var _page_turn_3d_tween: Tween = null
var _page_turning: bool = false
var _page_turn_base_pitch: float = 0.0
var _menu_time: float = 0.0
var _menu_hero_base_pos: Vector3 = Vector3(0.0, 0.45, 0.0)
var _menu_camera_base_pos: Vector3 = Vector3(0.0, 5.4, 16.5)
var _menu_camera_base_rot: Vector3 = Vector3(-0.314159, 0.0, 0.0)


func _ready() -> void:
	if _menu_backdrop != null:
		StudioLighting.apply_to_scene(_menu_backdrop, true)
	_wire_ui_signals()
	if _menu_hero != null:
		_menu_hero_base_pos = _menu_hero.position
		if _menu_hero is RigidBody3D:
			var rb: RigidBody3D = _menu_hero as RigidBody3D
			rb.freeze = true
			rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	if _menu_camera != null:
		_menu_camera_base_pos = _menu_camera.position
		_menu_camera_base_rot = _menu_camera.rotation
	if _page_turn_sheet != null:
		_page_turn_sheet.visible = false
		_page_turn_sheet.rotation = Vector3.ZERO
	if _vignette_overlay != null:
		_vignette_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vignette_overlay.z_index = -1

	_show_menu_state()


func _exit_tree() -> void:
	_kill_page_turn_tween()
	_unload_current_chapter()
	DestructibleBlock.clear_all_debris()
	PhysicsLaws.reset_to_defaults()


func _process(delta: float) -> void:
	if _in_menu:
		_menu_time += delta
		if _menu_hero != null and is_instance_valid(_menu_hero):
			_menu_hero.rotate_y(delta * 0.65)
			_menu_hero.position = Vector3(
				_menu_hero_base_pos.x + sin(_menu_time * 0.95) * 1.45,
				_menu_hero_base_pos.y + absf(sin(_menu_time * 2.1)) * 0.85,
				_menu_hero_base_pos.z + cos(_menu_time * 1.05) * 0.22
			)
			_menu_hero.rotation.z = sin(_menu_time * 1.35) * 0.14
		if _menu_camera != null and is_instance_valid(_menu_camera):
			_menu_camera.position = Vector3(
				_menu_camera_base_pos.x + sin(_menu_time * 0.38) * 0.26,
				_menu_camera_base_pos.y + sin(_menu_time * 0.55) * 0.12,
				_menu_camera_base_pos.z + cos(_menu_time * 0.32) * 0.16
			)
			_menu_camera.rotation = Vector3(
				_menu_camera_base_rot.x,
				_menu_camera_base_rot.y + sin(_menu_time * 0.38) * -0.012,
				_menu_camera_base_rot.z
			)

	if not _in_menu and not _is_results_modal_open():
		if InputMap.has_action("toggle_vectors") and Input.is_action_just_pressed("toggle_vectors"):
			_toggle_vectors_global()
		if InputMap.has_action("restart_level") and Input.is_action_just_pressed("restart_level"):
			restart_current_chapter()
	if InputMap.has_action("gamepad_menu") and Input.is_action_just_pressed("gamepad_menu"):
		handle_gamepad_menu_action()


func _unhandled_input(event: InputEvent) -> void:
	if event == null or not event.is_pressed() or event.is_echo():
		return
	if not _in_menu and event.is_action_pressed("ui_cancel"):
		_play_ui_click()
		if _results_modal != null and _results_modal.visible:
			_results_modal.hide_modal()
		_set_modal_blocking(false)
		return_to_menu()
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()


## Handles gamepad Start/Menu action: returns to Contents from a chapter or closes open menu modals.
func handle_gamepad_menu_action() -> void:
	_play_ui_click()
	if _in_menu:
		if _main_menu != null:
			if _main_menu.is_journal_open():
				_main_menu.close_journal()
			elif _main_menu.is_settings_open():
				_main_menu.close_settings()
			elif _main_menu.has_method("grab_initial_focus"):
				_main_menu.call("grab_initial_focus")
		return

	if _results_modal != null and _results_modal.visible:
		_results_modal.hide_modal()
	return_to_menu()


## Instantiates and activates the requested chapter or sandbox scene.
func load_chapter(chapter_id: String) -> void:
	var scene_path: String = str(CHAPTER_SCENES.get(chapter_id, ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_warning("GameManager: unknown chapter_id '%s'" % chapter_id)
		return

	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		return

	_unload_current_chapter()

	var chapter_instance: ChapterController = packed.instantiate() as ChapterController
	if chapter_instance == null:
		return

	_current_chapter_id = chapter_id
	_current_chapter = chapter_instance
	_in_menu = false

	if _menu_backdrop != null:
		_menu_backdrop.visible = false
	if _menu_camera != null:
		_menu_camera.current = false

	if _chapter_host != null:
		_chapter_host.add_child(chapter_instance)
	else:
		add_child(chapter_instance)

	var cam: Camera3D = chapter_instance.get_camera()
	if cam != null:
		cam.current = true

	if not chapter_instance.chapter_completed.is_connected(_on_chapter_completed):
		chapter_instance.chapter_completed.connect(_on_chapter_completed)

	if _main_menu != null:
		_main_menu.visible = false
	if _results_modal != null:
		_results_modal.hide_modal()
	_set_modal_blocking(false)
	if _hud != null:
		_hud.visible = true
		_hud.bind_chapter(chapter_instance)

	var show_vectors: bool = _get_show_vectors_setting()
	if _vector_overlay != null:
		_vector_overlay.bind_chapter(chapter_instance)
		_vector_overlay.set_vectors_enabled(show_vectors)

	_play_page_turn_transition()


## Unloads the active chapter and returns cleanly to the Main Menu chapters grid.
func return_to_menu() -> void:
	_unload_current_chapter()
	_current_chapter_id = ""
	_show_menu_state()
	if _main_menu != null and _main_menu.has_method("show_chapters_view"):
		_main_menu.call("show_chapters_view")
	_play_page_turn_transition()


## Restarts the active chapter cleanly (restoring all destructible/dynamic props) and hides ResultsModal.
func restart_current_chapter() -> void:
	if _results_modal != null:
		_results_modal.hide_modal()
	_set_modal_blocking(false)
	if _current_chapter_id.is_empty():
		return
	load_chapter(_current_chapter_id)


## Returns true when the Main Menu cover / table of contents is active.
func is_in_menu() -> bool:
	return _in_menu


## Returns the currently active ChapterController, or null in menu.
func get_current_chapter() -> ChapterController:
	if _current_chapter != null and is_instance_valid(_current_chapter):
		return _current_chapter
	return null


## Returns the GameHUD node.
func get_hud() -> GameHUD:
	return _hud


## Returns the ResultsModal node.
func get_results_modal() -> ResultsModal:
	return _results_modal


## Returns the MainMenuUI node.
func get_main_menu() -> MainMenuUI:
	return _main_menu


## Returns the ForceVectorOverlay node.
func get_vector_overlay() -> ForceVectorOverlay:
	return _vector_overlay


## Returns true while a 3D page-turn transition is actively animating.
func is_page_turning() -> bool:
	return _page_turning


## Returns the 3D turning page node (PageTurnSheet3D), or null if unavailable.
func get_page_turn_sheet() -> Node3D:
	if _page_turn_sheet != null and is_instance_valid(_page_turn_sheet):
		return _page_turn_sheet
	return null


## Plays the 3D right-to-left page flip animation around the book spine.
func play_page_turn_3d() -> void:
	if _page_turn_sheet == null or not is_instance_valid(_page_turn_sheet) or not is_inside_tree():
		return
	_kill_page_turn_3d_tween()

	var cam: Camera3D = null
	if get_viewport() != null:
		cam = get_viewport().get_camera_3d()

	if cam != null and is_instance_valid(cam):
		var forward: Vector3 = -cam.global_transform.basis.z
		_page_turn_sheet.global_position = cam.global_position + forward * 14.0
		_page_turn_base_pitch = cam.global_rotation.x
	else:
		_page_turn_sheet.position = Vector3(0.0, 5.0, 2.0)
		_page_turn_base_pitch = 0.0

	_page_turning = true
	_page_turn_sheet.visible = true
	_apply_page_turn_3d_progress(0.0)

	_page_turn_3d_tween = create_tween()
	_page_turn_3d_tween.tween_method(
		_apply_page_turn_3d_progress,
		0.0,
		1.0,
		PAGE_TURN_DURATION
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_page_turn_3d_tween.tween_callback(_finish_page_turn_3d)


func _show_menu_state() -> void:
	_in_menu = true
	_sync_menu_backdrop_visibility()
	if _hud != null:
		_hud.bind_chapter(null)
		_hud.visible = false
	if _vector_overlay != null:
		_vector_overlay.bind_chapter(null)
		_vector_overlay.set_vectors_enabled(false)
	if _results_modal != null:
		_results_modal.hide_modal()
	_set_modal_blocking(false)
	if _main_menu != null:
		_main_menu.visible = true
		_main_menu.refresh_from_save()
		if _main_menu.has_method("grab_initial_focus"):
			_main_menu.call_deferred("grab_initial_focus")


func _unload_current_chapter() -> void:
	DestructibleBlock.clear_all_debris()
	if _current_chapter != null and is_instance_valid(_current_chapter):
		if _current_chapter.chapter_completed.is_connected(_on_chapter_completed):
			_current_chapter.chapter_completed.disconnect(_on_chapter_completed)
		if _current_chapter.get_parent() != null:
			_current_chapter.get_parent().remove_child(_current_chapter)
		_current_chapter.queue_free()
	_current_chapter = null
	PhysicsLaws.reset_to_defaults()


func _sync_menu_backdrop_visibility() -> void:
	var landing_active: bool = (
		_in_menu
		and _main_menu != null
		and _main_menu.has_method("is_title_landing_visible")
		and bool(_main_menu.call("is_title_landing_visible"))
	)
	var show_backdrop: bool = _in_menu and not landing_active
	if _menu_backdrop != null:
		_menu_backdrop.visible = show_backdrop
	if _menu_camera != null:
		_menu_camera.current = show_backdrop
	if show_backdrop and not _shaders_prewarmed and DisplayServer.get_name() != "headless":
		_shaders_prewarmed = true
		call_deferred("_prewarm_gpu_shaders")


func _on_landing_view_changed(_is_landing: bool) -> void:
	_sync_menu_backdrop_visibility()


func _wire_ui_signals() -> void:
	if _main_menu != null and not _main_menu.chapter_selected.is_connected(_on_main_menu_chapter_selected):
		_main_menu.chapter_selected.connect(_on_main_menu_chapter_selected)
	if _main_menu != null and _main_menu.has_signal("landing_view_changed") and not _main_menu.is_connected("landing_view_changed", _on_landing_view_changed):
		_main_menu.connect("landing_view_changed", _on_landing_view_changed)

	if _hud != null:
		if not _hud.menu_requested.is_connected(return_to_menu):
			_hud.menu_requested.connect(return_to_menu)
		if not _hud.restart_requested.is_connected(restart_current_chapter):
			_hud.restart_requested.connect(restart_current_chapter)
		if not _hud.vectors_toggled.is_connected(_on_hud_vectors_toggled):
			_hud.vectors_toggled.connect(_on_hud_vectors_toggled)

	if _results_modal != null:
		if not _results_modal.next_requested.is_connected(_on_results_next_requested):
			_results_modal.next_requested.connect(_on_results_next_requested)
		if not _results_modal.replay_requested.is_connected(restart_current_chapter):
			_results_modal.replay_requested.connect(restart_current_chapter)
		if not _results_modal.menu_requested.is_connected(return_to_menu):
			_results_modal.menu_requested.connect(return_to_menu)
		if not _results_modal.visibility_changed.is_connected(_on_results_modal_visibility_changed):
			_results_modal.visibility_changed.connect(_on_results_modal_visibility_changed)


func _on_main_menu_chapter_selected(chapter_id: String) -> void:
	_play_ui_click()
	load_chapter(chapter_id)


func _on_hud_vectors_toggled(enabled: bool) -> void:
	if _vector_overlay != null:
		_vector_overlay.set_vectors_enabled(enabled)


func _toggle_vectors_global() -> void:
	_play_ui_click()
	var next_val: bool = not _get_show_vectors_setting()
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "show_vectors", next_val)
	if _vector_overlay != null:
		_vector_overlay.set_vectors_enabled(next_val)


func _on_chapter_completed(chapter_id: String, elapsed_time: float, stars: int) -> void:
	var switches: int = -1
	var flawless: bool = false
	var par_time: float = 0.0
	if _current_chapter != null and is_instance_valid(_current_chapter):
		if _current_chapter.has_method("get_law_switches"):
			switches = int(_current_chapter.call("get_law_switches"))
		if _current_chapter.has_method("is_flawless_run"):
			flawless = bool(_current_chapter.call("is_flawless_run"))
		if _current_chapter.has_method("get_par_time"):
			par_time = float(_current_chapter.call("get_par_time"))
		else:
			par_time = _current_chapter.star_time_3

	var save_mgr: Node = _get_save_manager()
	var best_time: float = elapsed_time
	var time_rank: String = ""
	var top_times: Array = []
	if save_mgr != null and save_mgr.has_method("record_chapter_result"):
		save_mgr.call("record_chapter_result", chapter_id, elapsed_time, stars, switches, flawless, par_time)
		var prog: Dictionary = save_mgr.call("get_chapter_progress", chapter_id)
		best_time = float(prog.get("best_time", elapsed_time))
		if save_mgr.has_method("compute_time_rank"):
			time_rank = str(save_mgr.call("compute_time_rank", elapsed_time, par_time))
		if save_mgr.has_method("get_time_trial_leaderboard"):
			var lb: Dictionary = save_mgr.call("get_time_trial_leaderboard", chapter_id)
			top_times = lb.get("top_times", []) as Array

	if chapter_id == "daily_challenge" and save_mgr != null and save_mgr.has_method("record_daily_result"):
		var date_str: String = Time.get_date_string_from_system()
		if _current_chapter != null and is_instance_valid(_current_chapter) and _current_chapter.has_method("get_daily_seed_info"):
			var info: Dictionary = _current_chapter.call("get_daily_seed_info")
			date_str = str(info.get("date", date_str))
		save_mgr.call("record_daily_result", date_str, elapsed_time, time_rank)

	if time_rank == "gold" and _hud != null and _hud.has_method("show_red_pen_note"):
		_hud.call("show_red_pen_note", "pen.gold_finish", true)

	var title: String = chapter_id
	if _current_chapter != null and is_instance_valid(_current_chapter) and not _current_chapter.chapter_title.is_empty():
		title = _current_chapter.chapter_title

	if _results_modal != null:
		_results_modal.show_results(chapter_id, title, elapsed_time, stars, best_time, switches, flawless, time_rank, top_times)
		_set_modal_blocking(true)


func _on_results_modal_visibility_changed() -> void:
	_set_modal_blocking(_is_results_modal_open())


func _is_results_modal_open() -> bool:
	return _results_modal != null and _results_modal.visible


func _set_modal_blocking(blocked: bool) -> void:
	if _hud != null:
		_hud.set_modal_blocking(blocked)
	if _current_chapter != null and is_instance_valid(_current_chapter):
		_current_chapter.set_modal_blocking(blocked)


func _on_results_next_requested() -> void:
	_play_ui_click()
	var next_id: String = str(NEXT_CHAPTER_MAP.get(_current_chapter_id, ""))
	if next_id.is_empty():
		return_to_menu()
	else:
		load_chapter(next_id)


func _play_page_turn_transition() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "page_turn")
	if not is_inside_tree():
		return
	_kill_page_turn_tween()
	play_page_turn_3d()
	if _page_turn_overlay == null:
		return
	_page_turn_overlay.visible = true
	_page_turn_overlay.color = TextbookTheme.COLOR_PAPER_CREAM
	_page_turn_overlay.modulate = Color(1.0, 1.0, 1.0, 0.48)
	_page_turn_tween = create_tween()
	_page_turn_tween.tween_property(_page_turn_overlay, "modulate:a", 0.0, PAGE_TURN_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_page_turn_tween.tween_callback(_hide_page_turn_overlay)


func _apply_page_turn_3d_progress(progress: float) -> void:
	if _page_turn_sheet == null or not is_instance_valid(_page_turn_sheet):
		return
	var u: float = clampf(progress, 0.0, 1.0)
	var angle_y: float = lerpf(0.0, -PI, u)
	var arc_z: float = sin(u * PI) * 0.14
	_page_turn_sheet.rotation = Vector3(_page_turn_base_pitch, angle_y, arc_z)


func _finish_page_turn_3d() -> void:
	_page_turning = false
	if _page_turn_sheet != null and is_instance_valid(_page_turn_sheet):
		_page_turn_sheet.visible = false
		_page_turn_sheet.rotation = Vector3.ZERO


func _hide_page_turn_overlay() -> void:
	if _page_turn_overlay != null and is_instance_valid(_page_turn_overlay):
		_page_turn_overlay.visible = false


func _kill_page_turn_3d_tween() -> void:
	if _page_turn_3d_tween != null and _page_turn_3d_tween.is_valid():
		_page_turn_3d_tween.kill()
	_page_turn_3d_tween = null
	_finish_page_turn_3d()


func _kill_page_turn_tween() -> void:
	if _page_turn_tween != null and _page_turn_tween.is_valid():
		_page_turn_tween.kill()
	_page_turn_tween = null
	_hide_page_turn_overlay()
	_kill_page_turn_3d_tween()


func _get_show_vectors_setting() -> bool:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		return bool(save_mgr.call("get_setting", "show_vectors", true))
	return true


func _get_save_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("SaveManager")


func _get_audio_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("AudioManager")


func _play_ui_click() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "ui_click")


func _prewarm_gpu_shaders() -> void:
	if not is_inside_tree() or _menu_backdrop == null or not is_instance_valid(_menu_backdrop):
		return
	var warmup_nodes: Array[CPUParticles3D] = []
	for use_unshaded: bool in [false, true]:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.72
		if use_unshaded:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.02, 0.02, 0.02)
		mesh.material = mat
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.amount = 1
		p.lifetime = 0.1
		p.mesh = mesh
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.scale = Vector3(0.001, 0.001, 0.001)
		p.position = Vector3(0.0, -50.0, 0.0)
		p.emitting = true
		_menu_backdrop.add_child(p)
		warmup_nodes.append(p)
	if get_tree() != null:
		await get_tree().process_frame
		await get_tree().process_frame
	for p: CPUParticles3D in warmup_nodes:
		if is_instance_valid(p):
			p.queue_free()
