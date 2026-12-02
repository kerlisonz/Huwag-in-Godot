extends Control

## Tela Inicial Viva 16-Bit de HUWAG — Passe 2 (Atmosfera, Contraste & Terror Psicológico)
## Renderização 100% em Engine (640x360 Nearest Neighbor, gl_compatibility):
## - SurfaceWorldViewport: Agdangan ao crepúsculo/horário do save com céu em dithering Bayer 4x4,
##   3 postes iluminados (PointLight2D + halos aditivos pixel-art), cabos aéreos contínuos,
##   silhueta da igreja com fumaça distante, Huwag (huwag_v3) e Pusa com olhos brilhantes no escuro.
## - TruthWorldViewport: Camada oculta do reflexo ("A Verdade por Trás da Fumaça") — igreja em brasas,
##   3 capacetes BFP caídos, Huwag em uniforme BFP/distorcido e WatchingEye submersos.
## - Interações sutis sem texto: máscara radial na água (2.65s), Pusa (miado + olhar para a água),
##   Huwag (chiado curto de rádio BFP), apagão nos postes (olhos amarelos de Pusa + 3 pares de
##   WatchingEye + religamento piscando), tracking VHS (Scroll / Q / E) e corrupção exclusiva do
##   reflexo na água após ~12s de ociosidade.

const VIEWPORT_BASE := Vector2(640.0, 360.0)
const WATERLINE_Y := 208.0
const WATERLINE_UV_Y := WATERLINE_Y / 360.0
const IDLE_DISSOCIATION_DELAY := 12.0
const MAX_RIPPLES := 8
const BLACKOUT_TOTAL_DURATION := 2.35
const BLACKOUT_REIGNITE_WINDOW := 0.72

const TOWN_NORMAL_TS: TileSet = preload("res://assets/tilesets/v2/agdangan_town_v2_normal_tileset.tres")
const TOWN_DISTORTED_TS: TileSet = preload("res://assets/tilesets/v2/agdangan_town_v2_distorted_tileset.tres")
const TOWN_ACT3_TS: TileSet = preload("res://assets/tilesets/v2/agdangan_town_v2_act3_tileset.tres")
const FOREST_NORMAL_TS: TileSet = preload("res://assets/tilesets/v2/forest_v2_normal_tileset.tres")
const FOREST_DISTORTED_TS: TileSet = preload("res://assets/tilesets/v2/forest_v2_distorted_tileset.tres")
const FOREST_ACT3_TS: TileSet = preload("res://assets/tilesets/v2/forest_v2_act3_tileset.tres")

const HUWAG_CASUAL_FRAMES: SpriteFrames = preload("res://assets/sprites/huwag_v3/casual/huwag_casual_spriteframes.tres")
const HUWAG_BFP_FRAMES: SpriteFrames = preload("res://assets/sprites/huwag_v3/bombeiro/huwag_bombeiro_spriteframes.tres")

# Coordenadas no palco (640x360)
const LAMP_POLE_XS: Array[float] = [136.0, 424.0, 568.0]
const LAMP_POLE_X := 424.0
const LAMP_HEAD_POS := Vector2(424.0, 119.0)
const HUWAG_STAGE_POS := Vector2(440.0, 198.0)
const PUSA_STAGE_POS := Vector2(468.0, 199.0)
const SANTELMO_STAGE_POS := Vector2(96.0, 186.0)
const SMOKE_ORIGIN := Vector2(265.0, 144.0)

# Hitboxes interativos discretos (sem dicas visuais de UI e sem sobreposição entre poste/Huwag/Pusa)
const PUSA_HIT_RECT := Rect2(455.0, 182.0, 26.0, 24.0)
const HUWAG_HIT_RECT := Rect2(429.0, 166.0, 25.0, 38.0)
const LAMP_HIT_RECT := Rect2(410.0, 110.0, 19.0, 94.0)
const LAMP_LEFT_HIT_RECT := Rect2(124.0, 110.0, 24.0, 94.0)
const LAMP_RIGHT_HIT_RECT := Rect2(556.0, 110.0, 24.0, 94.0)
const WATER_HIT_RECT := Rect2(0.0, WATERLINE_Y, 640.0, 86.0)

# Matriz Bayer 4x4 clássica para dithering 16-bit autêntico no céu
const BAYER_4X4: Array[int] = [
	0, 8, 2, 10,
	12, 4, 14, 6,
	3, 11, 1, 9,
	15, 7, 13, 5,
]

@onready var backdrop_rect: ColorRect = get_node_or_null("Backdrop") as ColorRect
@onready var surface_viewport: SubViewport = $SurfaceWorldViewport
@onready var surface_stage: Node2D = $SurfaceWorldViewport/SurfaceStage
@onready var truth_viewport: SubViewport = $TruthWorldViewport
@onready var truth_stage: Node2D = $TruthWorldViewport/TruthStage
@onready var cover_art: TextureRect = $CoverArt
@onready var water_ripples_layer: Node2D = $WaterRipplesLayer
@onready var mist_overlay: ColorRect = $MistOverlay
@onready var ambient_fx: Control = $AmbientFX

@onready var title_label: Label = $HeaderBox/TitleLabel
@onready var subtitle_label: Label = $HeaderBox/SubtitleLabel
@onready var menu_container: PanelContainer = $MenuContainer
@onready var menu_vbox: Control = $MenuContainer/MenuVBox
@onready var btn_new_game: Button = $MenuContainer/MenuVBox/BtnNewGame
@onready var btn_load_game: Button = $MenuContainer/MenuVBox/BtnLoadGame
@onready var btn_options: Button = $MenuContainer/MenuVBox/BtnOptions
@onready var btn_music_credits: Button = $MenuContainer/MenuVBox/BtnMusicCredits
@onready var btn_exit: Button = $MenuContainer/MenuVBox/BtnExit
@onready var hand_cursor: TextureRect = $HandCursor
@onready var save_summary_label: Label = $SaveSummaryLabel
@onready var save_load_panel: SaveLoadPanel = $SaveLoadPanel

@onready var options_modal: ColorRect = $OptionsModal
@onready var options_card: PanelContainer = $OptionsModal/Card
@onready var options_title: Label = $OptionsModal/Card/Margin/VBox/Title
@onready var chk_flashes: CheckBox = $OptionsModal/Card/Margin/VBox/ChkFlashes
@onready var chk_vhs: CheckBox = $OptionsModal/Card/Margin/VBox/ChkVHS
@onready var chk_fullscreen: CheckBox = $OptionsModal/Card/Margin/VBox/ChkFullscreen
@onready var slider_master: HSlider = $OptionsModal/Card/Margin/VBox/MasterRow/SliderMaster
@onready var slider_music: HSlider = $OptionsModal/Card/Margin/VBox/MusicRow/SliderMusic
@onready var slider_sfx: HSlider = $OptionsModal/Card/Margin/VBox/SfxRow/SliderSfx
@onready var btn_close_options: Button = $OptionsModal/Card/Margin/VBox/BtnCloseOptions

@onready var credits_modal: ColorRect = $CreditsModal
@onready var credits_card: PanelContainer = $CreditsModal/Card
@onready var credits_list: VBoxContainer = $CreditsModal/Card/Margin/VBox/CreditsList
@onready var btn_close_credits: Button = $CreditsModal/Card/Margin/VBox/BtnCloseCredits
@onready var fade_overlay: ColorRect = $FadeOverlay


class DioramaSkyCanvas extends Node2D:
	var owner_screen: Control = null

	func _draw() -> void:
		if owner_screen != null and owner_screen.has_method("_draw_surface_sky"):
			owner_screen.call("_draw_surface_sky", self)


class DioramaWiresCanvas extends Node2D:
	var pole_xs: Array[float] = [136.0, 424.0, 568.0]
	var phase_time: float = 0.0
	var wind_mult: float = 1.0
	var is_distorted: bool = false
	var is_act3_raw: bool = false

	func _draw() -> void:
		# Cor cinza-azulado escuro sutil (nunca preto chapado), ligando estritamente poste a poste
		var c_main := Color(0.16, 0.22, 0.34, 0.76)
		var c_sec := Color(0.20, 0.27, 0.40, 0.52)
		if is_act3_raw:
			c_main = Color(0.24, 0.26, 0.30, 0.68)
			c_sec = Color(0.30, 0.32, 0.36, 0.46)
		elif is_distorted:
			c_main = Color(0.22, 0.18, 0.38, 0.80)
			c_sec = Color(0.30, 0.24, 0.48, 0.56)

		var top_y := 113.0
		for i in range(pole_xs.size() - 1):
			var x0 := int(pole_xs[i])
			var x1 := int(pole_xs[i + 1])
			var span := maxf(1.0, float(x1 - x0))
			for c in range(2):
				var y0 := top_y + float(c) * 2.0
				var y1 := top_y + float(c) * 2.0
				var sag := (5.2 if i == 0 else 4.0) + float(c) * 2.0
				var col := c_main if c == 0 else c_sec
				for px in range(x0, x1 + 1):
					var t := float(px - x0) / span
					var arch := sin(t * PI)
					var sway := sin(phase_time * (1.2 + float(c) * 0.25) + float(x0) * 0.02) * 0.75 * wind_mult * arch
					var py := roundf(lerpf(y0, y1, t) + arch * sag + sway)
					draw_rect(Rect2(float(px), py, 1.0, 1.0), col)


class DioramaFoliagePlaneCanvas extends Node2D:
	var owner_screen: Control = null
	var is_foreground: bool = false
	var is_truth: bool = false

	func _draw() -> void:
		if owner_screen != null and owner_screen.has_method("_draw_foliage_plane"):
			owner_screen.call("_draw_foliage_plane", self, is_foreground, is_truth)


class GroundIntegrationCanvas extends Node2D:
	var owner_screen: Control = null
	var is_truth: bool = false

	func _draw() -> void:
		if owner_screen != null and owner_screen.has_method("_draw_ground_integration"):
			owner_screen.call("_draw_ground_integration", self, is_truth)


class LightHalosCanvas extends Node2D:
	var owner_screen: Control = null

	func _draw() -> void:
		if owner_screen != null and owner_screen.has_method("_draw_additive_lights"):
			owner_screen.call("_draw_additive_lights", self)


class ActorMicroFXCanvas extends Node2D:
	var owner_screen: Control = null

	func _draw() -> void:
		if owner_screen != null and owner_screen.has_method("_draw_actor_micro_fx"):
			owner_screen.call("_draw_actor_micro_fx", self)


class TruthBackdropCanvas extends Node2D:
	var owner_screen: Control = null

	func _draw() -> void:
		if owner_screen != null and owner_screen.has_method("_draw_truth_backdrop"):
			owner_screen.call("_draw_truth_backdrop", self)


var _buttons: Array[Button] = []
var _base_texts: Array[String] = []
var _btn_focused_style: StyleBoxEmpty = null
var _btn_unfocused_style: StyleBoxEmpty = null
var _selected_index: int = 0
var _anim_time: float = 0.0

# Estado narrativo (dusk / morning / afternoon / night / dawn + act + corrupted + post_ending)
var _has_any_save: bool = false
var _cover_period: String = "dusk"
var _cover_act: int = 1
var _cover_corrupted: bool = false
var _cover_post_ending: bool = false
var _saved_outfit: String = "casual"

# Controles interativos e psicológicos
var _mouse_pos: Vector2 = Vector2(320.0, 180.0)
var _last_water_ripple_mouse: Vector2 = Vector2(-999.0, -999.0)
var _parallax_norm: Vector2 = Vector2.ZERO
var _stage_shift: Vector2 = Vector2.ZERO
var _hovered_target: String = ""

var _ripples: Array[Dictionary] = []
var _manual_vhs_scrub: float = 0.0
var _manual_vhs_hold_timer: float = 0.0
var _idle_seconds: float = 0.0
var _idle_dissociation: float = 0.0
var _heartbeat_cd: float = 1.6
var _lamp_blackout_timer: float = 0.0
var _lamp_blackout_strength: float = 0.0
var _pusa_react_timer: float = 0.0
var _pusa_look_water_timer: float = 0.0
var _huwag_glance_timer: float = 0.0
var _huwag_radio_timer: float = 0.0
var _psyche_pulse: float = 0.0
var _wind_gust: float = 0.0
var _focus_warmth_target: float = 0.0
var _focus_warmth_curr: float = 0.0
var _focus_lamp_mult: float = 1.0
var _lamp_effective_strength: float = 1.0
var _window_effective_strength: float = 0.8
var _last_applied_lpf_hz: float = -1.0

# Caches de céu, vegetação assimétrica, cones de luz Bayer 4x4 e rádio BFP (zero leak no exit)
var _sky_tex_cache: Dictionary = {}
var _foliage_tex_cache: Dictionary = {}
var _light_tex_cache: Dictionary = {}
var _truth_sky_tex: ImageTexture = null
var _radio_sfx_player: AudioStreamPlayer = null
var _radio_squelch_wav: AudioStreamWAV = null

# Nodos internos do diorama vivo
var _unshaded_mat: CanvasItemMaterial = null
var _additive_mat: CanvasItemMaterial = null
var _surface_sky_canvas: DioramaSkyCanvas = null
var _surface_bg_foliage: DioramaFoliagePlaneCanvas = null
var _surface_ground_layer: TileMapLayer = null
var _surface_ground_fx: GroundIntegrationCanvas = null
var _surface_forest_layer: TileMapLayer = null
var _surface_props_layer: TileMapLayer = null
var _surface_fg_foliage: DioramaFoliagePlaneCanvas = null
var _surface_wires: DioramaWiresCanvas = null
var _light_halos_canvas: LightHalosCanvas = null
var _actor_micro_fx_canvas: ActorMicroFXCanvas = null
var _huwag_actor: AnimatedSprite2D = null
var _pusa_actor: AnimatedSprite2D = null
var _shy_santelmo: AnimatedSprite2D = null
var _shy_santelmo_light: PointLight2D = null
var _hidden_eyes: Array[WatchingEye] = []
var _lamp_sparks: CPUParticles2D = null
var _stage_modulate: CanvasModulate = null
var _left_lamp_light: PointLight2D = null
var _street_lamp_light: PointLight2D = null
var _right_lamp_light: PointLight2D = null
var _sari_window_light: PointLight2D = null
var _house_window_light: PointLight2D = null
var _house_window_right_light: PointLight2D = null

var _truth_canvas: TruthBackdropCanvas = null
var _truth_bg_foliage: DioramaFoliagePlaneCanvas = null
var _truth_ground_layer: TileMapLayer = null
var _truth_ground_fx: GroundIntegrationCanvas = null
var _truth_forest_layer: TileMapLayer = null
var _truth_props_layer: TileMapLayer = null
var _truth_fg_foliage: DioramaFoliagePlaneCanvas = null
var _truth_huwag: AnimatedSprite2D = null
var _truth_flames_root: Node2D = null
var _truth_submerged_eyes: Array[WatchingEye] = []
var _truth_modulate: CanvasModulate = null

# Elementos atmosféricos procedurais
var _clouds: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _smoke_wisps: Array[Dictionary] = []
var _shore_mist_ribbons: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []


func get_cover_period() -> String:
	return _cover_period


func is_post_ending_state() -> bool:
	return _cover_post_ending


func get_idle_dissociation() -> float:
	return _idle_dissociation


func get_vhs_scrub() -> float:
	return _manual_vhs_scrub


func is_pusa_looking_at_water() -> bool:
	return _pusa_look_water_timer > 0.0


func is_huwag_radio_active() -> bool:
	return _huwag_radio_timer > 0.0


func get_active_ripple_count() -> int:
	var c := 0
	for rp in _ripples:
		if float(rp.get("strength", 0.0)) > 0.01 and float(rp.get("age", 99.0)) < 2.65:
			c += 1
	return c


func _ready() -> void:
	get_tree().paused = false
	options_modal.visible = false
	credits_modal.visible = false
	fade_overlay.visible = false
	fade_overlay.color = Color(0, 0, 0, 0)

	for ctrl in [backdrop_rect, cover_art, mist_overlay, ambient_fx]:
		if ctrl != null:
			ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_init_ripple_slots()
	_setup_bfp_radio_player()
	_build_diorama_worlds()
	_bind_viewport_textures()

	if save_load_panel:
		save_load_panel.visible = false
		save_load_panel.slot_action_completed.connect(_on_slot_loaded)
		save_load_panel.panel_closed.connect(func() -> void:
			_check_save_state()
			if btn_load_game and not btn_load_game.disabled:
				btn_load_game.grab_focus()
			elif btn_new_game:
				btn_new_game.grab_focus()
		)

	_buttons = [btn_new_game, btn_load_game, btn_options, btn_music_credits, btn_exit]
	# Soma horizontal invariante (21+5 == 13+13 == 26px): itens não focados ficam 100% centralizados
	# (zero sobra à esquerda de NOVO JOGO) e o item focado abre espaço para a mãozinha sem mexer na barra!
	_btn_focused_style = StyleBoxEmpty.new()
	_btn_focused_style.content_margin_left = 21.0
	_btn_focused_style.content_margin_right = 5.0
	_btn_focused_style.content_margin_top = 1.0
	_btn_focused_style.content_margin_bottom = 1.0

	_btn_unfocused_style = StyleBoxEmpty.new()
	_btn_unfocused_style.content_margin_left = 13.0
	_btn_unfocused_style.content_margin_right = 13.0
	_btn_unfocused_style.content_margin_top = 1.0
	_btn_unfocused_style.content_margin_bottom = 1.0

	for i in range(_buttons.size()):
		var btn := _buttons[i]
		_base_texts.append(btn.text.strip_edges())
		btn.text = _base_texts[i]
		var st_box := _btn_focused_style if i == _selected_index else _btn_unfocused_style
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(st, st_box)
		btn.mouse_entered.connect(_on_button_mouse_entered.bind(i))
		btn.focus_entered.connect(_on_button_focused.bind(i))

	btn_new_game.pressed.connect(_on_new_game_pressed)
	btn_load_game.pressed.connect(_on_load_game_pressed)
	btn_options.pressed.connect(_on_options_pressed)
	btn_music_credits.pressed.connect(_on_credits_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)

	if btn_close_options:
		btn_close_options.pressed.connect(_close_options_modal)
	if btn_close_credits:
		btn_close_credits.pressed.connect(_close_credits_modal)

	chk_flashes.toggled.connect(func(v: bool) -> void:
		GameState.setting_flash_reduction = v
		_sync_shader_and_stage()
	)
	chk_vhs.toggled.connect(func(v: bool) -> void:
		GameState.setting_vhs_effects = v
		_sync_shader_and_stage()
	)
	if chk_fullscreen:
		chk_fullscreen.button_pressed = GameState.is_fullscreen()
		chk_fullscreen.toggled.connect(func(v: bool) -> void: GameState.set_fullscreen(v))
		if GameState.has_signal("window_mode_changed"):
			GameState.window_mode_changed.connect(func(v: bool) -> void:
				if is_instance_valid(chk_fullscreen):
					chk_fullscreen.set_pressed_no_signal(v)
			)

	if slider_master:
		slider_master.value_changed.connect(_on_volume_slider_changed)
	if slider_music:
		slider_music.value_changed.connect(_on_volume_slider_changed)
	if slider_sfx:
		slider_sfx.value_changed.connect(_on_volume_slider_changed)

	if ambient_fx:
		ambient_fx.draw.connect(_draw_ambient_fx)

	if hand_cursor:
		hand_cursor.texture = HuwagUiTheme.build_omori_hand_cursor_texture()

	_apply_modal_and_bar_styles()
	_populate_credits_list()
	_check_save_state()
	call_deferred("_sync_hand_cursor_position")


