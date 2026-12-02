extends CharacterBody2D
class_name AquaticCreature

signal interaction_requested
signal creature_interacted
signal boss_defeated
signal boss_phase_dialogue_requested(phase_id: String)
signal boss_attack_telegraphed(attack_kind: String, origin: Vector2, target_pos: Vector2)
signal boss_minigame_requested(context_id: String, phase: int)
signal boss_hp_changed(current_hp: int, max_hp: int, phase: int)

enum BossState {
	DORMANT = 0,
	IDLE_COMBAT = 1,
	TELEGRAPH_WAVE = 2,
	ATTACK_WAVE = 3,
	TELEGRAPH_LUNGE = 4,
	ATTACK_LUNGE = 5,
	STAGGERED = 6,
	DEFEATED = 7,
	TELEGRAPH_VOLLEY = 8,
	ATTACK_VOLLEY = 9,
	MINIGAME_CLASH = 10,
}

@export var max_hp: int = 320
@export var current_hp: int = 320
@export var move_speed: float = 68.0
@export var wave_damage: int = 18
@export var lunge_damage: int = 22
@export var volley_damage: int = 15
@export var wave_radius: float = 68.0
@export var lunge_speed: float = 250.0
@export var hit_radius: float = 28.0

var boss_state: BossState = BossState.DORMANT
var is_hostile: bool = false
var is_defeated: bool = false
var current_phase: int = 1
var minigame_active: bool = false

const GUARDIAN_FRAMES: SpriteFrames = preload("res://assets/sprites/enemies/lagoon_guardian/lagoon_guardian_spriteframes.tres")

var _bob_time: float = 0.0
var _state_timer: float = 0.0
var _attack_cooldown: float = 1.05
var _hit_flash_timer: float = 0.0
var _hurt_anim_timer: float = 0.0
var _facing: String = "down"
var _knockback_vel: Vector2 = Vector2.ZERO
var _lunge_dir: Vector2 = Vector2.DOWN
var _lunge_target: Vector2 = Vector2.ZERO
var _lunge_chain_remaining: int = 0
var _volley_dir: Vector2 = Vector2.DOWN
var _attack_cycle: int = 0
var _special_cycle_counter: int = 0
var _wave_damage_applied: bool = false
var _lunge_damage_applied: bool = false
var _phase2_triggered: bool = false
var _phase3_triggered: bool = false
var _home_pos: Vector2 = Vector2.ZERO
var _cached_player: Node2D = null
var _cached_gs: Node = null
var _was_drawing_boss: bool = false
var _active_boss_vfx: Array[AnimatedSprite2D] = []

@onready var sprite: AnimatedSprite2D = (get_node_or_null("AnimatedSprite2D") if has_node("AnimatedSprite2D") else get_node_or_null("Sprite2D")) as AnimatedSprite2D
@onready var interact_area: Interactable = (get_node_or_null("CreatureInteractable") if has_node("CreatureInteractable") else get_node_or_null("Interactable")) as Interactable
@onready var aura_light: PointLight2D = get_node_or_null("PointLight2D") as PointLight2D
@onready var aura_particles: CPUParticles2D = get_node_or_null("AuraParticles") as CPUParticles2D
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D


func _ready() -> void:
	_home_pos = global_position
	current_hp = max_hp
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.sprite_frames = GUARDIAN_FRAMES
		sprite.position = Vector2(0.0, -10.0)
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle_down"):
			sprite.play("idle_down")
	if is_inside_tree():
		_cached_gs = get_node_or_null("/root/GameState")
	if interact_area:
		interact_area.interaction_id = "Criatura_Lagoa"
		interact_area.title = "Guardião da Lagoa Azul"
		interact_area.verb = "Aproximar"
		if not interact_area.interacted.is_connected(_on_interacted):
			interact_area.interacted.connect(_on_interacted)


func _is_dialogue_locked() -> bool:
	if (_cached_gs == null or not is_instance_valid(_cached_gs)) and is_inside_tree():
		_cached_gs = get_node_or_null("/root/GameState")
	if _cached_gs != null:
		if bool(_cached_gs.get("dialogue_active")) or bool(_cached_gs.get("sleep_transition_active")):
			return true
	return false


