extends CharacterBody2D
class_name SantelmoEnemy

signal enemy_defeated(position: Vector2)

@export var max_health: int = 60
@export var current_health: int = 60
@export var move_speed: float = 65.0
@export var chase_speed: float = 95.0
@export var attack_damage: int = 12
@export var detection_radius: float = 145.0
@export var attack_range: float = 40.0
@export var hit_radius: float = 20.0
@export_enum("wander", "patrol", "ambush") var behavior_mode: String = "wander"
@export_enum("ember", "crimson", "alpha") var power_tier: String = "ember"
@export var patrol_waypoints: Array[Vector2] = []

const TIER_CONFIGS := {
	"ember": {
		"label": "Santelmo Brasa",
		"max_health": 60,
		"move_speed": 65.0,
		"chase_speed": 95.0,
		"attack_damage": 12,
		"dash_speed": 185.0,
		"orb_speed": 165.0,
		"scale": Vector2(1.0, 1.0),
		"sprite_tint": Color(1.0, 0.96, 0.88, 1.0),
		"flame_tint": Color(1.0, 0.78, 0.34, 0.56),
		"particle_color": Color("#FF9436"),
		"orb_outer": Color(1.0, 0.42, 0.10, 0.62),
		"orb_mid": Color(1.0, 0.72, 0.20, 0.94),
		"orb_core": Color(1.0, 0.96, 0.76, 1.0),
		"bar_color": Color("#FF8A2B"),
	},
	"crimson": {
		"label": "Santelmo Carmesim",
		"max_health": 95,
		"move_speed": 74.0,
		"chase_speed": 112.0,
		"attack_damage": 15,
		"dash_speed": 225.0,
		"orb_speed": 182.0,
		"scale": Vector2(1.14, 1.14),
		"sprite_tint": Color(1.0, 0.44, 0.38, 1.0),
		"flame_tint": Color(1.0, 0.26, 0.30, 0.68),
		"particle_color": Color("#FF3B47"),
		"orb_outer": Color(0.84, 0.10, 0.18, 0.68),
		"orb_mid": Color(1.0, 0.30, 0.28, 0.96),
		"orb_core": Color(1.0, 0.86, 0.80, 1.0),
		"bar_color": Color("#EF3340"),
	},
	"alpha": {
		"label": "Santelmo Alfa",
		"max_health": 140,
		"move_speed": 78.0,
		"chase_speed": 118.0,
		"attack_damage": 18,
		"dash_speed": 238.0,
		"orb_speed": 195.0,
		"scale": Vector2(1.28, 1.28),
		"sprite_tint": Color(0.95, 0.64, 1.0, 1.0),
		"flame_tint": Color(0.84, 0.38, 1.0, 0.74),
		"particle_color": Color("#D978FF"),
		"orb_outer": Color(0.62, 0.14, 0.92, 0.70),
		"orb_mid": Color(0.88, 0.48, 1.0, 0.96),
		"orb_core": Color(1.0, 0.97, 1.0, 1.0),
		"bar_color": Color("#C96BFF"),
	},
}

enum State { IDLE, WANDER, PATROL, AMBUSH_WAIT, CHASE, TELEGRAPH, ATTACK, HURT, DEAD }
var current_state: State = State.IDLE

const HUMANOID_FRAMES: SpriteFrames = preload("res://assets/sprites/enemies/santelmo/santelmo_humanoid_spriteframes.tres")
const _STEER_ANGLES: Array[float] = [0.55, -0.55, 1.05, -1.05, 1.48, -1.48]
const FIRE_RING_RADIUS: float = 64.0

