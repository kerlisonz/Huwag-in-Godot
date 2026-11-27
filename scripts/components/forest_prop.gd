@tool
class_name ForestProp
extends StaticBody2D

## Prop de vegetação da floresta (árvore, arbusto, coqueiro) com colisão e Y-sort
## prontos para duplicar no Editor. Sincroniza textura com a percepção dos Atos 1–3,
## aplica balanço pixel-snapped ao vento ancorado na base e atenua a copa atrás do jogador.

const TEX_NORMAL: Texture2D = preload("res://assets/tilesets/v2/forest_v2_normal.png")
const TEX_DISTORTED: Texture2D = preload("res://assets/tilesets/v2/forest_v2_distorted.png")
const TEX_ACT3: Texture2D = preload("res://assets/tilesets/v2/forest_v2_act3.png")
const CANOPY_SHADER: Shader = preload("res://shaders/canopy_proximity.gdshader")

@export var sync_perception_texture: bool = true
@export var enable_wind_sway: bool = true
@export_range(0.0, 4.0, 0.1) var wind_strength: float = 1.4
@export_range(0.1, 6.0, 0.1) var wind_speed: float = 1.6
@export var enable_proximity_fade: bool = true
@export_range(16.0, 96.0, 1.0) var fade_radius: float = 36.0
@export_range(0.15, 1.0, 0.05) var min_alpha: float = 0.42

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

static var _shared_materials: Dictionary = {}
static var _shared_fade_materials: Array[ShaderMaterial] = []
static var _last_player_world_pos: Vector2 = Vector2(-999999.0, -999999.0)
static var _active_props: Array[ForestProp] = []
static var _gs_bound: Node = null
static var _last_visual_state_id: int = -1

var _prop_material: ShaderMaterial = null
var _cached_top_y: float = -75.0
var _registry_idx: int = -1
var _applied_state_id: int = -1


static func update_shared_player_pos(world_pos: Vector2) -> void:
	if world_pos == _last_player_world_pos:
		return
	_last_player_world_pos = world_pos
	for mat in _shared_fade_materials:
		if mat != null:
			mat.set_shader_parameter("player_world_pos", world_pos)


static func _get_shared_material(
	top_y: float,
	base_strength: float,
	base_speed: float,
	enable_wind: bool,
	prox_fade: bool,
	f_radius: float,
	m_alpha: float,
	is_higher: bool
) -> ShaderMaterial:
	var key := "%.1f|%.2f|%.2f|%d|%d|%.1f|%.2f" % [
		top_y, base_strength, base_speed, 1 if enable_wind else 0, 1 if prox_fade else 0, f_radius if prox_fade else 0.0, m_alpha if prox_fade else 1.0
	]
	if _shared_materials.has(key):
		var entry: Dictionary = _shared_materials[key]
		return entry["mat"] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = CANOPY_SHADER
	mat.set_shader_parameter("use_local_y", true)
	mat.set_shader_parameter("use_world_phase", true)
	mat.set_shader_parameter("local_top_y", top_y)
	mat.set_shader_parameter("local_anchor_y", 0.0)
	_apply_wind_uniforms_to_mat(mat, enable_wind, base_strength, base_speed, is_higher)
	mat.set_shader_parameter("proximity_fade_enabled", prox_fade)
	if prox_fade:
		mat.set_shader_parameter("use_shader_behind_check", true)
		mat.set_shader_parameter("fade_radius", f_radius)
		mat.set_shader_parameter("min_alpha", m_alpha)
		mat.set_shader_parameter("player_world_pos", _last_player_world_pos)
		_shared_fade_materials.append(mat)
	_shared_materials[key] = {
		"mat": mat,
		"enable_wind": enable_wind,
		"base_strength": base_strength,
		"base_speed": base_speed,
	}
	return mat


static func _apply_wind_uniforms_to_mat(mat: ShaderMaterial, enable_wind: bool, base_strength: float, base_speed: float, is_higher: bool) -> void:
	if not enable_wind:
		mat.set_shader_parameter("wind_strength", 0.0)
		mat.set_shader_parameter("wind_speed", base_speed)
		mat.set_shader_parameter("distortion_jitter", 0.0)
	elif is_higher:
		mat.set_shader_parameter("wind_strength", base_strength * 1.15)
		mat.set_shader_parameter("wind_speed", base_speed * 1.25)
		mat.set_shader_parameter("distortion_jitter", 0.7)
	else:
		mat.set_shader_parameter("wind_strength", base_strength)
		mat.set_shader_parameter("wind_speed", base_speed)
		mat.set_shader_parameter("distortion_jitter", 0.0)


static func _sync_shared_materials_state(is_higher: bool) -> void:
	for key in _shared_materials.keys():
		var entry: Dictionary = _shared_materials[key]
		var mat := entry["mat"] as ShaderMaterial
		if mat != null:
			_apply_wind_uniforms_to_mat(mat, bool(entry["enable_wind"]), float(entry["base_strength"]), float(entry["base_speed"]), is_higher)


