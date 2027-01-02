extends SceneTree
var failures=0

func _initialize() -> void:
	call_deferred("_run")

func check(ok:bool, message:String) -> void:
	if ok:
		print("PASS: "+message)
	else:
		failures+=1
		push_error("FAIL: "+message)

func settle() -> void:
	for i in range(4):
		await process_frame

func tap_at(point:Vector2) -> void:
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.pressed=down
		root.push_input(event,true)

func logical_rect(node:Control) -> Rect2:
	var transform=Transform2D.IDENTITY
	var parent=node
	while parent is Control and parent.get_parent() is Control:
		transform=parent.get_transform()*transform
		parent=parent.get_parent()
	return transform*Rect2(Vector2.ZERO,node.size)

func check_layout(game, caption:String) -> void:
	var w=game.size.x
	check(w>=game.size.y and w>=1279,caption+" — always landscape")
	var frame=game.get_transform()*Rect2(Vector2.ZERO,game.size)
	check(frame.position.length()<1 and frame.size.distance_to(Vector2(root.size))<1,caption+" — fills screen")
	var h=game.size.y
	var stage_rect=logical_rect(game.stage)
	var panel_rect=logical_rect(game.panel)
	var header_rect=logical_rect(game.header)
	check(game.root.size.x<=w+1 and game.root.size.y<=h+1,caption+" — root fits")
	if game.g.s.p=="sec":
		check(stage_rect.size.y>=108 and stage_rect.end.y<=panel_rect.position.y+1,caption+" — intro visible")
		check(game.cards.size()==10 and game.roster.columns==5,caption+" — roster fits screen orientation")
		check(panel_rect.encloses(logical_rect(game.panel_body.get_child(-1))),caption+" — departure button visible")
	else:
		check(stage_rect.end.x<=w+1 and stage_rect.end.y<=h+1 and stage_rect.size.y>=320,caption+" — camp visible")
	for card in game.cards:
		if game.g.s.p=="oyun":
			check(card.get_parent().get_parent()==game.team_sheet,caption+" — card belongs to crew screen")
			continue
		check(panel_rect.encloses(logical_rect(card)),caption+" — "+card.cdata.n+" visible without scrolling")
	check(panel_rect.end.x<=w+1 and panel_rect.end.y<=h+1 and panel_rect.size.y>0,caption+" — panel fits")
	if game.g.s.p=="oyun" and not game.cards.is_empty() and game.selected_id=="" and game.selected_room<0:
		check(stage_rect.size.y>=h*0.60,caption+" — shelter gets most of the screen")
		check(game.panel_body.size.y<=panel_rect.size.y,caption+" — overview fits without scrolling")
	elif game.room_picker.visible:
		var sheet=game.room_picker
		check(logical_rect(game).encloses(logical_rect(sheet.plate)),caption+" — centered room fits")
		for tile in sheet.options.get_children():
			check(logical_rect(sheet.plate).encloses(logical_rect(tile)) and tile.size.y>=110,caption+" — touch tile fits")
	elif game.g.s.p=="oyun":
		check(panel_rect.encloses(logical_rect(game.panel_body.get_child(-1))),caption+" — event options visible")
	elif game.cards.is_empty() or game.g.s.p!="oyun":
		check(panel_rect.size.y>=260,caption+" — decision panel visible")
	check(header_rect.end.x<=w+1,caption+" — HUD fits")
	check(game.panel_body.size.x<=game.panel.size.x+1,caption+" — no horizontal panel overflow")
	print("LAYOUT ",caption," screen=",game.size," camp=",stage_rect.size," panel=",panel_rect.size," header=",header_rect.size)

