extends SceneTree

const TEX_SIZE: int = 512
const TEX_DIR: String = "res://assets/textures"
const MAT_DIR: String = "res://resources/materials"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var start_ms: int = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEX_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAT_DIR))

	var specs: Array[Dictionary] = [
		{"tex": "paper_grid", "mat": "mat_paper_grid", "metallic": 0.0, "roughness": 0.96},
		{"tex": "paper_lined", "mat": "mat_paper_lined", "metallic": 0.0, "roughness": 0.96},
		{"tex": "wood_desk", "mat": "mat_wood_desk", "metallic": 0.0, "roughness": 0.65},
		{"tex": "wood_ruler", "mat": "mat_wood_ruler", "metallic": 0.0, "roughness": 0.55},
		{"tex": "brass_hero", "mat": "mat_brass_hero", "metallic": 0.86, "roughness": 0.26},
		{"tex": "eraser_rubber", "mat": "mat_eraser_rubber", "metallic": 0.0, "roughness": 0.85},
		{"tex": "crate_wood", "mat": "mat_crate_wood", "metallic": 0.0, "roughness": 0.72},
		{"tex": "domino_ivory", "mat": "mat_domino_ivory", "metallic": 0.05, "roughness": 0.35},
		{"tex": "copper_coil", "mat": "mat_copper_coil", "metallic": 0.88, "roughness": 0.30},
		{"tex": "steel_metal", "mat": "mat_steel_metal", "metallic": 0.90, "roughness": 0.30},
		{"tex": "book_cover", "mat": "mat_book_cover", "metallic": 0.05, "roughness": 0.80},
		{"tex": "flag_red", "mat": "mat_flag_red", "metallic": 0.0, "roughness": 0.78},
	]

	for spec: Dictionary in specs:
		var tex_name: String = str(spec["tex"])
		var mat_name: String = str(spec["mat"])
		var img: Image = _generate_texture_image(tex_name)
		var png_path: String = "%s/%s.png" % [TEX_DIR, tex_name]
		var err: Error = img.save_png(ProjectSettings.globalize_path(png_path))
		if err != OK:
			printerr("[ERROR] Failed to save %s (err=%d)" % [png_path, err])
			quit(1)
			return

		var mat_path: String = "%s/%s.tres" % [MAT_DIR, mat_name]
		_write_material_tres(
			mat_path,
			mat_name,
			png_path,
			float(spec["metallic"]),
			float(spec["roughness"])
		)

	var elapsed: int = Time.get_ticks_msec() - start_ms
	print("[generate_assets] Generated %d textures and materials in %d ms" % [specs.size(), elapsed])
	quit(0)


func _write_material_tres(
	mat_path: String,
	mat_name: String,
	tex_res_path: String,
	metallic: float,
	roughness: float
) -> void:
	var content: String = (
		"[gd_resource type=\"StandardMaterial3D\" load_steps=2 format=3]\n\n"
		+ "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"1\"]\n\n" % tex_res_path
		+ "[resource]\n"
		+ "resource_name = \"%s\"\n" % mat_name
		+ "albedo_texture = ExtResource(\"1\")\n"
		+ "metallic = %.3f\n" % metallic
		+ "roughness = %.3f\n" % roughness
		+ ("metallic_specular = 0.050\n" if mat_name in ["mat_paper_grid", "mat_paper_lined"] else "")
	)
	var file: FileAccess = FileAccess.open(mat_path, FileAccess.WRITE)
	if file == null:
		printerr("[ERROR] Cannot write %s" % mat_path)
		return
	file.store_string(content)
	file.close()


func _make_noise_bytes(seed_val: int, frequency: float, octaves: int = 3) -> PackedByteArray:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var img: Image = noise.get_image(TEX_SIZE, TEX_SIZE, false, false, false)
	return img.get_data()


func _generate_texture_image(tex_name: String) -> Image:
	match tex_name:
		"paper_grid":
			return _gen_paper_grid()
		"paper_lined":
			return _gen_paper_lined()
		"wood_desk":
			return _gen_wood_desk()
		"wood_ruler":
			return _gen_wood_ruler()
		"brass_hero":
			return _gen_brass_hero()
		"eraser_rubber":
			return _gen_eraser_rubber()
		"crate_wood":
			return _gen_crate_wood()
		"domino_ivory":
			return _gen_domino_ivory()
		"copper_coil":
			return _gen_copper_coil()
		"steel_metal":
			return _gen_steel_metal()
		"book_cover":
			return _gen_book_cover()
		"flag_red":
			return _gen_flag_red()
		_:
			return Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8)