func _exit_tree() -> void:
	if cover_art != null:
		if cover_art.material is ShaderMaterial:
			(cover_art.material as ShaderMaterial).set_shader_parameter("truth_tex", null)
		cover_art.texture = null
	_sky_tex_cache.clear()
	_foliage_tex_cache.clear()
	_light_tex_cache.clear()
	_truth_sky_tex = null
	_radio_squelch_wav = null


func _init_ripple_slots() -> void:
	_ripples.clear()
	for _i in range(MAX_RIPPLES):
		_ripples.append({"uv": Vector2(0.5, 0.7), "age": 99.0, "strength": 0.0})


func _setup_bfp_radio_player() -> void:
	_radio_sfx_player = AudioStreamPlayer.new()
	_radio_sfx_player.name = "BfpRadioSfxPlayer"
	_radio_sfx_player.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	_radio_sfx_player.volume_db = -12.5
	add_child(_radio_sfx_player)

	# Síntese PCM 16-bit de chiado curto VHF BFP + bip de encerramento (zero assets externos)
	var mix_rate := 22050
	var count := int(0.26 * float(mix_rate))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202509
	var lp := 0.0
	var hp := 0.0
	var prev_lp := 0.0
	var beep_phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		lp += 0.34 * (n - lp)
		hp = lp - prev_lp * 0.78
		prev_lp = lp
		var static_env := sin(minf(1.0, t / 0.72) * PI) if t < 0.72 else 0.0
		var sig := hp * static_env * 0.42
		# Bip curto estilo rádio tático VHF no final (0.72..0.94)
		if t >= 0.70 and t <= 0.94:
			var bt := (t - 0.70) / 0.24
			var benv := sin(bt * PI)
			var freq := 1040.0 if bt < 0.55 else 820.0
			beep_phase += TAU * freq / float(mix_rate)
			sig += sin(beep_phase) * benv * 0.22
		var pcm := clampi(int(round(clampf(sig, -0.92, 0.92) * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = bytes
	_radio_squelch_wav = wav


func _play_bfp_radio_squelch() -> void:
	if _radio_sfx_player != null and _radio_squelch_wav != null:
		_radio_sfx_player.stop()
		_radio_sfx_player.stream = _radio_squelch_wav
		_radio_sfx_player.pitch_scale = 0.84 if _cover_corrupted else randf_range(0.96, 1.04)
		_radio_sfx_player.play()
	else:
		_play_sfx_subtle("vhs_glitch", -14.5, 1.24)


func _bind_viewport_textures() -> void:
	if cover_art != null and surface_viewport != null:
		if cover_art.material is ShaderMaterial:
			cover_art.material = (cover_art.material as ShaderMaterial).duplicate()
		cover_art.texture = surface_viewport.get_texture()
		if cover_art.material is ShaderMaterial and truth_viewport != null:
			var sm := cover_art.material as ShaderMaterial
			sm.set_shader_parameter("truth_tex", truth_viewport.get_texture())
			sm.set_shader_parameter("waterline_uv_y", WATERLINE_UV_Y)


func _build_dithered_sky_image(stops: Array[Color], height_px: int = 208) -> ImageTexture:
	# Gradiente 16-bit com dithering Bayer 4x4 ordenado entre faixas (zero banding duro)
	var img := Image.create_empty(640, height_px, false, Image.FORMAT_RGBA8)
	var stop_count := stops.size()
	var span := float(maxi(1, stop_count - 1))
	for y in range(height_px):
		var fy := clampf(float(y) / float(maxi(1, height_px - 1)), 0.0, 0.9999) * span
		var idx0 := mini(int(floor(fy)), stop_count - 2)
		var idx1 := idx0 + 1
		var frac := fy - float(idx0)
		var c0 := stops[idx0]
		var c1 := stops[idx1]
		var by := (y & 3) * 4
		for x in range(640):
			var thresh := (float(BAYER_4X4[by + (x & 3)]) + 0.5) / 16.0
			var use_c1 := frac > thresh
			img.set_pixel(x, y, c1 if use_c1 else c0)
	return ImageTexture.create_from_image(img)


func _get_surface_sky_texture() -> ImageTexture:
	var key := "%s|%d|%s|%s" % [_cover_period, _cover_act, str(_cover_corrupted), str(_cover_post_ending)]
	if _sky_tex_cache.has(key):
		return _sky_tex_cache[key] as ImageTexture

	var stops: Array[Color]
	if _cover_post_ending:
		stops = [
			Color("#233E6B"), Color("#335888"), Color("#4B76A1"),
			Color("#749AB5"), Color("#B6AD9E"), Color("#E0B68A"), Color("#F5CE96"),
		]
	elif _cover_act >= 3:
		stops = [
			Color("#2D3038"), Color("#393D46"), Color("#474C56"),
			Color("#575D67"), Color("#676D78"), Color("#787E89"), Color("#868C96"),
		]
	elif _cover_corrupted:
		stops = [
			Color("#070512"), Color("#0E0A20"), Color("#161030"),
			Color("#201842"), Color("#2B2154"), Color("#382B66"), Color("#453576"),
		]
	elif _cover_period == "morning":
		stops = [
			Color("#20497A"), Color("#2C619B"), Color("#3F7BB5"),
			Color("#5B98CB"), Color("#7EB3DB"), Color("#A3CBE4"), Color("#C5DFEE"),
		]
	elif _cover_period == "afternoon":
		stops = [
			Color("#242042"), Color("#3D2B54"), Color("#613B60"),
			Color("#8D4F5B"), Color("#BA6D51"), Color("#DA8E5A"), Color("#EDB06C"),
		]
	elif _cover_period == "night":
		stops = [
			Color("#050812"), Color("#090F20"), Color("#0E1830"),
			Color("#152342"), Color("#1D2F54"), Color("#263C66"), Color("#314A76"),
		]
	else:
		# Crepúsculo padrão (dusk) com transição suave em Bayer 4x4 do índigo ao âmbar-cinza
		stops = [
			Color("#090F22"), Color("#101A36"), Color("#1A284C"),
			Color("#2A365D"), Color("#434569"), Color("#665369"), Color("#8C6464"),
		]

	var tex := _build_dithered_sky_image(stops, 208)
	_sky_tex_cache[key] = tex
	return tex


func _get_truth_sky_texture() -> ImageTexture:
	if _truth_sky_tex == null:
		var stops: Array[Color] = [
			Color("#07050E"), Color("#100A1B"), Color("#1C1026"),
			Color("#2F162B"), Color("#491F29"), Color("#662B26"), Color("#853C24"),
		]
		_truth_sky_tex = _build_dithered_sky_image(stops, 208)
	return _truth_sky_tex


func _stamp_pixel_canopy_cluster(
	img: Image,
	lobes: Array[Vector4],
	c_out: Color,
	c_dark: Color,
	c_mid: Color,
	c_lit: Color,
	light_dir: Vector2 = Vector2(0.55, -0.72)
) -> void:
	if lobes.is_empty():
		return
	var w := img.get_width()
	var h := img.get_height()
	var min_x := w - 1
	var max_x := 0
	var min_y := h - 1
	var max_y := 0
	for lb in lobes:
		min_x = mini(min_x, maxi(0, int(floor(lb.x - lb.z - 3.0))))
		max_x = maxi(max_x, mini(w - 1, int(ceil(lb.x + lb.z + 3.0))))
		min_y = mini(min_y, maxi(0, int(floor(lb.y - lb.w - 3.0))))
		max_y = maxi(max_y, mini(h - 1, int(ceil(lb.y + lb.w + 3.0))))
	if min_x > max_x or min_y > max_y:
		return

	var bw := max_x - min_x + 1
	var bh := max_y - min_y + 1
	var mask := PackedByteArray()
	mask.resize(bw * bh)
	var shade_val := PackedFloat32Array()
	shade_val.resize(bw * bh)
	var ldir := light_dir.normalized()
	var span_y := maxf(1.0, float(max_y - min_y))

	for py in range(min_y, max_y + 1):
		var ly := py - min_y
		for px in range(min_x, max_x + 1):
			var lx := px - min_x
			var best_d := 99.0
			var best_light := -1.0
			# Recorte folhoso sutil nas bordas para silhueta orgânica 16-bit (nunca círculos geométricos)
			var wobble := sin(float(px) * 0.52 + float(py) * 0.27) * cos(float(py) * 0.61 - float(px) * 0.19) * 0.14
			for lb in lobes:
				var nx := (float(px) - lb.x) / maxf(1.0, lb.z)
				var ny := (float(py) - lb.y) / maxf(1.0, lb.w)
				var d := nx * nx + ny * ny + wobble
				if d <= 1.0:
					if d < best_d:
						best_d = d
					var loc_l := nx * ldir.x + ny * ldir.y
					if loc_l > best_light:
						best_light = loc_l
			if best_d <= 1.0:
				var idx := ly * bw + lx
				mask[idx] = 1
				var global_lift := 1.0 - float(py - min_y) / span_y
				shade_val[idx] = best_light * 0.58 + (global_lift - 0.5) * 0.72

	for py in range(min_y, max_y + 1):
		var ly := py - min_y
		var by := (py & 3) * 4
		for px in range(min_x, max_x + 1):
			var lx := px - min_x
			var idx := ly * bw + lx
			if mask[idx] == 0:
				continue
			var is_edge := false
			if lx == 0 or lx == bw - 1 or ly == 0 or ly == bh - 1:
				is_edge = (px > 0 and px < w - 1)
			else:
				if mask[idx - 1] == 0 or mask[idx + 1] == 0 or mask[idx - bw] == 0 or mask[idx + bw] == 0:
					is_edge = true
			if is_edge:
				img.set_pixel(px, py, c_out)
			else:
				var dither := ((float(BAYER_4X4[by + (px & 3)]) / 15.0) - 0.5) * 0.22
				var sv := shade_val[idx] + dither
				if sv > 0.22:
					img.set_pixel(px, py, c_lit)
				elif sv > -0.14:
					img.set_pixel(px, py, c_mid)
				else:
					img.set_pixel(px, py, c_dark)


func _stamp_acacia_trunk(img: Image, c_out: Color, c_bark_dark: Color, c_bark_mid: Color, c_bark_lit: Color) -> void:
	# Tronco orgânico com raízes alargadas e galhos superiores da acácia/mangueira esquerda
	for py in range(106, 176):
		var t := float(py - 106) / 69.0
		var center_x := 30.0 + sin(t * 2.2) * 2.2
		var half_w := lerpf(3.2, 6.2, t * t)
		if py >= 166:
			half_w += float(py - 165) * 0.85
		var x0 := maxi(0, int(floor(center_x - half_w - 1.0)))
		var x1 := mini(img.get_width() - 1, int(ceil(center_x + half_w + 1.0)))
		for px in range(x0, x1 + 1):
			var dx := float(px) - center_x
			if absf(dx) > half_w + 1.0:
				continue
			if absf(dx) >= half_w:
				img.set_pixel(px, py, c_out)
			elif dx > half_w * 0.38:
				img.set_pixel(px, py, c_bark_lit)
			elif dx > -half_w * 0.28:
				img.set_pixel(px, py, c_bark_mid)
			else:
				img.set_pixel(px, py, c_bark_dark)

	# Galho secundário abrindo para a direita sob a copa
	for step_i in range(22):
		var bt := float(step_i) / 21.0
		var bx := roundf(lerpf(32.0, 52.0, bt))
		var by := roundf(lerpf(126.0, 110.0, bt))
		for oy in range(-2, 3):
			for ox in range(-2, 3):
				var px := int(bx) + ox
				var py := int(by) + oy
				if px < 0 or px >= img.get_width() or py < 0 or py >= img.get_height():
					continue
				if absi(ox) == 2 or absi(oy) == 2:
					img.set_pixel(px, py, c_out)
				else:
					img.set_pixel(px, py, c_bark_lit if oy <= 0 else c_bark_dark)


func _stamp_leaning_coconut_palm(
	img: Image,
	base_pos: Vector2,
	crown_pos: Vector2,
	c_out: Color,
	c_trunk_dark: Color,
	c_trunk_lit: Color,
	c_leaf_dark: Color,
	c_leaf_mid: Color,
	c_leaf_lit: Color,
	withered: bool = false
) -> void:
	# 1. Tronco segmentado levemente inclinado atrás da cerca direita
	var ctrl := Vector2(lerpf(base_pos.x, crown_pos.x, 0.38) + 4.0, lerpf(base_pos.y, crown_pos.y, 0.52))
	var steps := 96
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var omt := 1.0 - t
		var pt := omt * omt * base_pos + 2.0 * omt * t * ctrl + t * t * crown_pos
		var hw := lerpf(3.0, 1.7, t)
		var ring := (int(t * 15.0) % 2) == 0
		var cx := int(round(pt.x))
		var cy := int(round(pt.y))
		for ox in range(-4, 5):
			var px := cx + ox
			if px < 0 or px >= img.get_width() or cy < 0 or cy >= img.get_height():
				continue
			var adx := absf(float(ox))
			if adx > hw + 1.0:
				continue
			if adx >= hw:
				img.set_pixel(px, cy, c_out)
			elif ox <= 0 and ring:
				img.set_pixel(px, cy, c_trunk_lit)
			else:
				img.set_pixel(px, cy, c_trunk_dark)

	# 2. Frondes arqueadas em pixel-art (sem sobrepor nenhuma outra árvore)
	var frond_tips: Array[Vector2] = [
		Vector2(-30.0, 10.0),
		Vector2(-24.0, -6.0),
		Vector2(-11.0, -14.0),
		Vector2(6.0, -13.0),
		Vector2(21.0, -5.0),
		Vector2(28.0, 11.0),
		Vector2(-14.0, 18.0),
	]
	if withered:
		frond_tips = [
			Vector2(-18.0, 16.0),
			Vector2(-8.0, 20.0),
			Vector2(10.0, 18.0),
			Vector2(18.0, 14.0),
		]

	for f_idx in range(frond_tips.size()):
		var tip_off := frond_tips[f_idx]
		var end_pt := crown_pos + tip_off
		var arch_ctrl := crown_pos + Vector2(tip_off.x * 0.52, minf(-6.0, tip_off.y * 0.45 - 8.0))
		if withered:
			arch_ctrl = crown_pos + Vector2(tip_off.x * 0.45, 2.0)
		var f_steps := 38
		for s in range(f_steps + 1):
			var ft := float(s) / float(f_steps)
			var omt := 1.0 - ft
			var fp := omt * omt * crown_pos + 2.0 * omt * ft * arch_ctrl + ft * ft * end_pt
			var fx := int(round(fp.x))
			var fy := int(round(fp.y))
			if fx < 1 or fx >= img.get_width() - 1 or fy < 1 or fy >= img.get_height() - 1:
				continue
			var leaf_col := c_leaf_lit if (ft < 0.62 and tip_off.y < 6.0) else (c_leaf_mid if ft < 0.82 else c_leaf_dark)
			img.set_pixel(fx, fy - 1, c_out)
			img.set_pixel(fx, fy, leaf_col)
			# Pinnae (folíolos pendentes típicos do coqueiro filipino)
			if not withered and s % 2 == 1 and ft > 0.14 and ft < 0.94:
				var hang := int(round(sin(ft * PI) * 4.2))
				for hy in range(1, hang + 1):
					if fy + hy < img.get_height() - 1:
						img.set_pixel(fx, fy + hy, c_leaf_dark if hy == hang else leaf_col)
						if fx + 1 < img.get_width():
							img.set_pixel(fx + 1, fy + hy, c_out)
			else:
				img.set_pixel(fx, fy + 1, c_out)

	# Pequenos cocos escuros sob a coroa
	if not withered:
		var coco_offsets: Array[Vector2i] = [Vector2i(-2, 2), Vector2i(1, 3), Vector2i(-1, 4)]
		for c_off in coco_offsets:
			var px: int = int(roundf(crown_pos.x)) + c_off.x
			var py: int = int(roundf(crown_pos.y)) + c_off.y
			if px >= 0 and px + 1 < img.get_width() and py >= 0 and py + 1 < img.get_height():
				img.set_pixel(px, py, c_out)
				img.set_pixel(px + 1, py, c_trunk_dark)


func _get_foliage_plane_texture(is_foreground: bool, is_truth: bool) -> ImageTexture:
	var is_raw_act3 := (_cover_act >= 3 and not _cover_post_ending)
	var mode_key := "truth" if is_truth else ("act3" if is_raw_act3 else ("corrupted" if _cover_corrupted else "normal"))
	var cache_key := "%s|%s" % [mode_key, "fg" if is_foreground else "bg"]
	if _foliage_tex_cache.has(cache_key):
		return _foliage_tex_cache[cache_key] as ImageTexture

	var img := Image.create_empty(640, 196, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Paletas em espaço de albedo coerente com sari_sari_store e house_concrete_rust
	# (recebem StageModulate + PointLight2D exatamente como os prédios!)
	var c_out := Color("#121824")
	var far_sil := Color("#23364D")
	var far_rim := Color("#2D4560")
	var bg_dark := Color("#223846")
	var bg_mid := Color("#2F4D5C")
	var bg_lit := Color("#3E6270")
	var fg_dark := Color("#243B46")
	var fg_mid := Color("#33535E")
	var fg_lit := Color("#466D76")
	var bark_dark := Color("#3B2F2C")
	var bark_mid := Color("#54433D")
	var bark_lit := Color("#70594E")

	if mode_key == "truth":
		c_out = Color("#0D0A18")
		far_sil = Color("#1A142E")
		far_rim = Color("#261D40")
		bg_dark = Color("#1E1734")
		bg_mid = Color("#2B2146")
		bg_lit = Color("#392C5A")
		fg_dark = Color("#201836")
		fg_mid = Color("#2E234A")
		fg_lit = Color("#3E3060")
		bark_dark = Color("#221A2C")
		bark_mid = Color("#31263E")
		bark_lit = Color("#433454")
	elif mode_key == "corrupted":
		c_out = Color("#0F0E20")
		far_sil = Color("#1E1D3A")
		far_rim = Color("#29274C")
		bg_dark = Color("#212040")
		bg_mid = Color("#2E2C54")
		bg_lit = Color("#3D3A6A")
		fg_dark = Color("#242344")
		fg_mid = Color("#33315C")
		fg_lit = Color("#454274")
		bark_dark = Color("#2A2438")
		bark_mid = Color("#3B334E")
		bark_lit = Color("#4F4566")
	elif mode_key == "act3":
		c_out = Color("#181A20")
		far_sil = Color("#343840")
		far_rim = Color("#40454E")
		bg_dark = Color("#363A42")
		bg_mid = Color("#464B54")
		bg_lit = Color("#575D68")
		fg_dark = Color("#383C44")
		fg_mid = Color("#4B505A")
		fg_lit = Color("#5E6470")
		bark_dark = Color("#34363C")
		bark_mid = Color("#464950")
		bark_lit = Color("#595D66")

	if not is_foreground:
		# =====================================================================
		# PLANO 1 (FUNDO, z_index = -5): Silhueta de mata atrás das casas/cercas
		# Densa à esquerda, baixa na igreja (preservando a fumaça) e aberta à direita
		# com um único coqueiro levemente inclinado atrás da cerca de bambu.
		# =====================================================================
		for px in range(640):
			var fx := float(px)
			# Silhueta contínua e suave (zero degraus verticais atrás da igreja ou da casa!)
			var left_mass := 1.0 - smoothstep(130.0, 228.0, fx)
			var mid_right_mass := smoothstep(322.0, 368.0, fx) * (1.0 - smoothstep(420.0, 476.0, fx))
			var far_right_mass := smoothstep(555.0, 625.0, fx) * 0.45
			var organic_wave := sin(fx * 0.082) * 3.8 + cos(fx * 0.19) * 2.1 + sin(fx * 0.34) * 1.1
			var top_h := 160.0 - left_mass * 35.0 - mid_right_mass * 16.0 - far_right_mass * 12.0 + organic_wave
			var y_start := clampi(int(roundf(top_h)), 112, 163)
			for py in range(y_start, 165):
				img.set_pixel(px, py, far_rim if py == y_start else far_sil)

		# Copas médias de mata atrás da loja Sari-Sari e da cerca esquerda (assimetria natural)
		var bg_left_trees: Array[Vector4] = [
			Vector4(66.0, 114.0, 26.0, 20.0),
			Vector4(44.0, 124.0, 22.0, 18.0),
			Vector4(92.0, 122.0, 24.0, 19.0),
			Vector4(118.0, 128.0, 22.0, 18.0),
			Vector4(142.0, 136.0, 18.0, 15.0),
			Vector4(78.0, 138.0, 38.0, 18.0),
			Vector4(122.0, 144.0, 28.0, 16.0),
		]
		_stamp_pixel_canopy_cluster(img, bg_left_trees, c_out, bg_dark, bg_mid, bg_lit, Vector2(0.45, -0.75))

		# Vegetação baixa discreta espiando atrás das cercas de bambu
		var bg_fence_shrubs: Array[Vector4] = [
			Vector4(226.0, 152.0, 14.0, 10.0),
			Vector4(240.0, 155.0, 11.0, 8.0),
			Vector4(464.0, 154.0, 15.0, 9.0),
			Vector4(484.0, 152.0, 16.0, 10.0),
			Vector4(544.0, 155.0, 13.0, 8.0),
		]
		_stamp_pixel_canopy_cluster(img, bg_fence_shrubs, c_out, bg_dark, bg_mid, bg_lit, Vector2(-0.35, -0.80))

		# Único coqueiro costeiro na direita, plantado ATRÁS da cerca de bambu e levemente inclinado
		_stamp_leaning_coconut_palm(
			img,
			Vector2(532.0, 163.0),
			Vector2(514.0, 92.0),
			c_out,
			bark_dark,
			bark_lit,
			bg_dark,
			bg_mid,
			bg_lit,
			mode_key == "truth"
		)
	else:
		# =====================================================================
		# PLANO 2 (PRIMEIRO PLANO, z_index = 1):
		# Esquerda: 1 grande acácia/mangueira provincial + arbustos baixos irregulares na base.
		# Direita: SEM árvore grande (quebra total do espelhamento) — apenas arbustos costeiros baixos.
		# =====================================================================
		_stamp_acacia_trunk(img, c_out, bark_dark, bark_mid, bark_lit)

		if mode_key != "truth":
			var fg_acacia_crown: Array[Vector4] = [
				Vector4(26.0, 82.0, 28.0, 20.0),
				Vector4(4.0, 94.0, 24.0, 19.0),
				Vector4(52.0, 92.0, 25.0, 18.0),
				Vector4(-2.0, 112.0, 22.0, 17.0),
				Vector4(28.0, 106.0, 30.0, 19.0),
				Vector4(60.0, 108.0, 22.0, 16.0),
				Vector4(14.0, 122.0, 24.0, 14.0),
				Vector4(46.0, 120.0, 22.0, 13.0),
			]
			_stamp_pixel_canopy_cluster(img, fg_acacia_crown, c_out, fg_dark, fg_mid, fg_lit, Vector2(0.62, -0.68))
		else:
			# Copa rala/chamuscada na camada oculta da verdade
			var truth_crown: Array[Vector4] = [
				Vector4(24.0, 94.0, 20.0, 13.0),
				Vector4(50.0, 104.0, 16.0, 11.0),
				Vector4(8.0, 108.0, 15.0, 11.0),
			]
			_stamp_pixel_canopy_cluster(img, truth_crown, c_out, fg_dark, fg_mid, fg_lit, Vector2(0.5, -0.7))

		# Arbustos baixos irregulares integrando a base do tronco esquerdo ao chão
		var left_base_shrubs: Array[Vector4] = [
			Vector4(8.0, 163.0, 16.0, 11.0),
			Vector4(24.0, 167.0, 14.0, 8.0),
			Vector4(52.0, 160.0, 18.0, 13.0),
			Vector4(72.0, 158.0, 17.0, 14.0),
			Vector4(92.0, 163.0, 15.0, 11.0),
			Vector4(108.0, 167.0, 11.0, 8.0),
		]
		_stamp_pixel_canopy_cluster(img, left_base_shrubs, c_out, fg_dark, fg_mid, fg_lit, Vector2(0.65, -0.65))

		# Borda direita aberta: apenas arbustos costeiros baixos (y = 148..175)
		var right_low_shrubs: Array[Vector4] = [
			Vector4(598.0, 165.0, 13.0, 9.0),
			Vector4(614.0, 159.0, 17.0, 14.0),
			Vector4(634.0, 155.0, 16.0, 16.0),
			Vector4(626.0, 167.0, 16.0, 8.0),
		]
		_stamp_pixel_canopy_cluster(img, right_low_shrubs, c_out, fg_dark, fg_mid, fg_lit, Vector2(-0.62, -0.68))

	var tex := ImageTexture.create_from_image(img)
	_foliage_tex_cache[cache_key] = tex
	return tex


func _get_baked_lamp_cones_texture(corrupted: bool) -> ImageTexture:
	var key := "lamp_corr" if corrupted else "lamp_warm"
	if _light_tex_cache.has(key):
		return _light_tex_cache[key] as ImageTexture

	# Mapa aditivo 640x208 com cones âmbar quentes, halos e poças de luz em dithering Bayer 4x4
	var img := Image.create_empty(640, 208, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var c_core := Color(1.0, 0.96, 0.78) if not corrupted else Color(0.90, 0.86, 1.0)
	var c_mid := Color(1.0, 0.74, 0.28) if not corrupted else Color(0.72, 0.60, 1.0)
	var c_deep := Color(0.94, 0.50, 0.14) if not corrupted else Color(0.48, 0.36, 0.88)

	var specs: Array[Dictionary] = [
		{"x": 136.0, "y": 118.0, "w_left": 30.0, "w_right": 34.0, "pool_rx": 34.0, "mult": 0.82},
		# Poste principal ilumina diretamente a calçada, o Huwag (x=440) e o Pusa (x=468)
		{"x": 424.0, "y": 118.0, "w_left": 34.0, "w_right": 56.0, "pool_rx": 52.0, "mult": 1.00},
		{"x": 568.0, "y": 118.0, "w_left": 30.0, "w_right": 28.0, "pool_rx": 30.0, "mult": 0.76},
	]

	for sp in specs:
		var lx := float(sp["x"])
		var ly := float(sp["y"])
		var wl := float(sp["w_left"])
		var wr := float(sp["w_right"])
		var pool_rx := float(sp["pool_rx"])
		var mult := float(sp["mult"])
		var pool_cx := lx + (wr - wl) * 0.28
		var x_min := maxi(0, int(floor(lx - maxf(wl, 30.0) - 8.0)))
		var x_max := mini(639, int(ceil(lx + maxf(wr, 30.0) + 12.0)))

		for py in range(92, 207):
			var by := (py & 3) * 4
			for px in range(x_min, x_max + 1):
				var intensity := 0.0
				# 1. Halo esférico quente ao redor da luminária
				var h_dist := Vector2(float(px) - lx, (float(py) - ly) * 1.12).length()
				if h_dist < 28.0:
					intensity = maxf(intensity, pow(1.0 - h_dist / 28.0, 1.75) * 0.78)

				# 2. Cone volumétrico descendo até a calçada (y = 118..204)
				if py >= int(ly) and py <= 205:
					var vt := (float(py) - ly) / (205.0 - ly)
					var cone_cx := lx + (wr - wl) * 0.24 * vt
					var half_span := lerpf(4.5, (wl + wr) * 0.5, pow(vt, 0.88))
					var cdx := absf(float(px) - cone_cx)
					if cdx < half_span:
						var edge := 1.0 - cdx / half_span
						var v_fade := (1.0 - vt * 0.42) * smoothstep(0.0, 0.08, vt)
						intensity = maxf(intensity, pow(edge, 1.35) * v_fade * 0.44)

				# 3. Poça elíptica de luz âmbar projetada no chão/meio-fio (y = 185..206)
				if py >= 184 and py <= 206:
					var pdx := (float(px) - pool_cx) / pool_rx
					var pdy := (float(py) - 197.0) / 10.5
					var pd2 := pdx * pdx + pdy * pdy
					if pd2 < 1.0:
						intensity = maxf(intensity, pow(1.0 - pd2, 1.45) * 0.42)

				intensity *= mult
				if intensity <= 0.03:
					continue

				# Quantização 16-bit com dithering Bayer 4x4 (7 degraus nítidos sem blur moderno)
				var b_thresh := (float(BAYER_4X4[by + (px & 3)]) + 0.5) / 16.0
				var scaled := intensity * 6.0
				var q_step: float = floorf(scaled) + (1.0 if (scaled - floorf(scaled)) > b_thresh else 0.0)
				var q_alpha := clampf(q_step / 6.0, 0.0, 1.0)
				if q_alpha <= 0.01:
					continue

				var p_col := c_deep.lerp(c_mid, clampf(q_alpha * 1.35, 0.0, 1.0))
				if h_dist < 5.5 or q_alpha > 0.78:
					p_col = p_col.lerp(c_core, clampf((q_alpha - 0.55) * 2.0, 0.0, 1.0))
				var prev := img.get_pixel(px, py)
				var out_a := clampf(prev.a + q_alpha * 0.72, 0.0, 0.92)
				img.set_pixel(px, py, Color(maxf(prev.r, p_col.r), maxf(prev.g, p_col.g), maxf(prev.b, p_col.b), out_a))

	var tex := ImageTexture.create_from_image(img)
	_light_tex_cache[key] = tex
	return tex


func _get_baked_window_glow_texture(corrupted: bool) -> ImageTexture:
	var key := "win_corr" if corrupted else "win_warm"
	if _light_tex_cache.has(key):
		return _light_tex_cache[key] as ImageTexture

	var img := Image.create_empty(640, 208, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var w_mid := Color(1.0, 0.72, 0.30) if not corrupted else Color(0.70, 0.58, 1.0)
	var w_core := Color(1.0, 0.92, 0.68) if not corrupted else Color(0.88, 0.82, 1.0)

	var win_specs: Array[Dictionary] = [
		{"rect": Rect2(166.0, 139.0, 40.0, 15.0), "spill_y": 182.0, "mult": 0.68},
		{"rect": Rect2(352.0, 139.0, 14.0, 14.0), "spill_y": 185.0, "mult": 0.92},
		{"rect": Rect2(404.0, 139.0, 14.0, 14.0), "spill_y": 185.0, "mult": 0.92},
	]

	for ws in win_specs:
		var r: Rect2 = ws["rect"]
		var spill_y := float(ws["spill_y"])
		var mult := float(ws["mult"])
		var cx := r.position.x + r.size.x * 0.5
		var cy := r.position.y + r.size.y * 0.5
		var x0 := maxi(0, int(floor(r.position.x - 16.0)))
		var x1 := mini(639, int(ceil(r.end.x + 16.0)))
		var y0 := maxi(0, int(floor(r.position.y - 12.0)))
		var y1 := mini(206, int(ceil(spill_y + 4.0)))

		for py in range(y0, y1 + 1):
			var by := (py & 3) * 4
			for px in range(x0, x1 + 1):
				var dx := maxf(0.0, maxf(r.position.x - float(px), float(px) - r.end.x))
				var dy := maxf(0.0, maxf(r.position.y - float(py), float(py) - r.end.y))
				var rect_d := sqrt(dx * dx + dy * dy)
				var val := 0.0
				if rect_d < 13.0:
					val = maxf(val, pow(1.0 - rect_d / 13.0, 1.6) * 0.46)
				# Luz suave vazando das janelas para a parede e a grama/calçada logo abaixo
				if float(py) >= r.end.y and float(py) <= spill_y:
					var st := (float(py) - r.end.y) / maxf(1.0, spill_y - r.end.y)
					var half_w := r.size.x * 0.5 + st * 9.0
					var sdx := absf(float(px) - cx)
					if sdx < half_w:
						val = maxf(val, (1.0 - sdx / half_w) * (1.0 - st) * 0.30)
				val *= mult
				if val <= 0.03:
					continue
				var b_thresh := (float(BAYER_4X4[by + (px & 3)]) + 0.5) / 16.0
				var sc := val * 5.0
				var qs: float = floorf(sc) + (1.0 if (sc - floorf(sc)) > b_thresh else 0.0)
				var qa := clampf(qs / 5.0, 0.0, 1.0)
				if qa <= 0.01:
					continue
				var col := w_mid.lerp(w_core, clampf(qa * 1.1, 0.0, 1.0))
				var prev := img.get_pixel(px, py)
				var near_cy := 1.0 if absf(float(py) - cy) < r.size.y else 0.85
				img.set_pixel(px, py, Color(col.r, col.g, col.b, maxf(prev.a, qa * 0.62 * near_cy)))

	var tex := ImageTexture.create_from_image(img)
	_light_tex_cache[key] = tex
	return tex


func _build_diorama_worlds() -> void:
	_unshaded_mat = CanvasItemMaterial.new()
	_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	_additive_mat = CanvasItemMaterial.new()
	_additive_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_additive_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	# =========================================================================
	# 1. PALCO PRINCIPAL ACIMA D'ÁGUA (SurfaceWorldViewport)
	# =========================================================================
	_surface_sky_canvas = DioramaSkyCanvas.new()
	_surface_sky_canvas.name = "SkyCanvas"
	_surface_sky_canvas.z_index = -10
	_surface_sky_canvas.material = _unshaded_mat
	_surface_sky_canvas.owner_screen = self
	surface_stage.add_child(_surface_sky_canvas)

	# Plano 1 de Vegetação (z_index = -5): silhueta de mata atrás das casas/cercas + coqueiro inclinado direito
	_surface_bg_foliage = DioramaFoliagePlaneCanvas.new()
	_surface_bg_foliage.name = "BackdropTreelineCanvas"
	_surface_bg_foliage.z_index = -5
	_surface_bg_foliage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_surface_bg_foliage.owner_screen = self
	_surface_bg_foliage.is_foreground = false
	_surface_bg_foliage.is_truth = false
	surface_stage.add_child(_surface_bg_foliage)

	_surface_ground_layer = TileMapLayer.new()
	_surface_ground_layer.name = "StreetCurbLayer"
	_surface_ground_layer.z_index = -4
	_surface_ground_layer.collision_enabled = false
	_surface_ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	surface_stage.add_child(_surface_ground_layer)

	# Integração orgânica do chão (tufos quebrando linhas retas + sombras de contato sob cada objeto/ator)
	_surface_ground_fx = GroundIntegrationCanvas.new()
	_surface_ground_fx.name = "GroundIntegrationCanvas"
	_surface_ground_fx.z_index = -3
	_surface_ground_fx.owner_screen = self
	_surface_ground_fx.is_truth = false
	surface_stage.add_child(_surface_ground_fx)

	_surface_forest_layer = TileMapLayer.new()
	_surface_forest_layer.name = "EdgeForestCanopy"
	_surface_forest_layer.z_index = -2
	_surface_forest_layer.collision_enabled = false
	_surface_forest_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	surface_stage.add_child(_surface_forest_layer)

	# Fios elétricos em catenária limpa ATRÁS dos telhados (z_index = -2, sem cruzar fachada da loja)
	_surface_wires = DioramaWiresCanvas.new()
	_surface_wires.name = "OverheadWires"
	_surface_wires.z_index = -2
	_surface_wires.material = _unshaded_mat
	surface_stage.add_child(_surface_wires)

	_surface_props_layer = TileMapLayer.new()
	_surface_props_layer.name = "TownHorizonProps"
	_surface_props_layer.z_index = -1
	_surface_props_layer.y_sort_enabled = true
	_surface_props_layer.collision_enabled = false
	_surface_props_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	surface_stage.add_child(_surface_props_layer)

	# Plano 2 de Vegetação (z_index = 1): acácia assimétrica à esquerda + arbustos baixos nas bases
	_surface_fg_foliage = DioramaFoliagePlaneCanvas.new()
	_surface_fg_foliage.name = "ForegroundFoliageCanvas"
	_surface_fg_foliage.z_index = 1
	_surface_fg_foliage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_surface_fg_foliage.owner_screen = self
	_surface_fg_foliage.is_foreground = true
	_surface_fg_foliage.is_truth = false
	surface_stage.add_child(_surface_fg_foliage)

	# 3 pares discretos de WatchingEye nas árvores escuras e janelas apagadas + Santelmo tímido
	var secrets_root := Node2D.new()
	secrets_root.name = "ShadowSecretsRoot"
	secrets_root.z_index = 3
	surface_stage.add_child(secrets_root)

	var eye_spots: Array[Dictionary] = [
		# Par 1 — Copa escura da acácia à esquerda
		{"pos": Vector2(28.0, 102.0), "scale": 0.72, "var": 2},
		{"pos": Vector2(54.0, 110.0), "scale": 0.68, "var": 0},
		# Par 2 — Janela escura da Sari-Sari & Janela esquerda da casa
		{"pos": Vector2(184.0, 148.0), "scale": 0.66, "var": 1},
		{"pos": Vector2(359.0, 146.0), "scale": 0.64, "var": 2},
		# Par 3 — Janela direita da casa & Arbustos escuros à direita
		{"pos": Vector2(411.0, 146.0), "scale": 0.64, "var": 2},
		{"pos": Vector2(616.0, 158.0), "scale": 0.68, "var": 3},
	]
	_hidden_eyes.clear()
	for i in range(eye_spots.size()):
		var spec := eye_spots[i]
		var eye := WatchingEye.new()
		eye.name = "HiddenShadowEye_%d" % i
		eye.position = spec["pos"] as Vector2
		var sc := float(spec["scale"])
		eye.scale = Vector2(sc, sc)
		eye.externally_tracked = true
		eye.set_variant(int(spec["var"]))
		eye.material = _unshaded_mat
		if eye.pupil_sprite:
			eye.pupil_sprite.material = _unshaded_mat
		eye.modulate = Color(0.90, 0.88, 1.0, 0.0)
		eye.visible = false
		secrets_root.add_child(eye)
		_hidden_eyes.append(eye)

	_shy_santelmo = VfxLibrary.attach_loop(secrets_root, "santelmo_flame", SANTELMO_STAGE_POS, {
		"scale": Vector2(0.75, 0.75),
		"z_index": 3,
	})
	if _shy_santelmo != null:
		_shy_santelmo.name = "ShySantelmo"
		_shy_santelmo.material = _unshaded_mat
		_shy_santelmo.visible = false

	# Entidades vivas principais sob o poste (Huwag + Pusa)
	var entities_root := Node2D.new()
	entities_root.name = "StageEntities"
	entities_root.z_index = 4
	entities_root.y_sort_enabled = true
	surface_stage.add_child(entities_root)

	_huwag_actor = AnimatedSprite2D.new()
	_huwag_actor.name = "HuwagActor"
	_huwag_actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_huwag_actor.sprite_frames = HUWAG_CASUAL_FRAMES
	_huwag_actor.offset = Vector2(0.0, -15.0)
	_huwag_actor.position = HUWAG_STAGE_POS
	_huwag_actor.play("idle_down")
	entities_root.add_child(_huwag_actor)

	_pusa_actor = AnimatedSprite2D.new()
	_pusa_actor.name = "PusaActor"
	_pusa_actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pusa_actor.sprite_frames = RetroLevelHelpers.build_pusa_cat_frames(false)
	_pusa_actor.offset = Vector2(0.0, -8.0)
	_pusa_actor.position = PUSA_STAGE_POS
	_pusa_actor.play("idle")
	entities_root.add_child(_pusa_actor)

	# Cones de luz aditivos e halos nos postes/janelas
	_light_halos_canvas = LightHalosCanvas.new()
	_light_halos_canvas.name = "LightHalosCanvas"
	_light_halos_canvas.z_index = 5
	_light_halos_canvas.material = _additive_mat
	_light_halos_canvas.owner_screen = self
	surface_stage.add_child(_light_halos_canvas)

	# Olhos brilhantes de Pusa no escuro + LED/ondas curtas do rádio BFP no Huwag
	_actor_micro_fx_canvas = ActorMicroFXCanvas.new()
	_actor_micro_fx_canvas.name = "ActorMicroFXCanvas"
	_actor_micro_fx_canvas.z_index = 6
	_actor_micro_fx_canvas.material = _unshaded_mat
	_actor_micro_fx_canvas.owner_screen = self
	surface_stage.add_child(_actor_micro_fx_canvas)

	# Faíscas do curto-circuito no poste BFP
	_lamp_sparks = CPUParticles2D.new()
	_lamp_sparks.name = "LampSparks"
	_lamp_sparks.z_index = 7
	_lamp_sparks.material = _unshaded_mat
	_lamp_sparks.position = LAMP_HEAD_POS
	_lamp_sparks.emitting = false
	_lamp_sparks.one_shot = true
	_lamp_sparks.amount = 18
	_lamp_sparks.lifetime = 0.52
	_lamp_sparks.explosiveness = 0.92
	_lamp_sparks.direction = Vector2(0.0, 1.0)
	_lamp_sparks.spread = 120.0
	_lamp_sparks.gravity = Vector2(0.0, 210.0)
	_lamp_sparks.initial_velocity_min = 28.0
	_lamp_sparks.initial_velocity_max = 82.0
	_lamp_sparks.scale_amount_min = 1.5
	_lamp_sparks.scale_amount_max = 2.0
	_lamp_sparks.color = Color(1.0, 0.88, 0.44, 0.98)
	surface_stage.add_child(_lamp_sparks)

	# Iluminação 2D real nos 3 postes + janelas
	_stage_modulate = CanvasModulate.new()
	_stage_modulate.name = "StageModulate"
	_stage_modulate.color = Color(0.46, 0.49, 0.64, 1.0)
	surface_stage.add_child(_stage_modulate)

	var lights_root := Node2D.new()
	lights_root.name = "LightsLayer"
	surface_stage.add_child(lights_root)

	_left_lamp_light = RetroLevelHelpers.create_point_light(
		Vector2(136.0, 160.0),
		Color(1.0, 0.74, 0.32, 1.0),
		1.28,
		1.75,
		128
	)
	_left_lamp_light.name = "LeftLampLight"
	lights_root.add_child(_left_lamp_light)

	_street_lamp_light = RetroLevelHelpers.create_point_light(
		Vector2(LAMP_POLE_X + 14.0, 164.0),
		Color(1.0, 0.76, 0.36, 1.0),
		1.68,
		2.15,
		128
	)
	_street_lamp_light.name = "StreetLampLight"
	lights_root.add_child(_street_lamp_light)

	_right_lamp_light = RetroLevelHelpers.create_point_light(
		Vector2(568.0, 160.0),
		Color(1.0, 0.72, 0.30, 1.0),
		1.15,
		1.62,
		128
	)
	_right_lamp_light.name = "RightLampLight"
	lights_root.add_child(_right_lamp_light)

	_sari_window_light = RetroLevelHelpers.create_point_light(
		Vector2(186.0, 152.0),
		Color(1.0, 0.70, 0.30, 1.0),
		0.88,
		1.28,
		128
	)
	_sari_window_light.name = "SariWindowLight"
	lights_root.add_child(_sari_window_light)

	_house_window_light = RetroLevelHelpers.create_point_light(
		Vector2(359.0, 150.0),
		Color(1.0, 0.76, 0.38, 1.0),
		0.84,
		1.18,
		128
	)
	_house_window_light.name = "HouseWindowLight"
	lights_root.add_child(_house_window_light)

	_house_window_right_light = RetroLevelHelpers.create_point_light(
		Vector2(411.0, 150.0),
		Color(1.0, 0.76, 0.38, 1.0),
		0.84,
		1.18,
		128
	)
	_house_window_right_light.name = "HouseWindowRightLight"
	lights_root.add_child(_house_window_right_light)

	_shy_santelmo_light = RetroLevelHelpers.create_point_light(
		SANTELMO_STAGE_POS + Vector2(0.0, -8.0),
		Color(1.0, 0.64, 0.24, 1.0),
		0.0,
		1.15,
		128
	)
	_shy_santelmo_light.name = "ShySantelmoLight"
	lights_root.add_child(_shy_santelmo_light)

	# =========================================================================
	# 2. CAMADA OCULTA DA VERDADE (TruthWorldViewport — Espelho que "Mente")
	# =========================================================================
	_truth_canvas = TruthBackdropCanvas.new()
	_truth_canvas.name = "TruthCanvas"
	_truth_canvas.z_index = -10
	_truth_canvas.material = _unshaded_mat
	_truth_canvas.owner_screen = self
	truth_stage.add_child(_truth_canvas)

	_truth_bg_foliage = DioramaFoliagePlaneCanvas.new()
	_truth_bg_foliage.name = "TruthBackdropTreeline"
	_truth_bg_foliage.z_index = -5
	_truth_bg_foliage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_truth_bg_foliage.owner_screen = self
	_truth_bg_foliage.is_foreground = false
	_truth_bg_foliage.is_truth = true
	truth_stage.add_child(_truth_bg_foliage)

	_truth_ground_layer = TileMapLayer.new()
	_truth_ground_layer.name = "TruthCurbLayer"
	_truth_ground_layer.z_index = -4
	_truth_ground_layer.collision_enabled = false
	_truth_ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	truth_stage.add_child(_truth_ground_layer)

	_truth_ground_fx = GroundIntegrationCanvas.new()
	_truth_ground_fx.name = "TruthGroundIntegration"
	_truth_ground_fx.z_index = -3
	_truth_ground_fx.owner_screen = self
	_truth_ground_fx.is_truth = true
	truth_stage.add_child(_truth_ground_fx)

	_truth_forest_layer = TileMapLayer.new()
	_truth_forest_layer.name = "TruthForestCanopy"
	_truth_forest_layer.z_index = -2
	_truth_forest_layer.collision_enabled = false
	_truth_forest_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	truth_stage.add_child(_truth_forest_layer)

	_truth_props_layer = TileMapLayer.new()
	_truth_props_layer.name = "TruthRuinsLayer"
	_truth_props_layer.z_index = -1
	_truth_props_layer.collision_enabled = false
	_truth_props_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	truth_stage.add_child(_truth_props_layer)

	_truth_fg_foliage = DioramaFoliagePlaneCanvas.new()
	_truth_fg_foliage.name = "TruthForegroundFoliage"
	_truth_fg_foliage.z_index = 1
	_truth_fg_foliage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_truth_fg_foliage.owner_screen = self
	_truth_fg_foliage.is_foreground = true
	_truth_fg_foliage.is_truth = true
	truth_stage.add_child(_truth_fg_foliage)

	_truth_flames_root = Node2D.new()
	_truth_flames_root.name = "TruthFlamesRoot"
	_truth_flames_root.z_index = 2
	truth_stage.add_child(_truth_flames_root)

	# Chamas atrás da igreja (x=250..298) e foco sombrio lateral revelados na máscara radial
	for fx_spec in [
		{"eff": "campfire_ember", "pos": Vector2(262.0, 174.0), "sc": 1.05},
		{"eff": "campfire_ember", "pos": Vector2(288.0, 176.0), "sc": 0.96},
		{"eff": "shadow_flames", "pos": Vector2(186.0, 188.0), "sc": 0.85},
		{"eff": "shadow_flames", "pos": Vector2(382.0, 186.0), "sc": 0.82},
		{"eff": "campfire_ember", "pos": Vector2(516.0, 192.0), "sc": 0.88},
	]:
		var anim := VfxLibrary.attach_loop(_truth_flames_root, str(fx_spec["eff"]), fx_spec["pos"] as Vector2, {
			"scale": Vector2(float(fx_spec["sc"]), float(fx_spec["sc"])),
			"z_index": 2,
		})
		if anim != null:
			anim.material = _unshaded_mat

	# Reflexo oculto de Huwag em farda BFP + tom cadavérico/distorcido
	_truth_huwag = AnimatedSprite2D.new()
	_truth_huwag.name = "TruthHuwagBFP"
	_truth_huwag.z_index = 4
	_truth_huwag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_truth_huwag.sprite_frames = HUWAG_BFP_FRAMES
	_truth_huwag.offset = Vector2(0.0, -15.0)
	_truth_huwag.position = HUWAG_STAGE_POS
	_truth_huwag.modulate = Color(0.86, 0.80, 1.0, 1.0)
	_truth_huwag.play("idle_down")
	truth_stage.add_child(_truth_huwag)

	# Olhos abissais submersos olhando de dentro da poça para o cursor
	var sub_eye_spots: Array[Dictionary] = [
		{"pos": Vector2(126.0, 244.0), "sc": 0.90, "var": 1},
		{"pos": Vector2(236.0, 262.0), "sc": 0.96, "var": 0},
		{"pos": Vector2(334.0, 238.0), "sc": 0.84, "var": 2},
		{"pos": Vector2(498.0, 256.0), "sc": 0.92, "var": 1},
		{"pos": Vector2(574.0, 238.0), "sc": 0.80, "var": 3},
	]
	_truth_submerged_eyes.clear()
	for i in range(sub_eye_spots.size()):
		var se := sub_eye_spots[i]
		var eye := WatchingEye.new()
		eye.name = "SubmergedTruthEye_%d" % i
		eye.position = se["pos"] as Vector2
		var sc := float(se["sc"])
		eye.scale = Vector2(sc, sc)
		eye.externally_tracked = true
		eye.set_variant(int(se["var"]))
		eye.material = _unshaded_mat
		if eye.pupil_sprite:
			eye.pupil_sprite.material = _unshaded_mat
		eye.modulate = Color(0.86, 0.82, 1.0, 0.92)
		truth_stage.add_child(eye)
		_truth_submerged_eyes.append(eye)

	_truth_modulate = CanvasModulate.new()
	_truth_modulate.name = "TruthModulate"
	_truth_modulate.color = Color(0.60, 0.50, 0.76, 1.0)
	truth_stage.add_child(_truth_modulate)

	_populate_diorama_tiles()


func _populate_diorama_tiles() -> void:
	var t_cat := V2TileCatalog.TOWN_TILES
	var f_cat := V2TileCatalog.FOREST_TILES
	var is_raw_act3: bool = (_cover_act >= 3 and not _cover_post_ending)
	var surf_ts: TileSet = TOWN_ACT3_TS if is_raw_act3 else (TOWN_DISTORTED_TS if _cover_corrupted else TOWN_NORMAL_TS)
	var surf_forest_ts: TileSet = FOREST_ACT3_TS if is_raw_act3 else (FOREST_DISTORTED_TS if _cover_corrupted else FOREST_NORMAL_TS)
	_surface_ground_layer.tile_set = surf_ts
	_surface_props_layer.tile_set = surf_ts
	_surface_forest_layer.tile_set = surf_forest_ts
	_truth_ground_layer.tile_set = TOWN_DISTORTED_TS
	_truth_props_layer.tile_set = TOWN_DISTORTED_TS
	_truth_forest_layer.tile_set = FOREST_DISTORTED_TS

	var ground_layers: Array[TileMapLayer] = [_surface_ground_layer, _truth_ground_layer]
	for gl in ground_layers:
		gl.clear()
		for tx in range(-2, 42):
			gl.set_cell(Vector2i(tx, 10), 0, t_cat["grass_a"] if tx % 2 == 0 else t_cat["grass_b"])
			gl.set_cell(Vector2i(tx, 11), 0, t_cat["plaza_slab"] if (tx >= 8 and tx <= 35) else t_cat["dirt_a"])
			gl.set_cell(Vector2i(tx, 12), 0, t_cat["curb_top"])
			for wy in range(13, 24):
				gl.set_cell(Vector2i(tx, wy), 0, t_cat["asphalt"])

	# Vegetação agora vem de BackdropTreelineCanvas (-5) + ForegroundFoliageCanvas (1)
	# (zero espelhamento artificial, zero sobreposição coqueiro/pinheiro, paleta 100% coesa com os prédios!)
	for fl in [_surface_forest_layer, _truth_forest_layer]:
		fl.clear()

	var prop_layers: Array[TileMapLayer] = [_surface_props_layer, _truth_props_layer]
	for pl in prop_layers:
		pl.clear()
		var is_truth: bool = (pl == _truth_props_layer)
		var lamp_key := "lamppost_dark" if (is_raw_act3 or is_truth) else "lamppost_lit"

		# Poste oeste aceso (x=8 -> 136 px)
		V2TileCatalog.stamp_rect(pl, Vector2i(8, 7), t_cat[lamp_key], Vector2i(1, 5))

		# Sari-Sari Store à esquerda (x=9..13, y=7..10)
		V2TileCatalog.stamp_rect(pl, Vector2i(9, 7), t_cat["sari_sari_store"], Vector2i(5, 4))

		# Cerca de bambu e banco na abertura central (x=14..20)
		V2TileCatalog.fill_rect(pl, Rect2i(14, 10, 7, 1), t_cat["fence_bamboo_h"])
		V2TileCatalog.stamp_rect(pl, Vector2i(16, 11), t_cat["plaza_bench"], Vector2i(2, 1))

		# Casa provincial de Huwag (x=21..26, y=6..10)
		V2TileCatalog.stamp_rect(pl, Vector2i(21, 6), t_cat["house_concrete_rust"], Vector2i(6, 5))

		# Poste BFP principal sobre o meio-fio (x=26 -> 424 px)
		V2TileCatalog.stamp_rect(pl, Vector2i(26, 7), t_cat[lamp_key], Vector2i(1, 5))

		# Cerca direita, triciclo e poste leste aceso (x=35 -> 568 px; coqueiro inclinado está no plano de fundo!)
		V2TileCatalog.fill_rect(pl, Rect2i(28, 10, 6, 1), t_cat["fence_bamboo_h"])
		if not is_truth:
			V2TileCatalog.stamp_rect(pl, Vector2i(30, 10), t_cat["tricycle"], Vector2i(3, 2))
		V2TileCatalog.stamp_rect(pl, Vector2i(35, 7), t_cat[lamp_key], Vector2i(1, 5))


func _is_any_modal_open() -> bool:
	return options_modal.visible or credits_modal.visible or (save_load_panel != null and save_load_panel.visible)


func _detect_saved_cover_state() -> Dictionary:
	var result := {
		"has_save": false,
		"period": "dusk",
		"act": 1,
		"corrupted": false,
		"post_ending": false,
		"outfit": "casual",
	}
	var has_save: bool = GameState.has_any_save() if GameState.has_method("has_any_save") else GameState.has_save_file()
	if not has_save:
		return result

	result["has_save"] = true
	var default_mins: int = int(GameState.day_start_minutes) if "day_start_minutes" in GameState else 390
	var s: Dictionary = GameState.get_save_summary()
	var ato := clampi(int(s.get("ato", 1)), 1, 3)
	var corrupted := bool(s.get("corrupted", false))
	var post_ending := false
	var outfit := "casual"
	var saved_mins: int = int(s.get("clock_minutes", 0))
	if saved_mins <= 0:
		saved_mins = 960 if bool(s.get("is_afternoon", false)) else default_mins

	var raw_dict := _read_latest_save_raw_dict()
	if not raw_dict.is_empty():
		var sw: Dictionary = raw_dict.get("switches", {})
		var vars: Dictionary = raw_dict.get("variables", {})
		var p_mode: int = int(raw_dict.get("perception_mode", 0))
		outfit = "bfp" if str(raw_dict.get("equipped_outfit", "casual")).to_lower() in ["bfp", "bombeiro"] else "casual"
		if raw_dict.has("clock_minutes"):
			saved_mins = clampi(int(raw_dict.get("clock_minutes", saved_mins)), 0, 1439)
		elif raw_dict.has("is_afternoon"):
			saved_mins = 960 if bool(raw_dict.get("is_afternoon", false)) else default_mins

		if bool(sw.get("026_Jogo_finalizado", false)):
			post_ending = true
		if p_mode == GameState.PerceptionMode.UNFILTERED_ACT3 or bool(sw.get("022_Ato3_iniciado", false)):
			ato = 3
		elif ato < 3:
			var high_dose := bool(sw.get("006b_Dose_maior_pilulas", false)) or bool(sw.get("006b_Mayor_Dose_Tomada", false))
			var nurse_rev := bool(sw.get("006d_Enfermeira_reverteu_dose", false))
			if (high_dose and not nurse_rev) or int(vars.get("Intoxicacao", 0)) >= 2:
				corrupted = true

	var period := "morning"
	if post_ending:
		period = "dawn"
	elif GameState.has_method("get_day_period"):
		period = str(GameState.get_day_period(saved_mins))
	elif saved_mins >= 720 and saved_mins < 1080:
		period = "afternoon"
	elif saved_mins < 360 or saved_mins >= 1080:
		period = "night"

	result["period"] = period
	result["act"] = ato
	result["corrupted"] = corrupted and ato < 3 and not post_ending
	result["post_ending"] = post_ending
	result["outfit"] = "bfp" if (ato == 3 and not post_ending) else outfit
	return result


func _read_latest_save_raw_dict() -> Dictionary:
	var candidate_paths: Array[String] = []
	if "SAVE_PATH" in GameState and FileAccess.file_exists(GameState.SAVE_PATH):
		candidate_paths.append(str(GameState.SAVE_PATH))
	if GameState.has_method("get_latest_save_slot") and GameState.has_method("_get_slot_json_path"):
		var latest_slot: int = int(GameState.get_latest_save_slot())
		if latest_slot > 0:
			var slot_path: String = str(GameState.call("_get_slot_json_path", latest_slot))
			if FileAccess.file_exists(slot_path):
				candidate_paths.push_front(slot_path)
	for path in candidate_paths:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			return parsed as Dictionary
	return {}


func apply_cover_state_preview(period: String, act: int = 1, corrupted: bool = false, post_ending: bool = false) -> void:
	var valid_periods := ["dusk", "morning", "afternoon", "night", "dawn"]
	_cover_period = period if period in valid_periods else "dusk"
	_cover_act = clampi(act, 1, 3)
	_cover_post_ending = post_ending
	if _cover_post_ending:
		_cover_period = "dawn"
		_cover_corrupted = false
	else:
		_cover_corrupted = corrupted and _cover_act < 3
	_psyche_pulse = 0.0
	_wind_gust = 0.0
	_lamp_blackout_timer = 0.0
	_lamp_blackout_strength = 0.0
	_idle_seconds = 0.0
	_idle_dissociation = 0.0
	_manual_vhs_scrub = 0.0
	_manual_vhs_hold_timer = 0.0
	_pusa_react_timer = 0.0
	_pusa_look_water_timer = 0.0
	_huwag_glance_timer = 0.0
	_huwag_radio_timer = 0.0
	var local_m := get_local_mouse_position()
	if local_m.is_finite() and Rect2(-64.0, -64.0, VIEWPORT_BASE.x + 128.0, VIEWPORT_BASE.y + 128.0).has_point(local_m):
		_mouse_pos = local_m
	else:
		_mouse_pos = VIEWPORT_BASE * 0.5
	if _lamp_sparks != null:
		_lamp_sparks.emitting = false
	if water_ripples_layer != null:
		for child in water_ripples_layer.get_children():
			child.queue_free()
	_init_ripple_slots()
	_apply_actors_and_tiles_for_state()
	_init_ambient_elements()
	_apply_harmonized_bar_style()
	_sync_title_soundtrack()
	_sync_shader_and_stage()
	_queue_stage_redraws()


func apply_cover_act_preview(act: int, corrupted: bool = false) -> void:
	apply_cover_state_preview(_cover_period, act, corrupted, false)


func _apply_actors_and_tiles_for_state() -> void:
	_populate_diorama_tiles()
	if _huwag_actor != null:
		var use_bfp := (_saved_outfit == "bfp") or (_cover_act >= 3 and not _cover_post_ending)
		_huwag_actor.sprite_frames = HUWAG_BFP_FRAMES if use_bfp else HUWAG_CASUAL_FRAMES
		_huwag_actor.play("idle_down")
	if _pusa_actor != null:
		_pusa_actor.sprite_frames = RetroLevelHelpers.build_pusa_cat_frames(_cover_corrupted)
		_pusa_actor.visible = (_cover_act < 3 or _cover_post_ending)
		_pusa_actor.play("idle")
	if _truth_flames_root != null:
		_truth_flames_root.visible = (_cover_act < 3 and not _cover_post_ending)
	for se in _truth_submerged_eyes:
		if is_instance_valid(se):
			se.visible = (_cover_act < 3 and not _cover_post_ending)


func _init_ambient_elements() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 941122 + _cover_act * 131 + _cover_period.hash() % 997 + (43 if _cover_corrupted else 0)

	_clouds.clear()
	_birds.clear()
	_stars.clear()
	_smoke_wisps.clear()
	_shore_mist_ribbons.clear()
	_fireflies.clear()
	_dust_motes.clear()

	var cloud_count := 4 if _cover_period in ["night", "dusk"] else 5
	for _i in range(cloud_count):
		_clouds.append({
			"x": rng.randf_range(-20.0, 640.0),
			"y": rng.randf_range(18.0, 96.0),
			"w": rng.randi_range(28, 52),
			"speed": rng.randf_range(2.8, 6.2),
		})

	if _cover_period in ["dusk", "night"]:
		var star_total := 16 if _cover_period == "dusk" else 26
		for _i in range(star_total):
			_stars.append({
				"pos": Vector2(roundf(rng.randf_range(16.0, 624.0)), roundf(rng.randf_range(8.0, 98.0))),
				"phase": rng.randf_range(0.0, TAU),
				"speed": rng.randf_range(1.4, 3.4),
			})

	if _cover_period in ["morning", "afternoon", "dawn"] and (_cover_act < 3 or _cover_post_ending):
		var bird_total := 4 if _cover_post_ending else 3
		for i in range(bird_total):
			_birds.append({
				"x": rng.randf_range(40.0, 600.0),
				"y": rng.randf_range(24.0, 92.0),
				"vx": rng.randf_range(13.0, 21.0) * (-1.0 if i % 2 == 1 else 1.0),
				"phase": rng.randf_range(0.0, TAU),
			})

	# Fumaça distante e sutil subindo atrás da silhueta da igreja (ausente no Ato 3 cru e no Pós-Final)
	if _cover_act < 3 and not _cover_post_ending:
		var wisp_count := 20 if _cover_corrupted else 18
		for i in range(wisp_count):
			_smoke_wisps.append({
				"t": float(i) / float(wisp_count),
				"life": rng.randf_range(5.4, 7.2),
				"drift_x": rng.randf_range(10.0, 20.0),
				"spawn_dx": rng.randf_range(-4.5, 4.5),
				"phase": rng.randf_range(0.0, TAU),
			})

	# Fitas baixas de névoa costeira deslizando rente à divisão da água (y = 198..226)
	var ribbon_count := 5 if (_cover_act >= 3 and not _cover_post_ending) else 9
	for i in range(ribbon_count):
		_shore_mist_ribbons.append({
			"x": rng.randf_range(-60.0, 640.0),
			"y": rng.randf_range(198.0, 224.0),
			"w": rng.randf_range(58.0, 118.0),
			"h": float(rng.randi_range(3, 6)),
			"speed": rng.randf_range(6.5, 13.5) * (1.0 if i % 3 != 0 else -0.65),
			"phase": rng.randf_range(0.0, TAU),
		})

	if (_cover_period in ["dusk", "night", "dawn"]) and (_cover_act < 3 or _cover_post_ending):
		for _i in range(10):
			_fireflies.append({
				"base": Vector2(rng.randf_range(24.0, 616.0), rng.randf_range(132.0, 204.0)),
				"amp": Vector2(rng.randf_range(5.0, 12.0), rng.randf_range(3.0, 7.0)),
				"speed": rng.randf_range(0.65, 1.35),
				"phase": rng.randf_range(0.0, TAU),
			})

	for _i in range(16):
		_dust_motes.append({
			"base": Vector2(rng.randf_range(24.0, 616.0), rng.randf_range(76.0, 286.0)),
			"amp": Vector2(rng.randf_range(5.0, 13.0), rng.randf_range(3.0, 8.0)),
			"speed": rng.randf_range(0.45, 1.0),
			"phase": rng.randf_range(0.0, TAU),
			"disp": Vector2.ZERO,
			"vel": Vector2.ZERO,
			"is_ash": (_cover_act >= 3 and not _cover_post_ending),
		})


func _sync_title_soundtrack() -> void:
	if not has_node("/root/AudioManager"):
		return
	var am = get_node("/root/AudioManager")
	var base_lpf := 13500.0

	if _cover_post_ending:
		am.play_bgm("day_theme", -9.5)
		am.play_ambience("morning_ambience", -15.5)
		base_lpf = 14000.0
	elif _cover_act >= 3:
		am.stop_bgm()
		am.play_ambience("act3_ambience", -13.5)
		base_lpf = 7800.0
	elif _cover_corrupted:
		am.play_bgm("corrupted_tension", -8.8)
		am.play_ambience("corrupted_ambience", -13.5)
		base_lpf = 1350.0
	elif _cover_period in ["morning", "afternoon"]:
		am.play_bgm("day_theme", -10.0)
		am.play_ambience("afternoon_ambience" if _cover_period == "afternoon" else "morning_ambience", -15.0)
		base_lpf = 10500.0
	else:
		am.play_bgm("title_theme", -9.2)
		am.play_ambience("night_ambience", -14.0)
		base_lpf = 12800.0

	if am.has_method("set_music_lowpass_cutoff"):
		am.set_music_lowpass_cutoff(base_lpf, 0.45)
		_last_applied_lpf_hz = base_lpf


func _update_dynamic_audio_lowpass() -> void:
	if not has_node("/root/AudioManager") or _cover_act >= 3:
		return
	var am = get_node("/root/AudioManager")
	if not am.has_method("set_music_lowpass_cutoff"):
		return
	var base_hz := 14000.0 if _cover_post_ending else (1350.0 if _cover_corrupted else (10500.0 if _cover_period in ["morning", "afternoon"] else 12800.0))
	var muffling := maxf(_manual_vhs_scrub, _idle_dissociation * 0.86)
	var target_hz := lerpf(base_hz, 920.0, clampf(muffling, 0.0, 1.0))
	if absf(target_hz - _last_applied_lpf_hz) > 120.0:
		_last_applied_lpf_hz = target_hz
		am.set_music_lowpass_cutoff(target_hz, 0.12)


func _register_user_activity(soft_reset: bool = true) -> void:
	_idle_seconds = 0.0
	if soft_reset and _idle_dissociation > 0.15:
		_psyche_pulse = maxf(_psyche_pulse, 0.16)


func _spawn_water_ripple(screen_pt: Vector2, strength: float = 0.92, spawn_vfx: bool = false) -> void:
	var clamped_y := clampf(screen_pt.y, WATERLINE_Y + 4.0, 290.0)
	var uv := Vector2(clampf(screen_pt.x / VIEWPORT_BASE.x, 0.02, 0.98), clamped_y / VIEWPORT_BASE.y)

	var best_idx := 0
	var oldest_age := -1.0
	for i in range(_ripples.size()):
		var age_i := float(_ripples[i]["age"])
		if age_i > oldest_age:
			oldest_age = age_i
			best_idx = i

	_ripples[best_idx] = {
		"uv": uv,
		"age": 0.0,
		"strength": clampf(strength, 0.15, 1.0),
	}

	if spawn_vfx and water_ripples_layer != null:
		var vfx_mod := Color(0.64, 0.80, 0.96, 0.48)
		if _cover_corrupted:
			vfx_mod = Color(0.76, 0.66, 0.98, 0.56)
		elif _cover_act >= 3 and not _cover_post_ending:
			vfx_mod = Color(0.58, 0.60, 0.65, 0.40)
		VfxLibrary.spawn_burst(water_ripples_layer, "water_ripples", Vector2(roundf(screen_pt.x), roundf(clamped_y)), {
			"parent": water_ripples_layer,
			"scale": Vector2(0.75, 0.50),
			"modulate": vfx_mod,
			"duration": 0.62,
			"z_index": 5,
		})


func _compute_blackout_curve(rem_timer: float) -> float:
	if rem_timer <= 0.0:
		return 0.0
	# Fase de escuridão total antes do religamento piscando
	if rem_timer > BLACKOUT_REIGNITE_WINDOW:
		return 1.0
	# Religamento piscando em 3 pulsos de reator fluorescente
	var p := 1.0 - (rem_timer / BLACKOUT_REIGNITE_WINDOW) # 0 -> 1
	if p < 0.22:
		return 0.18 # primeiro flash breve de retorno
	elif p < 0.44:
		return 0.95 # cai no escuro de novo
	elif p < 0.64:
		return 0.12 # segundo flash
	elif p < 0.80:
		return 0.72 # último tropeço do reator
	return clampf((1.0 - p) / 0.20 * 0.25, 0.0, 0.25)


func _process(delta: float) -> void:
	_anim_time += delta
	var modal_open := _is_any_modal_open()

	if not modal_open:
		var q_down := Input.is_key_pressed(KEY_Q)
		var e_down := Input.is_key_pressed(KEY_E)
		if e_down:
			_register_user_activity(false)
			_manual_vhs_scrub = clampf(_manual_vhs_scrub + delta * 0.95, 0.0, 1.0)
			_manual_vhs_hold_timer = 0.65
		elif q_down:
			_register_user_activity(false)
			_manual_vhs_scrub = clampf(_manual_vhs_scrub - delta * 1.25, 0.0, 1.0)
			_manual_vhs_hold_timer = 0.35

	if _manual_vhs_hold_timer > 0.0:
		_manual_vhs_hold_timer = maxf(0.0, _manual_vhs_hold_timer - delta)
	else:
		_manual_vhs_scrub = move_toward(_manual_vhs_scrub, 0.0, delta * 0.55)

	# Segredo de ociosidade (~12s): corrompe/treme APENAS o reflexo na água
	var can_dissociate := (not modal_open) and (_cover_act < 3) and (not _cover_post_ending)
	if can_dissociate and _manual_vhs_hold_timer <= 0.0:
		_idle_seconds += delta
		if _idle_seconds >= IDLE_DISSOCIATION_DELAY:
			_idle_dissociation = move_toward(_idle_dissociation, 1.0, delta * 0.24)
			_heartbeat_cd -= delta
			if _heartbeat_cd <= 0.0 and _idle_dissociation > 0.38:
				_heartbeat_cd = 2.75
				_play_sfx_subtle("heartbeat_muffled", -16.5, 0.92)
		else:
			_idle_dissociation = move_toward(_idle_dissociation, 0.0, delta * 5.2)
	else:
		_idle_dissociation = move_toward(_idle_dissociation, 0.0, delta * 5.2)

	# Paralaxe pixel-snapped sutil no palco
	var target_norm := Vector2.ZERO
	if not modal_open:
		target_norm = ((_mouse_pos - VIEWPORT_BASE * 0.5) / (VIEWPORT_BASE * 0.5)).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	_parallax_norm = _parallax_norm.lerp(target_norm, clampf(delta * 5.0, 0.0, 1.0))
	_stage_shift = Vector2(roundf(-_parallax_norm.x * 4.0), roundf(-_parallax_norm.y * 2.0))
	if surface_stage:
		surface_stage.position = _stage_shift
	if truth_stage:
		truth_stage.position = _stage_shift
	if mist_overlay:
		mist_overlay.position.x = roundf(-_parallax_norm.x * 2.0)

	_update_diorama_simulation(delta, modal_open)
	_sync_shader_and_stage()
	_update_dynamic_audio_lowpass()
	_queue_stage_redraws()
	_sync_hand_cursor_position()


func _update_diorama_simulation(delta: float, modal_open: bool) -> void:
	_psyche_pulse = maxf(0.0, _psyche_pulse - delta * 0.90)
	_wind_gust = maxf(0.0, _wind_gust - delta * 0.75)
	_focus_warmth_curr = lerpf(_focus_warmth_curr, _focus_warmth_target, clampf(delta * 4.5, 0.0, 1.0))

	for rp in _ripples:
		var age := float(rp["age"])
		if age < 2.9:
			rp["age"] = age + delta

	# Apagão nos postes com curva realista de religamento piscando
	if _lamp_blackout_timer > 0.0:
		_lamp_blackout_timer = maxf(0.0, _lamp_blackout_timer - delta)
		_lamp_blackout_strength = _compute_blackout_curve(_lamp_blackout_timer)
	else:
		_lamp_blackout_strength = move_toward(_lamp_blackout_strength, 0.0, delta * 6.0)

	# Reação de Pusa (miado + olhar para a água)
	if _pusa_look_water_timer > 0.0:
		_pusa_look_water_timer = maxf(0.0, _pusa_look_water_timer - delta)

	if _pusa_react_timer > 0.0:
		_pusa_react_timer = maxf(0.0, _pusa_react_timer - delta)
		var hop := sin((1.0 - _pusa_react_timer / 0.55) * PI)
		if _pusa_actor:
			_pusa_actor.position = PUSA_STAGE_POS + Vector2(0.0, roundf(-hop * 3.0))
			_pusa_actor.scale = Vector2(1.0 + hop * 0.08, 1.0 - hop * 0.05)
	elif _pusa_actor:
		_pusa_actor.position = PUSA_STAGE_POS + Vector2(0.0, 1.0 if _pusa_look_water_timer > 0.0 else 0.0)
		_pusa_actor.scale = Vector2.ONE

	# Reação de Huwag (olhar para Pusa ou checar rádio BFP)
	if _huwag_radio_timer > 0.0:
		_huwag_radio_timer = maxf(0.0, _huwag_radio_timer - delta)
	if _huwag_glance_timer > 0.0:
		_huwag_glance_timer = maxf(0.0, _huwag_glance_timer - delta)

	if _huwag_actor != null:
		if _huwag_glance_timer > 0.0:
			if _huwag_actor.animation != &"idle_right":
				_huwag_actor.play(&"idle_right")
		elif _huwag_radio_timer > 0.0:
			if _huwag_actor.animation != &"idle_left":
				_huwag_actor.play(&"idle_left")
		elif _huwag_actor.animation != &"idle_down":
			_huwag_actor.play(&"idle_down")

	# Micro-tremor inquietante no reflexo oculto de Huwag BFP
	if _truth_huwag != null:
		var jitter_x := 0.0
		if sin(_anim_time * 17.0) > 0.90:
			jitter_x = 1.0 if sin(_anim_time * 41.0) > 0.0 else -1.0
		_truth_huwag.position = HUWAG_STAGE_POS + Vector2(jitter_x, 0.0)

	# 3 pares de WatchingEye nas árvores/janelas: abrem no APAGÃO, na Dose Alta ou no tracking VHS
	# (na ociosidade de 12s, ficam ocultos pois o efeito de idle é exclusivo do reflexo na água!)
	var can_manifest := (_cover_act < 3) and (not _cover_post_ending)
	var shadow_presence := 0.0
	if can_manifest:
		shadow_presence = clampf(
			maxf(
				_lamp_blackout_strength,
				maxf(_manual_vhs_scrub * 0.85, 0.72 if _cover_corrupted else 0.0)
			),
			0.0, 1.0
		)
	var stage_mouse := _mouse_pos - _stage_shift
	for eye in _hidden_eyes:
		if not is_instance_valid(eye):
			continue
		eye.visible = shadow_presence > 0.08
		if eye.visible:
			eye.modulate.a = shadow_presence * 0.92
			eye.update_tracking_for_position(stage_mouse)

	for se in _truth_submerged_eyes:
		if is_instance_valid(se) and se.visible:
			se.update_tracking_for_position(stage_mouse)

	var santelmo_alpha := _lamp_blackout_strength if can_manifest else 0.0
	if _shy_santelmo != null:
		_shy_santelmo.visible = santelmo_alpha > 0.08
		_shy_santelmo.modulate = Color(1.0, 0.92, 0.78, santelmo_alpha * 0.88)
		_shy_santelmo.position = SANTELMO_STAGE_POS + Vector2(0.0, roundf(sin(_anim_time * 2.6) * 2.0))
	if _shy_santelmo_light != null:
		_shy_santelmo_light.energy = santelmo_alpha * 0.55

	if _surface_wires != null:
		_surface_wires.phase_time = _anim_time
		_surface_wires.wind_mult = (0.45 if (_cover_act >= 3 and not _cover_post_ending) else 1.0) + _wind_gust * 1.4
		_surface_wires.is_distorted = _cover_corrupted
		_surface_wires.is_act3_raw = (_cover_act >= 3 and not _cover_post_ending)

	var gust_mult := 1.0 + _wind_gust * 1.6
	for cl in _clouds:
		cl["x"] = float(cl["x"]) + float(cl["speed"]) * gust_mult * delta
		if float(cl["x"]) > 664.0:
			cl["x"] = -float(cl["w"]) - 16.0

	for mr in _shore_mist_ribbons:
		var mx := float(mr["x"]) + float(mr["speed"]) * (0.85 + _wind_gust * 0.8) * delta
		var mw := float(mr["w"])
		if float(mr["speed"]) > 0.0 and mx > 656.0:
			mx = -mw - 24.0
		elif float(mr["speed"]) < 0.0 and mx < -mw - 24.0:
			mx = 656.0
		mr["x"] = mx

	for bd in _birds:
		bd["x"] = float(bd["x"]) + float(bd["vx"]) * delta
		if float(bd["vx"]) > 0.0 and float(bd["x"]) > 656.0:
			bd["x"] = -16.0
		elif float(bd["vx"]) < 0.0 and float(bd["x"]) < -16.0:
			bd["x"] = 656.0

	for sw in _smoke_wisps:
		sw["t"] = fmod(float(sw["t"]) + delta / float(sw["life"]), 1.0)

	for dm in _dust_motes:
		var base: Vector2 = dm["base"]
		var amp: Vector2 = dm["amp"]
		var sp := float(dm["speed"])
		var ph := float(dm["phase"])
		var disp: Vector2 = dm["disp"]
		var vel: Vector2 = dm["vel"]
		if bool(dm.get("is_ash", false)):
			base.y += delta * (6.5 + sp * 3.5)
			if base.y > 286.0:
				base.y = 40.0
			dm["base"] = base
		var nat := Vector2(base.x + sin(_anim_time * sp + ph) * amp.x, base.y + cos(_anim_time * sp * 0.8 + ph) * amp.y)
		if not modal_open:
			var to_p := (nat + disp) - _mouse_pos
			var dist := to_p.length()
			if dist > 0.5 and dist < 56.0:
				var str_f := 1.0 - dist / 56.0
				var dir := to_p / dist
				vel += (dir + Vector2(-dir.y, dir.x) * 0.4) * (135.0 * str_f * delta)
		vel = vel.lerp(-disp * 3.5, clampf(delta * 4.2, 0.0, 1.0))
		disp = (disp + vel * delta).limit_length(30.0)
		dm["disp"] = disp
		dm["vel"] = vel

	var over_menu := menu_container != null and menu_container.get_global_rect().has_point(_mouse_pos)
	if modal_open or over_menu:
		_hovered_target = ""
	else:
		_hovered_target = _hit_test_cover_target(_mouse_pos - _stage_shift)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hovered_target in ["pusa", "huwag", "lamp"] else Control.CURSOR_ARROW


func _sync_shader_and_stage() -> void:
	var vhs_on := 1.0 if GameState.setting_vhs_effects else 0.0
	var flash_sc := 0.35 if GameState.setting_flash_reduction else 1.0

	# 1. Iluminação 2D real (contraste noturno mais rico para que postes e janelas realmente emitam luz âmbar!)
	if _stage_modulate != null:
		var amb := Color(0.36, 0.40, 0.56, 1.0)
		if _cover_post_ending:
			amb = Color(0.92, 0.88, 0.84, 1.0)
		elif _cover_act >= 3:
			amb = Color(0.76, 0.78, 0.82, 1.0)
		elif _cover_corrupted:
			amb = Color(0.30, 0.27, 0.46, 1.0)
		elif _cover_period == "morning":
			amb = Color(0.86, 0.88, 0.92, 1.0)
		elif _cover_period == "afternoon":
			amb = Color(0.78, 0.66, 0.62, 1.0)
		elif _cover_period == "night":
			amb = Color(0.30, 0.34, 0.50, 1.0)
		amb = amb.lerp(Color(0.05, 0.06, 0.11, 1.0), _lamp_blackout_strength * 0.94)
		_stage_modulate.color = amb

	var lamps_active := (_cover_period in ["dusk", "night", "afternoon"] or _cover_corrupted) and (_cover_act < 3) and (not _cover_post_ending)
	var lamp_col := Color(0.76, 0.66, 1.0, 1.0) if _cover_corrupted else Color(1.0, 0.74, 0.32, 1.0)
	if not lamps_active:
		_lamp_effective_strength = 0.0
	else:
		var base_e := 1.08 if _cover_period in ["dusk", "night"] else 0.54
		var flick := sin(_anim_time * 8.5) * 0.04
		if _cover_corrupted or sin(_anim_time * 2.3) > 0.93:
			flick -= absf(sin(_anim_time * 29.0)) * (0.28 if _cover_corrupted else 0.14) * flash_sc
		_lamp_effective_strength = maxf(0.0, (base_e + flick) * _focus_lamp_mult * (1.0 - _lamp_blackout_strength))

	if _street_lamp_light != null:
		_street_lamp_light.energy = _lamp_effective_strength * 1.56
		_street_lamp_light.color = lamp_col
	if _left_lamp_light != null:
		_left_lamp_light.energy = _lamp_effective_strength * 1.22
		_left_lamp_light.color = lamp_col
	if _right_lamp_light != null:
		_right_lamp_light.energy = _lamp_effective_strength * 1.08
		_right_lamp_light.color = lamp_col

	var windows_lit := (_cover_period in ["dusk", "night"]) and (_cover_act < 3) and (not _cover_post_ending)
	_window_effective_strength = (0.92 if windows_lit else 0.0) * (1.0 - _lamp_blackout_strength) * clampf(_focus_lamp_mult, 0.55, 1.15)
	if _sari_window_light != null:
		_sari_window_light.energy = _window_effective_strength * 0.88
	if _house_window_light != null:
		_house_window_light.energy = _window_effective_strength * 0.82
	if _house_window_right_light != null:
		_house_window_right_light.energy = _window_effective_strength * 0.82

	# 2. Uniforms do compositor (espelho escuro + máscara radial + pilares de luz + VHS)
	if cover_art != null and cover_art.material is ShaderMaterial:
		var sm := cover_art.material as ShaderMaterial
		var sat := 1.0
		var tint := Vector3(1.0, 1.0, 1.0)
		var corr_mix := 1.0 if _cover_corrupted else 0.0
		var unfilt_mix := 1.0 if (_cover_act >= 3 and not _cover_post_ending) else 0.0
		var post_mix := 1.0 if _cover_post_ending else 0.0
		if unfilt_mix > 0.5:
			sat = 0.10
			tint = Vector3(0.90, 0.92, 0.96)
		elif _cover_corrupted:
			sat = 0.88
			tint = Vector3(0.95, 0.91, 1.06)
		elif post_mix > 0.5:
			sat = 1.06
			tint = Vector3(1.03, 1.0, 0.96)

		sm.set_shader_parameter("saturation", sat)
		sm.set_shader_parameter("mood_tint", tint)
		sm.set_shader_parameter("corrupted_mix", corr_mix)
		sm.set_shader_parameter("unfiltered_mix", unfilt_mix)
		sm.set_shader_parameter("post_ending_mix", post_mix)
		sm.set_shader_parameter("focus_warmth", _focus_warmth_curr)
		sm.set_shader_parameter("vhs_enabled", vhs_on)
		sm.set_shader_parameter("flash_scale", flash_sc)
		sm.set_shader_parameter("vhs_scrub", _manual_vhs_scrub)
		sm.set_shader_parameter("idle_dissociation", _idle_dissociation)
		sm.set_shader_parameter("lamp_blackout", _lamp_blackout_strength)
		sm.set_shader_parameter("pulse_amount", _psyche_pulse)
		sm.set_shader_parameter("lamp_light_strength", _lamp_effective_strength)
		sm.set_shader_parameter("window_light_strength", _window_effective_strength)
		sm.set_shader_parameter("stage_shift_u", _stage_shift.x / VIEWPORT_BASE.x)

		for i in range(MAX_RIPPLES):
			var rp := _ripples[i]
			var uv: Vector2 = rp["uv"]
			sm.set_shader_parameter("ripple_%d" % i, Vector4(uv.x, uv.y, float(rp["age"]), float(rp["strength"])))

	# 3. Fumaça / névoa baixa realmente visível deslizando rente à divisão da água (y = 188..242)
	if mist_overlay != null and mist_overlay.material is ShaderMaterial:
		var mm := mist_overlay.material as ShaderMaterial
		if _cover_post_ending:
			mm.set_shader_parameter("fog_color", Color(0.96, 0.88, 0.78, 1.0))
			mm.set_shader_parameter("fog_density", 0.36)
			mm.set_shader_parameter("distortion_mix", 0.0)
		elif _cover_act >= 3:
			mm.set_shader_parameter("fog_color", Color(0.66, 0.68, 0.73, 1.0))
			mm.set_shader_parameter("fog_density", 0.32)
			mm.set_shader_parameter("distortion_mix", 0.0)
		elif _cover_corrupted:
			var corr_mist := Color(0.50, 0.42, 0.80, 1.0).darkened(_lamp_blackout_strength * 0.62)
			mm.set_shader_parameter("fog_color", corr_mist)
			mm.set_shader_parameter("fog_density", 0.62 * (1.0 - _lamp_blackout_strength * 0.35))
			mm.set_shader_parameter("distortion_mix", 0.58 * vhs_on)
		else:
			var dusk_mist := Color(0.58, 0.70, 0.86, 1.0).darkened(_lamp_blackout_strength * 0.65)
			mm.set_shader_parameter("fog_color", dusk_mist)
			mm.set_shader_parameter("fog_density", 0.54 * (1.0 - _lamp_blackout_strength * 0.42))
			mm.set_shader_parameter("distortion_mix", _manual_vhs_scrub * 0.35 * vhs_on)


func _queue_stage_redraws() -> void:
	if _surface_sky_canvas:
		_surface_sky_canvas.queue_redraw()
	if _surface_bg_foliage:
		_surface_bg_foliage.queue_redraw()
	if _surface_ground_fx:
		_surface_ground_fx.queue_redraw()
	if _surface_fg_foliage:
		_surface_fg_foliage.queue_redraw()
	if _surface_wires:
		_surface_wires.queue_redraw()
	if _light_halos_canvas:
		_light_halos_canvas.queue_redraw()
	if _actor_micro_fx_canvas:
		_actor_micro_fx_canvas.queue_redraw()
	if _truth_canvas:
		_truth_canvas.queue_redraw()
	if _truth_bg_foliage:
		_truth_bg_foliage.queue_redraw()
	if _truth_ground_fx:
		_truth_ground_fx.queue_redraw()
	if _truth_fg_foliage:
		_truth_fg_foliage.queue_redraw()
	if ambient_fx:
		ambient_fx.queue_redraw()


func _draw_surface_sky(canvas: Node2D) -> void:
	# 1. Céu 16-bit com dithering Bayer 4x4 (zero banding duro)
	var sky_tex := _get_surface_sky_texture()
	canvas.draw_texture(sky_tex, Vector2.ZERO)

	# Escurece sutilmente o céu durante o apagão para acentuar o terror
	if _lamp_blackout_strength > 0.02:
		canvas.draw_rect(Rect2(-16.0, 0.0, 672.0, 208.0), Color(0.01, 0.015, 0.035, _lamp_blackout_strength * 0.58))

	# 2. Estrelas e lua crescente discreta
	if _cover_period in ["dusk", "night"] and _cover_act < 3:
		var star_alpha_scale := 0.58 if _cover_period == "dusk" else 0.92
		for st in _stars:
			var sp: Vector2 = st["pos"]
			var tw := (0.30 + 0.70 * (0.5 + 0.5 * sin(_anim_time * float(st["speed"]) + float(st["phase"])))) * star_alpha_scale
			canvas.draw_rect(Rect2(sp, Vector2(1.0, 1.0)), Color(0.90, 0.94, 1.0, tw))

		var moon_c := Vector2(96.0, 44.0)
		var moon_col := Color(0.96, 0.93, 0.82, 0.78 if _cover_period == "dusk" else 0.94)
		if _cover_corrupted:
			moon_col = Color(0.84, 0.78, 0.98, 0.84)
		canvas.draw_circle(moon_c, 9.0, moon_col)
		var sky_cut := Color("#0B0A1A") if _cover_corrupted else (Color("#090F20") if _cover_period == "night" else Color("#101A36"))
		canvas.draw_circle(moon_c + Vector2(3.0, -2.0), 8.0, sky_cut)

	# 3. Colinas costeiras da baía de Quezon ao fundo
	var hill_back := Color(0.08, 0.12, 0.21, 0.88) if (_cover_act < 3 or _cover_post_ending) else Color(0.30, 0.32, 0.36, 0.86)
	if _cover_post_ending:
		hill_back = Color(0.28, 0.36, 0.48, 0.74)
	hill_back = hill_back.darkened(_lamp_blackout_strength * 0.55)
	canvas.draw_polygon(
		PackedVector2Array([
			Vector2(-16, 176), Vector2(64, 146), Vector2(168, 156),
			Vector2(276, 138), Vector2(376, 154), Vector2(512, 142),
			Vector2(656, 152), Vector2(656, 208), Vector2(-16, 208),
		]),
		PackedColorArray([hill_back, hill_back, hill_back, hill_back, hill_back, hill_back, hill_back, hill_back, hill_back])
	)

	# 4. Nuvens pixeladas suaves
	var cl_col := Color(0.84, 0.74, 0.78, 0.20) if _cover_period == "dusk" else Color(0.92, 0.95, 1.0, 0.22)
	if _cover_period == "night":
		cl_col = Color(0.24, 0.32, 0.48, 0.20)
	elif _cover_act >= 3 and not _cover_post_ending:
		cl_col = Color(0.62, 0.64, 0.68, 0.22)
	for cl in _clouds:
		var cx := roundf(float(cl["x"]))
		var cy := roundf(float(cl["y"]))
		var cw := float(int(cl["w"]))
		canvas.draw_rect(Rect2(cx + 4.0, cy, cw - 8.0, 2.0), cl_col)
		canvas.draw_rect(Rect2(cx, cy + 2.0, cw, 3.0), Color(cl_col.r, cl_col.g, cl_col.b, cl_col.a * 0.75))

	# 5. Coluna sutil e distante de fumaça 16-bit subindo ATRÁS da igreja ("Ang Katotohanan sa Likod ng Usok")
	#    Usa tom cinza-lavanda iluminado pelo crepúsculo para contrastar suavemente contra o céu índigo!
	if not _smoke_wisps.is_empty():
		var smoke_boost := 1.0 + _manual_vhs_scrub * 0.65
		var ember_glow := (0.18 + 0.06 * sin(_anim_time * 2.3)) * (1.0 - _lamp_blackout_strength * 0.35)
		var base_ember_col := Color(0.92, 0.46, 0.24, ember_glow) if not _cover_corrupted else Color(0.62, 0.46, 0.96, ember_glow)
		canvas.draw_circle(SMOKE_ORIGIN + Vector2(0.0, 2.0), 16.0, base_ember_col)

		var smk_body := Color(0.46, 0.51, 0.66, 0.34) if not _cover_corrupted else Color(0.50, 0.42, 0.78, 0.42)
		var smk_shadow := Color(0.18, 0.22, 0.35, 0.38) if not _cover_corrupted else Color(0.24, 0.18, 0.44, 0.46)
		var smk_rim := Color(0.68, 0.73, 0.86, 0.22) if not _cover_corrupted else Color(0.72, 0.64, 0.96, 0.30)
		var smk_warm := Color(0.84, 0.48, 0.32, 0.26) if not _cover_corrupted else Color(0.64, 0.48, 0.92, 0.30)
		if _cover_period in ["morning", "afternoon"]:
			smk_body = Color(0.32, 0.36, 0.46, 0.32)
			smk_rim = Color(0.56, 0.58, 0.68, 0.22)

		for sw in _smoke_wisps:
			var t_w := float(sw["t"])
			var ph := float(sw["phase"])
			var sdx := float(sw.get("spawn_dx", 0.0))
			var wy := SMOKE_ORIGIN.y - t_w * (70.0 * smoke_boost)
			var wx := SMOKE_ORIGIN.x + sdx * (1.0 - t_w * 0.45) + pow(t_w, 1.35) * float(sw["drift_x"]) + sin(_anim_time * 0.95 + ph + t_w * 2.4) * (2.2 + t_w * 3.8)
			var fade := sin(clampf(t_w, 0.0, 1.0) * PI) * (1.0 - t_w * 0.15)
			var r_main := roundf(3.5 + t_w * 6.0 * smoke_boost)
			var c_pt := Vector2(roundf(wx), roundf(wy))

			var body_c := Color(smk_body.r, smk_body.g, smk_body.b, smk_body.a * fade)
			var shd_c := Color(smk_shadow.r, smk_shadow.g, smk_shadow.b, smk_shadow.a * fade)
			canvas.draw_rect(Rect2(c_pt + Vector2(-r_main, -2.0), Vector2(r_main * 2.0, 5.0)), body_c)
			canvas.draw_rect(Rect2(c_pt + Vector2(-r_main + 2.0, -4.0), Vector2(maxf(2.0, r_main * 2.0 - 4.0), 8.0)), Color(body_c.r, body_c.g, body_c.b, body_c.a * 0.72))
			canvas.draw_rect(Rect2(c_pt + Vector2(-r_main + 1.0, 1.0), Vector2(maxf(2.0, r_main * 1.5), 2.0)), shd_c)
			if t_w < 0.34:
				var warm_a := (1.0 - t_w / 0.34) * fade
				canvas.draw_rect(Rect2(c_pt + Vector2(-r_main + 2.0, 2.0), Vector2(maxf(2.0, r_main * 1.3), 2.0)), Color(smk_warm.r, smk_warm.g, smk_warm.b, smk_warm.a * warm_a))
			else:
				canvas.draw_rect(Rect2(c_pt + Vector2(-r_main + 2.0, -4.0), Vector2(maxf(2.0, r_main * 1.1), 1.0)), Color(smk_rim.r, smk_rim.g, smk_rim.b, smk_rim.a * fade))

	# 6. Silhueta da Igreja de San Isidro e Torre da Cruz NA FRENTE da fumaça distante
	var sil_col := Color(0.05, 0.08, 0.14, 0.96) if (_cover_act < 3 or _cover_post_ending) else Color(0.22, 0.24, 0.28, 0.94)
	if _cover_post_ending:
		sil_col = Color(0.19, 0.27, 0.37, 0.88)
	sil_col = sil_col.darkened(_lamp_blackout_strength * 0.55)
	canvas.draw_rect(Rect2(246.0, 142.0, 34.0, 32.0), sil_col)
	canvas.draw_polygon(
		PackedVector2Array([Vector2(244.0, 142.0), Vector2(263.0, 130.0), Vector2(282.0, 142.0)]),
		PackedColorArray([sil_col, sil_col, sil_col])
	)
	canvas.draw_rect(Rect2(283.0, 125.0, 7.0, 49.0), sil_col)
	canvas.draw_rect(Rect2(286.0, 117.0, 1.0, 8.0), sil_col)
	canvas.draw_rect(Rect2(283.0, 120.0, 7.0, 1.0), sil_col)
	if _window_effective_strength > 0.05:
		var dist_glow := Color(0.98, 0.74, 0.36, 0.58 * _window_effective_strength) if not _cover_corrupted else Color(0.74, 0.64, 0.98, 0.55 * _window_effective_strength)
		canvas.draw_rect(Rect2(254.0, 150.0, 2.0, 3.0), dist_glow)
		canvas.draw_rect(Rect2(268.0, 150.0, 2.0, 3.0), dist_glow)

	# 7. Pássaros (Manhã / Tarde / Pós-Final) e Vaga-lumes
	for bd in _birds:
		var bx := roundf(float(bd["x"]))
		var by := roundf(float(bd["y"]) + sin(_anim_time * 2.8 + float(bd["phase"])) * 2.5)
		var flap := sin(_anim_time * 8.2 + float(bd["phase"])) > 0.0
		var bcol := Color(0.16, 0.22, 0.32, 0.72)
		canvas.draw_rect(Rect2(bx, by, 2.0, 1.0), bcol)
		canvas.draw_rect(Rect2(bx - 2.0, by + (-1.0 if flap else 1.0), 2.0, 1.0), bcol)
		canvas.draw_rect(Rect2(bx + 2.0, by + (-1.0 if flap else 1.0), 2.0, 1.0), bcol)

	for ff in _fireflies:
		var base: Vector2 = ff["base"]
		var amp: Vector2 = ff["amp"]
		var sp := float(ff["speed"])
		var ph := float(ff["phase"])
		var fp := Vector2(
			roundf(base.x + sin(_anim_time * sp + ph) * amp.x),
			roundf(base.y + cos(_anim_time * sp * 0.9 + ph) * amp.y)
		)
		var glow := clampf(0.25 + 0.68 * sin(_anim_time * 2.6 + ph), 0.08, 0.92)
		var fcol := Color(0.92, 0.96, 0.52, glow) if not _cover_corrupted else Color(0.78, 0.70, 1.0, glow)
		canvas.draw_rect(Rect2(fp, Vector2(2.0, 2.0)), fcol)


func _draw_foliage_plane(canvas: Node2D, is_foreground: bool, is_truth: bool) -> void:
	var tex := _get_foliage_plane_texture(is_foreground, is_truth)
	if tex != null:
		canvas.draw_texture(tex, Vector2.ZERO)

	# Isoladores discretos no topo dos 3 postes para ancorar fisicamente os cabos elétricos
	if is_foreground and not is_truth:
		var pin_col := Color(0.20, 0.25, 0.36, 0.92)
		for px in LAMP_POLE_XS:
			canvas.draw_rect(Rect2(px - 2.0, 112.0, 4.0, 2.0), pin_col)


func _draw_ground_integration(canvas: Node2D, is_truth: bool) -> void:
	var is_raw_act3 := (_cover_act >= 3 and not _cover_post_ending)

	# 1. Harmonizar a faixa de grama (y=160..176) com tons dessaturados de verde-azulado noturno
	var grass_wash := Color(0.08, 0.16, 0.24, 0.48)
	var tuft_dark := Color("#1D3440")
	var tuft_mid := Color("#2A4854")
	var dirt_bite := Color("#463C38")
	if is_truth:
		grass_wash = Color(0.10, 0.07, 0.18, 0.62)
		tuft_dark = Color("#1A142C")
		tuft_mid = Color("#261E3E")
		dirt_bite = Color("#2A2238")
	elif is_raw_act3:
		grass_wash = Color(0.20, 0.22, 0.25, 0.36)
		tuft_dark = Color("#343840")
		tuft_mid = Color("#464B54")
		dirt_bite = Color("#4D5056")
	elif _cover_corrupted:
		grass_wash = Color(0.10, 0.09, 0.22, 0.54)
		tuft_dark = Color("#1E1D3A")
		tuft_mid = Color("#2B2950")
		dirt_bite = Color("#322C48")

	canvas.draw_rect(Rect2(-16.0, 160.0, 672.0, 16.0), grass_wash)

	# 2. Quebrar a linha perfeitamente reta entre grama e terra/calçada (y=174..180) + variações no meio-fio
	for step_i in range(78):
		var h1 := fmod(sin(float(step_i) * 12.9898 + 4.1) * 43758.5453, 1.0)
		if h1 < 0.0:
			h1 += 1.0
		var gx := roundf(-8.0 + float(step_i) * 8.4 + (h1 - 0.5) * 5.0)
		var gw: float = 2.0 + floorf(h1 * 4.0)
		var gh: float = 1.0 + floorf(fmod(h1 * 7.3, 2.6))
		# Tufos irregulares avançando sobre a calçada/terra
		canvas.draw_rect(Rect2(gx, 175.0, gw, gh + 1.0), tuft_dark)
		if gh >= 2.0:
			canvas.draw_rect(Rect2(gx + 1.0, 175.0, maxf(1.0, gw - 2.0), 1.0), tuft_mid)
		# Recortes de terra/pedrinhas avançando sobre a borda da grama
		if step_i % 2 == 1:
			var dx := roundf(gx + 3.0)
			canvas.draw_rect(Rect2(dx, 174.0, 3.0, 2.0), dirt_bite)
			if step_i % 4 == 1:
				canvas.draw_rect(Rect2(dx + 1.0, 179.0 + floor(h1 * 5.0), 2.0, 1.0), Color(0.10, 0.12, 0.18, 0.34))

	# Fissuras e musgo sutil quebrando a linha da guia da calçada (y=191..206)
	for c_i in range(28):
		var ch := absf(sin(float(c_i) * 7.73 + 1.9))
		var cx := roundf(12.0 + float(c_i) * 22.5 + (ch - 0.5) * 9.0)
		canvas.draw_rect(Rect2(cx, 191.0, 3.0 + floor(ch * 3.0), 1.0), Color(0.05, 0.07, 0.12, 0.40))
		if c_i % 3 == 0:
			canvas.draw_rect(Rect2(cx + 2.0, 192.0, 1.0, 4.0 + floor(ch * 4.0)), Color(0.05, 0.07, 0.12, 0.32))

	# 3. Sombras pixel-crisp de contato (Ambient Occlusion) sob todas as árvores, prédios, móveis e atores
	var sh_core := Color(0.02, 0.03, 0.07, 0.58)
	var sh_soft := Color(0.02, 0.03, 0.07, 0.30)

	# Base da acácia esquerda e arbustos de primeiro plano
	canvas.draw_rect(Rect2(-4.0, 171.0, 118.0, 6.0), sh_soft)
	canvas.draw_rect(Rect2(8.0, 172.0, 96.0, 4.0), sh_core)
	# Arbustos costeiros baixos na direita
	canvas.draw_rect(Rect2(588.0, 172.0, 56.0, 5.0), sh_soft)
	canvas.draw_rect(Rect2(594.0, 173.0, 46.0, 3.0), sh_core)

	# Loja Sari-Sari (x=144..224, y=176)
	canvas.draw_rect(Rect2(141.0, 173.0, 86.0, 6.0), sh_soft)
	canvas.draw_rect(Rect2(143.0, 174.0, 82.0, 4.0), sh_core)

	# Cercas de bambu esquerda (x=224..336) e direita (x=448..544)
	canvas.draw_rect(Rect2(223.0, 174.0, 114.0, 3.0), sh_soft)
	canvas.draw_rect(Rect2(447.0, 174.0, 98.0, 3.0), sh_soft)
	for fx in range(224, 336, 16):
		canvas.draw_rect(Rect2(float(fx) + 1.0, 175.0, 5.0, 2.0), sh_core)
	for fx in range(448, 544, 16):
		canvas.draw_rect(Rect2(float(fx) + 1.0, 175.0, 5.0, 2.0), sh_core)

	# Banco da praça (x=256..288, y=191)
	canvas.draw_rect(Rect2(254.0, 189.0, 36.0, 4.0), sh_soft)
	canvas.draw_rect(Rect2(256.0, 190.0, 32.0, 3.0), sh_core)

	# Casa de Huwag (x=336..432, y=176) + degrau da porta
	canvas.draw_rect(Rect2(333.0, 173.0, 102.0, 7.0), sh_soft)
	canvas.draw_rect(Rect2(335.0, 174.0, 98.0, 4.0), sh_core)
	canvas.draw_rect(Rect2(378.0, 178.0, 20.0, 2.0), sh_soft)

	# Veículo Triciclo (x=480..528, y=190) — chassi + pneus
	if not is_truth:
		canvas.draw_rect(Rect2(478.0, 188.0, 51.0, 5.0), sh_soft)
		canvas.draw_rect(Rect2(482.0, 189.0, 43.0, 3.0), sh_core)
		canvas.draw_rect(Rect2(484.0, 191.0, 10.0, 3.0), sh_core)
		canvas.draw_rect(Rect2(514.0, 191.0, 9.0, 3.0), sh_core)

	# Bases dos 3 postes de iluminação (x=136, 424, 568)
	for lx in LAMP_POLE_XS:
		canvas.draw_rect(Rect2(lx - 6.0, 189.0, 12.0, 4.0), sh_soft)
		canvas.draw_rect(Rect2(lx - 4.0, 190.0, 8.0, 3.0), sh_core)

	# Sombra de contato de Huwag (alonga levemente para a direita sob a luz do poste x=424)
	var lamp_push := 2.0 if (_lamp_effective_strength > 0.25 and not is_truth) else 0.0
	var hx := HUWAG_STAGE_POS.x
	var hy := HUWAG_STAGE_POS.y
	canvas.draw_rect(Rect2(hx - 8.0, hy - 2.0, 16.0 + lamp_push, 4.0), sh_soft)
	canvas.draw_rect(Rect2(hx - 6.0, hy - 1.0, 12.0 + lamp_push * 0.5, 3.0), sh_core)

	# Sombra de contato de Pusa (acompanha o pulo ao clicar)
	if (not is_truth) and (_pusa_actor == null or _pusa_actor.visible):
		var hop_shrink := 2.0 if _pusa_react_timer > 0.15 else 0.0
		var px := PUSA_STAGE_POS.x
		var py := PUSA_STAGE_POS.y
		canvas.draw_rect(Rect2(px - 6.0 + hop_shrink * 0.5, py - 2.0, 13.0 - hop_shrink, 4.0), sh_soft)
		canvas.draw_rect(Rect2(px - 4.0 + hop_shrink * 0.5, py - 1.0, 9.0 - hop_shrink, 2.0), sh_core)


func _draw_additive_lights(canvas: Node2D) -> void:
	# Cones âmbar pixel-crisp com dithering Bayer 4x4 + poças de luz na calçada + vazamento das janelas
	if _lamp_effective_strength > 0.02:
		var cones_tex := _get_baked_lamp_cones_texture(_cover_corrupted)
		var cone_alpha := clampf(_lamp_effective_strength * 0.92, 0.0, 1.0)
		canvas.draw_texture(cones_tex, Vector2.ZERO, Color(1.0, 1.0, 1.0, cone_alpha))

		# Núcleo incandescente vivo nas 3 lâmpadas + rim-light quente em Huwag e Pusa sob o poste central
		var bulb_core := Color(1.0, 0.97, 0.84, clampf(0.88 * _lamp_effective_strength, 0.0, 1.0))
		var rim_amber := Color(1.0, 0.80, 0.38, clampf(0.38 * _lamp_effective_strength, 0.0, 0.50))
		if _cover_corrupted:
			bulb_core = Color(0.92, 0.88, 1.0, clampf(0.85 * _lamp_effective_strength, 0.0, 1.0))
			rim_amber = Color(0.76, 0.66, 1.0, clampf(0.36 * _lamp_effective_strength, 0.0, 0.48))
		for lx in LAMP_POLE_XS:
			canvas.draw_rect(Rect2(lx - 2.0, 117.0, 4.0, 3.0), bulb_core)

		if _huwag_actor != null and _huwag_actor.visible:
			var hp := _huwag_actor.position.round()
			canvas.draw_rect(Rect2(hp + Vector2(-5.0, -27.0), Vector2(7.0, 2.0)), rim_amber)
			canvas.draw_rect(Rect2(hp + Vector2(-6.0, -18.0), Vector2(2.0, 5.0)), rim_amber)
		if _pusa_actor != null and _pusa_actor.visible:
			var pp := _pusa_actor.position.round()
			canvas.draw_rect(Rect2(pp + Vector2(-6.0, -16.0), Vector2(6.0, 1.0)), rim_amber)

	if _window_effective_strength > 0.02:
		var win_tex := _get_baked_window_glow_texture(_cover_corrupted)
		var win_alpha := clampf(_window_effective_strength * 0.94, 0.0, 1.0)
		canvas.draw_texture(win_tex, Vector2.ZERO, Color(1.0, 1.0, 1.0, win_alpha))


func _draw_actor_micro_fx(canvas: Node2D) -> void:
	# 1. Olhos amarelos brilhantes do gato Pusa no escuro / apagão (e olhando para a água ao clicar!)
	if _pusa_actor != null and _pusa_actor.visible and _pusa_actor.frame != 5:
		var dark_boost := clampf(
			_lamp_blackout_strength * 1.15 +
			(0.45 if _cover_period in ["dusk", "night"] else 0.0) +
			(0.45 if _cover_corrupted else 0.0) +
			(0.60 if _pusa_look_water_timer > 0.0 else 0.0),
			0.0, 1.0
		)
		if dark_boost > 0.15 and (_cover_act < 3 or _cover_post_ending):
			var eye_col := Color("#FFE24C") if not _cover_corrupted else Color("#DCD4FF")
			var halo_col := Color(eye_col.r, eye_col.g, eye_col.b, 0.34 * dark_boost)
			var look_dy := 1.0 if _pusa_look_water_timer > 0.0 else 0.0
			var base_p := _pusa_actor.position.round()
			var left_e := base_p + Vector2(-6.0, -13.0 + look_dy)
			var right_e := base_p + Vector2(-1.0, -13.0 + look_dy)
			if _lamp_blackout_strength > 0.25:
				canvas.draw_rect(Rect2(left_e - Vector2(1.0, 1.0), Vector2(4.0, 4.0)), halo_col)
				canvas.draw_rect(Rect2(right_e - Vector2(1.0, 1.0), Vector2(4.0, 4.0)), halo_col)
			canvas.draw_rect(Rect2(left_e, Vector2(2.0, 2.0)), Color(eye_col.r, eye_col.g, eye_col.b, clampf(0.45 + dark_boost * 0.55, 0.0, 1.0)))
			canvas.draw_rect(Rect2(right_e, Vector2(2.0, 2.0)), Color(eye_col.r, eye_col.g, eye_col.b, clampf(0.45 + dark_boost * 0.55, 0.0, 1.0)))
			# Pupila fina apontando para baixo quando Pusa olha a água após o clique
			if _pusa_look_water_timer > 0.0:
				canvas.draw_rect(Rect2(left_e + Vector2(0.0, 1.0), Vector2(1.0, 1.0)), Color("#0A0810"))
				canvas.draw_rect(Rect2(right_e + Vector2(0.0, 1.0), Vector2(1.0, 1.0)), Color("#0A0810"))

	# 2. Micro-efeito de rádio VHF BFP no ombro de Huwag ao clicar nele (LED verde + ondas pixel-art)
	if _huwag_radio_timer > 0.0 and _huwag_actor != null:
		var rt := clampf(_huwag_radio_timer / 0.85, 0.0, 1.0)
		var blink := sin(_anim_time * 32.0) > -0.2
		var led_pos := _huwag_actor.position.round() + Vector2(-5.0, -14.0)
		var led_col := Color(0.32, 0.98, 0.48, 0.95) if not _cover_corrupted else Color(0.76, 0.68, 1.0, 0.95)
		if blink:
			canvas.draw_rect(Rect2(led_pos, Vector2(2.0, 2.0)), led_col)
		# Ondas de sinal pixeladas discretas subindo do rádio
		var wave_step := int(fmod(_anim_time * 10.0, 3.0))
		for k in range(3):
			if k <= wave_step:
				var wy := led_pos.y - 4.0 - float(k) * 3.0
				var wx := led_pos.x - 2.0 - float(k)
				var alpha_w := rt * (0.85 - float(k) * 0.22)
				canvas.draw_rect(Rect2(wx, wy, 3.0 + float(k) * 2.0, 1.0), Color(led_col.r, led_col.g, led_col.b, alpha_w))


func _draw_truth_backdrop(canvas: Node2D) -> void:
	# 1. Céu sombrio de fuligem e brasas em dithering Bayer 4x4
	canvas.draw_texture(_get_truth_sky_texture(), Vector2.ZERO)

	# 2. Silhueta da Igreja envolta em chamas/brasas e vigas queimadas ("A Verdade por Trás da Fumaça")
	var ember_pulse := 0.72 + 0.22 * sin(_anim_time * 5.4)
	var ember_col := Color(0.98, 0.50, 0.18, ember_pulse)
	var fire_core := Color(1.0, 0.84, 0.42, ember_pulse * 0.90)
	canvas.draw_circle(Vector2(272.0, 152.0), 34.0, Color(0.88, 0.34, 0.14, 0.36))
	canvas.draw_rect(Rect2(248.0, 144.0, 34.0, 30.0), ember_col)
	canvas.draw_rect(Rect2(256.0, 150.0, 18.0, 20.0), fire_core)

	# Silhueta escura da igreja e vigas calcinadas recortando as chamas
	var char_col := Color(0.05, 0.03, 0.08, 0.96)
	canvas.draw_rect(Rect2(246.0, 142.0, 34.0, 32.0), Color(0.07, 0.04, 0.10, 0.82))
	canvas.draw_polygon(
		PackedVector2Array([Vector2(244.0, 142.0), Vector2(263.0, 130.0), Vector2(282.0, 142.0)]),
		PackedColorArray([char_col, char_col, char_col])
	)
	canvas.draw_rect(Rect2(283.0, 125.0, 7.0, 49.0), char_col)
	canvas.draw_rect(Rect2(286.0, 117.0, 1.0, 8.0), char_col)
	canvas.draw_rect(Rect2(283.0, 120.0, 7.0, 1.0), char_col)
	# Janelas da igreja ardendo em brasa viva
	canvas.draw_rect(Rect2(253.0, 149.0, 5.0, 7.0), fire_core)
	canvas.draw_rect(Rect2(268.0, 149.0, 5.0, 7.0), fire_core)
	canvas.draw_rect(Rect2(260.0, 158.0, 6.0, 14.0), ember_col)

	# 3. 3 capacetes BFP caídos sobre o meio-fio em memória dos 3 colegas perdidos em 2025
	var helm_positions := [Vector2(374.0, 196.0), Vector2(392.0, 198.0), Vector2(410.0, 195.0)]
	for i in range(helm_positions.size()):
		var hp: Vector2 = helm_positions[i]
		var hcol := Color("#C83E2B") if i != 1 else Color("#E5B53A")
		canvas.draw_rect(Rect2(hp + Vector2(-1.0, 4.0), Vector2(10.0, 2.0)), Color(0.02, 0.02, 0.05, 0.75))
		canvas.draw_rect(Rect2(hp, Vector2(8.0, 4.0)), Color("#08070D"))
		canvas.draw_rect(Rect2(hp + Vector2(1.0, 1.0), Vector2(6.0, 3.0)), hcol)
		canvas.draw_rect(Rect2(hp + Vector2(2.0, 2.0), Vector2(4.0, 1.0)), Color("#F5CB5C"))

	# 4. Fundo abissal sob a linha d'água (para destacar os WatchingEye submersos)
	canvas.draw_rect(Rect2(-16.0, WATERLINE_Y, 672.0, 160.0), Color(0.02, 0.015, 0.06, 1.0))


func _draw_ambient_fx() -> void:
	if ambient_fx == null:
		return

	# Degradês sutis no topo e base para leitura limpa de HUWAG e da barra Omori
	var top_col := Color(0.02, 0.03, 0.08, 0.30)
	var top_zero := Color(top_col.r, top_col.g, top_col.b, 0.0)
	ambient_fx.draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(640, 0), Vector2(640, 86), Vector2(0, 86)]),
		PackedColorArray([top_col, top_col, top_zero, top_zero])
	)
	var bot_col := Color(0.01, 0.02, 0.04, 0.44)
	var bot_zero := Color(bot_col.r, bot_col.g, bot_col.b, 0.0)
	ambient_fx.draw_polygon(
		PackedVector2Array([Vector2(0, 282), Vector2(640, 282), Vector2(640, 360), Vector2(0, 360)]),
		PackedColorArray([bot_zero, bot_zero, bot_col, bot_col])
	)

	# Fitas baixas de névoa costeira deslizando rente à divisão da água (y = 198..226)
	var mist_base := Color(0.62, 0.74, 0.88, 0.16)
	if _cover_post_ending:
		mist_base = Color(0.96, 0.88, 0.76, 0.13)
	elif _cover_act >= 3:
		mist_base = Color(0.64, 0.66, 0.72, 0.11)
	elif _cover_corrupted:
		mist_base = Color(0.56, 0.46, 0.86, 0.20)
	for mr in _shore_mist_ribbons:
		var rx := roundf(float(mr["x"]) + _stage_shift.x * 0.5)
		var ry := roundf(float(mr["y"]) + sin(_anim_time * 0.9 + float(mr["phase"])) * 1.5)
		var rw := roundf(float(mr["w"]))
		var rh := roundf(float(mr["h"]))
		var pulse := 0.78 + 0.22 * sin(_anim_time * 1.2 + float(mr["phase"]))
		var rcol := mist_base
		# Aquece sutilmente a névoa quando passa sob o cone âmbar dos postes acesos
		if _lamp_effective_strength > 0.2 and not _cover_corrupted and _cover_act < 3 and not _cover_post_ending:
			var mid_x := rx + rw * 0.5
			var near_p := maxf(
				1.0 - clampf(absf(mid_x - 428.0) / 72.0, 0.0, 1.0),
				maxf(
					1.0 - clampf(absf(mid_x - 136.0) / 56.0, 0.0, 1.0),
					1.0 - clampf(absf(mid_x - 568.0) / 52.0, 0.0, 1.0)
				) * 0.75
			)
			rcol = rcol.lerp(Color(0.96, 0.78, 0.48, mist_base.a * 1.15), near_p * 0.55 * _lamp_effective_strength)
		var a_core := rcol.a * pulse
		var a_soft := a_core * 0.52
		ambient_fx.draw_rect(Rect2(rx + 8.0, ry, maxf(8.0, rw - 16.0), rh), Color(rcol.r, rcol.g, rcol.b, a_core))
		ambient_fx.draw_rect(Rect2(rx, ry + 1.0, rw, maxf(1.0, rh - 2.0)), Color(rcol.r, rcol.g, rcol.b, a_soft))

	# Motas / brasas / cinzas reativas ao cursor
	for dm in _dust_motes:
		var base: Vector2 = dm["base"]
		var amp: Vector2 = dm["amp"]
		var sp := float(dm["speed"])
		var ph := float(dm["phase"])
		var disp: Vector2 = dm["disp"]
		var pos := (Vector2(
			base.x + sin(_anim_time * sp + ph) * amp.x,
			base.y + cos(_anim_time * sp * 0.8 + ph) * amp.y
		) + disp + _stage_shift * 0.6).round()

		var glow := clampf(0.25 + 0.55 * sin(_anim_time * 1.8 + ph), 0.10, 0.82)
		var col: Color
		if bool(dm.get("is_ash", false)):
			col = Color(0.74, 0.76, 0.82, glow * 0.40)
		elif _cover_corrupted:
			col = Color(0.78, 0.70, 0.98, glow * 0.55)
		elif _cover_post_ending:
			col = Color(1.0, 0.92, 0.68, glow * 0.50)
		else:
			col = Color(0.98, 0.80, 0.46, glow * 0.42 * (1.0 - _lamp_blackout_strength * 0.65))
		ambient_fx.draw_rect(Rect2(pos, Vector2(2.0, 2.0)), col)


func _hit_test_cover_target(pt_stage: Vector2) -> String:
	if PUSA_HIT_RECT.has_point(pt_stage) and (_pusa_actor == null or _pusa_actor.visible):
		return "pusa"
	if HUWAG_HIT_RECT.has_point(pt_stage):
		return "huwag"
	if LAMP_HIT_RECT.has_point(pt_stage) or LAMP_LEFT_HIT_RECT.has_point(pt_stage) or LAMP_RIGHT_HIT_RECT.has_point(pt_stage):
		return "lamp"
	if WATER_HIT_RECT.has_point(pt_stage + _stage_shift):
		return "water"
	return ""


func trigger_cover_interaction_at(click_pos: Vector2) -> String:
	if menu_container != null and menu_container.get_global_rect().has_point(click_pos):
		return ""
	var stage_pt := click_pos - _stage_shift
	var target := _hit_test_cover_target(stage_pt)
	if target.is_empty():
		return ""

	var flash_sc := 0.35 if GameState.setting_flash_reduction else 1.0
	match target:
		"pusa":
			_pusa_react_timer = 0.55
			_pusa_look_water_timer = 1.85
			_huwag_glance_timer = 1.35
			_spawn_water_ripple(Vector2(PUSA_STAGE_POS.x, WATERLINE_Y + 14.0), 0.65, false)
			var meow_sfx := "cat_meow_distorted" if (_cover_corrupted or _idle_dissociation > 0.5) else "cat_meow"
			_play_sfx_subtle(meow_sfx, -10.5, randf_range(0.96, 1.05))
		"huwag":
			_huwag_radio_timer = 0.85
			_huwag_glance_timer = 0.0
			_psyche_pulse = maxf(_psyche_pulse, 0.16 * flash_sc)
			_spawn_water_ripple(Vector2(HUWAG_STAGE_POS.x, WATERLINE_Y + 18.0), 0.72, false)
			_play_bfp_radio_squelch()
		"lamp":
			_wind_gust = 0.90
			var spark_x := LAMP_POLE_X
			if LAMP_LEFT_HIT_RECT.has_point(stage_pt):
				spark_x = 136.0
			elif LAMP_RIGHT_HIT_RECT.has_point(stage_pt):
				spark_x = 568.0
			if _cover_act >= 3 and not _cover_post_ending:
				_play_sfx_subtle("ui_move", -14.0, 0.78)
			else:
				_lamp_blackout_timer = BLACKOUT_TOTAL_DURATION
				_psyche_pulse = 0.45 * flash_sc
				if _lamp_sparks != null:
					_lamp_sparks.position = Vector2(spark_x, 119.0)
					_lamp_sparks.restart()
					_lamp_sparks.emitting = true
				_spawn_water_ripple(Vector2(spark_x, WATERLINE_Y + 20.0), 0.85, false)
				_play_sfx_subtle("vhs_glitch", -12.0, randf_range(0.92, 1.06))
				if not _cover_post_ending:
					_play_sfx_subtle("eye_open", -13.5, 0.94)
		"water":
			_spawn_water_ripple(click_pos, 0.98, true)
			if _cover_corrupted:
				_psyche_pulse = maxf(_psyche_pulse, 0.26 * flash_sc)
			_play_sfx_subtle("water_splash", -15.5, randf_range(0.88, 1.08))
	return target


func _sync_hand_cursor_position() -> void:
	if hand_cursor == null or _selected_index < 0 or _selected_index >= _buttons.size():
		return
	var btn := _buttons[_selected_index]
	if btn == null or not btn.is_inside_tree():
		return
	var modal_open := _is_any_modal_open()
	hand_cursor.visible = not modal_open
	if not modal_open:
		var bob := 1.0 if int(fmod(_anim_time * 4.0, 2.0)) == 1 else 0.0
		var pos := btn.global_position
		hand_cursor.position = Vector2(roundf(pos.x + 1.0 + bob), roundf(pos.y + (btn.size.y - 12.0) * 0.5))


func _apply_harmonized_bar_style() -> void:
	# Padrão OMORI Puro (#000000 100% opaco + borda #FFFFFF 2px via HuwagUiTheme.make_omori_box_style)
	var mode := "act3" if (_cover_act >= 3 and not _cover_post_ending) else ("distorted" if _cover_corrupted else "normal")
	var pal := HuwagUiTheme.get_palette(mode)
	var sep_col: Color = pal["border"]
	sep_col.a = 0.55

	if menu_container:
		var omori_sb := HuwagUiTheme.make_omori_box_style(pal["bg"], pal["border"], 8, 6, 2)
		omori_sb.content_margin_left = 8.0
		omori_sb.content_margin_right = 8.0
		omori_sb.content_margin_top = 6.0
		omori_sb.content_margin_bottom = 6.0
		menu_container.add_theme_stylebox_override("panel", omori_sb)
	if menu_vbox:
		for child in menu_vbox.get_children():
			if child.name.begins_with("Sep"):
				var line := child.get_node_or_null("Line") as ColorRect
				if line:
					line.color = sep_col


func _apply_modal_and_bar_styles() -> void:
	_apply_harmonized_bar_style()
	var pal := HuwagUiTheme.get_palette("normal")
	if options_card:
		options_card.add_theme_stylebox_override("panel", HuwagUiTheme.make_omori_box_style(pal["bg"], pal["border"], 5, 5, 3))
	if credits_card:
		credits_card.add_theme_stylebox_override("panel", HuwagUiTheme.make_omori_box_style(pal["bg"], pal["border"], 5, 5, 3))
	for btn in [btn_close_options, btn_close_credits]:
		if btn:
			btn.add_theme_stylebox_override("normal", HuwagUiTheme.make_omori_box_style(pal["choice_bg"], pal["border"], 10, 4, 2))
			btn.add_theme_stylebox_override("hover", HuwagUiTheme.make_omori_box_style(pal["choice_sel_bg"], pal["border"], 10, 4, 2))
			btn.add_theme_stylebox_override("focus", HuwagUiTheme.make_omori_box_style(pal["choice_sel_bg"], pal["border"], 10, 4, 2))
			btn.add_theme_color_override("font_color", pal["text"])


func _apply_focus_stage_reaction(idx: int, spawn_load_ripple: bool = true) -> void:
	_focus_warmth_target = 0.0
	_focus_lamp_mult = 1.0
	if idx < 0 or idx >= _buttons.size():
		return
	var btn := _buttons[idx]
	if btn == btn_new_game:
		_focus_warmth_target = 0.16
		_focus_lamp_mult = 1.12
	elif btn == btn_load_game:
		_focus_warmth_target = -0.06 if _cover_corrupted else 0.04
		if spawn_load_ripple and _has_any_save:
			_spawn_water_ripple(Vector2(320.0, WATERLINE_Y + 26.0), 0.48, false)
	elif btn == btn_music_credits:
		_wind_gust = maxf(_wind_gust, 0.45)
	elif btn == btn_exit:
		_focus_warmth_target = -0.18
		_focus_lamp_mult = 0.56


func _populate_credits_list() -> void:
	if credits_list == null:
		return
	for c in credits_list.get_children():
		c.queue_free()
	var ui_font := HuwagUiTheme.get_ui_font()
	var credits: Array = AudioManager.MUSIC_CREDITS if has_node("/root/AudioManager") else []
	for entry in credits:
		var row := Label.new()
		if ui_font:
			row.add_theme_font_override("font", ui_font)
		row.add_theme_font_size_override("font_size", 13)
		row.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 1))
		row.text = "• \"%s\" — %s (%s) · %s" % [
			str(entry.get("title", "")),
			str(entry.get("artist", "")),
			str(entry.get("license", "CC-BY 4.0")),
			str(entry.get("usage", "")),
		]
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		credits_list.add_child(row)

	var extra := Label.new()
	if ui_font:
		extra.add_theme_font_override("font", ui_font)
	extra.add_theme_font_size_override("font_size", 12)
	extra.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84, 1))
	extra.text = "Tipografia UI: OMORI_GAME / OMORI_GAME2 com extensão vetorial PT-BR e pixel art 16-bit autoral."
	credits_list.add_child(extra)


