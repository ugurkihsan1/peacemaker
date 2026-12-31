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

func check_layout(game, caption:String) -> void:
	var w=game.size.x
	var h=game.size.y
	var stage_rect=game.stage.get_global_rect()
	var panel_rect=game.panel.get_global_rect()
	var header_rect=game.header.get_global_rect()
	check(game.root.size.x<=w+1 and game.root.size.y<=h+1,caption+" — root fits")
	check(stage_rect.end.x<=w+1 and stage_rect.end.y<=h+1 and stage_rect.size.y>=320,caption+" — camp visible")
	check(panel_rect.end.x<=w+1 and panel_rect.end.y<=h+1 and panel_rect.size.y>=260,caption+" — scrolling panel visible")
	check(header_rect.end.x<=w+1,caption+" — HUD fits")
	check(game.panel_body.size.x<=game.panel.size.x+1,caption+" — no horizontal panel overflow")
	print("LAYOUT ",caption," screen=",game.size," camp=",stage_rect.size," panel=",panel_rect.size," header=",header_rect.size)

func _run() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(540,960)
	var g=root.get_node("GameState")
	g.save_path="user://kapidakiler_mobile_test_%d.save" % OS.get_process_id()
	var game=load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	await settle()
	g.new_selection()
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 selection")
	for id in ["defne","kemal","zeynep","ferit","nilgun"]:
		g.toggle_selection(id)
	g.start(g.s.sel.duplicate())
	g.speed=0
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 camp")
	g.s.night=true
	game.update_hud()
	await settle()
	check_layout(game,"540x960 night controls")
	g.s.night=false
	game.update_hud()
	game.select_character("defne")
	await settle()
	check_layout(game,"540x960 tasks")
	var grid=game.panel_body.get_child(-1)
	check(grid is GridContainer and grid.columns==2,"two-column task buttons")
	game.stage.view_transform()
	var room_world=Vector2(g.room_x(2),g.floor_y(2)-45)
	var room_local=game.stage.origin+room_world*game.stage.scale_factor
	check(game.stage.room_at(game.stage.world_point(room_local))==2,"portrait room hit testing")
	for b in grid.get_children():
		check(b.size.y>=66,"touch target: "+b.text.replace("\n"," "))
	game.clear_selection()
	game.select_room(2)
	await settle()
	check_layout(game,"540x960 construction")
	g.guest_come()
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 visitor")
	g.answer_guest(false)
	g.gang_come()
	game.refresh_panel()
	game.update_hud()
	await settle()
	check_layout(game,"540x960 gang")
	g.gang_decision("red")
	g.s.y=30.0
	g.s.s=30.0
	g.s.m=40.0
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
	game.queue_free()
	await settle()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("Mobile layout checks: ",failures," failures")
	quit(1 if failures else 0)
