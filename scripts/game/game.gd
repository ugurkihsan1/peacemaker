extends Control
## Native game controller. Simulation lives in GameState; art lives in stage.gd.
const Stage=preload("res://scripts/game/stage.gd")
const CharacterCard=preload("res://scripts/game/character_card.gd")
const INK=Color("#eee8da")
const DIM=Color("#c5bfb2")
const HOT=Color("#f0bb61")
const SUN=Color("#f49762")
const PANEL=Color("#223532")
const BG=Color("#101e1c")
const TILE=Color("#2c413b")
const MINT=Color("#d7c7a5")
const TASK_ICONS={
	"garaj":preload("res://assets/hud/truck.svg"),
	"kapiL":preload("res://assets/hud/pantry.svg"),
	"kapiR":preload("res://assets/hud/radio.svg"),
	"yatak":preload("res://assets/hud/bed.svg"),
	"ates":preload("res://assets/hud/flame.svg"),
	"mutfak":preload("res://assets/hud/bottle.svg"),
	"bahce":preload("res://assets/hud/sprout.svg"),
	"su":preload("res://assets/hud/water.svg"),
	"kule":preload("res://assets/hud/tower.svg"),
	"revir":preload("res://assets/hud/medic.svg"),
	"compass":preload("res://assets/hud/compass.svg"),
	"fence":preload("res://assets/hud/defense.svg"),
	"build":preload("res://assets/hud/hammer.svg"),
	"food":preload("res://assets/hud/food.svg"),
	"materials":preload("res://assets/hud/supplies.svg"),
	"medicine":preload("res://assets/hud/medic.svg"),
	"pistol":preload("res://assets/hud/pistol.svg"),
	"memory":preload("res://assets/hud/flame.svg"),
}
const GUIDE=[
	["Ekibini seç","ates","Beş kişilik bir ekip kur. Birine dokunup görev seç veya onu odasına sürükle."],
	["Sığınağı kur","yatak","Boş odaya dokunup bir yapı seç. Odaya önceden birini gönderirsen orada bekler ve inşaata yardım eder."],
	["Yola hazırlan","garage","Keşifle iki parça bul. Garaja bir tamirci gönder. Dört onarım tamamlanınca yola çıkabilirsin."],
	["Gece nöbeti","kule","Çitlerde oda kurmadan da nöbet tutulur. Kiler soldaki, telsiz sağdaki çitin onarımını iki kat hızlandırır."],
	["Savunma","kule","Yalnız silahlı kişiler savaşır. Kule için ateşli silah gerekir. Hedef seçmek için zombiye dokun."],
	["Yorgunluk","yatak","Gece nöbetinde uyuyakalan kişiye dokunarak onu uyandır. Çatışmada enerjisi tükenenler bitkin düşer."],
	["Keşif","radio","Boşalan yerlerin stokları yenilenmez. Tehlikeli yerlerde daha çok eşya bulabilirsin ama yaralanma riski de artar."],
	["Bakım","revir","Bakım menüsünden sargı ve ağrı kesici kullanabilir, tabanca onarabilir ve kaybettiklerini anabilirsin."],
	["İş bölümü","atolye","İş ver ve Savunma görevleri dağıtır. Hız düğmesiyle zamanı hızlandırabilir veya durdurabilirsin."]
]
var g
var stage
var root: VBoxContainer
var header: VBoxContainer
var toolbar: BoxContainer
var mixer=preload("res://scripts/game/game_audio.gd").new()
var fullscreen_buttons: Array[Button]=[]
var intro_fullscreen: Button
var fullscreen_active=false
var prompt: ColorRect
var prompt_title: Label
var prompt_message: Label
var prompt_cancel: Button
var prompt_accept: Button
var fullscreen_attempt=0
var sound_panel: PanelContainer
var sound_sliders={}
var roster: GridContainer
var status_bg: PanelContainer
var head_bg: PanelContainer
var rendered_mode=""
var time_label: Label
var phase_icon: TextureRect
const DAY_ICON=preload("res://assets/hud/day.svg")
const NIGHT_ICON=preload("res://assets/hud/night.svg")
const WORK_ICON=preload("res://assets/hud/work.svg")
const DEFENSE_ICON=preload("res://assets/hud/defense.svg")
var resource_labels: Array[Label]=[]
var clock: ProgressBar
var speed_buttons: Array[Button]=[]
var command_button: Button
var molotov_button: Button
var status: Label
var panel_slot: Control
var drawer: VBoxContainer
var drawer_button: Button
var quick_actions: HBoxContainer
var destinations: Button
var scouting: Button
var caring: Button
var team_panel: ColorRect
var team_sheet: Panel
var team_title: Label
var team_close: Button
var team_arrow: Button
var info_panel: ColorRect
var profile_sheet: Panel
var profile_card: Panel
var profile_title: Label
var profile_task: Label
var profile_trait: Label
var profile_details: VBoxContainer
var profile_close: Button
var profile_arrows: Array[Button]=[]
var profile_skills: Array[Label]=[]
var profile_meters: Array[ProgressBar]=[]
var profile_face: TextureRect
var profile_name: Label
var profile_job: Label
var profile_stats: Array[Label]=[]
var team_info: Label
var transfer_button: Button
var team_motion: Tween
var viewed_id=""
var expanded=false
var task_page="main"
var opening_tasks=false
const ROOM_COLORS={"yatak":Color("#e4bd8d"),"mutfak":Color("#eea06f"),"su":Color("#93c6cd"),"bahce":Color("#abc589"),"revir":Color("#e7cbb3"),"kule":Color("#c6bd9b"),"atolye":Color("#e2b360"),"ates":Color("#ed986f")}
var panel: ScrollContainer
var panel_body: VBoxContainer
var cards: Array=[]
var station_action: Button
var summary_people: Label
var camp_mark: TextureRect
var garage_button: Button
var repair_route: Control
var detail: Label
var help_dialog=preload("res://scripts/game/room_picker.gd").new()
var main_menu: Control
var menu_list: VBoxContainer
var continue_button: Button
var start_button: Button
var settings_button: Button
var save_caption: Label
var keep_previous=false
var selected_id=""
var selected_room=-1
var room_picker=preload("res://scripts/game/room_picker.gd").new()
var choosing_worker=false
var weapon_transfer=false
var molotov_mode=false
var last_key=""
var refresh_timer=0.0
var save_timer=0.0
var last_message_id=-1
var message_timer=0.0
var standalone=false

func _ready() -> void:
	add_child(mixer)
	mixer.setup($Music)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	if OS.has_feature("web"):
		standalone=JavaScriptBridge.eval("window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true",true)==true
		if standalone:
			request_landscape()
	g=GameState
	var loaded=g.load_game()
	build_interface()
	show_main_menu(loaded)
	set_process(true)

func add_fullscreen_button(parent:Node, inset:int=0) -> Button:
	var labeled=parent==main_menu
	var width=210 if labeled else 60 if inset else 52
	var item=bar_button(parent,"",width,toggle_fullscreen)
	if inset:
		item.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		item.offset_left=-inset-width
		item.offset_right=-inset
		item.offset_top=16
		item.offset_bottom=76
		item.add_theme_stylebox_override("normal",style(Color("#172823"),2))
	fullscreen_buttons.append(item)
	return item

func toggle_fullscreen() -> void:
	fullscreen_attempt+=1
	if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		return
	var browser=JavaScriptBridge.get_interface("window")
	if browser.matchMedia("(display-mode: standalone)").matches or browser.navigator.standalone or browser.matchMedia("(display-mode: fullscreen)").matches:
		show_fullscreen_help("Oyun zaten tarayıcı sekmeleri olmadan açık.")
		return
	if browser.document.fullscreenEnabled:
		var attempt=fullscreen_attempt
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		await get_tree().create_timer(1.2).timeout
		if attempt!=fullscreen_attempt or browser.document.fullscreenElement:
			return
	var agent=String(browser.navigator.userAgent)
	var apple="iPhone" in agent or "iPad" in agent or "iPod" in agent or ("Macintosh" in agent and browser.navigator.maxTouchPoints>1)
	if apple:
		show_fullscreen_help("Bu sekme tam ekrana geçemedi.\n\n1. Oyunu Safari’de aç.\n2. Paylaş menüsünden “Ana Ekrana Ekle”yi seç.\n3. Varsa “Web Uygulaması Olarak Aç”ı etkinleştir ve Ekle’ye dokun.\n4. Oyunu ana ekrandaki simgesinden aç.")
	elif "Android" in agent:
		show_fullscreen_help("Bu sekme tam ekrana geçemedi.\n\nOyunu doğrudan Chrome’da açıp tekrar dene. Sekmesiz oynamak için Chrome menüsünden “Ana ekrana ekle” veya “Uygulamayı yükle”yi seçip oyunu simgesinden aç.")
	else:
		show_fullscreen_help("Bu pencere tam ekrana geçemedi. Bağlantıyı doğrudan tarayıcıda açıp tekrar dene.")

func show_fullscreen_help(message:String) -> void:
	show_prompt("Tam ekran",message)

func sync_fullscreen() -> void:
	fullscreen_active=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	if fullscreen_active:
		fullscreen_attempt+=1
	for item in fullscreen_buttons:
		item.icon=preload("res://assets/hud/windowed.svg") if fullscreen_active else preload("res://assets/hud/fullscreen.svg")
		item.tooltip_text="Tam ekrandan çık" if fullscreen_active else "Tam ekran"
		item.accessibility_name=item.tooltip_text
		if item.get_parent()==main_menu:
			item.text=item.tooltip_text

func build_main_menu() -> void:
	main_menu=Control.new()
	add_child(main_menu)
	main_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu.draw.connect(func(): Stage.draw_poster(main_menu,true))
	menu_list=vbox(main_menu,11)
	continue_button=menu_action("Devam Et",enter_game)
	start_button=menu_action("Yeni Oyun",request_new_game)
	settings_button=menu_action("Ayarlar",toggle_sound)
	menu_action("Nasıl Oynanır?",show_help)
	save_caption=label(menu_list,"",18,INK)
	save_caption.autowrap_mode=TextServer.AUTOWRAP_OFF
	save_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var backing=style(Color("#142321ed"),0)
	backing.set_content_margin_all(6)
	save_caption.add_theme_stylebox_override("normal",backing)
	main_menu.resized.connect(layout_menu)
	if not fullscreen_buttons.is_empty():
		add_fullscreen_button(main_menu,16)
		intro_fullscreen=add_fullscreen_button(stage,16)
		sync_fullscreen()