var player: Node2D = null
var spawn_origin: Vector2 = Vector2.ZERO
var wander_target: Vector2 = Vector2.ZERO
var wander_timer: float = 0.0
var attack_cooldown: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var _patrol_index: int = 0
var _telegraph_timer: float = 0.0
var _telegraph_dir: Vector2 = Vector2.DOWN
var _telegraph_kind: String = "melee"
var _ranged_cooldown: float = 0.0
var _ring_cooldown: float = 0.0
var _fire_ring_flash: float = 0.0
var _facing: String = "down"
var _flame_vfx: AnimatedSprite2D = null
var _killed_by_water: bool = false
var _cached_gs: Node = null
var _was_drawing_telegraph: bool = false
var _far_tick_count: int = 0
var _far_accum: float = 0.0
var _tier_sprite_tint: Color = Color(1.0, 0.96, 0.88, 1.0)
var _tier_flame_tint: Color = Color(1.0, 0.78, 0.34, 0.56)
var _tier_orb_outer: Color = Color(1.0, 0.42, 0.10, 0.62)
var _tier_orb_mid: Color = Color(1.0, 0.72, 0.20, 0.94)
var _tier_orb_core: Color = Color(1.0, 0.96, 0.76, 1.0)
var _tier_dash_speed: float = 185.0
var _tier_orb_speed: float = 165.0

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var hitbox: Area2D = $Hitbox
@onready var health_bar: ProgressBar = $HealthBar
@onready var fire_particles: CPUParticles2D = $FireParticles


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("combat_target")
	add_to_group("water_target")
	spawn_origin = global_position
	apply_power_tier(power_tier, true)
	_update_health_bar()
	_flame_vfx = VfxLibrary.attach_loop(self, "santelmo_flame", Vector2(0.0, -2.0), {
		"scale": Vector2(0.32, 0.32),
		"modulate": _tier_flame_tint,
		"z_index": -1,
	})
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.sprite_frames = HUMANOID_FRAMES
		sprite.scale = Vector2.ONE
		sprite.modulate = _tier_sprite_tint
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle_down"):
			sprite.play("idle_down")
	_apply_tier_visuals()

	if behavior_mode == "patrol" and patrol_waypoints.size() >= 2:
		current_state = State.PATROL
	elif behavior_mode == "ambush":
		current_state = State.AMBUSH_WAIT
		if sprite:
			sprite.modulate.a = 0.42
		if _flame_vfx:
			_flame_vfx.modulate.a = 0.35
	else:
		_pick_new_wander_target()

	if is_inside_tree():
		_cached_gs = get_node_or_null("/root/GameState")

	if hurtbox and not hurtbox.area_entered.is_connected(_on_hurtbox_area_entered):
		hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	if hitbox and not hitbox.body_entered.is_connected(_on_hitbox_body_entered):
		hitbox.body_entered.connect(_on_hitbox_body_entered)


func apply_power_tier(tier_id: String, preserve_custom_hp: bool = false) -> void:
	var key := tier_id if TIER_CONFIGS.has(tier_id) else "ember"
	power_tier = key
	var cfg: Dictionary = TIER_CONFIGS[key]
	if not preserve_custom_hp or max_health == 60:
		max_health = int(cfg["max_health"])
	current_health = max_health
	move_speed = float(cfg["move_speed"])
	chase_speed = float(cfg["chase_speed"])
	attack_damage = int(cfg["attack_damage"])
	_tier_dash_speed = float(cfg["dash_speed"])
	_tier_orb_speed = float(cfg["orb_speed"])
	scale = cfg["scale"] as Vector2
	_tier_sprite_tint = cfg["sprite_tint"] as Color
	_tier_flame_tint = cfg["flame_tint"] as Color
	_tier_orb_outer = cfg["orb_outer"] as Color
	_tier_orb_mid = cfg["orb_mid"] as Color
	_tier_orb_core = cfg["orb_core"] as Color
	_apply_tier_visuals()
	_update_health_bar()


func _apply_tier_visuals() -> void:
	var cfg: Dictionary = TIER_CONFIGS.get(power_tier, TIER_CONFIGS["ember"])
	if sprite != null:
		var prev_a := sprite.modulate.a
		sprite.modulate = Color(_tier_sprite_tint.r, _tier_sprite_tint.g, _tier_sprite_tint.b, prev_a)
	if _flame_vfx != null and is_instance_valid(_flame_vfx):
		var prev_fa := _flame_vfx.modulate.a
		_flame_vfx.modulate = Color(_tier_flame_tint.r, _tier_flame_tint.g, _tier_flame_tint.b, prev_fa)
	if fire_particles != null:
		fire_particles.color = cfg["particle_color"] as Color
	if health_bar != null:
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = cfg["bar_color"] as Color
		health_bar.add_theme_stylebox_override("fill", fill_sb)


