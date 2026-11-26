extends Control

const SANTELMO_TEX: Texture2D = preload("res://assets/enemies/santelmo.png")
const VIEWPORT_BASE := Vector2(640.0, 360.0)
const HUWAG_BODY_RECT := Rect2(460.0, 156.0, 52.0, 128.0)
const HUWAG_REFLECTION_POS := Vector2(486.0, 342.0)
const GUARDIAN_DEEP_POS := Vector2(362.0, 282.0)

var _lagoon_water_poly: PackedVector2Array = PackedVector2Array([
	Vector2(284.0, 188.0),
	Vector2(522.0, 188.0),
	Vector2(534.0, 242.0),
	Vector2(516.0, 266.0),
	Vector2(422.0, 272.0),
	Vector2(418.0, 304.0),
	Vector2(488.0, 326.0),
	Vector2(548.0, 358.0),
	Vector2(168.0, 358.0),
	Vector2(182.0, 302.0),
	Vector2(236.0, 248.0),
])

@onready var backdrop_rect: ColorRect = get_node_or_null("Backdrop") as ColorRect
@onready var cover_art: TextureRect = $CoverArt
@onready var mist_overlay: ColorRect = $MistOverlay
@onready var ambient_fx: Control = $AmbientFX
@onready var title_label: Label = $HeaderBox/TitleLabel
@onready var subtitle_label: Label = $HeaderBox/SubtitleLabel
@onready var menu_container: PanelContainer = $MenuContainer
@onready var menu_vbox: VBoxContainer = $MenuContainer/MenuVBox
@onready var btn_new_game: Button = $MenuContainer/MenuVBox/BtnNewGame
@onready var btn_continue: Button = $MenuContainer/MenuVBox/BtnContinue
@onready var btn_load_game: Button = $MenuContainer/MenuVBox/BtnLoadGame
@onready var btn_options: Button = $MenuContainer/MenuVBox/BtnOptions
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

# Estado narrativo e interativo da capa da Clareira da Lagoa
var _cover_act: int = 1
var _cover_corrupted: bool = false
var _mouse_pos: Vector2 = Vector2(320.0, 180.0)
var _parallax_norm: Vector2 = Vector2.ZERO
var _hovering_interactive: bool = false

var _fireflies: Array[Dictionary] = []
var _santelmos: Array[Dictionary] = []
var _forest_eyes: Array[Dictionary] = []
var _water_ripples: Array[Dictionary] = []
var _spark_bursts: Array[Dictionary] = []

var _shader_ripple_uv: Vector2 = Vector2(0.66, 0.78)
var _shader_ripple_age: float = 99.0
var _reflection_pulse: float = 0.0
var _spark_emit_accum: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	options_modal.visible = false
	credits_modal.visible = false
	if backdrop_rect:
		backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cover_art:
		cover_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mist_overlay:
		mist_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if save_load_panel:
		save_load_panel.visible = false
		save_load_panel.slot_action_completed.connect(_on_slot_loaded)
		save_load_panel.panel_closed.connect(func():
			_check_save_state()
			if btn_load_game:
				btn_load_game.grab_focus()
		)

	fade_overlay.visible = false
	fade_overlay.color = Color(0, 0, 0, 0)

	_buttons = [btn_new_game, btn_continue, btn_load_game, btn_options, btn_music_credits, btn_exit]
	var empty_style := StyleBoxEmpty.new()
	for i in range(_buttons.size()):
		var btn := _buttons[i]
		_base_texts.append(btn.text)
		btn.text = "      " + _base_texts[i]
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(st, empty_style)
		btn.mouse_entered.connect(_on_button_mouse_entered.bind(i))
		btn.focus_entered.connect(_on_button_focused.bind(i))

	btn_new_game.pressed.connect(_on_new_game_pressed)
	btn_continue.pressed.connect(_on_continue_pressed)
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
	var result := {"act": 1, "corrupted": false}
	var has_save: bool = GameState.has_any_save() if GameState.has_method("has_any_save") else GameState.has_save_file()
	if not has_save:
		return result

	var s: Dictionary = GameState.get_save_summary()
	var ato := clampi(int(s.get("ato", 1)), 1, 3)
	var corrupted := bool(s.get("corrupted", false))

	# Verifica também switches canônicas de dose alta / percepção no arquivo JSON mais recente
	var raw_dict := _read_latest_save_raw_dict()
	if not raw_dict.is_empty():
		var sw: Dictionary = raw_dict.get("switches", {})
		var vars: Dictionary = raw_dict.get("variables", {})
		var p_mode: int = int(raw_dict.get("perception_mode", 0))
		if p_mode == GameState.PerceptionMode.UNFILTERED_ACT3 or bool(sw.get("022_Ato3_iniciado", false)):
			ato = 3
		elif ato < 3:
			var high_dose := bool(sw.get("006b_Dose_maior_pilulas", false)) or bool(sw.get("006b_Mayor_Dose_Tomada", false))
			var nurse_rev := bool(sw.get("006d_Enfermeira_reverteu_dose", false))
			if (high_dose and not nurse_rev) or int(vars.get("Intoxicacao", 0)) >= 2:
				corrupted = true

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


