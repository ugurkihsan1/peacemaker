extends Control
## Native game controller. Simulation lives in GameState; art lives in stage.gd.
const Stage=preload("res://scripts/game/stage.gd")
const CharacterCard=preload("res://scripts/game/character_card.gd")
const INK=Color("#ffeed6")
const DIM=Color("#bcd3cd")
const HOT=Color("#ff7450")
const SUN=Color("#ffc97a")
const PANEL=Color("#123c46")
const BG=Color("#0b2a33")
var g
var stage
var root: VBoxContainer
var header: VBoxContainer
var controls: HBoxContainer
var card_scroll: ScrollContainer
var rendered_mode=""
var time_label: Label
var resource_label: Label
var clock: ProgressBar
var speed_buttons: Dictionary={}
var command_button: Button
var molotov_button: Button
var status: Label
var panel: ScrollContainer
var panel_body: VBoxContainer
var cards: Array=[]
var detail: Label
var help_dialog: AcceptDialog
var restart_dialog: ConfirmationDialog
var selected_id=""
var selected_room=-1
var weapon_transfer=false
var molotov_mode=false
var last_key=""
var refresh_timer=0.0
var save_timer=0.0
var last_message_id=-1

func _ready() -> void:
	g=GameState
	g.load_game()
	build_interface()
	refresh_panel()
	update_hud()
	set_process(true)

func style(bg:Color,radius:int=9) -> StyleBoxFlat:
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(8)
	return s

func make_theme() -> Theme:
	var t=Theme.new()
	t.default_font_size=21
	t.set_color("font_color","Label",INK)
	t.set_color("font_color","Button",INK)
	t.set_color("font_hover_color","Button",INK)
	t.set_color("font_pressed_color","Button",INK)
	t.set_color("font_disabled_color","Button",Color("#82a3a5"))
	t.set_stylebox("normal","Button",style(Color("#1d5560")))
	t.set_stylebox("hover","Button",style(Color("#286b77")))
	t.set_stylebox("pressed","Button",style(Color("#476f73")))
	t.set_stylebox("disabled","Button",style(Color("#20414a")))
	t.set_stylebox("focus","Button",style(Color(1,1,1,0.08)))
	t.set_stylebox("background","ProgressBar",style(Color("#244d56"),4))
	t.set_stylebox("fill","ProgressBar",style(SUN,4))
	return t

func vbox(parent:Node,gap:int=8) -> VBoxContainer:
	var b=VBoxContainer.new()
	b.add_theme_constant_override("separation",gap)
	parent.add_child(b)
	return b

func hbox(parent:Node,gap:int=8) -> HBoxContainer:
	var b=HBoxContainer.new()
	b.add_theme_constant_override("separation",gap)
	b.alignment=BoxContainer.ALIGNMENT_CENTER
	parent.add_child(b)
	return b

func label(parent:Node,value:String,sz:int=16,color:Color=INK) -> Label:
	var l=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",maxi(20,sz))
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func button(parent:Node,value:String,callback:Callable,enabled:bool=true,color:Color=Color("#1d5560")) -> Button:
	var b=Button.new()
	b.text=value
	b.custom_minimum_size.y=66
	if "autowrap_mode" in b:
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.disabled=not enabled
	b.add_theme_stylebox_override("normal",style(color))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func flex_button(parent:Node,value:String,callback:Callable,enabled:bool=true,color:Color=Color("#1d5560")) -> Button:
	var b=button(parent,value,callback,enabled,color)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return b

