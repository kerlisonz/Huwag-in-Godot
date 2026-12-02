class_name GuardianCombatMinigame
extends CanvasLayer

## Minigame interativo estilo Undertale/Omori para o combate da Guardiã da Lagoa:
## Barra de Aparar / Timing — acertar o cursor na zona turquesa/dourada quebra a
## barreira d'água da Guardiã (dano bônus + stagger longo); errar causa dano de maremoto.

signal minigame_finished(success: bool, perfect: bool, context_id: String)

var active: bool = false
var _context_id: String = ""
var _required_hits: int = 1
var _hits_done: int = 0
var _perfect_hits: int = 0
var _cursor_pos: float = 0.0
var _cursor_dir: float = 1.0
var _sweep_speed: float = 1.35
var _zone_center: float = 0.52
var _zone_half_width: float = 0.13
var _perfect_half_width: float = 0.045
var _time_remaining: float = 3.2
var _max_time: float = 3.2
var _feedback_timer: float = 0.0
var _pending_result: Dictionary = {}
var _feedback_text: String = ""
var _feedback_color: Color = Color.WHITE
var _prompt_title: String = "APARAR MAREMOTO"
var _input_lock_timer: float = 0.0

var _root_panel: PanelContainer = null
var _title_label: Label = null
var _hint_label: Label = null
var _bar_canvas: Control = null


func _ready() -> void:
	layer = 30
	visible = false
	_build_ui()


func _exit_tree() -> void:
	_set_global_lock(false)


func _set_global_lock(locked: bool) -> void:
	if has_node("/root/GameState"):
		get_node("/root/GameState").set("combat_minigame_active", locked)


func _build_ui() -> void:
	var font := HuwagUiTheme.get_ui_font()
	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anchor)

	var panel := PanelContainer.new()
	panel.name = "MinigamePanel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -168.0
	panel.offset_right = 168.0
	panel.offset_top = -114.0
	panel.offset_bottom = -20.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.96)
	sb.border_color = Color("#56E6F5")
	sb.set_border_width_all(2)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	anchor.add_child(panel)
	_root_panel = panel

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.name = "TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font != null:
		title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#7CF3FF"))
	title.text = _prompt_title
	vbox.add_child(title)
	_title_label = title

	var bar := _ParryBarView.new()
	bar.name = "ParryBar"
	bar.custom_minimum_size = Vector2(310.0, 32.0)
	bar.owner_ref = self
	vbox.add_child(bar)
	_bar_canvas = bar

	var hint := Label.new()
	hint.name = "HintLabel"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font != null:
		hint.add_theme_font_override("font", font)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("#E4ECFA"))
	hint.text = "[ESPAÇO / E / CLIQUE] Aparar na zona turquesa!"
	vbox.add_child(hint)
	_hint_label = hint


func start_parry_challenge(context_id: String, phase: int = 2) -> void:
	_context_id = context_id
	_hits_done = 0
	_perfect_hits = 0
	_pending_result.clear()
	_feedback_timer = 0.0
	_feedback_text = ""
	_input_lock_timer = 0.14

	if phase >= 3 or context_id == "phase3_maelstrom":
		_required_hits = 2
		_sweep_speed = 1.62
		_zone_half_width = 0.115
		_perfect_half_width = 0.042
		_max_time = 4.4
		_prompt_title = "TURBILHÃO FINAL — APARE 2× SEGUIDAS!"
	elif context_id == "phase2_tidal_surge":
		_required_hits = 1
		_sweep_speed = 1.38
		_zone_half_width = 0.135
		_perfect_half_width = 0.048
		_max_time = 3.4
		_prompt_title = "ONDA DA GUARDIÃ — APARE NO TEMPO CERTO!"
	else:
		_required_hits = 1
		_sweep_speed = 1.48 if phase >= 3 else 1.28
		_zone_half_width = 0.125 if phase >= 3 else 0.14
		_perfect_half_width = 0.045
		_max_time = 3.2
		_prompt_title = "ESCUDO DE CORRENTEZA — QUEBRE A BARREIRA!"

	_time_remaining = _max_time
	_setup_next_strike()
	active = true
	visible = true
	_set_global_lock(true)
	if _title_label:
		_title_label.text = _prompt_title
	if _hint_label:
		_hint_label.add_theme_color_override("font_color", Color("#E4ECFA"))
		_hint_label.text = "[ESPAÇO / E / CLIQUE] Acerte a faixa brilhante (%d/%d)" % [_hits_done, _required_hits]
	if _bar_canvas:
		_bar_canvas.queue_redraw()


func _setup_next_strike() -> void:
	_cursor_pos = 0.05 if (_hits_done % 2 == 0) else 0.95
	_cursor_dir = 1.0 if (_hits_done % 2 == 0) else -1.0
	_zone_center = randf_range(0.32, 0.72)