func _check_save_state() -> void:
	var state: Dictionary = _detect_saved_cover_state()
	_has_any_save = bool(state.get("has_save", false))
	_cover_period = str(state.get("period", "dusk"))
	_cover_act = int(state.get("act", 1))
	_cover_corrupted = bool(state.get("corrupted", false))
	_cover_post_ending = bool(state.get("post_ending", false))
	_saved_outfit = str(state.get("outfit", "casual"))

	btn_load_game.disabled = not _has_any_save
	if _has_any_save:
		var s: Dictionary = GameState.get_save_summary()
		var place := str(s.get("place", "Quarto de Huwag"))
		var hhmm := str(s.get("clock_hhmm", "06:30"))
		var hp := int(s.get("hp", 100))
		save_summary_label.text = "Último registro: %s · %s (%d HP)" % [place, hhmm, hp]
		_selected_index = 1
		btn_load_game.grab_focus()
	else:
		save_summary_label.text = ""
		_selected_index = 0
		btn_new_game.grab_focus()

	_refresh_button_colors()
	_apply_actors_and_tiles_for_state()
	_init_ambient_elements()
	_apply_harmonized_bar_style()
	_apply_focus_stage_reaction(_selected_index, false)
	_sync_title_soundtrack()
	_sync_shader_and_stage()
	_queue_stage_redraws()


