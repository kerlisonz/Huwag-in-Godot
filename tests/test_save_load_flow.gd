extends SceneTree

## Suíte de regressão ponta a ponta para Save/Load (TitleScreen, PauseMenu, Mouse, Teclado, F5/F9 e Autosave).

var _backups: Dictionary = {}


func _backup_file(path: String) -> void:
	if FileAccess.file_exists(path):
		_backups[path] = {
			"exists": true,
			"bytes": FileAccess.get_file_as_bytes(path),
		}
	else:
		_backups[path] = {"exists": false}


func _backup_all_user_saves() -> void:
	var gs := root.get_node_or_null("GameState")
	if gs == null:
		return
	_backup_file(str(gs.SAVE_PATH))
	for idx in range(1, 4):
		_backup_file("%s/slot_%d.json" % [str(gs.SAVE_SLOTS_DIR), idx])
		_backup_file("%s/slot_%d.png" % [str(gs.SAVE_SLOTS_DIR), idx])


func _restore_all_user_saves() -> void:
	for k in _backups.keys():
		var path: String = str(k)
		var entry: Dictionary = _backups[k]
		if bool(entry.get("exists", false)):
			var bytes: PackedByteArray = entry["bytes"]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f != null:
				f.store_buffer(bytes)
				f.close()
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _fail(msg: String) -> void:
	_restore_all_user_saves()
	push_error("[FAIL] " + msg)
	printerr("[FAIL] " + msg)
	quit(1)