func menu_action(caption:String,callback:Callable) -> Button:
	var item=button(menu_list,caption,callback)
	item.autowrap_mode=TextServer.AUTOWRAP_OFF
	item.add_theme_font_override("font",theme.get_font("font","Title"))
	item.add_theme_font_size_override("font_size",31)
	item.alignment=HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed","disabled"]:
		var fill=Color("#213732") if state!="disabled" else Color("#26322fae")
		var box=style(fill.lightened(0.08) if state=="hover" else fill,16)
		box.border_width_bottom=1 if state=="pressed" else 5
		box.border_color=Color("#101f1c")
		item.add_theme_stylebox_override(state,box)
	var focus=style(HOT,16)
	focus.border_width_bottom=5
	focus.border_color=Color("#a45532")
	item.add_theme_stylebox_override("focus",focus)
	for key in ["font_focus_color","font_hover_pressed_color","font_pressed_color"]:
		item.add_theme_color_override(key,BG)
	item.add_theme_color_override("font_disabled_color",Color("#9ba59b"))
	return item

func layout_menu() -> void:
	main_menu.queue_redraw()
	var bounds=root.get_rect()
	var portrait=size.y>size.x
	var width=clampf(size.x*0.29,318,430)
	for item in menu_list.get_children():
		if item is Button:
			item.custom_minimum_size.y=clampf(size.y*0.112,64,86)
	menu_list.size=Vector2(width,0)
	var x=(size.x-width)/2 if portrait else size.x*0.068
	var y=size.y*(0.235 if portrait else 0.39)
	menu_list.position=Vector2(maxf(bounds.position.x+8,x),minf(y,bounds.end.y-menu_list.size.y-12))

func show_main_menu(loaded:bool) -> void:
	sound_panel.hide()
	root.hide()
	room_picker.hide()
	main_menu.show()
	var available=loaded and (g.s.p in ["oyun","goc"] or (g.s.p=="sec" and not g.s.sel.is_empty()))
	continue_button.disabled=not available
	save_caption.visible=available
	if available:
		save_caption.text="Ekip seçimi" if g.s.p=="sec" else "%s   ·   %s" % [g.pl().n,"Yola çıkış" if g.s.p=="goc" else ("%d. gece" if g.s.night else "%d. gün") % g.s.day]
	layout_menu()
	(continue_button if available else start_button).grab_focus()

func return_to_menu() -> void:
	var loaded=g.load_game() if keep_previous else g.save_game()
	if not loaded:
		OS.alert("Kayıt dosyasına erişilemedi. Ana menüye dönülemedi.","Kayıt hatası")
		return
	keep_previous=false
	clear_selection()
	close_team()
	show_main_menu(loaded)

func request_new_game() -> void:
	if continue_button.disabled:
		start_new_game()
	else:
		show_prompt("Yeni oyun","Yeni ekiple sığınağa girdiğinde mevcut kaydın değişecek. Ekip seçimine geçilsin mi?",true)

func start_new_game() -> void:
	keep_previous=not continue_button.disabled
	g.new_selection()
	enter_game()

func enter_game() -> void:
	main_menu.hide()
	root.show()
	clear_selection()
	save_timer=0.0
	message_timer=0.0
	refresh_panel()
	update_hud()
	stage.queue_redraw()

func save_progress() -> void:
	if keep_previous and g.s.p=="sec":
		return
	keep_previous=false
	g.save_game()

func style(bg:Color,radius:int=9) -> StyleBoxFlat:
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(radius)
	if radius>0 and bg.a>0.9:
		s.border_width_top=1
		s.border_width_bottom=1
		s.border_color=bg.lightened(0.09)
		s.shadow_color=Color(0,0,0,0.23)
		s.shadow_size=0
		s.shadow_offset=Vector2(0,1)
	s.set_content_margin_all(8)
	return s

func make_theme() -> Theme:
	var t=Theme.new()
	t.default_font_size=20
	t.default_font=preload("res://assets/fonts/Barlow-Medium.ttf")
	var bold=preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	t.set_font("font","Title",bold)
	t.set_color("font_color","Label",INK)
	t.set_color("font_color","Button",INK)
	t.set_color("font_hover_color","Button",INK)
	t.set_color("font_pressed_color","Button",INK)
	t.set_color("font_disabled_color","Button",Color("#aeafa0"))
	t.set_stylebox("normal","Button",style(Color("#34332e")))
	t.set_stylebox("hover","Button",style(Color("#48463e")))
	t.set_stylebox("pressed","Button",style(Color("#51473a")))
	t.set_stylebox("disabled","Button",style(Color("#242420")))
	var focus=style(Color.TRANSPARENT,12)
	focus.set_border_width_all(2)
	focus.border_color=MINT
	t.set_stylebox("focus","Button",focus)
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
	l.add_theme_font_size_override("font_size",maxi(19,sz))
	l.add_theme_constant_override("line_spacing",3)
	if sz>=23:
		l.add_theme_font_override("font",theme.get_font("font","Title"))
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func touch_feedback(item:Button) -> void:
	item.button_down.connect(animate_touch.bind(item,true))
	item.button_up.connect(animate_touch.bind(item,false))

func animate_touch(item:Button,down:bool) -> void:
	var previous=item.get_meta("press_tween") if item.has_meta("press_tween") else null
	if previous:
		previous.kill()
	item.pivot_offset=item.size/2
	var motion=item.create_tween()
	item.set_meta("press_tween",motion)
	motion.tween_property(item,"scale",Vector2.ONE*(0.94 if down else 1.0),0.065 if down else 0.16).set_trans(Tween.TRANS_QUAD if down else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func button(parent:Node,value:String,callback:Callable,enabled:bool=true,color:Color=Color("#34332e")) -> Button:
	var b=Button.new()
	b.text=value
	b.custom_minimum_size.y=66
	if "autowrap_mode" in b:
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.disabled=not enabled
	var normal=style(color,14)
	normal.border_width_bottom=5
	normal.border_color=color.darkened(0.36)
	b.add_theme_stylebox_override("normal",normal)
	if color==HOT:
		b.add_theme_stylebox_override("hover",style(HOT.lightened(0.12),12))
		b.add_theme_stylebox_override("pressed",style(HOT.darkened(0.1),12))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			b.add_theme_color_override(state,BG)
		b.add_theme_font_override("font",theme.get_font("font","Title"))
	touch_feedback(b)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func flex_button(parent:Node,value:String,callback:Callable,enabled:bool=true,color:Color=Color("#34332e")) -> Button:
	var b=button(parent,value,callback,enabled,color)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return b

func hud_button(parent: Node, caption: String, width: int, callback: Callable) -> Button:
	var control=button(parent,caption,callback)
	control.custom_minimum_size=Vector2(width,54)
	control.add_theme_font_size_override("font_size",19)
	return control

func select_speed(value:int) -> void:
	g.speed=value
	update_hud()

func bar_button(parent:Node,caption:String,width:int,callback:Callable,icon:Texture2D=null,primary:bool=false) -> Button:
	var b=hud_button(parent,caption,width,callback)
	b.icon=icon
	b.autowrap_mode=TextServer.AUTOWRAP_OFF
	b.add_theme_constant_override("h_separation",6)
	b.add_theme_font_size_override("font_size",21 if primary else 19)
	if primary:
		b.add_theme_font_override("font",theme.get_font("font","Title"))
	for state in ["normal","hover","pressed","disabled","focus"]:
		var fill=Color("#f0bb61") if primary else Color.TRANSPARENT
		if state=="hover":
			fill=Color("#f0e7d3") if primary else TILE
		elif state=="pressed":
			fill=Color("#c6b797") if primary else Color("#45423b")
		elif state=="disabled":
			fill=TILE
		var box=style(fill,7)
		if primary:
			box.border_width_left=4
			box.border_color=Color("#bb5439")
		box.set_content_margin_all(4)
		box.expand_margin_top=-4
		box.expand_margin_bottom=-4
		if primary:
			box.content_margin_left=13
			box.content_margin_right=10
		if state=="focus":
			box.bg_color=Color.TRANSPARENT
			box.set_border_width_all(1)
			box.border_color=MINT
		b.add_theme_stylebox_override(state,box)
		var key="font_color" if state=="normal" else "font_"+state+"_color"
		b.add_theme_color_override(key,BG if primary and state!="disabled" else DIM)
	return b

func task_button(caption:String,page:String,icon:Texture2D,primary:bool) -> Button:
	var b=bar_button(quick_actions,"",0,toggle_tasks.bind(page),null,primary)
	b.toggle_mode=true
	b.accessibility_name=caption
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=56
	var group=hbox(b,10)
	group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var image=TextureRect.new()
	image.texture=icon
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	group.add_child(image)
	var title=label(group,caption,22,INK)
	title.autowrap_mode=TextServer.AUTOWRAP_OFF
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font",theme.get_font("font","Title"))
	for state in ["normal","hover","pressed","hover_pressed"]:
		var color=Color("#725033") if state.ends_with("pressed") else Color("#263f39")
		if state=="hover":
			color=color.lightened(0.08)
		var box=style(color,3)
		box.set_expand_margin_all(-4)
		if state.ends_with("pressed"):
			box.border_width_bottom=4
			box.border_color=SUN
		b.add_theme_stylebox_override(state,box)
	return b

func build_interface() -> void:
	theme=make_theme()
	var background=ColorRect.new()
	background.color=BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	root=vbox(self,0)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head_bg=PanelContainer.new()
	var head_style=style(BG,0)
	head_style.set_content_margin_all(0)
	head_bg.add_theme_stylebox_override("panel",head_style)
	root.add_child(head_bg)
	header=vbox(head_bg,0)
	toolbar=BoxContainer.new()
	toolbar.add_theme_constant_override("separation",0)
	header.add_child(toolbar)
	var stats=hbox(toolbar,8)
	stats.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stats.custom_minimum_size.y=36
	var inset=Control.new()
	inset.custom_minimum_size.x=8
	stats.add_child(inset)
	phase_icon=TextureRect.new()
	phase_icon.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	stats.add_child(phase_icon)
	time_label=label(stats,"",23,INK)
	time_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	time_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	time_label.clip_text=true
	time_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	time_label.add_theme_font_override("font",theme.get_font("font","Title"))
	time_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var names=["Yemek","Su","Malzeme"]
	var icons=[preload("res://assets/hud/food.svg"),preload("res://assets/hud/water.svg"),preload("res://assets/hud/supplies.svg")]
	for i in range(3):
		var group=hbox(stats,6)
		group.custom_minimum_size.x=72
		var icon=TextureRect.new()
		icon.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		icon.texture=icons[i]
		icon.tooltip_text=names[i]
		icon.mouse_filter=Control.MOUSE_FILTER_PASS
		group.add_child(icon)
		var stat=label(group,"",23,INK)
		stat.custom_minimum_size.x=36
		stat.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var digits=FontVariation.new()
		digits.base_font=theme.get_font("font","Title")
		digits.opentype_features={TextServerManager.get_primary_interface().name_to_tag("tnum"):1}
		stat.add_theme_font_override("font",digits)
		stat.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		stat.autowrap_mode=TextServer.AUTOWRAP_OFF
		stat.tooltip_text=names[i]
		stat.mouse_filter=Control.MOUSE_FILTER_PASS
		resource_labels.append(stat)
	var controls=hbox(toolbar,6)
	controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	command_button=bar_button(controls,"İş ver",144,auto_command,WORK_ICON,true)
	molotov_button=bar_button(controls,"Molotof",134,toggle_molotov)
	var spacer=Control.new()
	spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)
	if OS.has_feature("web"):
		add_fullscreen_button(controls)
	var new_btn=bar_button(controls,"Menü",74,return_to_menu)
	new_btn.tooltip_text="Ana menü"
	clock=ProgressBar.new()
	clock.show_percentage=false
	clock.custom_minimum_size.y=3
	for part in ["background","fill"]:
		var track=style(Color("#bd583c") if part=="fill" else TILE,0)
		track.set_content_margin_all(0)
		clock.add_theme_stylebox_override(part,track)
	header.add_child(clock)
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
	build_speed_controls()
	status_bg=PanelContainer.new()
	var status_style=style(PANEL,0)
	status_style.set_content_margin_all(4)
	status_bg.add_theme_stylebox_override("panel",status_style)
	stage.add_child(status_bg)
	status_bg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	status_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status=label(status_bg,"",16,SUN)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.custom_minimum_size.y=20
	panel=ScrollContainer.new()
	panel.custom_minimum_size.y=0
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio=1.0
	panel.follow_focus=true
	panel.scroll_deadzone=12
	panel.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	panel_slot=Control.new()
	panel_slot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(panel_slot)
	drawer=vbox(panel_slot,0)
	drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drawer_button=hud_button(drawer,"",0,toggle_drawer)
	quick_actions=hbox(drawer,0)
	quick_actions.custom_minimum_size.y=56
	destinations=task_button("Odaya gönder","rooms",preload("res://assets/hud/room.svg"),true)
	scouting=task_button("Keşif","scout",preload("res://assets/hud/compass.svg"),false)
	caring=task_button("Bakım","care",preload("res://assets/hud/medic.svg"),false)
	drawer.add_child(panel)
	build_team_panel()
	close_team()
	var panel_bg=PanelContainer.new()
	var panel_style=style(Color("#213530"),0)
	panel_style.border_width_top=1
	panel_style.border_color=Color("#4e4a40")
	panel_style.content_margin_left=16
	panel_style.content_margin_right=16
	panel_style.content_margin_bottom=8
	panel_bg.add_theme_stylebox_override("panel",panel_style)
	panel_bg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	panel_bg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_child(panel_bg)
	panel_body=vbox(panel_bg,10)
	panel_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel_body.minimum_size_changed.connect(fit_drawer)
	root.resized.connect(fit_drawer)
	add_child(room_picker)
	room_picker.dismissed.connect(dismiss_room)
	touch_feedback(room_picker.close)
	build_main_menu()
	add_child(help_dialog)
	help_dialog.dismissed.connect(help_dialog.hide)
	touch_feedback(help_dialog.close)
	build_sound_panel()
	build_prompt()
	get_viewport().size_changed.connect(fit_display)
	fit_display()

