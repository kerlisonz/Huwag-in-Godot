extends Node2D

const GAME_OVER_UI_SCENE := preload("res://scenes/ui/game_over_ui.tscn")

@onready var level_container: Node2D = $LevelContainer
@onready var perception_rect: ColorRect = $PerceptionLayer/PerceptionRect
@onready var hud_top_left: PanelContainer = $CanvasLayer/HudTopLeft
@onready var heart_1: TextureRect = $CanvasLayer/HudTopLeft/Margin/VBox/TopRow/HeartsRow/Heart1
@onready var heart_2: TextureRect = $CanvasLayer/HudTopLeft/Margin/VBox/TopRow/HeartsRow/Heart2
@onready var heart_3: TextureRect = $CanvasLayer/HudTopLeft/Margin/VBox/TopRow/HeartsRow/Heart3
@onready var skills_label: Label = $CanvasLayer/HudTopLeft/Margin/VBox/TopRow/SkillsLabel
@onready var stamina_bar: Control = $CanvasLayer/HudTopLeft/Margin/VBox/StaminaBar
@onready var stamina_bg: Panel = $CanvasLayer/HudTopLeft/Margin/VBox/StaminaBar/StaminaBg
@onready var stamina_fill: ColorRect = $CanvasLayer/HudTopLeft/Margin/VBox/StaminaBar/StaminaFill
@onready var hud_top_right: PanelContainer = $CanvasLayer/HudTopRight
@onready var act_place_label: Label = $CanvasLayer/HudTopRight/Margin/HBox/ActPlaceLabel
@onready var help_hint: Label = $CanvasLayer/HudTopRight/Margin/HBox/HelpHint
@onready var status_label: Label = $CanvasLayer/StatusLabel
@onready var dialogue_box: DialogueBox = $CanvasLayer/DialogueBox
@onready var controls_modal: Control = $CanvasLayer/ControlsModal
@onready var controls_card: PanelContainer = $CanvasLayer/ControlsModal/Card
@onready var controls_title: Label = $CanvasLayer/ControlsModal/Card/Margin/VBox/Title
@onready var controls_rule: ColorRect = $CanvasLayer/ControlsModal/Card/Margin/VBox/Rule
@onready var controls_grid: GridContainer = $CanvasLayer/ControlsModal/Card/Margin/VBox/Grid
@onready var controls_footer: Label = $CanvasLayer/ControlsModal/Card/Margin/VBox/Footer
@onready var outfit_button: Button = get_node_or_null("CanvasLayer/ControlsModal/Card/Margin/VBox/OutfitButton") as Button
@onready var defeat_overlay: CanvasLayer = get_node_or_null("DefeatOverlay") as CanvasLayer
@onready var pause_menu: PauseMenu = get_node_or_null("PauseMenu") as PauseMenu
const PAUSE_MENU_SCENE := preload("res://scenes/ui/pause_menu.tscn")
var _screen_edge_eyes: CorruptedEyeSwarm = null

var _current_level: Node2D = null
var _pending_dialogue_callback: Callable = Callable()
var _current_scene_path: String = "res://scenes/levels/RoomHuwag.tscn"
var _toast_timer: float = 0.0
var _heart_textures: Dictionary = {}
var _heart_pulse_time: float = 0.0
var _hp_segments: int = 6
var _ui_mode: String = "normal"
var _defeat_handled: bool = false
var _was_low_hp_pulsing: bool = false
var _last_afternoon_mix: float = -1.0
var _last_night_mix: float = -1.0
var _cached_place_scene_path: String = ""
var _cached_place_name: String = "Quarto de Huwag"

enum SleepFlowState {
	NORMAL = 0,
	EXHAUSTION_LOCK = 1,
	FADE_OUT = 2,
	WAKE_TRANSITION = 3,
}

var _sleep_state: SleepFlowState = SleepFlowState.NORMAL
var _sleep_timer: float = 0.0
var _sleep_fade_rect: ColorRect = null

func _ready() -> void:
	get_tree().paused = false
	_heart_textures = HuwagUiTheme.build_heart_textures()
	for h in _get_heart_nodes():
		h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if status_label:
		status_label.visible = false

	_ensure_sleep_fade_overlay()
	_ensure_defeat_overlay()

	GameState.perception_changed.connect(_on_perception_changed)
	GameState.switch_changed.connect(_on_switch_changed)
	GameState.variable_changed.connect(_on_variable_changed)
	GameState.hp_changed.connect(_on_hp_changed)
	if GameState.has_signal("stamina_changed"):
		GameState.stamina_changed.connect(_on_stamina_changed)
	if GameState.has_signal("clock_minute_changed"):
		GameState.clock_minute_changed.connect(_on_clock_minute_changed)
	if GameState.has_signal("day_period_changed"):
		GameState.day_period_changed.connect(_on_day_period_changed)
	if GameState.has_signal("sleep_curfew_triggered"):
		GameState.sleep_curfew_triggered.connect(_on_sleep_curfew_triggered)
	GameState.outfit_changed.connect(_on_outfit_changed)
	GameState.notification_requested.connect(_on_notification_requested)
	dialogue_box.dialogue_finished.connect(_on_dialogue_finished)
	if outfit_button:
		outfit_button.pressed.connect(_on_outfit_button_pressed)
		_refresh_outfit_button()
	if GameState.has_signal("higher_dose_changed"):
		GameState.higher_dose_changed.connect(_on_higher_dose_changed)
	if dialogue_box.has_signal("conflict_triggered"):
		dialogue_box.conflict_triggered.connect(_on_dialogue_conflict_triggered)

	_apply_hud_style(GameState.perception_mode)
	_apply_shader_mode(GameState.perception_mode)
	_ensure_pause_menu()
	_ensure_screen_edge_eyes()
	var start_scene := GameState.current_scene_path if not GameState.current_scene_path.is_empty() else "res://scenes/levels/RoomHuwag.tscn"
	var start_tag := GameState.spawn_tag if not GameState.spawn_tag.is_empty() else "initial"
	load_level(start_scene, start_tag)