func apply_cover_act_preview(act: int, corrupted: bool = false) -> void:
	_cover_act = clampi(act, 1, 3)
	_cover_corrupted = corrupted and _cover_act < 3
	_shader_ripple_age = 99.0
	_reflection_pulse = 0.0
	_init_ambient_elements()
	_sync_cover_visual_uniforms()
	_sync_title_ambience()
	if ambient_fx:
		ambient_fx.queue_redraw()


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
	else:
		am.play_ambience("night_ambience", -13.5)


func _init_ambient_elements() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 941122 + _cover_act * 137 + (31 if _cover_corrupted else 0)

	_fireflies.clear()
	_santelmos.clear()
	_forest_eyes.clear()
	_water_ripples.clear()
	_spark_bursts.clear()

	var particle_count := 16 if _cover_act >= 3 else (24 if _cover_corrupted else 18)
	for i in range(particle_count):
		var min_y: float = 28.0 if _cover_act >= 3 else 138.0
		_fireflies.append({
			"base": Vector2(rng.randf_range(210.0, 620.0), rng.randf_range(min_y, 336.0)),
			"amp": Vector2(rng.randf_range(6.0, 17.0), rng.randf_range(4.0, 12.0)),
			"speed": rng.randf_range(0.45, 1.25),
			"phase": rng.randf_range(0.0, TAU),
			"disp": Vector2.ZERO,
			"vel": Vector2.ZERO,
			"depth": rng.randf_range(0.65, 1.45),
			"is_ember": (_cover_act < 3) and (i % (2 if _cover_corrupted else 4) == 0),
			"is_ash": _cover_act >= 3,
		})

	if _cover_act < 3:
		# Santelmos flutuando suavemente sobre a Lagoa Espelhada
		var santelmo_anchors: Array[Vector2] = [
			Vector2(304.0, 258.0),
			Vector2(386.0, 218.0),
			Vector2(422.0, 270.0),
		]
		if _cover_corrupted:
			santelmo_anchors.append(Vector2(342.0, 298.0))

		for idx in range(santelmo_anchors.size()):
			var home := santelmo_anchors[idx]
			_santelmos.append({
				"home": home,
				"pos": home,
				"nudge": Vector2.ZERO,
				"phase": float(idx) * 1.85 + 0.4,
				"hover": 0.0,
				"flare": 0.0,
			})

		# Olhos tímidos nas copas escuras e fendas rochosas: piscam e se escondem ao passar o cursor
		var base_eyes: Array[Dictionary] = [
			{"pos": Vector2(185.0, 108.0), "phase": 0.6, "spread": 5.0, "hide_cd": 0.0, "scared": 0.0},
			{"pos": Vector2(286.0, 106.0), "phase": 2.3, "spread": 5.0, "hide_cd": 0.0, "scared": 0.0},
			{"pos": Vector2(394.0, 164.0), "phase": 4.1, "spread": 4.0, "hide_cd": 0.0, "scared": 0.0},
			{"pos": Vector2(598.0, 142.0), "phase": 5.2, "spread": 5.0, "hide_cd": 0.0, "scared": 0.0},
		]
		if _cover_corrupted:
			base_eyes.append_array([
				{"pos": Vector2(142.0, 68.0), "phase": 1.4, "spread": 5.0, "hide_cd": 0.0, "scared": 0.0},
				{"pos": Vector2(332.0, 156.0), "phase": 3.2, "spread": 4.0, "hide_cd": 0.0, "scared": 0.0},
				{"pos": Vector2(572.0, 206.0), "phase": 0.9, "spread": 5.0, "hide_cd": 0.0, "scared": 0.0},
			])
		_forest_eyes = base_eyes


