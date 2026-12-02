extends SceneTree

## Gera o ícone oficial definitivo de HUWAG (Monograma Tipográfico 'HWG' — Opção A):
## - Rasteriza diretamente os glifos reais 'H', 'W' e 'G' de res://assets/fonts/OMORI_GAME_PTBR.ttf
##   em grid nativo 128x128 (zero antialiasing suave, escalado 2x em Nearest Neighbor puro para 256x256).
## - Fusão interligada horizontal com W centralizado em leve destaque, recorte preto sólido reforçado
##   (Knockout #000000) entre a perna direita do H, as hastes do W e o arco contínuo do G, além de
##   sombra dura preta deslocada para baixo-direita idêntica ao logo da capa.
## - Centralização matemática exata da massa branca (margem esquerda == margem direita, topo == base)
##   dentro da moldura quadrada estilo Omori sobre fundo escuro limpo (#070910).
## - Salva res://assets/ui/huwag_icon.png (256x256) e res://assets/ui/huwag_icon.ico
##   multi-resolução (16, 32, 48, 64, 128, 256 px).

const TITLE_FONT: FontFile = preload("res://assets/fonts/OMORI_GAME_PTBR.ttf")

const COL_BG := Color("#070910")
const COL_BG_MIST := Color("#0B0F1B")
const COL_BLACK := Color("#000000")
const COL_WHITE := Color("#FFFFFF")

const BAYER_4X4: Array[int] = [
	0, 8, 2, 10,
	12, 4, 14, 6,
	3, 11, 1, 9,
	15, 7, 13, 5,
]

# Versão 16x16 pixel-a-pixel com separação preta explícita de 1px entre H | W | G
const ICON_16_ROWS: Array[String] = [
	"WWWWWWWWWWWWWWWW",
	"WkkkkkkkkkkkkkkW",
	"Wk............kW",
	"Wk...kW..Wk...kW",
	"WkWkWkW..Wk.WWkW",
	"WkWkWkW.WWkW..kW",
	"WkWWWkWW.WkW..kW",
	"WkWkWkWW.WkW.WkW",
	"WkWkWkW.WWkW.WkW",
	"WkWkWkW..Wk.WWkW",
	"Wk.k.k.kk.k..kkW",
	"Wk............kW",
	"Wk............kW",
	"Wk............kW",
	"WkkkkkkkkkkkkkkW",
	"WWWWWWWWWWWWWWWW",
]


func _init() -> void:
	call_deferred("_build_icon")


func _build_icon() -> void:
	var gh := await _rasterize_glyph("H", 78, 0.85, 1.32, 0.065)
	var gw := await _rasterize_glyph("W", 90, 0.89, 1.36, 0.075)
	var gg := await _rasterize_glyph("G", 78, 0.85, 1.32, 0.065)

	var img128 := _compose_monogram_128(gh, gw, gg)
	var img256 := img128.duplicate()
	img256.resize(256, 256, Image.INTERPOLATE_NEAREST)

	var img64 := _downsample_crisp_64(img128)
	var img48 := _downsample_crisp_48(img128)
	var img32 := _downsample_crisp_32(img128)
	var img16 := _rasterize_16()

	var png_path := ProjectSettings.globalize_path("res://assets/ui/huwag_icon.png")
	var ico_path := ProjectSettings.globalize_path("res://assets/ui/huwag_icon.ico")
	img256.save_png(png_path)

	var ico_frames: Array[Image] = [img16, img32, img48, img64, img128, img256]
	var ico_bytes := _pack_ico_png(ico_frames)
	var f := FileAccess.open(ico_path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(ico_bytes)
		f.close()

	# Gera folha temporária apenas quando solicitado via argumento --preview-sheet=<caminho>
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preview-sheet="):
			var sheet_path := arg.trim_prefix("--preview-sheet=")
			var sheet := _build_inspection_sheet(img256, img64, img48, img32, img16)
			sheet.save_png(sheet_path)

	print("[ICON] Oficializado Monograma HWG -> huwag_icon.png (256x256) e huwag_icon.ico (%d bytes)" % ico_bytes.size())
	quit(0)


func _rasterize_glyph(ch: String, font_size: int, sx: float, sy: float, embolden: float) -> Image:
	var fcopy := TITLE_FONT.duplicate() as FontFile
	fcopy.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	fcopy.hinting = TextServer.HINTING_NONE
	fcopy.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	fcopy.oversampling = 1.0

	var fv := FontVariation.new()
	fv.base_font = fcopy
	fv.variation_embolden = embolden
	fv.variation_transform = Transform2D(Vector2(sx, 0.0), Vector2(0.0, sy), Vector2.ZERO)

	var vp := SubViewport.new()
	vp.size = Vector2i(200, 200)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	vp.snap_2d_vertices_to_pixel = true

	var lbl := Label.new()
	lbl.text = ch
	lbl.position = Vector2(10, 10)
	lbl.size = Vector2(180, 180)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", fv)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	vp.add_child(lbl)

	root.add_child(vp)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw

	var raw := vp.get_texture().get_image()
	vp.queue_free()

	var min_x := 999
	var min_y := 999
	var max_x := -1
	var max_y := -1
	for y in range(raw.get_height()):
		for x in range(raw.get_width()):
			if raw.get_pixel(x, y).a >= 0.45:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)

	if max_x < min_x or max_y < min_y:
		return Image.create(4, 4, false, Image.FORMAT_RGBA8)

	var cw := max_x - min_x + 1
	var ch_px := max_y - min_y + 1
	var mask := Image.create(cw, ch_px, false, Image.FORMAT_RGBA8)
	mask.fill(Color(0, 0, 0, 0))
	for y in range(ch_px):
		for x in range(cw):
			if raw.get_pixel(min_x + x, min_y + y).a >= 0.45:
				mask.set_pixel(x, y, Color(1, 1, 1, 1))
	return mask