func build_prompt() -> void:
	prompt=ColorRect.new()
	prompt.color=Color("#091210d9")
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center=CenterContainer.new()
	prompt.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var plate=PanelContainer.new()
	var skin=style(PANEL,16)
	skin.set_content_margin_all(24)
	plate.add_theme_stylebox_override("panel",skin)
	plate.custom_minimum_size.x=650
	center.add_child(plate)
	var body=vbox(plate,18)
	prompt_title=label(body,"",30)
	prompt_message=label(body,"",22)
	var actions=hbox(body,12)
	prompt_cancel=flex_button(actions,"Vazgeç",prompt.hide)
	prompt_accept=flex_button(actions,"Tamam",accept_prompt,true,HOT)
	prompt.hide()

func show_prompt(title:String,message:String,restart:bool=false) -> void:
	prompt_title.text=title
	prompt_message.text=message
	prompt_cancel.visible=restart
	prompt_accept.text="Yeni oyun" if restart else "Tamam"
	prompt.show()
	if restart:
		prompt_cancel.grab_focus()
	else:
		prompt_accept.grab_focus()

func accept_prompt() -> void:
	prompt.hide()
	if prompt_cancel.visible:
		start_new_game()


func build_sound_panel() -> void:
	sound_panel=PanelContainer.new()
	add_child(sound_panel)
	var skin=style(PANEL,22)
	skin.set_content_margin_all(16)
	skin.shadow_size=18
	sound_panel.add_theme_stylebox_override("panel",skin)
	var body=vbox(sound_panel,6)
	var heading=hbox(body)
	var title=label(heading,"Ses ayarları",28,HOT)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hud_button(heading,"×",60,toggle_sound).add_theme_font_size_override("font_size",32)
	var captions={"master":"Genel","music":"Müzik","effects":"Efektler"}
	for key in captions:
		var row=hbox(body)
		var caption=label(row,captions[key],19)
		caption.custom_minimum_size.x=84
		caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var slider=HSlider.new()
		slider.custom_minimum_size=Vector2(260,58)
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slider.value=mixer.levels[key]
		slider.accessibility_name=captions[key]
		slider.add_theme_stylebox_override("slider",style(BG,5))
		slider.add_theme_stylebox_override("grabber_area",style(SUN,5))
		slider.add_theme_stylebox_override("grabber_area_highlight",style(SUN,5))
		row.add_child(slider)
		sound_sliders[key]=slider
		var amount=label(row,"%%%d" % slider.value,19)
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		amount.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		amount.custom_minimum_size.x=64
		slider.value_changed.connect(func(value):
			amount.text="%%%d" % value
			mixer.levels[key]=int(value)
			mixer.apply_levels()
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				mixer.save_levels())
		slider.drag_ended.connect(func(changed):
			if changed:
				mixer.save_levels())
	sound_panel.hide()
	sound_panel.visibility_changed.connect(func():
		if main_menu.visible:
			menu_list.visible=not sound_panel.visible
			if menu_list.visible:
				settings_button.grab_focus()
			else:
				sound_sliders.master.grab_focus())
func toggle_sound() -> void:
	sound_panel.visible=not sound_panel.visible
	if sound_panel.visible:
		sound_panel.modulate.a=0.0
		await get_tree().process_frame
		if not sound_panel.visible:
			return
		sound_panel.reset_size()
		sound_panel.modulate.a=1.0
		sound_panel.pivot_offset=sound_panel.size/2
		sound_panel.create_tween().tween_property(sound_panel,"scale",Vector2.ONE,0.18).from(Vector2.ONE*0.92).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sound_panel.position=(size-sound_panel.size)/2

func _input(event: InputEvent) -> void:
	if not is_instance_valid(sound_panel):
		return
	if prompt.visible and event.is_action_pressed("ui_cancel"):
		prompt.hide()
		get_viewport().set_input_as_handled()
		return
	if info_panel.visible and event.is_action_pressed("ui_cancel"):
		return_to_crew()
		get_viewport().set_input_as_handled()
		return
	if team_panel.visible and event.is_action_pressed("ui_cancel"):
		toggle_team()
		get_viewport().set_input_as_handled()
		return
	if help_dialog.visible and event.is_action_pressed("ui_cancel"):
		help_dialog.hide()
		get_viewport().set_input_as_handled()
		return
	if room_picker.visible and not room_picker.decision and event.is_action_pressed("ui_cancel"):
		dismiss_room()
		get_viewport().set_input_as_handled()
		return
	if not sound_panel.visible:
		if not main_menu.visible and event.is_action_pressed("ui_cancel") and not prompt.visible and not help_dialog.visible:
			return_to_menu()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		sound_panel.hide()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if not sound_panel.get_rect().has_point(get_global_transform().affine_inverse()*event.position):
			sound_panel.hide()
			get_viewport().set_input_as_handled()