func _assert_ok(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _init() -> void:
	create_timer(25.0).timeout.connect(func() -> void: _fail("TIMEOUT: test_save_load_flow excedeu 25s"))
	call_deferred("_run")


func _make_left_click() -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	return ev


func _make_key(kc: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.pressed = true
	return ev


func _await_frames(count: int = 4) -> void:
	for _i in range(count):
		await process_frame


func _run() -> void:
	print("=== INICIANDO TESTE DE FLUXO COMPLETO SAVE / LOAD ===")
	await process_frame
	var gs := root.get_node_or_null("GameState")
	_assert_ok(gs != null, "Autoload GameState presente")
	_backup_all_user_saves()

	# ------------------------------------------------------------------
	# 1. Inicia jogo em StreetPreview.tscn via Main.tscn e salva no Slot 2 via clique de mouse no PauseMenu
	# ------------------------------------------------------------------
	gs.reset_to_new_game()
	gs.set_var("Ato", 2)
	gs.set_var("Intoxicacao", 1)
	gs.set_var("Missoes_concluidas", 1)
	gs.add_item("gota_calmante", 2)
	gs.start_task("ato2_ocorrencias_cidade", "Ajudar os 3 moradores de Agdangan na rua", 3)
	gs.update_task_progress("ato2_ocorrencias_cidade", 1, "Ajudar os 3 moradores de Agdangan na rua", 3)
	gs.clock_minutes = 982
	gs.is_afternoon = true
	gs.player_hp = 74
	gs.current_scene_path = "res://scenes/levels/StreetPreview.tscn"
	gs.spawn_tag = "from_station"

	change_scene_to_file("res://scenes/main/Main.tscn")
	await _await_frames(6)
	_assert_ok(current_scene != null and current_scene.name == "Main", "Main.tscn carregada")

	var player1 := get_first_node_in_group("player") as Node2D
	_assert_ok(player1 != null, "Player instanciado em StreetPreview")
	var target_saved_pos := Vector2(390.0, 472.0)
	player1.global_position = target_saved_pos

	# Abre PauseMenu com ESC
	current_scene.call("_unhandled_input", _make_key(KEY_ESCAPE))
	await _await_frames(2)
	var pm := current_scene.get_node_or_null("PauseMenu") as PauseMenu
	_assert_ok(pm != null and pm.is_open() and paused, "PauseMenu abriu e pausou a SceneTree")

	# Clica em SALVAR JOGO (índice 1) via gui_input do item
	var save_item_pnl: PanelContainer = pm._item_panels[1]
	save_item_pnl.gui_input.emit(_make_left_click())
	await _await_frames(2)
	var slp := pm.save_load_panel
	_assert_ok(slp != null and slp.is_open() and slp._mode == "save", "SaveLoadPanel abriu em modo save")
	_assert_ok(not pm.main_card.visible, "MainCard oculta enquanto SaveLoadPanel está aberto")

	# Clica no Slot 2 via row_panel.gui_input
	var thumb_img := Image.create(640, 360, false, Image.FORMAT_RGBA8)
	thumb_img.fill(Color(0.12, 0.18, 0.28, 1.0))
	slp._pending_screenshot = thumb_img
	var slot2_row_save: PanelContainer = slp._slot_panels[1]
	slot2_row_save.gui_input.emit(_make_left_click())
	await _await_frames(2)
	_assert_ok(slp.is_open() and not pm.main_card.visible,
		"Após salvar no Slot 2, SaveLoadPanel permanece visível sem MainCard sobreposta atrás")

	# Fecha SaveLoadPanel com ESC e depois fecha PauseMenu com ESC
	slp.call("_input", _make_key(KEY_ESCAPE))
	await _await_frames(2)
	_assert_ok(not slp.is_open() and pm.main_card.visible, "Fechar SaveLoadPanel restaura MainCard do PauseMenu")
	pm.call("_input", _make_key(KEY_ESCAPE))
	await _await_frames(2)
	_assert_ok(not pm.is_open() and not paused, "Fechar PauseMenu despausa o jogo")
	print("[PASS] 1/6: Save via clique de mouse no PauseMenu sem sobreposição de cards validado.")

	# ------------------------------------------------------------------
	# 2. Altera estado atual e faz LOAD do Slot 2 via clique de mouse no PauseMenu (regressão linha 207!)
	# ------------------------------------------------------------------
	player1.global_position = Vector2(920.0, 410.0)
	gs.player_hp = 25
	gs.clock_minutes = 1140
	current_scene.call("load_level", "res://scenes/levels/FireStation.tscn", "from_street")
	await _await_frames(4)

	current_scene.call("_unhandled_input", _make_key(KEY_ESCAPE))
	await _await_frames(2)
	pm = current_scene.get_node_or_null("PauseMenu") as PauseMenu
	_assert_ok(pm != null and pm.is_open(), "PauseMenu reaberto no Quartel BFP")

	var load_item_pnl: PanelContainer = pm._item_panels[2]
	load_item_pnl.gui_input.emit(_make_left_click())
	await _await_frames(2)
	slp = pm.save_load_panel
	_assert_ok(slp != null and slp.is_open() and slp._mode == "load", "SaveLoadPanel abriu em modo load")

	# Clica no Slot 2 com o mouse (exato fluxo que quebrava em save_load_panel.gd:207!)
	var slot2_row_load: PanelContainer = slp._slot_panels[1]
	slot2_row_load.gui_input.emit(_make_left_click())
	await _await_frames(8)

	_assert_ok(not paused, "SceneTree despausada após Load no PauseMenu")
	_assert_ok(current_scene != null and current_scene.name == "Main", "Nova instância de Main.tscn ativa após Load")
	_assert_ok(gs.current_scene_path == "res://scenes/levels/StreetPreview.tscn", "Cena restaurada para StreetPreview.tscn")
	_assert_ok(gs.player_hp == 74 and gs.clock_minutes == 982, "HP (74) e relógio (982) restaurados")
	_assert_ok(typeof(gs.get_var("Ato", 1)) == TYPE_INT and int(gs.get_var("Ato", 1)) == 2,
		"Variável 'Ato' normalizada para TYPE_INT (sem float 2.0 residual do JSON)")
	_assert_ok(typeof(gs.inventory.get("gota_calmante", 0)) == TYPE_INT and gs.get_item_count("gota_calmante") == 2,
		"Inventário normalizado para TYPE_INT")
	var task_dict: Dictionary = gs.active_tasks.get("ato2_ocorrencias_cidade", {})
	_assert_ok(typeof(task_dict.get("progress", null)) == TYPE_INT and int(task_dict.get("progress", 0)) == 1,
		"Progresso de tarefa ativa normalizado para TYPE_INT")

	var player2 := get_first_node_in_group("player") as Node2D
	_assert_ok(player2 != null and player2.global_position.distance_to(target_saved_pos) < 1.5,
		"Posição global de Huwag restaurada após Load por mouse (atual=%s esperado=%s)" % [
			str(player2.global_position if player2 else Vector2.ZERO),
			str(target_saved_pos),
		])
	print("[PASS] 2/6: Load via clique de mouse no PauseMenu (regressão save_load_panel.gd:207) validado.")

	# ------------------------------------------------------------------
	# 3. Load via teclado (KEY_ENTER em SaveLoadPanel._input — regressão linha 89)
	# ------------------------------------------------------------------
	player2.global_position = Vector2(700.0, 390.0)
	gs.player_hp = 33
	current_scene.call("_unhandled_input", _make_key(KEY_ESCAPE))
	await _await_frames(2)
	pm = current_scene.get_node_or_null("PauseMenu") as PauseMenu
	pm.call("_input", _make_key(KEY_DOWN))
	pm.call("_input", _make_key(KEY_DOWN))
	pm.call("_input", _make_key(KEY_ENTER))
	await _await_frames(2)
	slp = pm.save_load_panel
	_assert_ok(slp != null and slp.is_open() and slp._mode == "load", "SaveLoadPanel aberto por teclado sem ativar slot no mesmo frame")
	slp.call("_input", _make_key(KEY_DOWN))
	slp.call("_input", _make_key(KEY_ENTER))
	await _await_frames(8)

	var player3 := get_first_node_in_group("player") as Node2D
	_assert_ok(gs.player_hp == 74 and player3 != null and player3.global_position.distance_to(target_saved_pos) < 1.5,
		"Load via teclado (KEY_ENTER) no PauseMenu restaurou HP e coordenadas sem crash")
	print("[PASS] 3/6: Load via teclado (KEY_ENTER) no PauseMenu validado.")

	# ------------------------------------------------------------------
	# 4. Quick Save (F5) e Quick Load (F9) preservando coordenadas em tempo real
	# ------------------------------------------------------------------
	var quick_pos := Vector2(612.0, 446.0)
	player3.global_position = quick_pos
	gs.player_hp = 88
	current_scene.call("_unhandled_input", _make_key(KEY_F5))
	await _await_frames(2)

	player3.global_position = Vector2(1150.0, 430.0)
	gs.player_hp = 19
	current_scene.call("_unhandled_input", _make_key(KEY_F9))
	await _await_frames(4)

	var player4 := get_first_node_in_group("player") as Node2D
	_assert_ok(gs.player_hp == 88 and player4 != null and player4.global_position.distance_to(quick_pos) < 1.5,
		"F5/F9 preservou HP e posição exata de Huwag (atual=%s esperado=%s)" % [
			str(player4.global_position if player4 else Vector2.ZERO),
			str(quick_pos),
		])
	print("[PASS] 4/6: Quick Save (F5) + Quick Load (F9) com captura de posição ao vivo validados.")

	# ------------------------------------------------------------------
	# 5. Retorno ao Menu via ControlsModal (F1 -> M, regressão main.gd:208-209) + Load pela TitleScreen
	# ------------------------------------------------------------------
	current_scene.call("_unhandled_input", _make_key(KEY_F1))
	await _await_frames(2)
	current_scene.call("_unhandled_input", _make_key(KEY_M))
	await _await_frames(6)
	_assert_ok(current_scene != null and current_scene.name == "TitleScreen", "Atalho F1 -> M retornou à TitleScreen sem crash")

	current_scene.call("_on_load_game_pressed")
	await _await_frames(2)
	var title_slp := current_scene.get_node_or_null("SaveLoadPanel") as SaveLoadPanel
	_assert_ok(title_slp != null and title_slp.is_open(), "SaveLoadPanel abriu na TitleScreen")
	var title_slot2: PanelContainer = title_slp._slot_panels[1]
	title_slot2.gui_input.emit(_make_left_click())
	await create_timer(0.50).timeout
	await _await_frames(6)

	var player5 := get_first_node_in_group("player") as Node2D
	_assert_ok(current_scene != null and current_scene.name == "Main" and gs.player_hp == 74 and player5 != null and player5.global_position.distance_to(target_saved_pos) < 1.5,
		"Load do Slot 2 pela TitleScreen transitou para Main e restaurou estado completo")
	print("[PASS] 5/6: Retorno F1->M e Load do Slot 2 pela TitleScreen validados.")

	# ------------------------------------------------------------------
	# 6. Higiene de coordenadas no autosave de transição de cena/despertar
	# ------------------------------------------------------------------
	gs.autosave("res://scenes/levels/RoomHuwag.tscn", "initial")
	_assert_ok(gs.saved_player_pos == Vector2.ZERO,
		"Autosave de transição para RoomHuwag ('initial') deve zerar saved_player_pos para não herdar coordenadas da rua")
	print("[PASS] 6/6: Higiene de coordenadas no autosave de despertar validada.")

	_restore_all_user_saves()
	print("=== TODOS OS 6 TESTES DE SAVE / LOAD PASSARAM COM 0 ERROS! ===")
	quit(0)