func _exit_tree() -> void:
	if GameState == null:
		return
	if GameState.perception_changed.is_connected(_on_perception_changed):
		GameState.perception_changed.disconnect(_on_perception_changed)
	if GameState.switch_changed.is_connected(_on_switch_changed):
		GameState.switch_changed.disconnect(_on_switch_changed)
	if GameState.variable_changed.is_connected(_on_variable_changed):
		GameState.variable_changed.disconnect(_on_variable_changed)
	if GameState.hp_changed.is_connected(_on_hp_changed):
		GameState.hp_changed.disconnect(_on_hp_changed)
	if GameState.has_signal("stamina_changed") and GameState.stamina_changed.is_connected(_on_stamina_changed):
		GameState.stamina_changed.disconnect(_on_stamina_changed)
	if GameState.has_signal("clock_minute_changed") and GameState.clock_minute_changed.is_connected(_on_clock_minute_changed):
		GameState.clock_minute_changed.disconnect(_on_clock_minute_changed)
	if GameState.has_signal("day_period_changed") and GameState.day_period_changed.is_connected(_on_day_period_changed):
		GameState.day_period_changed.disconnect(_on_day_period_changed)
	if GameState.has_signal("sleep_curfew_triggered") and GameState.sleep_curfew_triggered.is_connected(_on_sleep_curfew_triggered):
		GameState.sleep_curfew_triggered.disconnect(_on_sleep_curfew_triggered)
	if GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.disconnect(_on_outfit_changed)
	if GameState.notification_requested.is_connected(_on_notification_requested):
		GameState.notification_requested.disconnect(_on_notification_requested)
	if GameState.has_signal("higher_dose_changed") and GameState.higher_dose_changed.is_connected(_on_higher_dose_changed):
		GameState.higher_dose_changed.disconnect(_on_higher_dose_changed)


func _on_switch_changed(_k: String, _v: bool) -> void:
	_update_hud()


func _on_variable_changed(_k: String, _v: Variant) -> void:
	_update_hud()


func _on_hp_changed(_c: int, _m: int) -> void:
	_update_hud()


func _on_stamina_changed(_c: float, _m: float) -> void:
	_update_stamina_hud()


func _on_outfit_changed(_o: String) -> void:
	_refresh_outfit_button()


func _on_outfit_button_pressed() -> void:
	GameState.toggle_outfit()

func _process(delta: float) -> void:
	_process_sleep_fsm(delta)
	if status_label:
		if _toast_timer > 0.0:
			_toast_timer -= delta
			if _toast_timer <= 0.0:
				status_label.text = ""
				status_label.visible = false
		elif status_label.visible and status_label.text.is_empty():
			status_label.visible = false

	if _hp_segments > 0 and _hp_segments <= 2:
		_was_low_hp_pulsing = true
		_heart_pulse_time += delta * 7.5
		var pulse := 0.5 + 0.5 * sin(_heart_pulse_time)
		if heart_1:
			heart_1.modulate = Color(1.0, 0.55 + 0.45 * pulse, 0.55 + 0.45 * pulse, 1.0)
			heart_1.position.y = -1.0 if sin(_heart_pulse_time * 1.5) > 0.35 else 0.0
	elif _was_low_hp_pulsing:
		_was_low_hp_pulsing = false
		_heart_pulse_time = 0.0
		if heart_1:
			heart_1.modulate = Color.WHITE
			heart_1.position.y = 0.0

	if perception_rect == null or perception_rect.material == null:
		return
	var mat := perception_rect.material as ShaderMaterial
	if mat == null:
		return
	var higher_dose: bool = GameState.has_method("is_higher_dose") and GameState.is_higher_dose()
	if higher_dose:
		_dose_pulse_cooldown -= delta
		if _dose_pulse_cooldown <= 0.0:
			_dose_pulse_cooldown = randf_range(5.5, 10.5)
			trigger_vhs_glitch(randf_range(0.16, 0.32), randf_range(0.45, 0.85))
	if _glitch_timer > 0.0:
		_glitch_timer = maxf(0.0, _glitch_timer - delta)
		var pulse := (_glitch_timer / maxf(0.01, _glitch_duration)) * _glitch_strength
		mat.set_shader_parameter("vhs_tracking_jitter", 0.006 * pulse)
		mat.set_shader_parameter("vhs_tear", 0.14 * pulse)
		mat.set_shader_parameter("vhs_dropout", 0.12 * pulse)
		mat.set_shader_parameter("vhs_head_switch", 0.18 * pulse)
		mat.set_shader_parameter("vhs_chromatic_aberration", 0.002 + 0.005 * pulse)
		if _glitch_timer <= 0.0:
			_glitch_strength = 0.0
			_apply_shader_mode(GameState.perception_mode)