func check_footing() -> void:
	var pose=preload("res://scripts/game/survivor_pose.gd").new(Vector2.ZERO,0,"defne","defne","#d9a07a")
	for seated in [false,true]:
		for side in [-1,1]:
			check(pose.sole_position(side,seated).y==0,"feet rest on the floor")
	var supported=true
	var planted=true
	var previous={}
	for i in range(1,100):
		var p=Vector2(i*0.75,0)
		pose.update(p,i*0.016,Vector2(1.2,1.5),true)
		var contacts={}
		for side in [-1,1]:
			var sole=pose.sole_position(side,false)
			if is_zero_approx(sole.y):
				contacts[side]=p.x*1.2+sole.x
				if previous.has(side) and absf(contacts[side]-previous[side])>0.001:
					planted=false
		supported=supported and not contacts.is_empty()
		previous=contacts
	check(supported and planted,"one boot stays planted without sliding during every step")
	check(pose.travel_side==1,"profile faces right while moving right")
	pose.update(Vector2(73,0),1.8,Vector2.ONE,true)
	check(pose.travel_side==-1,"profile turns on direction change")
	pose.update(Vector2(74.25,-1),2,Vector2.ONE,false)
	check(pose.climbing and pose.travel_side==0,"climbing switches to back view")
	pose.update(Vector2(74.25,-1),2.1,Vector2.ONE,false)
	check(pose.climbing and not pose.walking,"mid-ladder stop keeps rear view")
	pose.update(Vector2(74.25,-2),3,Vector2.ONE,true)
	check(not pose.climbing and pose.sole_position(1,false).y==0,"landing plants both feet")
	pose.update(Vector2(74.25,-1),4,Vector2.ONE,false)
	check(pose.climbing and pose.travel_side==0,"descent faces the ladder")
	pose.update(Vector2(74.25,0),5,Vector2.ONE,true)
	pose.update(Vector2(76,0),6,Vector2.ONE,true)
	check(not pose.just_landed and pose.travel_side==1,"exiting ladder restores walking profile")