func _is_dialogue_locked() -> bool:
	if (_cached_gs == null or not is_instance_valid(_cached_gs)) and is_inside_tree():
		_cached_gs = get_node_or_null("/root/GameState")
	if _cached_gs != null:
		if bool(_cached_gs.get("dialogue_active")) or bool(_cached_gs.get("sleep_transition_active")):
			return true
	return false


func _sync_telegraph_redraw() -> void:
	var drawing_tel := (current_state == State.TELEGRAPH and _telegraph_timer > 0.0) or _fire_ring_flash > 0.0
	if drawing_tel or _was_drawing_telegraph:
		_was_drawing_telegraph = drawing_tel
		queue_redraw()


func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		if _was_drawing_telegraph:
			_was_drawing_telegraph = false
			queue_redraw()
		return

	if _is_dialogue_locked():
		velocity = Vector2.ZERO
		_sync_telegraph_redraw()
		return

	if knockback_velocity.length() > 5.0:
		velocity = knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 360.0 * delta)
		move_and_slide()
		_sync_telegraph_redraw()
		return

	if (not player or not is_instance_valid(player)) and is_inside_tree():
		var tree := get_tree()
		if tree != null:
			player = tree.get_first_node_in_group("player") as Node2D

	if player != null and is_instance_valid(player):
		var dist_sq := global_position.distance_squared_to(player.global_position)
		if fire_particles != null:
			var emit_near := (dist_sq <= 420.0 * 420.0)
			if fire_particles.emitting != emit_near:
				fire_particles.emitting = emit_near
		if dist_sq > 480.0 * 480.0 and current_state in [State.IDLE, State.WANDER, State.PATROL, State.AMBUSH_WAIT]:
			_far_accum += delta
			_far_tick_count = (_far_tick_count + 1) & 3
			if _far_tick_count != 0:
				return
			delta = _far_accum
			_far_accum = 0.0
		elif _far_accum > 0.0:
			delta += _far_accum
			_far_accum = 0.0
			_far_tick_count = 0

	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if _ranged_cooldown > 0.0:
		_ranged_cooldown -= delta
	if _ring_cooldown > 0.0:
		_ring_cooldown -= delta
	if _fire_ring_flash > 0.0:
		_fire_ring_flash = maxf(0.0, _fire_ring_flash - delta)

	_state_machine_logic(delta)
	move_and_slide()
	_animate_sprite(delta)
	_sync_telegraph_redraw()


func _compute_steered_velocity(desired_dir: Vector2, speed_val: float, delta: float) -> Vector2:
	if desired_dir.length_squared() < 0.001:
		return Vector2.ZERO
	var base_dir := desired_dir.normalized()
	var step_dist := maxf(4.0, speed_val * maxf(delta, 0.016) * 2.0)
	if not test_move(global_transform, base_dir * step_dist):
		return base_dir * speed_val

	for ang in _STEER_ANGLES:
		var cand := base_dir.rotated(ang)
		if not test_move(global_transform, cand * step_dist):
			return cand * speed_val
	return -base_dir * (speed_val * 0.5)