func _is_defeat_overlay_open() -> bool:
	return defeat_overlay != null and is_instance_valid(defeat_overlay) and defeat_overlay.has_method("is_open") and bool(defeat_overlay.call("is_open"))


func _is_pause_menu_open() -> bool:
	return pause_menu != null and is_instance_valid(pause_menu) and pause_menu.is_open()


func _ensure_pause_menu() -> void:
	if pause_menu == null:
		pause_menu = get_node_or_null("PauseMenu") as PauseMenu
	if pause_menu == null and PAUSE_MENU_SCENE != null:
		pause_menu = PAUSE_MENU_SCENE.instantiate() as PauseMenu
		if pause_menu != null:
			pause_menu.name = "PauseMenu"
			add_child(pause_menu)


func _ensure_screen_edge_eyes() -> void:
	var canvas := get_node_or_null("CanvasLayer") as CanvasLayer
	if canvas == null:
		return
	if _screen_edge_eyes == null or not is_instance_valid(_screen_edge_eyes):
		_screen_edge_eyes = canvas.get_node_or_null("ScreenEdgeEyeLayer") as CorruptedEyeSwarm
	if _screen_edge_eyes == null:
		_screen_edge_eyes = CorruptedEyeSwarm.new()
		_screen_edge_eyes.name = "ScreenEdgeEyeLayer"
		_screen_edge_eyes.z_index = 4
		canvas.add_child(_screen_edge_eyes)
		canvas.move_child(_screen_edge_eyes, 0)
		_screen_edge_eyes.setup_screen_edge_swarm()
	else:
		_screen_edge_eyes.refresh_visibility()


func _capture_viewport_image_safe() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var vp := get_viewport()
	if vp == null:
		return null
	var tex := vp.get_texture()
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.is_empty():
		return null
	return img


func _consume_input() -> void:
	if not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _is_defeat_overlay_open() or _is_pause_menu_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			_consume_input()
			_toggle_controls_modal()
		elif event.keycode == KEY_ESCAPE:
			if controls_modal and controls_modal.visible:
				_consume_input()
				_toggle_controls_modal()
			elif dialogue_box == null or not dialogue_box.is_open():
				_ensure_pause_menu()
				if pause_menu != null:
					_consume_input()
					pause_menu.open_pause(_capture_viewport_image_safe())
		elif controls_modal and controls_modal.visible and event.keycode == KEY_M:
			_consume_input()
			GameState.clear_transient_state()
			get_tree().call_deferred("change_scene_to_file", "res://scenes/menu/TitleScreen.tscn")
		elif event.keycode == KEY_TAB:
			GameState.cycle_perception_preview()
			if _current_level:
				_current_level.queue_redraw()
		elif event.keycode == KEY_F5:
			if GameState.save_game():
				_on_notification_requested("Progresso salvo")
		elif event.keycode == KEY_F9:
			if GameState.load_game():
				load_level(GameState.current_scene_path, GameState.spawn_tag)
				_on_notification_requested("Estado carregado")
		elif event.keycode == KEY_F10 and OS.is_debug_build():
			_consume_input()
			GameState.advance_act()
			load_level(_current_scene_path, GameState.spawn_tag)
		elif event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			_consume_input()
			GameState.toggle_fullscreen()

func _toggle_controls_modal() -> void:
	if controls_modal == null:
		return
	var next_vis := not controls_modal.visible
	controls_modal.visible = next_vis
	if next_vis:
		_refresh_outfit_button()
		GameState.dialogue_active = true
	else:
		GameState.dialogue_active = dialogue_box.is_open()

func _refresh_outfit_button() -> void:
	if outfit_button == null:
		return
	outfit_button.text = "Trocar Traje (Atual: %s)" % GameState.get_equipped_outfit_label()

func _ensure_defeat_overlay() -> void:
	if defeat_overlay == null:
		defeat_overlay = get_node_or_null("DefeatOverlay") as CanvasLayer
	if defeat_overlay == null and GAME_OVER_UI_SCENE != null:
		defeat_overlay = GAME_OVER_UI_SCENE.instantiate() as CanvasLayer
		if defeat_overlay != null:
			defeat_overlay.name = "DefeatOverlay"
			add_child(defeat_overlay)
	if defeat_overlay != null:
		defeat_overlay.layer = 110
		defeat_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
		if defeat_overlay.has_signal("retry_checkpoint_requested") and not defeat_overlay.is_connected("retry_checkpoint_requested", _on_defeat_retry_checkpoint):
			defeat_overlay.connect("retry_checkpoint_requested", _on_defeat_retry_checkpoint)
		if defeat_overlay.has_signal("main_menu_requested") and not defeat_overlay.is_connected("main_menu_requested", _on_defeat_return_to_menu):
			defeat_overlay.connect("main_menu_requested", _on_defeat_return_to_menu)