func _sync_cover_visual_uniforms() -> void:
	var vhs_on := 1.0 if GameState.setting_vhs_effects else 0.0
	var flash_scale := 0.35 if GameState.setting_flash_reduction else 1.0

	if cover_art and cover_art.material is ShaderMaterial:
		var sm := cover_art.material as ShaderMaterial
		var sat := 1.0
		var tint := Vector3(1.0, 1.0, 1.0)
		var wave_str := 1.0
		if _cover_act >= 3:
			sat = 0.14
			tint = Vector3(0.86, 0.89, 0.93)
			wave_str = 0.22
		elif _cover_corrupted:
			sat = 1.08
			tint = Vector3(1.04, 0.94, 1.06)
			wave_str = 1.28
		elif _cover_act == 2:
			sat = 0.96
			tint = Vector3(0.98, 0.97, 1.03)
			wave_str = 1.08

		sm.set_shader_parameter("saturation", sat)
		sm.set_shader_parameter("mood_tint", tint)
		sm.set_shader_parameter("water_wave_strength", wave_str)
		sm.set_shader_parameter("ripple_uv", _shader_ripple_uv)
		sm.set_shader_parameter("ripple_age", _shader_ripple_age)
		sm.set_shader_parameter("pulse_amount", _reflection_pulse * flash_scale)
		sm.set_shader_parameter("vhs_enabled", vhs_on)

	if mist_overlay and mist_overlay.material is ShaderMaterial:
		var mm := mist_overlay.material as ShaderMaterial
		if _cover_act >= 3:
			mm.set_shader_parameter("fog_color", Color(0.50, 0.53, 0.57, 0.42))
			mm.set_shader_parameter("fog_density", 0.24)
			mm.set_shader_parameter("distortion_mix", 0.0)
		elif _cover_corrupted:
			mm.set_shader_parameter("fog_color", Color(0.24, 0.26, 0.40, 0.44))
			mm.set_shader_parameter("fog_density", 0.23)
			mm.set_shader_parameter("distortion_mix", 0.48 if GameState.setting_vhs_effects else 0.15)
		else:
			mm.set_shader_parameter("fog_color", Color(0.20, 0.31, 0.43, 0.40))
			mm.set_shader_parameter("fog_density", 0.16)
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
		cover_art.position.x = -8.0 - _parallax_norm.x * 4.4 + sin(_anim_time * 0.22) * 1.6
		cover_art.position.y = -6.0 - _parallax_norm.y * 2.6 + cos(_anim_time * 0.17) * 1.2

	if mist_overlay:
		mist_overlay.position.x = -_parallax_norm.x * 2.2
		mist_overlay.position.y = -_parallax_norm.y * 1.4

	_update_interactive_world(delta, modal_open)
	_sync_cover_visual_uniforms()

	if ambient_fx:
		ambient_fx.queue_redraw()
	_sync_hand_cursor_position()