func _state_machine_logic(delta: float) -> void:
	var dist_to_player: float = global_position.distance_to(player.global_position) if (player and is_instance_valid(player)) else 9999.0

	match current_state:
		State.AMBUSH_WAIT:
			velocity = Vector2.ZERO
			var ambush_trigger := detection_radius * 0.78
			if dist_to_player <= ambush_trigger:
				if sprite:
					sprite.modulate.a = 1.0
				if _flame_vfx:
					_flame_vfx.modulate.a = 0.78
				if has_node("/root/AudioManager"):
					get_node("/root/AudioManager").play_sfx("santelmo_cry", -7.0)
				current_state = State.CHASE

		State.PATROL:
			if dist_to_player <= detection_radius:
				current_state = State.CHASE
				return
			if patrol_waypoints.size() < 2:
				_pick_new_wander_target()
				return
			var target_wp: Vector2 = patrol_waypoints[_patrol_index % patrol_waypoints.size()]
			var to_wp := target_wp - global_position
			if to_wp.length() <= 10.0:
				_patrol_index = (_patrol_index + 1) % patrol_waypoints.size()
				velocity = Vector2.ZERO
			else:
				velocity = _compute_steered_velocity(to_wp.normalized(), move_speed * 1.05, delta)

		State.IDLE, State.WANDER:
			if dist_to_player <= detection_radius:
				current_state = State.CHASE
				return

			if behavior_mode == "patrol" and patrol_waypoints.size() >= 2:
				current_state = State.PATROL
				return

			wander_timer -= delta
			if wander_timer <= 0.0:
				_pick_new_wander_target()

			if current_state == State.WANDER:
				var dir := (wander_target - global_position).normalized()
				velocity = _compute_steered_velocity(dir, move_speed, delta)
				if global_position.distance_to(wander_target) < 10.0:
					current_state = State.IDLE
					velocity = Vector2.ZERO
					wander_timer = randf_range(0.9, 2.2)
			else:
				velocity = Vector2.ZERO

		State.CHASE:
			if dist_to_player > detection_radius * 1.65:
				if behavior_mode == "patrol" and patrol_waypoints.size() >= 2:
					current_state = State.PATROL
				else:
					current_state = State.IDLE
					wander_timer = 0.8
				return

			if player and is_instance_valid(player):
				var dir := (player.global_position - global_position).normalized()
				velocity = _compute_steered_velocity(dir, chase_speed, delta)

			if power_tier == "alpha" and dist_to_player <= FIRE_RING_RADIUS + 6.0 and attack_cooldown <= 0.0 and _ring_cooldown <= 0.0:
				_begin_attack_telegraph("fire_ring")
			elif dist_to_player <= attack_range and attack_cooldown <= 0.0:
				_begin_attack_telegraph("melee")
			elif dist_to_player >= 72.0 and dist_to_player <= 165.0 and attack_cooldown <= 0.0 and _ranged_cooldown <= 0.0:
				_begin_attack_telegraph("ranged")

		State.TELEGRAPH:
			velocity = Vector2.ZERO
			_telegraph_timer -= delta
			if _telegraph_timer <= 0.0:
				if _telegraph_kind == "ranged":
					_perform_ranged_orb_attack()
				elif _telegraph_kind == "fire_ring":
					_perform_fire_ring_attack()
				else:
					_perform_attack_dash()

		State.ATTACK:
			velocity = velocity.move_toward(Vector2.ZERO, 220.0 * delta)

		State.HURT:
			pass


func _pick_new_wander_target() -> void:
	var anchor := spawn_origin if spawn_origin != Vector2.ZERO else global_position
	var random_offset := Vector2(randf_range(-64.0, 64.0), randf_range(-64.0, 64.0))
	wander_target = anchor + random_offset
	wander_timer = randf_range(1.8, 3.6)
	current_state = State.WANDER if randf() > 0.25 else State.IDLE


func _begin_attack_telegraph(kind: String = "melee") -> void:
	current_state = State.TELEGRAPH
	_telegraph_kind = kind
	_telegraph_timer = 0.56 if kind == "fire_ring" else (0.42 if kind == "ranged" else 0.30)
	if player and is_instance_valid(player):
		_telegraph_dir = (player.global_position - global_position).normalized()
	if _telegraph_dir.length_squared() < 0.01:
		_telegraph_dir = Vector2.DOWN
	_update_facing(_telegraph_dir)
	_play_anim("attack2" if kind in ["ranged", "fire_ring"] else "attack1")


func _perform_attack_dash() -> void:
	if current_state == State.DEAD:
		return
	current_state = State.ATTACK
	attack_cooldown = 1.35 if power_tier != "ember" else 1.55
	if player and is_instance_valid(player):
		_telegraph_dir = (player.global_position - global_position).normalized()
	if _telegraph_dir.length_squared() < 0.01:
		_telegraph_dir = Vector2.DOWN
	_update_facing(_telegraph_dir)
	_play_anim("attack1")
	knockback_velocity = _telegraph_dir * _tier_dash_speed
	var tween := create_tween()
	tween.tween_interval(0.26)
	tween.tween_callback(func():
		if current_state != State.DEAD:
			current_state = State.CHASE
	)


