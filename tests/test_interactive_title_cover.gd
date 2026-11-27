extends SceneTree

var passed: int = 0
var failed: int = 0


func _init() -> void:
	print("==========================================================")
	print("=== INICIANDO TESTES: NOVA CAPA AGDANGAN (640x360) ===")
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

	# 1. Validar que todas as texturas de horário existem com resolução nativa 640x360
	for path in [
		"res://assets/ui/title_cover.png",
		"res://assets/ui/title_cover_day.png",
		"res://assets/ui/title_cover_afternoon.png",
		"res://assets/ui/title_cover_night.png",
	]:
		var tex: Texture2D = load(path)
		assert_true(tex != null and tex.get_size() == Vector2(640, 360), "%s existe com 640x360" % path)

	assert_true(not FileAccess.file_exists("res://assets/ui/title_cover_guardian.png"), "Sprites antigos da Guardiã removidos")

	var title_ps: PackedScene = load("res://scenes/menu/TitleScreen.tscn")
	assert_true(title_ps != null, "TitleScreen.tscn carrega sem erros")

	var title := title_ps.instantiate()
	root.add_child(title)
	await _wait_frames(4)

	var cover_art: TextureRect = title.get_node_or_null("CoverArt")
	assert_true(cover_art != null and cover_art.texture != null, "CoverArt possui textura carregada")
	assert_true(cover_art != null and cover_art.material is ShaderMaterial, "CoverArt utiliza ShaderMaterial title_cover_fx")
	assert_true(title.get_node_or_null("WindowClip/ExteriorFX") != null, "Camada WindowClip/ExteriorFX presente para efeitos exteriores")

	# 2. Título centralizado no topo + barra horizontal minimalista na base (4 opções + 3 divisórias)
	var title_lbl: Label = title.get_node_or_null("HeaderBox/TitleLabel")
	assert_true(title_lbl != null and title_lbl.visible and title_lbl.text == "HUWAG", "Título HUWAG visível no topo")
	assert_true(title_lbl != null and title_lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "Título HUWAG centralizado horizontalmente")
	var menu_box: PanelContainer = title.get_node_or_null("MenuContainer")
	assert_true(menu_box != null and menu_box.position.y >= 270.0 and menu_box.size.y <= 42.0,
		"Barra horizontal posicionada na base e compacta (pos=%s size=%s)" % [
			str(menu_box.position if menu_box else Vector2.ZERO),
			str(menu_box.size if menu_box else Vector2.ZERO),
		])
	var menu_vbox := title.get_node_or_null("MenuContainer/MenuVBox")
	assert_true(menu_vbox is HBoxContainer, "MenuContainer/MenuVBox usa HBoxContainer horizontal")
	var btn_texts: Array[String] = []
	if menu_vbox:
		for child in menu_vbox.get_children():
			if child is Button:
				btn_texts.append((child as Button).text.strip_edges())
	assert_true(btn_texts == ["NOVO JOGO", "CARREGAR JOGO", "CRÉDITOS", "SAIR"], "Menu exibe apenas as 4 opções essenciais: %s" % [str(btn_texts)])
	assert_true(title.get_node_or_null("MenuContainer/MenuVBox/BtnContinue") == null and title.get_node_or_null("MenuContainer/MenuVBox/BtnOptions") == null, "Botões CONTINUAR e OPÇÕES & SOM foram removidos")
	for s_idx in range(1, 4):
		var sep_node := title.get_node_or_null("MenuContainer/MenuVBox/Sep%d/Line" % s_idx) as ColorRect
		assert_true(sep_node != null and sep_node.visible, "Divisória vertical Sep%d visível entre opções" % s_idx)
	assert_true(title.get_node_or_null("MenuContainer/MenuVBox/Sep4") == null and title.get_node_or_null("MenuContainer/MenuVBox/Sep5") == null, "Separadores extras Sep4/Sep5 foram removidos")

	# Navegação horizontal por teclado (RIGHT / LEFT)
	var idx_before := int(title.get("_selected_index"))
	var ev_r := InputEventKey.new()
	ev_r.keycode = KEY_RIGHT
	ev_r.pressed = true
	title.call("_unhandled_input", ev_r)
	var idx_after_r := int(title.get("_selected_index"))
	assert_true(idx_after_r != idx_before, "Tecla RIGHT avança seleção horizontalmente (%d -> %d)" % [idx_before, idx_after_r])
	var ev_l := InputEventKey.new()
	ev_l.keycode = KEY_LEFT
	ev_l.pressed = true
	title.call("_unhandled_input", ev_l)
	var idx_after_l := int(title.get("_selected_index"))
	assert_true(idx_after_l == idx_before, "Tecla LEFT retorna seleção horizontalmente (%d -> %d)" % [idx_after_r, idx_after_l])

	assert_true(title.get("_santelmos") == null and title.get("_forest_eyes") == null, "Santelmos e olhos na mata não existem mais")

	# 3. Sincronização de horário via GameState.get_day_period
	assert_true(gs.call("get_day_period", 390) == "morning", "06:30 (390) mapeia para período morning (Dia)")
	assert_true(gs.call("get_day_period", 900) == "afternoon", "15:00 (900) mapeia para período afternoon (Tarde)")
	assert_true(gs.call("get_day_period", 1200) == "night", "20:00 (1200) mapeia para período night (Noite)")

	# 4. Preview de Manhã / Dia
	gs.setting_flash_reduction = false
	gs.setting_vhs_effects = true
	title.call("apply_cover_state_preview", "morning", 1, false)
	await _wait_frames(2)
	assert_true(str(title.call("get_cover_period")) == "morning", "Período morning aplicado corretamente")
	assert_true(cover_art.texture == load("res://assets/ui/title_cover_day.png"), "Capa morning usa title_cover_day.png")
	assert_true((title.get("_clouds") as Array).size() >= 4 and (title.get("_birds") as Array).size() >= 3, "Clima de Dia instancia nuvens e pássaros")
	assert_true((title.get("_smoke_wisps") as Array).is_empty(), "Sem fumaça indevida no horizonte durante Manhã normal")

	# 5. Preview de Tarde
	title.call("apply_cover_state_preview", "afternoon", 2, false)
	await _wait_frames(2)
	assert_true(str(title.call("get_cover_period")) == "afternoon", "Período afternoon aplicado corretamente")
	assert_true(cover_art.texture == load("res://assets/ui/title_cover_afternoon.png"), "Capa afternoon usa title_cover_afternoon.png")
	assert_true((title.get("_dust_motes") as Array).size() >= 20, "Tarde intensifica partículas de poeira dourada")
	assert_true((title.get("_smoke_wisps") as Array).is_empty(), "Sem fumaça indevida no horizonte durante Tarde normal")

	# 6. Preview de Noite
	title.call("apply_cover_state_preview", "night", 2, false)
	await _wait_frames(2)
	assert_true(str(title.call("get_cover_period")) == "night", "Período night aplicado corretamente")
	assert_true(cover_art.texture == load("res://assets/ui/title_cover_night.png"), "Capa night usa title_cover_night.png")
	assert_true((title.get("_stars") as Array).size() >= 18 and (title.get("_exterior_fireflies") as Array).size() >= 10, "Noite instancia estrelas cintilantes e vaga-lumes")
	assert_true((title.get("_smoke_wisps") as Array).is_empty(), "Sem fumaça indevida no horizonte durante Noite normal")

	# 7. Interação na Torre da Cruz Luminosa (ignorando área do menu)
	assert_true(str(title.call("trigger_cover_interaction_at", menu_box.get_global_rect().get_center())) == "", "Clique na área da barra de menu é ignorado")
	assert_true(str(title.call("trigger_cover_interaction_at", Vector2(442.0, 120.0))) == "cross", "Clique na Torre da Cruz Luminosa é reconhecido")
	assert_true(float(title.get("_cross_pulse")) > 0.20 and float(title.get("_wind_gust")) > 0.5, "Clique na Torre ativa pulso luminoso e rajada de brisa")

	# 8. Acessibilidade: Reduzir Clarões atenua pulso da Cruz
	title.call("apply_cover_state_preview", "night", 2, false)
	await _wait_frames(2)
	gs.setting_flash_reduction = true
	title.call("trigger_cover_interaction_at", Vector2(442.0, 120.0))
	assert_true(float(title.get("_cross_pulse")) <= 0.30, "Redução de clarões atenua pulso da Cruz Luminosa")
	gs.setting_flash_reduction = false

	# 9. Reatividade por Ato — Ato 2 Dose Alta e Ato 3 Sem Filtro
	title.call("apply_cover_state_preview", "night", 2, true)
	await _wait_frames(2)
	var sm := cover_art.material as ShaderMaterial
	assert_true(bool(title.get("_cover_corrupted")) == true and float(sm.get_shader_parameter("corrupted_mix")) > 0.5, "Ato 2 Dose Alta ativa modo psicológico na capa")
	assert_true((title.get("_smoke_wisps") as Array).size() >= 4, "Ato 2 Dose Alta ativa bruma/cinzas sutis no horizonte")

	title.call("apply_cover_state_preview", "afternoon", 3, false)
	await _wait_frames(2)
	assert_true((title.get("_birds") as Array).size() == 0, "Ato 3 Sem Filtro remove pássaros idílicos")
	assert_true(float(sm.get_shader_parameter("saturation")) <= 0.20, "Ato 3 dessatura a capa para cinza silencioso")

	title.queue_free()
	await _wait_frames(2)

	print("==========================================================")
	print("=== RESULTADO: %d PASSOU, %d FALHOU ===" % [passed, failed])
	print("==========================================================")
	quit(0 if failed == 0 else 1)
