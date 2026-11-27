extends SceneTree

## Gerador procedural 100% em código (zero IA, zero ruído Bayer) da capa do menu inicial de Huwag.
## Constrói grade lógica exata 320x180 (escala Nearest 2x para 640x360) com:
## - Parede de tábuas de madeira limpa e organizada
## - Janela de venezianas inclinadas com vista real para a Igreja de Agdangan e a Torre da Cruz Luminosa da Graça
## - Escrivaninha com Rádio BFP, frasco de comprimidos, capacete BFP e machado de bombeiro
## - Variações coerentes de Dia (Manhã), Tarde (Pôr do Sol) e Noite, sem fumaça indevida no horizonte.

const LOGICAL_W := 320
const LOGICAL_H := 180

const OUT_COVER_DEFAULT := "res://assets/ui/title_cover.png"
const OUT_COVER_DAY := "res://assets/ui/title_cover_day.png"
const OUT_COVER_AFTERNOON := "res://assets/ui/title_cover_afternoon.png"
const OUT_COVER_NIGHT := "res://assets/ui/title_cover_night.png"

const WIN_X0 := 162
const WIN_X1 := 275
const WIN_Y0 := 18
const WIN_Y1 := 130


func _init() -> void:
	var ok := _run()
	quit(0 if ok else 1)


func _run() -> bool:
	print("=== generate_title_cover_pixelart.gd: Gerando Dia / Tarde / Noite (320x180 -> 640x360) ===")
	var jobs := [
		{"mode": "day", "out": OUT_COVER_DAY, "copy_default": true},
		{"mode": "afternoon", "out": OUT_COVER_AFTERNOON, "copy_default": false},
		{"mode": "night", "out": OUT_COVER_NIGHT, "copy_default": false},
	]
	for job in jobs:
		var mode := str(job["mode"])
		var out_path := str(job["out"])
		var copy_def := bool(job["copy_default"])
		var img := _render_cover(mode)
		img.resize(LOGICAL_W * 2, LOGICAL_H * 2, Image.INTERPOLATE_NEAREST)
		if not _verify_pure_2x2_grid(img):
			push_error("Falha na verificação de grade 2x2 pura em %s" % out_path)
			return false
		var abs_path := ProjectSettings.globalize_path(out_path)
		if img.save_png(abs_path) != OK:
			push_error("Falha ao salvar %s" % abs_path)
			return false
		print("[OK] Gerado %s (%dx%d, grade 320x180 pura)" % [out_path, img.get_width(), img.get_height()])
		if copy_def:
			var def_abs := ProjectSettings.globalize_path(OUT_COVER_DEFAULT)
			if img.save_png(def_abs) != OK:
				push_error("Falha ao salvar %s" % def_abs)
				return false
			print("[OK] Atualizado padrão %s" % OUT_COVER_DEFAULT)
	return true


func _verify_pure_2x2_grid(img: Image) -> bool:
	for y in range(0, LOGICAL_H * 2, 2):
		for x in range(0, LOGICAL_W * 2, 2):
			var c := img.get_pixel(x, y)
			if img.get_pixel(x + 1, y) != c or img.get_pixel(x, y + 1) != c or img.get_pixel(x + 1, y + 1) != c:
				return false
	return true