func _update_interactive_world(delta: float, modal_open: bool) -> void:
	if _shader_ripple_age < 10.0:
		_shader_ripple_age += delta
	if _reflection_pulse > 0.0:
		_reflection_pulse = maxf(0.0, _reflection_pulse - delta * 0.88)

	# 1. Partículas (vaga-lumes / brasas ou cinzas frias no Ato 3) desviam suavemente do cursor
	for ff in _fireflies:
		var is_ash := bool(ff.get("is_ash", false))
		var base: Vector2 = ff["base"]
		var amp: Vector2 = ff["amp"]
		var sp: float = float(ff["speed"])
		var ph: float = float(ff["phase"])
		var disp: Vector2 = ff["disp"]
		var vel: Vector2 = ff["vel"]

		if is_ash:
			base.y += delta * (7.5 + sp * 4.5)
			base.x += sin(_anim_time * 0.6 + ph) * delta * 3.5
			if base.y > 352.0:
				base.y = 16.0
			ff["base"] = base

		var natural_pos := Vector2(
			base.x + sin(_anim_time * sp + ph) * amp.x,
			base.y + cos(_anim_time * sp * 0.8 + ph) * amp.y
		)
		var world_pos := natural_pos + disp
		if not modal_open:
			var to_particle := world_pos - _mouse_pos
			var dist := to_particle.length()
			if dist > 0.5 and dist < 68.0:
				var strength := (1.0 - dist / 68.0)
				var dir := to_particle / dist
				var swirl := Vector2(-dir.y, dir.x) * 0.42
				vel += (dir + swirl) * (155.0 * strength * delta)

		vel = vel.lerp(-disp * 3.4, clampf(delta * 4.2, 0.0, 1.0))
		disp = (disp + vel * delta).limit_length(38.0)
		ff["disp"] = disp
		ff["vel"] = vel

	# 2. Santelmos sobre o espelho d'água: flutuam, reagem ao hover e soltam faíscas
	var near_any_santelmo := false
	_spark_emit_accum += delta
	for st in _santelmos:
		var home: Vector2 = st["home"]
		var ph: float = float(st["phase"])
		var nudge: Vector2 = st["nudge"]
		var hover: float = float(st["hover"])
		var flare: float = maxf(0.0, float(st["flare"]) - delta * 1.9)

		var orbit := Vector2(
			sin(_anim_time * 0.92 + ph) * 9.0,
			cos(_anim_time * 1.35 + ph * 1.3) * 4.5
		)
		var cur_pos := home + orbit + nudge
		var d_mouse := (cur_pos - _mouse_pos).length()
		if not modal_open and d_mouse < 44.0:
			near_any_santelmo = true
			hover = minf(1.0, hover + delta * 5.0)
			if d_mouse > 1.0:
				var away := (cur_pos - _mouse_pos) / d_mouse
				nudge = (nudge + away * delta * 34.0).limit_length(16.0)
			if _spark_emit_accum >= 0.09:
				_spawn_spark(cur_pos + Vector2(0.0, -4.0), 1)
		else:
			hover = maxf(0.0, hover - delta * 3.2)

		nudge = nudge.lerp(Vector2.ZERO, clampf(delta * 2.2, 0.0, 1.0))
		st["nudge"] = nudge
		st["pos"] = home + orbit + nudge
		st["hover"] = hover
		st["flare"] = flare

	if _spark_emit_accum >= 0.09:
		_spark_emit_accum = 0.0

	# 3. Olhos espiando na mata: piscam e se escondem rápido se o cursor chegar perto
	for ey in _forest_eyes:
		var hide_cd: float = maxf(0.0, float(ey["hide_cd"]) - delta)
		var scared: float = float(ey["scared"])
		var base_ep: Vector2 = ey["pos"]
		var ep: Vector2 = base_ep - _parallax_norm * 3.0
		if not modal_open and hide_cd <= 0.0 and ep.distance_to(_mouse_pos) < 54.0:
			hide_cd = 4.2
			scared = 1.0
		else:
			scared = maxf(0.0, scared - delta * 3.5)
		ey["hide_cd"] = hide_cd
		ey["scared"] = scared

	# 4. Ondas concêntricas na superfície da lagoa
	for i in range(_water_ripples.size() - 1, -1, -1):
		var rp: Dictionary = _water_ripples[i]
		rp["age"] = float(rp["age"]) + delta
		if float(rp["age"]) >= float(rp["duration"]):
			_water_ripples.remove_at(i)

	# 5. Faíscas pixeladas ascendentes
	for i in range(_spark_bursts.size() - 1, -1, -1):
		var spk: Dictionary = _spark_bursts[i]
		var spk_pos: Vector2 = spk["pos"]
		var spk_vel: Vector2 = spk["vel"]
		spk["age"] = float(spk["age"]) + delta
		spk["pos"] = spk_pos + spk_vel * delta
		if float(spk["age"]) >= float(spk["life"]):
			_spark_bursts.remove_at(i)

	# Feedback discreto de cursor quando estiver sobre a lagoa ou um Santelmo
	var over_menu: bool = menu_container != null and menu_container.get_global_rect().has_point(_mouse_pos)
	_hovering_interactive = (not modal_open) and (not over_menu) and (near_any_santelmo or _is_point_in_lagoon(_mouse_pos))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hovering_interactive else Control.CURSOR_ARROW