func build_interface() -> void:
	theme=make_theme()
	var background=ColorRect.new()
	background.color=BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	root=vbox(self,0)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head_bg=PanelContainer.new()
	head_bg.add_theme_stylebox_override("panel",style(BG,0))
	root.add_child(head_bg)
	header=vbox(head_bg,6)
	var top=hbox(header,8)
	time_label=label(top,"",21,SUN)
	time_label.custom_minimum_size.x=160
	clock=ProgressBar.new()
	clock.show_percentage=false
	clock.custom_minimum_size=Vector2(84,10)
	clock.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(clock)
	var resources_row=hbox(header,8)
	resource_label=label(resources_row,"",21)
	resource_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var help_btn=button(resources_row,"?",show_help)
	help_btn.custom_minimum_size=Vector2(66,66)
	help_btn.tooltip_text="Nasıl oynanır?"
	var new_btn=button(resources_row,"Yeni",func():restart_dialog.popup_centered())
	new_btn.custom_minimum_size=Vector2(78,66)
	new_btn.tooltip_text="Yeni oyun"
	controls=hbox(header,6)
	for speed_value in [0.0,1.0,2.0]:
		var caption="Ⅱ" if speed_value==0 else "%dx" % int(speed_value)
		var b=button(controls,caption,func():g.speed=speed_value;update_hud())
		b.custom_minimum_size=Vector2(66,66)
		b.toggle_mode=true
		b.tooltip_text="Duraklat" if speed_value==0 else "Normal hız" if speed_value==1 else "İki kat hız"
		speed_buttons[speed_value]=b
	command_button=flex_button(controls,"İş ver",auto_command)
	molotov_button=flex_button(controls,"Molotof",toggle_molotov)
	stage=Stage.new()
	stage.state=g
	stage.size_flags_vertical=Control.SIZE_EXPAND_FILL
	stage.size_flags_stretch_ratio=1.25
	stage.character_clicked.connect(select_character)
	stage.room_clicked.connect(select_room)
	stage.zombie_clicked.connect(focus_zombie)
	stage.character_dropped.connect(assign_drop)
	stage.side_clicked.connect(use_molotov)
	root.add_child(stage)
	var status_bg=PanelContainer.new()
	status_bg.add_theme_stylebox_override("panel",style(PANEL,0))
	root.add_child(status_bg)
	status=label(status_bg,"",16,SUN)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.custom_minimum_size.y=20
	panel=ScrollContainer.new()
	panel.custom_minimum_size.y=280
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio=1.0
	panel.follow_focus=true
	panel.scroll_deadzone=12
	panel.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	root.add_child(panel)
	var panel_bg=PanelContainer.new()
	panel_bg.add_theme_stylebox_override("panel",style(PANEL,0))
	panel_bg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_child(panel_bg)
	panel_body=vbox(panel_bg,8)
	panel_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	help_dialog=AcceptDialog.new()
	help_dialog.title="Nasıl oynanır?"
	help_dialog.dialog_autowrap=true
	help_dialog.dialog_text="• Beş kişi seçip yola çık. Birine tıkla, işini düğmelerden seç ya da karakteri odaya sürükle.\n• Boştakilere iş ver ve Savunmaya! düğmeleri işleri otomatik dağıtır.\n• Her durakta birkaç gece dayan, sonra göç et. Araç kapasitesi insan ve yük sınırını belirler.\n• Çubuklar: sağlık, tokluk, dinçlik, moral. Acıkan yer, yorulan uyur.\n• Dostlar birbirini korur; anlaşamayanlar kavga edebilir.\n• Zombiler çite zarar verir. Çitin arkasındakiler savaşır. Zombiye tıklayarak hedef seç.\n• Çit onarımı malzeme harcar. Silahlar keşifte bulunur; ses yeni zombi çekebilir."
	help_dialog.get_ok_button().text="Anladım"
	add_child(help_dialog)
	restart_dialog=ConfirmationDialog.new()
	restart_dialog.title="Yeni oyun"
	restart_dialog.dialog_autowrap=true
	restart_dialog.dialog_text="Mevcut yolculuğu bırakıp yeni bir ekip seçmek istiyor musun?"
	restart_dialog.get_ok_button().text="Yeni oyun"
	restart_dialog.confirmed.connect(func():
		g.new_selection()
		clear_selection()
		save_and_refresh())
	add_child(restart_dialog)
	resized.connect(update_safe_area)
	update_safe_area()

func update_safe_area() -> void:
	# Device safe-area dimensions are in physical pixels; convert to logical canvas units.
	var padding=Vector4.ZERO
	if OS.has_feature("mobile"):
		var screen=DisplayServer.get_display_safe_area()
		var pixels=Vector2(DisplayServer.window_get_size())
		if screen.size.x>0 and screen.size.y>0 and pixels.x>0 and pixels.y>0:
			var ratio=size/pixels
			padding=Vector4(maxf(0,screen.position.x)*ratio.x,maxf(0,screen.position.y)*ratio.y,maxf(0,pixels.x-screen.end.x)*ratio.x,maxf(0,pixels.y-screen.end.y)*ratio.y)
	root.offset_left=padding.x
	root.offset_top=padding.y
	root.offset_right=-padding.z
	root.offset_bottom=-padding.w
	if is_instance_valid(panel_body):
		for child in panel_body.get_children():
			if child is GridContainer:
				child.columns=mini(5,maxi(2,int((root.size.x-26)/225.0)))

