extends SceneTree

var _passed: int = 0
var _failed: int = 0
var _elapsed: float = 0.0


func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > 12.0:
		push_error("TIMEOUT: test_bugfixes_regression excedeu 12s")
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
	print("=== TESTE DE REGRESSÃO: TASKS DA FLORESTA, DIALOGUEBOX E TEARDOWN DE SINAIS ===")

	var gs: Node = root.get_node("GameState")
	gs.reset_to_new_game()

	# 1. Task da Floresta no Ato 2: progresso unificado sem tarefa duplicada
	gs.set_switch("014_Floresta_liberada", true)
	_assert_ok(gs.is_task_active("ato2_resgate_floresta"), "014_Floresta_liberada inicia ato2_resgate_floresta")
	_assert_ok(not gs.is_task_active("forest_santelmos"), "Nao cria forest_santelmos duplicada ao liberar floresta")

	gs.mark_forest_santelmo_defeated("Santelmo1")
	gs.mark_forest_santelmo_defeated("Santelmo2")
	var task_info: Dictionary = gs.active_tasks.get("ato2_resgate_floresta", {})
	_assert_ok(int(task_info.get("progress", -1)) == 2, "Progresso de ato2_resgate_floresta sincronizado (2/8)")
	_assert_ok(not gs.is_task_active("forest_santelmos"), "Derrotar Santelmo no Ato 2 nao duplica task forest_santelmos")

	for i in range(3, 9):
		gs.mark_forest_santelmo_defeated("Santelmo%d" % i)
	task_info = gs.active_tasks.get("ato2_resgate_floresta", {})
	_assert_ok(int(task_info.get("progress", -1)) == 8, "Progresso de ato2_resgate_floresta atinge 8/8")
	_assert_ok(str(task_info.get("title", "")).contains("gatinho"), "update_task_progress atualiza titulo ao atingir meta de Santelmos")
	_assert_ok(gs.is_task_completed("forest_santelmos"), "Marco interno forest_santelmos concluido em 8/8")
	_assert_ok(gs.is_task_active("ato2_resgate_floresta"), "ato2_resgate_floresta permanece ativa ate devolver o gatinho")

	gs.set_switch("018_Gatinho_devolvido", true)
	_assert_ok(gs.is_task_completed("ato2_resgate_floresta"), "018_Gatinho_devolvido conclui ato2_resgate_floresta")

	# 2. Pre-progresso de Santelmos no Ato 1 refletido ao abrir Ato 2
	gs.reset_to_new_game()
	gs.mark_forest_santelmo_defeated("Santelmo1")
	gs.mark_forest_santelmo_defeated("Santelmo2")
	_assert_ok(gs.is_task_active("forest_santelmos"), "Ato 1 acompanha progresso parcial em forest_santelmos")
	gs.set_switch("014_Floresta_liberada", true)
	var synced_info: Dictionary = gs.active_tasks.get("ato2_resgate_floresta", {})
	_assert_ok(int(synced_info.get("progress", -1)) == 2, "Ato 2 herda progresso previo de Santelmos (2/8)")
	_assert_ok(not gs.active_tasks.has("forest_santelmos"), "Task temporaria forest_santelmos mesclada ao iniciar ato2_resgate_floresta")

	# 3. DialogueBox: sem _unhandled_input duplicado, consome cooldown e desconecta sinal ao sair
	var db_scene: PackedScene = load("res://scenes/ui/DialogueBox.tscn")
	var db: Control = db_scene.instantiate() as Control
	root.add_child(db)
	await process_frame

	_assert_ok(not db.has_method("_unhandled_input"), "DialogueBox nao duplica input em _unhandled_input")
	_assert_ok(gs.perception_changed.is_connected(db._on_perception_changed), "DialogueBox conecta perception_changed")

	db.start_dialogue([
		{"speaker": "Huwag", "text": "Teste de cooldown de dialogo."},
		{"speaker": "Huwag", "text": "Segunda pagina."}
	])
	var ev := InputEventKey.new()
	ev.keycode = KEY_E
	ev.pressed = true
	db._input(ev)
	_assert_ok(db._typing == true, "Durante cooldown de abertura, tecla E nao pula digitacao prematuramente")

	paused = true
	db._advance_cooldown = 0.0
	db._input(ev)
	_assert_ok(db._typing == true, "Com SceneTree pausada (PauseMenu), DialogueBox ignora input")
	paused = false

	db._input(ev)
	_assert_ok(db._typing == false, "Fora de pausa/cooldown, tecla E conclui digitacao corretamente")

	db.queue_free()
	await process_frame
	await process_frame
	_assert_ok(not gs.perception_changed.is_connected(db._on_perception_changed) if is_instance_valid(db) else true, "DialogueBox libera conexao ao sair da arvore")

	# 4. Main: teardown limpo dos sinais de GameState em _exit_tree
	var base_switch_conns: int = gs.switch_changed.get_connections().size()
	var base_hp_conns: int = gs.hp_changed.get_connections().size()
	var base_outfit_conns: int = gs.outfit_changed.get_connections().size()

	var main_scene: PackedScene = load("res://scenes/main/Main.tscn")
	var main_inst: Node = main_scene.instantiate()
	root.add_child(main_inst)
	await process_frame
	await process_frame

	_assert_ok(gs.switch_changed.get_connections().size() > base_switch_conns, "Main conecta switch_changed ao entrar")

	main_inst.queue_free()
	await process_frame
	await process_frame

	_assert_ok(gs.switch_changed.get_connections().size() == base_switch_conns, "Main desconecta switch_changed no _exit_tree")
	_assert_ok(gs.hp_changed.get_connections().size() == base_hp_conns, "Main desconecta hp_changed no _exit_tree")
	_assert_ok(gs.outfit_changed.get_connections().size() == base_outfit_conns, "Main desconecta outfit_changed no _exit_tree")

	print("==========================================================")
	print("=== RESULTADO: %d PASSOU, %d FALHOU ===" % [_passed, _failed])
	print("==========================================================")
	quit(0 if _failed == 0 else 1)