func _perform_ranged_orb_attack() -> void:
	if current_state == State.DEAD:
		return
	current_state = State.ATTACK
	attack_cooldown = 1.50 if power_tier != "ember" else 1.65
	_ranged_cooldown = 2.8 if power_tier == "alpha" else (3.0 if power_tier == "crimson" else 3.2)
	if player and is_instance_valid(player):
		_telegraph_dir = (player.global_position - global_position).normalized()
	if _telegraph_dir.length_squared() < 0.01:
		_telegraph_dir = Vector2.DOWN
	_update_facing(_telegraph_dir)
	_play_anim("attack2")
	if has_node("/root/AudioManager"):
		var pitch := 0.92 if power_tier == "alpha" else (1.08 if power_tier == "crimson" else 1.22)
		get_node("/root/AudioManager").play_sfx("santelmo_cry", -8.0, pitch)
	if is_inside_tree() and get_parent() != null:
		var spread_angles: Array[float] = []
		if power_tier == "ember":
			spread_angles = [0.0]
		else:
			spread_angles = [-0.28, 0.0, 0.28]
		for ang in spread_angles:
			var dir_vec := _telegraph_dir.rotated(ang)
			var orb := _SantelmoFireOrb.new()
			orb.shooter = self
			orb.direction = dir_vec
			orb.speed = _tier_orb_speed
			orb.damage = attack_damage
			orb.outer_color = _tier_orb_outer
			orb.mid_color = _tier_orb_mid
			orb.core_color = _tier_orb_core
			orb.collision_mask = (hitbox.collision_mask if hitbox else 1) | 1
			orb.global_position = global_position + dir_vec * 14.0
			get_parent().add_child(orb)
	var tween := create_tween()
	tween.tween_interval(0.32)
	tween.tween_callback(func():
		if current_state != State.DEAD:
			current_state = State.CHASE
	)


func _perform_fire_ring_attack() -> void:
	if current_state == State.DEAD:
		return
	current_state = State.ATTACK
	attack_cooldown = 1.65
	_ring_cooldown = 4.6
	_fire_ring_flash = 0.28
	_play_anim("attack2")
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("santelmo_cry", -6.5, 0.82)
	for i in range(6):
		var ang := float(i) * TAU / 6.0
		var burst_pos := global_position + Vector2(cos(ang), sin(ang)) * (FIRE_RING_RADIUS * 0.65)
		VfxLibrary.spawn_burst(get_parent() if get_parent() != null else self, "santelmo_flame", burst_pos, {
			"scale": Vector2(0.50, 0.50),
			"modulate": _tier_flame_tint,
			"speed_scale": 1.6,
			"duration": 0.36,
			"z_index": 7,
		})
	if player and is_instance_valid(player):
		if global_position.distance_to(player.global_position) <= FIRE_RING_RADIUS:
			var ring_dmg := attack_damage + 4
			if player.has_method("apply_hit"):
				player.call("apply_hit", ring_dmg, global_position)
			elif player.has_method("take_damage"):
				player.call("take_damage", ring_dmg, global_position)
	queue_redraw()
	var tween := create_tween()
	tween.tween_interval(0.36)
	tween.tween_callback(func():
		if current_state != State.DEAD:
			current_state = State.CHASE
	)


func take_damage(amount: int, knockback_source: Vector2 = Vector2.ZERO, is_water_damage: bool = false) -> void:
	if current_state == State.DEAD:
		return

	if sprite and sprite.modulate.a < 1.0:
		sprite.modulate.a = 1.0

	var final_damage := amount * 2 if is_water_damage else amount
	current_health = clampi(current_health - final_damage, 0, max_health)
	_update_health_bar()

	if knockback_source != Vector2.ZERO:
		var knock_dir := (global_position - knockback_source).normalized()
		knockback_velocity = knock_dir * (220.0 if not is_water_damage else 155.0)

	if sprite:
		var flash_color := Color(0.3, 0.7, 1.0, 1.0) if is_water_damage else Color(1.0, 0.25, 0.25, 1.0)
		sprite.modulate = flash_color
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", _tier_sprite_tint, 0.18)
	if _flame_vfx and is_instance_valid(_flame_vfx):
		_flame_vfx.modulate = Color(0.35, 0.8, 1.0, 0.85) if is_water_damage else Color(1.0, 0.4, 0.3, 0.9)
		var f_tween := create_tween()
		f_tween.tween_property(_flame_vfx, "modulate", _tier_flame_tint, 0.18)

	if current_health <= 0:
		_killed_by_water = is_water_damage
		_die()
	else:
		current_state = State.HURT
		_play_anim("hurt")
		var t := get_tree().create_timer(0.20)
		t.timeout.connect(func():
			if current_state != State.DEAD:
				current_state = State.CHASE
		)