func fit_display() -> void:
	var viewport_size=get_viewport_rect().size
	if viewport_size.x<=0 or viewport_size.y<=0:
		return
	var sideways=standalone and viewport_size.y>viewport_size.x
	var extent=Vector2(viewport_size.y,viewport_size.x) if sideways else viewport_size
	var reference=Vector2(540,960) if extent.y>extent.x else Vector2(1280,720)
	var zoom=minf(extent.x/reference.x,extent.y/reference.y)
	rotation=PI/2 if sideways else 0.0
	scale=Vector2.ONE*zoom
	size=extent/zoom
	position=Vector2(viewport_size.x,0) if sideways else Vector2.ZERO
	var padding=Vector4.ZERO
	if OS.has_feature("mobile"):
		var screen=DisplayServer.get_display_safe_area()
		var pixels=Vector2(DisplayServer.window_get_size())
		if screen.has_area() and pixels.x>0 and pixels.y>0:
			var ratio=viewport_size/pixels/zoom
			var first=Vector2(screen.position).max(Vector2.ZERO)*ratio
			var last=(pixels-Vector2(screen.end)).max(Vector2.ZERO)*ratio
			padding=Vector4(first.y,last.x,last.y,first.x) if sideways else Vector4(first.x,first.y,last.x,last.y)
	root.offset_left=padding.x
	root.offset_top=padding.y
	root.offset_right=-padding.z
	root.offset_bottom=-padding.w
	layout_menu()
	toolbar.vertical=root.size.x<1100
	time_label.add_theme_font_size_override("font_size",19 if root.size.x<620 else 23)
	if g.s.p=="sec" and is_instance_valid(roster):
		roster.columns=selection_columns()
		panel_slot.custom_minimum_size.y=selection_height()
	if is_instance_valid(camp_mark):
		update_hud()
	if sound_panel.visible:
		sound_panel.position=(size-sound_panel.size)/2

func selection_columns() -> int:
	return 5 if root.size.x>=1100 else 4 if root.size.x>=880 else 2

func selection_height() -> float:
	if selection_columns()>=4:
		return 426 if selection_columns()==5 else 536
	return clampf(roundf(root.size.y*0.79),750,812)

func request_landscape() -> void:
	JavaScriptBridge.eval("""
		(() => {
			const viewport = document.querySelector('meta[name="viewport"]');
			if (viewport && !viewport.content.includes('viewport-fit')) {
				viewport.content += ', viewport-fit=cover';
			}
			const orientation = window.screen.orientation;
			if (!orientation?.lock || !navigator.maxTouchPoints) return;
			const lock = () => orientation.lock('landscape').catch(() => {});
			lock();
			document.addEventListener('fullscreenchange', () => {
				if (document.fullscreenElement) lock();
			});
		})();
	""",true)

func show_help(page:int=0) -> void:
	help_dialog.reset()
	var entry=GUIDE[page]
	var last=page==GUIDE.size()-1
	var advance=help_dialog.hide if last else show_help.bind(page+1)
	help_dialog.action=button(help_dialog.plate,"Anladım" if last else "Devam",advance,true,HOT)
	help_dialog.action.add_theme_font_size_override("font_size",26)
	var in_camp=page==0 and g.s.p=="oyun"
	var heading=g.pl().n if in_camp else entry[0]
	help_dialog.present("%d / %d    %s" % [page+1,GUIDE.size(),heading],room_art(entry[1]),true)
	help_dialog.detail.text=g.pl().r if in_camp else entry[2]

func clear_selection() -> void:
	task_page="main"
	opening_tasks=false
	choosing_worker=false
	selected_id=""
	selected_room=-1
	weapon_transfer=false
	molotov_mode=false

func select_character(id:String) -> void:
	if info_panel.visible:
		close_team()
	if not weapon_transfer and g.person(id).get("st","")=="doze":
		g.wake_guard(id)
		clear_selection()
		save_and_refresh()
		return
	if weapon_transfer and selected_id!="" and selected_id!=id:
		if not g.give_weapon(selected_id,id):
			return
		weapon_transfer=false
		selected_id=id
	elif selected_room>=0 and g.s.rooms[selected_room].t!="atolye":
		close_team()
		assign_drop(id,selected_room)
		return
	else:
		weapon_transfer=false
		selected_id="" if selected_id==id else id
		selected_room=-1
	save_and_refresh()

func select_room(i:int) -> void:
	if weapon_transfer:
		clear_selection()
		refresh_panel()
		return
	if info_panel.visible:
		close_team()
	if i<0:
		clear_selection()
		refresh_panel()
		return
	if g.road_ready() and i==g.GARAGE:
		selected_id=""
	if selected_id!="":
		assign_drop(selected_id,i)
		return
	selected_room=-1 if selected_room==i else i
	refresh_panel()

func assign_drop(id:String,i:int) -> void:
	if i<0:
		selected_id=id
		selected_room=-1
	elif g.s.rooms[i].t=="atolye":
		g.notify("Atölye zaten çalışıyor.")
	else:
		var sent=g.assign(id,i)
		clear_selection()
		# Offer the build menu right after sending someone to an empty room.
		if sent and not g.s.night and g.empty_room(i) and g.build_options(i).any(func(kind):return g.can_build(i,kind)):
			selected_room=i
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
	save_progress()
	refresh_panel()
	update_hud()

func add_card(parent:Node,id:String,mode:String,on:bool,callback:Callable) -> void:
	var b=CharacterCard.new()
	b.model=g
	b.mode=mode
	b.cdata=g.character(id)
	b.record=g.person(id)
	b.portrait=stage.portrait_for(id)
	b.active=on
	if mode=="oyun":
		b.transferring=weapon_transfer
		b.weapon_pressed.connect(select_weapon)
		b.inspect_pressed.connect(inspect_survivor)
	b.tooltip_text="%s • %s" % [b.cdata.n,b.cdata.j]
	b.compact=mode=="oyun" or (mode=="goc" and g.s.team.size()>5)
	var tile=style((Color("#f6d28e") if on else Color("#d8ceb2")) if mode=="sec" else (Color("#524633") if on else PANEL),13)
	tile.set_border_width_all(1)
	tile.border_width_left=4 if on else 1
	tile.border_color=Color("#bc4527") if on else Color("#938c74") if mode=="sec" else Color("#52645b")
	b.add_theme_stylebox_override("normal",tile)
	var hover=tile.duplicate()
	hover.bg_color=tile.bg_color.lightened(0.07)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",hover)
	touch_feedback(b)
	b.pressed.connect(callback)
	parent.add_child(b)
	cards.append(b)

func card_grid(count:int) -> GridContainer:
	roster=GridContainer.new()
	roster.columns=selection_columns() if g.s.p=="sec" else clampi(count if count<=5 else ceili(count/2.0),1,5)
	var gap=3 if g.s.p=="goc" else 10
	roster.add_theme_constant_override("h_separation",gap)
	roster.add_theme_constant_override("v_separation",gap)
	if g.s.p=="oyun":
		team_sheet.add_child(roster)
	else:
		panel_body.add_child(roster)
	return roster

func task_choice(art:Texture2D,title:String,subtitle:String,color:Color,command:Callable,enabled:bool=true) -> void:
	var item=Button.new()
	item.disabled=not enabled
	room_picker.add_choice(item,art,title,subtitle,color)
	touch_feedback(item)
	item.pressed.connect(complete_task.bind(command))

func complete_task(command:Callable) -> void:
	if command.call():
		clear_selection()
	save_and_refresh()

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
		for t in g.build_options(selected_room):
			affordability.append(g.can_build(selected_room,t))
	return str([g.next_part(),g.part_scout() if g.garage_active() else false,g.road_ready(),s.team.map(func(y):return [y.id,y.arm,y.st=="out"]),rooms,selected_id,selected_room,weapon_transfer,x.get("st",""),x.get("arm",""),affordability,care_key(x)])

func care_key(x:Dictionary) -> Array:
	if x.is_empty():
		return []
	return [g.s.med,g.can_repair_pistol(),g.unmourned(),g.scout_places().map(func(id):return [id,g.can_scout(id),g.returns_late(x,id),g.may_die(x,id)]),x.pain,x.hp<100]

func build_speed_controls() -> void:
	var captions=["Ⅱ","1×","2×"]
	var descriptions=["Duraklat","Normal hız","İki kat hız"]
	for i in range(captions.size()):
		var item=hud_button(stage,captions[i],56,select_speed.bind(i))
		item.toggle_mode=true
		item.tooltip_text=descriptions[i]
		item.accessibility_name=descriptions[i]
		item.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		item.offset_left=-64
		item.offset_right=-8
		item.offset_top=8+i*60
		item.offset_bottom=item.offset_top+56
		item.add_theme_font_override("font",theme.get_font("font","Title"))
		item.add_theme_font_size_override("font_size",23)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var active=state.ends_with("pressed")
			var plate=style(SUN if active else TILE if state=="hover" else PANEL,6)
			plate.set_content_margin_all(4)
			item.add_theme_stylebox_override(state,plate)
			var key="font_color" if state=="normal" else "font_"+state+"_color"
			item.add_theme_color_override(key,BG if active else INK)
		speed_buttons.append(item)

func build_profile() -> void:
	info_panel=ColorRect.new()
	info_panel.color=team_panel.color
	add_child(info_panel)
	info_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	info_panel.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			return_to_crew())
	profile_sheet=Panel.new()
	profile_sheet.add_theme_stylebox_override("panel",style(BG,18))
	info_panel.add_child(profile_sheet)
	profile_title=label(profile_sheet,"",28,INK)
	profile_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	profile_close=hud_button(profile_sheet,"‹  Ekip",112,return_to_crew)
	profile_close.add_theme_stylebox_override("normal",style(PANEL,10))
	profile_card=Panel.new()
	profile_card.add_theme_stylebox_override("panel",style(PANEL,13))
	profile_sheet.add_child(profile_card)
	profile_face=TextureRect.new()
	profile_face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	profile_face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	profile_face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	profile_card.add_child(profile_face)
	profile_name=label(profile_card,"",36,INK)
	profile_job=label(profile_card,"",20,DIM)
	profile_task=label(profile_card,"",23,CharacterCard.MINT)
	for item in [profile_name,profile_job,profile_task]:
		item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		item.autowrap_mode=TextServer.AUTOWRAP_OFF
		item.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	for direction in [-1,1]:
		var arrow=hud_button(profile_card,"‹" if direction<0 else "›",54,step_profile.bind(direction))
		arrow.accessibility_name="Önceki kişi" if direction<0 else "Sonraki kişi"
		arrow.add_theme_font_size_override("font_size",32)
		arrow.add_theme_stylebox_override("normal",style(BG,12))
		profile_arrows.append(arrow)
	var stats=vbox(profile_sheet,8)
	profile_details=stats
	for i in range(4):
		var row=hbox(stats,12)
		var title=label(row,["Sağlık","Tokluk","Enerji","Moral"][i],20)
		title.custom_minimum_size.x=78
		var meter=ProgressBar.new()
		meter.show_percentage=false
		meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		meter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		meter.custom_minimum_size.y=10
		meter.accessibility_name=title.text
		var color=CharacterCard.METER_COLORS[i]
		for part in ["background","fill"]:
			var skin=style(color if part=="fill" else TILE,4)
			skin.set_content_margin_all(0)
			meter.add_theme_stylebox_override(part,skin)
		row.add_child(meter)
		profile_meters.append(meter)
		var value=label(row,"",23,color)
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		value.custom_minimum_size.x=44
		profile_stats.append(value)
	var skills=hbox(stats,8)
	for i in range(3):
		var skill=label(skills,"",22,CharacterCard.GOLD)
		skill.add_theme_stylebox_override("normal",style(PANEL,8))
		skill.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		skill.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		profile_skills.append(skill)
	profile_trait=label(stats,"",21,INK)
	team_info=label(stats,"",19,DIM)
	transfer_button=button(profile_sheet,"Silahı ver",begin_transfer,true,HOT)
	transfer_button.custom_minimum_size.y=56
	root.resized.connect(arrange_profile)