func _refresh_button_colors() -> void:
	for i in range(_buttons.size()):
		var btn := _buttons[i]
		if _btn_focused_style != null and _btn_unfocused_style != null:
			var st_box := _btn_focused_style if i == _selected_index else _btn_unfocused_style
			for st in ["normal", "hover", "pressed", "focus", "disabled"]:
				btn.add_theme_stylebox_override(st, st_box)
		if btn.disabled:
			btn.add_theme_color_override("font_color", Color(0.45, 0.48, 0.56, 0.7))
		elif i == _selected_index:
			btn.add_theme_color_override("font_color", Color.WHITE)
		else:
			btn.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 1))


func _consume_input() -> void:
	if not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func adjust_vhs_scrub(delta_amount: float) -> void:
	_register_user_activity(false)
	_manual_vhs_scrub = clampf(_manual_vhs_scrub + delta_amount, 0.0, 1.0)
	_manual_vhs_hold_timer = 1.35
	if absf(delta_amount) > 0.08 and _manual_vhs_scrub > 0.55 and GameState.setting_vhs_effects:
		_play_sfx_subtle("vhs_glitch", -19.0, randf_range(0.90, 1.12))


func _input(event: InputEvent) -> void:
	if _is_any_modal_open():
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var local_m := get_local_mouse_position()
		if not local_m.is_finite() or not Rect2(-64.0, -64.0, VIEWPORT_BASE.x + 128.0, VIEWPORT_BASE.y + 128.0).has_point(local_m):
			local_m = mm.position
		if local_m.is_finite() and Rect2(-64.0, -64.0, VIEWPORT_BASE.x + 128.0, VIEWPORT_BASE.y + 128.0).has_point(local_m):
			if local_m.distance_to(_mouse_pos) > 1.0:
				_mouse_pos = local_m
				_register_user_activity()
				var over_menu := menu_container != null and menu_container.get_global_rect().has_point(local_m)
				if not over_menu and WATER_HIT_RECT.has_point(local_m):
					if local_m.distance_to(_last_water_ripple_mouse) >= 26.0:
						_last_water_ripple_mouse = local_m
						_spawn_water_ripple(local_m, 0.42, false)
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return
		_register_user_activity()
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			adjust_vhs_scrub(0.14)
			_consume_input()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			adjust_vhs_scrub(-0.14)
			_consume_input()
			return
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			var local_pt := get_local_mouse_position()
			if menu_container and menu_container.get_global_rect().has_point(local_pt):
				return
			if not trigger_cover_interaction_at(local_pt).is_empty():
				_consume_input()