func show_help() -> void:
	help_dialog.popup_centered_clamped(Vector2i(480,620),0.9)

func clear_selection() -> void:
	selected_id=""
	selected_room=-1
	weapon_transfer=false
	molotov_mode=false

func select_character(id:String) -> void:
	if weapon_transfer and selected_id!="" and selected_id!=id:
		g.give_weapon(selected_id,id)
		weapon_transfer=false
		selected_id=id
	elif selected_room>=0 and (g.s.rooms[selected_room].t!="" or g.s.rooms[selected_room].b!="") and g.s.rooms[selected_room].t!="atolye":
		assign_drop(id,selected_room)
		return
	else:
		weapon_transfer=false
		selected_id="" if selected_id==id else id
		selected_room=-1
	save_and_refresh()

func select_room(i:int) -> void:
	if i<0:
		selected_room=-1
		refresh_panel()
		return
	if selected_id!="" and (g.s.rooms[i].t!="" or g.s.rooms[i].b!=""):
		assign_drop(selected_id,i)
		return
	selected_room=-1 if selected_room==i else i
	refresh_panel()

func assign_drop(id:String,i:int) -> void:
	if i<0:
		selected_id=id
		selected_room=-1
	elif g.s.rooms[i].t=="" and g.s.rooms[i].b=="":
		selected_id=id
		selected_room=i
	elif g.s.rooms[i].t=="atolye":
		g.notify("Atölyede çalışmak gerekmez, etkisi hep açık.")
	else:
		g.assign(id,i)
		clear_selection()
	save_and_refresh()

func focus_zombie(id:int) -> void:
	g.s.focus=id
	clear_selection()
	save_and_refresh()

func auto_command() -> void:
	if g.s.p!="oyun" or not g.s.guest.is_empty() or not g.s.gang.is_empty():
		return
	if g.s.night or g.s.t>g.DAY-16:
		g.auto_defense()
	else:
		g.auto_day()
	clear_selection()
	save_and_refresh()

func toggle_molotov() -> void:
	molotov_mode=not molotov_mode
	update_hud()

func use_molotov(side:String) -> void:
	g.throw_molotov(side)
	molotov_mode=false
	save_and_refresh()

func save_and_refresh() -> void:
	g.save_game()
	refresh_panel()
	update_hud()

func add_card(parent:Node,id:String,mode:String,on:bool,callback:Callable) -> void:
	var b=CharacterCard.new()
	b.model=g
	b.mode=mode
	b.cdata=g.character(id)
	b.record=g.person(id)
	b.portrait=stage.character_texture(id)
	b.active=on
	b.tooltip_text="%s • %s" % [b.cdata.n,b.cdata.j]
	b.add_theme_stylebox_override("normal",style(Color("#092c35")))
	b.add_theme_stylebox_override("hover",style(Color("#1d5560")))
	b.pressed.connect(callback)
	parent.add_child(b)
	cards.append(b)

func card_row(parent:Node) -> HBoxContainer:
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size.y=162
	scroll.scroll_deadzone=12
	scroll.follow_focus=true
	card_scroll=scroll
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	parent.add_child(scroll)
	var row=hbox(scroll,8)
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return row

func action_grid(columns:int=5) -> GridContainer:
	var grid=GridContainer.new()
	grid.columns=mini(columns, maxi(2, int((size.x-26)/225.0)))
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	panel_body.add_child(grid)
	return grid

func action(parent:Node,value:String,cb:Callable,enabled:bool=true) -> Button:
	var b=flex_button(parent,value,cb,enabled)
	b.custom_minimum_size.x=0
	b.custom_minimum_size.y=76
	return b

func make_detail(value:String="") -> Label:
	detail=label(panel_body,value,16,DIM)
	return detail

