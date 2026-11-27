extends SceneTree

const RAW_DAY_PATH := "C:/Users/kennedy/.gemini/antigravity/brain/c5721d87-79c5-4275-98f8-971d017a41eb/agdangan_cover_day_raw_1795784413371.jpg"
const RAW_AFTERNOON_PATH := "C:/Users/kennedy/.gemini/antigravity/brain/c5721d87-79c5-4275-98f8-971d017a41eb/agdangan_cover_afternoon_raw_1795784518480.jpg"
const RAW_NIGHT_PATH := "C:/Users/kennedy/.gemini/antigravity/brain/c5721d87-79c5-4275-98f8-971d017a41eb/agdangan_cover_night_refined_1795784549087.jpg"

const OUT_COVER_DEFAULT := "res://assets/ui/title_cover.png"
const OUT_COVER_DAY := "res://assets/ui/title_cover_day.png"
const OUT_COVER_AFTERNOON := "res://assets/ui/title_cover_afternoon.png"
const OUT_COVER_NIGHT := "res://assets/ui/title_cover_night.png"

const TARGET_W := 640
const TARGET_H := 360

const BAYER_4X4 := [
	0.0 / 16.0,  8.0 / 16.0,  2.0 / 16.0, 10.0 / 16.0,
	12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0,  6.0 / 16.0,
	3.0 / 16.0, 11.0 / 16.0,  1.0 / 16.0,  9.0 / 16.0,
	15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0,  5.0 / 16.0,
]


func _init() -> void:
	var ok := _run()
	quit(0 if ok else 1)


func _run() -> bool:
	print("=== process_title_cover.gd: Processando Dia / Tarde / Noite (640x360 nativo) ===")
	var jobs := [
		{"src": RAW_DAY_PATH, "out": OUT_COVER_DAY, "copy_default": true, "mode": "day"},
		{"src": RAW_AFTERNOON_PATH, "out": OUT_COVER_AFTERNOON, "copy_default": false, "mode": "afternoon"},
		{"src": RAW_NIGHT_PATH, "out": OUT_COVER_NIGHT, "copy_default": false, "mode": "night"},
	]
	for job in jobs:
		if not _process_single_cover(str(job["src"]), str(job["out"]), bool(job["copy_default"]), str(job["mode"])):
			return false
	print("=== process_title_cover.gd concluído com sucesso! ===")
	return true


func _process_single_cover(src_path: String, out_res_path: String, also_default: bool, mode: String) -> bool:
	var raw := Image.new()
	var err := raw.load(src_path)
	if err != OK:
		push_error("Falha ao carregar %s (%d)" % [src_path, err])
		return false
	raw.convert(Image.FORMAT_RGBA8)
	var cropped := _crop_to_aspect(raw, 16.0 / 9.0)
	var logical := _downsample_block_representative(cropped, TARGET_W, TARGET_H)

	# Escurecimento gradual muito sutil apenas na base (y = 304..360) para legibilidade limpa da barra horizontal
	for y in range(304, TARGET_H):
		var t := clampf(float(y - 304) / float(TARGET_H - 304), 0.0, 1.0)
		var factor := lerpf(1.0, 0.84, t * t)
		for x in range(TARGET_W):
			var c := logical.get_pixel(x, y)
			logical.set_pixel(x, y, Color(c.r * factor, c.g * factor, c.b * factor, 1.0))

	# Paleta rica estilo Eastward/Sea of Stars (~96 cores + destaques da Cruz Luminosa, telhados e postes)
	var palette := _build_median_cut_palette(logical, 96, false)
	palette.append(Color("#FFF8DE"))
	palette.append(Color("#FFE08A"))
	palette.append(Color("#B84A32"))
	if mode == "night":
		palette.append(Color("#FFFDF0"))
		palette.append(Color("#FFD36E"))
		palette.append(Color("#0E1832"))
	elif mode == "afternoon":
		palette.append(Color("#FFF3B8"))
		palette.append(Color("#FFA94D"))
	else:
		palette.append(Color("#1A78D4"))
		palette.append(Color("#FFFFFF"))

	var quantized := _quantize_with_selective_bayer(logical, palette)
	_restore_luminous_highlights(logical, quantized, mode)
	_cleanup_isolated_pixels(quantized)

	if mode in ["day", "night"]:
		_report_landmarks(quantized, mode)

	var out_abs := ProjectSettings.globalize_path(out_res_path)
	var save_err: int = quantized.save_png(out_abs)
	if save_err != OK:
		push_error("Falha ao salvar %s (%d)" % [out_abs, save_err])
		return false
	print("[OK] Salvo %s (%dx%d, %d cores)" % [out_res_path, quantized.get_width(), quantized.get_height(), palette.size()])

	if also_default:
		var def_abs := ProjectSettings.globalize_path(OUT_COVER_DEFAULT)
		if quantized.save_png(def_abs) != OK:
			push_error("Falha ao salvar %s" % def_abs)
			return false
		print("[OK] Salvo padrão %s" % OUT_COVER_DEFAULT)
	return true