func _create_rgb_bytes() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(TEX_SIZE * TEX_SIZE * 3)
	return bytes


func _set_rgb(bytes: PackedByteArray, x: int, y: int, r: float, g: float, b: float) -> void:
	var idx: int = (y * TEX_SIZE + x) * 3
	bytes[idx] = clampi(int(r * 255.0), 0, 255)
	bytes[idx + 1] = clampi(int(g * 255.0), 0, 255)
	bytes[idx + 2] = clampi(int(b * 255.0), 0, 255)


func _gen_paper_grid() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_fine: PackedByteArray = _make_noise_bytes(101, 0.08, 3)
	var n_broad: PackedByteArray = _make_noise_bytes(102, 0.015, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var fiber: float = (float(n_fine[ni]) / 255.0 - 0.5) * 0.045
			var warm: float = (float(n_broad[ni]) / 255.0 - 0.5) * 0.03
			var r: float = 0.895 + fiber + warm
			var g: float = 0.835 + fiber + warm * 0.8
			var b: float = 0.715 + fiber + warm * 0.5

			# 5mm light-blue grid lines (minor every 32px, major every 128px)
			var is_major: bool = (x % 128 == 0) or (y % 128 == 0)
			var is_minor: bool = (x % 32 == 0) or (y % 32 == 0)
			if is_major:
				r = lerpf(r, 0.42, 0.62)
				g = lerpf(g, 0.58, 0.62)
				b = lerpf(b, 0.78, 0.62)
			elif is_minor:
				r = lerpf(r, 0.52, 0.42)
				g = lerpf(g, 0.66, 0.42)
				b = lerpf(b, 0.84, 0.42)

			# Vertical red teacher margin line at x = 68..70
			if x >= 68 and x <= 70:
				var alpha: float = 0.82 if x == 69 else 0.45
				r = lerpf(r, 0.80, alpha)
				g = lerpf(g, 0.22, alpha)
				b = lerpf(b, 0.22, alpha)

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_paper_lined() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_fine: PackedByteArray = _make_noise_bytes(201, 0.09, 3)
	var n_broad: PackedByteArray = _make_noise_bytes(202, 0.018, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var fiber: float = (float(n_fine[ni]) / 255.0 - 0.5) * 0.04
			var blotch: float = (float(n_broad[ni]) / 255.0 - 0.5) * 0.025
			var r: float = 0.845 + fiber + blotch
			var g: float = 0.795 + fiber + blotch * 0.9
			var b: float = 0.695 + fiber + blotch * 0.6

			# Horizontal notebook ruled lines every 32px
			if y % 32 == 0 or y % 32 == 1:
				var strength: float = 0.52 if y % 32 == 0 else 0.24
				r = lerpf(r, 0.40, strength)
				g = lerpf(g, 0.54, strength)
				b = lerpf(b, 0.75, strength)

			# Subtle page edge shading near x = 0..16
			if x < 16:
				var shade: float = 0.92 + 0.08 * (float(x) / 16.0)
				r *= shade
				g *= shade
				b *= shade

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_wood_desk() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_warp: PackedByteArray = _make_noise_bytes(301, 0.015, 3)
	var n_grain: PackedByteArray = _make_noise_bytes(302, 0.06, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var warp: float = (float(n_warp[ni]) / 255.0) * 18.0
			var grain_fine: float = (float(n_grain[ni]) / 255.0 - 0.5) * 0.07
			var ring: float = 0.5 + 0.5 * sin((float(y) * 0.28 + warp) * 0.65)
			var plank_seam: float = 1.0
			if y % 128 < 2:
				plank_seam = 0.68
			var r: float = (lerpf(0.49, 0.67, ring) + grain_fine) * plank_seam
			var g: float = (lerpf(0.31, 0.45, ring) + grain_fine * 0.75) * plank_seam
			var b: float = (lerpf(0.16, 0.25, ring) + grain_fine * 0.5) * plank_seam
			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_wood_ruler() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_grain: PackedByteArray = _make_noise_bytes(401, 0.045, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var grain: float = (float(n_grain[ni]) / 255.0 - 0.5) * 0.08
			var streak: float = 0.5 + 0.5 * sin(float(y) * 0.35 + grain * 10.0)
			var r: float = lerpf(0.76, 0.86, streak) + grain
			var g: float = lerpf(0.56, 0.67, streak) + grain * 0.8
			var b: float = lerpf(0.32, 0.41, streak) + grain * 0.5

			# Ruler cm & mm tick marks along top and bottom borders (visible on +Z and +Y faces)
			var dist_edge: int = mini(y, TEX_SIZE - 1 - y)
			var is_cm: bool = (x % 64) < 3
			var is_half: bool = (x % 32) < 2
			var is_mm: bool = (x % 16) < 2
			var tick_len: int = 0
			if is_cm:
				tick_len = 96
			elif is_half:
				tick_len = 66
			elif is_mm:
				tick_len = 40

			if tick_len > 0 and dist_edge >= 6 and dist_edge < tick_len:
				r = lerpf(r, 0.14, 0.88)
				g = lerpf(g, 0.09, 0.88)
				b = lerpf(b, 0.06, 0.88)

			# Subtle center stripe
			if abs(y - TEX_SIZE / 2) < 4:
				r *= 0.92
				g *= 0.90
				b *= 0.88

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_brass_hero() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_brush: PackedByteArray = _make_noise_bytes(501, 0.03, 3)
	var n_patina: PackedByteArray = _make_noise_bytes(502, 0.09, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni_brush: int = (y * TEX_SIZE + ((x / 4) * 4)) % (TEX_SIZE * TEX_SIZE)
			var brush: float = (float(n_brush[ni_brush]) / 255.0 - 0.5) * 0.10
			var patina: float = (float(n_patina[y * TEX_SIZE + x]) / 255.0 - 0.5) * 0.06
			var band: float = 0.5 + 0.5 * sin(float(y) * 0.07)
			var r: float = lerpf(0.80, 0.94, band) + brush + patina
			var g: float = lerpf(0.61, 0.76, band) + brush * 0.85 + patina
			var b: float = lerpf(0.24, 0.36, band) + brush * 0.5 + patina * 0.6
			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_eraser_rubber() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_speck: PackedByteArray = _make_noise_bytes(601, 0.16, 3)
	var n_grain: PackedByteArray = _make_noise_bytes(602, 0.04, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var speck_val: float = float(n_speck[ni]) / 255.0
			var grain: float = (float(n_grain[ni]) / 255.0 - 0.5) * 0.08
			var split_x: int = int(float(TEX_SIZE) * 0.62) + int((float(y) - 256.0) * 0.12)
			var r: float
			var g: float
			var b: float
			if x < split_x - 3:
				# Warm coral-pink school eraser side
				r = 0.87 + grain
				g = 0.38 + grain * 0.7
				b = 0.36 + grain * 0.7
			elif x > split_x + 3:
				# Classic abrasive blue rubber side
				r = 0.25 + grain * 0.7
				g = 0.44 + grain * 0.8
				b = 0.74 + grain
			else:
				# Crisp cream-white transition seam
				r = 0.88 + grain
				g = 0.84 + grain
				b = 0.78 + grain

			# Rubber abrasive grit speckles
			if speck_val > 0.74:
				r *= 0.82
				g *= 0.82
				b *= 0.82
			elif speck_val < 0.22:
				r = minf(1.0, r + 0.08)
				g = minf(1.0, g + 0.08)
				b = minf(1.0, b + 0.08)

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_crate_wood() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_grain: PackedByteArray = _make_noise_bytes(701, 0.055, 3)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var grain: float = (float(n_grain[ni]) / 255.0 - 0.5) * 0.10
			var r: float = 0.72 + grain
			var g: float = 0.51 + grain * 0.8
			var b: float = 0.29 + grain * 0.5

			# Horizontal plank seams
			if y % 128 < 4:
				r *= 0.52
				g *= 0.50
				b *= 0.48

			# Outer bevel border
			var border: int = mini(mini(x, TEX_SIZE - 1 - x), mini(y, TEX_SIZE - 1 - y))
			if border < 28:
				r *= 0.82
				g *= 0.80
				b *= 0.78
			elif border < 34:
				r *= 0.58
				g *= 0.55
				b *= 0.52

			# Diagonal fracture crack seams for destructible readability
			var d1: int = abs((x - y) - 12)
			var d2: int = abs((x + y) - TEX_SIZE)
			if (d1 < 2 and x > 90 and x < 240) or (d2 < 2 and x > 260 and x < 420):
				r *= 0.35
				g *= 0.32
				b *= 0.30

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_domino_ivory() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_ivory: PackedByteArray = _make_noise_bytes(801, 0.04, 2)
	var pips: Array[Vector2] = [
		Vector2(170, 100), Vector2(342, 100), Vector2(256, 165),
		Vector2(170, 347), Vector2(256, 392), Vector2(342, 437),
	]
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var grain: float = (float(n_ivory[ni]) / 255.0 - 0.5) * 0.035
			var r: float = 0.95 + grain
			var g: float = 0.92 + grain
			var b: float = 0.83 + grain

			# Subtle outer edge bevel
			var edge: int = mini(mini(x, TEX_SIZE - 1 - x), mini(y, TEX_SIZE - 1 - y))
			if edge < 14:
				r *= 0.88
				g *= 0.86
				b *= 0.82

			# Center divider bar
			if abs(y - 256) < 6 and x > 32 and x < TEX_SIZE - 32:
				r = 0.16
				g = 0.14
				b = 0.14

			# Dark inlaid pips
			for pip: Vector2 in pips:
				var dist: float = Vector2(float(x), float(y)).distance_to(pip)
				if dist < 24.0:
					r = 0.14
					g = 0.13
					b = 0.15
					break
				elif dist < 28.0:
					r *= 0.72
					g *= 0.70
					b *= 0.68

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_copper_coil() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_metal: PackedByteArray = _make_noise_bytes(901, 0.05, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var fine: float = (float(n_metal[ni]) / 255.0 - 0.5) * 0.06
			# Tightly wound copper wire ridges along Y
			var wire_phase: float = float(y % 16) / 16.0
			var ridge: float = sin(wire_phase * PI)
			var r: float = lerpf(0.45, 0.90, ridge) + fine
			var g: float = lerpf(0.20, 0.49, ridge) + fine * 0.6
			var b: float = lerpf(0.11, 0.28, ridge) + fine * 0.4
			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_steel_metal() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_brush: PackedByteArray = _make_noise_bytes(1001, 0.05, 3)
	var rivets: Array[Vector2] = [
		Vector2(64, 48), Vector2(192, 48), Vector2(320, 48), Vector2(448, 48),
		Vector2(64, 464), Vector2(192, 464), Vector2(320, 464), Vector2(448, 464),
	]
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni_brush: int = (y * TEX_SIZE + ((x / 6) * 6)) % (TEX_SIZE * TEX_SIZE)
			var brush: float = (float(n_brush[ni_brush]) / 255.0 - 0.5) * 0.11
			var r: float = 0.65 + brush
			var g: float = 0.69 + brush
			var b: float = 0.74 + brush

			# Machined panel seam
			if y < 6 or y > TEX_SIZE - 7:
				r *= 0.70
				g *= 0.72
				b *= 0.75

			for rv: Vector2 in rivets:
				var dist: float = Vector2(float(x), float(y)).distance_to(rv)
				if dist < 11.0:
					var shade: float = 1.15 - (dist / 11.0) * 0.35
					r *= shade
					g *= shade
					b *= shade
					break
				elif dist < 14.0:
					r *= 0.62
					g *= 0.64
					b *= 0.68

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_book_cover() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_cloth: PackedByteArray = _make_noise_bytes(1101, 0.12, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var cloth: float = (float(n_cloth[ni]) / 255.0 - 0.5) * 0.05
			var weave: float = 0.02 if ((x / 4 + y / 4) % 2 == 0) else -0.02
			var r: float = 0.12 + cloth + weave
			var g: float = 0.17 + cloth + weave
			var b: float = 0.30 + cloth + weave

			# Gold foil embossed frame border
			var edge: int = mini(mini(x, TEX_SIZE - 1 - x), mini(y, TEX_SIZE - 1 - y))
			if (edge >= 24 and edge <= 29) or (edge >= 38 and edge <= 40):
				r = 0.86
				g = 0.69
				b = 0.28

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_flag_red() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_weave: PackedByteArray = _make_noise_bytes(1201, 0.10, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var grain: float = (float(n_weave[ni]) / 255.0 - 0.5) * 0.07
			var twill: float = 0.025 if ((x + y) % 8 < 4) else -0.025
			var r: float = 0.82 + grain + twill
			var g: float = 0.16 + grain * 0.5 + twill * 0.5
			var b: float = 0.18 + grain * 0.5 + twill * 0.5

			# Stitched golden-cream trim near top/bottom borders
			if (y >= 16 and y <= 24) or (y >= TEX_SIZE - 25 and y <= TEX_SIZE - 17):
				if (x / 10) % 2 == 0:
					r = 0.94
					g = 0.82
					b = 0.45

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)