func _find_level_player(level_node: Node) -> Node2D:
	if level_node == null:
		return null
	for rel_path in ["YSortEntities/Player", "ObstaclesYsort/PlayerHuwag", "YSort/PlayerHuwag", "PlayerHuwag", "Player"]:
		var candidate := level_node.get_node_or_null(rel_path) as Node2D
		if candidate != null:
			return candidate
	var stack: Array[Node] = [level_node]
	while not stack.is_empty():
		var curr: Node = stack.pop_back()
		if curr is Node2D and curr.is_in_group("player"):
			return curr as Node2D
		for ch in curr.get_children():
			stack.append(ch)
	return null


func _on_player_died() -> void:
	if _defeat_handled:
		return
	_defeat_handled = true
	GameState.is_player_defeated = true
	if controls_modal != null and controls_modal.visible:
		controls_modal.visible = false
	if dialogue_box != null and is_instance_valid(dialogue_box) and dialogue_box.is_open():
		_pending_dialogue_callback = Callable()
		dialogue_box.close_dialogue()
	if _sleep_state != SleepFlowState.NORMAL:
		_sleep_state = SleepFlowState.NORMAL
		GameState.sleep_transition_active = false
		if _sleep_fade_rect != null:
			_sleep_fade_rect.visible = false
			_sleep_fade_rect.color.a = 0.0
	_ensure_defeat_overlay()
	_update_hud()
	get_tree().paused = true
	if defeat_overlay != null and defeat_overlay.has_method("show_defeat"):
		defeat_overlay.call("show_defeat", _ui_mode)


func _on_defeat_retry_checkpoint() -> void:
	if defeat_overlay != null and defeat_overlay.has_method("hide_defeat"):
		defeat_overlay.call("hide_defeat")
	get_tree().paused = false
	_defeat_handled = false
	GameState.restore_last_checkpoint()
	load_level(GameState.current_scene_path, GameState.spawn_tag, false)
	_on_notification_requested("Retornando ao último ponto seguro")


func _on_defeat_return_to_menu() -> void:
	if defeat_overlay != null and defeat_overlay.has_method("hide_defeat"):
		defeat_overlay.call("hide_defeat")
	if controls_modal != null:
		controls_modal.visible = false
	if dialogue_box != null and is_instance_valid(dialogue_box):
		_pending_dialogue_callback = Callable()
		dialogue_box.close_dialogue()
	_sleep_state = SleepFlowState.NORMAL
	_defeat_handled = false
	GameState.clear_transient_state()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu/TitleScreen.tscn")


func load_level(scene_path: String, spawn_tag: String = "default", save_checkpoint_on_enter: bool = true) -> void:
	if scene_path.find("EndingCredits") != -1:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/menu/EndingCredits.tscn")
		return

	if _is_defeat_overlay_open():
		defeat_overlay.call("hide_defeat")
	get_tree().paused = false
	_defeat_handled = false
	GameState.is_player_defeated = false

	if dialogue_box != null and is_instance_valid(dialogue_box):
		dialogue_box.close_dialogue()
	GameState.spawn_tag = spawn_tag
	_current_scene_path = scene_path
	GameState.current_scene_path = scene_path
	if _current_level != null and is_instance_valid(_current_level):
		var prev_level := _current_level
		_current_level = null
		if prev_level.get_parent() == level_container:
			level_container.remove_child(prev_level)
		prev_level.queue_free()

	var packed: PackedScene = load(scene_path)
	if packed == null:
		push_error("Falha ao carregar cena: %s" % scene_path)
		return
	var instance := packed.instantiate() as Node2D
	_current_level = instance
	level_container.add_child(instance)

	if instance.has_signal("request_level_change"):
		instance.connect("request_level_change", _on_request_level_change)
	if instance.has_signal("request_dialogue"):
		instance.connect("request_dialogue", _on_request_dialogue)

	var lvl_player := _find_level_player(instance)
	if GameState.has_pending_checkpoint_spawn():
		var cp_pos := GameState.consume_pending_checkpoint_spawn()
		if lvl_player != null and cp_pos != Vector2.ZERO:
			lvl_player.global_position = cp_pos
			var cam := lvl_player.get_node_or_null("Camera2D") as Camera2D
			if cam != null:
				cam.reset_smoothing()
				cam.force_update_scroll()
	if lvl_player != null and lvl_player.has_signal("player_died"):
		if not lvl_player.is_connected("player_died", _on_player_died):
			lvl_player.connect("player_died", _on_player_died)
	if save_checkpoint_on_enter:
		var entry_pos := lvl_player.global_position if lvl_player != null else Vector2.ZERO
		GameState.save_checkpoint(scene_path, entry_pos, spawn_tag)

	_apply_hud_style(GameState.perception_mode)
	_apply_shader_mode(GameState.perception_mode)
	_update_hud()

func _on_request_level_change(target_scene: String, spawn_tag: String) -> void:
	call_deferred("load_level", target_scene, spawn_tag)

func _on_request_dialogue(pages: Array, callback: Callable) -> void:
	if _is_defeat_overlay_open():
		return
	if dialogue_box != null and dialogue_box.is_open():
		return
	_pending_dialogue_callback = callback
	dialogue_box.start_dialogue(pages)
	_update_hud_visibility()

