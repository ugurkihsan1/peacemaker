extends "res://scripts/game/room_picker.gd"
## The evening plan: one row per survivor with bed, floor and guard duty.
signal picked(id:String,choice:String)
signal confirmed
const CHOICES=["yatak","yer","nobet"]
const ACCENTS={"yatak":Color("#e4bd8d"),"yer":Color("#93c6cd"),"nobet":Color("#abc589")}
var model
var rows:Array=[]
var confirm:Button

func _ready() -> void:
	super._ready()
	decision=true
	close.hide()
	illustration.hide()
	detail.autowrap_mode=TextServer.AUTOWRAP_OFF
	confirm=Button.new()
	confirm.add_theme_font_override("font",get_theme_font("font","Title"))
	confirm.add_theme_font_size_override("font_size",26)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		confirm.add_theme_color_override(state,DARK)
	confirm.add_theme_stylebox_override("normal",surface(GOLD,16,6))
	confirm.add_theme_stylebox_override("hover",surface(GOLD.lightened(0.1),16,6))
	confirm.add_theme_stylebox_override("pressed",surface(GOLD.darkened(0.1),16,1))
	confirm.add_theme_stylebox_override("disabled",surface(Color("#344640"),16,6))
	confirm.pressed.connect(confirmed.emit)
	plate.add_child(confirm)

func clear_rows() -> void:
	for row in rows:
		options.remove_child(row)
		row.queue_free()
	rows.clear()

func open(state,portraits:Callable) -> void:
	model=state
	clear_rows()
	heading.text="Gece planı"
	for x in model.s.team:
		rows.append(make_row(x,portraits.call(x.id)))
	show()
	update_plan()

func close_plan() -> void:
	clear_rows()
	hide()

func make_row(x:Dictionary,portrait:Texture2D) -> Panel:
	var row=Panel.new()
	row.add_theme_stylebox_override("panel",surface(Color("#22352f"),14))
	options.add_child(row)
	var face=TextureRect.new()
	face.texture=portrait
	face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var title=Label.new()
	title.text=model.person_name(x.id)
	title.add_theme_font_override("font",get_theme_font("font","Title"))
	title.add_theme_font_size_override("font_size",24)
	title.add_theme_color_override("font_color",INK)
	var info=Label.new()
	info.text=condition(x)
	info.add_theme_font_size_override("font_size",18)
	info.add_theme_color_override("font_color",Color("#efbb96") if x.en<model.TIRED or x.hp<45 else Color("#c3c8b6"))
	for text in [title,info]:
		text.clip_text=true
		text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	for part in [face,title,info]:
		part.mouse_filter=MOUSE_FILTER_IGNORE
		row.add_child(part)
	for choice in CHOICES:
		var item=Button.new()
		item.add_theme_font_override("font",get_theme_font("font","Title"))
		item.add_theme_font_size_override("font_size",20)
		item.add_theme_constant_override("line_spacing",-4)
		item.pressed.connect(func():picked.emit(x.id,choice))
		row.add_child(item)
	row.set_meta("id",x.id)
	return row

func condition(x:Dictionary) -> String:
	var weapon=model.data.ARM[x.arm].n if x.arm!="" else "Silahsız"
	var need="Dışarıda" if x.st=="out" else "Yaralı" if x.hp<45 else "Yorgun" if x.en<model.TIRED else ""
	return weapon if need=="" else need+" · "+weapon

func post_name(job:int) -> String:
	return "Sol çit" if job==3 else "Sağ çit" if job==5 else "Kule"

func update_plan() -> void:
	var foggy=model.ev()=="sis"
	var used=model.beds_planned()
	var total=model.beds()
	detail.text="Beklenen zombi: bilinmiyor (sis)" if foggy else "Beklenen zombi: sol %d · sağ %d" % [model.side_count("L"),model.side_count("R")]
	for row in rows:
		var pick=model.s.plan.get(row.get_meta("id"),{})
		for i in range(CHOICES.size()):
			var choice=CHOICES[i]
			var item=row.get_child(3+i)
			var on=not pick.is_empty() and (pick.rest==choice or choice=="nobet" and pick.rest=="")
			item.disabled=choice=="yatak" and not on and used>=total
			item.text={"yatak":"Yatakta\n"+("%d/%d" % [used,total] if total>0 else "Yatak yok"),"yer":"Yerde",
				"nobet":"Nöbette"+("\n"+post_name(pick.job) if on else "")}[choice]
			item.accessibility_name=model.person_name(row.get_meta("id"))+": "+item.text.replace("\n"," ")
			paint(item,ACCENTS[choice],on)
	var done=model.s.plan.size()
	confirm.disabled=not model.plan_ready()
	confirm.text="Planı onayla" if model.plan_ready() else "Herkes için seç (%d/%d)" % [done,rows.size()]
	arrange()

func paint(item:Button,accent:Color,on:bool) -> void:
	var base=accent if on else Color("#40504a")
	for state in ["normal","hover","pressed","disabled"]:
		var fill=Color("#293833") if state=="disabled" else base.lightened(0.07) if state=="hover" else base
		item.add_theme_stylebox_override(state,surface(fill,12,1 if state=="pressed" else 4))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		item.add_theme_color_override(state,DARK if on else INK)
	item.add_theme_color_override("font_disabled_color",Color("#97a096"))

func arrange() -> void:
	if not visible or rows.is_empty():
		return
	var columns=2 if size.x>=1000 and rows.size()>4 else 1
	var lines=ceili(rows.size()/float(columns))
	var w=minf(size.x-20,1220 if columns==2 else 720)
	var row_height=clampf((size.y-20-190)/lines-8,58,88)
	var h=104+lines*(row_height+8)+86
	place(plate,(size.x-w)/2,(size.y-h)/2,w,h)
	plate.pivot_offset=plate.size/2
	place(heading,24,8,w-48,50)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	place(detail,20,58,w-40,34)
	place(options,12,100,w-24,lines*(row_height+8))
	place(confirm,22,h-82,w-44,64)
	var width=(options.size.x-8*(columns-1))/columns
	for i in range(rows.size()):
		var row=rows[i]
		place(row,(i%columns)*(width+8),floori(i/float(columns))*(row_height+8),width,row_height)
		var face=minf(row_height-10,58)
		var text=130.0
		place(row.get_child(0),5,(row_height-face)/2,face,face)
		place(row.get_child(1),face+10,row_height/2-28,text,28)
		place(row.get_child(2),face+10,row_height/2,text,26)
		var left=face+text+14
		var each=(width-left-6)/3
		for k in range(3):
			place(row.get_child(3+k),left+k*each,5,each-5,row_height-10)
