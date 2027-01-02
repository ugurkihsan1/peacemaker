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
	game.mixer.settings_path="user://audio_test_%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	var music=game.get_node("Music")
	check(music.playing and music.stream.loop,"background music autoplays and loops")
	music.seek(music.stream.get_length()-0.12)
	await create_timer(0.5).timeout
	check(music.playing and music.get_playback_position()<2.0,"music continues across loop boundary")
	var g=game.g
	check(game.main_menu.visible and game.continue_button.disabled,"main menu with no saved game")
	game.settings_button.pressed.emit()
	await process_frame
	check(game.sound_panel.visible,"settings from main menu")
	game.toggle_sound()
	game.start_button.pressed.emit()
	await process_frame
	check(game.cards.size()==10,"selection shows ten cards")
	for i in range(5):
		game.cards[i].pressed.emit()
	check(g.s.sel==["defne","kemal","zeynep","ferit","nilgun"],"character selection button callbacks")
	game.panel_body.get_child(-1).pressed.emit()
	check(g.s.p=="oyun","start button begins run")
	check(game.help_dialog.visible and not game.help_dialog.detail.text.is_empty(),"guide opens with camp objective")
	for page in range(game.GUIDE.size()):
		game.help_dialog.action.pressed.emit()
	check(not game.help_dialog.visible,"finish touch guide")
	g.s.day=2
	g.s.td[0]=1
	game.return_to_menu()
	var frozen=g.s.run
	await create_timer(0.15).timeout
	check(game.main_menu.visible and not game.continue_button.disabled and frozen==g.s.run,"menu freezes the run")
	game.start_button.pressed.emit()
	check(game.restart_dialog.visible,"new game needs confirmation when saved")
	game.restart_dialog.hide()
	game.restart_dialog.confirmed.emit()
	game.cards[0].pressed.emit()
	game.return_to_menu()
	game.continue_button.pressed.emit()
	check(g.s.p=="oyun" and g.s.day==2 and not game.main_menu.visible,"back from team selection keeps previous save")
	game.update_hud()
	await process_frame
	check(game.cards.size()==5,"game shows the selected team")
	game.sound_button.pressed.emit()
	await process_frame
	await process_frame
	check(game.sound_panel.visible and game.sound_panel.size.y<300,"compact audio overlay")
	game.sound_sliders.master.value=0
	check(music.volume_linear<0.001 and game.mixer.voices.fence.volume_linear<0.001,"master silences both channels")
	game.sound_sliders.master.value=100
	game.sound_sliders.effects.value=38
	game.sound_sliders.music.value=0
	check(music.volume_linear<0.001 and game.mixer.voices.fence.volume_linear>0.0,"independent music and effects")
	var saved=ConfigFile.new()
	check(saved.load(game.mixer.settings_path)==OK and saved.get_value("audio","effects")==38,"sound settings persist")
	game.sound_button.pressed.emit()
	var scene=g.s.duplicate(true)
	var fighter=scene.team[0]
	fighter.act="vur"
	fighter.aim=[120,258]
	scene.z=[{"id":1,"x":g.XL-8,"y":288,"side":"L","act":true,"hp":10}]
	var battle={"s":scene,"XL":g.XL,"XR":g.XR}
	for weapon in ["tabanca","balta","tufek"]:
		fighter.arm=weapon
		for i in range(24):
			scene.run=(i+1)*0.05
			game.mixer.combat(battle,i*0.05)
		check(game.mixer.voices[weapon].playing,"weapon effect "+weapon)
	check(game.mixer.voices.fence.playing,"barricade impact")
	for voice in game.mixer.voices.values():
		voice.stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.mixer.settings_path))
	check(music.playing and music.pitch_scale==1.0,"music continues into camp at normal speed")
	game.select_room(2)
	await process_frame
	var builds=game.room_picker.options
	check(game.selected_room==2 and not game.drawer.visible and builds.is_visible_in_tree() and builds.get_child_count()==g.build_options(2).size(),"empty slot build menu")
	builds.get_child(g.build_options(2).find("su")).pressed.emit()
	check(g.s.rooms[2].b=="su" and not game.room_picker.visible,"start construction through a tile")
	game.clear_selection()
	game.refresh_panel()
	game.select_character("defne")
	await process_frame
	check(game.detail.text.contains("Sağlık"),"character details visible")
	g.s.rooms[3].t="kapiL"
	game.assign_drop("defne",3)
	check(g.person("defne").job==3 and game.selected_id=="","assign via stage")
	g.s.pool.erase("hatice")
	g.guest_come()
	game.refresh_panel()
	await process_frame
	var picker=game.room_picker
	check(picker.decision and picker.visible and not game.drawer.visible and not picker.close.visible,"guest decision stays centered")
	var choices=picker.options
	check(choices.get_child_count()==3,"question, admit and decline")
	check("%" in choices.get_child(0).accessibility_name,"Kemal identifies questioning odds")
	var kemal=g.person("kemal")
	g.s.team.erase(kemal)
	game.refresh_panel()
	check(not "%" in choices.get_child(0).accessibility_name,"questioning remains available without odds")
	g.s.team.insert(1,kemal)
	game.refresh_panel()
	choices.get_child(0).pressed.emit()
	check(choices.get_child(0).disabled and g.s.guest.ask>0 and picker.visible,"question once without shifting choices")
	choices.get_child(1).pressed.emit()
	check(not picker.visible and not picker.decision,"guest decision closes after admission")
	await process_frame
	check(game.cards.size()==6,"new guest appears in team UI")
	g.gang_come()
	game.refresh_panel()
	await process_frame
	check(picker.decision and picker.visible and not game.drawer.visible and choices.get_child_count()==3,"gang choices replace regular panel")
	check(not "%" in choices.get_child(1).accessibility_name,"bargaining hides odds without Hatice")
	g.s.team.append(g.make_person("hatice",200,4))
	g.s.jewel=1
	g.s.y=g.s.gang.y-3
	game.refresh_panel()
	check("%" in choices.get_child(2).accessibility_name,"Hatice identifies negotiation odds")
	g.s.team.pop_back()
	game.refresh_panel()
	check(choices.get_child_count()==4 and choices.get_child(0).disabled and not choices.get_child(1).disabled,"mixed tribute is affordable without full food")
	choices.get_child(1).pressed.emit()
	check(g.s.gang.is_empty() and g.s.jewel==0 and g.s.y==0 and not picker.visible,"one mixed payment returns to the shelter")
	g.s.y=30.0
	g.s.s=30.0
	g.s.m=40.0
	game.clear_selection()
	g.s.repair.step=4
	game.select_room(g.GARAGE)
	game.room_picker.action.pressed.emit()
	check(g.s.p=="goc" and g.s.car==1,"garage departure unlocks truck")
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
	game.select_character("defne")
	game.destinations.pressed.emit()
	game.room_picker.options.get_child(0).pressed.emit()
	check(g.person("defne").job==3 and not game.room_picker.visible,"send to fence from room picker")
	g.s.med.sargi=1
	g.person("kemal").hp=70
	game.select_character("kemal")
	game.caring.pressed.emit()
	game.room_picker.options.get_child(0).pressed.emit()
	check(g.person("kemal").st=="sar" and g.s.med.sargi==0 and not game.room_picker.visible,"apply bandage from picker")
	game.select_character("defne")
	game.scouting.pressed.emit()
	check("%" in choices.get_child(-1).accessibility_name,"Zeynep identifies injury odds for teammates")
	var runner=g.person("zeynep")
	g.s.team.erase(runner)
	game.refresh_panel()
	check(not "%" in choices.get_child(-1).accessibility_name and "sn" in choices.get_child(-1).accessibility_name,"duration stays visible without injury odds")
	g.s.team.insert(2,runner)
	picker.close.pressed.emit()
	game.select_character("zeynep")
	game.scouting.pressed.emit()
	game.room_picker.options.get_child(g.scout_places().find("sweep")).pressed.emit()
	check(g.person("zeynep").what=="sweep" and not game.choosing_place() and not game.room_picker.visible,"dispatch from scouting picker")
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
