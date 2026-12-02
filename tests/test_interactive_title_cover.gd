extends SceneTree

var passed: int = 0
var failed: int = 0


func _init() -> void:
	print("==================================================================")
	print("=== INICIANDO TESTES: CAPA VIVA PASSE 2 (ATMOSFERA & PSICOLOGIA) ===")
	print("==================================================================")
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
	await _wait_frames(5)

	# 1. Validar duplo SubViewport (640x360), Compositor, Névoa Baixa e Céu Bayer 4x4
	var surf_vp := title.get_node_or_null("SurfaceWorldViewport") as SubViewport
	var truth_vp := title.get_node_or_null("TruthWorldViewport") as SubViewport
	assert_true(surf_vp != null and surf_vp.size == Vector2i(640, 360), "SurfaceWorldViewport ativo em 640x360")
	assert_true(truth_vp != null and truth_vp.size == Vector2i(640, 360), "TruthWorldViewport ativo em 640x360")

	var cover_art := title.get_node_or_null("CoverArt") as TextureRect
	assert_true(cover_art != null and cover_art.texture is ViewportTexture and cover_art.texture.get_size() == Vector2(640, 360),
		"CoverArt alimentada por ViewportTexture viva 640x360")
	var sm := cover_art.material as ShaderMaterial if cover_art else null
	assert_true(sm != null and sm.shader != null and sm.shader.resource_path.ends_with("title_diorama_compositor.gdshader"),
		"CoverArt utiliza title_diorama_compositor.gdshader")
	assert_true(sm != null and sm.get_shader_parameter("truth_tex") is ViewportTexture,
		"TruthWorldViewport conectado ao uniform truth_tex do compositor")

	var mist := title.get_node_or_null("MistOverlay") as ColorRect
	var mist_sm := mist.material as ShaderMaterial if mist else null
	assert_true(mist != null and mist.offset_top <= 190.0 and mist.offset_bottom >= 230.0 and mist_sm != null and mist_sm.shader.resource_path.ends_with("fog_drift.gdshader"),
		"MistOverlay aplica fog_drift.gdshader deslizando junto à linha d'água")

	var sky_tex: ImageTexture = title.call("_get_surface_sky_texture") as ImageTexture
	assert_true(sky_tex != null and sky_tex.get_size() == Vector2(640, 208),
		"Céu 16-bit gerado em 640x208 com dithering Bayer 4x4")
	if sky_tex != null:
		var sky_img := sky_tex.get_image()
		var dither_found := false
		for check_y in range(12, 196):
			if not sky_img.get_pixel(0, check_y).is_equal_approx(sky_img.get_pixel(1, check_y)):
				dither_found = true
				break
		assert_true(dither_found, "Dithering 16-bit Bayer 4x4 elimina faixas duras entre bandas do céu")

	# Validar atores vivos e sistema de iluminação real nos 3 postes + janelas
	var huwag_actor := title.find_child("HuwagActor", true, false) as AnimatedSprite2D
	var pusa_actor := title.find_child("PusaActor", true, false) as AnimatedSprite2D
	var truth_huwag := title.find_child("TruthHuwagBFP", true, false) as AnimatedSprite2D
	assert_true(huwag_actor != null and huwag_actor.is_playing(), "HuwagActor (huwag_v3) instanciado e animando")
	assert_true(pusa_actor != null and pusa_actor.is_playing(), "PusaActor instanciado e animando")
	assert_true(truth_huwag != null and truth_huwag.is_playing(), "TruthHuwagBFP sincronizado na camada oculta")

	for light_name in ["LeftLampLight", "StreetLampLight", "RightLampLight", "SariWindowLight", "HouseWindowLight"]:
		var pl := title.find_child(light_name, true, false) as PointLight2D
		assert_true(pl != null, "PointLight2D %s presente no palco" % light_name)
	assert_true(title.find_child("LightHalosCanvas", true, false) != null, "LightHalosCanvas aditivo presente para cones/halos")

	# 2. Validar UI Padrão OMORI Puro (#000000 100% opaco + borda #FFFFFF 2px) e alinhamento horizontal
	var title_lbl := title.get_node_or_null("HeaderBox/TitleLabel") as Label
	assert_true(title_lbl != null and title_lbl.visible and title_lbl.text == "HUWAG", "Título HUWAG visível no topo")
	assert_true(title_lbl != null and title_lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "Título HUWAG centralizado")

	var menu_box := title.get_node_or_null("MenuContainer") as PanelContainer
	assert_true(menu_box != null and menu_box.position.y >= 270.0 and menu_box.size.y <= 40.0,
		"Barra horizontal posicionada na base e compacta")
	var panel_sb := menu_box.get_theme_stylebox("panel") as StyleBoxTexture
	assert_true(panel_sb != null and panel_sb.texture != null,
		"MenuContainer utiliza StyleBoxTexture sólido de HuwagUiTheme.make_omori_box_style")
	if panel_sb != null and panel_sb.texture != null:
		var sb_img := panel_sb.texture.get_image()
		var center_col := sb_img.get_pixel(sb_img.get_width() / 2, sb_img.get_height() / 2)
		var border_px1 := sb_img.get_pixel(1, sb_img.get_height() / 2)
		var border_px2 := sb_img.get_pixel(2, sb_img.get_height() / 2)
		assert_true(center_col.is_equal_approx(Color(0, 0, 0, 1)), "Caixa do menu tem fundo #000000 100% opaco")
		assert_true(border_px1.a > 0.99 and border_px2.a > 0.99 and border_px1.r > 0.80,
			"Caixa do menu possui borda clara sólida nítida de 2px")

	var btn_new := title.get_node_or_null("MenuContainer/MenuVBox/BtnNewGame") as Button
	var btn_exit := title.get_node_or_null("MenuContainer/MenuVBox/BtnExit") as Button
	title.call("_on_button_focused", 1)
	await _wait_frames(2)
	var left_text_inset := (btn_new.global_position.x + btn_new.get_theme_stylebox("normal").content_margin_left) - menu_box.global_position.x
	var right_text_inset := (menu_box.global_position.x + menu_box.size.x) - (btn_exit.global_position.x + btn_exit.size.x - btn_exit.get_theme_stylebox("normal").content_margin_right)
	assert_true(left_text_inset <= 24.0 and absf(left_text_inset - right_text_inset) <= 2.0,
		"Alinhamento horizontal 100%% simétrico sem espaço sobrando à esquerda de NOVO JOGO (esq=%.1f, dir=%.1f)" % [left_text_inset, right_text_inset])

	var menu_vbox := title.get_node_or_null("MenuContainer/MenuVBox")
	var btn_texts: Array[String] = []
	if menu_vbox:
		for child in menu_vbox.get_children():
			if child is Button:
				btn_texts.append((child as Button).text.strip_edges())
	assert_true(btn_texts == ["NOVO JOGO", "CARREGAR JOGO", "OPÇÕES", "CRÉDITOS", "SAIR"],
		"Barra horizontal exibe as 5 opções na ordem correta: %s" % [str(btn_texts)])
	for s_idx in range(1, 5):
		var sep_line := title.get_node_or_null("MenuContainer/MenuVBox/Sep%d/Line" % s_idx) as ColorRect
		assert_true(sep_line != null and sep_line.visible, "Divisória vertical Sep%d visível" % s_idx)

	# Testar abertura e fechamento do OptionsModal pelo botão OPÇÕES
	var btn_opt := title.get_node_or_null("MenuContainer/MenuVBox/BtnOptions") as Button
	var opt_modal := title.get_node_or_null("OptionsModal") as Control
	btn_opt.emit_signal("pressed")
	await _wait_frames(2)
	assert_true(opt_modal != null and opt_modal.visible, "Botão OPÇÕES abre OptionsModal")
	title.call("_close_options_modal")
	await _wait_frames(2)
	assert_true(opt_modal != null and not opt_modal.visible, "OptionsModal fecha corretamente")

	# 3. Validar os 5 Estados Narrativos e Fumaça atrás da igreja
	gs.setting_flash_reduction = false
	gs.setting_vhs_effects = true

	title.call("apply_cover_state_preview", "dusk", 1, false, false)
	await _wait_frames(2)
	assert_true(str(title.call("get_cover_period")) == "dusk", "Estado inicial dusk aplicado")
	assert_true((title.get("_smoke_wisps") as Array).size() >= 8, "Crepúsculo exibe fumaça distante atrás da igreja")
	assert_true(float(sm.get_shader_parameter("lamp_light_strength")) > 0.7, "Reflexos verticais dos postes ativos no crepúsculo")

	title.call("apply_cover_state_preview", "afternoon", 2, false, false)
	await _wait_frames(2)
	assert_true(str(title.call("get_cover_period")) == "afternoon", "Estado afternoon filtrado aplicado")

	title.call("apply_cover_state_preview", "night", 2, true, false)
	await _wait_frames(3)
	assert_true(bool(title.get("_cover_corrupted")) == true and float(sm.get_shader_parameter("corrupted_mix")) > 0.5,
		"Ato 2 Dose Alta ativa corrupted_mix no compositor")
	var shadow_eye0 := title.find_child("HiddenShadowEye_0", true, false) as CanvasItem
	var shadow_eye5 := title.find_child("HiddenShadowEye_5", true, false) as CanvasItem
	assert_true(shadow_eye0 != null and shadow_eye5 != null and shadow_eye0.visible and shadow_eye5.visible,
		"Dose Alta ativa os 3 pares (6) de WatchingEye nas sombras/janelas")

	title.call("apply_cover_state_preview", "afternoon", 3, false, false)
	await _wait_frames(3)
	assert_true(float(sm.get_shader_parameter("unfiltered_mix")) > 0.5 and float(sm.get_shader_parameter("saturation")) <= 0.15,
		"Ato 3 Sem Filtro ativa monocromático cru")
	assert_true((title.get("_smoke_wisps") as Array).is_empty() and not shadow_eye0.visible,
		"Ato 3 Sem Filtro suprime fumaça mística e olhos sobrenaturais")

	title.call("apply_cover_state_preview", "dawn", 3, false, true)
	await _wait_frames(3)
	assert_true(bool(title.call("is_post_ending_state")) and float(sm.get_shader_parameter("post_ending_mix")) > 0.5,
		"Pós-zeramento ativa alvorada serena sem ruído VHS")

	# 4. Validar Interações de Mouse (Máscara radial na água 2-3s, Pusa, Huwag rádio BFP e Apagão do Poste)
	title.call("apply_cover_state_preview", "dusk", 1, false, false)
	await _wait_frames(2)
	assert_true(str(title.call("trigger_cover_interaction_at", menu_box.get_global_rect().get_center())) == "",
		"Clique sobre a barra do menu é ignorado pelo palco")

	assert_true(str(title.call("trigger_cover_interaction_at", Vector2(272.0, 246.0))) == "water",
		"Clique na poça/espelho d'água é reconhecido")
	assert_true(int(title.call("get_active_ripple_count")) >= 1,
		"Clique na água gera máscara radial ativa imediatamente")
	for _s in range(10):
		title.call("_process", 0.21) # 2.10s decorridos
	assert_true(int(title.call("get_active_ripple_count")) >= 1,
		"Máscara radial na água dura entre 2 e 3 segundos (ainda ativa após 2.1s)")
	for _s in range(4):
		title.call("_process", 0.20) # 2.90s decorridos
	assert_true(int(title.call("get_active_ripple_count")) == 0,
		"Máscara radial na água fecha suavemente após ~2.65s voltando a mentir")

	# Micro-interação Pusa: miado + olhar para a água
	assert_true(str(title.call("trigger_cover_interaction_at", Vector2(468.0, 194.0))) == "pusa",
		"Clique no gato Pusa é reconhecido")
	assert_true(float(title.get("_pusa_react_timer")) > 0.2 and bool(title.call("is_pusa_looking_at_water")) and float(title.get("_huwag_glance_timer")) > 0.5,
		"Clique em Pusa dispara miado, olhar para a água e reação de Huwag")

	# Micro-interação Huwag: chiado curto do rádio BFP
	var radio_player := title.get_node_or_null("BfpRadioSfxPlayer") as AudioStreamPlayer
	assert_true(str(title.call("trigger_cover_interaction_at", Vector2(440.0, 184.0))) == "huwag",
		"Clique em Huwag é reconhecido sem colidir com o poste ou Pusa")
	assert_true(bool(title.call("is_huwag_radio_active")) and radio_player != null and radio_player.stream is AudioStreamWAV,
		"Clique em Huwag dispara chiado curto de rádio VHF BFP e micro-efeito visual")

	# Apagão nos postes: escuridão profunda + 3 pares de WatchingEye + religamento piscando
	var stage_mod := title.find_child("StageModulate", true, false) as CanvasModulate
	var pre_blackout_luma := stage_mod.color.get_luminance()
	assert_true(str(title.call("trigger_cover_interaction_at", Vector2(418.0, 145.0))) == "lamp",
		"Clique no poste BFP é reconhecido")
	title.call("_process", 0.05)
	var mid_blackout_luma := stage_mod.color.get_luminance()
	var open_eyes_count := 0
	for eye_i in range(6):
		var he := title.find_child("HiddenShadowEye_%d" % eye_i, true, false) as CanvasItem
		if he != null and he.visible:
			open_eyes_count += 1
	assert_true(mid_blackout_luma < pre_blackout_luma * 0.35 and float(sm.get_shader_parameter("lamp_light_strength")) < 0.05,
		"Apagão escurece profundamente o ambiente e corta os reflexos de luz")
	assert_true(open_eyes_count == 6,
		"Apagão abre os 3 pares (6) de WatchingEye nas árvores e janelas apagadas")
	var reignite_flash := float(title.call("_compute_blackout_curve", 0.60))
	var reignite_dip := float(title.call("_compute_blackout_curve", 0.45))
	assert_true(reignite_flash < 0.30 and reignite_dip > 0.80,
		"Postes religam piscando como reator antes de estabilizar")

	# 5. Validar Tracking VHS ([E] / [Q]) e Reação de Foco dos Botões
	title.call("apply_cover_state_preview", "dusk", 1, false, false)
	var ev_e := InputEventKey.new()
	ev_e.keycode = KEY_E
	ev_e.pressed = true
	title.call("_unhandled_input", ev_e)
	await _wait_frames(2)
	assert_true(float(title.call("get_vhs_scrub")) > 0.10 and float(sm.get_shader_parameter("vhs_scrub")) > 0.10,
		"Tecla [E] desliza o tracking VHS / filtro em tempo real")
	var ev_q := InputEventKey.new()
	ev_q.keycode = KEY_Q
	ev_q.pressed = true
	title.call("_unhandled_input", ev_q)
	await _wait_frames(2)
	assert_true(float(title.call("get_vhs_scrub")) < 0.05, "Tecla [Q] estabiliza novamente o tracking VHS")

	title.call("_on_button_focused", 4)
	assert_true(float(title.get("_focus_lamp_mult")) < 0.70, "Focar em SAIR atenua a luz dos postes")
	title.call("_on_button_focused", 0)
	assert_true(float(title.get("_focus_warmth_target")) > 0.10, "Focar em NOVO JOGO aquece sutilmente o horizonte")

	# 6. Validar Segredo de Ociosidade (~12s): corrompe APENAS o reflexo na água e recompõe no 1º input
	title.call("apply_cover_state_preview", "dusk", 1, false, false)
	title.set("_idle_seconds", 12.2)
	for _step in range(12):
		title.call("_process", 0.25)
	assert_true(float(title.call("get_idle_dissociation")) > 0.45 and float(sm.get_shader_parameter("idle_dissociation")) > 0.45,
		"12s+ de ociosidade corrompe/treme gradualmente o reflexo na água")
	assert_true(not shadow_eye0.visible,
		"12s+ de ociosidade mantém a superfície acima d'água calma (sem abrir olhos nas árvores)")

	var ev_move := InputEventKey.new()
	ev_move.keycode = KEY_RIGHT
	ev_move.pressed = true
	title.call("_unhandled_input", ev_move)
	for _step in range(6):
		title.call("_process", 0.12)
	assert_true(float(title.call("get_idle_dissociation")) < 0.05,
		"Primeiro input recompõe imediatamente o reflexo da água ao normal")

	title.queue_free()
	await _wait_frames(2)

	print("==================================================================")
	print("=== RESULTADO: %d PASSOU, %d FALHOU ===" % [passed, failed])
	print("==================================================================")
	quit(0 if failed == 0 else 1)
