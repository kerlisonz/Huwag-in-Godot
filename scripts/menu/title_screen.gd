extends Control

const COVER_DAY_TEX: Texture2D = preload("res://assets/ui/title_cover_day.png")
const COVER_AFTERNOON_TEX: Texture2D = preload("res://assets/ui/title_cover_afternoon.png")
const COVER_NIGHT_TEX: Texture2D = preload("res://assets/ui/title_cover_night.png")

const VIEWPORT_BASE := Vector2(640.0, 360.0)
const WINDOW_BASE_POS := Vector2.ZERO
const WINDOW_BASE_SIZE := Vector2(640.0, 360.0)

# Marcos em coordenadas globais (640x360) para a Torre da Cruz Luminosa e céu aberto de Agdangan
const TOWER_CROSS_RECT := Rect2(396.0, 36.0, 92.0, 232.0)
const CROSS_CENTER := Vector2(442.0, 61.0)
const SHAFT_CROSS_CENTER := Vector2(443.0, 190.0)
const SMOKE_ORIGIN := Vector2(316.0, 240.0)

@onready var backdrop_rect: ColorRect = get_node_or_null("Backdrop") as ColorRect
@onready var cover_art: TextureRect = $CoverArt
@onready var window_clip: Control = get_node_or_null("WindowClip") as Control
@onready var exterior_fx: Control = get_node_or_null("WindowClip/ExteriorFX") as Control
@onready var mist_overlay: ColorRect = $MistOverlay
@onready var ambient_fx: Control = $AmbientFX
@onready var title_label: Label = $HeaderBox/TitleLabel
@onready var subtitle_label: Label = $HeaderBox/SubtitleLabel
@onready var menu_container: PanelContainer = $MenuContainer
@onready var menu_vbox: Control = $MenuContainer/MenuVBox
@onready var btn_new_game: Button = $MenuContainer/MenuVBox/BtnNewGame
@onready var btn_load_game: Button = $MenuContainer/MenuVBox/BtnLoadGame
@onready var btn_music_credits: Button = $MenuContainer/MenuVBox/BtnMusicCredits
@onready var btn_exit: Button = $MenuContainer/MenuVBox/BtnExit
@onready var hand_cursor: TextureRect = $HandCursor
@onready var save_summary_label: Label = $SaveSummaryLabel
@onready var footer_label: Label = get_node_or_null("FooterLabel") as Label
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

var _buttons: Array[Button] = []
var _base_texts: Array[String] = []
var _selected_index: int = 0
var _anim_time: float = 0.0

# Estado narrativo, horário (morning/afternoon/night) e efeitos vivos em cena aberta
var _cover_period: String = "morning"
var _cover_act: int = 1
var _cover_corrupted: bool = false
var _mouse_pos: Vector2 = Vector2(320.0, 180.0)
var _parallax_norm: Vector2 = Vector2.ZERO
var _hovering_interactive: bool = false
var _hovered_target: String = ""

var _clouds: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _shooting_star: Dictionary = {}
var _shooting_star_cd: float = 9.0
var _village_lights: Array[Dictionary] = []
var _exterior_fireflies: Array[Dictionary] = []
var _wind_leaves: Array[Dictionary] = []
var _smoke_wisps: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []

var _psyche_pulse: float = 0.0
var _cross_pulse: float = 0.0
var _wind_gust: float = 0.0


func get_cover_period() -> String:
	return _cover_period