func _unhandled_input(event: InputEvent) -> void:
	if save_load_panel and save_load_panel.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_register_user_activity()
		if options_modal.visible:
			if event.keycode == KEY_ESCAPE:
				_consume_input()
				_close_options_modal()
			return
		if credits_modal.visible:
			if event.keycode == KEY_ESCAPE:
				_consume_input()
				_close_credits_modal()
			return
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			_consume_input()
			GameState.toggle_fullscreen()
		elif event.keycode == KEY_E:
			_consume_input()
			adjust_vhs_scrub(0.18)
		elif event.keycode == KEY_Q:
			_consume_input()
			adjust_vhs_scrub(-0.18)
		elif event.keycode in [KEY_UP, KEY_W, KEY_LEFT, KEY_A]:
			_consume_input()
			_move_focus(-1)
		elif event.keycode in [KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D]:
			_consume_input()
			_move_focus(1)
		elif event.keycode in [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			var active := _buttons[_selected_index]
			if active and not active.disabled:
				_consume_input()
				active.emit_signal("pressed")


func _move_focus(dir: int) -> void:
	for _step in range(_buttons.size()):
		_selected_index = (_selected_index + dir + _buttons.size()) % _buttons.size()
		if not _buttons[_selected_index].disabled:
			break
	_buttons[_selected_index].grab_focus()
	_refresh_button_colors()
	_apply_focus_stage_reaction(_selected_index)
	_play_sfx("ui_move")


func _on_button_mouse_entered(idx: int) -> void:
	if not _buttons[idx].disabled and not _is_any_modal_open():
		if _selected_index != idx:
			_selected_index = idx
			_buttons[idx].grab_focus()
			_refresh_button_colors()
			_apply_focus_stage_reaction(_selected_index)
			_play_sfx("ui_move")


func _on_button_focused(idx: int) -> void:
	_selected_index = idx
	_refresh_button_colors()
	_apply_focus_stage_reaction(idx)


func _on_new_game_pressed() -> void:
	_play_sfx("ui_select")
	GameState.reset_to_new_game()
	_start_game_transition("res://scenes/levels/RoomHuwag.tscn", "initial")


func _on_load_game_pressed() -> void:
	_play_sfx("ui_select")
	if save_load_panel:
		save_load_panel.open_panel("load", null)


func _on_slot_loaded(_slot_idx: int, mode: String) -> void:
	if mode == "load":
		_start_game_transition(GameState.current_scene_path, GameState.spawn_tag)


func _start_game_transition(target_scene: String, target_tag: String) -> void:
	set_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if am.has_method("set_music_lowpass_cutoff"):
			am.set_music_lowpass_cutoff(14000.0, 0.30)
	GameState.current_scene_path = target_scene
	GameState.spawn_tag = target_tag
	fade_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 1.0, 0.35)
	tw.finished.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
	)