func _restore_luminous_highlights(src_logical: Image, dst_quant: Image, mode: String) -> void:
	# Preserva o brilho limpo da Cruz Luminosa no topo da torre e dos focos quentes dos postes à noite
	for y in range(28, 300):
		for x in range(80, 560):
			var s := src_logical.get_pixel(x, y)
			var is_cross_crown := (x >= 410 and x <= 476 and y >= 32 and y <= 92 and s.r > 0.86 and s.g > 0.82 and s.b > 0.66)
			var is_night_beacon := (mode == "night" and s.r > 0.90 and s.g > 0.78 and s.b > 0.45)
			if is_cross_crown or is_night_beacon:
				dst_quant.set_pixel(x, y, Color(s.r, s.g, s.b, 1.0))


func _report_landmarks(img: Image, mode: String) -> void:
	var min_x := TARGET_W; var max_x := -1
	var min_y := TARGET_H; var max_y := -1
	var cross_xs: Array[int] = []
	var cross_ys: Array[int] = []
	for y in range(24, 120):
		for x in range(400, 480):
			var c := img.get_pixel(x, y)
			if c.r > 0.78 and c.g > 0.75 and c.b > 0.62:
				cross_xs.append(x)
				cross_ys.append(y)
				min_x = mini(min_x, x); max_x = maxi(max_x, x)
				min_y = mini(min_y, y); max_y = maxi(max_y, y)

	var cx := 442; var cy := 62
	if not cross_xs.is_empty():
		var sx := 0; var sy := 0
		for v in cross_xs: sx += v
		for v in cross_ys: sy += v
		cx = int(roundf(float(sx) / float(cross_xs.size())))
		cy = int(roundf(float(sy) / float(cross_ys.size())))

	print("[Landmark 640x360 (%s)] Crown cross bbox: Rect2(%d, %d, %d, %d) | center=Vector2(%d, %d)" % [
		mode, min_x, min_y, maxi(0, max_x - min_x + 1), maxi(0, max_y - min_y + 1), cx, cy
	])


func _crop_to_aspect(img: Image, target_aspect: float) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var cur := float(w) / float(h)
	if absf(cur - target_aspect) < 0.002:
		return img
	var cw := w
	var ch := h
	if cur > target_aspect:
		cw = int(round(float(h) * target_aspect))
	else:
		ch = int(round(float(w) / target_aspect))
	var ox := int((w - cw) * 0.5)
	var oy := int((h - ch) * 0.5)
	var out := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(ox, oy, cw, ch), Vector2i.ZERO)
	return out


func _downsample_block_representative(src: Image, dst_w: int, dst_h: int) -> Image:
	var sw := src.get_width()
	var sh := src.get_height()
	var out := Image.create(dst_w, dst_h, false, Image.FORMAT_RGBA8)
	for dy in range(dst_h):
		var y0 := int(floor(float(dy) * float(sh) / float(dst_h)))
		var y1 := maxi(y0 + 1, int(floor(float(dy + 1) * float(sh) / float(dst_h))))
		for dx in range(dst_w):
			var x0 := int(floor(float(dx) * float(sw) / float(dst_w)))
			var x1 := maxi(x0 + 1, int(floor(float(dx + 1) * float(sw) / float(dst_w))))
			var samples: Array[Color] = []
			var r_sum := 0.0
			var g_sum := 0.0
			var b_sum := 0.0
			for sy in range(y0, mini(sh, y1)):
				for sx in range(x0, mini(sw, x1)):
					var c := src.get_pixel(sx, sy)
					samples.append(c)
					r_sum += c.r
					g_sum += c.g
					b_sum += c.b
			var n := float(maxi(1, samples.size()))
			var mean := Color(r_sum / n, g_sum / n, b_sum / n, 1.0)
			var best := samples[0]
			var best_score := 1e9
			for s in samples:
				var d := _color_dist_sq(s, mean)
				if d < best_score:
					best_score = d
					best = s
			out.set_pixel(dx, dy, Color(best.r, best.g, best.b, 1.0))
	return out


