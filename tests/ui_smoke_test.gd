extends SceneTree
var failures=0
func _initialize() -> void:
	call_deferred("_run")

func check(condition:bool,message:String) -> void:
	if not condition:
		failures+=1
		push_error("FAIL: "+message)
	else:
		print("PASS: "+message)

func _run() -> void:
	seed(9021)
	var singleton=root.get_node("GameState")
	singleton.save_path="user://kapidakiler_ui_test_%d.save" % OS.get_process_id()
	var game=load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var music=game.get_node("Music")
	check(music.playing and music.stream.loop,"background music autoplays and loops")
	music.seek(music.stream.get_length()-0.12)
	await create_timer(0.5).timeout
	check(music.playing and music.get_playback_position()<2.0,"music continues across loop boundary")
	var g=game.g
	g.new_selection()
	game.refresh_panel()
	game.update_hud()
	await process_frame
	check(game.cards.size()==10,"selection shows ten cards")
	for i in range(5):
		game.cards[i].pressed.emit()
	check(g.s.sel==["defne","kemal","zeynep","ferit","nilgun"],"character selection button callbacks")
	game.panel_body.get_child(-1).pressed.emit()
	check(g.s.p=="oyun","start button begins run")
	game.help_dialog.hide()
	game.update_hud()
	await process_frame
	check(game.cards.size()==5,"game shows the selected team")
	check(music.playing and music.pitch_scale==1.0,"music continues into camp at normal speed")
	game.select_room(2)
	await process_frame
	var builds=game.panel_body.get_child(-1)
	check(game.selected_room==2 and game.expanded and builds is GridContainer and builds.visible and builds.get_child_count()==g.data.BUILD.size(),"empty slot build menu")
	check(g.build(2,"su","ferit"),"start construction")
	game.clear_selection()
	game.refresh_panel()
	game.select_character("defne")
	await process_frame
	check(game.detail.text.contains("Sağlık"),"character details visible")
	game.assign_drop("defne",3)
	check(g.person("defne").job==3 and game.selected_id=="","assign via stage")
	g.guest_come()
	game.refresh_panel()
	await process_frame
	check(game.cards.is_empty(),"guest choice replaces regular panel")
	g.ask_guest()
	game.refresh_panel()
	g.answer_guest(true)
	game.refresh_panel()
	await process_frame
	check(game.cards.size()==6,"new guest appears in team UI")
	g.gang_come()
	game.refresh_panel()
	await process_frame
	check(game.cards.is_empty(),"gang choices replace regular panel")
	g.gang_decision("red")
	g.s.y=30.0
	g.s.s=30.0
	g.s.m=40.0
	g.arrive()
	game.refresh_panel()
	game.update_hud()
	await process_frame
	check(game.cards.size()==6,"migration passenger selection")
	g.upgrade_car()
	game.refresh_panel()
	check(g.migrate("okul"),"select migration route")
	game.refresh_panel()
	game.update_hud()
	await process_frame
	check(game.cards.size()==6,"next shelter shows migrated team")
	g.s.p="son"
	game.refresh_panel()
	game.update_hud()
	await process_frame
	check(game.cards.is_empty(),"end screen renders")
	music.stop()
	game.queue_free()
	await create_timer(0.35).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(singleton.save_path))
	print("Completed UI smoke tests. Failures: ",failures)
	quit(1 if failures else 0)