func receive_melee_hit(damage: int, from_pos: Vector2) -> void:
	take_damage(damage, from_pos, false)


func receive_water_hit(damage: int, from_pos: Vector2) -> void:
	take_damage(damage, from_pos, true)


func _die() -> void:
	current_state = State.DEAD
	if _was_drawing_telegraph:
		_was_drawing_telegraph = false
		queue_redraw()
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	if health_bar:
		health_bar.visible = false

	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if hitbox:
		hitbox.set_deferred("monitoring", false)
		hitbox.set_deferred("monitorable", false)

	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("santelmo_defeat", -6.5)

	var death_fx := "water_splash" if _killed_by_water else "blunt_hit"
	VfxLibrary.spawn_burst(self, death_fx, global_position + Vector2(0.0, 4.0), {
		"scale": Vector2(0.75, 0.75) if _killed_by_water else Vector2(0.55, 0.55),
		"z_index": 7,
	})
	_play_anim("death")
	var tween := create_tween()
	tween.tween_interval(0.32)
	if sprite:
		tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.26)
	if _flame_vfx and is_instance_valid(_flame_vfx):
		tween.parallel().tween_property(_flame_vfx, "scale", Vector2(0.08, 0.08), 0.30)
		tween.parallel().tween_property(_flame_vfx, "modulate:a", 0.0, 0.30)
	if fire_particles:
		fire_particles.emitting = false
	tween.tween_callback(func():
		enemy_defeated.emit(global_position)
		queue_free()
	)


func _update_health_bar() -> void:
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current_health
		health_bar.visible = (current_health < max_health and current_health > 0)


func _update_facing(vec: Vector2) -> void:
	if vec.length_squared() < 0.01:
		return
	if absf(vec.x) > absf(vec.y):
		_facing = "right" if vec.x >= 0.0 else "left"
	else:
		_facing = "down" if vec.y >= 0.0 else "up"


func _play_anim(prefix: String) -> void:
	if not sprite or not sprite.sprite_frames:
		return
	var anim_name := "%s_%s" % [prefix, _facing]
	if sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name or not sprite.is_playing():
			sprite.play(anim_name)


func _animate_sprite(_delta: float) -> void:
	if not sprite:
		return
	if velocity.length_squared() > 4.0 and current_state not in [State.HURT, State.DEAD, State.TELEGRAPH, State.ATTACK]:
		_update_facing(velocity)
	var prefix := "idle"
	match current_state:
		State.DEAD:
			prefix = "death"
		State.HURT:
			prefix = "hurt"
		State.TELEGRAPH, State.ATTACK:
			prefix = "attack2" if _telegraph_kind == "ranged" else "attack1"
		State.CHASE:
			prefix = "run" if velocity.length() > 12.0 else "idle"
		State.WANDER, State.PATROL:
			prefix = "walk" if velocity.length() > 8.0 else "idle"
		_:
			prefix = "idle"
	_play_anim(prefix)