func arrange_profile() -> void:
	var wide=root.size.x>=820
	var width=minf(root.size.x-32,960 if wide else 600)
	var height=minf(root.size.y-32,562 if wide else 828)
	profile_sheet.size=Vector2(width,height)
	profile_sheet.position=root.position+((root.size-profile_sheet.size)/2).floor()
	profile_sheet.pivot_offset=profile_sheet.size/2
	profile_title.position=Vector2(22,10)
	profile_title.size=Vector2(width-166,54)
	profile_close.position=Vector2(width-128,10)
	profile_close.size=Vector2(112,54)
	profile_card.position=Vector2(16,76)
	profile_card.size=Vector2(ceilf(width*0.34),height-94) if wide else Vector2(width-32,minf(286,height*0.34))
	var w=profile_card.size.x
	var h=profile_card.size.y
	var face=minf(w-112,h-126)
	profile_face.position=Vector2((w-face)/2,(h-face-118)/2)
	profile_face.size=Vector2(face,face)
	var y=profile_face.position.y+face
	profile_name.position=Vector2(6,y)
	profile_name.size=Vector2(w-12,46)
	profile_job.position=Vector2(6,y+46)
	profile_job.size=Vector2(w-12,30)
	profile_task.position=Vector2(6,y+79)
	profile_task.size=Vector2(w-12,32)
	for i in range(2):
		profile_arrows[i].position=Vector2(8 if i==0 else w-62,profile_face.position.y+face/2-27)
		profile_arrows[i].size=Vector2(54,54)
	var left=w+44 if wide else 24.0
	profile_details.position=Vector2(left,88 if wide else h+94)
	profile_details.size=Vector2(width-left-24,0)
	transfer_button.position=Vector2(left,height-74)
	transfer_button.size=Vector2(width-left-24,56)


func build_team_panel() -> void:
	team_panel=ColorRect.new()
	team_panel.color=Color("#091210d9")
	add_child(team_panel)
	team_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	team_sheet=Panel.new()
	team_sheet.add_theme_stylebox_override("panel",style(BG,18))
	team_panel.add_child(team_sheet)
	team_title=label(team_sheet,"Ekip",30,INK)
	team_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	team_title.autowrap_mode=TextServer.AUTOWRAP_OFF
	team_title.clip_text=true
	team_close=hud_button(team_sheet,"Kapat  ×",112,toggle_team)
	team_close.add_theme_stylebox_override("normal",style(PANEL,10))
	team_panel.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			toggle_team())
	root.resized.connect(arrange_team)
	build_profile()
	team_arrow=hud_button(stage,"",56,toggle_team)
	team_arrow.icon=preload("res://assets/hud/crew.svg")
	team_arrow.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	team_arrow.add_theme_constant_override("h_separation",1)
	team_arrow.add_theme_font_size_override("font_size",25)
	team_arrow.accessibility_name="Ekip"
	var tab=style(PANEL,4)
	tab.set_content_margin_all(4)
	tab.border_width_top=0
	tab.border_width_right=3
	tab.border_color=Color("#b45c44")
	team_arrow.add_theme_stylebox_override("normal",tab)
	team_arrow.position=Vector2(8,8)
	team_arrow.size=Vector2(56,56)

func toggle_team() -> void:
	if team_panel.visible:
		close_team()
		if choosing_worker:
			dismiss_room()
			return
		if weapon_transfer:
			clear_selection()
			refresh_panel()
		return
	close_team()
	arrange_team()
	team_panel.show()
	open_sheet(team_sheet)

func open_sheet(sheet:Panel) -> void:
	team_motion=create_tween()
	team_motion.tween_property(sheet,"scale",Vector2.ONE,0.18).from(Vector2.ONE*0.94).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func arrange_team() -> void:
	if not is_instance_valid(roster) or roster.get_parent()!=team_sheet or cards.is_empty():
		return
	var count=cards.size()
	var available=root.size-Vector2(32,32)
	var columns=mini(count,5 if available.x>=1000 else 4 if available.x>=780 else 3 if available.x>=570 else 2)
	if count==6 and columns>3:
		columns=3
	var rows=ceili(float(count)/columns)
	var width=minf(available.x,columns*250+32)
	width=maxf(width,minf(480,available.x))
	var height=minf(available.y,94+rows*(442 if rows==1 else 294)+(rows-1)*10)
	team_sheet.size=Vector2(width,height)
	team_sheet.position=root.position+((root.size-team_sheet.size)/2).floor()
	team_sheet.pivot_offset=team_sheet.size/2
	team_title.position=Vector2(22,10)
	team_title.size=Vector2(width-166,54)
	team_title.text="Ekip  ·  %d kişi" % count
	if choosing_worker:
		team_title.text="Görevli seç"
	elif weapon_transfer:
		team_title.text=g.person_name(selected_id)+"  →  Alıcı seç"
	elif selected_id!="":
		team_title.text="Ekip  ·  "+g.person_name(selected_id)
	team_close.position=Vector2(width-128,10)
	team_close.size=Vector2(112,54)
	roster.columns=columns
	roster.position=Vector2(16,76)
	roster.size=Vector2(width-32,height-94)

func _notification(what:int) -> void:
	if what==NOTIFICATION_DRAG_BEGIN and is_instance_valid(team_panel) and team_panel.visible:
		close_team()

func inspect_survivor(id:String) -> void:
	if g.person(id).is_empty():
		return
	close_team()
	viewed_id=id
	info_panel.visible=true
	refresh_team_info()
	arrange_profile()
	open_sheet(profile_sheet)

func return_to_crew() -> void:
	close_team()
	if team_arrow.visible:
		toggle_team()

func close_team() -> void:
	if team_motion:
		team_motion.kill()
		team_sheet.scale=Vector2.ONE
		profile_sheet.scale=Vector2.ONE
	team_arrow.tooltip_text="Ekip"
	team_panel.visible=false
	info_panel.visible=false

func step_profile(direction:int) -> void:
	var index=g.s.team.find(g.person(viewed_id))
	viewed_id=g.s.team[posmod(index+direction,g.s.team.size())].id
	refresh_team_info()

func refresh_team_info() -> void:
	if not info_panel.visible or g.s.team.is_empty():
		return
	if g.person(viewed_id).is_empty():
		viewed_id=g.s.team[0].id
	var person=g.person(viewed_id)
	var character=g.character(viewed_id)
	profile_face.texture=stage.portrait_for(viewed_id)
	profile_name.text=character.n
	profile_title.text="Karakter  ·  %d / %d" % [g.s.team.find(person)+1,g.s.team.size()]
	profile_job.text=character.j
	profile_task.text=g.job_text(person)
	profile_trait.text=g.data.TRAIT[g.archetype(person.id)]
	if person.known!="":
		profile_trait.text+="  ·  "+g.data.SECRET[person.known]
	var skills=["Güç  %d" % character.g,"Hız  %d" % character.h,"İkna  %d" % character.i]
	for i in range(3):
		profile_skills[i].text=skills[i]
	var values=[person.hp,person.tok,person.en,person.mor]
	for i in range(values.size()):
		profile_stats[i].text=str(roundi(values[i]))
		profile_meters[i].value=values[i]
	team_info.text=profile_notes(person)
	transfer_button.visible=not weapon_transfer and not choosing_worker and person.arm!="" and g.free_person(person)
	if transfer_button.visible:
		transfer_button.icon=CharacterCard.WEAPONS.get(person.arm)
		transfer_button.text=g.data.ARM[person.arm].n+"  ·  Silahı ver"
	elif person.arm!="":
		team_info.text+="\n"+g.data.ARM[person.arm].n
	team_info.visible=not team_info.text.is_empty()

func begin_transfer() -> void:
	select_weapon(viewed_id)

func select_weapon(id:String) -> void:
	if weapon_transfer:
		select_character(id)
		return
	var owner=g.person(id)
	if owner.is_empty() or owner.arm=="" or owner.st=="out":
		return
	clear_selection()
	selected_id=id
	weapon_transfer=true
	refresh_panel()
	if not team_panel.visible:
		toggle_team()

func toggle_tasks(page:String) -> void:
	if info_panel.visible:
		close_team()
	expanded=false
	task_page="main" if task_page==page else page
	opening_tasks=task_page!="main"
	weapon_transfer=false
	refresh_panel()

func toggle_drawer() -> void:
	if info_panel.visible:
		close_team()
	expanded=not expanded
	layout_panel()
	panel.scroll_vertical=0