func _process(delta: float) -> void:
	if not active:
		return
	if _input_lock_timer > 0.0:
		_input_lock_timer = maxf(0.0, _input_lock_timer - delta)

	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _bar_canvas:
			_bar_canvas.queue_redraw()
		if _feedback_timer <= 0.0:
			var res := _pending_result.duplicate()
			active = false
			visible = false
			_set_global_lock(false)
			minigame_finished.emit(bool(res.get("success", false)), bool(res.get("perfect", false)), str(res.get("context_id", _context_id)))
		return

	_time_remaining -= delta
	_cursor_pos += _cursor_dir * _sweep_speed * delta
	if _cursor_pos >= 1.0:
		_cursor_pos = 1.0
		_cursor_dir = -1.0
	elif _cursor_pos <= 0.0:
		_cursor_pos = 0.0
		_cursor_dir = 1.0

	if _time_remaining <= 0.0:
		_finish_with(false, false, "TEMPO ESGOTADO! A onda rompeu sua guarda!", Color("#FF6B6B"))
		return

	if _bar_canvas:
		_bar_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if not active or _feedback_timer > 0.0:
		return
	var tree := get_tree()
	if tree != null and tree.paused:
		return
	var is_trigger: bool = false
	if event is InputEventKey:
		var kev := event as InputEventKey
		is_trigger = kev.pressed and not kev.echo and kev.keycode in [KEY_SPACE, KEY_E, KEY_J, KEY_Z, KEY_ENTER]
	elif event is InputEventMouseButton:
		var mev := event as InputEventMouseButton
		is_trigger = mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT
	if not is_trigger:
		return
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()
	if _input_lock_timer > 0.0:
		return
	submit_attempt()


func submit_attempt(forced_cursor_pos: float = -1.0) -> bool:
	if not active or _feedback_timer > 0.0:
		return false
	var pos := forced_cursor_pos if forced_cursor_pos >= 0.0 else _cursor_pos
	var dist := absf(pos - _zone_center)
	if dist <= _zone_half_width:
		_hits_done += 1
		var is_perf := dist <= _perfect_half_width
		if is_perf:
			_perfect_hits += 1
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("ui_select", -5.0, 1.18 if is_perf else 1.0)
		if _hits_done >= _required_hits:
			var all_perfect := _perfect_hits >= _required_hits
			var msg := "APARADA PERFEITA! Barreira quebrada!" if all_perfect else "ONDA APARADA! Guardiã atordoada!"
			var col := Color("#FFE66D") if all_perfect else Color("#6BF5E8")
			_finish_with(true, all_perfect, msg, col)
		else:
			_setup_next_strike()
			_input_lock_timer = 0.08
			if _hint_label:
				_hint_label.add_theme_color_override("font_color", Color("#FFE66D"))
				_hint_label.text = "BOM! Prepare o próximo aparar (%d/%d)!" % [_hits_done, _required_hits]
			if _bar_canvas:
				_bar_canvas.queue_redraw()
		return true
	else:
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("player_hurt", -5.5, 0.92)
		_finish_with(false, false, "ERROU O TEMPO! Maremoto atingiu Huwag!", Color("#FF6B6B"))
		return false


func _finish_with(success: bool, perfect: bool, msg: String, col: Color) -> void:
	_feedback_text = msg
	_feedback_color = col
	_feedback_timer = 0.45
	_pending_result = {
		"success": success,
		"perfect": perfect,
		"context_id": _context_id,
	}
	if _hint_label:
		_hint_label.add_theme_color_override("font_color", col)
		_hint_label.text = msg
	if _bar_canvas:
		_bar_canvas.queue_redraw()


func is_open() -> bool:
	return active


class _ParryBarView extends Control:
	var owner_ref: GuardianCombatMinigame = null

	func _draw() -> void:
		if owner_ref == null:
			return
		var w := size.x
		var h := size.y
		var track := Rect2(4.0, 4.0, w - 8.0, 16.0)

		# Fundo e borda da barra
		draw_rect(track, Color("#0A1018"), true)
		draw_rect(track, Color("#FFFFFF"), false, 1.5)

		# Zona válida (turquesa) e centro perfeito (dourado)
		var z_left := track.position.x + clampf(owner_ref._zone_center - owner_ref._zone_half_width, 0.0, 1.0) * track.size.x
		var z_right := track.position.x + clampf(owner_ref._zone_center + owner_ref._zone_half_width, 0.0, 1.0) * track.size.x
		draw_rect(Rect2(z_left, track.position.y + 1.5, maxf(2.0, z_right - z_left), track.size.y - 3.0), Color(0.18, 0.78, 0.88, 0.85), true)

		var p_left := track.position.x + clampf(owner_ref._zone_center - owner_ref._perfect_half_width, 0.0, 1.0) * track.size.x
		var p_right := track.position.x + clampf(owner_ref._zone_center + owner_ref._perfect_half_width, 0.0, 1.0) * track.size.x
		draw_rect(Rect2(p_left, track.position.y + 1.5, maxf(2.0, p_right - p_left), track.size.y - 3.0), Color("#FFE66D"), true)

		# Cursor deslizante
		var cx := track.position.x + clampf(owner_ref._cursor_pos, 0.0, 1.0) * track.size.x
		draw_rect(Rect2(cx - 2.5, track.position.y - 3.0, 5.0, track.size.y + 6.0), Color("#FFFFFF"), true)
		draw_rect(Rect2(cx - 1.0, track.position.y - 1.5, 2.0, track.size.y + 3.0), Color("#0D1B2A"), true)

		# Barra de tempo restante abaixo
		var t_ratio := clampf(owner_ref._time_remaining / maxf(0.1, owner_ref._max_time), 0.0, 1.0)
		var timer_rect := Rect2(4.0, 24.0, (w - 8.0) * t_ratio, 4.0)
		var t_col := Color("#56E6F5") if t_ratio > 0.35 else Color("#FF6B6B")
		draw_rect(Rect2(4.0, 24.0, w - 8.0, 4.0), Color("#1A2230"), true)
		draw_rect(timer_rect, t_col, true)