func start_boss_fight() -> void:
	if is_defeated or is_hostile:
		return
	var gs := get_node_or_null("/root/GameState")
	if gs and gs.has_method("are_all_forest_santelmos_defeated") and not gs.is_unfiltered_act3() and not gs.are_all_forest_santelmos_defeated():
		var rem: int = gs.get_remaining_forest_santelmo_count()
		gs.notification_requested.emit("Purifique mais %d Santelmo(s) na floresta antes de enfrentar a Guardiã." % rem)
		return
	is_hostile = true
	boss_state = BossState.IDLE_COMBAT
	current_hp = max_hp
	current_phase = 1
	minigame_active = false
	_attack_cooldown = 0.95
	_state_timer = 0.0
	_attack_cycle = 0
	_special_cycle_counter = 0
	_lunge_chain_remaining = 0
	_phase2_triggered = false
	_phase3_triggered = false
	collision_mask = 0
	add_to_group("combat_target")
	add_to_group("water_target")
	add_to_group("enemies")
	if interact_area:
		interact_area.visible = false
		interact_area.set_deferred("monitoring", false)
		interact_area.set_deferred("monitorable", false)
	if has_node("/root/AudioManager"):
		var am := get_node("/root/AudioManager")
		am.play_sfx("boss_roar", -7.5)
		if am.has_method("sync_adaptive_soundtrack"):
			am.call("sync_adaptive_soundtrack", "forest_clearing", true)
	boss_hp_changed.emit(current_hp, max_hp, current_phase)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_bob_time += delta * 2.4
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if _hurt_anim_timer > 0.0:
		_hurt_anim_timer = maxf(0.0, _hurt_anim_timer - delta)

	if sprite:
		var bob_amp := 1.5 if not is_hostile else 2.2
		sprite.position.y = -10.0 + (roundf(sin(_bob_time) * bob_amp) if not is_defeated else 0.0)
		if _hit_flash_timer > 0.0:
			sprite.modulate = Color(1.0, 0.45, 0.45, 1.0)
		elif boss_state == BossState.STAGGERED:
			sprite.modulate = Color(0.72, 0.92, 1.0, 0.92)
		elif is_hostile:
			sprite.modulate = Color(0.95, 0.80, 0.86, 1.0) if current_phase >= 2 else Color.WHITE
		else:
			sprite.modulate = Color.WHITE

	if aura_light:
		var base_e := 0.85 if not is_hostile else (1.35 if current_phase >= 2 else 1.15)
		aura_light.energy = base_e + sin(_bob_time * 1.4) * 0.16
		aura_light.color = Color(0.95, 0.32, 0.42, 1.0) if is_hostile else Color(0.28, 0.85, 0.96, 1.0)

	if not is_hostile or is_defeated:
		velocity = Vector2.ZERO
		_animate_guardian()
		if _was_drawing_boss:
			_was_drawing_boss = false
			queue_redraw()
		return

	if _is_dialogue_locked() or minigame_active:
		velocity = Vector2.ZERO
		_animate_guardian()
		_was_drawing_boss = true
		queue_redraw()
		return

	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 420.0 * delta)
	_update_boss_fsm(delta)
	move_and_slide()
	_animate_guardian()
	global_position.x = clampf(global_position.x, 160.0, 780.0)
	global_position.y = clampf(global_position.y, 100.0, 440.0)
	_was_drawing_boss = true
	queue_redraw()


func _find_player() -> Node2D:
	if _cached_player != null and is_instance_valid(_cached_player) and _cached_player.is_inside_tree() and not _cached_player.is_queued_for_deletion():
		return _cached_player
	if not is_inside_tree() or get_tree() == null:
		return null
	_cached_player = get_tree().get_first_node_in_group("player") as Node2D
	return _cached_player