func layout_panel() -> void:
	var selecting=g.s.p=="sec"
	var camp=g.s.p=="oyun" and is_instance_valid(roster)
	var has_selection=camp and (selected_id!="" or selected_room>=0)
	panel_slot.size_flags_vertical=Control.SIZE_FILL if g.s.p in ["oyun","son"] else Control.SIZE_EXPAND_FILL
	panel_body.add_theme_constant_override("separation",6 if camp else 10)
	stage.size_flags_stretch_ratio=0.80 if selecting else 1.0 if g.s.p=="goc" else 1.25
	panel.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED if camp else ScrollContainer.SCROLL_MODE_AUTO
	team_arrow.visible=camp and not g.s.team.is_empty()
	if not team_arrow.visible:
		close_team()
	quick_actions.visible=has_selection and selected_room<0 and g.free_person(g.person(selected_id)) and not weapon_transfer
	drawer_button.visible=has_selection and selected_room<0 and not quick_actions.visible and not weapon_transfer
	drawer.visible=not room_picker.decision and (not camp or selected_room<0)
	destinations.set_pressed_no_signal(task_page=="rooms")
	scouting.set_pressed_no_signal(task_page=="scout")
	caring.set_pressed_no_signal(task_page=="care")
	drawer.offset_top=0
	if g.s.p not in ["oyun","son"]:
		panel_slot.custom_minimum_size.y=selection_height() if selecting else 280
		return
	# The drawer overlaps the stage without changing its size or camera transform.
	panel_slot.custom_minimum_size.y=72
	if room_picker.decision:
		return
	if not camp:
		panel.scroll_vertical=0
		fit_drawer()
		return
	if drawer_button.visible:
		drawer_button.text=g.person_name(selected_id)+" · Bilgi"+("   ▾" if expanded else "   ▴")
	for child in panel_body.get_children():
		if child!=roster:
			child.visible=not has_selection or expanded or weapon_transfer
	fit_drawer()

func fit_drawer() -> void:
	if g.s.p=="son" and not is_instance_valid(roster):
		var height=panel_body.get_combined_minimum_size().y+16
		drawer.offset_top=-clampf(height-72,0,root.size.y*0.5)
		return
	if not expanded or not (drawer_button.visible or quick_actions.visible) or not is_instance_valid(roster):
		return
	var content=panel_body.get_combined_minimum_size().y
	drawer.offset_top=-maxf(0,content+16+(quick_actions.custom_minimum_size.y if quick_actions.visible else drawer_button.custom_minimum_size.y)-72)

func refresh_panel() -> void:
	room_picker.reset()
	if selected_room<0 or selected_room!=stage.selected_room:
		choosing_worker=false
	var old_mode=rendered_mode
	var previous_selection=[stage.selected_id,stage.selected_room]
	if [selected_id,selected_room]!=previous_selection:
		task_page="main"
	var vertical=panel.scroll_vertical
	if is_instance_valid(roster) and roster.get_parent()==team_sheet:
		team_sheet.remove_child(roster)
		roster.queue_free()
	roster=null
	for child in panel_body.get_children():
		panel_body.remove_child(child)
		child.queue_free()
	cards.clear()
	detail=null
	station_action=null
	summary_people=null
	camp_mark=null
	garage_button=null
	repair_route=null
	var s=g.s
	var selecting=s.p=="sec"
	head_bg.visible=not selecting
	if intro_fullscreen:
		intro_fullscreen.visible=selecting
	stage.custom_minimum_size.y=108 if selecting else 170 if s.p=="goc" else 340
	if s.p=="oyun" and (not s.guest.is_empty() or not s.gang.is_empty()):
		sound_panel.hide()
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
			clear_selection()
		elif weapon_transfer and (g.person(selected_id).get("arm","")=="" or g.person(selected_id).st=="out"):
			clear_selection()
		render_team()
	if [selected_id,selected_room]!=previous_selection:
		expanded=false
	layout_panel()
	rendered_mode=s.p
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
	var heading=hbox(panel_body)
	var back=bar_button(heading,"‹  Menü",88,return_to_menu)
	back.custom_minimum_size.y=46
	var title=label(heading,"Ekibini seç",28)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var count=label(heading,"%d / 5" % s.sel.size(),23,HOT)
	count.custom_minimum_size.x=70
	count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var row=card_grid(g.data.C.size())
	for c in g.data.C:
		var id=c.id
		add_card(row,id,"sec",id in s.sel,func():g.toggle_selection(id);save_and_refresh())
	var d="Garajdaki kamyonet çalışmıyor. Onu yola çıkaracak beş kişiyi seç."
	if s.look!="":
		var c=g.character(s.look)
		d="%s     İkna %d    Hız %d    Güç %d\n%s" % [c.n,c.i,c.h,c.g,g.data.TRAIT[c.id]]
		var relationships=[]
		for id in s.sel:
			if id!=c.id and g.rel(id,c.id)!=0:
				relationships.append("%s %s" % [g.person_name(id),"dostu" if g.rel(id,c.id)>0 else "ile geçinemez"])
		if relationships.size()>0:
			d+="\n"+", ".join(relationships)+"."
	var info=label(panel_body,d,19,DIM)
	var note=style(BG,13)
	note.content_margin_left=16
	note.border_width_left=3
	note.border_color=SUN
	info.add_theme_stylebox_override("normal",note)
	info.size_flags_vertical=Control.SIZE_EXPAND_FILL
	info.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	flex_button(panel_body,"Sığınağa gir" if s.sel.size()==5 else "%d kişi daha seç" % (5-s.sel.size()),func():
		if g.start(s.sel.duplicate()):
			clear_selection()
			save_and_refresh()
			show_help(),s.sel.size()==5,HOT)

func draw_repair_route() -> void:
	if not g.garage_active() or not is_instance_valid(repair_route):
		return
	var bar=repair_route
	var step=g.s.repair.step
	var font=theme.get_font("font","Title")
	var unit=bar.size.x/4
	for i in range(4):
		var center=Vector2((i+0.5)*unit,15)
		var color=HOT if i==step else Color("#b7cbbb") if i<step else Color("#94a59b")
		if i<3:
			bar.draw_line(center+Vector2(11,0),center+Vector2(unit-11,0),HOT if i<step else Color("#617368"),2)
		bar.draw_circle(center,7,BG,true,-1,true)
		bar.draw_circle(center,6,color,i<=step,-1.0 if i<=step else 1.5,true)
		if i<step:
			bar.draw_polyline(PackedVector2Array([center+Vector2(-3,0),center+Vector2(0,3),center+Vector2(4,-3)]),BG,2,true)
		elif i==step:
			bar.draw_arc(center,9,0,TAU,32,color,1,true)
		bar.draw_string(font,Vector2(i*unit,45),g.SYSTEMS[i],HORIZONTAL_ALIGNMENT_CENTER,unit,18,color)

func draw_repair_meter() -> void:
	if not g.garage_active() or not is_instance_valid(garage_button):
		return
	var w=(garage_button.size.x-26)/4.0
	for i in range(4):
		var x=10+i*(w+2)
		var rect=Rect2(x,garage_button.size.y-9,w,6)
		garage_button.draw_rect(rect,BG)
		garage_button.draw_rect(rect.grow(-1),Color("#495048"))
		var lit=rect.grow(-1)
		lit.size.x*=clampf(g.s.repair.step+g.s.repair.progress-i,0,1)
		garage_button.draw_rect(lit,Color("#edb54e"))

func render_team() -> void:
	var s=g.s
	var row=card_grid(s.team.size())
	for x in s.team:
		var id=x.id
		add_card(row,id,"oyun",selected_id==id,func():select_character(id))
	arrange_team()
	if selected_id=="" and selected_room<0:
		var summary=hbox(panel_body,12)
		summary.size_flags_vertical=Control.SIZE_EXPAND_FILL
		camp_mark=TextureRect.new()
		camp_mark.texture=preload("res://assets/hud/camp.svg")
		camp_mark.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		summary.add_child(camp_mark)
		var narrow=root.size.x<700
		camp_mark.visible=not narrow
		if g.garage_active():
			garage_button=bar_button(summary,"Garaj",146,select_room.bind(g.GARAGE),TASK_ICONS.garaj)
			garage_button.draw.connect(draw_repair_meter)
		detail=label(summary,"",19)
		# Two fixed lines: wrapping here would push the bar below the screen.
		detail.autowrap_mode=TextServer.AUTOWRAP_OFF
		detail.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		if g.garage_active():
			repair_route=Control.new()
			repair_route.custom_minimum_size.x=420
			repair_route.visible=root.size.x>=1040
			repair_route.mouse_filter=Control.MOUSE_FILTER_IGNORE
			repair_route.draw.connect(draw_repair_route)
			summary.add_child(repair_route)
		summary_people=label(summary,"",19,DIM)
		summary_people.visible=not narrow
		summary_people.autowrap_mode=TextServer.AUTOWRAP_OFF
		summary_people.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	elif selected_room>=0:
		render_room()
		return
	else:
		make_detail()
	if selected_id=="":
		return
	var x=g.person(selected_id)
	if not g.free_person(x) or weapon_transfer:
		task_page="profile"
		return
	if task_page not in ["rooms","scout","care"]:
		return
	var title={"rooms":"Odaya gönder","scout":"Keşif","care":"Bakım"}[task_page]
	if task_page=="rooms":
		for index in [3,5,0,1,4,2]+range(6,s.rooms.size()):
			add_room_task(index)
	elif task_page=="scout":
		for id in g.scout_places():
			add_place(x,id)
	else:
		render_care(x)
	room_picker.present(title,null,opening_tasks,task_page=="scout")
	opening_tasks=false
	update_task_header(x)

func update_task_header(x:Dictionary) -> void:
	room_picker.detail.text="%s   ·   Sağlık %d   ·   Enerji %d" % [g.person_name(x.id),roundi(x.hp),roundi(x.en)]

func render_care(x:Dictionary) -> void:
	var s=g.s
	var id=x.id
	var bandages=s.med.sargi
	var pills=s.med.agri
	var bandage_text="%d adet · Sağlık tam" % bandages if x.hp>=100 else "%d adet" % bandages
	var pill_text="%d adet · Etkin" % pills if x.pain else "%d adet" % pills
	task_choice(preload("res://assets/hud/bandage.svg"),"Sargı",bandage_text,Color("#ecc398"),g.use_medicine.bind(id,"sargi"),bandages>0 and x.hp<100 and x.st!="git")
	task_choice(preload("res://assets/hud/painkiller.svg"),"Ağrı kesici",pill_text,Color("#9dcfc4"),g.use_medicine.bind(id,"agri"),pills>0 and not x.pain and x.st!="git")
	if s.broken>0:
		task_choice(TASK_ICONS.pistol,"Tabanca onar","%d malzeme" % g.PISTOL_COST,HOT,g.repair_pistol.bind(id),g.can_repair_pistol())
	var names=g.unmourned()
	if not names.is_empty():
		task_choice(TASK_ICONS.memory,"Anma",g.person_name(names[0]),Color("#d2b7a4"),g.carve_name.bind(id),true)