func panel_key() -> String:
	var s=g.s
	if s.p!="oyun":
		return s.p
	if not s.guest.is_empty():
		return "guest:%s:%s" % [s.guest.id,s.guest.ask]
	if not s.gang.is_empty():
		return "gang"
	var x=g.person(selected_id)
	var rooms=s.rooms.map(func(r):return r.t+":"+r.b)
	var affordability=[]
	if selected_room>=0 and s.rooms[selected_room].t=="" and s.rooms[selected_room].b=="":
		for t in g.data.BUILD:
			affordability.append(g.can_build(selected_room,t))
	return str([s.team.map(func(y):return y.id),rooms,selected_id,selected_room,weapon_transfer,x.get("st",""),x.get("arm",""),affordability])

func refresh_panel() -> void:
	var old_mode=rendered_mode
	var horizontal=card_scroll.scroll_horizontal if is_instance_valid(card_scroll) else 0
	var vertical=panel.scroll_vertical
	card_scroll=null
	for child in panel_body.get_children():
		panel_body.remove_child(child)
		child.queue_free()
	cards.clear()
	detail=null
	var s=g.s
	if s.p=="oyun" and not s.guest.is_empty():
		clear_selection()
		render_guest()
	elif s.p=="oyun" and not s.gang.is_empty():
		clear_selection()
		render_gang()
	elif s.p=="sec":
		render_selection()
	elif s.p=="goc":
		clear_selection()
		render_migration()
	elif s.p=="son":
		clear_selection()
		render_end()
	else:
		if selected_id!="" and g.person(selected_id).is_empty():
			selected_id=""
		render_team()
	rendered_mode=s.p
	if old_mode==rendered_mode and is_instance_valid(card_scroll):
		card_scroll.set_deferred("scroll_horizontal",horizontal)
	if old_mode==rendered_mode and rendered_mode=="goc":
		panel.set_deferred("scroll_vertical",vertical)
	else:
		panel.set_deferred("scroll_vertical",0)
	last_key=panel_key()
	stage.selected_id=selected_id
	stage.selected_room=selected_room
	stage.armed=molotov_mode
	stage.queue_redraw()
	update_detail()

func render_selection() -> void:
	var s=g.s
	var title=label(panel_body,"Beş kişi seç",25)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var row=card_row(panel_body)
	for c in g.data.C:
		var id=c.id
		add_card(row,id,"sec",id in s.sel,func():g.toggle_selection(id);save_and_refresh())
	var d="Kapıyı kime açacağına sen karar verirsin, o insanlarla yola devam edersin."
	if s.look!="":
		var c=g.character(s.look)
		d="%s, %s. İkna %d, hız %d, güç %d. %s" % [c.n,c.j,c.i,c.h,c.g,g.data.TRAIT[c.id]]
		var relationships=[]
		for id in s.sel:
			if id!=c.id and g.rel(id,c.id)!=0:
				relationships.append("%s %s" % [g.person_name(id),"dostu" if g.rel(id,c.id)>0 else "ile geçinemez"])
		if relationships.size()>0:
			d+="\n"+", ".join(relationships)
	label(panel_body,d,15,DIM)
	flex_button(panel_body,"Yola çık" if s.sel.size()==5 else "%d kişi daha seç" % (5-s.sel.size()),func():
		if g.start(s.sel.duplicate()):
			clear_selection()
			save_and_refresh()
			show_help(),s.sel.size()==5,HOT)

