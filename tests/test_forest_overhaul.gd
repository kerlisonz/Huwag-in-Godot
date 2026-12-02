extends SceneTree

var _passed: int = 0
var _failed: int = 0
var _elapsed: float = 0.0


func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > 15.0:
		push_error("TIMEOUT: test_forest_overhaul excedeu 15s")
		quit(1)
		return true
	return false


func _assert_ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", msg)
	else:
		_failed += 1
		push_error("[FAIL] " + msg)
		print("[FAIL] ", msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	print("=== TESTE OVERHAUL FLORESTA: SANTELMOS 3 TIERS + GUARDIÃ PERSUASÃO + MINIGAME ===")

	var gs: Node = root.get_node("GameState")
	gs.reset_to_new_game()

	# 1. Trilha da Floresta: 3 escalas de cor e poder (ember, crimson, alpha)
	var trail_scene: PackedScene = load("res://scenes/levels/forest_trail.tscn")
	var trail: Node2D = trail_scene.instantiate() as Node2D
	root.add_child(trail)
	await process_frame
	await process_frame

	var tiers_seen := {"ember": 0, "crimson": 0, "alpha": 0}
	var sample_ember: SantelmoEnemy = null
	var sample_crimson: SantelmoEnemy = null
	var sample_alpha: SantelmoEnemy = null
	var ysort := trail.get_node_or_null("ObstaclesYsort")
	for ch in ysort.get_children():
		if ch is SantelmoEnemy:
			var se := ch as SantelmoEnemy
			if tiers_seen.has(se.power_tier):
				tiers_seen[se.power_tier] = int(tiers_seen[se.power_tier]) + 1
			if se.power_tier == "ember" and sample_ember == null:
				sample_ember = se
			elif se.power_tier == "crimson" and sample_crimson == null:
				sample_crimson = se
			elif se.power_tier == "alpha" and sample_alpha == null:
				sample_alpha = se

	_assert_ok(int(tiers_seen["ember"]) >= 3 and int(tiers_seen["crimson"]) >= 4 and int(tiers_seen["alpha"]) >= 3,
		"Trilha distribui as 3 escalas de Santelmo (ember=%d, crimson=%d, alpha=%d)" % [tiers_seen["ember"], tiers_seen["crimson"], tiers_seen["alpha"]])
	_assert_ok(sample_ember != null and sample_crimson != null and sample_alpha != null, "Amostras das 3 escalas presentes na trilha")
	_assert_ok(sample_ember.max_health < sample_crimson.max_health and sample_crimson.max_health < sample_alpha.max_health,
		"HP escala corretamente entre Brasa (%d) < Carmesim (%d) < Alfa (%d)" % [sample_ember.max_health, sample_crimson.max_health, sample_alpha.max_health])
	_assert_ok(sample_ember._tier_sprite_tint != sample_crimson._tier_sprite_tint and sample_crimson._tier_sprite_tint != sample_alpha._tier_sprite_tint,
		"Cores dos sprites variam conforme o poder do Santelmo")
	_assert_ok(sample_ember._tier_orb_core.r >= sample_ember._tier_orb_core.b and sample_crimson._tier_orb_core.r >= sample_crimson._tier_orb_core.b,
		"Paleta dos orbes de Santelmo nao copia azul aquático da Guardiã")

	# Valida rajada de 1 orbe (ember) vs 3 orbes em leque (crimson)
	var before_orbs := ysort.get_child_count()
	sample_ember._perform_ranged_orb_attack()
	var ember_spawned := ysort.get_child_count() - before_orbs
	_assert_ok(ember_spawned == 1, "Santelmo Brasa dispara 1 brasa simples (%d)" % ember_spawned)

	before_orbs = ysort.get_child_count()
	sample_crimson._perform_ranged_orb_attack()
	var crimson_spawned := ysort.get_child_count() - before_orbs
	_assert_ok(crimson_spawned == 3, "Santelmo Carmesim dispara rajada de 3 brasas em leque (%d)" % crimson_spawned)

	# Valida anel ígneo AOE do Alfa
	var p_trail := trail.get_node_or_null("ObstaclesYsort/PlayerHuwag") as CharacterBody2D
	sample_alpha.player = p_trail
	p_trail.global_position = sample_alpha.global_position + Vector2(28.0, 0.0)
	var hp_before_ring: int = gs.player_hp
	sample_alpha._perform_fire_ring_attack()
	_assert_ok(gs.player_hp < hp_before_ring and sample_alpha._fire_ring_flash > 0.0,
		"Santelmo Alfa dispara anel de fogo AOE com dano real ao jogador próximo")

	trail.queue_free()
	await process_frame
	await process_frame

	# 2. Clareira: Persuasão em 3 etapas, recuo com memória de 1 aviso, e fúria ao tocar o ninho
	gs.reset_to_new_game()
	gs.mark_all_forest_santelmos_defeated()

	var clearing_scene: PackedScene = load("res://scenes/levels/forest_clearing.tscn")
	var clearing: Node2D = clearing_scene.instantiate() as Node2D
	root.add_child(clearing)
	await process_frame
	await process_frame

	var last_dlg := {"pages": [], "cb": Callable()}
	clearing.request_dialogue.connect(func(pages: Array, cb: Callable) -> void:
		last_dlg["pages"] = pages
		last_dlg["cb"] = cb
	)

	# Observar nao aumenta irritacao e ativa pista
	clearing._on_creature_interaction()
	_assert_ok((last_dlg["pages"] as Array).size() == 1, "Dialogo inicial da Guardia disparado")
	(last_dlg["cb"] as Callable).call(1) # Observar
	_assert_ok(clearing._observed_guardian == true and clearing._guardian_irritation == 0, "Observar ativa percepcao sem irritar a Guardia")

	# Etapa 1: cometer 1 erro (choice 1) -> aviso + vai para Etapa 2 -> escolher Afastar-se (choice 3)
	clearing._on_creature_interaction()
	(last_dlg["cb"] as Callable).call(0) # Conversar -> Etapa 1
	(last_dlg["cb"] as Callable).call(1) # Erro 1 ("Capitao Reyes ordenou...")
	_assert_ok(clearing._guardian_irritation == 1, "1o deslize registra 1 aviso de desconfianca")
	(last_dlg["cb"] as Callable).call(-1) # Fecha aviso -> Etapa 2
	(last_dlg["cb"] as Callable).call(3) # Afastar-se
	_assert_ok(clearing._guardian_irritation == 1 and not clearing.creature.is_hostile, "Afastar-se mantem 1 aviso na visita atual sem iniciar combate")

	# Voltar a falar e concluir as 3 etapas com escolhas respeitosas -> Magia de Agua!
	clearing._on_creature_interaction()
	(last_dlg["cb"] as Callable).call(0) # Conversar -> Etapa 1
	(last_dlg["cb"] as Callable).call(0) # Respeitosa 1
	(last_dlg["cb"] as Callable).call(-1) # Avanca -> Etapa 2
	(last_dlg["cb"] as Callable).call(0) # Respeitosa 2
	(last_dlg["cb"] as Callable).call(-1) # Avanca -> Etapa 3
	(last_dlg["cb"] as Callable).call(0) # Respeitosa 3 -> Persuasao concluida!
	_assert_ok(gs.get_switch("003_Ovos_sem_derrotar") and gs.get_switch("016_Magia_de_agua_obtida"),
		"Persuasao respeitosa nas 3 etapas concede 003_Ovos_sem_derrotar e 016_Magia_de_agua_obtida")

	clearing.queue_free()
	await process_frame
	await process_frame

	# 3. Ninho sem permissao enfurece a Guardia + Combate 3 fases + Minigame de Aparar
	gs.reset_to_new_game()
	gs.mark_all_forest_santelmos_defeated()
	var cl2: Node2D = clearing_scene.instantiate() as Node2D
	root.add_child(cl2)
	await process_frame
	await process_frame

	var dlg2 := {"pages": [], "cb": Callable()}
	cl2.request_dialogue.connect(func(pages: Array, cb: Callable) -> void:
		dlg2["pages"] = pages
		dlg2["cb"] = cb
	)

	# Tocar no ninho sem permissao inicia combate
	cl2._on_nest_interaction(null)
	_assert_ok((dlg2["cb"] as Callable).is_valid(), "Tocar ninho sem permissao abre dialogo de furia")
	(dlg2["cb"] as Callable).call(-1)
	var boss: AquaticCreature = cl2.creature as AquaticCreature
	_assert_ok(boss.is_hostile and boss.max_hp == 320 and boss.current_hp == 320,
		"Tocar no ninho sem permissao inicia boss fight com 320 HP")

	# Valida rajada aquática (3 projéteis na Fase 1)
	var cl_ysort := cl2.get_node("ObstaclesYsort")
	var before_bolts := cl_ysort.get_child_count()
	boss._begin_volley_telegraph(Vector2(420, 240))
	boss._execute_volley_attack()
	_assert_ok(cl_ysort.get_child_count() - before_bolts == 3, "Fase 1 da Guardia dispara 3 projeteis aquaticos")

	# Fase 2 + Minigame de Aparar (sucesso perfeito -> quebra barreira e atordoa)
	boss.receive_melee_hit(120, Vector2(440, 240)) # 320 -> 200 (<= 66% -> Fase 2)
	_assert_ok(boss.current_phase == 2, "Guardia entra na Fase 2 em <= 66% HP")
	(dlg2["cb"] as Callable).call(-1) # Fecha dialogo Fase 2 -> dispara minigame!
	var mg: GuardianCombatMinigame = cl2._combat_minigame
	_assert_ok(mg.is_open() and boss.minigame_active and bool(gs.get("combat_minigame_active")),
		"Virada da Fase 2 abre GuardianCombatMinigame e trava input de combate do jogador")

	var hp_boss_before_parry := boss.current_hp
	var hit_ok := mg.submit_attempt(mg._zone_center) # Acerto perfeito no centro
	_assert_ok(hit_ok, "submit_attempt no centro da zona acerta aparada perfeita")
	mg._process(0.50) # Conclui feedback e emite minigame_finished
	_assert_ok(not mg.is_open() and not boss.minigame_active and not bool(gs.get("combat_minigame_active")),
		"Minigame fecha e libera controles apos feedback")
	_assert_ok(boss.current_hp == hp_boss_before_parry - 56 and boss.boss_state == boss.BossState.STAGGERED,
		"Aparada perfeita causa 56 dano bonus e atordoa a Guardia (HP=%d)" % boss.current_hp)

	# Testa falha de minigame na Fase 3 (2 aparadas exigidas; errar causa 28 HP de dano)
	boss.receive_melee_hit(50, Vector2(440, 240)) # entra na Fase 3 (<= 33%)
	_assert_ok(boss.current_phase == 3, "Guardia entra na Fase 3 em <= 33% HP")
	(dlg2["cb"] as Callable).call(-1) # Abre minigame da Fase 3 (2 acertos exigidos)
	_assert_ok(mg.is_open() and mg._required_hits == 2, "Minigame da Fase 3 exige 2 aparadas seguidas")
	var p_hp_before_fail: int = gs.player_hp
	var miss_pos := 0.02 if mg._zone_center > 0.35 else 0.98
	var miss_res := mg.submit_attempt(miss_pos)
	_assert_ok(not miss_res, "submit_attempt fora da zona registra falha")
	mg._process(0.50)
	_assert_ok(gs.player_hp == p_hp_before_fail - 28, "Falhar minigame na Fase 3 aplica 28 HP de dano de maremoto")

	cl2.queue_free()
	await process_frame
	await process_frame

	print("==========================================================")
	print("=== RESULTADO: %d PASSOU, %d FALHOU ===" % [_passed, _failed])
	print("==========================================================")
	quit(0 if _failed == 0 else 1)