func _compose_monogram_128(gh: Image, gw: Image, gg: Image) -> Image:
	# 1. Estampa H, W e G em buffer temporário transparente para medir a caixa branca exata
	#    e centralizar matematicamente dentro da moldura 128x128.
	var layer := Image.create(160, 160, false, Image.FORMAT_RGBA8)
	layer.fill(Color(0, 0, 0, 0))

	# Fusão pelos contornos/sombras pretas sólidas com canal preto contínuo garantido entre
	# a perna direita inteira do H e a haste esquerda do W (sem decepar o topo direito do H!)
	var overlap_hw := -1
	var overlap_wg := 0

	var x_h := 20
	var x_w := x_h + gh.get_width() - overlap_hw
	var x_g := x_w + gw.get_width() - overlap_wg

	var mid_y := 80
	var y_h := mid_y - int(gh.get_height() / 2) + 2
	var y_g := mid_y - int(gg.get_height() / 2) + 1
	var y_w := mid_y - int(gw.get_height() / 2) - 1

	var full_clip := Rect2i(0, 0, 160, 160)
	_stamp_glyph_knockout(layer, gh, Vector2i(x_h, y_h), 2, Vector2i(3, 4), full_clip)
	_stamp_glyph_knockout(layer, gw, Vector2i(x_w, y_w), 2, Vector2i(3, 4), full_clip)
	_stamp_glyph_knockout(layer, gg, Vector2i(x_g, y_g), 2, Vector2i(3, 4), full_clip)

	# Mede os limites exatos dos pixels brancos (#FFFFFF) do conjunto HWG
	var w_min_x := 999
	var w_min_y := 999
	var w_max_x := -1
	var w_max_y := -1
	for y in range(160):
		for x in range(160):
			var c := layer.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.8:
				w_min_x = mini(w_min_x, x)
				w_min_y = mini(w_min_y, y)
				w_max_x = maxi(w_max_x, x)
				w_max_y = maxi(w_max_y, y)

	var white_w := w_max_x - w_min_x + 1
	var white_h := w_max_y - w_min_y + 1
	var dst_white_x := int(round((128.0 - float(white_w)) * 0.5))
	var dst_white_y := int(round((128.0 - float(white_h)) * 0.5))
	var shift_x := dst_white_x - w_min_x
	var shift_y := dst_white_y - w_min_y

	print(
		"[ICON] HWG white_size=%dx%d margins L=%d R=%d T=%d B=%d (from 128 edges)"
		% [
			white_w,
			white_h,
			dst_white_x,
			128 - (dst_white_x + white_w),
			dst_white_y,
			128 - (dst_white_y + white_h),
		]
	)

	# 2. Monta canvas final 128x128 com fundo #070910 e dithering Bayer sutil na base
	var canvas := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	canvas.fill(COL_BG)
	for y in range(98, 121):
		var prob := (float(y - 98) / 23.0) * 0.28
		for x in range(7, 121):
			var bayer := float(BAYER_4X4[(y % 4) * 4 + (x % 4)]) / 16.0
			if prob > bayer:
				canvas.set_pixel(x, y, COL_BG_MIST)

	# 3. Transfere o monograma centralizado respeitando a área interna da moldura (7..120)
	for y in range(160):
		var ty := y + shift_y
		if ty < 7 or ty > 120:
			continue
		for x in range(160):
			var tx := x + shift_x
			if tx < 7 or tx > 120:
				continue
			var c := layer.get_pixel(x, y)
			if c.a > 0.5:
				canvas.set_pixel(tx, ty, Color(c.r, c.g, c.b, 1.0))

	# 4. Moldura Omori elegante (2px preto externo + 3px branco nítido + 2px preto interno)
	for y in range(128):
		for x in range(128):
			var d := mini(mini(x, 127 - x), mini(y, 127 - y))
			if d <= 1:
				canvas.set_pixel(x, y, COL_BLACK)
			elif d <= 4:
				canvas.set_pixel(x, y, COL_WHITE)
			elif d <= 6:
				canvas.set_pixel(x, y, COL_BLACK)

	return canvas