func render_team() -> void:
	var s=g.s
	var row=card_row(panel_body)
	for x in s.team:
		var id=x.id
		add_card(row,id,"oyun",selected_id==id,func():select_character(id))
	make_detail()
	if selected_room>=0 and (selected_id=="" or (s.rooms[selected_room].t=="" and s.rooms[selected_room].b=="")):
		var r=s.rooms[selected_room]
		if r.t=="" and r.b=="":
			var i=selected_room
			var grid=action_grid(5)
			for kind in g.data.BUILD:
				var t=kind
				var spec=g.data.ROOM[t]
				var exists=s.rooms.any(func(q):return q.t==t or q.b==t)
				var info="zaten var" if exists else "%d malzeme" % spec.c
				action(grid,"%s\n%s" % [spec.n,info],func():
					g.build(i,t,selected_id)
					clear_selection()
					save_and_refresh(),g.can_build(i,t))
		return
	if selected_id=="":
		return
	var x=g.person(selected_id)
	if not g.free_person(x):
		return
	var grid=action_grid(5)
	var indices=[3,5,0,1,4,2,6,7,8]
	for i in indices:
		var r=s.rooms[i]
		if r.t=="" and r.b=="" or r.t=="atolye":
			continue
		var kind=r.t if r.t!="" else r.b
		var name="Kur: %s" % g.data.ROOM[kind].n if r.b!="" else g.data.ROOM[kind].n
		if kind=="mutfak":
			name="Molotof yap\n5 malzeme"
		var j=i
		action(grid,name,func():
			g.assign(selected_id,j)
			clear_selection()
			save_and_refresh())
	action(grid,"Erzak ara\ndışarı",func():g.send_out(selected_id,"y");clear_selection();save_and_refresh())
	action(grid,"Malz. ara\ndışarı",func():g.send_out(selected_id,"m");clear_selection();save_and_refresh())
	if x.arm!="":
		action(grid,"Kime?" if weapon_transfer else "Silahı ver\n"+g.data.ARM[x.arm].n,func():weapon_transfer=not weapon_transfer;refresh_panel())

func update_detail() -> void:
	if detail==null or not is_instance_valid(detail) or g.s.p!="oyun":
		return
	var s=g.s
	if selected_room>=0 and (selected_id=="" or (s.rooms[selected_room].t=="" and s.rooms[selected_room].b=="")):
		var r=s.rooms[selected_room]
		if r.b!="":
			detail.text="%s kuruluyor, %%%d. Yukarıdan birine dokunup çalıştırabilirsin." % [g.data.ROOM[r.b].n,roundi(r.p*100)]
		elif r.t=="":
			detail.text="Buraya ne kurulsun? Malzemen: %d" % floori(s.m)
		else:
			var here=s.team.filter(func(x):return x.job==selected_room and (x.hold or r.t!="mutfak")).map(func(x):return g.person_name(x.id))
			detail.text="%s — %s. %s" % [g.data.ROOM[r.t].n,g.data.ROOM[r.t].d,"Burada: "+", ".join(here) if here.size()>0 else "Burada kimse yok."]
		return
	var x=g.person(selected_id)
	if not x.is_empty():
		var c=g.character(x.id)
		var friends=[]
		var enemies=[]
		for y in s.team:
			if y.id==x.id:
				continue
			var r=g.rel(x.id,y.id)
			if r>0:
				friends.append(g.person_name(y.id))
			elif r<0:
				enemies.append(g.person_name(y.id))
		var known="" if x.known=="" else " • "+g.data.SECRET[x.known]
		detail.text="%s — güç %d, hız %d, ikna %d. %s%s\nSağlık %d, tokluk %d, dinçlik %d, moral %d. %s%s" % [
			c.n,c.g,c.h,c.i,g.data.TRAIT[g.archetype(x.id)],known,roundi(x.hp),roundi(x.tok),roundi(x.en),roundi(x.mor),
			"Dostu: "+", ".join(friends)+". " if friends.size()>0 else "",
			"Kavgalı: "+", ".join(enemies)+"." if enemies.size()>0 else ""]
		if x.st=="out":
			detail.text+="\nDışarıda. %d saniye sonra döner." % ceili(x.tm)
		elif not g.free_person(x):
			detail.text+="\nKrizde veya kavgada, şu an emir almaz."
		elif x.mor<45 and x.why!="":
			detail.text+="\nÜzgün: "+x.why
	else:
		detail.text="Zaman durdu, acele yok. Birine tıkla ve işini seç. Ya da + işaretli yere dokun ve bir oda kur." if not s.td[0] else "Savunma: zombiler çiti yıkar. Çitin arkasındaki kişiler onları öldürür." if s.night else "%s — %s. %d kişi boşta." % [g.pl().n,g.pl().r,g.idle().size()]

