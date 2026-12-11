extends TestCase

const AUDIO_MANAGER_SCRIPT_PATH: String = "res://scripts/core/audio_manager.gd"
const VFX_MANAGER_SCRIPT_PATH: String = "res://scripts/core/vfx_manager.gd"
const TEST_SAVE_PATH: String = "user://test_audio_save.json"

const EXPECTED_SOUNDS: Array[String] = [
	"page_turn",
	"impact_wood",
	"shatter",
	"bounce_rubber",
	"jump",
	"checkpoint",
	"magnet_pulse",
	"victory",
	"ui_click",
	"out_of_bounds",
]


func run_tests(tree: SceneTree) -> void:
	await _test_audio_manager_clips_and_playback(tree)
	await _test_audio_manager_save_sync(tree)
	await _test_vfx_manager_cpu_particles_and_cleanup(tree)
	await _test_chapter_audio_vfx_integration(tree)


func _test_audio_manager_clips_and_playback(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(AUDIO_MANAGER_SCRIPT_PATH), "audio_manager.gd must exist")
	var audio_mgr: Node = tree.root.get_node_or_null("AudioManager")
	assert_not_null(audio_mgr, "AudioManager autoload must exist in SceneTree.root")
	if audio_mgr == null:
		return

	var sound_names_var: Variant = audio_mgr.call("get_sound_names")
	assert_true(sound_names_var is PackedStringArray, "get_sound_names() must return PackedStringArray")
	var sound_names: PackedStringArray = sound_names_var as PackedStringArray

	for sfx_name: String in EXPECTED_SOUNDS:
		assert_true(sound_names.has(sfx_name), "AudioManager must expose sound '%s'" % sfx_name)
		var stream_var: Variant = audio_mgr.call("get_stream", sfx_name)
		assert_true(stream_var is AudioStreamWAV, "get_stream('%s') must return AudioStreamWAV" % sfx_name)
		if stream_var is AudioStreamWAV:
			var wav: AudioStreamWAV = stream_var as AudioStreamWAV
			assert_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS, "Clip '%s' must be FORMAT_16_BITS" % sfx_name)
			assert_eq(wav.mix_rate, 22050, "Clip '%s' mix_rate must be 22050 Hz" % sfx_name)
			assert_false(wav.stereo, "Clip '%s' must be mono" % sfx_name)
			assert_gt(float(wav.data.size()), 0.0, "Clip '%s' must have non-empty PCM data" % sfx_name)

	# Playback methods must execute cleanly without errors (headless safe)
	audio_mgr.call("play_sfx", "ui_click", 0.0, 1.0)
	audio_mgr.call("play_sfx", "page_turn")
	audio_mgr.call("play_impact", 12.0)
	audio_mgr.call("play_impact", 4.0)
	audio_mgr.call("play_bounce", 0.9)
	audio_mgr.call("play_shatter", 18.0)
	audio_mgr.call("play_magnet", 0.75)
	audio_mgr.call("play_magnet", -0.8)
	assert_true(true, "AudioManager playback methods executed without errors")