func _on_dialogue_finished(choice_index: int) -> void:
	var cb := _pending_dialogue_callback
	_pending_dialogue_callback = Callable()
	if cb.is_valid():
		cb.call(choice_index)
	_update_hud()

func _on_dialogue_conflict_triggered(target_id: String, context: Dictionary) -> void:
	if _current_level != null and is_instance_valid(_current_level):
		if _current_level.has_method("_on_dialogue_conflict_triggered"):
			_current_level.call("_on_dialogue_conflict_triggered", target_id, context)

func _on_perception_changed(mode: int) -> void:
	_apply_shader_mode(mode)
	_apply_hud_style(mode)
	_update_hud()

var _glitch_timer: float = 0.0
var _glitch_duration: float = 0.0
var _glitch_strength: float = 0.0
var _dose_pulse_cooldown: float = 5.0


func trigger_vhs_glitch(duration: float = 0.35, strength: float = 1.0) -> void:
	_glitch_duration = maxf(_glitch_duration, duration)
	_glitch_timer = _glitch_duration
	_glitch_strength = maxf(_glitch_strength, strength)


func _on_higher_dose_changed(active: bool) -> void:
	_apply_shader_mode(GameState.perception_mode)
	_apply_hud_style(GameState.perception_mode)
	_update_hud()
	if _current_level != null and is_instance_valid(_current_level) and _current_level.has_method("apply_higher_dose_world"):
		_current_level.call("apply_higher_dose_world", active)
	if active:
		trigger_vhs_glitch(0.65, 1.2)
		if AudioManager.has_method("play_sfx"):
			AudioManager.play_sfx("vhs_glitch")


func _on_clock_minute_changed(_mins: int, _hhmm: String) -> void:
	_update_clock_label()
	if perception_rect == null or perception_rect.material == null:
		return
	var mat := perception_rect.material as ShaderMaterial
	if mat == null:
		return
	var mode: int = GameState.perception_mode
	var higher_dose: bool = GameState.has_method("is_higher_dose") and GameState.is_higher_dose()
	var is_act3_unfiltered: bool = (mode == GameState.PerceptionMode.UNFILTERED_ACT3) or (GameState.has_method("is_unfiltered_act3") and GameState.is_unfiltered_act3())
	if is_act3_unfiltered:
		return
	var aft_f: float = GameState.get_afternoon_factor() if GameState.has_method("get_afternoon_factor") else 0.0
	var night_f: float = GameState.get_night_factor() if GameState.has_method("get_night_factor") else 0.0
	if mode == GameState.PerceptionMode.FILTERED_AFTERNOON:
		aft_f = maxf(aft_f, 0.55)
	var target_aft := aft_f * 0.30 if higher_dose else aft_f
	var target_night := minf(0.16, night_f * 0.18 + 0.05) if higher_dose else night_f * 0.36
	if absf(target_aft - _last_afternoon_mix) >= 0.002:
		_last_afternoon_mix = target_aft
		mat.set_shader_parameter("afternoon_mix", target_aft)
	if absf(target_night - _last_night_mix) >= 0.002:
		_last_night_mix = target_night
		mat.set_shader_parameter("night_mix", target_night)


func _on_day_period_changed(_period: String) -> void:
	_apply_shader_mode(GameState.perception_mode)
	_update_hud()


func _ensure_sleep_fade_overlay() -> void:
	var canvas := get_node_or_null("CanvasLayer") as CanvasLayer
	if canvas == null:
		return
	_sleep_fade_rect = canvas.get_node_or_null("SleepFadeOverlay") as ColorRect
	if _sleep_fade_rect == null:
		_sleep_fade_rect = ColorRect.new()
		_sleep_fade_rect.name = "SleepFadeOverlay"
		_sleep_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_sleep_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sleep_fade_rect.color = Color(0.02, 0.02, 0.04, 0.0)
		_sleep_fade_rect.visible = false
		_sleep_fade_rect.z_index = 50
		canvas.add_child(_sleep_fade_rect)


func get_sleep_state() -> int:
	return int(_sleep_state)


func _on_sleep_curfew_triggered(_act: int) -> void:
	if _sleep_state != SleepFlowState.NORMAL:
		return
	if _current_scene_path.ends_with("vhs_memory_minigame.tscn") or _current_scene_path.ends_with("EndingCredits.tscn"):
		return
	_begin_curfew_sleep_sequence()


func _begin_curfew_sleep_sequence() -> void:
	_ensure_sleep_fade_overlay()
	_sleep_state = SleepFlowState.EXHAUSTION_LOCK
	_sleep_timer = 0.20
	GameState.sleep_transition_active = true
	GameState.dialogue_active = true
	if controls_modal != null and controls_modal.visible:
		controls_modal.visible = false
	if dialogue_box != null and is_instance_valid(dialogue_box) and dialogue_box.is_open():
		_pending_dialogue_callback = Callable()
		dialogue_box.close_dialogue()
	if _sleep_fade_rect != null:
		_sleep_fade_rect.visible = true
		_sleep_fade_rect.color.a = 0.0
	_on_notification_requested("23:00 — A exaustão toma conta...")


