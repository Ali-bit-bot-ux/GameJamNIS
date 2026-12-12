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
		{
			"tex": "water_ink",
			"mat": "mat_water_ink",
			"metallic": 0.0,
			"roughness": 0.14,
			"transparency": 1,
			"cull_mode": 2,
			"albedo_color": Color(0.32, 0.72, 0.88, 0.48),
		},
		{
			"tex": "mirror_glass",
			"mat": "mat_mirror_glass",
			"metallic": 0.92,
			"roughness": 0.08,
		},
		{
			"tex": "laser_ruby",
			"mat": "mat_laser_ruby",
			"metallic": 0.0,
			"roughness": 0.18,
			"emission_enabled": true,
			"emission": Color(0.95, 0.14, 0.16, 1.0),
			"emission_energy_multiplier": 1.6,
		},
		{"tex": "pencil_yellow", "mat": "mat_pencil_yellow", "metallic": 0.05, "roughness": 0.45},
		{
			"tex": "wind_stream",
			"mat": "mat_wind_stream",
			"metallic": 0.0,
			"roughness": 0.25,
			"transparency": 1,
			"cull_mode": 2,
			"albedo_color": Color(0.55, 0.88, 0.72, 0.34),
		},
		{"tex": "chrono_brass", "mat": "mat_chrono_brass", "metallic": 0.82, "roughness": 0.32},
		{
			"tex": "ghost_sketch",
			"mat": "mat_ghost_sketch",
			"metallic": 0.05,
			"roughness": 0.65,
			"transparency": 1,
			"albedo_color": Color(0.55, 0.78, 1.0, 0.72),
			"emission_enabled": true,
			"emission": Color(0.35, 0.64, 0.98, 1.0),
			"emission_energy_multiplier": 0.35,
			"rim_enabled": true,
			"rim": 0.55,
			"rim_tint": 0.50,
		},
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
			spec
		)

	var elapsed: int = Time.get_ticks_msec() - start_ms
	print("[generate_assets] Generated %d textures and materials in %d ms" % [specs.size(), elapsed])
	quit(0)