func _run() -> void:
	check_footing()
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(540,960)
	var g=root.get_node("GameState")
	g.save_path="user://kapidakiler_mobile_test_%d.save" % OS.get_process_id()
	var game=load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	await settle()
	check(not game.standalone and is_zero_approx(game.rotation) and game.size.y>game.size.x,"normal browser keeps portrait orientation")
	check(logical_rect(game).encloses(logical_rect(game.menu_list)),"browser menu fits")
	game.standalone=true
	game.fit_display()
	await settle()
	check(game.main_menu.visible and logical_rect(game).encloses(logical_rect(game.menu_list)),"main menu fits rotated window")
	var start_center=logical_rect(game.start_button).get_center()*0.75
	tap_at(Vector2(540-start_center.y,start_center.x))
	check(not game.main_menu.visible,"rotated start button responds at physical screen coordinates")
	await settle()
	check_layout(game,"540x960 selection")
	for id in ["defne","kemal","zeynep","ferit","nilgun"]:
		g.toggle_selection(id)
	game.refresh_panel()
	await settle()
	check_layout(game,"540x960 full selection")
	for resolution in [Vector2i(540,1200),Vector2i(768,1024),Vector2i(1280,720),Vector2i(1560,720),Vector2i(540,960)]:
		root.size=resolution
		await settle()
		check_layout(game,str(resolution)+" selection")
	g.start(g.s.sel.duplicate())
	g.speed=0
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 camp")
	game.standalone=false
	game.fit_display()
	await settle()
	check(game.toolbar.vertical and is_zero_approx(game.rotation),"tab uses normal layout")
	check(game.stage.size.y>game.stage.size.x,"tab keeps tall shelter")
	tap_at(logical_rect(game.speed_buttons[2]).get_center())
	check(g.speed==2,"tab accepts unrotated input")
	g.speed=0
	game.standalone=true
	game.fit_display()
	await settle()
	for resolution in [Vector2i(1280,720),Vector2i(1560,720)]:
		root.size=resolution
		await settle()
		game.stage.view_transform()
		check_layout(game,str(resolution)+" landscape")
		check(game.head_bg.size.y<=60,"landscape toolbar uses one row")
		check(game.stage.scale_factor.x>1.9*game.stage.scale_factor.y,"landscape widens rooms")
		var room_width=(g.CW-2)*game.stage.scale_factor.x
		var margin=(room_width-92*game.stage.interior_scale_x())/game.stage.scale_factor.y/2
		check(margin>=22.9 and margin<=40,"landscape side furnishings fit both walls")
		for i in range(12):
			var center=Vector2(g.room_x(i),g.floor_y(i)-45)
			var local=game.stage.origin+center*game.stage.scale_factor
			check(Rect2(Vector2.ZERO,game.stage.size).has_point(local) and game.stage.room_at(game.stage.world_point(local))==i,"landscape room %d" % i)
	root.size=Vector2i(540,960)
	await settle()
	var zombie={"x":150.0,"y":288.0,"v":20.0,"k":0,"dir":1}
	for target in [110.0,190.0]:
		var start_x=zombie.x
		g.pursue(zombie,{"x":target,"y":288.0},0.1)
		check(game.stage.zombie_facing(zombie)==signf(zombie.x-start_x),"zombie profile follows horizontal travel")
	zombie.x=g.LAD
	for floor_y in [188.0,288.0]:
		g.pursue(zombie,{"x":100.0,"y":floor_y},0.1)
		check(game.stage.zombie_facing(zombie)==0,"zombie shows back between floors")
		g.pursue(zombie,{"x":100.0,"y":floor_y},5.0)
		check(game.stage.zombie_facing(zombie)!=0,"zombie resumes profile on landing")
	var decor=game.stage.texture_for("res://assets/rooms/side_furnishings.svg")
	check(decor!=null and decor.get_height()==decor.get_width()*game.stage.SIDE_ROOMS.size(),"landscape furnishings cover every room row")
	for room in ["mutfak","kule","bahce","atolye","su","pantry","radio"]:
		var texture=game.stage.texture_for("res://assets/rooms/%s.svg" % room)
		check(texture!=null and texture.get_width()>=540,room+" has high-resolution art")
	check(game.stage.size.y>=580 and game.head_bg.size.y<=60,"compact five-person camp")
	for item in game.speed_buttons:
		check(item.size.y>=54 and item.position.x>=game.stage.size.x-65,"speed control at upper right")
	check(game.team_arrow.position.x==8,"crew opens from upper left")
	var pause_center=logical_rect(game.speed_buttons[2]).get_center()*0.75
	tap_at(Vector2(540-pause_center.y,pause_center.x))
	check(g.speed==2,"rotated speed button accepts screen input")
	g.speed=0
	var stage_before=logical_rect(game.stage)
	g.notify("Bahçe hazır")
	game.update_hud()
	await settle()
	check(game.detail.text=="Bahçe hazır" and stage_before==logical_rect(game.stage),"short message preserves stage position")
	for value in [2,2,1,0]:
		game.speed_buttons[value].pressed.emit()
		check(g.speed==value,"choose speed %d directly" % value)
		for i in range(3):
			check(game.speed_buttons[i].button_pressed==(i==value),"only current speed highlighted")
	game.stage.view_transform()
	check(game.stage.scale_factor.y*340>stage_before.size.y*0.78,"tall camp uses vertical space")
	for actor in g.home():
		var torso=game.stage.origin+Vector2(actor.x,actor.y)*game.stage.scale_factor-Vector2(0,34)*game.stage.actor_scale
		check(game.stage.person_at(game.stage.world_point(torso))==actor.id,"smaller survivor remains selectable: "+actor.id)
	for slot in range(2):
		var bed=game.stage.bed_rect(0,slot,2)
		check(game.stage.room_at(bed.get_center())==0,"bunk stays inside bedroom")
	for i in range(12):
		var center=Vector2(g.room_x(i),g.floor_y(i)-45)
		var point=game.stage.origin+center*game.stage.scale_factor
		check(Rect2(Vector2.ZERO,game.stage.size).has_point(point) and game.stage.room_at(game.stage.world_point(point))==i,"overview room %d" % i)
	g.s.night=true
	game.update_hud()
	await settle()
	check_layout(game,"540x960 night controls")
	check(game.molotov_button.visible and game.command_button.visible,"night actions available")
	check(game.head_bg.size.y<=60 and game.head_bg.size.x<=game.size.x+1,"night toolbar fits compact height and width")
	check(game.command_button.icon==game.DEFENSE_ICON and game.phase_icon.texture==game.NIGHT_ICON,"night and defense icons")
	game.select_room(4)
	await settle()
	check_layout(game,"occupied room")
	game.select_room(-1)
	await settle()
	check_layout(game,"return to overview")
	g.s.med={"sargi":2,"agri":2}
	var garage=[g.s.repair.step,g.s.repair.found]
	for step in range(4):
		for found in range(3):
			g.s.repair.step=step
			g.s.repair.found=found
			game.refresh_panel()
			await settle()
			var line=game.detail
			var widest=0.0
			for text in line.text.split("\n"):
				widest=maxf(widest,line.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x)
			check(logical_rect(game.panel).end.y<=game.size.y+1 and widest<=line.size.x,"camp bar holds "+line.text.replace("\n"," / "))
	g.s.repair.step=garage[0]
	g.s.repair.found=garage[1]
	g.s.med={"sargi":1,"agri":0}
	game.refresh_panel()
	await settle()
	g.s.night=false
	game.update_hud()
	game.select_character("defne")
	await settle()
	check(logical_rect(game.stage)==stage_before and not game.expanded,"selection keeps shelter fixed")
	check(game.quick_actions.visible and not game.drawer_button.visible,"direct actions")
	game.destinations.pressed.emit()
	await settle()
	check(logical_rect(game.stage)==stage_before and not game.expanded and game.room_picker.visible,"centered tasks over fixed shelter")
	check_layout(game,"540x960 tasks")
	var grid=game.room_picker.options
	check(grid.get_child_count()>0 and game.drawer.offset_top==0,"room cards without a raised drawer")
	game.stage.view_transform()
	var room_world=Vector2(g.room_x(2),g.floor_y(2)-45)
	var room_local=game.stage.origin+room_world*game.stage.scale_factor
	check(game.stage.room_at(game.stage.world_point(room_local))==2,"portrait room hit testing")
	for b in grid.get_children():
		check(b.accessibility_name!="" and b.size.y>=110,"touch target: "+b.accessibility_name)
	game.room_picker.close.pressed.emit()
	check(game.selected_id=="defne" and not game.room_picker.visible,"close keeps actor selected")
	game.scouting.pressed.emit()
	await settle()
	check(game.choosing_place() and grid.get_child_count()==g.scout_places().size(),"shared scouting menu")
	check_layout(game,"540x960 scouting")
	for option in grid.get_children():
		check(option.accessibility_name!="" and option.size.y>=110,"scout card: "+option.accessibility_name)
	game.room_picker.dismissed.emit()
	game.caring.pressed.emit()
	await settle()
	check(game.room_picker.visible and grid.get_child_count()>=2 and not game.choosing_place(),"care choices")
	check_layout(game,"540x960 care")
	game.room_picker.close.pressed.emit()
	await settle()
	check(logical_rect(game.stage)==stage_before and not game.room_picker.visible,"close tasks")
	game.team_arrow.pressed.emit()
	await settle()
	check(game.team_panel.visible and not game.info_panel.visible,"arrow opens portraits")
	check(logical_rect(game).encloses(logical_rect(game.team_sheet)),"portrait crew sheet fits")
	check(game.cards[0].weapon_button.icon!=null,"starting axe is visible")
	game.cards[0].weapon_button.pressed.emit()
	await settle()
	check(game.weapon_transfer and game.team_panel.visible,"weapon tap starts transfer")
	game.cards[1].pressed.emit()
	await settle()
	check(g.s.team[1].arm=="balta" and g.s.team[0].arm=="" and not game.weapon_transfer,"transfer from roster")
	g.s.team[0].arm="tabanca"
	game.refresh_panel()
	await settle()
	game.cards[1].weapon_button.pressed.emit()
	await settle()
	game.cards[0].weapon_button.pressed.emit()
	await settle()
	check(g.s.team[0].arm=="balta" and g.s.team[1].arm=="tabanca","swap weapons from roster")
	game.cards[1].pressed.emit()
	await settle()
	check(game.team_panel.visible and game.selected_id=="kemal","portrait selection keeps roster open")
	game.cards[0].pressed.emit()
	await settle()
	check(game.team_panel.visible and game.team_panel.size.y>=game.roster.size.y,"roster remains framed after switching")
	game.team_close.pressed.emit()
	check(not game.team_panel.visible and game.selected_id=="defne","close button dismisses roster without clearing selection")
	game.team_arrow.pressed.emit()
	await settle()
	game.cards[1].inspect_button.pressed.emit()
	await settle()
	check(game.profile_name.text=="Kemal" and game.selected_id=="defne","inspect opens the tapped profile without changing selection")
	game.profile_close.pressed.emit()
	await settle()
	check(game.team_panel.visible and game.selected_id=="defne","back restores the crew and prior selection")
	game.cards[0].inspect_button.pressed.emit()
	await settle()
	check(game.profile_meters[0].value==roundi(g.person("defne").hp),"profile shows live health")
	for resolution in [Vector2i(1280,720),Vector2i(768,1024),Vector2i(540,960)]:
		root.size=resolution
		await settle()
		check(logical_rect(game).encloses(logical_rect(game.profile_sheet)),"profile fits "+str(resolution))
		check(game.profile_details.get_rect().end.y<=game.transfer_button.position.y,"profile text clears transfer button")
		check(not game.profile_card.get_rect().intersects(game.profile_details.get_rect()),"portrait and stats are separate")
	game.profile_arrows[1].pressed.emit()
	check(game.profile_name.text=="Kemal" and game.selected_id=="defne","inspect without reassigning")
	game.profile_arrows[0].pressed.emit()
	check(game.profile_name.text=="Defne" and game.transfer_button.visible,"return to equipped survivor")
	game.transfer_button.pressed.emit()
	await settle()
	check(game.weapon_transfer and game.team_panel.visible and not game.info_panel.visible,"profile opens recipient picker")
	game.team_close.pressed.emit()
	game.select_character("defne")
	game.team_arrow.pressed.emit()
	game.cards[0].inspect_button.pressed.emit()
	game.profile_close.pressed.emit()
	check(game.team_panel.visible and not game.info_panel.visible,"profile returns to the roster")
	game.team_close.pressed.emit()
	check(not game.info_panel.visible and not game.team_panel.visible,"close inspector")
	game.clear_selection()
	game.select_room(11)
	await settle()
	check_layout(game,"540x960 construction")
	check(logical_rect(game.stage)==stage_before and game.room_picker.visible and not game.drawer.visible,"construction keeps shelter fixed")
	game.clear_selection()
	for id in ["can","yusuf","elif","riza"]:
		g.s.team.append(g.make_person(id,200,4))
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"nine-person camp")
	game.team_arrow.pressed.emit()
	await settle()
	check(game.roster.columns==5 and game.cards.size()==9,"nine portraits in landscape")
	for card in game.cards:
		check(logical_rect(game.team_sheet).encloses(logical_rect(card)),"all crew cards fit")
	for resolution in [Vector2i(1280,720),Vector2i(768,1024),Vector2i(540,960)]:
		root.size=resolution
		await settle()
		check(logical_rect(game).encloses(logical_rect(game.team_sheet)),"crew sheet fits "+str(resolution))
		for card in game.cards:
			check(logical_rect(game.team_sheet).encloses(logical_rect(card)),"crew card fits "+str(resolution))
			check(logical_rect(card).encloses(logical_rect(card.inspect_button)) and card.inspect_button.size.y>=44,"inspect fits card")
	game.team_close.pressed.emit()
	g.talk(g.s.team[0],"Acıktım")
	g.quiet_routine_speech()
	check(g.s.team[0].sayT>0,"needs visible at rest")
	g.s.team[1].act="vur"
	g.talk(g.s.team[2],"Dayan Defne!")
	g.quiet_routine_speech()
	check(g.s.team[0].sayT==0 and g.s.team[2].sayT>0,"combat suppresses needs and keeps alerts")
	g.s.team[1].act=""
	g.s.team.resize(5)
	game.clear_selection()
	game.refresh_panel()
	g.s.rooms[3].t="kapiL"
	g.s.rooms[5].t="kapiR"
	for index in [3,5]:
		var side="L" if index==3 else "R"
		var title="Kiler" if index==3 else "Telsiz"
		game.select_room(index)
		await settle()
		check(game.room_picker.heading.text==title and game.station_action.is_visible_in_tree(),title+" exposes fence controls")
		check(logical_rect(game.stage)==stage_before,title+" preserves camera")
		game.station_action.pressed.emit()
		await settle()
		check(game.team_panel.visible,title+" opens guard picker")
		var actor=g.s.team[0]
		game.cards[0].pressed.emit()
		await settle()
		check(actor.job==index,title+" assigns guard")
		actor.x=g.slot(actor)
		actor.y=g.floor_y(index)
		var before=g.s.door[side]
		var materials=g.s.m
		g.update_person(actor,0.1)
		check(g.s.door[side]>before and g.s.m<materials,title+" repairs adjacent fence")
		check(not game.team_panel.visible,"guard assignment closes roster")
	g.send_out("kemal","kamp")
	game.select_room(5)
	await settle()
	check(game.detail.text.contains("Kemal"),"radio shows departing scout")
	game.select_room(-1)
	g.guest_come()
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 visitor")
	check(logical_rect(game.stage)==stage_before,"visitor keeps shelter fixed")
	game.room_picker.options.get_child(0).pressed.emit()
	await settle()
	check(logical_rect(game.stage)==stage_before,"questioning keeps shelter fixed")
	game.room_picker.options.get_child(2).pressed.emit()
	check(g.s.guest.is_empty() and not game.room_picker.visible,"turn away visitor")
	g.gang_come()
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 gang")
	check(logical_rect(game.stage)==stage_before,"gang keeps shelter fixed")
	game.room_picker.options.get_child(-1).pressed.emit()
	check(g.s.gang.is_empty() and not game.room_picker.visible,"refuse tribute")
	check(not g.s.msg.t.contains("soldan") and not g.s.msg.t.contains("sağdan"),"raid direction stays unknown")
	g.s.y=30.0
	g.s.s=30.0
	g.s.m=40.0
	g.s.repair.step=4
	g.arrive()
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 migration")
	root.size=Vector2i(540,1200)
	await settle()
	check_layout(game,"540x1200 tall phone")
	root.size=Vector2i(768,1024)
	await settle()
	check_layout(game,"768x1024 tablet")
	game.get_node("Music").stop()
	game.queue_free()
	await create_timer(0.35).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("Mobile layout checks: ",failures," failures")
	quit(1 if failures else 0)
