extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	create_timer(15.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: test_audio_balance excedeu 15s")
		quit(1)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", msg)
	else:
		_failed += 1
		printerr("[FAIL] ", msg)


func _analyze_pcm16(wav: AudioStreamWAV) -> Dictionary:
	var data := wav.data
	var n := data.size() / 2
	var peak := 0.0
	var sum_sq := 0.0
	for i in range(n):
		var s := float(data.decode_s16(i * 2)) / 32768.0
		var a := absf(s)
		if a > peak:
			peak = a
		sum_sq += s * s
	var rms := sqrt(sum_sq / float(maxi(1, n)))
	var crest := (peak / rms) if rms > 0.0001 else 0.0
	var peak_db := linear_to_db(peak) if peak > 0.00001 else -96.0
	var rms_db := linear_to_db(rms) if rms > 0.00001 else -96.0
	return {
		"samples": n,
		"peak": peak,
		"peak_db": peak_db,
		"rms": rms,
		"rms_db": rms_db,
		"crest": crest,
	}


func _clear_combat_pool(am: Node) -> void:
	if am == null:
		return
	for ch in am.get_children():
		if ch is AudioStreamPlayer and ch.name.begins_with("CombatSfxPool_"):
			var p := ch as AudioStreamPlayer
			p.stop()
			p.stream = null
			p.volume_db = -80.0


func _collect_triggered_combat_players(am: Node) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	if am == null:
		return out
	for ch in am.get_children():
		if ch is AudioStreamPlayer and ch.name.begins_with("CombatSfxPool_"):
			var p := ch as AudioStreamPlayer
			if p.stream != null:
				out.append(p)
	return out


func _clear_am_sfx_pool(am: Node) -> void:
	if am == null:
		return
	for ch in am.get_children():
		if ch is AudioStreamPlayer and ch.name.begins_with("SFXPlayer_"):
			var p := ch as AudioStreamPlayer
			p.stop()
			p.stream = null
			p.volume_db = -80.0


func _collect_triggered_am_sfx(am: Node) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	if am == null:
		return out
	for ch in am.get_children():
		if ch is AudioStreamPlayer and ch.name.begins_with("SFXPlayer_"):
			var p := ch as AudioStreamPlayer
			if p.stream != null:
				out.append(p)
	return out


func _run() -> void:
	print("==========================================================")
	print("=== INICIANDO TESTES: CALIBRACAO E MIXAGEM DE AUDIO ===")
	print("==========================================================")

	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	_assert_true(gs != null and am != null, "Autoloads GameState e AudioManager ativos")
	await _wait_frames(2)

	# 1. Validar recursos .res normalizados (picos e fator de crista)
	var files := [
		"combat_axe_swing_1.res",
		"combat_axe_swing_2.res",
		"combat_axe_swing_3.res",
		"combat_melee_hit.res",
		"combat_melee_hit_heavy.res",
		"combat_water_cast.res",
		"combat_player_hurt.res",
		"sfx_melee_hit.res",
		"sfx_swing_miss.res",
		"sfx_player_hurt.res",
		"sfx_water_splash.res",
		"sfx_santelmo_cry.res",
		"sfx_santelmo_defeat.res",
		"sfx_boss_telegraph.res",
		"sfx_boss_roar.res",
	]
	for fname in files:
		var path := "res://assets/audio/generated/%s" % fname
		var wav := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamWAV
		_assert_true(wav != null and not wav.data.is_empty(), "%s carregado com dados PCM" % fname)
		if wav != null:
			var st := _analyze_pcm16(wav)
			print("  [PCM] %-28s peak=%.3f (%.2f dBFS) rms_db=%.2f crest=%.2f" % [
				fname, float(st["peak"]), float(st["peak_db"]), float(st["rms_db"]), float(st["crest"])
			])
			_assert_true(
				float(st["peak"]) <= 0.52 and float(st["peak"]) >= 0.18,
				"%s com pico normalizado entre 0.18 e 0.52 (obtido %.3f)" % [fname, float(st["peak"])]
			)
			_assert_true(
				float(st["crest"]) >= 1.45,
				"%s sem clipping quadrado (crest=%.2f >= 1.45)" % [fname, float(st["crest"])]
			)

	# 2. Validar efeitos nativos no bus SFX (Low-Pass + Limiter)
	var sfx_idx := AudioServer.get_bus_index("SFX")
	_assert_true(sfx_idx != -1, "Bus SFX existe")
	var has_lp := false
	var has_lim := false
	var lim_ceiling := 0.0
	var lim_thresh := 0.0
	if sfx_idx != -1:
		for i in range(AudioServer.get_bus_effect_count(sfx_idx)):
			var eff := AudioServer.get_bus_effect(sfx_idx, i)
			if eff is AudioEffectLowPassFilter:
				has_lp = true
			elif eff is AudioEffectLimiter:
				has_lim = true
				lim_ceiling = (eff as AudioEffectLimiter).ceiling_db
				lim_thresh = (eff as AudioEffectLimiter).threshold_db
	_assert_true(has_lp, "Bus SFX mantém AudioEffectLowPassFilter ativo")
	_assert_true(has_lim and lim_ceiling <= -1.0 and lim_thresh <= -2.0,
		"Bus SFX possui AudioEffectLimiter protetor (ceiling=%.1f dB, threshold=%.1f dB)" % [lim_ceiling, lim_thresh])

	# 3. Instanciar Player real e verificar picos efetivos de todos os SFX de combate
	gs.call("reset_to_new_game")
	gs.call("set_switch", "016_Magia_de_agua_obtida", true)

	var host := Node2D.new()
	host.name = "AudioTestHost"
	root.add_child(host)

	var player_ps := load("res://scenes/characters/Player.tscn") as PackedScene
	var player := player_ps.instantiate() as Node2D
	player.position = Vector2(200, 200)
	host.add_child(player)
	await _wait_frames(3)

	var sfx_bus_db := AudioServer.get_bus_volume_db(sfx_idx)

	# 3a. Golpes no ar (miss) estágios 1, 2, 3
	player.set("combo_stage", 0)
	player.set("_combo_reset_timer", 0.0)
	for stage in [1, 2, 3]:
		player.set("_attack_cooldown", 0.0)
		player.set("is_dead", false)
		_clear_combat_pool(am)
		var ok_atk: bool = bool(player.call("perform_melee_attack"))
		_assert_true(ok_atk, "Ataque miss estagio %d executado" % stage)
		var played := _collect_triggered_combat_players(am)
		_assert_true(played.size() == 1, "Ataque miss estagio %d toca exatamente 1 CombatSfx" % stage)
		if played.size() == 1:
			var p := played[0]
			var st := _analyze_pcm16(p.stream as AudioStreamWAV)
			var eff_db: float = float(st["peak_db"]) + p.volume_db + sfx_bus_db
			print("  [COMBATE] Swing miss %d: gain=%.1f dB -> eff=%.2f dBFS" % [stage, p.volume_db, eff_db])
			_assert_true(eff_db >= -22.5 and eff_db <= -13.0,
				"Swing miss %d dentro de [-22.5, -13.0] dBFS (obtido %.2f)" % [stage, eff_db])

	# 3b. Golpes acertando alvo (hit) estágios 1, 2, 3 + atenuação do swing
	var dummy := Node2D.new()
	dummy.position = Vector2(200, 224)
	dummy.set("hit_radius", 16.0)
	dummy.add_to_group("combat_target")
	host.add_child(dummy)
	player.set("facing_dir", Vector2.DOWN)
	player.set("combo_stage", 0)
	player.set("_combo_reset_timer", 0.0)

	var swing_names := [
		"combat_axe_swing_1.res",
		"combat_axe_swing_2.res",
		"combat_axe_swing_3.res",
	]
	for stage in [1, 2, 3]:
		player.set("_attack_cooldown", 0.0)
		_clear_combat_pool(am)
		var ok_hit: bool = bool(player.call("perform_melee_attack"))
		_assert_true(ok_hit, "Ataque hit estagio %d executado" % stage)
		var played := _collect_triggered_combat_players(am)
		_assert_true(played.size() == 2, "Ataque hit estagio %d toca hit + swing atenuado (qtd=%d)" % [stage, played.size()])
		var expected_swing_path := "res://assets/audio/generated/%s" % swing_names[stage - 1]
		var expected_hit_path := "res://assets/audio/generated/%s" % ("combat_melee_hit_heavy.res" if stage >= 3 else "combat_melee_hit.res")
		var saw_swing := false
		var saw_hit := false
		for p in played:
			var rpath := (p.stream as Resource).resource_path
			var st := _analyze_pcm16(p.stream as AudioStreamWAV)
			var eff_db: float = float(st["peak_db"]) + p.volume_db + sfx_bus_db
			if rpath == expected_swing_path:
				saw_swing = true
				print("  [COMBATE] Swing HIT %d: gain=%.1f dB -> eff=%.2f dBFS" % [stage, p.volume_db, eff_db])
				_assert_true(p.volume_db <= -11.5, "Swing %d atenuado ao acertar alvo (%.1f dB <= -11.5)" % [stage, p.volume_db])
				_assert_true(eff_db >= -22.5 and eff_db <= -13.0, "Swing HIT %d em faixa equilibrada (%.2f dBFS)" % [stage, eff_db])
			elif rpath == expected_hit_path:
				saw_hit = true
				print("  [COMBATE] Impacto HIT %d: gain=%.1f dB -> eff=%.2f dBFS" % [stage, p.volume_db, eff_db])
				_assert_true(eff_db >= -22.5 and eff_db <= -13.0, "Impacto HIT %d em faixa equilibrada (%.2f dBFS)" % [stage, eff_db])
		_assert_true(saw_swing and saw_hit, "Hit %d disparou stream de swing e stream de impacto corretos" % stage)

	# 3c. Esquiva, Pulo, Magia de Água, Dano e Morte
	player.set("_attack_cooldown", 0.0)
	player.set("_dodge_cooldown", 0.0)
	_clear_combat_pool(am)
	_assert_true(bool(player.call("perform_dodge")), "Dodge executado")
	for p in _collect_triggered_combat_players(am):
		var st := _analyze_pcm16(p.stream as AudioStreamWAV)
		var eff_db: float = float(st["peak_db"]) + p.volume_db + sfx_bus_db
		print("  [COMBATE] Dodge: gain=%.1f dB -> eff=%.2f dBFS" % [p.volume_db, eff_db])
		_assert_true(eff_db >= -22.5 and eff_db <= -13.0, "Dodge em faixa equilibrada (%.2f dBFS)" % eff_db)

	await _wait_frames(1)
	player.set("is_dodging", false)
	player.set("_dodge_timer", 0.0)
	player.set("is_jumping", false)
	player.set("_attack_anim_timer", 0.0)
	_clear_combat_pool(am)
	_assert_true(bool(player.call("perform_jump")), "Jump executado")
	for p in _collect_triggered_combat_players(am):
		var st := _analyze_pcm16(p.stream as AudioStreamWAV)
		var eff_db: float = float(st["peak_db"]) + p.volume_db + sfx_bus_db
		print("  [COMBATE] Jump: gain=%.1f dB -> eff=%.2f dBFS" % [p.volume_db, eff_db])
		_assert_true(eff_db >= -22.5 and eff_db <= -13.0, "Jump em faixa equilibrada (%.2f dBFS)" % eff_db)

	player.set("is_jumping", false)
	player.set("_attack_cooldown", 0.0)
	_clear_combat_pool(am)
	_assert_true(bool(player.call("perform_water_skill")), "Water skill executado")
	for p in _collect_triggered_combat_players(am):
		var st := _analyze_pcm16(p.stream as AudioStreamWAV)
		var eff_db: float = float(st["peak_db"]) + p.volume_db + sfx_bus_db
		print("  [COMBATE] Water cast: gain=%.1f dB -> eff=%.2f dBFS" % [p.volume_db, eff_db])
		_assert_true(eff_db >= -22.5 and eff_db <= -13.0, "Water cast em faixa equilibrada (%.2f dBFS)" % eff_db)

	player.set("_hurt_timer", 0.0)
	player.set("_dodge_invuln_timer", 0.0)
	_clear_combat_pool(am)
	player.call("take_damage", 10, Vector2(180, 200))
	var hurt_players := _collect_triggered_combat_players(am)
	_assert_true(hurt_players.size() == 1, "take_damage disparou player_hurt")
	if hurt_players.size() == 1:
		var p := hurt_players[0]
		var st := _analyze_pcm16(p.stream as AudioStreamWAV)
		var eff_db: float = float(st["peak_db"]) + p.volume_db + sfx_bus_db
		print("  [COMBATE] Player hurt: gain=%.1f dB -> eff=%.2f dBFS" % [p.volume_db, eff_db])
		_assert_true(eff_db >= -22.5 and eff_db <= -13.0, "Player hurt em faixa equilibrada (%.2f dBFS)" % eff_db)

	_clear_combat_pool(am)
	player.call("trigger_death")
	var death_players := _collect_triggered_combat_players(am)
	_assert_true(death_players.size() == 1, "trigger_death disparou player_hurt")
	if death_players.size() == 1:
		var p := death_players[0]
		var st := _analyze_pcm16(p.stream as AudioStreamWAV)
		var eff_db: float = float(st["peak_db"]) + p.volume_db + sfx_bus_db
		print("  [COMBATE] Player death: gain=%.1f dB -> eff=%.2f dBFS" % [p.volume_db, eff_db])
		_assert_true(eff_db >= -22.5 and eff_db <= -13.0, "Player death em faixa equilibrada (%.2f dBFS)" % eff_db)

	# 4. NpcEntity: sem melee_hit duplicado no AudioManager; água preserva water_splash
	var npc_ps := load("res://scenes/characters/NpcEntity.tscn") as PackedScene
	var npc := npc_ps.instantiate() as CharacterBody2D
	host.add_child(npc)
	npc.set("is_hostile", true)
	npc.set("is_defeated", false)
	npc.set("hostile_max_hp", 100)
	npc.set("_hp", 100)
	await _wait_frames(1)

	_clear_am_sfx_pool(am)
	npc.call("receive_melee_hit", 10, Vector2.ZERO)
	var npc_melee_sfx := _collect_triggered_am_sfx(am)
	_assert_true(npc_melee_sfx.is_empty(), "NpcEntity.receive_melee_hit não dispara melee_hit duplicado no AudioManager")

	_clear_am_sfx_pool(am)
	npc.call("receive_water_hit", 10, Vector2.ZERO)
	var npc_water_sfx := _collect_triggered_am_sfx(am)
	_assert_true(npc_water_sfx.size() == 1, "NpcEntity.receive_water_hit toca water_splash normalmente")

	host.queue_free()
	await _wait_frames(2)

	print("==========================================================")
	print("=== RESULTADO: %d PASSOU, %d FALHOU ===" % [_passed, _failed])
	print("==========================================================")
	quit(0 if _failed == 0 else 1)