func _pal(mode: String) -> Dictionary:
	match mode:
		"afternoon":
			return {
				"sky": [Color("#3B2958"), Color("#6C3B64"), Color("#AE535C"), Color("#DC7E48"), Color("#F2AD57"), Color("#FCE096")],
				"sun_core": Color("#FFF8D4"),
				"sun_ring": Color("#FFD676"),
				"cloud_hi": Color("#FFE0A8"),
				"cloud_mid": Color("#EAA072"),
				"cloud_sh": Color("#B86666"),
				"hill_far": Color("#754E63"),
				"hill_near": Color("#4C3847"),
				"leaf_dk": Color("#1E2422"),
				"leaf_mid": Color("#30432D"),
				"leaf_hi": Color("#5B6F36"),
				"leaf_rim": Color("#988E40"),
				"wall_dk": Color("#1C1310"),
				"wall_mid": Color("#2E1D15"),
				"wall_lit": Color("#472C1E"),
				"wall_seam": Color("#130C0A"),
				"wall_hi": Color("#5D3B27"),
				"frame_dk": Color("#1E120C"),
				"frame_mid": Color("#4D2A19"),
				"frame_lit": Color("#7E492A"),
				"frame_hi": Color("#B26E3C"),
				"shutter_edge": Color("#8B522E"),
				"shutter_lit": Color("#B46C3A"),
				"shutter_sh": Color("#432414"),
				"desk_dk": Color("#23150F"),
				"desk_mid": Color("#3D2418"),
				"desk_bounce": Color("#633B25"),
				"desk_hi": Color("#8A5434"),
				"stucco_sh": Color("#755147"),
				"stucco_mid": Color("#B48056"),
				"stucco_hi": Color("#E0AB6C"),
				"roof_dk": Color("#5A2729"),
				"roof_mid": Color("#8F3B36"),
				"cross_sh": Color("#8E7278"),
				"cross_mid": Color("#ECCFB4"),
				"cross_hi": Color("#FFF8E8"),
				"dome_dk": Color("#243E3E"),
				"dome_mid": Color("#3B645A"),
				"dome_hi": Color("#5C8771"),
				"rib_gold": Color("#E8B95C"),
				"glass_dk": Color("#1F325C"),
				"glass_hi": Color("#4976A8"),
				"crest_bg": Color("#27594A"),
				"sky_glow": Color("#FFF0B8"),
				"radio_led": Color("#3CE06D"),
				"lit_win": Color("#FFD67A"),
			}
		"night":
			return {
				"sky": [Color("#070D1D"), Color("#0D1730"), Color("#132345"), Color("#1A3059"), Color("#223F6D"), Color("#2B4F80")],
				"moon_core": Color("#EEF5FF"),
				"moon_sh": Color("#9FB8DC"),
				"cloud_hi": Color("#2E4874"),
				"cloud_mid": Color("#213558"),
				"cloud_sh": Color("#15243E"),
				"hill_far": Color("#101D35"),
				"hill_near": Color("#0A1525"),
				"leaf_dk": Color("#081415"),
				"leaf_mid": Color("#112625"),
				"leaf_hi": Color("#1E3C37"),
				"leaf_rim": Color("#335B55"),
				"wall_dk": Color("#111015"),
				"wall_mid": Color("#1B1922"),
				"wall_lit": Color("#272533"),
				"wall_seam": Color("#0B0A0F"),
				"wall_hi": Color("#39384D"),
				"frame_dk": Color("#121118"),
				"frame_mid": Color("#262432"),
				"frame_lit": Color("#3C3A4E"),
				"frame_hi": Color("#565672"),
				"shutter_edge": Color("#3E3D52"),
				"shutter_lit": Color("#545672"),
				"shutter_sh": Color("#1D1C26"),
				"desk_dk": Color("#131219"),
				"desk_mid": Color("#1F1E29"),
				"desk_bounce": Color("#2C2E40"),
				"desk_hi": Color("#414761"),
				"stucco_sh": Color("#24293C"),
				"stucco_mid": Color("#3D445E"),
				"stucco_hi": Color("#586382"),
				"roof_dk": Color("#251B28"),
				"roof_mid": Color("#3E2939"),
				"cross_sh": Color("#526387"),
				"cross_mid": Color("#B8D2F2"),
				"cross_hi": Color("#FFF9DB"),
				"dome_dk": Color("#132D37"),
				"dome_mid": Color("#1F4954"),
				"dome_hi": Color("#326A75"),
				"rib_gold": Color("#968C64"),
				"glass_dk": Color("#234978"),
				"glass_hi": Color("#58A6DB"),
				"crest_bg": Color("#194545"),
				"sky_glow": Color("#FFF3AE"),
				"radio_led": Color("#3CE06D"),
				"lit_win": Color("#FFCF6E"),
			}
		_:
			return {
				"sky": [Color("#397FCB"), Color("#569CE0"), Color("#78B8EB"), Color("#9ED2F3"), Color("#C3E6F9"), Color("#E1F4FC")],
				"cloud_hi": Color("#FFFFFF"),
				"cloud_mid": Color("#E4F2FC"),
				"cloud_sh": Color("#B7D7F0"),
				"hill_far": Color("#759BB8"),
				"hill_near": Color("#466D5E"),
				"leaf_dk": Color("#16311E"),
				"leaf_mid": Color("#28552E"),
				"leaf_hi": Color("#46823D"),
				"leaf_rim": Color("#72B04D"),
				"wall_dk": Color("#1A1310"),
				"wall_mid": Color("#2B1D16"),
				"wall_lit": Color("#3E291F"),
				"wall_seam": Color("#110B09"),
				"wall_hi": Color("#54382A"),
				"frame_dk": Color("#21140E"),
				"frame_mid": Color("#4A2B1B"),
				"frame_lit": Color("#75462C"),
				"frame_hi": Color("#9C633E"),
				"shutter_edge": Color("#7D4B2D"),
				"shutter_lit": Color("#A2663E"),
				"shutter_sh": Color("#3F2315"),
				"desk_dk": Color("#21140E"),
				"desk_mid": Color("#372117"),
				"desk_bounce": Color("#523424"),
				"desk_hi": Color("#744B33"),
				"stucco_sh": Color("#7F5F35"),
				"stucco_mid": Color("#BA8D4B"),
				"stucco_hi": Color("#E8BF6E"),
				"roof_dk": Color("#6B2A26"),
				"roof_mid": Color("#9D3E36"),
				"cross_sh": Color("#98A7BA"),
				"cross_mid": Color("#E2E9F0"),
				"cross_hi": Color("#FFFDF5"),
				"dome_dk": Color("#1C4D43"),
				"dome_mid": Color("#2F7866"),
				"dome_hi": Color("#4CA288"),
				"rib_gold": Color("#EAC965"),
				"glass_dk": Color("#1E4785"),
				"glass_hi": Color("#3A79C4"),
				"crest_bg": Color("#1E5947"),
				"sky_glow": Color("#FFF9DB"),
				"radio_led": Color("#38E56B"),
				"lit_win": Color("#6A583E"),
			}


func _render_cover(mode: String) -> Image:
	var img := Image.create(LOGICAL_W, LOGICAL_H, false, Image.FORMAT_RGBA8)
	var p := _pal(mode)
	img.fill(p["wall_dk"])

	# 1. Exterior visível através da janela (x=162..275, y=18..130)
	_draw_sky(img, p, mode)
	_draw_distant_landscape(img, p, mode)
	_draw_agdangan_church(img, p, mode)
	_draw_luminous_cross_tower(img, p, mode)
	_draw_foreground_trees(img, p)

	# 2. Interior limpo: parede de tábuas, moldura da janela, parapeito e venezianas
	_draw_room_walls(img, p)
	_draw_window_frame_and_shutters(img, p, mode)

	# 3. Escrivaninha e os 4 objetos icônicos
	_draw_desk(img, p, mode)
	_draw_radio(img, p, mode)
	_draw_pills(img, p, mode)
	_draw_helmet(img, p, mode)
	_draw_axe(img, p, mode)

	return img


# ------------------------------------------------------------------
# PRIMITIVAS LIMPAS (ZERO NOISE)
# ------------------------------------------------------------------
func _pset(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < LOGICAL_W and y >= 0 and y < LOGICAL_H:
		img.set_pixel(x, y, c)


func _pset_win(img: Image, x: int, y: int, c: Color) -> void:
	if x >= WIN_X0 and x <= WIN_X1 and y >= WIN_Y0 and y <= WIN_Y1:
		img.set_pixel(x, y, c)


func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w <= 0 or h <= 0:
		return
	var r := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, LOGICAL_W, LOGICAL_H))
	if r.size.x > 0 and r.size.y > 0:
		img.fill_rect(r, c)


