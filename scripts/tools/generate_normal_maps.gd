extends SceneTree

const TEXTURES: Array[String] = [
	"wood_desk",
	"wood_ruler",
	"crate_wood",
	"brass_hero",
	"paper_grid",
	"paper_lined",
	"eraser_rubber",
	"domino_ivory",
	"book_cover",
	"steel_metal",
	"copper_coil",
]

const TARGET_SIZE: int = 256
const STRENGTH: float = 2.4


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir_abs: String = ProjectSettings.globalize_path("res://assets/textures/normals")
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(out_dir_abs)
	if dir_err != OK:
		printerr("Failed to create normals dir: ", out_dir_abs, " err=", dir_err)
		quit(1)
		return

	for tex_name: String in TEXTURES:
		var src_res_path: String = "res://assets/textures/%s.png" % tex_name
		var src_abs_path: String = ProjectSettings.globalize_path(src_res_path)
		var src_img := Image.new()
		var load_err: Error = src_img.load(src_abs_path)
		if load_err != OK:
			printerr("Failed to load albedo texture: ", src_abs_path, " err=", load_err)
			quit(1)
			return

		if src_img.is_compressed():
			src_img.decompress()
		src_img.resize(TARGET_SIZE, TARGET_SIZE, Image.INTERPOLATE_BILINEAR)

		var h_map := PackedFloat32Array()
		h_map.resize(TARGET_SIZE * TARGET_SIZE)
		for y: int in range(TARGET_SIZE):
			for x: int in range(TARGET_SIZE):
				var c: Color = src_img.get_pixel(x, y)
				h_map[y * TARGET_SIZE + x] = c.r * 0.299 + c.g * 0.587 + c.b * 0.114

		var norm_img := Image.create(TARGET_SIZE, TARGET_SIZE, false, Image.FORMAT_RGBA8)
		for y: int in range(TARGET_SIZE):
			var ym: int = wrapi(y - 1, 0, TARGET_SIZE)
			var yp: int = wrapi(y + 1, 0, TARGET_SIZE)
			for x: int in range(TARGET_SIZE):
				var xm: int = wrapi(x - 1, 0, TARGET_SIZE)
				var xp: int = wrapi(x + 1, 0, TARGET_SIZE)

				var tl: float = h_map[ym * TARGET_SIZE + xm]
				var tc: float = h_map[ym * TARGET_SIZE + x]
				var tr: float = h_map[ym * TARGET_SIZE + xp]
				var ml: float = h_map[y * TARGET_SIZE + xm]
				var mr: float = h_map[y * TARGET_SIZE + xp]
				var bl: float = h_map[yp * TARGET_SIZE + xm]
				var bc: float = h_map[yp * TARGET_SIZE + x]
				var br: float = h_map[yp * TARGET_SIZE + xp]

				var dx: float = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)
				var dy: float = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)

				var n := Vector3(-dx * STRENGTH, -dy * STRENGTH, 1.0).normalized()
				var col := Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0)
				norm_img.set_pixel(x, y, col)

		var out_abs: String = "%s/%s_n.png" % [out_dir_abs, tex_name]
		var save_err: Error = norm_img.save_png(out_abs)
		if save_err != OK:
			printerr("Failed to save normal map: ", out_abs, " err=", save_err)
			quit(1)
			return
		print("Generated normal map: ", out_abs)

	quit(0)