func render_guest() -> void:
	var s=g.s
	var guest=s.guest
	var c=g.character(guest.id)
	var row=hbox(panel_body,14)
	var portrait=TextureRect.new()
	portrait.texture=stage.character_texture(guest.id)
	portrait.custom_minimum_size=Vector2(88,130)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var text=vbox(row,4)
	text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label(text,"%s kapıda" % c.n,25)
	label(text,"%s. İkna %d, hız %d, güç %d. %s" % [c.j,c.i,c.h,c.g,g.data.TRAIT[g.archetype(c.id)]],16,DIM)
	if guest.hurt:
		label(text,"Ağır yaralı ve aç.",16,Color("#ff958c"))
	for x in s.team:
		var r=g.rel(guest.id,x.id)
		if r:
			label(text,"%s: %s (%s)" % ["Dostu" if r>0 else "Geçinemez",g.person_name(x.id),g.why(guest.id,x.id)],15)
	label(text,g.data.SECRET[guest.sec] if guest.ask==2 else "Kaçamak konuştu." if guest.ask else "İzlenim: "+guest.clue+" Yanılabilirsin.",17,SUN)
	if guest.ask==0:
		flex_button(panel_body,"Sorgula — gerçeği öğrenme şansı %%%d; +1 zombi" % roundi(g.ask_odds()*100),func():g.ask_guest();save_and_refresh())
	var buttons=hbox(panel_body)
	flex_button(buttons,"İçeri al",func():g.answer_guest(true);save_and_refresh(),true,Color("#2f7f63"))
	flex_button(buttons,"Dışarıda bırak",func():g.answer_guest(false);save_and_refresh(),true,Color("#7b3437"))

func render_gang() -> void:
	var s=g.s
	var gang=s.gang
	var row=hbox(panel_body,14)
	var portrait=TextureRect.new()
	portrait.texture=stage.texture_for("res://assets/characters/raider.svg")
	portrait.custom_minimum_size=Vector2(76,120)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var content=vbox(row,4)
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label(content,"Çete haraç istiyor",25)
	label(content,"“%d yemek verin, bu gece rahat uyuyun.”\n%d yemeğin var, ekibin %d kişi." % [gang.y,floori(s.y),s.team.size()],17)
	if gang.old!="":
		label(content,"Arkada %s duruyor. Onu kapıda bırakmıştın." % g.person_name(gang.old),16,Color("#ff958c"))
	flex_button(panel_body,"Haracı öde — yemek -%d, moral düşer" % gang.y,func():g.gang_decision("ode");save_and_refresh(),s.y>=gang.y)
	flex_button(panel_body,"Pazarlık et — %%%d şans; tutarsa yemek -%d" % [roundi(g.talk_odds()*100),mini(floori(s.y),floori(gang.y/3.0))],func():g.gang_decision("ikna");save_and_refresh())
	flex_button(panel_body,"Reddet — gece %d kişi %s saldırır" % [gang.n+(1 if gang.old!="" else 0),"soldan" if gang.side=="L" else "sağdan"],func():g.gang_decision("red");save_and_refresh(),true,Color("#7b3437"))

func render_migration() -> void:
	var s=g.s
	var journey=s.g
	var car=g.data.CAR[s.car]
	label(panel_body,"%s atlatıldı" % g.pl().n,25)
	label(panel_body,"%s: %d kişi, %d yük. %d kişi geride kalacak." % [car.n,car.seat,car.load,s.team.size()-journey.come.size()],16,DIM)
	var row=card_row(panel_body)
	for x in s.team:
		var id=x.id
		add_card(row,id,"goc",id in journey.come,func():g.toggle_passenger(id);save_and_refresh())
	if journey.warn!="":
		label(panel_body,journey.warn,16,Color("#ff958c"))
	var loads=vbox(panel_body,6)
	for item in [["y","Yemek"],["s","Su"],["m","Malzeme"]]:
		var k=item[0]
		var l=hbox(loads,5)
		var amount=label(l,"%s %d/%d" % [item[1],journey.l[k],floori(s[k])],20)
		amount.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button(l,"−",func():g.change_load(k,-1);save_and_refresh(),journey.l[k]>0).custom_minimum_size.x=66
		button(l,"+",func():g.change_load(k,1);save_and_refresh(),journey.l[k]<floori(s[k]) and journey.l.y+journey.l.s+journey.l.m<car.load).custom_minimum_size.x=66
	var kept=s.kept.map(func(t):return g.data.ROOM[t].n)
	label(panel_body,"Yük %d/%d%s" % [journey.l.y+journey.l.s+journey.l.m,car.load," • Araçta: "+", ".join(kept) if kept.size()>0 else ""],16,SUN)
	if s.car+1<g.data.CAR.size():
		var next=g.data.CAR[s.car+1]
		flex_button(panel_body,"%s hazırla • %d malzeme • %d kişi, %d yük" % [next.n,next.c,next.seat,next.load],func():g.upgrade_car();save_and_refresh(),s.m>=next.c)
	var ways=vbox(panel_body)
	for way in journey.way:
		var w=way
		flex_button(ways,"%s\n%s" % [g.data.PLACE[w].n,g.data.PLACE[w].r],func():g.migrate(w);save_and_refresh(),true,HOT)