func _write_material_tres(
	mat_path: String,
	mat_name: String,
	tex_res_path: String,
	spec: Dictionary
) -> void:
	var metallic: float = float(spec["metallic"])
	var roughness: float = float(spec["roughness"])
	var extra: String = ""
	if mat_name in ["mat_paper_grid", "mat_paper_lined"]:
		extra += "metallic_specular = 0.050\n"
	if spec.has("transparency"):
		extra += "transparency = %d\n" % int(spec["transparency"])
	if spec.has("cull_mode"):
		extra += "cull_mode = %d\n" % int(spec["cull_mode"])
	if spec.has("albedo_color"):
		var col: Color = spec["albedo_color"]
		extra += "albedo_color = Color(%.3f, %.3f, %.3f, %.3f)\n" % [col.r, col.g, col.b, col.a]
	if bool(spec.get("emission_enabled", false)):
		var em: Color = spec.get("emission", Color(1.0, 1.0, 1.0, 1.0))
		var energy: float = float(spec.get("emission_energy_multiplier", 1.0))
		extra += "emission_enabled = true\n"
		extra += "emission = Color(%.3f, %.3f, %.3f, %.3f)\n" % [em.r, em.g, em.b, em.a]
		extra += "emission_energy_multiplier = %.3f\n" % energy
	if bool(spec.get("rim_enabled", false)):
		extra += "rim_enabled = true\n"
		extra += "rim = %.3f\n" % float(spec.get("rim", 0.5))
		extra += "rim_tint = %.3f\n" % float(spec.get("rim_tint", 0.5))

	var content: String = (
		"[gd_resource type=\"StandardMaterial3D\" load_steps=2 format=3]\n\n"
		+ "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"1\"]\n\n" % tex_res_path
		+ "[resource]\n"
		+ "resource_name = \"%s\"\n" % mat_name
		+ "albedo_texture = ExtResource(\"1\")\n"
		+ "metallic = %.3f\n" % metallic
		+ "roughness = %.3f\n" % roughness
		+ extra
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
		"water_ink":
			return _gen_water_ink()
		"mirror_glass":
			return _gen_mirror_glass()
		"laser_ruby":
			return _gen_laser_ruby()
		"pencil_yellow":
			return _gen_pencil_yellow()
		"wind_stream":
			return _gen_wind_stream()
		"chrono_brass":
			return _gen_chrono_brass()
		"ghost_sketch":
			return _gen_ghost_sketch()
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


func _create_rgba_bytes() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(TEX_SIZE * TEX_SIZE * 4)
	return bytes


func _set_rgba(bytes: PackedByteArray, x: int, y: int, r: float, g: float, b: float, a: float) -> void:
	var idx: int = (y * TEX_SIZE + x) * 4
	bytes[idx] = clampi(int(r * 255.0), 0, 255)
	bytes[idx + 1] = clampi(int(g * 255.0), 0, 255)
	bytes[idx + 2] = clampi(int(b * 255.0), 0, 255)
	bytes[idx + 3] = clampi(int(a * 255.0), 0, 255)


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


func _gen_water_ink() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_flow: PackedByteArray = _make_noise_bytes(1301, 0.024, 3)
	var n_caustic: PackedByteArray = _make_noise_bytes(1302, 0.065, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var flow: float = float(n_flow[ni]) / 255.0
			var caustic: float = float(n_caustic[ni]) / 255.0
			var wave: float = 0.5 + 0.5 * sin(float(y) * 0.095 + flow * 6.0 + sin(float(x) * 0.04) * 1.4)
			var ripple: float = pow(wave, 2.2) * 0.24 + (caustic - 0.5) * 0.12
			var blotch: float = (flow - 0.5) * 0.16

			# Luminous aqua-white base so albedo_color(0.32, 0.72, 0.88, 0.48) produces rich watercolor turquoise
			var r: float = 0.74 + ripple + blotch * 0.7
			var g: float = 0.88 + ripple * 0.65 + blotch * 0.45
			var b: float = 0.92 + ripple * 0.45 + blotch * 0.35

			# Top meniscus watercolor pigment rim
			if y < 22:
				var foam: float = 1.0 - float(y) / 22.0
				r = lerpf(r, 0.97, foam * 0.65)
				g = lerpf(g, 0.99, foam * 0.65)
				b = lerpf(b, 1.00, foam * 0.65)

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_mirror_glass() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_polish: PackedByteArray = _make_noise_bytes(1401, 0.07, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni_streak: int = (y * TEX_SIZE + ((x / 5) * 5)) % (TEX_SIZE * TEX_SIZE)
			var polish: float = (float(n_polish[ni_streak]) / 255.0 - 0.5) * 0.06
			var grad: float = 0.04 * sin(float(x + y) * 0.015)

			var r: float = 0.80 + polish + grad
			var g: float = 0.90 + polish + grad
			var b: float = 0.94 + polish + grad

			# Diagonal specular reflection streaks
			var diag: float = float(x) * 0.75 + float(y)
			var s1: float = exp(-pow((diag - 260.0) / 28.0, 2.0)) * 0.18
			var s2: float = exp(-pow((diag - 340.0) / 14.0, 2.0)) * 0.14
			var s3: float = exp(-pow((diag - 560.0) / 22.0, 2.0)) * 0.12
			var glint: float = s1 + s2 + s3
			r += glint
			g += glint
			b += glint * 0.9

			# Subtle optical bevel edge
			var edge: int = mini(mini(x, TEX_SIZE - 1 - x), mini(y, TEX_SIZE - 1 - y))
			if edge < 12:
				var rim: float = 0.82 + 0.18 * (float(edge) / 12.0)
				r *= rim
				g *= rim
				b *= rim

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_laser_ruby() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_crystal: PackedByteArray = _make_noise_bytes(1501, 0.045, 3)
	var n_facet: PackedByteArray = _make_noise_bytes(1502, 0.11, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var crys: float = float(n_crystal[ni]) / 255.0
			var facet_raw: float = float(n_facet[ni]) / 255.0
			# Sharp angular ruby crystal facets
			var facet: float = absf(sin((float(x) * 0.045 + float(y) * 0.032 + crys * 2.5) * PI))
			var core: float = 0.5 + 0.5 * sin(float(x - y) * 0.035 + facet_raw * 2.0)

			var r: float = lerpf(0.68, 0.98, facet * 0.65 + core * 0.35)
			var g: float = lerpf(0.06, 0.24, pow(facet, 3.0) * 0.7 + facet_raw * 0.3)
			var b: float = lerpf(0.10, 0.30, pow(facet, 2.5) * 0.7 + core * 0.3)

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_pencil_yellow() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_lacquer: PackedByteArray = _make_noise_bytes(1601, 0.06, 3)
	var n_wood: PackedByteArray = _make_noise_bytes(1602, 0.12, 2)
	var facet_width: float = float(TEX_SIZE) / 6.0
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var lacquer: float = (float(n_lacquer[ni]) / 255.0 - 0.5) * 0.055
			var grain: float = (float(n_wood[(y * TEX_SIZE + ((x / 3) * 3)) % (TEX_SIZE * TEX_SIZE)]) / 255.0 - 0.5) * 0.04

			# Six hexagonal pencil facets across U with crisp highlight/shadow ridges
			var f_pos: float = fposmod(float(x), facet_width) / facet_width
			var facet_idx: int = int(floor(float(x) / facet_width)) % 6
			var facet_tone: float = 0.94 + 0.10 * sin(float(facet_idx) * 1.15)
			var edge_dist: float = minf(f_pos, 1.0 - f_pos)
			var edge_shade: float = 1.0
			if edge_dist < 0.055:
				edge_shade = 0.74 + 0.26 * (edge_dist / 0.055)
			elif f_pos > 0.10 and f_pos < 0.24:
				edge_shade = 1.06

			var r: float = (0.93 * facet_tone + lacquer + grain * 0.6) * edge_shade
			var g: float = (0.71 * facet_tone + lacquer * 0.85 + grain * 0.5) * edge_shade
			var b: float = (0.16 * facet_tone + lacquer * 0.4 + grain * 0.3) * edge_shade

			# Fine dark-ochre hatching strokes along each facet
			if (x + y * 2) % 29 == 0 and edge_dist > 0.10:
				r *= 0.92
				g *= 0.90
				b *= 0.86

			# Subtle dark-green/gold stamped school pencil stripe on facet 2
			if facet_idx == 2 and f_pos > 0.38 and f_pos < 0.62 and y > 70 and y < 190:
				if (y % 18) < 10:
					r = lerpf(r, 0.20, 0.70)
					g = lerpf(g, 0.36, 0.70)
					b = lerpf(b, 0.24, 0.70)

			# Raw cedar wood collar seam near sharpening end (visible on CylinderMesh side UVs v in [0, 0.5])
			var v_side_dist: int = mini(y, abs(256 - y))
			if v_side_dist < 18 or y > TEX_SIZE - 20:
				var wood_tone: float = 1.0 - float(mini(v_side_dist, TEX_SIZE - 1 - y)) / 20.0
				r = lerpf(r, 0.78 + grain, 0.85 * wood_tone)
				g = lerpf(g, 0.56 + grain * 0.8, 0.85 * wood_tone)
				b = lerpf(b, 0.33 + grain * 0.5, 0.85 * wood_tone)

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_wind_stream() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_flow: PackedByteArray = _make_noise_bytes(1701, 0.022, 3)
	var n_wisp: PackedByteArray = _make_noise_bytes(1702, 0.075, 2)
	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var flow: float = float(n_flow[ni]) / 255.0
			var wisp: float = float(n_wisp[ni]) / 255.0

			# Watercolor aerodynamic vertical streamlines & gentle swirling eddies
			var streak_phase: float = float(x) * 0.095 + sin(float(y) * 0.025 + flow * 4.0) * 2.1
			var ribbon: float = pow(0.5 + 0.5 * sin(streak_phase), 2.4)
			var secondary: float = pow(0.5 + 0.5 * sin(float(x) * 0.19 - float(y) * 0.03 + wisp * 3.5), 3.0)
			var air_band: float = ribbon * 0.65 + secondary * 0.35

			var r: float = 0.76 + air_band * 0.22 + (wisp - 0.5) * 0.06
			var g: float = 0.88 + air_band * 0.12 + (flow - 0.5) * 0.05
			var b: float = 0.84 + air_band * 0.15 + (wisp - 0.5) * 0.05

			# Soft watercolor edge wash at top and bottom
			var edge_y: int = mini(y, TEX_SIZE - 1 - y)
			if edge_y < 28:
				var wash: float = float(edge_y) / 28.0
				r = lerpf(0.95, r, wash)
				g = lerpf(0.99, g, wash)
				b = lerpf(0.97, b, wash)

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_chrono_brass() -> Image:
	var bytes: PackedByteArray = _create_rgb_bytes()
	var n_brush: PackedByteArray = _make_noise_bytes(1801, 0.04, 3)
	var n_patina: PackedByteArray = _make_noise_bytes(1802, 0.09, 2)
	var top_center := Vector2(128.0, 384.0)
	var bot_center := Vector2(384.0, 384.0)
	var cap_radius: float = 128.0

	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var ni_brush: int = (y * TEX_SIZE + ((x / 4) * 4)) % (TEX_SIZE * TEX_SIZE)
			var brush: float = (float(n_brush[ni_brush]) / 255.0 - 0.5) * 0.09
			var patina: float = (float(n_patina[ni]) / 255.0 - 0.5) * 0.08

			# Warm aged brass base (also used on CylinderMesh side wall v in [0, 0.5])
			var knurl: float = 0.05 * sin(float(x) * 0.24) if y < 256 else 0.0
			var r: float = 0.84 + brush + patina + knurl
			var g: float = 0.66 + brush * 0.85 + patina * 0.8 + knurl * 0.8
			var b: float = 0.29 + brush * 0.50 + patina * 0.5 + knurl * 0.4

			# Check CylinderMesh top cap (center 128, 384) and bottom cap (center 384, 384)
			var p := Vector2(float(x), float(y))
			var d_top: float = p.distance_to(top_center)
			var d_bot: float = p.distance_to(bot_center)
			var use_top: bool = d_top <= cap_radius
			var use_bot: bool = d_bot <= cap_radius
			if use_top or use_bot:
				var center: Vector2 = top_center if use_top else bot_center
				var rel: Vector2 = p - center
				var r_norm: float = rel.length() / cap_radius
				var angle: float = atan2(rel.y, rel.x)

				if r_norm > 0.89:
					# Dark patinated bronze bezel rim
					r = 0.62 + brush + patina * 0.7
					g = 0.45 + brush * 0.8 + patina * 0.6
					b = 0.18 + brush * 0.4 + patina * 0.4
				elif r_norm < 0.76:
					# Warm antique cream-gold inner dial face
					r = 0.93 + brush * 0.6 + patina * 0.5
					g = 0.84 + brush * 0.55 + patina * 0.45
					b = 0.56 + brush * 0.4 + patina * 0.35

				# Concentric engraved chapter rings
				if absf(r_norm - 0.88) < 0.018 or absf(r_norm - 0.73) < 0.014 or absf(r_norm - 0.40) < 0.012:
					r *= 0.42
					g *= 0.38
					b *= 0.32

				# 12 bold hour ticks & 60 fine minute ticks
				if r_norm >= 0.73 and r_norm <= 0.88:
					var deg: float = fposmod(rad_to_deg(angle) + 360.0, 360.0)
					var mod_hour: float = fposmod(deg + 2.5, 30.0) - 2.5
					var mod_min: float = fposmod(deg + 1.0, 6.0) - 1.0
					if absf(mod_hour) < 2.2:
						r = 0.18
						g = 0.14
						b = 0.11
					elif absf(mod_min) < 0.95 and r_norm >= 0.78:
						r = 0.28
						g = 0.22
						b = 0.16

				# Center brass pivot boss
				if r_norm < 0.10:
					r = 0.88 + brush
					g = 0.69 + brush * 0.8
					b = 0.28 + brush * 0.5

			_set_rgb(bytes, x, y, r, g, b)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8, bytes)


func _gen_ghost_sketch() -> Image:
	var bytes: PackedByteArray = _create_rgba_bytes()
	var n_vellum: PackedByteArray = _make_noise_bytes(1901, 0.032, 3)
	var n_grain: PackedByteArray = _make_noise_bytes(1902, 0.11, 2)
	var c_left := Vector2(128.0, 256.0)
	var c_right := Vector2(384.0, 256.0)

	for y: int in range(TEX_SIZE):
		for x: int in range(TEX_SIZE):
			var ni: int = y * TEX_SIZE + x
			var vellum: float = (float(n_vellum[ni]) / 255.0 - 0.5) * 0.10
			var grain: float = (float(n_grain[ni]) / 255.0 - 0.5) * 0.08

			# Translucent icy-blue tracing paper (vellum) base
			var r: float = 0.86 + vellum * 0.6 + grain * 0.5
			var g: float = 0.92 + vellum * 0.5 + grain * 0.4
			var b: float = 0.98 + vellum * 0.3 + grain * 0.3
			var a: float = clampf(0.70 + vellum * 0.5, 0.58, 0.82)

			# Fine diagonal pencil cross-hatching strokes
			var hatch_a: bool = ((x + y) % 16) < 2
			var hatch_b: bool = ((x - y + TEX_SIZE) % 24) == 0
			if hatch_a:
				var ink_strength: float = 0.48 + clampf(float(n_grain[ni]) / 255.0, 0.0, 1.0) * 0.28
				r = lerpf(r, 0.18, ink_strength)
				g = lerpf(g, 0.32, ink_strength)
				b = lerpf(b, 0.52, ink_strength)
				a = maxf(a, 0.88)
			elif hatch_b:
				r = lerpf(r, 0.26, 0.34)
				g = lerpf(g, 0.42, 0.34)
				b = lerpf(b, 0.64, 0.34)
				a = maxf(a, 0.82)

			# Dashed drafting construction grid lines every 64px
			if (x % 64 < 2 and (y % 16) < 8) or (y % 64 < 2 and (x % 16) < 8):
				r = lerpf(r, 0.20, 0.55)
				g = lerpf(g, 0.38, 0.55)
				b = lerpf(b, 0.62, 0.55)
				a = maxf(a, 0.86)

			# Equatorial & tropic dashed sketch rings wrapping around the sphere/torus
			var is_equator: bool = abs(y - 256) <= 4 and (x % 24) < 13
			var is_tropic: bool = (abs(y - 144) <= 2 or abs(y - 368) <= 2) and (x % 20) < 10
			var is_hairline: bool = abs(y - 242) <= 1 or abs(y - 270) <= 1
			if is_equator or is_tropic:
				r = 0.12
				g = 0.25
				b = 0.46
				a = 0.98
			elif is_hairline:
				r = lerpf(r, 0.96, 0.72)
				g = lerpf(g, 0.99, 0.72)
				b = 1.00
				a = maxf(a, 0.92)

			# Compass-drawn dashed circles & center crosshairs on front/back hemispheres
			var p := Vector2(float(x), float(y))
			for center: Vector2 in [c_left, c_right]:
				var rel: Vector2 = p - center
				var dist: float = rel.length()
				var ang: float = fposmod(atan2(rel.y, rel.x) + TAU, TAU)
				var outer_dash: bool = fposmod(ang, TAU / 16.0) < (TAU / 32.0)
				var inner_dash: bool = fposmod(ang, TAU / 12.0) < (TAU / 24.0)
				if absf(dist - 78.0) < 3.5 and outer_dash:
					r = 0.11
					g = 0.23
					b = 0.44
					a = 0.99
				elif absf(dist - 83.0) < 1.6 and outer_dash:
					r = 0.96
					g = 0.99
					b = 1.00
					a = 0.92
				elif absf(dist - 42.0) < 2.2 and inner_dash:
					r = 0.16
					g = 0.34
					b = 0.58
					a = 0.95
				elif (absf(rel.x) < 1.5 and absf(rel.y) < 14.0) or (absf(rel.y) < 1.5 and absf(rel.x) < 14.0):
					r = 0.14
					g = 0.28
					b = 0.50
					a = 0.96

			_set_rgba(bytes, x, y, r, g, b, a)
	return Image.create_from_data(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8, bytes)