func _update_boss_fsm(delta: float) -> void:
	var player := _find_player()
	var dist_to_player := global_position.distance_to(player.global_position) if player != null else 9999.0

	match boss_state:
		BossState.IDLE_COMBAT:
			_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
			if player != null:
				var desired_dist := 54.0
				var to_player := player.global_position - global_position
				var spd := move_speed * (1.30 if current_phase >= 3 else (1.18 if current_phase >= 2 else 1.0))
				if dist_to_player > desired_dist + 12.0:
					velocity = to_player.normalized() * spd + _knockback_vel
				elif dist_to_player < desired_dist - 14.0:
					velocity = -to_player.normalized() * (spd * 0.55) + _knockback_vel
				else:
					var tangent := Vector2(-to_player.y, to_player.x).normalized()
					velocity = tangent * (spd * 0.62) + _knockback_vel
			else:
				velocity = _knockback_vel

			if _attack_cooldown <= 0.0 and player != null:
				if current_phase >= 2 and _special_cycle_counter >= 4:
					_special_cycle_counter = 0
					trigger_minigame_clash("periodic_tidal_clash")
					return
				var slot := _attack_cycle % 3
				if slot == 0 and dist_to_player <= wave_radius + 18.0:
					_begin_wave_telegraph(player.global_position)
				elif slot == 1:
					_begin_volley_telegraph(player.global_position)
				else:
					_lunge_chain_remaining = 1 if current_phase >= 3 else 0
					_begin_lunge_telegraph(player.global_position)
				_attack_cycle += 1
				if current_phase >= 2:
					_special_cycle_counter += 1

		BossState.TELEGRAPH_WAVE:
			velocity = _knockback_vel * 0.4
			_state_timer -= delta
			if _state_timer <= 0.0:
				_execute_wave_attack()

		BossState.ATTACK_WAVE:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if not _wave_damage_applied:
				_wave_damage_applied = true
				_check_wave_hit_on_player()
			if _state_timer <= 0.0:
				_enter_staggered(0.75 if current_phase >= 3 else 0.90)

		BossState.TELEGRAPH_LUNGE:
			velocity = _knockback_vel * 0.35
			_state_timer -= delta
			if _state_timer <= 0.0:
				_execute_lunge_attack()

		BossState.ATTACK_LUNGE:
			_state_timer -= delta
			var cur_lunge_spd := lunge_speed * (1.14 if current_phase >= 3 else 1.0)
			velocity = _lunge_dir * cur_lunge_spd + _knockback_vel * 0.25
			_check_lunge_hit_on_player()
			if _state_timer <= 0.0:
				if _lunge_chain_remaining > 0 and player != null:
					_lunge_chain_remaining -= 1
					_begin_lunge_telegraph(player.global_position, true)
				else:
					_enter_staggered(0.80 if current_phase >= 3 else 0.95)

		BossState.TELEGRAPH_VOLLEY:
			velocity = _knockback_vel * 0.3
			_state_timer -= delta
			if _state_timer <= 0.0:
				_execute_volley_attack()

		BossState.ATTACK_VOLLEY:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_staggered(0.78 if current_phase >= 3 else 0.95)

		BossState.MINIGAME_CLASH:
			velocity = Vector2.ZERO

		BossState.STAGGERED:
			velocity = _knockback_vel * 0.65
			_state_timer -= delta
			if _state_timer <= 0.0:
				boss_state = BossState.IDLE_COMBAT
				_attack_cooldown = 0.68 if current_phase >= 3 else (0.82 if current_phase >= 2 else 1.05)


func _begin_wave_telegraph(target_pos: Vector2) -> void:
	boss_state = BossState.TELEGRAPH_WAVE
	_state_timer = 0.64 if current_phase >= 2 else 0.74
	_wave_damage_applied = false
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("boss_telegraph", -7.5)
	boss_attack_telegraphed.emit("wave", global_position, target_pos)