func _ready() -> void:
	get_tree().paused = false
	options_modal.visible = false
	credits_modal.visible = false
	if backdrop_rect:
		backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cover_art:
		cover_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if window_clip:
		window_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window_clip.clip_contents = true
	if mist_overlay:
		mist_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if save_load_panel:
		save_load_panel.visible = false
		save_load_panel.slot_action_completed.connect(_on_slot_loaded)
		save_load_panel.panel_closed.connect(func():
			_check_save_state()
			if btn_load_game and not btn_load_game.disabled:
				btn_load_game.grab_focus()
			elif btn_new_game:
				btn_new_game.grab_focus()
		)

	fade_overlay.visible = false
	fade_overlay.color = Color(0, 0, 0, 0)

	_buttons = [btn_new_game, btn_load_game, btn_music_credits, btn_exit]
	var btn_empty := StyleBoxEmpty.new()
	btn_empty.content_margin_left = 20.0
	btn_empty.content_margin_right = 8.0
	btn_empty.content_margin_top = 1.0
	btn_empty.content_margin_bottom = 1.0
	for i in range(_buttons.size()):
		var btn := _buttons[i]
		_base_texts.append(btn.text.strip_edges())
		btn.text = _base_texts[i]
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(st, btn_empty)
		btn.mouse_entered.connect(_on_button_mouse_entered.bind(i))
		btn.focus_entered.connect(_on_button_focused.bind(i))

	btn_new_game.pressed.connect(_on_new_game_pressed)
	btn_load_game.pressed.connect(_on_load_game_pressed)
	btn_music_credits.pressed.connect(_on_credits_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)

	if btn_close_options:
		btn_close_options.pressed.connect(_close_options_modal)
	if btn_close_credits:
		btn_close_credits.pressed.connect(_close_credits_modal)

	chk_flashes.toggled.connect(func(v: bool) -> void:
		GameState.setting_flash_reduction = v
		_sync_cover_visual_uniforms()
	)
	chk_vhs.toggled.connect(func(v: bool) -> void:
		GameState.setting_vhs_effects = v
		_sync_cover_visual_uniforms()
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

	if exterior_fx:
		exterior_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		exterior_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		exterior_fx.draw.connect(_draw_exterior_fx)

	if ambient_fx:
		ambient_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ambient_fx.draw.connect(_draw_ambient_fx)

	if hand_cursor:
		hand_cursor.texture = HuwagUiTheme.build_omori_hand_cursor_texture()

	_apply_omori_styles()
	_populate_credits_list()
	_check_save_state()

	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		am.play_bgm("title_theme", -9.5)
		_sync_title_ambience()
		if am.has_method("set_music_lowpass_cutoff"):
			am.set_music_lowpass_cutoff(13500.0 if _cover_act < 3 else 7800.0, 0.35)

	call_deferred("_sync_hand_cursor_position")


func _is_any_modal_open() -> bool:
	return options_modal.visible or credits_modal.visible or (save_load_panel != null and save_load_panel.visible)


func _detect_saved_cover_state() -> Dictionary:
	var default_mins: int = int(GameState.day_start_minutes) if "day_start_minutes" in GameState else 390
	var result := {"period": "morning", "clock_minutes": default_mins, "act": 1, "corrupted": false}
	var has_save: bool = GameState.has_any_save() if GameState.has_method("has_any_save") else GameState.has_save_file()
	if not has_save:
		return result

	var s: Dictionary = GameState.get_save_summary()
	var ato := clampi(int(s.get("ato", 1)), 1, 3)
	var corrupted := bool(s.get("corrupted", false))
	var saved_mins: int = int(s.get("clock_minutes", 0))
	if saved_mins <= 0:
		saved_mins = 960 if bool(s.get("is_afternoon", false)) else default_mins

	var raw_dict := _read_latest_save_raw_dict()
	if not raw_dict.is_empty():
		var sw: Dictionary = raw_dict.get("switches", {})
		var vars: Dictionary = raw_dict.get("variables", {})
		var p_mode: int = int(raw_dict.get("perception_mode", 0))
		if raw_dict.has("clock_minutes"):
			saved_mins = clampi(int(raw_dict.get("clock_minutes", saved_mins)), 0, 1439)
		elif raw_dict.has("is_afternoon"):
			saved_mins = 960 if bool(raw_dict.get("is_afternoon", false)) else default_mins

		if p_mode == GameState.PerceptionMode.UNFILTERED_ACT3 or bool(sw.get("022_Ato3_iniciado", false)):
			ato = 3
		elif ato < 3:
			var high_dose := bool(sw.get("006b_Dose_maior_pilulas", false)) or bool(sw.get("006b_Mayor_Dose_Tomada", false))
			var nurse_rev := bool(sw.get("006d_Enfermeira_reverteu_dose", false))
			if (high_dose and not nurse_rev) or int(vars.get("Intoxicacao", 0)) >= 2:
				corrupted = true

	var period := "morning"
	if GameState.has_method("get_day_period"):
		period = str(GameState.get_day_period(saved_mins))
	elif saved_mins >= 720 and saved_mins < 1080:
		period = "afternoon"
	elif saved_mins < 360 or saved_mins >= 1080:
		period = "night"

	result["period"] = period
	result["clock_minutes"] = saved_mins
	result["act"] = ato
	result["corrupted"] = corrupted and ato < 3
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


func apply_cover_state_preview(period: String, act: int = 1, corrupted: bool = false) -> void:
	var norm_period := period if period in ["morning", "afternoon", "night"] else "morning"
	_cover_period = norm_period
	_cover_act = clampi(act, 1, 3)
	_cover_corrupted = corrupted and _cover_act < 3
	_psyche_pulse = 0.0
	_cross_pulse = 0.0
	_wind_gust = 0.0
	_apply_cover_period_texture()
	_init_ambient_elements()
	_sync_cover_visual_uniforms()
	_sync_title_ambience()
	if exterior_fx:
		exterior_fx.queue_redraw()
	if ambient_fx:
		ambient_fx.queue_redraw()


func apply_cover_act_preview(act: int, corrupted: bool = false) -> void:
	apply_cover_state_preview(_cover_period, act, corrupted)


func _apply_cover_period_texture() -> void:
	if cover_art != null:
		match _cover_period:
			"afternoon":
				cover_art.texture = COVER_AFTERNOON_TEX
			"night":
				cover_art.texture = COVER_NIGHT_TEX
			_:
				cover_art.texture = COVER_DAY_TEX
	_apply_harmonized_bar_style()


func _sync_title_ambience() -> void:
	if not has_node("/root/AudioManager"):
		return
	var am = get_node("/root/AudioManager")
	if not am.has_method("play_ambience"):
		return
	if _cover_act >= 3:
		am.play_ambience("act3_ambience", -15.0)
	elif _cover_corrupted:
		am.play_ambience("corrupted_ambience", -14.5)
	elif _cover_period == "night":
		am.play_ambience("night_ambience", -13.5)
	elif _cover_period == "afternoon":
		am.play_ambience("afternoon_ambience", -14.5)
	else:
		am.play_ambience("morning_ambience", -15.0)


func _is_sky_landmark_blocked(px: float, py: float) -> bool:
	# Evita estrelas sobre a Lua (noite), Torre da Cruz Luminosa, Torre da Igreja e copas laterais
	if _cover_period == "night" and px >= 92.0 and px <= 162.0 and py >= 26.0 and py <= 96.0:
		return true
	if px >= 388.0 and px <= 496.0 and py >= 28.0:
		return true
	if px >= 348.0 and px <= 392.0 and py >= 136.0:
		return true
	if (px < 72.0 and py >= 84.0) or (px > 578.0 and py >= 94.0):
		return true
	return false


func _init_ambient_elements() -> void:
	var rng := RandomNumberGenerator.new()
	var period_seed := 11 if _cover_period == "afternoon" else (29 if _cover_period == "night" else 3)
	rng.seed = 941122 + _cover_act * 137 + period_seed * 19 + (31 if _cover_corrupted else 0)

	_clouds.clear()
	_birds.clear()
	_stars.clear()
	_shooting_star.clear()
	_shooting_star_cd = rng.randf_range(7.0, 14.0)
	_village_lights.clear()
	_exterior_fireflies.clear()
	_wind_leaves.clear()
	_smoke_wisps.clear()
	_dust_motes.clear()

	# 1. Nuvens pixel art em 2 planos passando por trás da Torre da Cruz e da Igreja
	var cloud_count := 4 if _cover_period == "night" else 6
	for i in range(cloud_count):
		_clouds.append({
			"x": rng.randf_range(-24.0, WINDOW_BASE_SIZE.x + 24.0),
			"y": rng.randf_range(16.0, 122.0),
			"w": rng.randi_range(26, 48),
			"speed": rng.randf_range(3.5, 7.5) * (0.7 if _cover_period == "night" else 1.0),
			"depth": 0.65 if i % 2 == 0 else 1.15,
		})

	# 2. Pássaros cruzando o céu aberto de Agdangan (Dia e Tarde nos Atos 1-2)
	if _cover_period != "night" and _cover_act < 3:
		var bird_count := 4 if _cover_period == "morning" else 5
		for i in range(bird_count):
			_birds.append({
				"x": rng.randf_range(40.0, WINDOW_BASE_SIZE.x - 40.0),
				"y": rng.randf_range(20.0, 126.0),
				"vx": rng.randf_range(14.0, 24.0) * (-1.0 if i % 2 == 1 else 1.0),
				"phase": rng.randf_range(0.0, TAU),
				"bob_amp": rng.randf_range(2.0, 4.2),
			})

	# 3. Estrelas cintilantes, focos quentes dos postes/sari-sari e vaga-lumes (Noite)
	if _cover_period == "night":
		var star_attempts := 0
		while _stars.size() < 20 and star_attempts < 140:
			star_attempts += 1
			var sx := rng.randf_range(12.0, WINDOW_BASE_SIZE.x - 12.0)
			var sy := rng.randf_range(8.0, 134.0)
			if _is_sky_landmark_blocked(sx, sy):
				continue
			_stars.append({
				"pos": Vector2(roundf(sx), roundf(sy)),
				"phase": rng.randf_range(0.0, TAU),
				"speed": rng.randf_range(1.4, 3.6),
			})

		if _cover_act < 3:
			var light_anchors: Array[Vector2] = [
				Vector2(140.0, 152.0),
				Vector2(228.0, 198.0),
				Vector2(528.0, 152.0),
				Vector2(466.0, 198.0),
				Vector2(128.0, 260.0),
				Vector2(146.0, 258.0),
				Vector2(558.0, 254.0),
			]
			for idx in range(light_anchors.size()):
				_village_lights.append({
					"pos": light_anchors[idx],
					"phase": float(idx) * 1.35,
				})

			for i in range(12):
				var side_x := rng.randf_range(18.0, 114.0) if (i % 3 == 0) else (rng.randf_range(522.0, 622.0) if (i % 3 == 1) else rng.randf_range(210.0, 420.0))
				var side_y := rng.randf_range(150.0, 272.0) if (i % 3 != 2) else rng.randf_range(236.0, 270.0)
				_exterior_fireflies.append({
					"base": Vector2(side_x, side_y),
					"amp": Vector2(rng.randf_range(4.0, 11.0), rng.randf_range(3.0, 7.0)),
					"speed": rng.randf_range(0.65, 1.45),
					"phase": rng.randf_range(0.0, TAU),
				})

	# 4. Folhas ao vento na praça/rua (Dia e Tarde)
	if _cover_period != "night":
		var leaf_count := 7 if _cover_act < 3 else 3
		for i in range(leaf_count):
			_wind_leaves.append({
				"x": rng.randf_range(0.0, WINDOW_BASE_SIZE.x),
				"y": rng.randf_range(60.0, 270.0),
				"vx": rng.randf_range(22.0, 36.0),
				"vy": rng.randf_range(3.0, 9.0),
				"phase": rng.randf_range(0.0, TAU),
			})

	# 5. Bruma/cinzas escuras sutis APENAS no Ato 2 Corrompido (zero fumaça nos períodos normais)
	if _cover_corrupted:
		for i in range(6):
			_smoke_wisps.append({
				"t": float(i) / 6.0,
				"life": rng.randf_range(3.8, 5.4),
				"drift_x": rng.randf_range(10.0, 20.0),
				"phase": rng.randf_range(0.0, TAU),
				"wide": (i % 2 == 0),
			})

	# 6. Motas atmosféricas na rua/praça (douradas à Tarde, frias à Noite, cinzas no Ato 3)
	var mote_count := 22 if _cover_period == "afternoon" else 18
	for i in range(mote_count):
		_dust_motes.append({
			"base": Vector2(rng.randf_range(24.0, 616.0), rng.randf_range(66.0, 340.0)),
			"amp": Vector2(rng.randf_range(5.0, 14.0), rng.randf_range(3.0, 9.0)),
			"speed": rng.randf_range(0.42, 1.05),
			"phase": rng.randf_range(0.0, TAU),
			"disp": Vector2.ZERO,
			"vel": Vector2.ZERO,
			"depth": rng.randf_range(0.65, 1.3),
			"is_ash": _cover_act >= 3,
		})


func _sync_cover_visual_uniforms() -> void:
	var vhs_on := 1.0 if GameState.setting_vhs_effects else 0.0
	var flash_scale := 0.35 if GameState.setting_flash_reduction else 1.0

	if cover_art and cover_art.material is ShaderMaterial:
		var sm := cover_art.material as ShaderMaterial
		var sat := 1.0
		var tint := Vector3(1.0, 1.0, 1.0)
		var wind_str := 1.0 + _wind_gust * 1.15
		var corr_mix := 0.0
		if _cover_act >= 3:
			sat = 0.12
			tint = Vector3(0.86, 0.89, 0.94)
			wind_str = 0.45 + _wind_gust * 0.6
		elif _cover_corrupted:
			sat = 0.90
			tint = Vector3(0.95, 0.90, 1.08)
			wind_str = 1.25 + _wind_gust * 1.15
			corr_mix = 1.0
		elif _cover_act == 2:
			sat = 0.97
			tint = Vector3(0.99, 0.98, 1.02)

		sm.set_shader_parameter("pixel_grid", Vector2(640.0, 360.0))
		sm.set_shader_parameter("window_uv_min", Vector2(0.0, 0.0))
		sm.set_shader_parameter("window_uv_max", Vector2(1.0, 1.0))
		sm.set_shader_parameter("wind_strength", wind_str)
		sm.set_shader_parameter("saturation", sat)
		sm.set_shader_parameter("mood_tint", tint)
		sm.set_shader_parameter("pulse_amount", _psyche_pulse * flash_scale)
		sm.set_shader_parameter("vhs_enabled", vhs_on)
		sm.set_shader_parameter("corrupted_mix", corr_mix * flash_scale)

	if mist_overlay and mist_overlay.material is ShaderMaterial:
		var mm := mist_overlay.material as ShaderMaterial
		if _cover_act >= 3:
			mm.set_shader_parameter("fog_color", Color(0.52, 0.54, 0.58, 0.18))
			mm.set_shader_parameter("fog_density", 0.07)
			mm.set_shader_parameter("distortion_mix", 0.0)
		elif _cover_corrupted:
			mm.set_shader_parameter("fog_color", Color(0.24, 0.22, 0.42, 0.26))
			mm.set_shader_parameter("fog_density", 0.09)
			mm.set_shader_parameter("distortion_mix", 0.34 if GameState.setting_vhs_effects else 0.10)
		elif _cover_period == "afternoon":
			mm.set_shader_parameter("fog_color", Color(0.84, 0.54, 0.30, 0.14))
			mm.set_shader_parameter("fog_density", 0.04)
			mm.set_shader_parameter("distortion_mix", 0.0)
		elif _cover_period == "night":
			mm.set_shader_parameter("fog_color", Color(0.20, 0.30, 0.46, 0.18))
			mm.set_shader_parameter("fog_density", 0.05)
			mm.set_shader_parameter("distortion_mix", 0.0)
		else:
			mm.set_shader_parameter("fog_color", Color(0.68, 0.86, 0.94, 0.10))
			mm.set_shader_parameter("fog_density", 0.03)
			mm.set_shader_parameter("distortion_mix", 0.0)


func _process(delta: float) -> void:
	_anim_time += delta
	var modal_open := _is_any_modal_open()
	_mouse_pos = get_local_mouse_position()

	var target_norm := Vector2.ZERO
	if not modal_open:
		target_norm = ((_mouse_pos - VIEWPORT_BASE * 0.5) / (VIEWPORT_BASE * 0.5)).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	_parallax_norm = _parallax_norm.lerp(target_norm, clampf(delta * 5.2, 0.0, 1.0))

	if cover_art:
		var raw_x := -8.0 - _parallax_norm.x * 5.0 + sin(_anim_time * 0.22) * 1.4
		var raw_y := -6.0 - _parallax_norm.y * 3.0 + cos(_anim_time * 0.17) * 1.0
		cover_art.position.x = clampf(roundf(raw_x), -15.0, -1.0)
		cover_art.position.y = clampf(roundf(raw_y), -11.0, -1.0)

	var cover_shift := _get_snapped_cover_shift()
	if window_clip:
		window_clip.position = WINDOW_BASE_POS + cover_shift
		window_clip.size = WINDOW_BASE_SIZE

	if mist_overlay:
		mist_overlay.position.x = roundf(-_parallax_norm.x * 2.2)
		mist_overlay.position.y = roundf(-_parallax_norm.y * 1.4)

	_update_interactive_world(delta, modal_open, cover_shift)
	_sync_cover_visual_uniforms()

	if exterior_fx:
		exterior_fx.queue_redraw()
	if ambient_fx:
		ambient_fx.queue_redraw()
	_sync_hand_cursor_position()


func _get_snapped_cover_shift() -> Vector2:
	if cover_art == null:
		return Vector2.ZERO
	return (cover_art.position - Vector2(-8.0, -6.0)).round()


func _update_interactive_world(delta: float, modal_open: bool, cover_shift: Vector2) -> void:
	_psyche_pulse = maxf(0.0, _psyche_pulse - delta * 0.85)
	_cross_pulse = maxf(0.0, _cross_pulse - delta * 0.90)
	_wind_gust = maxf(0.0, _wind_gust - delta * 0.70)

	var gust_mult := 1.0 + _wind_gust * 1.8

	# Nuvens deslizando suavemente atrás da torre
	for cl in _clouds:
		cl["x"] = float(cl["x"]) + float(cl["speed"]) * gust_mult * delta
		if float(cl["x"]) > WINDOW_BASE_SIZE.x + 56.0:
			cl["x"] = -float(cl["w"]) - 16.0

	# Pássaros cruzando o céu aberto
	for bd in _birds:
		bd["x"] = float(bd["x"]) + float(bd["vx"]) * (1.0 + _wind_gust * 0.5) * delta
		if float(bd["vx"]) > 0.0 and float(bd["x"]) > WINDOW_BASE_SIZE.x + 22.0:
			bd["x"] = -18.0
		elif float(bd["vx"]) < 0.0 and float(bd["x"]) < -22.0:
			bd["x"] = WINDOW_BASE_SIZE.x + 18.0

	# Estrela cadente rara à noite
	if _cover_period == "night" and _cover_act < 3 and not GameState.setting_flash_reduction:
		if _shooting_star.is_empty():
			_shooting_star_cd -= delta
			if _shooting_star_cd <= 0.0:
				_shooting_star_cd = randf_range(9.0, 16.0)
				_shooting_star = {
					"pos": Vector2(randf_range(170.0, 360.0), randf_range(16.0, 44.0)),
					"vel": Vector2(135.0, 52.0),
					"age": 0.0,
					"dur": 0.52,
				}
		else:
			_shooting_star["age"] = float(_shooting_star["age"]) + delta
			_shooting_star["pos"] = (_shooting_star["pos"] as Vector2) + (_shooting_star["vel"] as Vector2) * delta
			if float(_shooting_star["age"]) >= float(_shooting_star["dur"]):
				_shooting_star.clear()

	# Folhas ao vento na rua
	for lf in _wind_leaves:
		lf["x"] = float(lf["x"]) + float(lf["vx"]) * gust_mult * delta
		lf["y"] = float(lf["y"]) + float(lf["vy"]) * delta
		if float(lf["x"]) > WINDOW_BASE_SIZE.x + 12.0 or float(lf["y"]) > WINDOW_BASE_SIZE.y - 24.0:
			lf["x"] = randf_range(-16.0, 60.0)
			lf["y"] = randf_range(60.0, 240.0)

	# Volutas sutis no Ato 2 Corrompido
	for sw in _smoke_wisps:
		var tw: float = float(sw["t"]) + delta / float(sw["life"])
		if tw >= 1.0:
			tw = fmod(tw, 1.0)
		sw["t"] = tw

	# Partículas atmosféricas interativas com o mouse
	for dm in _dust_motes:
		var is_ash := bool(dm.get("is_ash", false))
		var base: Vector2 = dm["base"]
		var amp: Vector2 = dm["amp"]
		var sp: float = float(dm["speed"])
		var ph: float = float(dm["phase"])
		var disp: Vector2 = dm["disp"]
		var vel: Vector2 = dm["vel"]

		if is_ash:
			base.y += delta * (7.0 + sp * 4.0)
			if base.y > 348.0:
				base.y = 48.0
			dm["base"] = base

		var nat := Vector2(base.x + sin(_anim_time * sp + ph) * amp.x, base.y + cos(_anim_time * sp * 0.8 + ph) * amp.y)
		var world_p := nat + disp
		if not modal_open:
			var to_p := world_p - _mouse_pos
			var dist := to_p.length()
			if dist > 0.5 and dist < 64.0:
				var str_f := 1.0 - dist / 64.0
				var dir := to_p / dist
				var swirl := Vector2(-dir.y, dir.x) * 0.45
				vel += (dir + swirl) * (150.0 * str_f * delta)

		vel = vel.lerp(-disp * 3.4, clampf(delta * 4.2, 0.0, 1.0))
		disp = (disp + vel * delta).limit_length(34.0)
		dm["disp"] = disp
		dm["vel"] = vel

	# Hover discreto na Torre da Cruz Luminosa
	var over_menu := menu_container != null and menu_container.get_global_rect().has_point(_mouse_pos)
	if modal_open or over_menu:
		_hovered_target = ""
		_hovering_interactive = false
	else:
		_hovered_target = _hit_test_cover_target(_mouse_pos - cover_shift)
		_hovering_interactive = not _hovered_target.is_empty()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hovering_interactive else Control.CURSOR_ARROW


func _hit_test_cover_target(pt_base: Vector2) -> String:
	if TOWER_CROSS_RECT.has_point(pt_base):
		return "cross"
	return ""


func trigger_cover_interaction_at(click_pos: Vector2) -> String:
	if menu_container != null and menu_container.get_global_rect().has_point(click_pos):
		return ""
	var target := _hit_test_cover_target(click_pos - _get_snapped_cover_shift())
	if target.is_empty():
		return ""

	var flash_scale := 0.35 if GameState.setting_flash_reduction else 1.0
	_wind_gust = 1.0
	_cross_pulse = 0.72 * flash_scale if _cover_period != "morning" else 0.38 * flash_scale
	if _cover_corrupted:
		_psyche_pulse = 0.40 * flash_scale
	if _cover_period != "night" and _cover_act < 3 and _birds.size() < 7:
		_birds.append({
			"x": -14.0,
			"y": randf_range(34.0, 108.0),
			"vx": randf_range(18.0, 26.0),
			"phase": randf_range(0.0, TAU),
			"bob_amp": 3.0,
		})
	_play_sfx_subtle("eye_open" if _cover_period == "night" else "ui_move", -15.5, 0.92)
	return target


func _draw_horizontal_behind_landmarks(y_val: float, x0: float, x1: float, height_px: float, col: Color) -> void:
	# Recorta horizontalmente para nuvens passarem atrás da Torre da Cruz e da torre da Igreja
	var cut_rects: Array[Vector2] = []
	if y_val >= 34.0:
		cut_rects.append(Vector2(394.0, 490.0))
	if y_val >= 136.0:
		cut_rects.append(Vector2(348.0, 392.0))

	var segs: Array[Vector2] = [Vector2(x0, x1)]
	for hole in cut_rects:
		var next_segs: Array[Vector2] = []
		for seg in segs:
			if hole.y <= seg.x or hole.x >= seg.y:
				next_segs.append(seg)
			else:
				if seg.x < hole.x:
					next_segs.append(Vector2(seg.x, hole.x))
				if seg.y > hole.y:
					next_segs.append(Vector2(hole.y, seg.y))
		segs = next_segs

	for seg in segs:
		var w_seg := seg.y - seg.x
		if w_seg >= 6.0:
			exterior_fx.draw_rect(Rect2(seg.x, y_val, w_seg, height_px), col)


func _draw_exterior_fx() -> void:
	if exterior_fx == null:
		return

	# 1. Estrelas cintilantes e estrela cadente (Noite)
	if _cover_period == "night":
		var star_col_base := Color(0.86, 0.90, 0.98) if _cover_act < 3 else Color(0.76, 0.78, 0.82)
		for st in _stars:
			var tw := 0.25 + 0.72 * (0.5 + 0.5 * sin(_anim_time * float(st["speed"]) + float(st["phase"])))
			var sp: Vector2 = st["pos"]
			exterior_fx.draw_rect(Rect2(sp, Vector2(1.0, 1.0)), Color(star_col_base.r, star_col_base.g, star_col_base.b, tw * 0.85))
			if int(roundf(float(st["speed"]) * 10.0)) % 3 == 0:
				exterior_fx.draw_rect(Rect2(sp + Vector2(1.0, 0.0), Vector2(1.0, 1.0)), Color(star_col_base.r, star_col_base.g, star_col_base.b, tw * 0.42))

		if not _shooting_star.is_empty():
			var t_ss: float = clampf(float(_shooting_star["age"]) / float(_shooting_star["dur"]), 0.0, 1.0)
			var fade_ss := sin(t_ss * PI)
			var head: Vector2 = (_shooting_star["pos"] as Vector2).round()
			exterior_fx.draw_rect(Rect2(head, Vector2(2.0, 2.0)), Color(0.96, 0.98, 1.0, fade_ss * 0.92))
			exterior_fx.draw_rect(Rect2(head - Vector2(4.0, 2.0), Vector2(4.0, 1.0)), Color(0.76, 0.86, 1.0, fade_ss * 0.58))
			exterior_fx.draw_rect(Rect2(head - Vector2(8.0, 4.0), Vector2(4.0, 1.0)), Color(0.62, 0.76, 0.96, fade_ss * 0.30))

	# 2. Nuvens pixel art deslizando atrás da Torre da Cruz Luminosa
	var cloud_col: Color
	if _cover_act >= 3:
		cloud_col = Color(0.66, 0.68, 0.72, 0.28)
	elif _cover_period == "afternoon":
		cloud_col = Color(0.98, 0.76, 0.54, 0.34)
	elif _cover_period == "night":
		cloud_col = Color(0.24, 0.32, 0.48, 0.22)
	else:
		cloud_col = Color(0.94, 0.99, 1.0, 0.44)

	for cl in _clouds:
		var cx := roundf(float(cl["x"]))
		var cy := roundf(float(cl["y"]))
		var cw := float(int(cl["w"]))
		var x0 := maxf(cx, 0.0)
		var x1 := minf(cx + cw, WINDOW_BASE_SIZE.x)
		if x1 - x0 < 8.0:
			continue
		_draw_horizontal_behind_landmarks(cy, x0 + 3.0, x1 - 3.0, 2.0, cloud_col)
		_draw_horizontal_behind_landmarks(cy + 2.0, x0, x1, 3.0, Color(cloud_col.r, cloud_col.g, cloud_col.b, cloud_col.a * 0.78))

	# 3. Brilho vivo da Cruz Luminosa de Agdangan (coroa superior + cruz vertical na torre)
	_draw_luminous_cross_fx()

	# 4. Bruma/cinzas discretas APENAS no Ato 2 Dose Alta (zero fumaça nos períodos normais)
	if _cover_corrupted:
		_draw_distant_smoke(SMOKE_ORIGIN)

	# 5. Cintilação dos postes/sari-sari à noite e vaga-lumes nas palmeiras/jardim
	if _cover_period == "night" and _cover_act < 3:
		for vl in _village_lights:
			var lp: Vector2 = vl["pos"]
			var flick := 0.58 + 0.38 * sin(_anim_time * 3.0 + float(vl["phase"]))
			exterior_fx.draw_circle(lp, 5.0, Color(1.0, 0.78, 0.36, flick * 0.14))
			exterior_fx.draw_rect(Rect2(lp - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(1.0, 0.86, 0.48, flick * 0.78))

		for ff in _exterior_fireflies:
			var base: Vector2 = ff["base"]
			var amp: Vector2 = ff["amp"]
			var sp: float = float(ff["speed"])
			var ph: float = float(ff["phase"])
			var fpos := Vector2(
				clampf(roundf(base.x + sin(_anim_time * sp + ph) * amp.x), 8.0, 630.0),
				clampf(roundf(base.y + cos(_anim_time * sp * 0.9 + ph) * amp.y), 130.0, 282.0)
			)
			var fglow := clampf(0.28 + 0.65 * sin(_anim_time * 2.8 + ph), 0.08, 0.92)
			var fcol := Color(0.86, 0.96, 0.48, fglow) if not _cover_corrupted else Color(0.76, 0.68, 0.98, fglow)
			exterior_fx.draw_rect(Rect2(fpos, Vector2(2.0, 2.0)), fcol)

	# 6. Pássaros pixel art no céu (Dia e Tarde, passando atrás da torre)
	if _cover_period != "night" and _cover_act < 3:
		var bird_col := Color(0.24, 0.16, 0.24, 0.80) if _cover_period == "afternoon" else Color(0.16, 0.26, 0.38, 0.78)
		for bd in _birds:
			var bx := roundf(float(bd["x"]))
			if bx < 4.0 or bx > WINDOW_BASE_SIZE.x - 4.0:
				continue
			var by := roundf(float(bd["y"]) + sin(_anim_time * 2.6 + float(bd["phase"])) * float(bd["bob_amp"]))
			if by >= 34.0 and bx >= 394.0 and bx <= 490.0:
				continue
			var flap := sin(_anim_time * 8.5 + float(bd["phase"])) > 0.0
			exterior_fx.draw_rect(Rect2(bx, by, 2.0, 1.0), bird_col)
			if flap:
				exterior_fx.draw_rect(Rect2(bx - 2.0, by - 1.0, 2.0, 1.0), bird_col)
				exterior_fx.draw_rect(Rect2(bx + 2.0, by - 1.0, 2.0, 1.0), bird_col)
			else:
				exterior_fx.draw_rect(Rect2(bx - 2.0, by + 1.0, 2.0, 1.0), bird_col)
				exterior_fx.draw_rect(Rect2(bx + 2.0, by + 1.0, 2.0, 1.0), bird_col)

	# 7. Folhas ao vento (Dia e Tarde)
	if _cover_period != "night":
		var leaf_col := Color(0.28, 0.50, 0.24, 0.76) if _cover_period == "morning" else Color(0.56, 0.38, 0.24, 0.76)
		if _cover_act >= 3:
			leaf_col = Color(0.54, 0.56, 0.60, 0.65)
		for lf in _wind_leaves:
			var lx := roundf(float(lf["x"]))
			if lx < 4.0 or lx > WINDOW_BASE_SIZE.x - 4.0:
				continue
			var ly := roundf(float(lf["y"]) + sin(_anim_time * 3.8 + float(lf["phase"])) * 4.0)
			exterior_fx.draw_rect(Rect2(lx, ly, 2.0, 1.0), leaf_col)


func _draw_luminous_cross_fx() -> void:
	if _cover_act >= 3:
		return
	var flash_scale := 0.35 if GameState.setting_flash_reduction else 1.0
	var base_strength := 0.12 if _cover_period == "morning" else (0.42 if _cover_period == "afternoon" else 0.85)
	var pulse := (0.85 + 0.15 * sin(_anim_time * 2.1)) * base_strength + _cross_pulse * 0.75 * flash_scale
	if pulse <= 0.10:
		return

	var c_snap := CROSS_CENTER.round()
	var s_snap := SHAFT_CROSS_CENTER.round()
	var glow_col := Color(1.0, 0.94, 0.68, clampf(pulse * 0.18, 0.0, 0.30))
	if _cover_corrupted:
		glow_col = Color(0.84, 0.76, 1.0, clampf(pulse * 0.22, 0.0, 0.32))

	if _cover_period != "morning" or _cross_pulse > 0.05:
		exterior_fx.draw_circle(c_snap, 22.0 + _cross_pulse * 10.0, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 0.42))
		exterior_fx.draw_circle(c_snap, 12.0 + _cross_pulse * 5.0, glow_col)
		if _cover_period == "night":
			exterior_fx.draw_circle(s_snap, 26.0 + _cross_pulse * 8.0, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 0.35))
			var beam_alpha := clampf(pulse * 0.09, 0.0, 0.16)
			exterior_fx.draw_rect(Rect2(c_snap.x - 3.0, 0.0, 6.0, maxf(0.0, c_snap.y - 14.0)), Color(glow_col.r, glow_col.g, glow_col.b, beam_alpha))