func _stamp_glyph_knockout(
	canvas: Image,
	mask: Image,
	pos: Vector2i,
	outline_r: int,
	shadow_off: Vector2i,
	clip_rect: Rect2i
) -> void:
	var mw := mask.get_width()
	var mh := mask.get_height()

	# 1. Sombra dura sólida deslocada para baixo-direita
	var steps := maxi(absi(shadow_off.x), absi(shadow_off.y))
	for s in range(1, steps + 1):
		var ox := int(round(float(shadow_off.x) * float(s) / float(steps)))
		var oy := int(round(float(shadow_off.y) * float(s) / float(steps)))
		for y in range(mh):
			for x in range(mw):
				if mask.get_pixel(x, y).a < 0.5:
					continue
				for ky in range(-1, 2):
					for kx in range(-1, 2):
						var tx := pos.x + x + ox + kx
						var ty := pos.y + y + oy + ky
						if clip_rect.has_point(Vector2i(tx, ty)):
							canvas.set_pixel(tx, ty, COL_BLACK)

	# 2. Recorte preto sólido (Knockout #000000)
	var r_sq := outline_r * outline_r + 1
	for y in range(mh):
		for x in range(mw):
			if mask.get_pixel(x, y).a < 0.5:
				continue
			for dy in range(-outline_r, outline_r + 1):
				for dx in range(-outline_r, outline_r + 1):
					if dx * dx + dy * dy > r_sq:
						continue
					var tx := pos.x + x + dx
					var ty := pos.y + y + dy
					if clip_rect.has_point(Vector2i(tx, ty)):
						canvas.set_pixel(tx, ty, COL_BLACK)

	# 3. Preenchimento branco puro (#FFFFFF)
	for y in range(mh):
		for x in range(mw):
			if mask.get_pixel(x, y).a >= 0.5:
				var tx := pos.x + x
				var ty := pos.y + y
				if clip_rect.has_point(Vector2i(tx, ty)):
					canvas.set_pixel(tx, ty, COL_WHITE)


func _downsample_crisp_64(src128: Image) -> Image:
	var out := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d := mini(mini(x, 63 - x), mini(y, 63 - y))
			if d == 0:
				out.set_pixel(x, y, COL_BLACK)
				continue
			if d <= 2:
				out.set_pixel(x, y, COL_WHITE)
				continue
			if d == 3:
				out.set_pixel(x, y, COL_BLACK)
				continue
			var white_cnt := 0
			var black_cnt := 0
			for sy in range(2):
				for sx in range(2):
					var c := src128.get_pixel(x * 2 + sx, y * 2 + sy)
					if c.r > 0.75:
						white_cnt += 1
					elif c.r < 0.015 and c.b < 0.025:
						black_cnt += 1
			if white_cnt >= 2:
				out.set_pixel(x, y, COL_WHITE)
			elif black_cnt >= 2:
				out.set_pixel(x, y, COL_BLACK)
			else:
				out.set_pixel(x, y, COL_BG)
	return out


func _downsample_crisp_48(src128: Image) -> Image:
	var out := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(48):
			var d := mini(mini(x, 47 - x), mini(y, 47 - y))
			if d == 0:
				out.set_pixel(x, y, COL_BLACK)
				continue
			if d <= 2:
				out.set_pixel(x, y, COL_WHITE)
				continue
			if d == 3:
				out.set_pixel(x, y, COL_BLACK)
				continue
			var x0 := int(floor(float(x) * 128.0 / 48.0))
			var x1 := maxi(x0 + 1, int(ceil(float(x + 1) * 128.0 / 48.0)))
			var y0 := int(floor(float(y) * 128.0 / 48.0))
			var y1 := maxi(y0 + 1, int(ceil(float(y + 1) * 128.0 / 48.0)))
			var white_cnt := 0
			var black_cnt := 0
			var total := 0
			for sy in range(y0, mini(128, y1)):
				for sx in range(x0, mini(128, x1)):
					total += 1
					var c := src128.get_pixel(sx, sy)
					if c.r > 0.75:
						white_cnt += 1
					elif c.r < 0.015 and c.b < 0.025:
						black_cnt += 1
			if white_cnt * 2 >= total:
				out.set_pixel(x, y, COL_WHITE)
			elif black_cnt * 2 >= total:
				out.set_pixel(x, y, COL_BLACK)
			else:
				out.set_pixel(x, y, COL_BG)
	return out