func _track_boss_vfx(vfx: AnimatedSprite2D) -> void:
	for i in range(_active_boss_vfx.size() - 1, -1, -1):
		var old := _active_boss_vfx[i]
		if old == null or not is_instance_valid(old) or old.is_queued_for_deletion():
			_active_boss_vfx.remove_at(i)
	if vfx != null and is_instance_valid(vfx):
		_active_boss_vfx.append(vfx)


func _clear_active_boss_vfx() -> void:
	for vfx in _active_boss_vfx:
		if vfx != null and is_instance_valid(vfx) and not vfx.is_queued_for_deletion():
			vfx.queue_free()
	_active_boss_vfx.clear()


func _execute_wave_attack() -> void:
	boss_state = BossState.ATTACK_WAVE
	_state_timer = 0.34
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("water_splash", -7.5)
	for i in range(4):
		var ang := float(i) * PI * 0.5 + PI * 0.25
		var offset := Vector2(cos(ang), sin(ang)) * (wave_radius * 0.58)
		var vfx := VfxLibrary.spawn_burst(self, "water_splash", global_position + offset, {
			"scale": Vector2(0.75, 0.75),
			"speed_scale": 2.6,
			"duration": 0.55,
			"z_index": 6,
		})
		_track_boss_vfx(vfx)


func _check_wave_hit_on_player() -> void:
	var player := _find_player()
	if player == null:
		return
	var dist := global_position.distance_to(player.global_position)
	# Hitbox estritamente fiel ao anel visual do telégrafo
	if dist <= wave_radius:
		if player.has_method("apply_hit"):
			player.call("apply_hit", wave_damage, global_position)


func _begin_lunge_telegraph(target_pos: Vector2, is_chain: bool = false) -> void:
	boss_state = BossState.TELEGRAPH_LUNGE
	_state_timer = (0.42 if is_chain else (0.54 if current_phase >= 3 else (0.60 if current_phase >= 2 else 0.68)))
	_lunge_damage_applied = false
	_lunge_dir = (target_pos - global_position).normalized()
	if _lunge_dir.length_squared() < 0.01:
		_lunge_dir = Vector2.DOWN
	_lunge_target = global_position + _lunge_dir * 115.0
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("boss_telegraph", -7.5, 1.06 if is_chain else 0.92)
	boss_attack_telegraphed.emit("lunge", global_position, _lunge_target)


func _begin_volley_telegraph(target_pos: Vector2) -> void:
	boss_state = BossState.TELEGRAPH_VOLLEY
	_state_timer = 0.56 if current_phase >= 3 else (0.64 if current_phase >= 2 else 0.72)
	_volley_dir = (target_pos - global_position).normalized()
	if _volley_dir.length_squared() < 0.01:
		_volley_dir = Vector2.DOWN
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("boss_telegraph", -7.5, 1.15)
	boss_attack_telegraphed.emit("volley", global_position, target_pos)


func _execute_volley_attack() -> void:
	boss_state = BossState.ATTACK_VOLLEY
	_state_timer = 0.32
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("water_splash", -7.0, 1.12)
	var parent_node := get_parent()
	if parent_node == null:
		return
	var bolt_count := 7 if current_phase >= 3 else (5 if current_phase >= 2 else 3)
	var arc_total := 1.45 if current_phase >= 3 else (1.08 if current_phase >= 2 else 0.66)
	var bolt_spd := 195.0 if current_phase >= 3 else (178.0 if current_phase >= 2 else 160.0)
	for i in range(bolt_count):
		var frac := (float(i) / float(maxi(1, bolt_count - 1))) - 0.5
		var dir_vec := _volley_dir.rotated(frac * arc_total)
		var bolt := _GuardianWaterBolt.new()
		bolt.shooter = self
		bolt.direction = dir_vec
		bolt.speed = bolt_spd
		bolt.damage = volley_damage + (2 if current_phase >= 3 else 0)
		bolt.global_position = global_position + dir_vec * 18.0
		parent_node.add_child(bolt)


func trigger_minigame_clash(context_id: String) -> void:
	if is_defeated or not is_hostile or minigame_active:
		return
	minigame_active = true
	boss_state = BossState.MINIGAME_CLASH
	velocity = Vector2.ZERO
	_clear_active_boss_vfx()
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("boss_roar", -6.5, 0.96)
	boss_minigame_requested.emit(context_id, current_phase)
	queue_redraw()