func _draw_distant_smoke(origin: Vector2) -> void:
	if not _cover_corrupted:
		return
	var o_snap := origin.round()
	var col_light := Color(0.56, 0.48, 0.74, 0.45)
	for sw in _smoke_wisps:
		var t_w: float = float(sw["t"])
		var ph: float = float(sw["phase"])
		var wy := o_snap.y - 6.0 - t_w * 42.0
		var wx := o_snap.x + float(sw["drift_x"]) * t_w + sin(_anim_time * 1.4 + ph + t_w * 3.2) * 10.0
		var p_snap := Vector2(
			clampf(roundf(wx), 40.0, WINDOW_BASE_SIZE.x - 40.0),
			clampf(roundf(wy), 140.0, 270.0)
		)
		var fade_w := sin(clampf(t_w, 0.0, 1.0) * PI)
		if fade_w < 0.15:
			continue
		var w_size := Vector2(4.0, 2.0) if (bool(sw["wide"]) and t_w < 0.62) else Vector2(2.0, 2.0)
		exterior_fx.draw_rect(Rect2(p_snap, w_size), Color(col_light.r, col_light.g, col_light.b, col_light.a * fade_w))


func _draw_ambient_fx() -> void:
	if ambient_fx == null:
		return

	var cover_shift := _get_snapped_cover_shift()

	# 1. Degradê suave nas extremidades superior e inferior para leitura limpa do título e da barra minimalista
	var top_col := Color(0.04, 0.09, 0.18, 0.22) if _cover_period == "morning" else (Color(0.14, 0.07, 0.12, 0.22) if _cover_period == "afternoon" else Color(0.02, 0.03, 0.08, 0.18))
	var top_zero := Color(top_col.r, top_col.g, top_col.b, 0.0)
	ambient_fx.draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(640.0, 0.0), Vector2(640.0, 84.0), Vector2(0.0, 84.0)]),
		PackedColorArray([top_col, top_col, top_zero, top_zero])
	)
	var bot_col := Color(0.02, 0.03, 0.06, 0.26)
	var bot_zero := Color(bot_col.r, bot_col.g, bot_col.b, 0.0)
	ambient_fx.draw_polygon(
		PackedVector2Array([Vector2(0.0, 286.0), Vector2(640.0, 286.0), Vector2(640.0, 360.0), Vector2(0.0, 360.0)]),
		PackedColorArray([bot_zero, bot_zero, bot_col, bot_col])
	)

	# 2. Motas atmosféricas interativas (douradas à Tarde, frias à Noite, cinzas no Ato 3)
	for dm in _dust_motes:
		var base: Vector2 = dm["base"]
		var amp: Vector2 = dm["amp"]
		var sp: float = float(dm["speed"])
		var ph: float = float(dm["phase"])
		var disp: Vector2 = dm["disp"]
		var depth: float = float(dm["depth"])
		var pos := (Vector2(
			base.x + sin(_anim_time * sp + ph) * amp.x,
			base.y + cos(_anim_time * sp * 0.8 + ph) * amp.y
		) + disp + cover_shift * depth).round()

		var glow := clampf(0.28 + 0.56 * sin(_anim_time * 1.9 + ph * 1.5), 0.12, 0.88)
		var col: Color
		if bool(dm.get("is_ash", false)):
			col = Color(0.74, 0.78, 0.84, glow * 0.42)
		elif _cover_corrupted:
			col = Color(0.76, 0.72, 0.98, glow * 0.56)
		elif _cover_period == "afternoon":
			col = Color(1.0, 0.82, 0.42, glow * 0.70)
		elif _cover_period == "night":
			col = Color(0.68, 0.84, 0.98, glow * 0.50)
		else:
			col = Color(0.92, 0.98, 1.0, glow * 0.56)
		ambient_fx.draw_rect(Rect2(pos, Vector2(2.0, 2.0)), col)

	# 3. Cintilação sutil na Cruz ao passar o mouse sobre a Torre
	if _hovered_target == "cross":
		var hl_pos := (CROSS_CENTER + cover_shift + Vector2(-2.0, -24.0)).round()
		var pulse_h := 0.40 + 0.25 * sin(_anim_time * 5.0)
		ambient_fx.draw_rect(Rect2(hl_pos, Vector2(4.0, 2.0)), Color(1.0, 0.98, 0.82, pulse_h))