func _process_sleep_fsm(delta: float) -> void:
	if _sleep_state == SleepFlowState.NORMAL:
		return
	_sleep_timer = maxf(0.0, _sleep_timer - delta)
	match _sleep_state:
		SleepFlowState.EXHAUSTION_LOCK:
			GameState.sleep_transition_active = true
			GameState.dialogue_active = true
			if _sleep_timer <= 0.0:
				_sleep_state = SleepFlowState.FADE_OUT
				_sleep_timer = 0.30
		SleepFlowState.FADE_OUT:
			if _sleep_fade_rect != null:
				_sleep_fade_rect.visible = true
				_sleep_fade_rect.color.a = clampf(1.0 - (_sleep_timer / 0.30), 0.0, 1.0)
			if _sleep_timer <= 0.0:
				_sleep_state = SleepFlowState.WAKE_TRANSITION
				_perform_curfew_wake_transition()
				_sleep_timer = 0.25
		SleepFlowState.WAKE_TRANSITION:
			if _sleep_fade_rect != null:
				_sleep_fade_rect.color.a = clampf(_sleep_timer / 0.25, 0.0, 1.0)
			if _sleep_timer <= 0.0:
				if _sleep_fade_rect != null:
					_sleep_fade_rect.color.a = 0.0
					_sleep_fade_rect.visible = false
				_sleep_state = SleepFlowState.NORMAL
				GameState.sleep_transition_active = false
				GameState.dialogue_active = (dialogue_box != null and is_instance_valid(dialogue_box) and dialogue_box.is_open())


func _perform_curfew_wake_transition() -> void:
	var ato: int = int(GameState.get_var("Ato", 1))
	GameState.current_scene_path = "res://scenes/levels/RoomHuwag.tscn"
	if ato == 1:
		var act1_done := GameState.get_switch("003_Ovos_sem_derrotar") or GameState.get_switch("004_Ovos_e_derrotou") or GameState.get_switch("005_Chefe_liberou_cidade")
		if act1_done:
			GameState.set_switch("005_Chefe_liberou_cidade", true)
			GameState.advance_to_act_2()
			load_level("res://scenes/levels/RoomHuwag.tscn", "initial")
		else:
			GameState.player_hp = GameState.player_max_hp
			GameState.hp_changed.emit(GameState.player_hp, GameState.player_max_hp)
			GameState.advance_day_preserving_tasks()
			load_level("res://scenes/levels/RoomHuwag.tscn", "initial")
	elif ato == 2:
		if GameState.get_switch("019_Ato2_concluido"):
			GameState.advance_to_act_3()
			load_level("res://scenes/levels/RoomHuwag.tscn", "from_act2")
		else:
			# Preserva integralmente escolha de dose, flags do Capitão Reyes, Enfermeira, NPCs ajudados/derrotados e tarefas!
			GameState.player_hp = GameState.player_max_hp
			GameState.hp_changed.emit(GameState.player_hp, GameState.player_max_hp)
			GameState.advance_day_preserving_tasks()
			load_level("res://scenes/levels/RoomHuwag.tscn", "initial")
	else:
		# Ato III: preserva integralmente a realidade sem filtro (_is_act3_unfiltered())
		GameState.player_hp = GameState.player_max_hp
		GameState.hp_changed.emit(GameState.player_hp, GameState.player_max_hp)
		GameState.set_perception_mode(GameState.PerceptionMode.UNFILTERED_ACT3)
		GameState.advance_day_preserving_tasks()
		load_level("res://scenes/levels/RoomHuwag.tscn", "initial")