func resolve_minigame_outcome(success: bool, perfect: bool, _context_id: String = "") -> void:
	minigame_active = false
	if is_defeated:
		return
	var player := _find_player()
	if success:
		var counter_dmg := 56 if perfect else 42
		if has_node("/root/AudioManager"):
			var am := get_node("/root/AudioManager")
			am.play_sfx("water_splash", -5.0, 1.2)
			am.play_sfx("melee_hit", -5.5, 0.92)
		var vfx := VfxLibrary.spawn_burst(self, "water_splash", global_position, {
			"scale": Vector2(1.1, 1.1),
			"speed_scale": 2.4,
			"duration": 0.55,
			"z_index": 7,
		})
		_track_boss_vfx(vfx)
		if has_node("/root/GameState"):
			get_node("/root/GameState").notification_requested.emit(
				"CONTRA-ATAQUE PERFEITO! Guardiã vulnerável (-%d HP)!" % counter_dmg
				if perfect else
				"Barreira d'água quebrada! Guardiã atordoada (-%d HP)!" % counter_dmg
			)
		_enter_staggered(2.4 if perfect else 2.0)
		_apply_boss_damage(counter_dmg, player.global_position if player != null else global_position + Vector2.LEFT * 24.0, false, true)
	else:
		var fail_dmg := 28 if current_phase >= 3 else 24
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("boss_roar", -6.0, 0.88)
		if player != null:
			if player.has_method("apply_hit"):
				player.call("apply_hit", fail_dmg, global_position)
			elif player.has_method("take_damage"):
				player.call("take_damage", fail_dmg, global_position)
		if has_node("/root/GameState"):
			get_node("/root/GameState").notification_requested.emit("A onda da Guardiã rompeu sua guarda! (-%d HP)" % fail_dmg)
		boss_state = BossState.IDLE_COMBAT
		_attack_cooldown = 0.72
	queue_redraw()


func _execute_lunge_attack() -> void:
	boss_state = BossState.ATTACK_LUNGE
	_state_timer = 0.34
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("boss_roar", -8.5, 1.08)
	var vfx := VfxLibrary.spawn_burst(self, "water_jet", global_position, {
		"rotation": _lunge_dir.angle(),
		"scale": Vector2(0.95, 0.95),
		"speed_scale": 1.35,
		"duration": 0.34,
		"z_index": 5,
	})
	_track_boss_vfx(vfx)


func _check_lunge_hit_on_player() -> void:
	if _lunge_damage_applied:
		return
	var player := _find_player()
	if player == null:
		return
	# Hitbox fiel ao corpo visível do sprite durante o bote (24 px)
	if global_position.distance_to(player.global_position) <= 24.0:
		_lunge_damage_applied = true
		if player.has_method("apply_hit"):
			player.call("apply_hit", lunge_damage, global_position)


func _enter_staggered(duration: float) -> void:
	boss_state = BossState.STAGGERED
	_state_timer = duration
	velocity = Vector2.ZERO


func query_melee_hit(attacker_pos: Vector2, swing_dir: Vector2, attack_radius: float, attack_arc_degrees: float, damage: int, hit_ids: Variant = null) -> Array[Dictionary]:
	if not is_hostile or is_defeated or not is_inside_tree():
		return []
	var id_int := get_instance_id()
	var id_str := str(id_int)
	if typeof(hit_ids) == TYPE_DICTIONARY:
		var dict_ids := hit_ids as Dictionary
		if dict_ids.has(id_int) or dict_ids.has(id_str):
			return []
	elif typeof(hit_ids) == TYPE_ARRAY:
		var arr_ids := hit_ids as Array
		if id_int in arr_ids or id_str in arr_ids:
			return []

	if not PlayerController.is_point_in_attack_cone(attacker_pos, swing_dir, global_position, hit_radius, attack_radius, attack_arc_degrees):
		return []

	if typeof(hit_ids) == TYPE_DICTIONARY:
		var dict_ids := hit_ids as Dictionary
		dict_ids[id_int] = true
		dict_ids[id_str] = true
	elif typeof(hit_ids) == TYPE_ARRAY:
		(hit_ids as Array).append(id_int)

	receive_melee_hit(damage, attacker_pos)
	return [{
		"id": id_str,
		"pos": global_position,
		"damage": damage
	}]