static func _compute_visual_state_id(gs: Node) -> int:
	if gs == null or not is_instance_valid(gs):
		return 0
	if gs.has_method("is_unfiltered_act3") and bool(gs.call("is_unfiltered_act3")):
		return 2
	if gs.has_method("is_higher_dose") and bool(gs.call("is_higher_dose")):
		return 1
	return 0


static func _ensure_global_gs_binding(host: Node) -> Node:
	var gs := host.get_node_or_null("/root/GameState")
	if gs == null or _gs_bound == gs:
		return gs
	_gs_bound = gs
	if gs.has_signal("perception_changed") and not gs.is_connected("perception_changed", _on_global_perception_changed):
		gs.connect("perception_changed", _on_global_perception_changed)
	if gs.has_signal("higher_dose_changed") and not gs.is_connected("higher_dose_changed", _on_global_higher_dose_changed):
		gs.connect("higher_dose_changed", _on_global_higher_dose_changed)
	if gs.has_signal("variable_changed") and not gs.is_connected("variable_changed", _on_global_variable_changed):
		gs.connect("variable_changed", _on_global_variable_changed)
	return gs


static func _on_global_perception_changed(_mode: int) -> void:
	_sync_all_active_props()


static func _on_global_higher_dose_changed(_active: bool) -> void:
	_sync_all_active_props()


static func _on_global_variable_changed(var_name: String, _value: Variant) -> void:
	if var_name == "Ato":
		_sync_all_active_props()


static func _sync_all_active_props() -> void:
	if _gs_bound == null or not is_instance_valid(_gs_bound):
		return
	var state_id := _compute_visual_state_id(_gs_bound)
	if state_id == _last_visual_state_id:
		return
	_last_visual_state_id = state_id
	_sync_shared_materials_state(state_id == 1)
	var idx := _active_props.size() - 1
	while idx >= 0:
		var prop := _active_props[idx]
		if prop == null or not is_instance_valid(prop):
			var last_idx := _active_props.size() - 1
			if idx != last_idx:
				var moved: ForestProp = _active_props[last_idx]
				_active_props[idx] = moved
				if moved != null and is_instance_valid(moved):
					moved._registry_idx = idx
			_active_props.pop_back()
		else:
			prop._apply_visual_state(state_id)
		idx -= 1


func _register_active_prop() -> void:
	if _registry_idx >= 0:
		return
	_registry_idx = _active_props.size()
	_active_props.append(self)


func _unregister_active_prop() -> void:
	if _registry_idx < 0 or _registry_idx >= _active_props.size():
		_registry_idx = -1
		return
	var last_idx := _active_props.size() - 1
	if _registry_idx != last_idx:
		var moved: ForestProp = _active_props[last_idx]
		_active_props[_registry_idx] = moved
		if moved != null and is_instance_valid(moved):
			moved._registry_idx = _registry_idx
	_active_props.pop_back()
	_registry_idx = -1


func _ready() -> void:
	if sprite == null:
		sprite = get_node_or_null("Sprite2D") as Sprite2D

	set_process(false)
	if Engine.is_editor_hint():
		if sprite != null:
			if sync_perception_texture and sprite.texture == null:
				sprite.texture = TEX_NORMAL
			sprite.material = null
		return

	if sprite != null:
		var rect := sprite.get_rect()
		_cached_top_y = minf(rect.position.y, -8.0)

	_register_active_prop()
	var gs := _ensure_global_gs_binding(self)
	var state_id := _compute_visual_state_id(gs)
	if _last_visual_state_id != state_id:
		_last_visual_state_id = state_id
		_sync_shared_materials_state(state_id == 1)
	_apply_visual_state(state_id)


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		_unregister_active_prop()


func _apply_visual_state(state_id: int) -> void:
	if sprite == null or not is_instance_valid(sprite):
		return
	if Engine.is_editor_hint():
		if sync_perception_texture:
			sprite.texture = TEX_NORMAL
		return
	if _applied_state_id == state_id:
		return
	_applied_state_id = state_id

	var is_act3 := (state_id == 2)
	var is_higher := (state_id == 1)

	if sync_perception_texture:
		if is_act3:
			sprite.texture = TEX_ACT3
		elif is_higher:
			sprite.texture = TEX_DISTORTED
		else:
			sprite.texture = TEX_NORMAL

	if not enable_wind_sway and not enable_proximity_fade:
		_prop_material = null
		sprite.material = null
		return

	_prop_material = _get_shared_material(_cached_top_y, wind_strength, wind_speed, enable_wind_sway, enable_proximity_fade, fade_radius, min_alpha, is_higher)
	if sprite.material != _prop_material:
		sprite.material = _prop_material
