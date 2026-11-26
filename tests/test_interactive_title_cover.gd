extends SceneTree

var passed: int = 0
var failed: int = 0


func _init() -> void:
	print("==========================================================")
	print("=== INICIANDO TESTES: CAPA INTERATIVA CLAREIRA DA LAGOA ===")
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
	assert_true(gs != null, "Autoload GameState está ativo")

	var title_ps: PackedScene = load("res://scenes/menu/TitleScreen.tscn")
	assert_true(title_ps != null, "TitleScreen.tscn carrega sem erros")

	var title := title_ps.instantiate()
	root.add_child(title)
	await _wait_frames(4)

	var cover_art: TextureRect = title.get_node_or_null("CoverArt")
	assert_true(cover_art != null and cover_art.texture != null, "CoverArt possui textura carregada")
	if cover_art and cover_art.texture:
		assert_true(cover_art.texture.get_size() == Vector2(640, 360), "title_cover.png tem resolução nativa exata 640x360")
	assert_true(cover_art != null and cover_art.material is ShaderMaterial, "CoverArt utiliza ShaderMaterial title_cover_fx")

	# 1. Estado Ato 1 Normal
	gs.setting_flash_reduction = false
	gs.setting_vhs_effects = true
	title.call("apply_cover_act_preview", 1, false)
	await _wait_frames(2)
	assert_true((title.get("_santelmos") as Array).size() == 3, "Ato 1 instancia 3 Santelmos sobre a lagoa")
	assert_true((title.get("_forest_eyes") as Array).size() == 4, "Ato 1 instancia 4 pares de olhos tímidos na mata")

	# 2. Clique fora da lagoa (área do menu ou sobre o corpo de Huwag) não dispara ondas
	var hit_menu: bool = bool(title.call("trigger_lagoon_interaction_at", Vector2(90.0, 160.0)))
	assert_true(hit_menu == false, "Clique na coluna esquerda do menu é ignorado pela lagoa")
	var hit_huwag_body: bool = bool(title.call("trigger_lagoon_interaction_at", Vector2(486.0, 220.0)))
	assert_true(hit_huwag_body == false, "Clique sobre o corpo de Huwag na margem rochosa não ondula a água")

	# 3. Clique na bacia da lagoa dispara ondas e vislumbre no reflexo
	var hit_water: bool = bool(title.call("trigger_lagoon_interaction_at", Vector2(360.0, 275.0)))
	assert_true(hit_water == true, "Clique no espelho d'água da Clareira dispara interação")
	assert_true((title.get("_water_ripples") as Array).size() == 1, "Onda concêntrica adicionada em _water_ripples")
	assert_true(float(title.get("_reflection_pulse")) > 0.8, "Pulso de vislumbre no reflexo ativado")

	# 4. Clique direto em um Santelmo emite faíscas ascendentes
	var st_pos: Vector2 = (title.get("_santelmos") as Array)[0]["pos"]
	var hit_st: bool = bool(title.call("trigger_lagoon_interaction_at", st_pos))
	assert_true(hit_st == true, "Clique sobre Santelmo é reconhecido")
	assert_true((title.get("_spark_bursts") as Array).size() >= 6, "Santelmo clicado solta faíscas pixeladas")

	# 5. Acessibilidade: Reduzir Clarões atenua o pulso do reflexo
	gs.setting_flash_reduction = true
	title.call("trigger_lagoon_interaction_at", Vector2(350.0, 286.0))
	assert_true(float(title.get("_reflection_pulse")) <= 0.46, "Redução de clarões limita intensidade do pulso")
	gs.setting_flash_reduction = false

	# 6. Reatividade por Save — Ato 2 Corrompido (Dose Alta)
	title.call("apply_cover_act_preview", 2, true)
	await _wait_frames(2)
	assert_true((title.get("_santelmos") as Array).size() == 4, "Ato 2 Dose Alta eleva presença de Santelmos para 4")
	assert_true((title.get("_forest_eyes") as Array).size() == 7, "Ato 2 Dose Alta eleva olhos observadores na mata para 7")

	# 7. Reatividade por Save — Ato 3 Sem Filtro
	title.call("apply_cover_act_preview", 3, false)
	await _wait_frames(2)
	assert_true((title.get("_santelmos") as Array).size() == 0, "Ato 3 Sem Filtro remove Santelmos ilusórios")
	assert_true((title.get("_forest_eyes") as Array).size() == 0, "Ato 3 Sem Filtro remove olhos alucinatórios da mata")
	var sm := cover_art.material as ShaderMaterial
	assert_true(float(sm.get_shader_parameter("saturation")) <= 0.20, "Ato 3 dessatura a capa para cinza silencioso")

	title.queue_free()
	await _wait_frames(2)

	print("==========================================================")
	print("=== RESULTADO: %d PASSOU, %d FALHOU ===" % [passed, failed])
	print("==========================================================")
	quit(0 if failed == 0 else 1)