func _sync_hand_cursor_position() -> void:
	if hand_cursor == null or _selected_index < 0 or _selected_index >= _buttons.size():
		return
	var btn := _buttons[_selected_index]
	if btn == null or not btn.is_inside_tree():
		return
	var modal_open := _is_any_modal_open()
	hand_cursor.visible = not modal_open
	if not modal_open:
		var bob := 2.0 if int(fmod(_anim_time * 4.0, 2.0)) == 1 else 0.0
		var pos := btn.global_position
		hand_cursor.position = Vector2(roundf(pos.x + bob), roundf(pos.y + (btn.size.y - 12.0) * 0.5))


func _apply_harmonized_bar_style() -> void:
	var bar_bg: Color
	var bar_border: Color
	var sep_col: Color
	if _cover_act >= 3:
		bar_bg = Color(0.09, 0.10, 0.11, 0.80)
		bar_border = Color(0.72, 0.74, 0.78, 0.44)
		sep_col = Color(0.80, 0.82, 0.86, 0.34)
	elif _cover_corrupted:
		bar_bg = Color(0.11, 0.06, 0.16, 0.80)
		bar_border = Color(0.74, 0.60, 0.94, 0.50)
		sep_col = Color(0.84, 0.74, 1.0, 0.38)
	elif _cover_period == "afternoon":
		bar_bg = Color(0.14, 0.08, 0.10, 0.74)
		bar_border = Color(0.96, 0.74, 0.52, 0.45)
		sep_col = Color(1.0, 0.84, 0.66, 0.34)
	elif _cover_period == "night":
		bar_bg = Color(0.04, 0.06, 0.13, 0.76)
		bar_border = Color(0.68, 0.78, 0.96, 0.42)
		sep_col = Color(0.82, 0.88, 1.0, 0.34)
	else:
		bar_bg = Color(0.06, 0.11, 0.19, 0.72)
		bar_border = Color(0.76, 0.88, 0.98, 0.42)
		sep_col = Color(0.84, 0.93, 1.0, 0.34)

	if menu_container:
		var bar_style := StyleBoxFlat.new()
		bar_style.bg_color = bar_bg
		bar_style.border_color = bar_border
		bar_style.set_border_width_all(1)
		bar_style.set_corner_radius_all(1)
		bar_style.content_margin_left = 10.0
		bar_style.content_margin_right = 10.0
		bar_style.content_margin_top = 4.0
		bar_style.content_margin_bottom = 4.0
		menu_container.add_theme_stylebox_override("panel", bar_style)
	if menu_vbox:
		for child in menu_vbox.get_children():
			if child.name.begins_with("Sep"):
				var line := child.get_node_or_null("Line") as ColorRect
				if line:
					line.color = sep_col