func _downsample_crisp_32(src128: Image) -> Image:
	# Redução 4x4 -> 1px preservando traço branco forte e garantindo 1px preto sólido no encontro H|W e W|G
	var out := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var d := mini(mini(x, 31 - x), mini(y, 31 - y))
			if d == 0:
				out.set_pixel(x, y, COL_WHITE)
				continue
			if d == 1:
				out.set_pixel(x, y, COL_BLACK)
				continue
			var white_cnt := 0
			var black_cnt := 0
			var center_black := 0
			for sy in range(4):
				for sx in range(4):
					var c := src128.get_pixel(x * 4 + sx, y * 4 + sy)
					if c.r > 0.75:
						white_cnt += 1
					elif c.r < 0.015 and c.b < 0.025:
						black_cnt += 1
						if sx >= 1 and sx <= 2 and sy >= 1 and sy <= 2:
							center_black += 1
			if center_black >= 3 and white_cnt <= 6:
				out.set_pixel(x, y, COL_BLACK)
			elif white_cnt >= 4:
				out.set_pixel(x, y, COL_WHITE)
			elif black_cnt >= 4:
				out.set_pixel(x, y, COL_BLACK)
			else:
				out.set_pixel(x, y, COL_BG)
	return out


func _rasterize_16() -> Image:
	var out := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	out.fill(COL_BG)
	for y in range(16):
		var row := ICON_16_ROWS[y]
		for x in range(16):
			var ch := row.substr(x, 1)
			if ch == "W":
				out.set_pixel(x, y, COL_WHITE)
			elif ch == "k":
				out.set_pixel(x, y, COL_BLACK)
			else:
				out.set_pixel(x, y, COL_BG)
	return out


func _build_inspection_sheet(i256: Image, i64: Image, i48: Image, i32: Image, i16: Image) -> Image:
	var sheet := Image.create(460, 288, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#2B2F3A"))
	sheet.fill_rect(Rect2i(284, 148, 160, 124), Color("#0D0F14"))
	sheet.blit_rect(i256, Rect2i(0, 0, 256, 256), Vector2i(16, 16))
	sheet.blit_rect(i64, Rect2i(0, 0, 64, 64), Vector2i(296, 32))
	sheet.blit_rect(i48, Rect2i(0, 0, 48, 48), Vector2i(378, 40))
	sheet.blit_rect(i32, Rect2i(0, 0, 32, 32), Vector2i(306, 190))
	var i32_os := i256.duplicate()
	i32_os.resize(32, 32, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(i32_os, Rect2i(0, 0, 32, 32), Vector2i(356, 190))
	sheet.blit_rect(i16, Rect2i(0, 0, 16, 16), Vector2i(408, 198))
	return sheet


func _pack_ico_png(images: Array[Image]) -> PackedByteArray:
	var count := images.size()
	var header_size := 6 + count * 16
	var png_blobs: Array[PackedByteArray] = []
	for img in images:
		png_blobs.append(img.save_png_to_buffer())

	var total_size := header_size
	for b in png_blobs:
		total_size += b.size()

	var out := PackedByteArray()
	out.resize(total_size)
	out.encode_u16(0, 0)
	out.encode_u16(2, 1)
	out.encode_u16(4, count)

	var offset := header_size
	for i in range(count):
		var img := images[i]
		var blob := png_blobs[i]
		var w := img.get_width()
		var h := img.get_height()
		var entry := 6 + i * 16
		out[entry + 0] = 0 if w >= 256 else w
		out[entry + 1] = 0 if h >= 256 else h
		out[entry + 2] = 0
		out[entry + 3] = 0
		out.encode_u16(entry + 4, 1)
		out.encode_u16(entry + 6, 32)
		out.encode_u32(entry + 8, blob.size())
		out.encode_u32(entry + 12, offset)
		for j in range(blob.size()):
			out[offset + j] = blob[j]
		offset += blob.size()
	return out