func _draw() -> void:
	if _fire_ring_flash > 0.0:
		var a := clampf(_fire_ring_flash / 0.28, 0.0, 1.0)
		draw_circle(Vector2.ZERO, FIRE_RING_RADIUS, Color(_tier_orb_outer.r, _tier_orb_outer.g, _tier_orb_outer.b, 0.24 * a))
		draw_arc(Vector2.ZERO, FIRE_RING_RADIUS, 0.0, TAU, 32, Color(_tier_orb_core.r, _tier_orb_core.g, _tier_orb_core.b, 0.92 * a), 2.8)
	if current_state == State.TELEGRAPH and _telegraph_timer > 0.0:
		var total_t := 0.56 if _telegraph_kind == "fire_ring" else (0.42 if _telegraph_kind == "ranged" else 0.30)
		var p := 1.0 - clampf(_telegraph_timer / total_t, 0.0, 1.0)
		if _telegraph_kind == "fire_ring":
			draw_circle(Vector2.ZERO, FIRE_RING_RADIUS * p, Color(_tier_orb_outer.r, _tier_orb_outer.g, _tier_orb_outer.b, 0.18 + 0.18 * p))
			draw_arc(Vector2.ZERO, FIRE_RING_RADIUS, 0.0, TAU, 32, Color(_tier_orb_mid.r, _tier_orb_mid.g, _tier_orb_mid.b, 0.90), 2.0)
		else:
			var arc_col := Color(_tier_orb_mid.r, _tier_orb_mid.g, _tier_orb_mid.b, 0.88)
			draw_arc(Vector2.ZERO, lerpf(10.0, 24.0, p), 0.0, TAU, 20, arc_col, 1.6)
			if _telegraph_kind == "ranged" and power_tier != "ember":
				for ang in [-0.28, 0.0, 0.28]:
					draw_line(Vector2.ZERO, _telegraph_dir.rotated(ang) * 38.0, Color(_tier_orb_core.r, _tier_orb_core.g, _tier_orb_core.b, 0.82), 1.8)
			else:
				draw_line(Vector2.ZERO, _telegraph_dir * (36.0 if _telegraph_kind == "ranged" else 26.0), Color(_tier_orb_mid.r, _tier_orb_mid.g, _tier_orb_mid.b, 0.88), 2.0)


class _SantelmoFireOrb extends Area2D:
	var shooter: Node2D = null
	var direction: Vector2 = Vector2.RIGHT
	var speed: float = 165.0
	var damage: int = 12
	var outer_color: Color = Color(1.0, 0.42, 0.10, 0.62)
	var mid_color: Color = Color(1.0, 0.72, 0.20, 0.94)
	var core_color: Color = Color(1.0, 0.96, 0.76, 1.0)
	var _life: float = 1.15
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
		_t += delta
		_life -= delta
		position += direction * speed * delta
		queue_redraw()
		if _life <= 0.0:
			queue_free()

	func _draw() -> void:
		var r := 5.5 + sin(_t * 18.0) * 1.1
		draw_circle(Vector2.ZERO, r + 2.0, outer_color)
		draw_circle(Vector2.ZERO, r, mid_color)
		draw_circle(Vector2.ZERO, r * 0.55, core_color)
		draw_circle(Vector2.ZERO, 1.8, Color(1.0, 0.99, 0.95, 1.0))

	func _on_body_entered(body: Node) -> void:
		if body == null or body == shooter or body is SantelmoEnemy:
			return
		if body.is_in_group("player"):
			if body.has_method("apply_hit"):
				body.call("apply_hit", damage, global_position)
			elif body.has_method("take_damage"):
				body.call("take_damage", damage, global_position)
			VfxLibrary.spawn_burst(get_parent(), "santelmo_flame", global_position, {
				"scale": Vector2(0.42, 0.42),
				"speed_scale": 1.6,
				"duration": 0.34,
				"z_index": 7,
			})
			queue_free()
		elif body is StaticBody2D or body is TileMapLayer:
			VfxLibrary.spawn_burst(get_parent(), "santelmo_flame", global_position, {
				"scale": Vector2(0.32, 0.32),
				"speed_scale": 1.6,
				"duration": 0.34,
				"z_index": 7,
			})
			queue_free()


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_attack") or area.name == "AxeHitbox":
		var dmg: int = 20
		if area.get("damage") != null:
			dmg = int(area.damage)
		take_damage(dmg, area.global_position, false)
	elif area.is_in_group("player_water_magic") or area.name == "WaterProjectile":
		var dmg: int = 30
		if area.get("damage") != null:
			dmg = int(area.damage)
		take_damage(dmg, area.global_position, true)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if current_state == State.DEAD or _is_dialogue_locked():
		return
	if body.is_in_group("player"):
		if body.has_method("apply_hit"):
			body.call("apply_hit", attack_damage, global_position)
		elif body.has_method("take_damage"):
			body.call("take_damage", attack_damage, global_position)