func _is_point_in_lagoon(pt: Vector2) -> bool:
	if HUWAG_BODY_RECT.has_point(pt):
		return false
	return Geometry2D.is_point_in_polygon(pt, _lagoon_water_poly)


func _find_santelmo_near(pt: Vector2, radius: float = 26.0) -> int:
	for idx in range(_santelmos.size()):
		var spos: Vector2 = _santelmos[idx]["pos"]
		if spos.distance_to(pt) <= radius:
			return idx
	return -1


func _spawn_spark(origin: Vector2, count: int) -> void:
	for i in range(count):
		var angle := -PI * 0.5 + randf_range(-0.85, 0.85)
		var spd := randf_range(14.0, 34.0)
		_spark_bursts.append({
			"pos": origin + Vector2(randf_range(-3.0, 3.0), randf_range(-2.0, 2.0)),
			"vel": Vector2(cos(angle) * spd, sin(angle) * spd - 10.0),
			"age": 0.0,
			"life": randf_range(0.35, 0.75),
			"warm": i % 3 != 0,
		})


func trigger_lagoon_interaction_at(click_pos: Vector2) -> bool:
	var hit_santelmo := _find_santelmo_near(click_pos, 28.0)
	var in_water := _is_point_in_lagoon(click_pos)
	if hit_santelmo == -1 and not in_water:
		return false

	var ripple_origin: Vector2 = click_pos
	if hit_santelmo != -1:
		var st: Dictionary = _santelmos[hit_santelmo]
		st["flare"] = 1.0
		var spos: Vector2 = st["pos"]
		_spawn_spark(spos, 8)
		ripple_origin = Vector2(spos.x, clampf(spos.y + 20.0, 208.0, 344.0))
		_play_sfx_subtle("fire_douse", -15.0, 1.08)

	if _water_ripples.size() >= 6:
		_water_ripples.pop_front()
	_water_ripples.append({
		"pos": ripple_origin,
		"age": 0.0,
		"duration": 1.45,
		"max_rx": 46.0 if hit_santelmo == -1 else 56.0,
	})

	_shader_ripple_uv = (ripple_origin / VIEWPORT_BASE).clamp(Vector2.ZERO, Vector2.ONE)
	_shader_ripple_age = 0.0
	_reflection_pulse = 0.45 if GameState.setting_flash_reduction else 1.0
	_sync_cover_visual_uniforms()

	_play_sfx_subtle("water_splash", -13.5, randf_range(0.92, 1.08))
	if GameState.setting_vhs_effects and _cover_act < 3:
		_play_sfx_subtle("eye_open", -18.5, 0.88)
	return true


