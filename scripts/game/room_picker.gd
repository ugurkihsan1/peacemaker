extends ColorRect
## A fixed, centered layer. It never participates in the shelter's size negotiation.
signal dismissed
const INK=Color("#f5ead0")
const GOLD=Color("#ffbf61")
const DARK=Color("#172724")
var plate=Panel.new()
var heading=Label.new()
var close=Button.new()
var detail=Label.new()
var options=Control.new()
var action:Button
var illustration=TextureRect.new()
var intro:Tween
var routes=false
var decision=false
var visitor=TextureRect.new()
var description=Label.new()

func surface(fill:Color,radius:int,depth:int=0) -> StyleBoxFlat:
	var box=StyleBoxFlat.new()
	box.set_corner_radius_all(radius)
	box.bg_color=fill
	box.border_width_bottom=depth
	box.border_color=fill.darkened(0.42)
	return box

func _ready() -> void:
	hide()
	color=Color("#080f10bb")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(plate)
	plate.mouse_filter=MOUSE_FILTER_STOP
	var skin=surface(DARK,24,7)
	skin.shadow_size=18
	skin.shadow_color=Color("#080b0a77")
	plate.add_theme_stylebox_override("panel",skin)
	for child in [heading,close,detail,options,illustration,visitor,description]:
		plate.add_child(child)
	heading.add_theme_font_override("font",get_theme_font("font","Title"))
	heading.add_theme_font_size_override("font_size",34)
	heading.add_theme_color_override("font_color",INK)
	heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	close.text="×"
	close.accessibility_name="Kapat"
	close.add_theme_font_size_override("font_size",34)
	close.add_theme_stylebox_override("normal",surface(Color("#40504a"),16,4))
	close.add_theme_stylebox_override("pressed",surface(Color("#a54833"),16))
	close.add_theme_stylebox_override("hover",surface(Color("#58645a"),16,4))
	close.pressed.connect(dismissed.emit)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	detail.add_theme_color_override("font_color",GOLD)
	detail.add_theme_font_size_override("font_size",22)
	illustration.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	visitor.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	visitor.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	visitor.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",21)
	description.add_theme_color_override("font_color",INK)
	description.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	description.add_theme_constant_override("line_spacing",3)
	visitor.hide()
	description.hide()
	resized.connect(arrange)

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		if not decision:
			dismissed.emit()

func reset() -> void:
	decision=false
	visitor.hide()
	description.hide()
	description.tooltip_text=""
	description.text=""
	close.show()
	if intro:
		intro.kill()
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	if is_instance_valid(action):
		plate.remove_child(action)
		action.queue_free()
	action=null
	detail.text=""
	hide()

func present_decision(title:String,portrait:Texture2D,info:String,message:String,animate:bool) -> void:
	decision=true
	close.hide()
	visitor.texture=portrait
	visitor.show()
	description.show()
	present(title,null,animate)
	description.text=info
	detail.text=message

func present(title:String,art:Texture2D,animate:bool,show_routes:bool=false) -> void:
	routes=show_routes
	heading.text=title
	illustration.texture=art
	illustration.visible=art!=null
	options.visible=art==null
	show()
	arrange()
	plate.scale=Vector2.ONE
	modulate.a=1.0
	if animate:
		intro=create_tween().set_parallel()
		intro.tween_property(self,"modulate:a",1.0,0.13).from(0.0)
		intro.tween_property(plate,"scale",Vector2.ONE,0.22).from(Vector2.ONE*0.91).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func place(node:Control,x:float,y:float,w:float,h:float) -> void:
	node.position=Vector2(x,y).round()
	node.size=Vector2(w,h).floor()

func arrange() -> void:
	if not visible:
		return
	var count=options.get_child_count()
	var columns=mini(count,4 if size.x>=940 else 3 if size.x>=700 else 2)
	if routes:
		columns=mini(count,3 if size.x>=880 and count!=4 else 2)
	if decision and size.x>=790:
		columns=count
	var rows=ceili(float(count)/maxi(1,columns))
	var w=minf(size.x-36,720 if count==0 else maxf(480,columns*(376 if routes else 234)+28))
	var h=minf(size.y-36,440 if count==0 else 116+rows*(187 if routes else 202))
	var banner=108
	if decision:
		w=minf(size.x-36,1020 if columns==4 else 868)
		banner=338 if w<620 else 260
		h=minf(size.y-36,banner+rows*198+24)
	place(plate,(size.x-w)/2,(size.y-h)/2,w,h)
	plate.pivot_offset=plate.size/2
	place(heading,26,12,w-126,62)
	place(close,w-90,8,80,76)
	if count==0:
		place(illustration,24,66,w-48,h-276)
		place(detail,20,h-210,w-40,108)
		if action:
			place(action,22,h-96,w-44,72)
		return
	if decision:
		var portrait_size=100 if w<620 else 158
		var offset=portrait_size+44
		place(visitor,22,22,portrait_size,portrait_size)
		place(heading,offset,14,w-offset-18,50)
		if w<620:
			place(description,24,122,w-48,banner-205)
			place(heading,offset,40,w-offset-18,54)
		else:
			place(description,offset,62,w-offset-18,banner-137)
		place(detail,20,banner-75,w-40,66)
	else:
		place(detail,18,70,w-36,34)
	place(options,20,banner,w-40,h-banner-22)
	var width=(options.size.x+14)/columns-14
	var height=(options.size.y+14)/rows-14
	for i in range(count):
		var row=floori(float(i)/columns)
		var n=mini(columns,count-row*columns)
		place(options.get_child(i),((columns-n)*0.5+i%columns)*(width+14),row*(height+14),width,height)