func _apply_shader_mode(mode: int) -> void:
	if _screen_edge_eyes != null and is_instance_valid(_screen_edge_eyes):
		_screen_edge_eyes.refresh_visibility()
	if perception_rect == null or perception_rect.material == null:
		return
	var mat := perception_rect.material as ShaderMaterial
	if mat == null:
		return
	var higher_dose: bool = GameState.has_method("is_higher_dose") and GameState.is_higher_dose()
	var is_act3_unfiltered: bool = (mode == GameState.PerceptionMode.UNFILTERED_ACT3) or (GameState.has_method("is_unfiltered_act3") and GameState.is_unfiltered_act3())
	var is_vhs_scene := _current_scene_path.ends_with("vhs_memory_minigame.tscn")
	if is_act3_unfiltered:
		_last_afternoon_mix = 0.0
		_last_night_mix = 0.0
		mat.set_shader_parameter("afternoon_mix", 0.0)
		mat.set_shader_parameter("night_mix", 0.0)
		mat.set_shader_parameter("unfiltered_mix", 1.0)
		mat.set_shader_parameter("corruption_mix", 0.0)
	else:
		var aft_f: float = GameState.get_afternoon_factor() if GameState.has_method("get_afternoon_factor") else 0.0
		var night_f: float = GameState.get_night_factor() if GameState.has_method("get_night_factor") else 0.0
		if mode == GameState.PerceptionMode.FILTERED_AFTERNOON:
			aft_f = maxf(aft_f, 0.55)
		mat.set_shader_parameter("unfiltered_mix", 0.0)
		if higher_dose:
			_last_afternoon_mix = aft_f * 0.30
			_last_night_mix = minf(0.16, night_f * 0.18 + 0.05)
			mat.set_shader_parameter("afternoon_mix", _last_afternoon_mix)
			mat.set_shader_parameter("night_mix", _last_night_mix)
			mat.set_shader_parameter("corruption_mix", 0.65)
		else:
			_last_afternoon_mix = aft_f
			_last_night_mix = night_f * 0.36
			mat.set_shader_parameter("afternoon_mix", _last_afternoon_mix)
			mat.set_shader_parameter("night_mix", _last_night_mix)
			mat.set_shader_parameter("corruption_mix", 0.0)
	if is_vhs_scene:
		mat.set_shader_parameter("vhs_scanline_alpha", 0.14)
		mat.set_shader_parameter("vhs_noise_intensity", 0.07)
		mat.set_shader_parameter("vhs_chromatic_aberration", 0.0035)
		mat.set_shader_parameter("vhs_tracking_jitter", 0.0025)
		mat.set_shader_parameter("vhs_tracking_band", 0.22)
		mat.set_shader_parameter("vhs_head_switch", 0.12)
		mat.set_shader_parameter("vhs_dropout", 0.05)
		mat.set_shader_parameter("vhs_tear", 0.06)
		mat.set_shader_parameter("vhs_crt_vignette", 0.42)
	elif higher_dose:
		# Modo Corrompido legível: interferência sutil + vinheta controlada
		mat.set_shader_parameter("vhs_scanline_alpha", 0.065)
		mat.set_shader_parameter("vhs_noise_intensity", 0.024)
		mat.set_shader_parameter("vhs_chromatic_aberration", 0.0018)
		mat.set_shader_parameter("vhs_tracking_jitter", 0.0)
		mat.set_shader_parameter("vhs_tracking_band", 0.06)
		mat.set_shader_parameter("vhs_head_switch", 0.03)
		mat.set_shader_parameter("vhs_dropout", 0.0)
		mat.set_shader_parameter("vhs_tear", 0.0)
		mat.set_shader_parameter("vhs_crt_vignette", 0.22)
	else:
		# Visual-base limpo estilo minigame retrô de arcade (sem VHS excessivo)
		mat.set_shader_parameter("vhs_scanline_alpha", 0.035)
		mat.set_shader_parameter("vhs_noise_intensity", 0.0)
		mat.set_shader_parameter("vhs_chromatic_aberration", 0.0)
		mat.set_shader_parameter("vhs_tracking_jitter", 0.0)
		mat.set_shader_parameter("vhs_tracking_band", 0.0)
		mat.set_shader_parameter("vhs_head_switch", 0.0)
		mat.set_shader_parameter("vhs_dropout", 0.0)
		mat.set_shader_parameter("vhs_tear", 0.0)
		mat.set_shader_parameter("vhs_crt_vignette", 0.38 if is_act3_unfiltered else 0.16)

func _get_heart_nodes() -> Array[TextureRect]:
	var arr: Array[TextureRect] = []
	for h in [heart_1, heart_2, heart_3]:
		if h != null:
			arr.append(h)
	return arr

func _resolve_hud_theme_mode(mode: int) -> String:
	if mode == GameState.PerceptionMode.UNFILTERED_ACT3:
		return "act3"
	var higher_dose: bool = GameState.has_method("is_higher_dose") and bool(GameState.is_higher_dose())
	if higher_dose:
		return "distorted"
	return "normal"

func _apply_hud_style(mode: int) -> void:
	_ui_mode = _resolve_hud_theme_mode(mode)
	var pal: Dictionary = HuwagUiTheme.get_palette(_ui_mode)

	var left_sb := HuwagUiTheme.make_box_style(pal["bg_soft"], pal["border"], 2)
	if hud_top_left:
		hud_top_left.add_theme_stylebox_override("panel", left_sb)

	var right_sb := HuwagUiTheme.make_box_style(pal["bg_soft"], pal["border"], 2)
	if hud_top_right:
		hud_top_right.add_theme_stylebox_override("panel", right_sb)

	if stamina_bg:
		stamina_bg.add_theme_stylebox_override("panel", HuwagUiTheme.make_box_style(pal["bg_inner"], pal["border"], 1))

	if status_label:
		var toast_sb := HuwagUiTheme.make_box_style(pal["bg"], pal["border"], 2, 10, 5)
		status_label.add_theme_stylebox_override("normal", toast_sb)
		status_label.add_theme_color_override("font_color", pal["accent"])
		status_label.add_theme_color_override("font_shadow_color", pal["text_shadow"])

	if controls_card:
		controls_card.add_theme_stylebox_override("panel", HuwagUiTheme.make_box_style(pal["bg"], pal["trim"], 3, 5, 5))
	if controls_title:
		controls_title.add_theme_color_override("font_color", pal["accent"])
		controls_title.add_theme_color_override("font_shadow_color", pal["text_shadow"])
	if controls_rule:
		controls_rule.color = pal["trim"]
	if controls_grid:
		for child in controls_grid.get_children():
			if child is Label:
				var lbl := child as Label
				if lbl.name.begins_with("K"):
					lbl.add_theme_color_override("font_color", pal["accent"])
				else:
					lbl.add_theme_color_override("font_color", pal["text"])
	if controls_footer:
		controls_footer.add_theme_color_override("font_color", pal["text_muted"])
	if outfit_button:
		var btn_norm := HuwagUiTheme.make_box_style(pal["choice_bg"], pal["trim"], 1, 8, 5)
		var btn_hov := HuwagUiTheme.make_box_style(pal["choice_sel_bg"], pal["choice_sel_border"], 1, 8, 5)
		outfit_button.add_theme_stylebox_override("normal", btn_norm)
		outfit_button.add_theme_stylebox_override("hover", btn_hov)
		outfit_button.add_theme_stylebox_override("pressed", btn_hov)
		outfit_button.add_theme_stylebox_override("focus", btn_hov)
		outfit_button.add_theme_color_override("font_color", pal["accent"])
		outfit_button.add_theme_color_override("font_hover_color", pal["text"])
		outfit_button.add_theme_color_override("font_focus_color", pal["text"])

	if act_place_label:
		act_place_label.add_theme_color_override("font_color", pal["text"])
		act_place_label.add_theme_color_override("font_shadow_color", pal["text_shadow"])
	if help_hint:
		help_hint.add_theme_color_override("font_color", pal["accent"])
		help_hint.add_theme_color_override("font_shadow_color", pal["text_shadow"])
	_update_stamina_hud()