func stock_text() -> String:
	var s=g.s
	var parts=[]
	for item in [[s.med.sargi,"sargı"],[s.med.agri,"ağrı kesici"]]:
		if item[0]>0:
			parts.append("%d %s" % item)
	return (g.garage_status(root.size.x<700) if g.garage_active() else g.pl().n)+("\n"+" · ".join(parts) if parts else "")

## Name and part, what is left there, then the price of going.
func add_place(x:Dictionary,id:String) -> void:
	var spot=g.place(id)
	var risk=int(spot.danger)
	var part=g.seeks_part(id)
	var title=spot.n+(" · "+g.next_part() if part else "")
	var warnings=[]
	if g.returns_late(x,id):
		warnings.append("Geceye kalır")
	if g.may_die(x,id):
		warnings.append("Ölüm riski")
	var stats=g.danger(id).n.capitalize()
	if g.has_trait("zeynep"):
		stats+=" · %%%d yara" % roundi(g.injury_chance(x,id)*100)
	stats+=" · %d sn" % roundi(g.trip_time(x,id))
	var item=Button.new()
	item.disabled=not g.can_scout(id)
	if item.disabled:
		stats="Biri orada" if g.place_busy(id) else "Tükendi"
		warnings.clear()
	var symbol="garaj" if part else {"sweep":"compass","dere":"su","saglik":"medicine","eczane":"medicine","polis":"pistol","emniyet":"pistol","kereste":"build","orman_evi":"yatak"}.get(id,["food","materials","fence"][risk])
	var color=[Color("#afc791"),HOT,Color("#ec9875")][risk]
	room_picker.add_route(item,TASK_ICONS[symbol],title,place_contents(id),stats," · ".join(warnings),color)
	touch_feedback(item)
	item.pressed.connect(complete_task.bind(g.send_out.bind(x.id,id)))

func place_contents(id:String) -> String:
	if id=="sweep":
		return "%d yemek · %d su · %d malzeme" % [g.scouting.SWEEP.y,g.scouting.SWEEP.s,g.scouting.SWEEP.m]
	var stock=g.s.places[id]
	var tuning=g.scouting.TUNING
	var parts=[]
	for item in [["y","yemek"],["s","su"],["m","malzeme"]]:
		var left=stock[item[0]]
		if left>0:
			parts.append([-left,("bol " if left>=tuning.plenty else "" if left>=tuning.some else "az ")+item[1]])
	parts.sort_custom(func(a,b):return a[0]<b[0])
	parts=parts.map(func(entry):return entry[1])
	if stock.med>0:
		parts.push_front("bol ilaç" if stock.med>=3 else "ilaç")
	if stock.gun!="":
		parts.push_front("silah")
	return " · ".join(parts) if parts else "boşaldı"

## Time stands still while the player reads the list of places.
func choosing_place() -> bool:
	return room_picker.visible and task_page=="scout" and selected_id!=""

func add_room_task(index:int) -> void:
	var room=g.s.rooms[index]
	var kind=room.t if room.t!="" else room.b
	if room.t=="atolye":
		return
	var send=g.assign.bind(selected_id,index)
	if kind=="":
		if g.fence_side(index)!="":
			var left=index==3
			var art=preload("res://assets/hud/fence_left.svg") if left else preload("res://assets/hud/fence_right.svg")
			task_choice(art,"Sol çit" if left else "Sağ çit","Nöbet",Color("#c2baa3"),send)
		return
	var notes={"ates":"Moral","yatak":"Dinlen","mutfak":"Molotof · 5 malz.","revir":"İyileş","kule":"Nöbet","su":"Su çıkar","bahce":"Yemek üret","kapiL":"Sol çit","kapiR":"Sağ çit","garaj":"Onarım"}
	var subtitle="İnşa et" if room.b!="" else notes.get(kind,"Görev al")
	task_choice(room_art(kind),g.data.ROOM[kind].n,subtitle,ROOM_COLORS.get(kind,HOT),send)

func profile_notes(x:Dictionary) -> String:
	var s=g.s
	var info=""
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
	if not friends.is_empty():
		info+="\nDostları · "+", ".join(friends)
	if not enemies.is_empty():
		info+="\nAnlaşamadıkları · "+", ".join(enemies)
	if x.st=="out":
		info+="\nDönüşe %d sn." % ceili(x.tm)
	elif not g.free_person(x):
		info+="\nŞu an görev alamaz."
	elif x.mor<45 and x.why!="":
		info+="\nÜzgün: "+x.why
	return info.strip_edges()

func profile_text(x:Dictionary) -> String:
	var c=g.character(x.id)
	var known="" if x.known=="" else " • "+g.data.SECRET[x.known]
	var info="Güç %d     Hız %d     İkna %d\n%s%s" % [c.g,c.h,c.i,g.data.TRAIT[g.archetype(x.id)],known]
	info+="\nSağlık %d   Tokluk %d   Enerji %d   Moral %d" % [roundi(x.hp),roundi(x.tok),roundi(x.en),roundi(x.mor)]
	if x.arm!="":
		info+="\n"+g.data.ARM[x.arm].n
	return (info+"\n"+profile_notes(x)).strip_edges()

func dismiss_room() -> void:
	task_page="main"
	opening_tasks=false
	selected_room=-1
	choosing_worker=false
	refresh_panel()

func room_art(kind:String) -> Texture2D:
	var asset={"kapiL":"pantry","kapiR":"radio","garaj":"garage"}.get(kind,kind)
	return stage.texture_for("res://assets/rooms/%s.svg" % asset)

func start_build(index:int,kind:String) -> void:
	if index==selected_room and g.build(index,kind,selected_id):
		clear_selection()
		save_and_refresh()
	else:
		refresh_panel()

func render_room() -> void:
	var i=selected_room
	var room=g.s.rooms[i]
	var kind=room.t if room.t!="" else room.b
	var animate=i!=stage.selected_room
	if choosing_worker and (team_panel.visible or info_panel.visible) and kind!="" and room.t!="atolye":
		return
	choosing_worker=false
	detail=room_picker.detail
	if kind=="":

		for t in g.build_options(i):
			var spec=g.data.ROOM[t]
			var exists=g.s.rooms.any(func(q):return q.t==t or q.b==t)
			var cost="Kurulu" if exists else "%d malzeme" % spec.c
			if not exists and not g.can_build(i,t):
				cost="%d malzeme eksik" % ceili(spec.c-g.s.m)
			var item=Button.new()
			item.disabled=not g.can_build(i,t)
			room_picker.add_choice(item,room_art(t),spec.n,cost,ROOM_COLORS.get(t,HOT))
			touch_feedback(item)
			item.pressed.connect(start_build.bind(i,t))
		room_picker.present("Hızlı çit onarımı" if i in [3,5] and g.garage_active() else "Oda kur",null,animate)
		return
	var title=g.data.ROOM[kind].n
	var caption="Görevli seç" if room.b=="" else "İnşaatçı seç"
	var command:Callable=choose_guard
	if room.t=="garaj":
		caption="Tamirci seç"
		if g.road_ready():
			caption="Yola çık"
			command=func():
				g.arrive()
				clear_selection()
				save_and_refresh()
	elif room.t=="atolye":
		caption="Tamam"
		command=dismiss_room
	room_picker.action=button(room_picker.plate,caption,command,true,HOT)
	room_picker.action.add_theme_font_size_override("font_size",26)
	if room.t in ["kapiL","kapiR"]:
		station_action=room_picker.action
	room_picker.present(title,room_art(kind),animate)

func choose_guard() -> void:
	choosing_worker=true
	room_picker.hide()
	if not team_panel.visible:
		toggle_team()

func update_station() -> void:
	var s=g.s
	var left=selected_room==3
	var hp=s.door["L" if left else "R"]
	var limit=g.door_max()
	var side="Sol" if left else "Sağ"
	var repair=hp<limit and s.m>0
	var command="çiti onar" if repair else "çitte nöbet"
	station_action.icon=preload("res://assets/hud/repair.svg") if repair else DEFENSE_ICON
	station_action.text="%s %s    %d/%d" % [side,command,roundi(hp),limit]
	var guards=[]
	var scouts=[]
	for actor in s.team:
		var person_name=g.person_name(actor.id)
		if actor.st in ["out","git"]:
			scouts.append(person_name+" · "+g.place(actor.what).n+(" · %d sn" % ceili(actor.tm) if actor.st=="out" else " · çıkıyor"))
		elif actor.job==selected_room:
			guards.append(person_name)
	var info="Yemek %d     Su %d     Malzeme %d" % [floori(s.y),floori(s.s),floori(s.m)] if left else (", ".join(scouts) if scouts else "Keşifte kimse yok")
	detail.text=info+"\nNöbet  ·  "+(", ".join(guards) if guards else "Boş")
	if hp<limit and s.m<=0:
		detail.text+="    ·    Malzeme yok"

