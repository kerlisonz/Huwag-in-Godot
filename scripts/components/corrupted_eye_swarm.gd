class_name CorruptedEyeSwarm
extends Node2D

## Gerencia enxame abundante de WatchingEye em pontos sombrios do mapa ou bordas
## durante o Modo Corrompido (sem excessos vermelhos), reagindo ao jogador em tempo real.

var _eyes: Array[WatchingEye] = []
var _screen_space_target_mode: bool = false
var _was_active: bool = false
var _cached_gs: Node = null
var _cached_player: Node2D = null


func _ready() -> void:
	z_index = 9
	_connect_gs()
	refresh_visibility()


func _exit_tree() -> void:
	_disconnect_gs()


func _connect_gs() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null or _cached_gs == gs:
		return
	_cached_gs = gs
	if gs.has_signal("higher_dose_changed") and not gs.is_connected("higher_dose_changed", _on_gs_state_changed):
		gs.connect("higher_dose_changed", _on_gs_state_changed)
	if gs.has_signal("perception_changed") and not gs.is_connected("perception_changed", _on_gs_state_changed):
		gs.connect("perception_changed", _on_gs_state_changed)
	if gs.has_signal("switch_changed") and not gs.is_connected("switch_changed", _on_gs_switch_or_var_changed):
		gs.connect("switch_changed", _on_gs_switch_or_var_changed)
	if gs.has_signal("variable_changed") and not gs.is_connected("variable_changed", _on_gs_switch_or_var_changed):
		gs.connect("variable_changed", _on_gs_switch_or_var_changed)


func _disconnect_gs() -> void:
	if _cached_gs == null or not is_instance_valid(_cached_gs):
		_cached_gs = null
		return
	if _cached_gs.is_connected("higher_dose_changed", _on_gs_state_changed):
		_cached_gs.disconnect("higher_dose_changed", _on_gs_state_changed)
	if _cached_gs.is_connected("perception_changed", _on_gs_state_changed):
		_cached_gs.disconnect("perception_changed", _on_gs_state_changed)
	if _cached_gs.is_connected("switch_changed", _on_gs_switch_or_var_changed):
		_cached_gs.disconnect("switch_changed", _on_gs_switch_or_var_changed)
	if _cached_gs.is_connected("variable_changed", _on_gs_switch_or_var_changed):
		_cached_gs.disconnect("variable_changed", _on_gs_switch_or_var_changed)
	_cached_gs = null


func _on_gs_state_changed(_arg: Variant = null) -> void:
	refresh_visibility()


func _on_gs_switch_or_var_changed(key: String, _val: Variant) -> void:
	if key in ["Ato", "Intoxicacao", "006b_Dose_maior_pilulas", "006d_Enfermeira_reverteu_dose", "022_Ato3_iniciado"]:
		refresh_visibility()


func setup_world_swarm(anchor_points: Array, seed_val: int = 1042, base_scale: float = 0.92) -> void:
	_clear_eyes()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in range(anchor_points.size()):
		var pt: Vector2 = anchor_points[i] if anchor_points[i] is Vector2 else Vector2(anchor_points[i].get("pos", Vector2.ZERO))
		var scl: float = base_scale
		if anchor_points[i] is Dictionary:
			scl = float(anchor_points[i].get("scale", rng.randf_range(base_scale * 0.78, base_scale * 1.25)))
		else:
			scl = rng.randf_range(base_scale * 0.78, base_scale * 1.25)

		var eye := WatchingEye.new()
		eye.name = "SwarmEye_%d" % i
		eye.position = pt
		eye.scale = Vector2(scl, scl)
		eye.externally_tracked = true
		eye.set_variant((i + rng.randi_range(0, 3)) % 4)
		eye.max_offset = Vector2(4.0, 2.0)
		eye.tracking_distance_scale = 32.0
		eye.modulate = Color(0.90, 0.88, 1.0, rng.randf_range(0.76, 0.96))
		add_child(eye)
		_eyes.append(eye)
	refresh_visibility()


func setup_screen_edge_swarm() -> void:
	_screen_space_target_mode = true
	var edge_pts := [
		{"pos": Vector2(22, 42), "scale": 0.78},
		{"pos": Vector2(616, 46), "scale": 0.82},
		{"pos": Vector2(18, 178), "scale": 0.72},
		{"pos": Vector2(622, 184), "scale": 0.76},
		{"pos": Vector2(26, 336), "scale": 0.85},
		{"pos": Vector2(612, 334), "scale": 0.85},
		{"pos": Vector2(318, 16), "scale": 0.70},
		{"pos": Vector2(465, 18), "scale": 0.68},
	]
	setup_world_swarm(edge_pts, 8891, 0.76)
	for i in range(_eyes.size()):
		_eyes[i].modulate.a = 0.58


func get_eye_count() -> int:
	return _eyes.size()


func get_eyes() -> Array[WatchingEye]:
	return _eyes


func is_corrupted_active() -> bool:
	if (_cached_gs == null or not is_instance_valid(_cached_gs)) and is_inside_tree():
		_cached_gs = get_node_or_null("/root/GameState")
	if _cached_gs == null:
		return false
	var corrupted: bool = _cached_gs.has_method("is_corrupted_mode") and bool(_cached_gs.call("is_corrupted_mode"))
	var act3: bool = _cached_gs.has_method("is_unfiltered_act3") and bool(_cached_gs.call("is_unfiltered_act3"))
	return corrupted and not act3


func refresh_visibility() -> void:
	var active := is_corrupted_active()
	visible = active
	set_process(active)
	for eye in _eyes:
		if is_instance_valid(eye):
			eye.set_process(active)
	if active and not _was_active:
		if has_node("/root/AudioManager") and is_inside_tree():
			get_node("/root/AudioManager").play_sfx("eye_open", -12.0, 0.95)
	_was_active = active


func _process(_delta: float) -> void:
	if not visible:
		set_process(false)
		return
	if _cached_player == null or not is_instance_valid(_cached_player) or not _cached_player.is_inside_tree():
		var tree := get_tree()
		if tree == null:
			return
		_cached_player = tree.get_first_node_in_group("player") as Node2D
	if _cached_player == null or not is_instance_valid(_cached_player):
		return
	if _screen_space_target_mode:
		var screen_pos := _cached_player.get_global_transform_with_canvas().origin
		for eye in _eyes:
			if is_instance_valid(eye):
				eye.update_tracking_for_position(screen_pos)
	else:
		var ppos := _cached_player.global_position
		for eye in _eyes:
			if is_instance_valid(eye):
				eye.update_tracking_for_position(ppos)


func _clear_eyes() -> void:
	for e in _eyes:
		if is_instance_valid(e):
			e.queue_free()
	_eyes.clear()