func _on_notification_requested(text: String) -> void:
	if status_label:
		status_label.text = text
		status_label.visible = not text.is_empty()
		_toast_timer = 3.5 if status_label.visible else 0.0

func _update_hud_visibility() -> void:
	var hide_hud := (dialogue_box != null and dialogue_box.is_open())
	if hud_top_left:
		hud_top_left.modulate.a = 0.72 if hide_hud else 1.0
	if hud_top_right:
		hud_top_right.modulate.a = 0.72 if hide_hud else 1.0

func _update_stamina_hud() -> void:
	if stamina_fill == null:
		return
	var st_max: float = maxf(1.0, float(GameState.player_max_stamina))
	var st_cur: float = clampf(float(GameState.player_stamina), 0.0, st_max)
	var ratio: float = st_cur / st_max
	var inner_w: float = maxf(10.0, (stamina_bar.custom_minimum_size.x - 2.0) if stamina_bar else 43.0)
	stamina_fill.size.x = 0.0 if st_cur <= 0.5 else maxf(1.0, roundf(inner_w * ratio))
	if ratio < 0.20:
		stamina_fill.color = Color("#E64C5A")
	elif ratio < 0.45:
		stamina_fill.color = Color("#E8B84B")
	elif _ui_mode == "act3":
		stamina_fill.color = Color("#B8C4D4")
	elif _ui_mode == "distorted":
		stamina_fill.color = Color("#E86A78")
	else:
		stamina_fill.color = Color("#5CC8E8")

func _update_clock_label() -> void:
	if act_place_label == null:
		return
	if _cached_place_scene_path != _current_scene_path:
		_cached_place_scene_path = _current_scene_path
		var place_name := "Quarto de Huwag"
		if _current_scene_path.ends_with("StreetPreview.tscn"):
			place_name = "Rua de Agdangan"
		elif _current_scene_path.ends_with("FireStation.tscn"):
			place_name = "Quartel dos Bombeiros"
		elif _current_scene_path.ends_with("ForestCorridor.tscn") or _current_scene_path.ends_with("forest_trail.tscn"):
			place_name = "Trilha da Floresta"
		elif _current_scene_path.ends_with("ForestClearing.tscn") or _current_scene_path.ends_with("forest_clearing.tscn"):
			place_name = "Clareira da Lagoa"
		elif _current_scene_path.find("vhs_memory") != -1:
			place_name = "Memória / Pesadelo"
		_cached_place_name = place_name

	var clock_str: String = GameState.get_formatted_time() if GameState.has_method("get_formatted_time") else "06:30"
	act_place_label.text = "%s · %s" % [clock_str, _cached_place_name]


func _update_hud() -> void:
	_update_hud_visibility()
	if _heart_textures.is_empty():
		_heart_textures = HuwagUiTheme.build_heart_textures()
	var hp: int = clampi(GameState.player_hp, 0, maxi(1, GameState.player_max_hp))
	var max_hp: int = maxi(1, GameState.player_max_hp)
	var segments: int = 0 if hp <= 0 else clampi(int(ceil(float(hp) * 6.0 / float(max_hp))), 1, 6)
	_hp_segments = segments
	var hearts := _get_heart_nodes()
	for i in range(hearts.size()):
		var h := hearts[i]
		var seg_start := i * 2
		if segments >= seg_start + 2:
			h.texture = _heart_textures["full"]
		elif segments == seg_start + 1:
			h.texture = _heart_textures["half"]
		else:
			h.texture = _heart_textures["empty"]
	_update_stamina_hud()

	if skills_label:
		var heal_count: int = GameState.get_item_count("gota_calmante")
		skills_label.visible = heal_count > 0
		skills_label.text = "Cura×%d" % heal_count if heal_count > 0 else ""

	_update_clock_label()