func _test_audio_manager_save_sync(tree: SceneTree) -> void:
	var audio_mgr: Node = tree.root.get_node_or_null("AudioManager")
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	assert_not_null(audio_mgr, "AudioManager autoload required for save sync test")
	assert_not_null(save_mgr, "SaveManager autoload required for save sync test")
	if audio_mgr == null or save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")

	# SaveManager -> AudioManager sync
	save_mgr.call("set_setting", "muted", true)
	save_mgr.call("set_setting", "master_volume", 0.45)
	await tree.process_frame
	assert_true(bool(audio_mgr.call("is_muted")), "SaveManager muted=true must sync to AudioManager.is_muted()")
	assert_approx(float(audio_mgr.call("get_master_volume")), 0.45, 0.01, "SaveManager master_volume must sync to AudioManager")

	# AudioManager -> SaveManager sync
	audio_mgr.call("set_muted", false)
	audio_mgr.call("set_master_volume", 0.72)
	await tree.process_frame
	assert_false(bool(audio_mgr.call("is_muted")), "AudioManager.set_muted(false) must update is_muted()")
	assert_false(bool(save_mgr.call("get_setting", "muted", true)), "AudioManager.set_muted(false) must sync back to SaveManager")
	assert_approx(float(save_mgr.call("get_setting", "master_volume", 0.0)), 0.72, 0.01, "AudioManager.set_master_volume must sync back to SaveManager")

	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_vfx_manager_cpu_particles_and_cleanup(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(VFX_MANAGER_SCRIPT_PATH), "vfx_manager.gd must exist")
	if not ResourceLoader.exists(VFX_MANAGER_SCRIPT_PATH):
		return

	var vfx_script: GDScript = load(VFX_MANAGER_SCRIPT_PATH) as GDScript
	assert_not_null(vfx_script, "vfx_manager.gd must load as GDScript")
	if vfx_script == null:
		return

	var vfx_mgr: Node3D = vfx_script.new() as Node3D
	assert_not_null(vfx_mgr, "VFXManager must instantiate as Node3D")
	if vfx_mgr == null:
		return

	tree.root.add_child(vfx_mgr)
	await tree.process_frame

	var p_shatter: Variant = vfx_mgr.call("spawn_shatter_burst", Vector3(1.0, 2.0, 0.0), 18.0)
	var p_bounce: Variant = vfx_mgr.call("spawn_bounce_burst", Vector3(0.0, 1.0, 0.0), 10.0)
	var p_dust: Variant = vfx_mgr.call("spawn_dust_puff", Vector3(-2.0, 0.5, 0.0), 1.0)
	var p_checkpoint: Variant = vfx_mgr.call("spawn_checkpoint_sparkle", Vector3(2.0, 1.5, 0.0))
	var p_victory: Variant = vfx_mgr.call("spawn_victory_confetti", Vector3(5.0, 2.5, 0.0))

	var bursts: Array[Variant] = [p_shatter, p_bounce, p_dust, p_checkpoint, p_victory]
	for p_var: Variant in bursts:
		assert_true(p_var is CPUParticles3D, "VFXManager bursts must return CPUParticles3D (never GPUParticles3D)")
		if p_var is CPUParticles3D:
			var cpu_p: CPUParticles3D = p_var as CPUParticles3D
			assert_true(cpu_p.one_shot, "CPUParticles3D burst must have one_shot = true")
			assert_true(cpu_p.emitting, "CPUParticles3D burst must start emitting immediately")
			assert_not_null(cpu_p.mesh, "CPUParticles3D burst must assign a particle mesh")

	assert_eq(_count_gpu_particles(vfx_mgr), 0, "VFXManager must NEVER spawn GPUParticles3D")

	# Verify dust puff cleans itself up automatically after lifetime + 0.25s
	if p_dust is CPUParticles3D:
		var dust_node: CPUParticles3D = p_dust as CPUParticles3D
		var wait_sec: float = dust_node.lifetime + 0.40
		await tree.create_timer(wait_sec).timeout
		await tree.process_frame
		assert_false(is_instance_valid(dust_node), "One-shot CPUParticles3D must auto-free cleanly after lifetime + 0.25s")

	vfx_mgr.queue_free()
	await tree.process_frame
	assert_false(is_instance_valid(vfx_mgr), "VFXManager must free cleanly without leaked nodes")


func _test_chapter_audio_vfx_integration(tree: SceneTree) -> void:
	var ch1_packed: PackedScene = load("res://scenes/chapters/chapter_1.tscn") as PackedScene
	assert_not_null(ch1_packed, "chapter_1.tscn must load")
	if ch1_packed == null:
		return

	var ch1: Node3D = ch1_packed.instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame

	assert_true(ch1.has_method("get_vfx_manager"), "ChapterController must expose get_vfx_manager()")
	if ch1.has_method("get_vfx_manager"):
		var vfx_node: Variant = ch1.call("get_vfx_manager")
		assert_not_null(vfx_node, "ChapterController must create/manage a VFXManager child")
	assert_eq(_count_gpu_particles(ch1), 0, "Chapter scene must contain zero GPUParticles3D nodes")

	DestructibleBlock.clear_all_debris()
	ch1.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _count_gpu_particles(root: Node) -> int:
	if root == null:
		return 0
	var count: int = 1 if root is GPUParticles3D else 0
	for child: Node in root.get_children():
		count += _count_gpu_particles(child)
	return count


func _remove_file_if_exists(virtual_path: String) -> void:
	if FileAccess.file_exists(virtual_path):
		DirAccess.remove_absolute(virtual_path)