func _build_median_cut_palette(img: Image, target_colors: int, ignore_transparent: bool) -> Array[Color]:
	var w := img.get_width()
	var h := img.get_height()
	var unique_cols: Dictionary = {}
	var buckets_data: Array[Color] = []
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if ignore_transparent and c.a < 0.5:
				continue
			var key := (int(c.r * 63.0) << 12) | (int(c.g * 63.0) << 6) | int(c.b * 63.0)
			if not unique_cols.has(key):
				var qc := Color(c.r, c.g, c.b, 1.0)
				unique_cols[key] = true
				buckets_data.append(qc)

	if buckets_data.is_empty():
		return [Color.BLACK]

	var buckets: Array = [buckets_data]
	while buckets.size() < target_colors:
		var split_idx := -1
		var max_range := -1.0
		var split_chan := 0
		for i in range(buckets.size()):
			var b: Array = buckets[i]
			if b.size() < 2:
				continue
			var r_min := 1.0; var r_max := 0.0
			var g_min := 1.0; var g_max := 0.0
			var b_min := 1.0; var b_max := 0.0
			for col in b:
				r_min = minf(r_min, col.r); r_max = maxf(r_max, col.r)
				g_min = minf(g_min, col.g); g_max = maxf(g_max, col.g)
				b_min = minf(b_min, col.b); b_max = maxf(b_max, col.b)
			var dr := r_max - r_min
			var dg := g_max - g_min
			var db := b_max - b_min
			var cur_max := maxf(dr, maxf(dg, db))
			if cur_max > max_range:
				max_range = cur_max
				split_idx = i
				if dr >= dg and dr >= db:
					split_chan = 0
				elif dg >= dr and dg >= db:
					split_chan = 1
				else:
					split_chan = 2
		if split_idx == -1 or max_range <= 0.005:
			break
		var target_bucket: Array = buckets[split_idx]
		target_bucket.sort_custom(func(a: Color, b_col: Color) -> bool:
			if split_chan == 0:
				return a.r < b_col.r
			elif split_chan == 1:
				return a.g < b_col.g
			return a.b < b_col.b
		)
		var mid := int(target_bucket.size() * 0.5)
		var left := target_bucket.slice(0, mid)
		var right := target_bucket.slice(mid, target_bucket.size())
		buckets.remove_at(split_idx)
		if not left.is_empty():
			buckets.append(left)
		if not right.is_empty():
			buckets.append(right)

	var palette: Array[Color] = []
	for b in buckets:
		var sr := 0.0; var sg := 0.0; var sb := 0.0
		for c in b:
			sr += c.r; sg += c.g; sb += c.b
		var n := float(b.size())
		palette.append(Color(sr / n, sg / n, sb / n, 1.0))
	return palette


func _quantize_with_selective_bayer(img: Image, palette: Array[Color]) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var lut: Dictionary = {}
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			var c_r := img.get_pixel(mini(w - 1, x + 1), y)
			var c_d := img.get_pixel(x, mini(h - 1, y + 1))
			var edge := maxf(_color_dist_sq(c, c_r), _color_dist_sq(c, c_d))
			var in_sky := (y < 175)
			var dither_amp := 0.005 if (in_sky and edge < 0.005) else (0.010 if edge < 0.005 else 0.0)
			var bayer := (float(BAYER_4X4[(y % 4) * 4 + (x % 4)]) - 0.5) * dither_amp
			var tr := clampf(c.r + bayer, 0.0, 1.0)
			var tg := clampf(c.g + bayer, 0.0, 1.0)
			var tb := clampf(c.b + bayer, 0.0, 1.0)
			var lkey := (int(roundf(tr * 63.0)) << 12) | (int(roundf(tg * 63.0)) << 6) | int(roundf(tb * 63.0))
			var qcol: Color
			if lut.has(lkey):
				qcol = lut[lkey] as Color
			else:
				qcol = _nearest_palette_color(Color(tr, tg, tb, 1.0), palette)
				lut[lkey] = qcol
			out.set_pixel(x, y, qcol)
	return out


func _cleanup_isolated_pixels(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var copy: Image = img.duplicate()
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c: Color = copy.get_pixel(x, y)
			var n: Color = copy.get_pixel(x, y - 1)
			var s: Color = copy.get_pixel(x, y + 1)
			var l: Color = copy.get_pixel(x - 1, y)
			var r: Color = copy.get_pixel(x + 1, y)
			var same := 0
			for nb in [n, s, l, r]:
				if _color_dist_sq(c, nb) < 0.002:
					same += 1
			if same == 0 and _color_dist_sq(n, s) < 0.002 and _color_dist_sq(l, r) < 0.002 and _color_dist_sq(n, l) < 0.002:
				img.set_pixel(x, y, n)


func _nearest_palette_color(c: Color, palette: Array[Color]) -> Color:
	var best := palette[0]
	var best_d := 1e9
	for p in palette:
		var d := _color_dist_sq(c, p)
		if d < best_d:
			best_d = d
			best = p
	return best


func _color_dist_sq(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11
