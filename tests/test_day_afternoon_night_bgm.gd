extends SceneTree

var passed: int = 0
var failed: int = 0


func _init() -> void:
	print("==========================================================")
	print("=== INICIANDO TESTES: TRILHA MANHÃ + TARDE -> NOITE ===")
	print("==========================================================")
	call_deferred("_run_tests")


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("[PASS] %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)
		print("[FAIL] %s" % label)


func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await process_frame


func _run_tests() -> void:
	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	assert_true(gs != null and am != null, "Autoloads GameState e AudioManager ativos")

	# 1. Menu Inicial mantém tema noturno (dark_fog)
	gs.call("reset_to_new_game")
	am.call("sync_adaptive_soundtrack", "title_screen", false)
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "title_theme", "Menu Inicial toca title_theme (dark_fog)")

	# 2. Ao iniciar o jogo de manhã no Quarto, toca day_theme (morning_town.mp3) em loop
	gs.call("set_clock_minutes", 390, false) # 06:30 Manhã
	am.call("sync_adaptive_soundtrack", "room_huwag", false)
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "day_theme", "Manhã no Quarto toca day_theme (morning_town.mp3)")
	assert_true(str(am.get("current_ambience_track")) == "morning_ambience", "Manhã ativa morning_ambience")

	var active_player_morning: AudioStreamPlayer = am.get("_bgm_player")
	assert_true(active_player_morning != null and active_player_morning.stream is AudioStreamMP3, "Stream MP3 morning_town carregado no player")
	if active_player_morning and active_player_morning.stream is AudioStreamMP3:
		assert_true((active_player_morning.stream as AudioStreamMP3).loop == true, "morning_town.mp3 está configurado com loop contínuo")

	# 3. Transição Quarto -> Rua -> Quartel BFP e avanço para a Tarde NÃO reiniciam nem trocam o player
	am.call("sync_adaptive_soundtrack", "street_preview", false)
	await _wait_frames(2)
	assert_true(am.get("_bgm_player") == active_player_morning, "Ir para a Rua de manhã mantém o mesmo AudioStreamPlayer sem reiniciar")

	gs.call("set_clock_minutes", 840, false) # 14:00 Tarde
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "day_theme", "Durante a Tarde continua tocando day_theme")
	assert_true(am.get("_bgm_player") == active_player_morning, "Avançar para a Tarde NÃO reinicia nem faz crossfade na música")
	assert_true(str(am.get("current_ambience_track")) == "afternoon_ambience", "Ambiência muda sutilmente para afternoon_ambience à tarde")

	am.call("sync_adaptive_soundtrack", "fire_station", false)
	await _wait_frames(2)
	assert_true(am.get("_bgm_player") == active_player_morning, "Entrar no Quartel BFP à tarde mantém a música contínua")

	# 4. Na Floresta durante o dia/tarde mantém tema próprio (comfortable_mystery_2)
	am.call("sync_adaptive_soundtrack", "forest_trail", false)
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "forest_theme", "Floresta durante a tarde mantém forest_theme (comfortable_mystery_2)")

	# 5. Volta para a Rua à tarde e então avança para a Noite (19:00) -> muda para night_forest!
	am.call("sync_adaptive_soundtrack", "street_preview", false)
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "day_theme", "Retornar à Rua à tarde retoma day_theme")

	gs.call("set_clock_minutes", 1140, false) # 19:00 Noite
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "night_forest", "Ao cair a Noite (19:00), a trilha muda para night_forest (dark_fog)")
	assert_true(str(am.get("current_ambience_track")) == "night_ambience", "Ao cair a Noite, ambiência muda para night_ambience")

	# 6. Exceções dramáticas preservadas (Boss, Modo Corrompido e Ato 3 Sem Filtro)
	am.call("sync_adaptive_soundtrack", "forest_clearing", true)
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "boss_bgm", "Boss da Lagoa preserva boss_bgm")

	gs.call("advance_to_act_2")
	gs.call("set_clock_minutes", 540, false)
	gs.call("set_switch", "006b_Dose_maior_pilulas", true)
	am.call("sync_adaptive_soundtrack", "street_preview", false)
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "corrupted_tension", "Modo Corrompido (Dose Alta no Ato 2) preserva corrupted_tension")

	gs.call("advance_to_act_3")
	am.call("sync_adaptive_soundtrack", "street_preview", false)
	await _wait_frames(2)
	assert_true(str(am.get("current_bgm_track")) == "", "Ato 3 Sem Filtro silencia a música de fundo")
	assert_true(str(am.get("current_ambience_track")) == "act3_ambience", "Ato 3 Sem Filtro mantém act3_ambience")

	print("==========================================================")
	print("=== RESULTADO: %d PASSOU, %d FALHOU ===" % [passed, failed])
	print("==========================================================")
	quit(0 if failed == 0 else 1)