func update_detail() -> void:
	if detail==null or not is_instance_valid(detail) or g.s.p!="oyun":
		return
	var s=g.s
	if selected_room>=0 and (selected_id=="" or (s.rooms[selected_room].t=="" and s.rooms[selected_room].b=="")):
		var r=s.rooms[selected_room]
		if r.t=="garaj":
			detail.text=g.garage_status()
			if not g.road_ready():
				var n=s.repair.step*2
				detail.text+="\n%s%s   /   %s%s   /   %s" % ["✓ " if s.repair.found>=1 else "",g.PARTS[n],"✓ " if s.repair.found>=2 else "",g.PARTS[n+1],"Malzeme ödendi" if s.repair.progress>0 else "3 malzeme"]
		elif is_instance_valid(station_action):
			update_station()
		elif r.b!="":
			detail.text="%s · %%%d" % [g.data.ROOM[r.b].n,roundi(r.p*100)]
		elif r.t=="":
			var here=s.team.filter(func(x):return x.job==selected_room and x.st!="out").map(func(x):return g.person_name(x.id))
			detail.text="%s  ·  %s  ·  %d malzeme" % [{3:"Sol çit",5:"Sağ çit"}.get(selected_room,"Boş oda"),", ".join(here) if here else "Kimse yok",floori(s.m)]
		else:
			var here=s.team.filter(func(x):return x.job==selected_room and (x.hold or r.t!="mutfak")).map(func(x):return g.person_name(x.id))
			detail.text=g.data.ROOM[r.t].d
			if here.size()>0:
				detail.text+="\n"+", ".join(here)
		return
	var x=g.person(selected_id)
	if not x.is_empty():
		if room_picker.visible:
			update_task_header(x)
		detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if weapon_transfer:
			detail.text="%s  ·  %s  →  Kime?" % [g.person_name(x.id),g.data.ARM[x.arm].n]
			return
		detail.text=profile_text(x) if task_page=="profile" else "Sağlık %d   Tokluk %d   Enerji %d   Moral %d" % [roundi(x.hp),roundi(x.tok),roundi(x.en),roundi(x.mor)]
	else:
		detail.text=stock_text()
		summary_people.text="%d kişi" % g.home().size()

enum DoorIcon { QUESTION, ENTER, LEAVE, FOOD, TALK, REFUSE }

func door_choice(index:DoorIcon,title:String,subtitle:String,accent:Color,command:Callable,enabled:bool=true) -> void:
	var art=AtlasTexture.new()
	art.atlas=preload("res://assets/hud/door_choices.svg")
	var width=art.atlas.get_width()/float(DoorIcon.size())
	art.region=Rect2(index*width,0,width,art.atlas.get_height())
	art.filter_clip=true
	task_choice(art,title,subtitle,accent,command,enabled)

func render_guest() -> void:
	var guest=g.s.guest
	var c=g.character(guest.id)
	var lines=["%s   ·   İkna %d   Hız %d   Güç %d" % [c.j,c.i,c.h,c.g],g.data.TRAIT[g.archetype(c.id)]]
	if guest.hurt:
		lines.append("Ağır yaralı ve aç.")
	var ties=[]
	var history=[]
	for x in g.s.team:
		var relation=g.rel(guest.id,x.id)
		if relation:
			var person=g.person_name(x.id)
			ties.append(("+ " if relation>0 else "− ")+person)
			history.append(person+" · "+g.why(guest.id,x.id))
	if not ties.is_empty():
		lines.append("    ".join(ties))
	var clue=g.data.SECRET[guest.sec] if guest.ask==2 else "Kaçamak konuştu." if guest.ask else guest.clue
	var questioned=guest.ask!=0
	var hint="%%%d başarı" % roundi(100*g.ask_odds()) if g.has_trait("kemal") else "İpucu ara"
	door_choice(DoorIcon.QUESTION,"Sorgulandı" if questioned else "Sorgula","Yanıt alındı" if questioned else hint,HOT,g.ask_guest,not questioned)
	door_choice(DoorIcon.ENTER,"İçeri al","Ekibe katılsın",Color("#abc589"),g.answer_guest.bind(true))
	door_choice(DoorIcon.LEAVE,"Geri çevir","Kapıyı kapat",Color("#ec9875"),g.answer_guest.bind(false))
	room_picker.present_decision("%s kapıda" % c.n,stage.portrait_for(guest.id),"\n".join(lines),clue,not questioned)
	room_picker.description.tooltip_text="\n".join(history)

func render_gang() -> void:
	var s=g.s
	var gang=s.gang
	var info="“%d yemek istiyoruz.”" % gang.y
	if gang.old!="":
		info+="\nAralarında %s var." % g.person_name(gang.old)
	var stock="Erzak  ·  %d yemek" % floori(s.y)
	door_choice(DoorIcon.FOOD,"Yemek ver","%d yemek" % gang.y,Color("#abc589"),g.gang_decision.bind("ode"),s.y>=gang.y)
	var hint="%%%d başarı" % roundi(100*g.talk_odds()) if g.has_trait("hatice") else "Daha az teklif et"
	door_choice(DoorIcon.TALK,"Pazarlık et",hint,HOT,g.gang_decision.bind("ikna"))
	door_choice(DoorIcon.REFUSE,"Reddet","Ödeme yapma",Color("#ec9875"),g.gang_decision.bind("red"))
	room_picker.present_decision("Çete kapıda",preload("res://assets/characters/raider_portrait.svg"),info,stock,true)

func render_migration() -> void:
	var s=g.s
	var journey=s.g
	var car=g.data.CAR[s.car]
	label(panel_body,"%s atlatıldı" % g.pl().n,25)
	label(panel_body,"%s: %d kişi, %d yük. %d kişi geride kalacak." % [car.n,car.seat,car.load,s.team.size()-journey.come.size()],16,DIM)
	var row=card_grid(s.team.size())
	for x in s.team:
		var id=x.id
		add_card(row,id,"goc",id in journey.come,func():g.toggle_passenger(id);save_and_refresh())
	if journey.warn!="":
		label(panel_body,journey.warn,16,Color("#ea8b70"))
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
		label(panel_body,"%d. durak: %s" % [h[0],h[1]],15,Color("#ea8b70") if h[2] else DIM)
	flex_button(panel_body,"Yeni grupla yola çık",func():g.new_selection();clear_selection();save_and_refresh(),true,HOT)

func update_hud() -> void:
	refresh_team_info()
	var s=g.s
	var playing=s.p=="oyun"
	time_label.text="Göç" if s.p=="goc" else "Yolculuk bitti" if s.p=="son" else "" if s.p=="sec" else "%s %d/%d%s" % [
		"Gece" if s.night else "Gün",s.day,g.pl().days," · "+g.data.EVT[g.ev()][0] if g.ev()!="sakin" else ""]
	if g.garage_active():
		time_label.text=("Gece " if s.night else "Gün ")+str(s.day)
		if g.ev()!="sakin":
			time_label.text+=" · "+g.data.EVT[g.ev()][0]
	phase_icon.texture=NIGHT_ICON if playing and s.night else DAY_ICON
	phase_icon.visible=playing
	clock.visible=playing or s.p=="son"
	for i in range(3):
		var amount=floori(s.get(["y","s","m"][i],0))
		resource_labels[i].text=str(amount)
		resource_labels[i].add_theme_color_override("font_color",SUN if amount<=2 else INK)
	clock.max_value=g.NIGHT if s.night else g.DAY
	clock.value=clock.max_value-s.get("t",0)
	for i in range(speed_buttons.size()):
		speed_buttons[i].visible=playing
		speed_buttons[i].set_pressed_no_signal(g.speed==i)
	command_button.visible=playing and s.guest.is_empty() and s.gang.is_empty()
	if playing:
		var defending=s.night or s.t>g.DAY-16
		command_button.icon=DEFENSE_ICON if defending else WORK_ICON
		command_button.text="Savunma" if defending else "İş ver (%d)" % g.idle().size()
		command_button.disabled=not s.night and s.t<=g.DAY-16 and g.idle().is_empty()
	molotov_button.visible=playing and s.night and s.get("mol",0)>0 and s.get("mn",0)<2
	if molotov_button.visible:
		molotov_button.text="Tarafa dokun" if molotov_mode else "Molotof (%d)" % mini(s.mol,2-s.mn)
	stage.selected_id=selected_id
	stage.selected_room=selected_room
	stage.armed=molotov_mode
	var message=s.get("msg",{})
	var message_id=message.get("n",-1)
	if message_id!=last_message_id:
		last_message_id=message_id
		message_timer=message.get("d",6.0)
	status.text=message.get("t","")
	var notice=playing and is_instance_valid(roster) and message_timer>0 and not status.text.is_empty()
	var color=Color("#ea8b70") if message.get("bad",false) else SUN
	# Reuse the camp summary so short notifications don't move rooms under the pointer.
	var overview=playing and is_instance_valid(roster) and is_instance_valid(detail) and selected_id=="" and selected_room<0
	var inline_notice=false
	if overview:
		var font=detail.get_theme_font("font")
		var text_width=font.get_string_size(status.text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		inline_notice=notice and text_width<=root.size.x-(200 if g.garage_active() else 32)
		camp_mark.visible=root.size.x>=700 and not inline_notice and not g.garage_active()
		summary_people.visible=root.size.x>=700 and not inline_notice
		detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if inline_notice else HORIZONTAL_ALIGNMENT_LEFT
		detail.text=status.text if inline_notice else stock_text()
		if is_instance_valid(garage_button):
			garage_button.text="Yola çık" if g.road_ready() else "Garaj %d/4" % s.repair.step
			garage_button.queue_redraw()
			repair_route.visible=root.size.x>=1040 and not inline_notice
			repair_route.queue_redraw()
		detail.add_theme_color_override("font_color",color if inline_notice else INK)
	status_bg.visible=notice and not inline_notice
	status.add_theme_color_override("font_color",color)

func _process(delta:float) -> void:
	if not fullscreen_buttons.is_empty() and fullscreen_active!=(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN):
		sync_fullscreen()
	if main_menu.visible:
		return
	var s=g.s
	if s.p=="oyun" and s.guest.is_empty() and s.gang.is_empty() and not prompt.visible and not help_dialog.visible and not choosing_place() and s.td[0]:
		var dt=minf(delta,0.06)*(0.75 if selected_id!="" or stage.dragging else 0.22 if selected_room>=0 else 1.0)
		for i in range(int(g.speed)):
			var previous=s.run
			g.tick(dt)
			mixer.combat(g,previous)
	if s.p!="sec":
		stage.queue_redraw()
	refresh_timer+=delta
	message_timer=maxf(0.0,message_timer-delta)
	save_timer+=delta
	if refresh_timer>=0.2:
		refresh_timer=0.0
		if panel_key()!=last_key:
			refresh_panel()
			save_progress()
		if s.p=="oyun":
			for b in cards:
				b.queue_redraw()
		update_detail()
		update_hud()
	if save_timer>=4.0:
		save_timer=0.0
		save_progress()