func _draw_ambient_fx() -> void:
	if ambient_fx == null:
		return

	var px_shift := (_parallax_norm * Vector2(-5.5, -3.2)).round()

	# 1. Anéis concêntricos pixelados na água (perspectiva 3/4 da lagoa)
	for rp in _water_ripples:
		var t: float = clampf(float(rp["age"]) / float(rp["duration"]), 0.0, 1.0)
		var fade := (1.0 - t) * (1.0 - t)
		var center: Vector2 = (rp["pos"] as Vector2 + px_shift * 0.85).round()
		var rx: float = lerpf(5.0, float(rp["max_rx"]), ease(t, 0.45))
		var ry: float = rx * 0.36
		var ring_col := Color(0.46, 0.86, 0.96, 0.56 * fade)
		if _cover_act >= 3:
			ring_col = Color(0.72, 0.76, 0.82, 0.42 * fade)
		elif _reflection_pulse > 0.25:
			ring_col = ring_col.lerp(Color(0.98, 0.64, 0.30, 0.62 * fade), 0.45)
		_draw_pixel_ellipse(center, rx, ry, ring_col, 24)
		if rx > 14.0:
			_draw_pixel_ellipse(center, rx * 0.58, ry * 0.58, Color(ring_col.r, ring_col.g, ring_col.b, ring_col.a * 0.55), 18)

	# 2. Vislumbre psicológico sutil no espelho d'água ao clicar na lagoa
	if _reflection_pulse > 0.02:
		var p_alpha: float = _reflection_pulse * (0.38 if GameState.setting_flash_reduction else 0.72)
		var refl_center: Vector2 = (HUWAG_REFLECTION_POS + px_shift * 0.82).round()
		var wobble: float = roundf(sin(_anim_time * 18.0) * (1.0 if GameState.setting_vhs_effects else 0.0))

		if _cover_act >= 3:
			# Ato 3: reflexo cru e silencioso na água parada
			var stark_col := Color(0.84, 0.88, 0.94, p_alpha * 0.38)
			ambient_fx.draw_rect(Rect2(refl_center + Vector2(-7.0, -10.0), Vector2(14.0, 22.0)), Color(0.72, 0.76, 0.82, p_alpha * 0.14))
			ambient_fx.draw_rect(Rect2(refl_center + Vector2(-4.0, -4.0), Vector2(2.0, 2.0)), stark_col)
			ambient_fx.draw_rect(Rect2(refl_center + Vector2(2.0, -4.0), Vector2(2.0, 2.0)), stark_col)
		else:
			# Atos 1–2: brilho fugaz no reflexo de Huwag sob o píer + olhos âmbar submersos da Guardiã no centro da lagoa
			var glint_col := Color(0.98, 0.56, 0.26, p_alpha * 0.62)
			ambient_fx.draw_rect(Rect2(refl_center + Vector2(-5.0 + wobble, -6.0), Vector2(2.0, 2.0)), glint_col)
			ambient_fx.draw_rect(Rect2(refl_center + Vector2(3.0 + wobble, -6.0), Vector2(2.0, 2.0)), glint_col)
			ambient_fx.draw_circle(refl_center, 11.0, Color(0.88, 0.34, 0.28, p_alpha * 0.12))

			var deep_center := (GUARDIAN_DEEP_POS + px_shift * 0.85).round()
			var guard_col := Color(0.96, 0.74, 0.34, p_alpha * 0.52)
			ambient_fx.draw_circle(deep_center, 9.0, Color(0.24, 0.76, 0.88, p_alpha * 0.14))
			ambient_fx.draw_rect(Rect2(deep_center + Vector2(-5.0, 0.0), Vector2(2.0, 2.0)), guard_col)
			ambient_fx.draw_rect(Rect2(deep_center + Vector2(3.0, 0.0), Vector2(2.0, 2.0)), guard_col)

	# 3. Santelmos (espíritos de fogo do jogo) + reflexo espelhado na água
	if SANTELMO_TEX != null:
		var tex_sz := SANTELMO_TEX.get_size()
		for st in _santelmos:
			var spos := ((st["pos"] as Vector2) + px_shift * 0.95).round()
			var ph: float = float(st["phase"])
			var hover: float = float(st["hover"])
			var flare: float = float(st["flare"])
			var pulse := 0.78 + 0.22 * sin(_anim_time * 5.2 + ph)
			var scale_f := 0.62 + hover * 0.14 + flare * 0.22

			# Reflexo invertido na água logo abaixo
			var refl_pos: Vector2 = Vector2(spos.x + roundf(sin(_anim_time * 3.4 + ph) * 1.5), clampf(spos.y + 22.0, 208.0, 344.0))
			var refl_size := (tex_sz * Vector2(scale_f * 0.85, scale_f * 0.52)).round()
			ambient_fx.draw_circle(refl_pos, 7.0 + flare * 5.0, Color(0.98, 0.58, 0.22, (0.14 + flare * 0.16) * pulse))
			ambient_fx.draw_texture_rect(
				SANTELMO_TEX,
				Rect2((refl_pos - refl_size * 0.5).round(), Vector2(refl_size.x, -refl_size.y)),
				false,
				Color(0.88, 0.66, 0.42, (0.30 + hover * 0.14) * pulse)
			)

			# Halo sutil + sprite crisp do Santelmo
			var draw_sz := (tex_sz * scale_f).round()
			ambient_fx.draw_circle(spos, 8.5 + hover * 3.5 + flare * 6.0, Color(1.0, 0.58, 0.20, (0.16 + hover * 0.10 + flare * 0.18) * pulse))
			ambient_fx.draw_texture_rect(
				SANTELMO_TEX,
				Rect2((spos - draw_sz * 0.5).round(), draw_sz),
				false,
				Color(1.0, 0.96, 0.90, clampf(0.88 + hover * 0.12, 0.0, 1.0))
			)

	# 4. Vaga-lumes / brasas (ou cinzas frias no Ato 3)
	for ff in _fireflies:
		var base: Vector2 = ff["base"]
		var amp: Vector2 = ff["amp"]
		var sp: float = float(ff["speed"])
		var ph: float = float(ff["phase"])
		var disp: Vector2 = ff["disp"]
		var depth: float = float(ff["depth"])
		var pos := (Vector2(
			base.x + sin(_anim_time * sp + ph) * amp.x,
			base.y + cos(_anim_time * sp * 0.8 + ph) * amp.y
		) + disp + px_shift * depth).round()

		var glow := clampf(0.35 + 0.55 * sin(_anim_time * 2.2 + ph * 1.7), 0.12, 0.94)
		var col: Color
		if bool(ff.get("is_ash", false)):
			col = Color(0.74, 0.78, 0.84, glow * 0.42)
		elif bool(ff["is_ember"]):
			col = Color(1.0, 0.62, 0.24, glow * 0.72)
		else:
			col = Color(0.62, 0.94, 0.88, glow * 0.66)

		if not bool(ff.get("is_ash", false)):
			ambient_fx.draw_rect(Rect2(pos - Vector2(1.0, 1.0), Vector2(4.0, 4.0)), Color(col.r, col.g, col.b, glow * 0.14))
		ambient_fx.draw_rect(Rect2(pos, Vector2(2.0, 2.0)), col)

	# 5. Faíscas emitidas pelos Santelmos ao interagir
	for spk in _spark_bursts:
		var t_s: float = clampf(1.0 - float(spk["age"]) / float(spk["life"]), 0.0, 1.0)
		var spos_s := ((spk["pos"] as Vector2) + px_shift).round()
		var scol := Color(1.0, 0.78, 0.34, t_s * 0.9) if bool(spk["warm"]) else Color(0.48, 0.90, 0.98, t_s * 0.85)
		ambient_fx.draw_rect(Rect2(spos_s, Vector2(2.0, 2.0)), scol)

	# 6. Olhos discretos escondidos na mata (piscam e se escondem ao aproximar o cursor)
	for ey in _forest_eyes:
		if float(ey["hide_cd"]) > 0.0 and float(ey["scared"]) <= 0.02:
			continue
		var cycle := fmod(_anim_time + float(ey["phase"]), 6.4)
		if cycle > 3.6 and float(ey["scared"]) <= 0.02:
			continue
		var blink_close := (cycle > 1.8 and cycle < 1.95)
		if blink_close and float(ey["scared"]) <= 0.02:
			continue

		var fade := sin(clampf(cycle / 3.6, 0.0, 1.0) * PI)
		if float(ey["scared"]) > 0.02:
			fade = float(ey["scared"])
		var ep := ((ey["pos"] as Vector2) + px_shift * 0.55).round()
		var sp_x: float = float(ey["spread"])
		var eye_col := Color(0.94, 0.72, 0.44, 0.52 * fade) if _cover_corrupted else Color(0.80, 0.88, 0.96, 0.40 * fade)
		var h_px: float = 1.0 if float(ey["scared"]) > 0.25 else 2.0
		ambient_fx.draw_rect(Rect2(ep + Vector2(-roundf(sp_x * 0.5), 0.0), Vector2(2.0, h_px)), eye_col)
		ambient_fx.draw_rect(Rect2(ep + Vector2(roundf(sp_x * 0.5), 0.0), Vector2(2.0, h_px)), eye_col)