func render_end() -> void:
	var s=g.s
	label(panel_body,"%d. durakta yol bitti" % s.no,28)
	label(panel_body,"%s. %d gece dayandınız. %d düşman etkisiz hale getirildi. Rekor: %d. durak." % [g.pl().n,s.tot,s.kills,g.meta.far],17)
	for item in [["Ölenler",s.dead],["Geride bırakılanlar",s.left],["Kaçanlar",s.gone]]:
		if item[1].size()>0:
			label(panel_body,"%s: %s" % [item[0],", ".join(item[1].map(func(x):return g.person_name(x)))],16)
	label(panel_body,"Verdiğin kararlar",21)
	for h in s.hist.slice(maxi(0,s.hist.size()-30)):
		label(panel_body,"%d. durak: %s" % [h[0],h[1]],15,Color("#ff958c") if h[2] else DIM)
	flex_button(panel_body,"Yeni grupla yola çık",func():g.new_selection();clear_selection();save_and_refresh(),true,HOT)

func update_hud() -> void:
	var s=g.s
	var playing=s.p=="oyun"
	time_label.text="PEACEMAKER" if s.p=="sec" else "Göç" if s.p=="goc" else "Yolculuk bitti" if s.p=="son" else "%s %d/%d%s" % [
		"Gece" if s.night else "Gün",s.day,g.pl().days," · "+g.data.EVT[g.ev()][0] if g.ev()!="sakin" else ""]
	clock.visible=playing
	controls.visible=playing
	resource_label.text="Kapıdakiler" if s.p=="sec" else "%d yemek  ·  %d su  ·  %d malzeme" % [floori(s.y),floori(s.s),floori(s.m)]
	clock.max_value=g.NIGHT if s.night else g.DAY
	clock.value=clock.max_value-s.get("t",0)
	for value in speed_buttons:
		var b=speed_buttons[value]
		b.visible=playing
		b.set_pressed_no_signal(value==g.speed)
	command_button.visible=playing and s.guest.is_empty() and s.gang.is_empty()
	if playing:
		command_button.text="Savunma!" if s.night or s.t>g.DAY-16 else "İş ver (%d)" % g.idle().size()
		command_button.disabled=not s.night and s.t<=g.DAY-16 and g.idle().is_empty()
	molotov_button.visible=playing and s.night and s.get("mol",0)>0 and s.get("mn",0)<2
	if molotov_button.visible:
		molotov_button.text="Tarafa dokun" if molotov_mode else "Molotof (%d)" % mini(s.mol,2-s.mn)
	stage.selected_id=selected_id
	stage.selected_room=selected_room
	stage.armed=molotov_mode
	var message=s.get("msg",{})
	status.text=message.get("t","") if message.size()>0 else ""
	status.add_theme_color_override("font_color",Color("#ff958c") if message.get("bad",false) else SUN)

func _process(delta:float) -> void:
	var s=g.s
	if s.p=="oyun" and s.guest.is_empty() and s.gang.is_empty() and not help_dialog.visible and not restart_dialog.visible and s.td[0]:
		var dt=minf(delta,0.06)*(0.22 if selected_id!="" or selected_room>=0 or stage.dragging else 1.0)
		for i in range(int(g.speed)):
			g.tick(dt)
	stage.queue_redraw()
	refresh_timer+=delta
	save_timer+=delta
	if refresh_timer>=0.2:
		refresh_timer=0.0
		if panel_key()!=last_key:
			refresh_panel()
			g.save_game()
		for b in cards:
			b.queue_redraw()
		update_detail()
		update_hud()
	if save_timer>=4.0:
		save_timer=0.0
		g.save_game()