func add_choice(item:Button,art:Texture2D,title:String,cost:String,accent:Color) -> void:
	style_item(item,title+" · "+cost,accent)
	item.draw.connect(draw_choice.bind(item,art,title,cost))

func style_item(item:Button,description:String,accent:Color) -> void:
	options.add_child(item)
	item.accessibility_name=description
	item.custom_minimum_size=Vector2.ZERO
	var base=Color("#344640") if item.disabled else accent
	for state in ["normal","hover","pressed","disabled"]:
		var fill=base.lightened(0.07) if state=="hover" else base
		item.add_theme_stylebox_override(state,surface(fill,16,1 if state=="pressed" else 6))
	item.resized.connect(item.queue_redraw)

func draw_choice(item:Button,art:Texture2D,title:String,cost:String) -> void:
	var w=item.size.x
	var h=item.size.y
	var font=get_theme_font("font","Title")
	var strong=Color("#d2ccbb") if item.disabled else DARK
	var tile=surface(Color("#192b2ac9"),10)
	item.draw_style_box(tile,Rect2(10,10,w-20,h-88))
	if art:
		var extent=art.get_size()
		var source=Rect2(Vector2.ZERO,extent)
		if extent.aspect()>0.90 and extent.aspect()<0.96:
			source.position.y=extent.y*0.22
			source.size.y*=0.78
		var scale_factor=minf((w-32)/source.size.x,(h-98)/source.size.y)
		var target=source.size*scale_factor
		var tint=Color("#ffffff99") if item.disabled else Color.WHITE
		item.draw_texture_rect_region(art,Rect2(Vector2((w-target.x)/2,h-82-target.y),target),source,tint)
	item.draw_string(font,Vector2(0,h-47),title,HORIZONTAL_ALIGNMENT_CENTER,w,26,strong)
	item.draw_string(get_theme_font("font","Label"),Vector2(0,h-20),cost,HORIZONTAL_ALIGNMENT_CENTER,w,21,Color("#efbb96") if item.disabled else DARK)

func add_route(item:Button,art:Texture2D,title:String,stock:String,stats:String,warning:String,accent:Color) -> void:
	style_item(item," · ".join([title,stock,stats,warning]),accent)
	item.draw.connect(draw_route.bind(item,art,title,stock,stats,warning))

func line(item:Button,caption:String,x:float,baseline:float,width:float,point:int,color:Color,bold:bool=false) -> void:
	var font=get_theme_font("font","Title" if bold else "Label")
	var natural=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
	var fitted=mini(point,floori(width*point/maxf(1,natural)))
	item.draw_string(font,Vector2(x,baseline),caption,HORIZONTAL_ALIGNMENT_CENTER,width,fitted,color)

func draw_route(item:Button,art:Texture2D,title:String,stock:String,stats:String,warning:String) -> void:
	var w=item.size.x
	var h=item.size.y
	var text_color=INK if item.disabled else DARK
	var header=minf(52,h*0.26 if not warning.is_empty() else h*0.31)
	item.draw_style_box(surface(Color("#192b2aeb"),10),Rect2(8,8,w-16,header))
	var icon=header-12
	item.draw_texture_rect(art,Rect2(16,14,icon,icon),false)
	line(item,title,icon+20,header/2+16,w-icon-38,26,INK,true)
	var bottom=h-20
	if not warning.is_empty():
		line(item,warning,8,bottom,w-16,20,Color("#76281b"),true)
		bottom-=22
	line(item,stats,6,bottom,w-12,21,text_color,true)
	var words=stock.split(" · ")
	var mid=(header+bottom)/2
	if words.size()>2 and (w<340 or words.size()>3):
		var split=ceili(words.size()/2.0)
		line(item," · ".join(words.slice(0,split)),6,mid-9,w-12,18,text_color)
		line(item," · ".join(words.slice(split)),6,mid+11,w-12,18,text_color)
	else:
		line(item,stock,6,mid+2,w-12,20,text_color)