func _rect_win(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w <= 0 or h <= 0:
		return
	var r := Rect2i(x, y, w, h).intersection(Rect2i(WIN_X0, WIN_Y0, WIN_X1 - WIN_X0 + 1, WIN_Y1 - WIN_Y0 + 1))
	if r.size.x > 0 and r.size.y > 0:
		img.fill_rect(r, c)


func _blend_ellipse_win(img: Image, cx: int, cy: int, rx: float, ry: float, c: Color) -> void:
	var x0 := int(floor(float(cx) - rx))
	var x1 := int(ceil(float(cx) + rx))
	var y0 := int(floor(float(cy) - ry))
	var y1 := int(ceil(float(cy) + ry))
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			if xx < WIN_X0 or xx > WIN_X1 or yy < WIN_Y0 or yy > WIN_Y1:
				continue
			var nx := (float(xx) - float(cx)) / maxf(0.5, rx)
			var ny := (float(yy) - float(cy)) / maxf(0.5, ry)
			if nx * nx + ny * ny <= 1.0:
				var dst := img.get_pixel(xx, yy)
				img.set_pixel(xx, yy, Color(
					lerpf(dst.r, c.r, c.a),
					lerpf(dst.g, c.g, c.a),
					lerpf(dst.b, c.b, c.a),
					1.0
				))


func _ellipse_win(img: Image, cx: int, cy: int, rx: float, ry: float, c: Color) -> void:
	var x0 := int(floor(float(cx) - rx))
	var x1 := int(ceil(float(cx) + rx))
	var y0 := int(floor(float(cy) - ry))
	var y1 := int(ceil(float(cy) + ry))
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			var nx := (float(xx) - float(cx)) / maxf(0.5, rx)
			var ny := (float(yy) - float(cy)) / maxf(0.5, ry)
			if nx * nx + ny * ny <= 1.0:
				_pset_win(img, xx, yy, c)


func _line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	var cx := x0
	var cy := y0
	while true:
		_pset(img, cx, cy, c)
		if cx == x1 and cy == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			cx += sx
		if e2 <= dx:
			err += dx
			cy += sy


func _line_win(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	var cx := x0
	var cy := y0
	while true:
		_pset_win(img, cx, cy, c)
		if cx == x1 and cy == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			cx += sx
		if e2 <= dx:
			err += dx
			cy += sy


# ------------------------------------------------------------------
# 1. CÉU E HORIZONTE
# ------------------------------------------------------------------
func _draw_sky(img: Image, p: Dictionary, mode: String) -> void:
	var bands: Array = p["sky"]
	var band_y := [18, 36, 56, 76, 94, 110, 131]
	for i in range(6):
		_rect_win(img, WIN_X0, band_y[i], WIN_X1 - WIN_X0 + 1, band_y[i + 1] - band_y[i], bands[i])

	if mode == "night":
		# Lua crescente nítida em (181, 32)
		_ellipse_win(img, 181, 32, 6.2, 6.2, p["moon_sh"])
		_ellipse_win(img, 181, 32, 5.2, 5.2, p["moon_core"])
		_ellipse_win(img, 184, 30, 4.6, 4.6, bands[0])
		# Poucas estrelas limpas e organizadas no céu noturno superior
		var star_pts := [
			Vector2i(168, 24), Vector2i(198, 22), Vector2i(214, 29), Vector2i(264, 24),
			Vector2i(172, 46), Vector2i(204, 42), Vector2i(268, 38), Vector2i(192, 58),
		]
		for sp in star_pts:
			_pset_win(img, sp.x, sp.y, p["moon_core"])
		_draw_cloud(img, 184, 52, 20, p)
		_draw_cloud(img, 258, 40, 15, p)
	elif mode == "afternoon":
		# Disco solar poente à esquerda (cx=179, cy=108)
		_ellipse_win(img, 179, 108, 10.2, 10.2, p["sun_ring"])
		_ellipse_win(img, 179, 108, 8.2, 8.2, p["sun_core"])
		_draw_cloud(img, 170, 36, 26, p)
		_draw_cloud(img, 198, 52, 20, p)
		_draw_cloud(img, 258, 30, 16, p)
	else:
		_draw_cloud(img, 168, 32, 25, p)
		_draw_cloud(img, 192, 50, 20, p)
		_draw_cloud(img, 256, 28, 18, p)


func _draw_cloud(img: Image, x: int, y: int, w: int, p: Dictionary) -> void:
	# Nuvem 16-bit esculpida sem dithering: base sombreada plana + cúpulas arredondadas
	var hw := int(w * 0.5)
	_rect_win(img, x, y + 3, w, 3, p["cloud_sh"])
	_rect_win(img, x + 2, y + 2, w - 4, 2, p["cloud_mid"])
	_ellipse_win(img, x + int(hw * 0.6), y + 2, float(w) * 0.24, 3.4, p["cloud_hi"])
	_ellipse_win(img, x + int(hw * 1.15), y + 1, float(w) * 0.28, 4.2, p["cloud_hi"])
	_ellipse_win(img, x + w - int(hw * 0.45), y + 2, float(w) * 0.20, 3.0, p["cloud_mid"])
	_rect_win(img, x + 3, y + 2, w - 6, 1, p["cloud_hi"])


# ------------------------------------------------------------------
# 2. COLINAS, COQUEIROS E ARVOREDO DISTANTE
# ------------------------------------------------------------------
func _draw_distant_landscape(img: Image, p: Dictionary, mode: String) -> void:
	# Colinas distantes suaves
	for x in range(WIN_X0, WIN_X1 + 1):
		var dx := float(x - WIN_X0)
		var h_far := int(round(109.0 + sin(dx * 0.055) * 4.0 + cos(dx * 0.11) * 2.0))
		_rect_win(img, x, h_far, 1, WIN_Y1 - h_far + 1, p["hill_far"])
		var h_near := int(round(115.0 + cos(dx * 0.075 + 0.8) * 3.5))
		_rect_win(img, x, h_near, 1, WIN_Y1 - h_near + 1, p["hill_near"])

	# Dois coqueiros limpos ao longe no lado esquerdo
	var palm_col: Color = p["leaf_dk"] if mode != "day" else p["hill_near"]
	var palm_hi: Color = p["leaf_mid"]
	_draw_distant_palm(img, 174, 120, 24, -4, palm_col, palm_hi)
	_draw_distant_palm(img, 184, 121, 18, 3, palm_col, palm_hi)

	# Folhagem verde atrás da base da igreja/torre
	for cluster in [
		Vector3i(167, 124, 9), Vector3i(177, 125, 8), Vector3i(218, 124, 7), Vector3i(225, 126, 7),
	]:
		_draw_leaf_cluster(img, cluster.x, cluster.y, cluster.z, p)


func _draw_distant_palm(img: Image, bx: int, by: int, h: int, lean_x: int, col_dk: Color, col_hi: Color) -> void:
	var tx := bx + lean_x
	var ty := by - h
	for i in range(h + 1):
		var t := float(i) / float(maxi(1, h))
		var cx := int(round(lerpf(float(bx), float(tx), t * t)))
		var cy := by - i
		_pset_win(img, cx, cy, col_dk)
		if i < int(h * 0.5):
			_pset_win(img, cx + 1, cy, col_dk)
	# Frondes arqueadas limpas (6 folhas simétricas)
	for fd in [
		Vector2i(-10, -2), Vector2i(-9, 3), Vector2i(-5, -5),
		Vector2i(10, -2), Vector2i(9, 3), Vector2i(5, -5),
	]:
		_line_win(img, tx, ty, tx + fd.x, ty + fd.y, col_dk)
		_line_win(img, tx, ty - 1, tx + int(fd.x * 0.7), ty + int(fd.y * 0.7) - 1, col_hi)


func _draw_leaf_cluster(img: Image, cx: int, cy: int, rad: int, p: Dictionary) -> void:
	_ellipse_win(img, cx, cy + 1, float(rad), float(rad) * 0.88, p["leaf_dk"])
	_ellipse_win(img, cx - 1, cy - 1, float(rad) * 0.85, float(rad) * 0.72, p["leaf_mid"])
	_ellipse_win(img, cx - int(rad * 0.2), cy - int(rad * 0.35), float(rad) * 0.56, float(rad) * 0.44, p["leaf_hi"])
	_pset_win(img, cx - int(rad * 0.25), cy - int(rad * 0.65), p["leaf_rim"])
	_pset_win(img, cx - int(rad * 0.10), cy - int(rad * 0.65), p["leaf_rim"])


# ------------------------------------------------------------------
# 3. IGREJA DE AGDANGAN (ST. ISIDORE PARISH) — REF FOTO 4
# ------------------------------------------------------------------
func _draw_agdangan_church(img: Image, p: Dictionary, mode: String) -> void:
	# Nave principal (x=180..205, y=91..130)
	for x in range(181, 206):
		var col: Color = p["stucco_hi"] if x < 194 else p["stucco_mid"]
		_rect_win(img, x, 99, 1, 32, col)

	# Frontão triangular / empena escalonada no topo (y=90..99)
	for row in range(10):
		var y := 90 + row
		var half_w := 2 + int(floor(float(row) * 1.15))
		var x_start := maxi(180, 193 - half_w)
		var x_end := mini(206, 193 + half_w)
		for x in range(x_start, x_end + 1):
			var fc: Color = p["stucco_hi"] if x < 194 else p["stucco_mid"]
			_pset_win(img, x, y, fc)
		_pset_win(img, x_start, y, p["cross_mid"])
		_pset_win(img, x_end, y, p["stucco_sh"])

	# Pequena cruz no topo da empena
	_rect_win(img, 193, 86, 1, 5, p["cross_mid"])
	_rect_win(img, 192, 87, 3, 1, p["cross_mid"])

	# Nicho do frontão e cornice branca
	_rect_win(img, 181, 99, 25, 1, p["cross_mid"])
	_rect_win(img, 192, 93, 3, 5, p["stucco_sh"])
	_rect_win(img, 181, 100, 25, 1, p["stucco_sh"])

	# Pórtico saliente característico com telhado terracota (Ref Foto 4: x=182..203, y=106..113)
	for pr in range(4):
		_rect_win(img, 184 - pr, 106 + pr, 18 + pr * 2, 1, p["roof_mid"] if pr < 2 else p["roof_dk"])
	_rect_win(img, 182, 110, 22, 1, p["cross_mid"])
	_rect_win(img, 183, 111, 20, 2, p["stucco_sh"])

	# Arcos de entrada da igreja (iluminados suavemente à noite)
	var arch_c: Color = p["lit_win"] if mode == "night" else p["frame_dk"]
	for ax in [186, 196]:
		_rect_win(img, ax, 116, 4, 15, arch_c)
		_rect_win(img, ax + 1, 115, 2, 1, arch_c)
		_rect_win(img, ax - 1, 116, 1, 15, p["stucco_sh"])
		_rect_win(img, ax + 4, 116, 1, 15, p["stucco_hi"])

	# Torre sineira quadrada anexa à direita da igreja (x=206..218, y=73..130)
	_rect_win(img, 206, 73, 8, 58, p["stucco_mid"])
	_rect_win(img, 214, 73, 4, 58, p["stucco_sh"])
	_rect_win(img, 205, 73, 14, 2, p["cross_mid"])
	_rect_win(img, 206, 77, 12, 1, p["stucco_sh"])
	_rect_win(img, 206, 98, 12, 1, p["stucco_sh"])

	# Aberturas do campanário
	for bx in [208, 213]:
		_rect_win(img, bx, 79, 2, 5, p["frame_dk"])

	# Cruz branca em relevo na fachada do campanário (Ref Foto 4!)
	_rect_win(img, 211, 86, 2, 41, p["cross_hi"])
	_rect_win(img, 213, 86, 1, 41, p["cross_sh"])
	_rect_win(img, 207, 92, 10, 2, p["cross_hi"])
	_rect_win(img, 207, 94, 10, 1, p["cross_sh"])


# ------------------------------------------------------------------
# 4. TORRE DA CRUZ LUMINOSA DA GRAÇA (LUMINOUS CROSS OF GRACE TOWER)
# ------------------------------------------------------------------
func _draw_luminous_cross_tower(img: Image, p: Dictionary, mode: String) -> void:
	var cx := 245

	# 4a. Base / Pilar principal (x=236..254, y=77..131) com sombreamento cilíndrico ocre
	for x in range(236, 255):
		var col: Color = p["stucco_hi"] if x < cx else (p["stucco_mid"] if x < 251 else p["stucco_sh"])
		_rect_win(img, x, 77, 1, 54, col)

	# Duas colunas verticais de vitrais azul cobalto flanqueando o eixo central (Ref Foto 2!)
	for vx in [238, 249]:
		_rect_win(img, vx, 78, 3, 52, p["glass_dk"])
		_rect_win(img, vx + 1, 79, 1, 50, p["glass_hi"])
		for my in range(82, 130, 5):
			_rect_win(img, vx, my, 3, 1, p["stucco_sh"])

	# Dois tirantes angulados nos flancos da base (Ref Foto 2)
	_line_win(img, 232, 129, 236, 78, p["stucco_mid"])
	_line_win(img, 258, 129, 254, 78, p["stucco_sh"])

	# Enorme cruz branca estrutural na frente da base (x=243..247, braços x=230..260, y=104..108)
	_rect_win(img, 243, 78, 4, 53, p["cross_mid"])
	_rect_win(img, 243, 78, 2, 53, p["cross_hi"])
	_rect_win(img, 247, 78, 1, 53, p["cross_sh"])

	_rect_win(img, 230, 104, 31, 4, p["cross_mid"])
	_rect_win(img, 230, 104, 31, 1, p["cross_hi"])
	_rect_win(img, 230, 108, 31, 2, p["cross_sh"]) # Sombra projetada da cruz

	# 4b. Cone inferior aberto / cálice sob o tambor com nicho sombreado e nervuras em V (y=65..77 — Ref Fotos 2 e 4)
	for row in range(13):
		var y := 65 + row
		var t := float(row) / 12.0
		var half_w := int(round(lerpf(21.0, 9.5, t)))
		var x0 := cx - half_w
		var x1 := cx + half_w
		for x in range(x0, x1 + 1):
			var c_bowl: Color
			if row == 0 or row == 12:
				c_bowl = p["stucco_hi"] if row == 0 else p["stucco_sh"]
			elif absi(x - cx) <= half_w - 3 and row >= 2 and row <= 7:
				c_bowl = p["frame_dk"] if x >= cx - 2 else p["stucco_sh"]
			elif x < cx:
				c_bowl = p["stucco_mid"]
			else:
				c_bowl = p["stucco_sh"]
			_pset_win(img, x, y, c_bowl)
	# Nervuras em V convergentes na base do cálice sobre o vão sombreado
	_line_win(img, cx - 13, 66, cx - 3, 76, p["stucco_hi"])
	_line_win(img, cx + 13, 66, cx + 3, 76, p["stucco_mid"])
	_line_win(img, cx - 6, 66, cx - 1, 76, p["stucco_hi"])
	_line_win(img, cx + 6, 66, cx + 1, 76, p["stucco_mid"])
	_rect_win(img, 233, 77, 25, 1, p["frame_dk"])

	# 4c. Tambor circular de observação / galeria (x=223..267, y=49..65 — Ref Fotos 2 & 3)
	for x in range(223, 268):
		var col_d: Color
		if x < 228:
			col_d = p["stucco_mid"]
		elif x < 244:
			col_d = p["stucco_hi"]
		elif x < 257:
			col_d = p["stucco_mid"]
		else:
			col_d = p["stucco_sh"]
		_rect_win(img, x, 50, 1, 16, col_d)

	# Molduras horizontais da varanda superior e inferior do tambor
	_rect_win(img, 223, 50, 45, 1, p["cross_mid"])
	_rect_win(img, 222, 64, 47, 1, p["cross_mid"])
	_rect_win(img, 222, 65, 47, 1, p["stucco_sh"])

	# Janelas em arco da galeria (com brilho dourado suave à noite)
	var g_win: Color = p["lit_win"] if mode == "night" else p["dome_dk"]
	var g_rim: Color = p["rib_gold"] if mode == "night" else p["stucco_sh"]
	for wx in [226, 231, 236, 252, 257, 262]:
		_rect_win(img, wx, 54, 3, 7, g_win)
		_rect_win(img, wx, 53, 3, 1, g_rim)
	# Postes do guarda-corpo superior
	for px in range(225, 267, 4):
		_rect_win(img, px, 48, 1, 2, p["cross_mid"])

	# Medalhão emblemático central no tambor (7x7 px centrado em (245, 57) — Ref Fotos 2 & 3)
	_ellipse_win(img, cx, 57, 3.6, 3.6, p["cross_hi"])
	_ellipse_win(img, cx, 57, 2.5, 2.5, p["crest_bg"])
	_rect_win(img, cx - 1, 56, 3, 2, p["rib_gold"])
	_pset_win(img, cx, 56, p["cross_hi"])

	# 4d. Cúpula verde-patina com nervuras verticais douradas (y=40..49 — Ref Foto 3)
	for row in range(10):
		var y := 40 + row
		var t := float(row) / 9.0
		var hw := int(round(lerpf(6.0, 21.0, pow(t, 0.65))))
		for x in range(cx - hw, cx + hw + 1):
			var c_dm: Color = p["dome_hi"] if x < cx - 2 else (p["dome_mid"] if x < cx + 7 else p["dome_dk"])
			_pset_win(img, x, y, c_dm)
	# Nervuras convergentes da cúpula
	for rx_off in [-12, -5, 0, 5, 12]:
		_line_win(img, cx + int(rx_off * 0.35), 40, cx + rx_off, 49, p["rib_gold"])
	_rect_win(img, cx - 2, 39, 5, 2, p["stucco_mid"])

	# 4e. Cruz ornamentada no topo + cabos estaiados diagonais (y=24..39 — Ref Fotos 2 & 3)
	# Cabos finos de aço 1px (diagonal limpa, sem ruído)
	var wire_c: Color = p["cross_sh"]
	_line_win(img, cx - 1, 33, cx - 13, 45, wire_c)
	_line_win(img, cx + 1, 33, cx + 13, 45, wire_c)

	# Haste e braços ornamentados da Cruz Luminosa (cruz principal centrada em (245, 32))
	var glow_core: Color = p["sky_glow"] if mode == "night" else p["cross_hi"]
	var glow_arm: Color = p["cross_hi"] if mode == "night" else p["cross_mid"]
	if mode == "night":
		# Brilho suave controlado logo ao redor da cruz à noite (blend opaco sobre o céu)
		_blend_ellipse_win(img, cx, 31, 9.0, 8.5, Color(p["sky_glow"].r, p["sky_glow"].g, p["sky_glow"].b, 0.22))
		_blend_ellipse_win(img, cx, 31, 5.5, 5.5, Color(p["sky_glow"].r, p["sky_glow"].g, p["sky_glow"].b, 0.38))

	_rect_win(img, cx - 1, 25, 3, 15, glow_arm)
	_rect_win(img, cx, 24, 1, 16, glow_core)
	_rect_win(img, cx - 6, 29, 13, 3, glow_arm)
	_rect_win(img, cx - 6, 30, 13, 1, glow_core)
	# Detalhes ornamentais nas pontas da cruz e pedestal
	_pset_win(img, cx - 7, 30, p["rib_gold"])
	_pset_win(img, cx + 7, 30, p["rib_gold"])
	_pset_win(img, cx, 23, p["rib_gold"])
	_rect_win(img, cx - 3, 37, 7, 2, p["rib_gold"])


# ------------------------------------------------------------------
# 5. ÁRVORES LATERAIS NA MOLDURA DA JANELA (REF FOTOS 3 E 4)
# ------------------------------------------------------------------
func _draw_foreground_trees(img: Image, p: Dictionary) -> void:
	# Troncos discretos e copas arredondadas dos dois lados enquadrando a torre/igreja
	_rect_win(img, 164, 114, 3, 17, p["frame_dk"])
	_rect_win(img, 271, 114, 3, 17, p["frame_dk"])

	for left_puff in [
		Vector3i(163, 106, 9), Vector3i(169, 114, 8), Vector3i(164, 123, 8),
	]:
		_draw_leaf_cluster(img, left_puff.x, left_puff.y, left_puff.z, p)

	for right_puff in [
		Vector3i(274, 96, 10), Vector3i(268, 106, 9), Vector3i(274, 116, 9), Vector3i(266, 125, 8),
	]:
		_draw_leaf_cluster(img, right_puff.x, right_puff.y, right_puff.z, p)


# ------------------------------------------------------------------
# 6. PAREDE LIMPA DO QUARTO + MOLDURA + VENEZIANAS
# ------------------------------------------------------------------
func _draw_room_walls(img: Image, p: Dictionary) -> void:
	var seam: Color = p["wall_seam"]
	var dk: Color = p["wall_dk"]
	var mid: Color = p["wall_mid"]
	var lit: Color = p["wall_lit"]
	var hi: Color = p["wall_hi"]

	# Tábuas horizontais organizadas de 15px de altura (zero dithering aleatório!)
	for y in range(LOGICAL_H):
		var in_win_hole := (y >= 13 and y <= 135)
		var plank_idx := int(y / 15)
		var row_in_plank := y % 15
		var is_seam := (row_in_plank == 0)
		var is_top_hi := (row_in_plank == 1)

		for x in range(LOGICAL_W):
			if y >= 136:
				continue
			if in_win_hole and x >= 133 and x <= 304:
				continue

			# Juntas verticais escalonadas entre tábuas (limpas, 1px)
			var joint_x := 44 + (plank_idx % 3) * 28
			var is_vjoint := (x == joint_x or x == joint_x + 186)

			if is_seam or is_vjoint:
				_pset(img, x, y, seam)
				continue

			# Sombra suave no terço esquerdo (atrás do título HUWAG e do menu) e luz entrando perto da janela
			var dist_win := clampf((float(x) - 96.0) / 56.0, 0.0, 1.0)
			if x > 304:
				dist_win = 0.62
			var plank_alt := ((plank_idx % 2) == 1) and (row_in_plank >= 3 and row_in_plank <= 12)
			if is_top_hi:
				_pset(img, x, y, hi if dist_win > 0.72 else mid)
			else:
				var body_col: Color
				if dist_win < 0.25:
					body_col = dk
				elif dist_win < 0.72:
					body_col = mid if not plank_alt else dk
				else:
					body_col = lit if not plank_alt else mid
				# Veios sutis escalonados por tábua (sem empilhar na mesma coluna)
				var streak_phase := (x + plank_idx * 23) % 54
				if row_in_plank == 7 and streak_phase >= 14 and streak_phase <= 20:
					body_col = dk if dist_win >= 0.30 else seam
				_pset(img, x, y, body_col)


func _draw_window_frame_and_shutters(img: Image, p: Dictionary, mode: String) -> void:
	# Batente externo completo (x=132..305, y=12..135)
	_rect(img, 132, 12, 174, 6, p["frame_dk"])
	_rect(img, 133, 13, 172, 4, p["frame_mid"])
	_rect(img, 134, 14, 170, 2, p["frame_lit"])
	_rect(img, 134, 12, 170, 1, p["frame_hi"])

	# Montantes verticais esquerdo e direito
	_rect(img, 132, 12, 8, 123, p["frame_dk"])
	_rect(img, 133, 13, 6, 120, p["frame_mid"])
	_rect(img, 137, 17, 2, 114, p["frame_lit"])

	_rect(img, 298, 12, 8, 123, p["frame_dk"])
	_rect(img, 299, 13, 6, 120, p["frame_mid"])
	_rect(img, 299, 17, 2, 114, p["frame_lit"])

	# Veneziana esquerda aberta inclinada para dentro (x=140..161)
	for x in range(140, 162):
		var t := float(x - 140) / 21.0
		var y_top := int(round(lerpf(18.0, 23.0, t)))
		var y_bot := int(round(lerpf(130.0, 125.0, t)))
		# Fundo da veneziana
		_rect(img, x, y_top, 1, y_bot - y_top + 1, p["shutter_sh"])
		# Molduras verticais (bordas esquerda/direita da folha)
		if x <= 142 or x >= 159:
			_rect(img, x, y_top, 1, y_bot - y_top + 1, p["shutter_edge"])
			if x == 160:
				_rect(img, x, y_top, 1, y_bot - y_top + 1, p["shutter_lit"])
		else:
			# Palhetas horizontais limpas a cada 4px (sem dithering!)
			for yy in range(y_top + 4, y_bot - 3):
				var sy := (yy - y_top) % 4
				if sy == 0:
					_pset(img, x, yy, p["shutter_lit"])
				elif sy == 1:
					_pset(img, x, yy, p["shutter_edge"])
				elif sy == 2:
					_pset(img, x, yy, p["frame_mid"])
				else:
					_pset(img, x, yy, p["shutter_sh"])
		# Travessas superior/inferior da folha
		_rect(img, x, y_top, 1, 3, p["shutter_lit"] if x > 142 else p["shutter_edge"])
		_rect(img, x, y_bot - 2, 1, 3, p["frame_mid"])
		_pset(img, x, y_top, p["frame_hi"])

	# Veneziana direita simétrica (x=276..297)
	for x in range(276, 298):
		var t := float(x - 276) / 21.0
		var y_top := int(round(lerpf(23.0, 18.0, t)))
		var y_bot := int(round(lerpf(125.0, 130.0, t)))
		_rect(img, x, y_top, 1, y_bot - y_top + 1, p["shutter_sh"])
		if x <= 278 or x >= 295:
			_rect(img, x, y_top, 1, y_bot - y_top + 1, p["shutter_edge"])
			if x == 277:
				_rect(img, x, y_top, 1, y_bot - y_top + 1, p["shutter_lit"])
		else:
			for yy in range(y_top + 4, y_bot - 3):
				var sy := (yy - y_top) % 4
				if sy == 0:
					_pset(img, x, yy, p["shutter_lit"])
				elif sy == 1:
					_pset(img, x, yy, p["shutter_edge"])
				elif sy == 2:
					_pset(img, x, yy, p["frame_mid"])
				else:
					_pset(img, x, yy, p["shutter_sh"])
		_rect(img, x, y_top, 1, 3, p["shutter_lit"] if x < 295 else p["shutter_edge"])
		_rect(img, x, y_bot - 2, 1, 3, p["frame_mid"])
		_pset(img, x, y_top, p["frame_hi"])

	# Pinos de dobradiça discretos
	for hy in [32, 114]:
		_rect(img, 138, hy, 3, 2, p["frame_hi"])
		_rect(img, 297, hy, 3, 2, p["frame_hi"])

	# Parapeito saliente da janela (y=131..136)
	var sill_hi: Color = p["frame_hi"] if mode != "night" else p["frame_lit"]
	_rect(img, 128, 131, 182, 1, sill_hi)
	_rect(img, 128, 132, 182, 2, p["frame_lit"])
	_rect(img, 129, 134, 180, 2, p["frame_mid"])
	_rect(img, 130, 136, 178, 1, p["wall_seam"])


# ------------------------------------------------------------------
# 7. ESCRIVANINHA LIMPA + RÁDIO BFP + PÍLULAS + CAPACETE + MACHADO
# ------------------------------------------------------------------
func _draw_desk(img: Image, p: Dictionary, mode: String) -> void:
	# Área da parede esquerda abaixo de y=136 (x=0..103): tábuas continuam limpas
	for y in range(136, LOGICAL_H):
		var plank_idx := int(y / 15)
		var rp := y % 15
		var jx := 44 + (plank_idx % 3) * 28
		for x in range(0, 104):
			if rp == 0 or x == jx:
				_pset(img, x, y, p["wall_seam"])
			elif rp == 1:
				_pset(img, x, y, p["wall_mid"])
			else:
				_pset(img, x, y, p["wall_dk"])

	# Tampo da escrivaninha (x=104..319, y=136..165)
	_rect(img, 104, 136, 216, 30, p["desk_dk"])
	for y in range(137, 166):
		var board_seam := (y == 145 or y == 155)
		var x_pool_l := 152 - int(float(y - 136) * 0.85)
		var x_pool_r := 284 + int(float(y - 136) * 0.55)
		for x in range(104, 320):
			if x == 104 or x == 105:
				_pset(img, x, y, p["wall_seam"])
				continue
			if board_seam:
				_pset(img, x, y, p["wall_seam"])
				continue
			var in_light := (x >= x_pool_l and x <= x_pool_r)
			if y == 146 or y == 156:
				_pset(img, x, y, p["desk_hi"] if in_light else p["desk_mid"])
			elif in_light:
				_pset(img, x, y, p["desk_hi"] if (mode == "afternoon" and x >= 175 and x <= 250 and y >= 140 and y <= 158) else p["desk_bounce"])
			else:
				_pset(img, x, y, p["desk_mid"] if x >= 118 else p["desk_dk"])

	# Borda frontal iluminada do tampo e avental abaixo (y=166..179)
	_rect(img, 102, 166, 218, 1, p["desk_hi"])
	_rect(img, 102, 167, 218, 3, p["desk_bounce"])
	_rect(img, 104, 170, 216, 2, p["desk_dk"])
	_rect(img, 106, 172, 214, 8, p["wall_seam"])
	# Perna esquerda discreta da mesa
	_rect(img, 108, 172, 8, 8, p["desk_dk"])


func _draw_radio(img: Image, p: Dictionary, mode: String) -> void:
	var out_col := Color("#0D0D12")
	var body_dk := Color("#1D1E26")
	var body_mid := Color("#2C2E3A")
	var body_hi := Color("#45485A") if mode != "night" else Color("#4F5670")
	var slit_col := Color("#121218")

	# Sombra de contato na mesa
	_rect(img, 147, 161, 18, 3, p["wall_seam"])
	_rect(img, 145, 162, 5, 2, p["wall_seam"])

	# Antena fina e nítida (x=152..153, y=107..131 -> topo em 640px: Vector2(306, 216))
	_rect(img, 152, 107, 2, 25, out_col)
	_rect(img, 152, 108, 1, 22, body_mid)
	_rect(img, 151, 107, 3, 2, body_dk)

	# Botão/seletor superior
	_rect(img, 157, 128, 4, 4, out_col)
	_rect(img, 158, 129, 2, 2, body_hi)

	# Corpo chanfrado do Rádio BFP (x=149..163, y=132..162)
	_rect(img, 149, 132, 15, 30, out_col)
	_rect(img, 150, 133, 13, 28, body_mid)
	_rect(img, 150, 133, 2, 28, body_hi)
	_rect(img, 161, 134, 2, 27, body_dk)
	# Botão PTT vermelho lateral
	_rect(img, 148, 142, 2, 6, out_col)
	_pset(img, 149, 143, Color("#C64B3E"))
	_pset(img, 149, 144, Color("#A4352B"))
	_pset(img, 149, 145, Color("#A4352B"))

	# Visor LCD pequeno + LED verde exatamente em lógico (160, 137) -> 640px (320, 274)
	_rect(img, 152, 136, 7, 4, slit_col)
	_rect(img, 153, 137, 5, 2, Color("#33594D"))
	_pset(img, 160, 137, p["radio_led"])

	# Grade limpa do alto-falante (4 fendas horizontais organizadas)
	for sy in [144, 146, 148, 150]:
		_rect(img, 152, sy, 8, 1, slit_col)
	# Detalhe placa inferior
	_rect(img, 153, 155, 6, 3, body_dk)
	_rect(img, 154, 156, 4, 1, body_hi)


func _draw_pills(img: Image, p: Dictionary, mode: String) -> void:
	var out_col := Color("#16151C")
	var white_hi := Color("#FFFFFF") if mode != "night" else Color("#DDE6F5")
	var white_mid := Color("#D8DFEC") if mode != "night" else Color("#A9B8D4")
	var white_sh := Color("#98A4BD") if mode != "night" else Color("#6C7BA0")
	var label_blue := Color("#6E9AD4") if mode != "night" else Color("#466D9E")
	var bottle_dark := Color("#2D303D")

	# Sombras na madeira abaixo do frasco e das pílulas
	_rect(img, 203, 159, 25, 2, p["wall_seam"])
	_rect(img, 227, 161, 10, 2, p["wall_seam"])

	# Corpo cilíndrico deitado (x=204..225, y=151..159)
	_rect(img, 204, 151, 22, 9, out_col)
	_rect(img, 206, 152, 19, 7, white_mid)
	_rect(img, 206, 152, 18, 2, white_hi)
	_rect(img, 206, 157, 19, 2, white_sh)

	# Faixa azul do rótulo clínico
	_rect(img, 210, 153, 10, 4, label_blue)
	_rect(img, 211, 154, 6, 1, white_hi)

	# Boca aberta escura do frasco à esquerda
	_rect(img, 204, 152, 2, 7, bottle_dark)
	_rect(img, 205, 153, 1, 5, out_col)

	# Rosca curta do frasco
	_rect(img, 225, 153, 2, 5, white_sh)

	# Tampa solta à direita (x=229..236, y=155..161)
	_rect(img, 229, 155, 7, 7, out_col)
	_rect(img, 230, 156, 5, 5, white_mid)
	_rect(img, 230, 156, 5, 2, white_hi)
	_rect(img, 230, 160, 5, 1, white_sh)

	# 5 comprimidos caídos com nitidez e micro-sombra
	for pill in [
		Vector2i(198, 158), Vector2i(201, 155), Vector2i(203, 160),
		Vector2i(209, 161), Vector2i(215, 162),
	]:
		_rect(img, pill.x, pill.y + 1, 3, 2, p["wall_seam"])
		_rect(img, pill.x, pill.y, 2, 1, white_hi)
		_pset(img, pill.x + 2, pill.y, white_mid)


func _draw_helmet(img: Image, p: Dictionary, mode: String) -> void:
	var out_col := Color("#171210")
	var sh_dk := Color("#5A331C") if mode != "night" else Color("#3E2B2A")
	var mid_amber := Color("#A8602B") if mode != "night" else Color("#6F4733")
	var lit_amber := Color("#DA8B3C") if mode != "night" else Color("#9A6542")
	var hi_gold := Color("#F7BA5C") if mode != "night" else Color("#C28A5B")
	var visor_dk := Color("#2B3B4E")
	var visor_mid := Color("#52708E")
	var visor_hi := Color("#CBE2F7")

	# Sombra na mesa sob o capacete (x=245..288, y=160..166)
	_rect(img, 246, 162, 42, 3, p["wall_seam"])
	_rect(img, 249, 164, 34, 2, p["wall_seam"])

	# Casco principal arredondado do Capacete BFP (cx=267, cy=150)
	for row in range(28):
		var y := 134 + row
		var span_l := 267
		var span_r := 267
		if row < 16:
			var t := float(row) / 15.0
			var lw := lerpf(4.0, 19.0, pow(t, 0.52))
			var rw := lerpf(4.0, 20.0, pow(t, 0.56))
			span_l = 267 - int(round(lw))
			span_r = 267 + int(round(rw))
		elif row < 24:
			# Aba frontal e protetor traseiro alongado para a direita
			span_l = 247 - int((row - 16) / 3)
			span_r = 287
		else:
			# Base inferior da nuca e aba traseira
			span_l = 262
			span_r = 286 - (row - 24)
		if y >= 134 and y <= 161:
			for x in range(span_l, span_r + 1):
				var is_edge := (x == span_l or x == span_r or row == 0 or (y >= 159 and x > 260))
				if is_edge:
					_pset(img, x, y, out_col)
				elif y <= 141 and x >= 256 and x <= 272:
					_pset(img, x, y, lit_amber)
				elif x < 268:
					_pset(img, x, y, lit_amber if y < 149 else mid_amber)
				elif x < 279:
					_pset(img, x, y, mid_amber)
				else:
					_pset(img, x, y, sh_dk)

	# Crista superior integrada suavemente à curvatura da cúpula do capacete
	_rect(img, 264, 134, 7, 1, out_col)
	_rect(img, 262, 135, 10, 2, hi_gold)
	_line(img, 265, 136, 256, 145, hi_gold)

	# Brasão / escudo BFP frontal (x=250..255, y=142..148)
	_rect(img, 250, 142, 5, 6, out_col)
	_rect(img, 251, 143, 3, 4, Color("#D8B85C"))
	_pset(img, 252, 144, Color("#9D2A24"))

	# Viseira curva translúcida com cantos suavizados (x=248..271, y=149..160)
	for vy in range(149, 161):
		var inset_l := 1 if (vy == 149 or vy == 160) else 0
		var vx0 := 248 + int((vy - 149) * 0.25) + inset_l
		var vx1 := 270 - (1 if vy >= 159 else 0)
		_pset(img, vx0 - 1, vy, out_col)
		_pset(img, vx1 + 1, vy, out_col)
		for vx in range(vx0, vx1 + 1):
			if vy == 149:
				_pset(img, vx, vy, visor_hi)
			elif vy == 160:
				_pset(img, vx, vy, out_col)
			elif (vx - vx0) == (vy - 149) or (vx - vx0) == (vy - 148):
				_pset(img, vx, vy, visor_hi)
			elif vx < 261:
				_pset(img, vx, vy, visor_mid)
			else:
				_pset(img, vx, vy, visor_dk)
	# Pivô lateral da viseira
	_rect(img, 270, 149, 3, 3, out_col)
	_pset(img, 271, 150, hi_gold)


func _draw_axe(img: Image, p: Dictionary, mode: String) -> void:
	var out_col := Color("#161110")
	var wood_hi := Color("#C98C58") if mode != "night" else Color("#86634A")
	var wood_mid := Color("#9A6238") if mode != "night" else Color("#614637")
	var wood_dk := Color("#663C22")
	var red_hi := Color("#DF423B") if mode != "night" else Color("#962B2E")
	var red_mid := Color("#AE2825") if mode != "night" else Color("#731D22")
	var red_dk := Color("#701517")
	var steel_hi := Color("#EBF2FA") if mode != "night" else Color("#AEC2DF")
	var steel_mid := Color("#9CA8BA")

	# Sombra da base do cabo na escrivaninha
	_rect(img, 291, 161, 8, 3, p["wall_seam"])

	# Cabo inclinado de madeira (314, 94) até a base na mesa (294, 162)
	for i in range(69):
		var t := float(i) / 68.0
		var ax := int(round(lerpf(314.0, 294.0, t)))
		var ay := 94 + i
		_rect(img, ax - 2, ay, 5, 1, out_col)
		_pset(img, ax - 1, ay, wood_hi)
		_pset(img, ax, ay, wood_mid)
		_pset(img, ax + 1, ay, wood_dk)
	# Saliência final do cabo apoiado na mesa
	_rect(img, 291, 161, 6, 3, out_col)
	_rect(img, 292, 161, 4, 2, wood_hi)

	# Cabeça vermelha do machado BFP (x=297..317, y=90..107) com lâmina prateada curva à esquerda
	for y in range(90, 108):
		var left_x := 297 + (0 if (y >= 94 and y <= 104) else 2)
		var right_x := 316
		if y < 94:
			right_x = 314
		elif y >= 97 and y <= 100:
			right_x = 319 # Bico traseiro (pick)
		elif y > 103:
			right_x = 312
		for x in range(left_x, right_x + 1):
			var is_border := (x == left_x or x == right_x or y == 90 or y == 107)
			if is_border:
				_pset(img, x, y, out_col)
			elif x <= left_x + 2 and y >= 91 and y <= 106:
				# Fio da lâmina em aço polido
				_pset(img, x, y, steel_hi if x == left_x + 1 else steel_mid)
			elif x >= 315 and y >= 98 and y <= 99:
				# Ponta do bico traseiro em aço
				_pset(img, x, y, steel_hi)
			elif y <= 95:
				_pset(img, x, y, red_hi)
			elif y <= 102:
				_pset(img, x, y, red_mid)
			else:
				_pset(img, x, y, red_dk)

	# Olhal de madeira aparecendo no topo do encaixe
	_rect(img, 312, 91, 3, 2, wood_hi)