func _apply_omori_styles() -> void:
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
	extra.text = "Tipografia UI: OMORI_GAME / OMORI_GAME2 com extensão vetorial PT-BR e pixel art autoral."
	credits_list.add_child(extra)


func _check_save_state() -> void:
	var has_save: bool = GameState.has_any_save() if GameState.has_method("has_any_save") else GameState.has_save_file()
	btn_load_game.disabled = not has_save
	if has_save:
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

	var state: Dictionary = _detect_saved_cover_state()
	_cover_period = str(state.get("period", "morning"))
	_cover_act = int(state.get("act", 1))
	_cover_corrupted = bool(state.get("corrupted", false))
	_apply_cover_period_texture()
	_init_ambient_elements()
	_sync_cover_visual_uniforms()
	_sync_title_ambience()


func _refresh_button_colors() -> void:
	for i in range(_buttons.size()):
		var btn := _buttons[i]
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


func _input(event: InputEvent) -> void:
	if _is_any_modal_open():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var local_pt := get_local_mouse_position()
			if menu_container and menu_container.get_global_rect().has_point(local_pt):
				return
			if not trigger_cover_interaction_at(local_pt).is_empty():
				_consume_input()


func _unhandled_input(event: InputEvent) -> void:
	if save_load_panel and save_load_panel.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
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
		elif event.keycode in [KEY_UP, KEY_W, KEY_LEFT, KEY_A]:
			_consume_input()
			_move_focus(-1)
		elif event.keycode in [KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D]:
			_consume_input()
			_move_focus(1)
		elif event.keycode in [KEY_E, KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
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
	_play_sfx("ui_move")


func _on_button_mouse_entered(idx: int) -> void:
	if not _buttons[idx].disabled and not _is_any_modal_open():
		if _selected_index != idx:
			_selected_index = idx
			_buttons[idx].grab_focus()
			_refresh_button_colors()
			_play_sfx("ui_move")


func _on_button_focused(idx: int) -> void:
	_selected_index = idx
	_refresh_button_colors()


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