func _on_options_pressed() -> void:
	_play_sfx("ui_select")
	options_modal.visible = true
	chk_flashes.set_pressed_no_signal(GameState.setting_flash_reduction)
	chk_vhs.set_pressed_no_signal(GameState.setting_vhs_effects)
	if chk_fullscreen:
		chk_fullscreen.set_pressed_no_signal(GameState.is_fullscreen())
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if slider_master:
			slider_master.set_value_no_signal(float(am.master_volume) * 100.0)
		if slider_music:
			slider_music.set_value_no_signal(float(am.music_volume) * 100.0)
		if slider_sfx:
			slider_sfx.set_value_no_signal(float(am.sfx_volume) * 100.0)
	if btn_close_options:
		btn_close_options.grab_focus()


func _close_options_modal() -> void:
	_play_sfx("ui_back")
	options_modal.visible = false
	if _selected_index >= 0 and _selected_index < _buttons.size() and is_instance_valid(_buttons[_selected_index]) and not _buttons[_selected_index].disabled:
		_buttons[_selected_index].grab_focus()
	elif btn_new_game:
		btn_new_game.grab_focus()


func _on_credits_pressed() -> void:
	_play_sfx("ui_select")
	_populate_credits_list()
	credits_modal.visible = true
	if btn_close_credits:
		btn_close_credits.grab_focus()


func _close_credits_modal() -> void:
	_play_sfx("ui_back")
	credits_modal.visible = false
	btn_music_credits.grab_focus()


func _on_volume_slider_changed(_val: float) -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").set_volumes(
			slider_master.value / 100.0,
			slider_music.value / 100.0,
			slider_sfx.value / 100.0
		)


func _on_exit_pressed() -> void:
	_play_sfx("ui_back")
	get_tree().quit()


func _play_sfx(sfx_name: String) -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx(sfx_name)


func _play_sfx_subtle(sfx_name: String, vol_db: float, pitch: float) -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx(sfx_name, vol_db, pitch)