func take_damage(amount: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_defeated:
		return
	if not is_hostile:
		start_boss_fight()
	_apply_boss_damage(amount, from_pos if from_pos != Vector2.ZERO else global_position + Vector2.LEFT * 24.0, false)


func receive_melee_hit(damage: int, from_pos: Vector2) -> void:
	if is_defeated:
		return
	if not is_hostile:
		start_boss_fight()
	_apply_boss_damage(damage, from_pos, false)


func query_water_hit(attacker_pos: Vector2, aim_dir: Vector2, max_range: float, cone_deg: float, damage: int) -> Array[Dictionary]:
	if not is_hostile or is_defeated or not is_inside_tree():
		return []
	if not PlayerController.is_point_in_attack_cone(attacker_pos, aim_dir, global_position, hit_radius, max_range, cone_deg):
		return []
	receive_water_hit(damage, attacker_pos)
	return [{
		"id": str(get_instance_id()),
		"pos": global_position,
		"label": "-%d" % damage,
		"damage": damage
	}]


func receive_water_hit(damage: int, from_pos: Vector2) -> void:
	if is_defeated:
		return
	if not is_hostile:
		start_boss_fight()
	_apply_boss_damage(damage, from_pos, true)


func _apply_boss_damage(damage: int, from_pos: Vector2, _is_water: bool, from_minigame: bool = false) -> void:
	if is_defeated:
		return
	var mult := 1.35 if (boss_state == BossState.STAGGERED and not from_minigame) else 1.0
	var bonus_dmg := int(round(float(damage) * mult))
	current_hp = clampi(current_hp - bonus_dmg, 0, max_hp)
	_hit_flash_timer = 0.18
	_hurt_anim_timer = 0.24
	var push_dir := (global_position - from_pos).normalized()
	if push_dir.length_squared() < 0.01:
		push_dir = Vector2.UP
	_knockback_vel = push_dir * 135.0

	var hp_ratio := float(current_hp) / float(maxi(1, max_hp))
	boss_hp_changed.emit(current_hp, max_hp, current_phase)
	if current_hp <= 0:
		_handle_boss_defeat()
		return

	if not _phase2_triggered and hp_ratio <= 0.66:
		_phase2_triggered = true
		current_phase = 2
		_special_cycle_counter = 0
		_clear_active_boss_vfx()
		_enter_staggered(0.65)
		boss_hp_changed.emit(current_hp, max_hp, current_phase)
		boss_phase_dialogue_requested.emit("phase_2")
	elif not _phase3_triggered and hp_ratio <= 0.33:
		_phase3_triggered = true
		current_phase = 3
		_special_cycle_counter = 0
		_clear_active_boss_vfx()
		_enter_staggered(0.65)
		boss_hp_changed.emit(current_hp, max_hp, current_phase)
		boss_phase_dialogue_requested.emit("phase_3")

	queue_redraw()


func _handle_boss_defeat() -> void:
	is_defeated = true
	is_hostile = false
	boss_state = BossState.DEFEATED
	velocity = Vector2.ZERO
	_knockback_vel = Vector2.ZERO
	_clear_active_boss_vfx()
	remove_from_group("combat_target")
	remove_from_group("water_target")
	remove_from_group("enemies")

	if has_node("/root/GameState"):
		var gs := get_node("/root/GameState")
		gs.water_boss_defeated = true
		gs.call("set_switch", "016_Magia_de_agua_obtida", true)

	if has_node("/root/AudioManager"):
		var am := get_node("/root/AudioManager")
		am.play_sfx("santelmo_defeat", -6.5)
		if am.has_method("sync_adaptive_soundtrack"):
			am.call("sync_adaptive_soundtrack", "forest_clearing", false)

	VfxLibrary.spawn_burst(self, "water_splash", global_position, {
		"scale": Vector2(1.15, 1.15),
		"speed_scale": 2.2,
		"duration": 0.65,
		"z_index": 7,
	})
	if interact_area:
		interact_area.visible = true
		interact_area.title = "Guardião Acalmado"
		interact_area.verb = "Ouvir"
		interact_area.set_deferred("monitoring", true)
		interact_area.set_deferred("monitorable", true)

	boss_defeated.emit()
	_play_guardian_anim("death")
	queue_redraw()


func _update_guardian_facing(vec: Vector2) -> void:
	if vec.length_squared() < 0.01:
		return
	if absf(vec.x) > absf(vec.y):
		_facing = "right" if vec.x >= 0.0 else "left"
	else:
		_facing = "down" if vec.y >= 0.0 else "up"


func _play_guardian_anim(prefix: String) -> void:
	if not sprite or not sprite.sprite_frames:
		return
	var anim_name := "%s_%s" % [prefix, _facing]
	if sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name or (prefix != "death" and not sprite.is_playing()):
			sprite.play(anim_name)


func _animate_guardian() -> void:
	if not sprite:
		return
	if is_defeated or boss_state == BossState.DEFEATED:
		_play_guardian_anim("death")
		return
	if _hurt_anim_timer > 0.0:
		_play_guardian_anim("hurt")
		return
	var player := _find_player()
	match boss_state:
		BossState.TELEGRAPH_LUNGE, BossState.ATTACK_LUNGE:
			_update_guardian_facing(_lunge_dir)
			_play_guardian_anim("attack1")
		BossState.TELEGRAPH_WAVE, BossState.ATTACK_WAVE, BossState.TELEGRAPH_VOLLEY, BossState.ATTACK_VOLLEY, BossState.MINIGAME_CLASH:
			if player != null:
				_update_guardian_facing(player.global_position - global_position)
			_play_guardian_anim("attack2")
		BossState.IDLE_COMBAT:
			if velocity.length_squared() > 9.0:
				_update_guardian_facing(velocity)
				_play_guardian_anim("run" if current_phase >= 2 else "walk")
			else:
				if player != null:
					_update_guardian_facing(player.global_position - global_position)
				_play_guardian_anim("idle")
		_:
			if not is_hostile and player != null:
				_update_guardian_facing(player.global_position - global_position)
			_play_guardian_anim("idle")


func _draw() -> void:
	if not is_hostile and not is_defeated:
		return

	# Telégrafos visuais claros no chão antes dos golpes do Boss
	if boss_state == BossState.TELEGRAPH_WAVE:
		var total_t := 0.64 if current_phase >= 2 else 0.74
		var p := 1.0 - clampf(_state_timer / total_t, 0.0, 1.0)
		draw_circle(Vector2.ZERO, wave_radius * p, Color(0.95, 0.25, 0.35, 0.20 + 0.18 * p))
		draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 36, Color(1.0, 0.38, 0.44, 0.85), 2.0)
	elif boss_state == BossState.ATTACK_WAVE:
		draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 36, Color(0.45, 0.92, 1.0, 0.90), 3.0)
	elif boss_state == BossState.TELEGRAPH_LUNGE:
		var total_t := 0.62 if current_phase >= 2 else 0.70
		var p := 1.0 - clampf(_state_timer / total_t, 0.0, 1.0)
		var local_end := _lunge_dir * 105.0
		var perp := Vector2(-_lunge_dir.y, _lunge_dir.x) * 14.0
		var poly := PackedVector2Array([-perp, local_end - perp, local_end + perp, perp])
		draw_colored_polygon(poly, Color(0.95, 0.24, 0.32, 0.16 + 0.22 * p))
		draw_line(Vector2.ZERO, local_end, Color(1.0, 0.42, 0.42, 0.88), 2.2)
	elif boss_state == BossState.TELEGRAPH_VOLLEY:
		var total_v := 0.56 if current_phase >= 3 else (0.64 if current_phase >= 2 else 0.72)
		var pv := 1.0 - clampf(_state_timer / total_v, 0.0, 1.0)
		var bolts := 7 if current_phase >= 3 else (5 if current_phase >= 2 else 3)
		var arc_tot := 1.45 if current_phase >= 3 else (1.08 if current_phase >= 2 else 0.66)
		for i in range(bolts):
			var frac := (float(i) / float(maxi(1, bolts - 1))) - 0.5
			var ray := _volley_dir.rotated(frac * arc_tot) * (76.0 * (0.4 + 0.6 * pv))
			draw_line(Vector2.ZERO, ray, Color(0.32, 0.90, 1.0, 0.82), 1.8)
		draw_arc(Vector2.ZERO, 20.0 + 10.0 * pv, 0.0, TAU, 24, Color(0.45, 0.95, 1.0, 0.85), 2.0)
	elif boss_state == BossState.MINIGAME_CLASH:
		draw_circle(Vector2.ZERO, 34.0, Color(0.20, 0.82, 0.96, 0.24))
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 28, Color("#7CF3FF"), 2.4)
	elif boss_state == BossState.STAGGERED:
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 24, Color(0.55, 0.92, 1.0, 0.55), 1.5)

	# Barra de HP do Boss acima do Guardião durante o combate
	if is_hostile and not is_defeated:
		var bar_w := 64.0
		var bar_h := 5.0
		var bar_pos := Vector2(-bar_w * 0.5, -34.0)
		var ratio := clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		draw_rect(Rect2(bar_pos - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.05, 0.06, 0.10, 0.92), true)
		var fill_col := Color("#38B6FF") if current_phase == 1 else (Color("#F59E0B") if current_phase == 2 else Color("#EF4444"))
		draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, bar_h)), fill_col, true)