func _draw_pixel_ellipse(center: Vector2, rx: float, ry: float, col: Color, segments: int) -> void:
	for i in range(segments):
		if i % 3 == 2:
			continue
		var a0 := TAU * float(i) / float(segments)
		var p := (center + Vector2(cos(a0) * rx, sin(a0) * ry)).round()
		ambient_fx.draw_rect(Rect2(p, Vector2(2.0, 1.0)), col)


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
		hand_cursor.position = Vector2(pos.x + 2.0 + bob, pos.y + (btn.size.y - 12.0) * 0.5)


func _apply_omori_styles() -> void:
	var pal := HuwagUiTheme.get_palette("normal")
	if menu_container:
		menu_container.add_theme_stylebox_override("panel", HuwagUiTheme.make_omori_box_style(pal["bg"], pal["border"], 12, 10, 3))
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
	btn_continue.disabled = not has_save
	btn_load_game.disabled = not has_save
	if has_save:
		var s: Dictionary = GameState.get_save_summary()
		var place := str(s.get("place", "Quarto de Huwag"))
		var hhmm := str(s.get("clock_hhmm", "06:30"))
		var hp := int(s.get("hp", 100))
		save_summary_label.text = "Último registro: %s · %s (%d HP)" % [place, hhmm, hp]
		_selected_index = 1
		btn_continue.grab_focus()
	else:
		save_summary_label.text = ""
		_selected_index = 0
		btn_new_game.grab_focus()
	_refresh_button_colors()

	var state: Dictionary = _detect_saved_cover_state()
	_cover_act = int(state.get("act", 1))
	_cover_corrupted = bool(state.get("corrupted", false))
	_init_ambient_elements()
	_sync_cover_visual_uniforms()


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
			if trigger_lagoon_interaction_at(local_pt):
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
		elif event.keycode in [KEY_UP, KEY_W]:
			_consume_input()
			_move_focus(-1)
		elif event.keycode in [KEY_DOWN, KEY_S]:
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


func _on_continue_pressed() -> void:
	_play_sfx("ui_select")
	if GameState.load_game():
		_start_game_transition(GameState.current_scene_path, GameState.spawn_tag)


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
	btn_options.grab_focus()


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