func _on_interacted(_ia: Interactable) -> void:
	if is_hostile:
		return
	interaction_requested.emit()
	creature_interacted.emit()


class _GuardianWaterBolt extends Area2D:
	var shooter: Node2D = null
	var direction: Vector2 = Vector2.RIGHT
	var speed: float = 175.0
	var damage: int = 15
	var _life: float = 1.65
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 6
		monitoring = true
		monitorable = false
		var col := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 6.0
		col.shape = circ
		add_child(col)
		body_entered.connect(_on_body_entered)

	func _physics_process(delta: float) -> void:
		if has_node("/root/GameState"):
			var gs := get_node("/root/GameState")
			if bool(gs.get("dialogue_active")) or bool(gs.get("sleep_transition_active")):
				return
		if shooter != null and is_instance_valid(shooter) and bool(shooter.get("minigame_active")):
			return
		_t += delta
		_life -= delta
		position += direction * speed * delta
		queue_redraw()
		if _life <= 0.0:
			queue_free()

	func _draw() -> void:
		var r := 5.4 + sin(_t * 20.0) * 1.0
		draw_circle(Vector2.ZERO, r + 2.0, Color(0.14, 0.66, 0.92, 0.55))
		draw_circle(Vector2.ZERO, r, Color(0.32, 0.90, 1.0, 0.95))
		draw_circle(Vector2.ZERO, 2.0, Color(0.92, 1.0, 1.0, 1.0))

	func _on_body_entered(body: Node) -> void:
		if body == null or body == shooter or body is AquaticCreature:
			return
		if body.is_in_group("player"):
			if body.has_method("apply_hit"):
				body.call("apply_hit", damage, global_position)
			elif body.has_method("take_damage"):
				body.call("take_damage", damage, global_position)
			VfxLibrary.spawn_burst(get_parent(), "water_splash", global_position, {
				"scale": Vector2(0.42, 0.42),
				"speed_scale": 2.2,
				"duration": 0.34,
				"z_index": 7,
			})
			queue_free()
		elif body is StaticBody2D or body is TileMapLayer:
			queue_free()
