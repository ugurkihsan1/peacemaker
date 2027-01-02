extends Control
## The simulation owns positions and actions. Presentation offsets only affect drawing.
var bed_hits: Dictionary = {}
const SurvivorPose = preload("res://scripts/game/survivor_pose.gd")
var poses: Dictionary = {}
var ambient := 0.0

signal room_clicked(index: int)
signal character_clicked(id: String)
signal zombie_clicked(id: int)
signal character_dropped(id: String, index: int)
signal side_clicked(side: String)

var state
var selected_id=""
var selected_room=-1
var armed=false
var visuals: Dictionary
var textures: Dictionary={}
var canvas: CanvasItem
const SUPERSAMPLE_PIXEL_LIMIT=650000
var buffer: SubViewport
var art: Node2D
var origin=Vector2.ZERO
var scale_factor=Vector2.ONE
const FIGURE_SCALE=0.8
var actor_scale=1.0
var drag_id=""
var drag_start=Vector2.ZERO
var dragging=false
const INK=Color("#ffeed6")
const OUTLINE=Color("#0b2a33")

func _ready() -> void:
	visuals=JSON.parse_string(FileAccess.get_file_as_string("res://data/visuals.json"))
	mouse_filter=Control.MOUSE_FILTER_STOP
	custom_minimum_size.y=340
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	buffer=SubViewport.new()
	buffer.disable_3d=true
	buffer.gui_disable_input=true
	buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(buffer)
	art=Node2D.new()
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	buffer.add_child(art)
	art.draw.connect(draw_buffer)
	resized.connect(queue_redraw)
	get_viewport().size_changed.connect(queue_redraw)

func draw_buffer() -> void:
	if canvas==art:
		draw_scene()

func texture_for(path: String) -> Texture2D:
	if not textures.has(path):
		textures[path]=load(path) if ResourceLoader.exists(path) else null
	return textures[path]

var portraits={}

func portrait_for(id: String) -> Texture2D:
	var key=state.archetype(id)
	if not portraits.has(key):
		portraits[key]=SurvivorPose.portrait(key)
	return portraits[key]


func view_transform() -> void:
	# Leave room for the outermost attackers at both fences.
	var camp=state.s.p in ["oyun","son"]
	var world_width=364.0 if camp else 404.0
	var zoom=maxf(0.1,minf(size.x/world_width,size.y/364.0))
	# Give floors extra headroom on tall screens without stretching people.
	var vertical=clampf(size.y/419.0,zoom,zoom*1.28) if camp else zoom
	# Widen the rooms independently of the occupants and the ladder.
	if camp and size.x>size.y:
		zoom=minf(size.x/374.0,vertical*2.35)
	scale_factor=Vector2(zoom,vertical)
	actor_scale=minf(vertical,lerpf(zoom,vertical,0.4))*FIGURE_SCALE
	origin=Vector2(size.x/2-200*zoom,size.y-408*vertical)
	if camp:
		origin.y-=maxf(0,size.y-364*vertical)*0.32

func world_point(p: Vector2) -> Vector2:
	view_transform()
	return (p-origin)/scale_factor

func room_at(p: Vector2) -> int:
	if p.x<=state.XL or p.x>=state.XR or p.y<=92 or p.y>=390:
		return -1
	var row=mini(2,int((p.y-90)/100.0))
	var column=mini(state.COLUMNS-1,int((p.x-state.XL)/state.CW))
	return state.ROOM_ORDER[row*state.COLUMNS+column]

func person_at(p: Vector2) -> String:
	for id in bed_hits:
		if bed_hits[id].has_point(p):
			return id
	var found=""
	var nearest=100.0
	for x in state.home():
		if x.id in bed_hits:
			continue
		var dist=absf(p.x-x.x)
		if dist<17 and p.y<x.y+6 and p.y>x.y-maxf(52,72*actor_scale/scale_factor.y) and dist<nearest:
			found=x.id
			nearest=dist
	return found

func zombie_at(p: Vector2) -> int:
	for z in state.s.z:
		if absf(z.x-p.x)<22 and p.y<z.y+8 and p.y>z.y-maxf(52,72*actor_scale/scale_factor.y):
			return int(z.id)
	return 0

func _gui_input(event: InputEvent) -> void:
	if state==null or state.s.p!="oyun" or not state.s.guest.is_empty() or not state.s.gang.is_empty():
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var p=world_point(event.position)
		if event.pressed:
			drag_start=event.position
			drag_id=person_at(p)
			dragging=false
			accept_event()
		else:
			if armed:
				side_clicked.emit("L" if p.x<200 else "R")
			elif dragging and drag_id!="":
				character_dropped.emit(drag_id,room_at(p))
			else:
				var who=person_at(p)
				var zombie=zombie_at(p)
				if who!="":
					character_clicked.emit(who)
				elif zombie>0 and state.s.night:
					zombie_clicked.emit(zombie)
				else:
					room_clicked.emit(room_at(p))
			drag_id=""
			dragging=false
			accept_event()
	elif event is InputEventMouseMotion and drag_id!="" and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		if event.position.distance_to(drag_start)>10:
			dragging=true
		queue_redraw()

func _can_drop_data(at_position: Vector2, value: Variant) -> bool:
	return state.s.p=="oyun" and value is Dictionary and value.has("character") and room_at(world_point(at_position))>=0 and state.s.guest.is_empty() and state.s.gang.is_empty()

func _drop_data(at_position: Vector2, value: Variant) -> void:
	character_dropped.emit(value.character,room_at(world_point(at_position)))

func text_center(value: String, x: float, y: float, font_size: int=13, color: Color=INK) -> void:
	var font=get_theme_font("font","Label")
	var density=art.scale.x if canvas==art else 1.0
	var pixels=roundi(maxi(9,roundi(font_size*minf(scale_factor.x,scale_factor.y*1.08)))*density)
	var w=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	canvas.draw_set_transform((origin+Vector2(x,y)*scale_factor).round(),0,Vector2.ONE/density)
	var p=Vector2(roundf(-w/2),0)
	canvas.draw_string_outline(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,roundi(2*density),Color("#20201e"))
	canvas.draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)
	canvas.draw_set_transform(origin,0,scale_factor)

func polygon(points: Array, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points),color)

func draw_landscape(left: float, top: float, width: float, look: Dictionary, night: bool) -> void:
	var sky=Color("#080f18") if night else Color("#222f38")
	var glow=Color("#38333b") if night else Color("#a76b50")
	# Interpolate the sky across each band rather than drawing flat stripes.
	for i in range(8):
		var t=i/8.0
		var y=lerpf(top,288,t)
		var bottom=lerpf(top,288,t+0.125)
		var a=sky.lerp(glow,smoothstep(0,0.79,t))
		var b=sky.lerp(glow,smoothstep(0,0.79,t+0.125))
		canvas.draw_polygon(PackedVector2Array([Vector2(left,y),Vector2(left+width,y),
			Vector2(left+width,bottom),Vector2(left,bottom)]),PackedColorArray([a,a,b,b]))
	var sun=Vector2(left+width*0.09,top+(288-top)*0.48)
	canvas.draw_set_transform(origin+sun*scale_factor,0,Vector2.ONE*minf(scale_factor.x,scale_factor.y))
	canvas.draw_circle(Vector2.ZERO,23,Color(1,0.87,0.65,0.09))
	canvas.draw_circle(Vector2.ZERO,13 if night else 17,INK,true,-1,true)
	canvas.draw_set_transform(origin,0,scale_factor)
	if night:
		for i in range(42):
			canvas.draw_circle(Vector2(left+fmod(i*79.7,width),top+fmod(i*31.5,(288-top)*0.46)),0.8,Color("#bed5df"))
	var forest=state.s.pl=="orman" or state.s.p=="goc"
	for layer in range(3):
		var color=[Color("#4c4547"),Color("#273439"),Color("#121d20")][layer]
		if night:
			color=color.lerp(Color("#0a1926"),0.64)
		var step=18+layer*9
		for i in range(-2,ceili(width/step)+2):
			var x=left+i*step
			var h=110-layer*27+sin(i*17.4+layer)*23
			if layer==0:
				polygon([Vector2(x-85,289),Vector2(x,264-h),Vector2(x+85,289)],color)
			elif forest:
				canvas.draw_rect(Rect2(x-2,282-h,4,h+7),color)
				for level in range(3):
					var y=286-h+level*h*0.21
					var spread=h*(0.15+level*0.049)
					polygon([Vector2(x,y),Vector2(x-spread,y+h*0.48),Vector2(x+spread,y+h*0.48)],color)
			else:
				canvas.draw_rect(Rect2(x,288-h,step+1,h+1),color)
				for j in range(2):
					canvas.draw_rect(Rect2(x+5+j*10,296-h,6,9),BRASS if night and i%3==0 else color.darkened(0.22))
	canvas.draw_rect(Rect2(left,288,width,180),Color("#12212c") if night else Color("#26343a"))
	canvas.draw_rect(Rect2(left,288,width,4),Color(look.g))
	if state.garage_active():
		draw_smoke(night)
		polygon([Vector2(345,384),Vector2(428,301),Vector2(428,330),Vector2(345,401)],Color("#454748"))
		for j in range(6):
			var a=Vector2(351+j*13,385-j*12)
			canvas.draw_line(a,a+Vector2(6,-5),Color("#b19468"),1.5)

var smoke_texture: GradientTexture2D

func draw_smoke(night:bool) -> void:
	if smoke_texture==null:
		smoke_texture=GradientTexture2D.new()
		smoke_texture.gradient=Gradient.new()
		smoke_texture.gradient.colors=PackedColorArray([Color("#111719"),Color("#11171900")])
		smoke_texture.fill=GradientTexture2D.FILL_RADIAL
		smoke_texture.fill_from=Vector2(0.5,0.5)
		smoke_texture.fill_to=Vector2(1,0.5)
	for edge in [32,365]:
		var drift=1 if edge<200 else -1
		for i in range(22):
			var t=fposmod(ambient*0.063+i/22.0,1.0)
			var center=Vector2(edge+drift*(sin(t*11+edge)*6+t*31),267-t*236)
			var radius=5+21*t
			var extent=Vector2(radius*1.5,radius*3.2)
			canvas.draw_texture_rect(smoke_texture,Rect2(center-extent,extent*2),false,Color(1,1,1,0.39*sin(PI*t)))
		for i in range(15):
			var t=fposmod(ambient*(0.12+0.01*(i%6))+i*0.31,1.0)
			var ember=Vector2(edge+sin(i*18+t*6)*11,275-t*116)
			canvas.draw_line(ember,ember+Vector2(0.4,-2),Color(1,0.54,0.24,(1-t)*(0.85 if night else 0.55)),0.65,true)

static func draw_poster(target:Control,full:bool) -> void:
	var w=target.size.x
	var h=target.size.y
	var sky=Color("#82a39a")
	var shadow=Color("#152020")
	target.draw_rect(Rect2(0,0,w,h),sky)
	for i in range(32):
		var t=i/32.0
		target.draw_rect(Rect2(0,h*t,w,h/32+1),sky.lerp(Color("#e4c690"),smoothstep(0.04,0.8,t)))
	var portrait=full and h>w
	var sun=Vector2(w*0.69,h*0.48)
	if full:
		sun=Vector2(w*0.73,h*(0.59 if portrait else 0.40))
	var radius=minf(w*0.108,h*0.40)
	if full:
		radius=minf(w*0.19,h*0.29)
	target.draw_circle(sun,radius,Color("#cb4d2f"),true,-1,true)
	for i in range(15):
		var x=w*fposmod(i*0.319,1.0)
		var y=h*(0.20+0.35*fposmod(i*0.28,1.0))
		target.draw_colored_polygon([Vector2(x,y),Vector2(x+w*0.17,y-1),Vector2(x+w*0.07,y+1+i%3)],Color("#f5da9f5f"))
	for layer in range(3):
		var tone=[Color("#72877a"),Color("#415f57"),Color("#213534")][layer]
		for i in range(0,int(w)+10,6):
			var y=h*(0.70+0.12*layer+0.067*sin(i*0.012+layer)+0.027*cos(i*0.042-layer))
			target.draw_rect(Rect2(i,y,7,h-y+2),tone)
			if layer>0:
				var height=(13+(i*23+layer*11)%40)*minf(1,h/190)
				for j in range(3):
					var spread=height*(0.13+j*0.05)
					var tip=y-height*(1-j*0.25)
					target.draw_colored_polygon([Vector2(i,tip),Vector2(i-spread,tip+height*0.55),Vector2(i+spread,tip+height*0.55)],tone)
	var width=minf(2.55*h,w*0.60)
	if full:
		width=w if portrait else minf(w*0.72,h*1.65)
	target.draw_texture_rect(preload("res://assets/vehicles/roadside.svg"),Rect2(w-width,h-width*0.4,width,width*0.4),false)
	target.draw_rect(Rect2(0,h-5,w,5),shadow)
	var font=target.get_theme_font("font","Title")
	var point=clampi(int(minf(w*0.093,h*0.44)),43,118)
	var pos=Vector2(w*0.033,h*0.57)
	if full:
		point=int(minf(w*0.098,h*0.17)) if not portrait else int(w*0.16)
		pos=Vector2(w*0.066,h*(0.175 if portrait else 0.31))
	target.draw_set_transform(pos,-0.045,Vector2.ONE)
	target.draw_string(font,Vector2(2,3),"KAPIDAKİLER",HORIZONTAL_ALIGNMENT_LEFT,-1,point,Color("#e6d7b3"))
	target.draw_string(font,Vector2.ZERO,"KAPIDAKİLER",HORIZONTAL_ALIGNMENT_LEFT,-1,point,shadow)
	var tag=Vector2(4,-point*0.81)
	target.draw_rect(Rect2(tag-Vector2(0,16),Vector2(138,21)),shadow)
	target.draw_string(font,tag+Vector2(8,0),"P E A C E M A K E R",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#efe1bc"))
	target.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw() -> void:
	# Use a 2x2 sample grid on small displays. Leave the HUD, input and
	# high-density screens at native resolution.
	var pixels=Vector2i((size*get_viewport().get_final_transform().get_scale().abs()).round())
	if state!=null and state.s.p in ["oyun","son"] and pixels.x>0 and pixels.y>0 and pixels.x*pixels.y<=SUPERSAMPLE_PIXEL_LIMIT:
		canvas=art
		if buffer.size!=pixels*2:
			buffer.size=pixels*2
		art.scale=Vector2(buffer.size)/size
		art.queue_redraw()
		buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
		draw_texture_rect(buffer.get_texture(),Rect2(Vector2.ZERO,size),false)
	else:
		canvas=self
		draw_scene()

func draw_scene() -> void:
	if state==null or visuals.is_empty():
		return
	ambient=Time.get_ticks_msec()*0.001
	if state.s.p=="sec":
		poses.clear()
		draw_poster(self,false)
		return
	view_transform()
	var s=state.s
	var left=-origin.x/scale_factor.x
	var top=-origin.y/scale_factor.y
	var width=size.x/scale_factor.x
	canvas.draw_set_transform(origin,0,scale_factor)
	var look=visuals.LOOK.get(s.pl,visuals.LOOK.orman)
	var night=s.night
	var migrating=s.p=="goc"
	draw_landscape(left,top,width,look,night)
	if migrating:
		poses.clear()
		canvas.draw_rect(Rect2(left,294,width,46),Color("#4a4542"))
		for x in range(int(left),int(left+width),46):
			canvas.draw_line(Vector2(x,317),Vector2(x+26,317),Color("#ffe2a6"),2)
		text_center("%d. durak" % (s.no+1),200,255,22)
		if s.car>0:
			var vehicle=texture_for("res://assets/vehicles/%s.svg" % ("kamyonet" if s.car==1 else "minibus"))
			if vehicle:
				canvas.draw_texture_rect(vehicle,Rect2(235,232,115 if s.car==1 else 125,76),false)
		for i in range(s.team.size()):
			var x=s.team[i]
			var traveler=x.duplicate()
			traveler.x=84+i*25
			traveler.y=310
			traveler.act=""
			draw_person(traveler)
		return
	draw_shelter(s,look)
	var residents=state.home()
	bed_hits.clear()
	for i in range(s.rooms.size()):
		if s.rooms[i].t in ["yatak","revir"]:
			var room_center=state.room_x(i)
			var saved_origin=origin
			var saved_scale=scale_factor
			scale_factor.x=interior_scale_x()
			origin.x+=room_center*(saved_scale.x-scale_factor.x)
			canvas.draw_set_transform(origin,0,scale_factor)
			draw_beds(i,residents,scale_factor.x/saved_scale.x)
			origin=saved_origin
			scale_factor=saved_scale
			canvas.draw_set_transform(origin,0,scale_factor)
	for id in poses.keys():
		if state.person(id).is_empty():
			poses.erase(id)
	for x in residents:
		for y in residents:
			if x.id<y.id and not bed_hits.has(x.id) and not bed_hits.has(y.id) and selected_id in [x.id,y.id]:
				var r=state.rel(x.id,y.id)
				if r:
					var a=Vector2(x.x,x.y-70*actor_scale/scale_factor.y)
					var b=Vector2(y.x,y.y-70*actor_scale/scale_factor.y)
					if r<0:
						canvas.draw_dashed_line(a,b,Color("#df9077"),1.2,4)
					else:
						canvas.draw_line(a,b,Color("#a4c99d"),1.2,true)
	for z in s.z:
		draw_zombie(z)
	for x in residents:
		if not bed_hits.has(x.id):
			draw_person(x)
	draw_speech(residents)
	for fx in s.fx:
		if fx.k=="fire":
			var cx=35 if fx.side=="L" else 365
			canvas.draw_circle(Vector2(cx,273),29,Color(1,0.3,0.15,fx.t/1.1*0.6))
		elif fx.k=="num":
			text_center(str(fx.v),fx.x,fx.y-12*(1-fx.t),12,Color("#ffc97a"))
		elif fx.k=="die" or fx.k=="zdie":
			canvas.draw_circle(Vector2(fx.x,fx.y-3),8,Color(0.75,0.25,0.2,fx.t/2.0))
	if armed:
		text_center("Molotof: sol veya sağ tarafa tıkla",200,55,15,Color("#ffc97a"))

const TIMBER = Color("#33262a")
const BRASS = Color("#b78455")

func draw_roof(s: Dictionary, look: Dictionary) -> void:
	var frame = Color(look.get("frame","#6f4934"))
	canvas.draw_rect(Rect2(52,86,296,310),TIMBER)
	if s.pl=="orman" or s.pl=="kasaba":
		# Overlapping metal sheets, eaves and a vent above the hearth.
		canvas.draw_rect(Rect2(172,57,13,24),TIMBER)
		canvas.draw_rect(Rect2(170,55,17,5),Color("#795342"))
		for i in range(5):
			var t=fmod(ambient*0.32+i*0.2,1.0)
			canvas.draw_circle(Vector2(178+21*t,54-t*41),3+8*t,Color(0.92,0.87,0.81,0.23*(1-t)))
		for i in range(16):
			var x=80+i*15
			var edge=45+i*19.4
			var sheet=Color("#282b2a") if i%2 else Color("#353735")
			if s.pl=="kasaba":
				sheet=sheet.lerp(Color("#bb563b"),0.55)
			polygon([Vector2(x,67),Vector2(x+15,67),Vector2(edge+20,88),Vector2(edge,88)],sheet)
			canvas.draw_line(Vector2(x,67),Vector2(edge,88),Color("#202321"),1.5,true)
			canvas.draw_line(Vector2(x+1.4,67),Vector2(edge+1.4,87),Color("#92a7ae65"),0.85,true)
		canvas.draw_line(Vector2(320,67),Vector2(355,88),Color("#202321"),1.5,true)
		canvas.draw_rect(Rect2(78,65,244,4),Color("#222420"))
		canvas.draw_rect(Rect2(78,65,244,1),Color("#697f89"))
		canvas.draw_rect(Rect2(44,86,312,7),TIMBER)
		canvas.draw_rect(Rect2(44,86,312,2),BRASS)
		for i in range(11):
			var x=51+i*30
			canvas.draw_circle(Vector2(x,90),1.5,Color("#ffce83"),true,-1,true)
			if s.night:
				canvas.draw_circle(Vector2(x,90),5,Color(1,0.67,0.31,0.14))
		canvas.draw_line(Vector2(295,68),Vector2(295,50),TIMBER,2)
		canvas.draw_line(Vector2(282,54),Vector2(304,54),TIMBER,2)
		canvas.draw_line(Vector2(289,59),Vector2(301,59),TIMBER,1.5)
	else:
		canvas.draw_rect(Rect2(48,78,304,15),frame)
		canvas.draw_rect(Rect2(46,76,308,4),frame.lightened(0.25))
		if s.pl=="okul":
			canvas.draw_rect(Rect2(176,52,48,30),frame)
			canvas.draw_circle(Vector2(200,66),10,INK)
			canvas.draw_polyline(PackedVector2Array([Vector2(200,59),Vector2(200,67),Vector2(206,67)]),OUTLINE,2)
		elif s.pl=="benzin":
			canvas.draw_rect(Rect2(30,67,340,12),Color("#d9523f"))
			canvas.draw_rect(Rect2(30,76,340,4),INK)
		elif s.pl=="kopru":
			canvas.draw_polyline(PackedVector2Array([Vector2(-20,56),Vector2(200,75),Vector2(420,56)]),frame,4)
			for x in range(24,400,32):
				canvas.draw_line(Vector2(x,75-absf(x-200)*0.086),Vector2(x,92),frame,2)
	if s.pl not in ["orman","kasaba"]:
		for x in [56,130,200,270,344]:
			canvas.draw_circle(Vector2(x,90),2,BRASS,true,-1,true)

func draw_empty(rect: Rect2) -> void:
	canvas.draw_rect(rect,Color("#1c1d1b"))
	var p=rect.position
	for j in range(6):
		canvas.draw_rect(Rect2(p+Vector2(1,1+j*16),Vector2(rect.size.x-2,15)),Color("#272925"))
	for edge in [3,rect.size.x-6]:
		canvas.draw_rect(Rect2(p+Vector2(edge,0),Vector2(3,96)),Color("#383a33"))
	if state.garage_active():
		for side in [0,1]:
			var corner=p+Vector2(4 if side==0 else rect.size.x-4,4)
			canvas.draw_line(corner+Vector2(0,22),corner+Vector2(13 if side==0 else -13,0),Color("#3a3b36"),2,true)
		canvas.draw_rect(Rect2(p.x,p.y+88,rect.size.x,8),Color("#161714"))
	var center=rect.get_center()
	if absf(center.x-state.LAD)<1:
		center.x+=24
	canvas.draw_set_transform(origin+center*scale_factor,0,Vector2.ONE*minf(scale_factor.x,scale_factor.y))
	canvas.draw_circle(Vector2.ZERO,12,Color("#252621"),true,-1,true)
	canvas.draw_circle(Vector2.ZERO,11.5,Color("#69675c"),false,1.2,true)
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		canvas.draw_line(-axis*6,axis*6,Color("#c3bca9"),2,true)
	canvas.draw_set_transform(origin,0,scale_factor)

func draw_room_effects(kind: String, p: Vector2) -> void:
	match kind:
		"ates":
			var fire=p+Vector2(9,74)
			# Keep the firebox clear of the first seat.
			canvas.draw_rect(Rect2(p+Vector2(6,18),Vector2(5,43)),Color("#302e2b"))
			canvas.draw_rect(Rect2(p+Vector2(1,59),Vector2(16,30)),Color("#302d29"))
			canvas.draw_rect(Rect2(p+Vector2(0,58),Vector2(18,3)),BRASS)
			canvas.draw_rect(Rect2(p+Vector2(3,65),Vector2(12,15)),Color("#160f0e"))
			var flicker=sin(ambient*7.2)+0.5*sin(ambient*13.7)
			canvas.draw_circle(fire,18+flicker,Color(1,0.48,0.08,0.14))
			canvas.draw_circle(fire,9+flicker,Color(1,0.81,0.27,0.22))
			for i in [-1,0,1]:
				var base=fire+Vector2(i*3,5)
				polygon([base+Vector2(-2,0),base+Vector2(0,-10+abs(i)*3+flicker),base+Vector2(2,0)],Color("#ffc163") if i==0 else Color("#f47938"))
			for i in range(5):
				var life=fmod(ambient*0.76+i*0.2,1.0)
				var point=fire+Vector2(6*sin(i*9+life*4),3-19*life)
				canvas.draw_circle(point,1.3-life,Color(1,0.86,0.39,1-life))
		"mutfak":
			for i in range(3):
				var life=fmod(ambient*0.62+i/3.0,1.0)
				canvas.draw_circle(p+Vector2(70+3*sin(life*6),52-14*life),2+life*3,Color(1,0.93,0.77,0.2*(1-life)))
		"su":
			for i in range(6):
				var life=fmod(ambient*0.38+i/6.0,1.0)
				canvas.draw_circle(p+Vector2(22+10*sin(i*5+life*3),68-31*life),1.1,Color(0.7,1,1,0.55))

func draw_interior(rect: Rect2, kind: String, night: bool) -> void:
	var p=rect.position
	if kind in ["kapiL","kapiR"]:
		var asset="pantry" if kind=="kapiL" else "radio"
		var room=texture_for("res://assets/rooms/%s.svg" % asset)
		canvas.draw_texture_rect(room,rect,false,Color("#c1c7d5") if night else Color.WHITE)
		if kind=="kapiR":
			for i in range(6):
				var level=1.5+sin(ambient*4+i*2.5)
				canvas.draw_rect(Rect2(p+Vector2(15+i*2,59-level),Vector2(1.2,level)),Color("#9de6b1"))
			canvas.draw_circle(p+Vector2(30,55),1.1,Color("#fb8b55") if fmod(ambient,1.4)<0.95 else TIMBER)
		return
	var wall=Color(visuals.WALL[kind]).darkened(0.23 if night else 0.05)
	canvas.draw_rect(rect,wall)
	for i in range(1,7):
		canvas.draw_rect(Rect2(p+Vector2(0,i*14),Vector2(rect.size.x,1)),wall.darkened(0.08))
	canvas.draw_rect(Rect2(p+Vector2(0,90),Vector2(rect.size.x,6)),TIMBER)
	if kind=="yatak":
		# Recessed timber alcove with amber reading lamps.
		canvas.draw_rect(Rect2(p+Vector2(3,19),Vector2(85,75)),Color("#192d34"))
		for x in range(6,86,9):
			canvas.draw_rect(Rect2(p+Vector2(x,19),Vector2(8,75)),Color("#374044"))
		for y in [25,59]:
			var light=p+Vector2(34,y)
			canvas.draw_circle(light,14,Color(1,0.58,0.2,0.10))
			canvas.draw_circle(light,8,Color(1,0.65,0.2,0.21))
			canvas.draw_rect(Rect2(light-Vector2(4,1),Vector2(8,2)),Color("#ffda8d"))
		return
	var window_x=52 if kind in ["ates","su"] else 8
	var frame=p+Vector2(window_x,27)
	canvas.draw_rect(Rect2(frame,Vector2(30,25)),TIMBER)
	canvas.draw_rect(Rect2(frame+Vector2(2,2),Vector2(26,21)),Color("#334c70") if night else Color("#ba9870"))
	canvas.draw_rect(Rect2(frame+Vector2(-1,25),Vector2(32,1.5)),Color("#a08260"))
	canvas.draw_line(frame+Vector2(3,3),frame+Vector2(12,3),Color("#ffe6ad63"),1.0,true)
	canvas.draw_rect(Rect2(frame+Vector2(14,0),Vector2(2,25)),TIMBER)
	canvas.draw_rect(Rect2(frame+Vector2(0,12),Vector2(30,2)),TIMBER)
	var lamp=p+Vector2(19 if window_x==52 else 72,26)
	canvas.draw_line(lamp-Vector2(0,13),lamp,TIMBER,2)
	canvas.draw_circle(lamp,13,Color(1,0.76,0.3,0.12))
	canvas.draw_circle(lamp,4,Color("#ffdb91"),true,-1,true)
	if kind in ["yatak","revir"]:
		if kind=="revir":
			canvas.draw_rect(Rect2(p+Vector2(57,38),Vector2(22,20)),INK)
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				canvas.draw_line(p+Vector2(68,48)-axis*7,p+Vector2(68,48)+axis*7,Color("#c9594c"),4)
		return
	if kind=="ates":
		# One carved line for every name on the memorial wall.
		for i in range(mini(state.s.wall.size(),12)):
			canvas.draw_line(p+Vector2(28+i%6*3,30+floori(i/6.0)*9),p+Vector2(28+i%6*3,36+floori(i/6.0)*9),Color("#f0d9a8"),1.2,true)
		return
	var tex=texture_for("res://assets/rooms/%s.svg" % kind)
	if tex:
		canvas.draw_texture_rect(tex,rect,false)

func bed_rect(index: int, slot: int, count: int) -> Rect2:
	var columns=ceili(maxi(1,count)/3.0)
	var rows=ceili(maxi(1,count)/float(columns))
	var width=80.0/columns
	var height=minf(34,76.0/rows)
	var base=Vector2(state.room_x(index)-40,state.floor_y(index))
	return Rect2(base+Vector2(slot%columns*width,-height*(1+floori(slot/float(columns)))),Vector2(width-2,height))

func draw_beds(index: int, residents: Array, ratio: float) -> void:
	var sleepers=residents.filter(func(x):return x.act=="uyu" and absf(x.y-state.floor_y(index))<2 and absf(x.x-state.room_x(index))<state.CW/2)
	var bunk=state.s.rooms[index].t=="yatak"
	var count=maxi(2 if bunk else 1,sleepers.size())
	var base=Vector2(state.room_x(index)-40,state.floor_y(index))
	for i in range(count):
		var bed=bed_rect(index,i,count)
		var p=bed.position
		var width=bed.size.x
		var surface=bed.end.y-8
		var cover=Color("#81c5b5") if state.s.rooms[index].t=="revir" else Color("#5983b0")
		if bunk:
			cover=Color("#537875") if i%2==0 else Color("#815f4e")
			canvas.draw_rect(Rect2(p.x,surface+3,width,5),TIMBER)
			canvas.draw_rect(Rect2(p.x,surface+3,width,3),Color("#ad7349"))
			canvas.draw_rect(Rect2(p.x,surface+3,width,1),Color("#ecc186"))
		canvas.draw_rect(Rect2(p.x,surface,width,4),INK)
		for x in [p.x,p.x+width-3]:
			canvas.draw_rect(Rect2(x,surface-3,3,11),TIMBER)
		canvas.draw_rect(Rect2(p.x+3,surface-4,width*0.27,5),Color("#f9dfb8"))
		if i<sleepers.size():
			var actor=sleepers[i]
			var length=minf(width-4,(bed.size.y-6)*2.85)*FIGURE_SCALE
			var center=Vector2(p.x+width*0.225,surface-length*0.14*scale_factor.x/scale_factor.y)
			var hit=bed
			hit.position.x=state.room_x(index)+(bed.position.x-state.room_x(index))*ratio
			hit.size.x*=ratio
			bed_hits[actor.id]=hit
			canvas.draw_set_transform(origin+center*scale_factor,-PI/2,Vector2.ONE*scale_factor.x)
			var unit=length/146.0
			var face=portrait_for(actor.id)
			var extent=Vector2(face.get_size().aspect(),1)*58*unit
			canvas.draw_texture_rect(face,Rect2(-extent/2-Vector2(0,6)*unit,extent),false)
			canvas.draw_set_transform(origin,0,scale_factor)
			if actor.id==selected_id:
				canvas.draw_rect(bed,BRASS,false,2)
		var occupied=i<sleepers.size()
		var cover_height=minf(bed.size.y-9,width*0.225*FIGURE_SCALE*scale_factor.x/scale_factor.y) if occupied else minf(10,width*0.16)
		var fold=width*0.315 if occupied else width*0.36
		var blanket=Rect2(p.x+fold,surface-cover_height,width*0.98-fold,cover_height+4)
		canvas.draw_rect(blanket,cover)
		canvas.draw_rect(Rect2(blanket.position,Vector2(4,blanket.size.y)),cover.lightened(0.3))
		canvas.draw_rect(Rect2(blanket.position,Vector2(blanket.size.x,2)),cover.lightened(0.15))
		canvas.draw_rect(Rect2(blanket.position.x,blanket.end.y-3,blanket.size.x,3),cover.darkened(0.22))
		if bunk and width>45:
			for seam in [15,28]:
				canvas.draw_rect(Rect2(blanket.position+Vector2(seam,2),Vector2(1,cover_height)),cover.lightened(0.13))
		if occupied and width>45:
			text_center("z",p.x+5,surface-20+sin(ambient*2),10,INK)

	if bunk:
		var height=76 if count==3 or count>=5 else 68
		for x in [-2,77]:
			canvas.draw_rect(Rect2(base+Vector2(x,-height),Vector2(5,height)),TIMBER)
			canvas.draw_rect(Rect2(base+Vector2(x+1,-height),Vector2(3,height)),Color("#ba8054"))
			canvas.draw_rect(Rect2(base+Vector2(x,-height),Vector2(5,3)),BRASS)
		if count==2:
			# Short guard rail and a brass-edged ladder at the foot.
			canvas.draw_rect(Rect2(base+Vector2(34,-47),Vector2(29,3)),BRASS)
			for x in [34,62,74]:
				var h=9 if x==34 else 48
				canvas.draw_rect(Rect2(base+Vector2(x,-48),Vector2(3,h)),TIMBER)
				canvas.draw_rect(Rect2(base+Vector2(x,-48),Vector2(1,h)),BRASS)
			for y in range(-39,0,8):
				canvas.draw_rect(Rect2(base+Vector2(64,y),Vector2(10,2)),Color("#e9b67a"))

# Each atlas row holds a left and right furnishing in two 40 x 80 cells.
const SIDE_ROOMS=["yatak","ates","kule","kapiL","mutfak","kapiR","revir","su","bahce","atolye"]

# Reserve both side bays only if the props and their trim fit together.
func interior_scale_x() -> float:
	var width=(state.CW-2)*scale_factor.x/scale_factor.y
	if width<136:
		return width*scale_factor.y/92.0
	return minf(1.12,(width-46)/92.0)*scale_factor.y

func draw_side_furnishings(rect: Rect2, margin: float, kind: String, night: bool) -> void:
	var row=SIDE_ROOMS.find(kind)
	if row<0:
		return
	var unit=scale_factor.y/scale_factor.x
	var width=margin-unit
	var atlas=texture_for("res://assets/rooms/side_furnishings.svg")
	var cell=Vector2(atlas.get_size())/Vector2(2,SIDE_ROOMS.size())
	var tint=Color("#a4adc2") if night else Color("#ede6db")
	for side in range(2):
		var center=rect.position.x+width/2 if side==0 else rect.end.x-width/2
		var target=Rect2(center-width/2,rect.end.y-78,width,78)
		canvas.draw_texture_rect_region(atlas,target,Rect2(Vector2(side,row)*cell,cell),tint)

func draw_room(index: int, room: Dictionary, night: bool) -> void:
	var p=Vector2(state.room_x(index)-state.CW/2+1,state.floor_y(index)-96)
	var rect=Rect2(p,Vector2(state.CW-2,96))
	var kind=room.t if room.t!="" else room.b
	if kind=="":
		draw_empty(rect)
		if state.garage_active() and index in [3,5]:
			text_center("Sol çit" if index==3 else "Sağ çit",rect.get_center().x,p.y+16,10,Color("#bba990"))
	elif kind=="garaj":
		var bay=Rect2(p+Vector2(0,18),Vector2(rect.size.x,78))
		canvas.draw_texture_rect(texture_for("res://assets/rooms/garage.svg"),bay,false)
		var progress=(state.s.repair.step+state.s.repair.progress)/4.0
		canvas.draw_rect(Rect2(p.x,p.y+18,rect.size.x*progress,2),Color("#99c5a3"))
		if state.road_ready():
			canvas.draw_line(p+Vector2(44,58),p+Vector2(55,61),Color("#c48152"),3)
			polygon([p+Vector2(56,67),p+Vector2(68,60),p+Vector2(68,74)],Color("#ffda8866"))
		else:
			canvas.draw_line(p+Vector2(44,58),p+Vector2(55,39),Color("#ae724b"),3)
			canvas.draw_line(p+Vector2(51,46),p+Vector2(51,59),Color("#e6b97f"),0.8)
			for i in range(7):
				var t=fposmod(ambient*0.36+i/7.0,1.0)
				canvas.draw_circle(p+Vector2(48+t*4+sin(t*7),58-t*33),2+4*t,Color(0.8,0.78,0.7,0.22*(1-t)))
	else:
		# Extend the wall behind the furniture instead of stretching the whole illustration.
		var art_rect=Rect2(rect.get_center().x-46,p.y,92,96)
		var art_width=rect.size.x*scale_factor.x
		var furnishing_scale=Vector2(interior_scale_x(),scale_factor.y)
		var furnishing_origin=origin+Vector2(rect.get_center().x*(scale_factor.x-furnishing_scale.x),0)
		if 92*furnishing_scale.x<art_width-0.01:
			var wall=Color("#80583d") if kind=="kapiL" else Color(visuals.WALL[kind])
			var shade=wall.darkened(0.33 if night else 0.12)
			canvas.draw_rect(rect,shade)
			for y in range(20,96,14):
				canvas.draw_rect(Rect2(p+Vector2(0,y),Vector2(rect.size.x,1)),shade.darkened(0.14))
			var margin=(rect.size.x-92*furnishing_scale.x/scale_factor.x)*0.5
			var trim=scale_factor.y/scale_factor.x
			for x in [p.x+margin-trim,rect.end.x-margin]:
				canvas.draw_rect(Rect2(x,p.y,trim,96),TIMBER)
			draw_side_furnishings(rect,margin,kind,night)
		canvas.draw_set_transform(furnishing_origin,0,furnishing_scale)
		draw_interior(art_rect,kind,night)
		canvas.draw_set_transform(origin,0,scale_factor)
		# Keep the backdrop quieter than the moving foreground.
		canvas.draw_rect(rect,Color("#18242c51") if night else Color("#23272238"))
		if room.b!="":
			canvas.draw_rect(rect,Color(0.04,0.1,0.13,0.59))
			for y in [46,80]:
				canvas.draw_line(p+Vector2(4,y),p+Vector2(rect.size.x-4,y-8),BRASS,4,true)
		else:
			canvas.draw_set_transform(furnishing_origin,0,furnishing_scale)
			draw_room_effects(kind,art_rect.position)
			canvas.draw_set_transform(origin,0,scale_factor)
	if kind!="":
		draw_room_title(rect,room)
	if room.p>0:
		canvas.draw_rect(Rect2(p+Vector2(2,18),Vector2(rect.size.x-4,3)),OUTLINE)
		canvas.draw_rect(Rect2(p+Vector2(2,18),Vector2((rect.size.x-4)*minf(1,room.p),3)),Color("#85dbbd"))
	if selected_room==index:
		canvas.draw_rect(rect,Color("#ffce79"),false,2.6)

func draw_ladder() -> void:
	for floor_y in state.FY:
		var p=Vector2(state.LAD,floor_y-96)
		var shaft=Vector2(minf(scale_factor.x,scale_factor.y),scale_factor.y)
		canvas.draw_set_transform(origin+Vector2(state.LAD*(scale_factor.x-shaft.x),0),0,shaft)
		for side in [-1,1]:
			canvas.draw_rect(Rect2(state.LAD+side*8-1,p.y,3,96),Color(0.12,0.08,0.06,0.65))
		for y in range(7,96,13):
			canvas.draw_rect(Rect2(state.LAD-7,p.y+y,15,2.2),Color(0.68,0.55,0.41,0.54))
			canvas.draw_rect(Rect2(state.LAD-7,p.y+y,15,0.65),Color("#dabe8760"))
		canvas.draw_set_transform(origin,0,scale_factor)

func draw_room_title(rect: Rect2, room: Dictionary) -> void:
	var p=rect.position
	canvas.draw_rect(Rect2(p,Vector2(rect.size.x,18)),Color("#282824"))
	canvas.draw_rect(Rect2(p+Vector2(0,17),Vector2(rect.size.x,1)),Color("#645440"))
	var title=state.data.ROOM[room.t].n if room.t!="" else "Kuruluyor"
	if room.t=="garaj":
		title="Yola çık" if state.road_ready() else "Garaj   %d/4" % state.s.repair.step
	text_center(title,rect.get_center().x,p.y+13.5,11 if title.length()>10 else 12)

func draw_shelter(s: Dictionary,look: Dictionary) -> void:
	draw_roof(s,look)
	for i in range(s.rooms.size()):
		draw_room(i,s.rooms[i],s.night)
	draw_ladder()
	for floor_y in state.FY:
		canvas.draw_rect(Rect2(51,floor_y,298,4),Color("#38282a"))
		canvas.draw_rect(Rect2(51,floor_y,298,1.5),Color("#b58a61"))
		canvas.draw_rect(Rect2(58,floor_y-3,284,3),Color("#725039"))
		for x in [55,130,200,270,345]:
			canvas.draw_rect(Rect2(x-3,floor_y-2,7,7),Color("#27353b"))
			canvas.draw_circle(Vector2(x+0.5,floor_y+1.5),1.4,Color("#b5a581"))
	for side in ["L","R"]:
		var direction=-1 if side=="L" else 1
		var edge=state.XL if side=="L" else state.XR
		var strength=s.door[side]/state.door_max()
		canvas.draw_set_transform(origin+Vector2(edge,288)*scale_factor,0,Vector2(direction*scale_factor.x*0.5,scale_factor.y))
		draw_barricade(strength)
		canvas.draw_set_transform(origin,0,scale_factor)
		var label_x=edge+direction*21
		canvas.draw_rect(Rect2(label_x-17,215,34,3),Color("#302822"))
		canvas.draw_rect(Rect2(label_x-17,215,34*strength,3),Color("#e5b96d") if strength>0.3 else Color("#e57a59"))
		text_center("%%%d" % roundi(strength*100),label_x,211,10,Color("#ff958c") if strength<0.3 else INK)
		if s.p=="oyun":
			var count=state.side_count(side)
			var text="? zombi" if not s.night and state.ev()=="sis" else "%d zombi" % count
			text_center(text,label_x,309,9 if text.length()>7 else 10,Color("#ffc97a"))

func draw_speech(residents: Array) -> void:
	var font=ThemeDB.fallback_font
	var occupied: Array[Rect2]=[]
	var left=-origin.x/scale_factor.x+3
	var right=left+size.x/scale_factor.x-6
	var top=-origin.y/scale_factor.y+3
	for actor in residents:
		if actor.sayT<=0 or actor.say=="":
			continue
		var anchor=Vector2(actor.x,actor.y-71*actor_scale/scale_factor.y)
		if bed_hits.has(actor.id):
			anchor=bed_hits[actor.id].get_center()-Vector2(0,14)
		var unit=minf(scale_factor.x,scale_factor.y)
		var width=(font.get_string_size(actor.say,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+10)*unit/scale_factor.x
		var rect=Rect2(clampf(anchor.x-width/2,left,right-width),maxf(top,anchor.y-24),width,19)
		for i in range(occupied.size()):
			if not occupied.any(func(other):return other.intersects(rect.grow(1))):
				break
			rect.position.y-=21
			if rect.position.y<top:
				rect.position.y=anchor.y+8
		occupied.append(rect)
		var tip_x=clampf(anchor.x,rect.position.x+6,rect.end.x-6)
		var y=rect.end.y if rect.end.y<anchor.y else rect.position.y
		var tip=Vector2(tip_x,y+5 if y<anchor.y else y-5)
		polygon([Vector2(tip_x-4,y),Vector2(tip_x+4,y),tip],Color.WHITE)
		canvas.draw_rect(rect.grow_individual(-6,0,-6,0),Color.WHITE)
		canvas.draw_rect(rect.grow_individual(0,-6,0,-6),Color.WHITE)
		for x in [rect.position.x+6,rect.end.x-6]:
			for cy in [rect.position.y+6,rect.end.y-6]:
				canvas.draw_circle(Vector2(x,cy),6,Color.WHITE,true,-1,true)
		canvas.draw_set_transform(origin+rect.position*scale_factor,0,Vector2.ONE*unit)
		canvas.draw_string(font,Vector2(5,9.5*scale_factor.y/unit+4.5),actor.say,HORIZONTAL_ALIGNMENT_LEFT,-1,12,OUTLINE)
		canvas.draw_set_transform(origin,0,scale_factor)

func draw_barricade(strength: float) -> void:
	var iron=Color("#33322e")
	var steel=Color("#a39d88")
	var dark=Color("#271f19")
	canvas.draw_rect(Rect2(0,-3,54,5),Color("#100f0ccc"))
	for x in [9,43]:
		var top=-55 if x==9 else -59
		if strength<=0:
			top=-15 if x==9 else -9
		canvas.draw_rect(Rect2(x-5,top,10,-top),dark)
		canvas.draw_rect(Rect2(x-4,top,6,-top),Color("#755338"))
		canvas.draw_line(Vector2(x-4,top),Vector2(x-4,0),Color("#bd9160"),1.3)
		for y in [top+2,-6]:
			canvas.draw_rect(Rect2(x-6,y,12,5),iron)
			canvas.draw_rect(Rect2(x-6,y,12,1),steel)
			canvas.draw_circle(Vector2(x,y+2.5),1,steel)
	if strength>0:
		for wire in [0,5]:
			var a=Vector2(6,-54+wire)
			var b=Vector2(48,-58+wire)
			canvas.draw_line(a,b,iron,2.0,true)
			canvas.draw_line(a,b,steel,0.85,true)
			for i in range(4):
				var p=a.lerp(b,0.14+0.22*i)
				for dx in [-2,2]:
					canvas.draw_line(p+Vector2(dx,-3),p-Vector2(dx,-3),steel,1.1,true)
	var boards=["#936546","#70513b","#ae7d50","#825839","#a87952"]
	for i in range(5):
		var fallen=strength<=[0.0,0.4,0.2,0.8,0.6][i]
		var left=Vector2(1+i%3,-6-9*i)
		var right=Vector2(51-i%2,left.y+[0,-2,1,-1,-3][i])
		if fallen:
			left=Vector2(i*4,-2-i)
			right=Vector2(32+i*5,-1-(i%2)*8)
		var wood=Color(boards[i]).darkened(0.36 if fallen else 0.0)
		canvas.draw_line(left,right,dark,10,true)
		canvas.draw_line(left,right,wood,8,true)
		for n in [-3,1,3]:
			var grain=Vector2(0,n)
			canvas.draw_line(left+grain,right+grain,wood.lightened(0.27) if n==-3 else wood.darkened(0.19),1,true)
		if not fallen:
			for t in [0.15,0.84]:
				var nail=left.lerp(right,t)
				canvas.draw_circle(nail,1.6,dark)
				canvas.draw_circle(nail-Vector2(0.3,0.4),0.8,steel)
			if strength<0.6:
				var crack=left.lerp(right,0.5)
				canvas.draw_colored_polygon([crack+Vector2(-7,-5),crack+Vector2(4,3),crack-Vector2(1,5)],dark)
	if strength>0:
		var base=Vector2(8,-5)
		var end=Vector2(44,-44 if strength>0.6 else -23 if strength>0.2 else -9)
		canvas.draw_line(base,end,dark,8,true)
		canvas.draw_line(base,end,Color("#585952"),6,true)
		canvas.draw_line(base-Vector2.UP*2,end-Vector2.UP*2,iron,2,true)
		for t in [0.06,0.94]:
			canvas.draw_circle(base.lerp(end,t),1.6,steel)
		for i in range(3):
			var mark=base.lerp(end,0.32+i*0.14)
			canvas.draw_line(mark-Vector2(3,1),mark+Vector2(3,1),Color("#d29d49"),3,true)

func draw_person(x: Dictionary) -> void:
	var p=Vector2(x.x,x.y)
	var tick=state.s.run
	if not poses.has(x.id):
		var archetype=state.archetype(x.id)
		poses[x.id]=SurvivorPose.new(p,tick,x.id,archetype,state.character(archetype).s)
	var pose=poses[x.id]
	var on_floor=state.s.p=="goc" or state.FY.has(p.y)
	pose.update(p,tick,scale_factor/actor_scale,on_floor)
	var facing=x.dir
	if pose.climbing or pose.just_landed:
		facing=1
	elif pose.travel_side!=0:
		facing=pose.travel_side
	elif x.act=="otur":
		facing=-1
	elif not pose.walking and x.act=="vur" and x.get("aim",[]).size()==2:
		facing=-1 if x.aim[0]<x.x else 1
	elif not pose.walking and x.act=="cal" and x.job in [3,5]:
		facing=-1 if x.job==3 else 1
	if facing==0:
		facing=1
	# Lying on the ground or slumped against the fence.
	var tilt=0.0
	var base=p
	if x.act in ["yat","yer"]:
		tilt=-PI/2
		facing=1
		base=p+Vector2(18,-7)
	elif x.act=="uyukla":
		facing=-1 if x.x<200 else 1
		tilt=0.2*facing
	if on_floor and tilt==0:
		canvas.draw_set_transform(origin+p*scale_factor,0,Vector2(facing,1)*actor_scale)
		if x.id==selected_id:
			canvas.draw_line(Vector2(-12,1.6),Vector2(12,1.6),Color("#ffd284"),2,true)
		for side in [-1,1]:
			var sole=pose.sole_position(side,x.act=="otur")
			if is_zero_approx(sole.y):
				canvas.draw_rect(Rect2(sole+Vector2(-4,-0.5),Vector2(10,1.5)),Color(0.05,0.04,0.03,0.65))
	canvas.draw_set_transform(origin+base*scale_factor,tilt,Vector2(facing,1)*actor_scale)
	var repairing=x.act=="cal" and (x.job in [3,5] or state.s.rooms[x.job].t=="garaj" or state.s.rooms[x.job].b!="")
	var target=Vector2.ZERO
	if x.get("aim",[]).size()==2:
		target=(Vector2(x.aim[0],x.aim[1]+30-32*actor_scale/scale_factor.y)-p)*scale_factor*Vector2(facing,1)/actor_scale
	pose.draw(canvas,x,tick,ambient,repairing,target)
	canvas.draw_set_transform(origin,0,scale_factor)
	var head=p-Vector2(0,72*actor_scale/scale_factor.y)
	if x.hp<98:
		canvas.draw_rect(Rect2(head+Vector2(-11,-2),Vector2(22,3)),OUTLINE)
		canvas.draw_rect(Rect2(head+Vector2(-10,-1),Vector2(20*clampf(x.hp/100,0,1),1.5)),Color("#ff7450"))

func zombie_facing(z: Dictionary) -> int:
	if not z.k and z.x==state.LAD and z.y not in state.FY:
		return 0
	return -1 if z.dir<0 else 1

const ZOMBIE_COATS=[Color("#758360"),Color("#a55d47"),Color("#527885")]

func draw_zombie_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, coat: Color, tint: Color) -> void:
	var ink=Color("#29252a")*tint
	var skin=Color("#a6bc8a")*tint
	canvas.draw_polyline([shoulder,elbow,hand],ink,6.3,true)
	canvas.draw_line(elbow,hand,skin,4.3,true)
	canvas.draw_circle(shoulder,3.8,ink,true,-1,true)
	canvas.draw_circle(shoulder,2.9,coat*tint,true,-1,true)
	canvas.draw_line(shoulder,elbow,coat*tint,5.8,true)
	canvas.draw_line(elbow,elbow.lerp(shoulder,0.23),coat.darkened(0.28)*tint,6,true)
	canvas.draw_circle(hand,3.2,ink,true,-1,true)
	canvas.draw_circle(hand,2.3,skin,true,-1,true)

func draw_zombie(z: Dictionary) -> void:
	var tex=texture_for("res://assets/characters/%s.svg" % ("raider" if z.k else "zombie"))
	var p=Vector2(z.x,z.y)
	var facing=zombie_facing(z)
	var variant=int(z.id)%ZOMBIE_COATS.size()
	var coat: Color=ZOMBIE_COATS[variant]
	var tile=tex.get_width()/2.0 if tex else 0.0
	var region=Rect2(tile if facing==0 else 0,variant*tile*44/48,tile,tile*44/48)
	if tex and facing==0:
		# Anchor alternating hands and feet to the rung spacing.
		var grip=sin((z.y-state.FY[0])*PI/13)
		canvas.draw_set_transform(origin+p*scale_factor,0,Vector2.ONE*actor_scale)
		for side in [-1,1]:
			var hand=Vector2(side*8,-45+side*grip*9)
			var foot=Vector2(side*7,-7-side*grip*6)
			var elbow=Vector2(side*12,-38+side*grip*3)
			draw_zombie_arm(Vector2(side*6,-35),elbow,hand,coat,Color.WHITE)
			canvas.draw_line(Vector2(side*4,-21),foot,Color("#344749"),7,true)
			canvas.draw_line(foot+Vector2.LEFT*3,foot+Vector2.RIGHT*3,Color("#231f21"),4,true)
		canvas.draw_texture_rect_region(tex,Rect2(-24+grip,-61,48,44),region)
		canvas.draw_set_transform(origin,0,scale_factor)
	elif tex:
		var phase=state.s.run*(6.3 if z.act else 3.8)+z.id*2.7
		var impact=0.0
		for fighter in state.s.team:
			if fighter.act!="vur" or fighter.arm=="" or fighter.get("aim",[]).size()!=2:
				continue
			if Vector2(fighter.aim[0],fighter.aim[1]+30).distance_to(p)>3:
				continue
			var contact=0.42 if fighter.arm=="balta" else 0.34
			var age=SurvivorPose.attack_phase(fighter,state.s.run)-contact
			if age>=0:
				impact=maxf(impact,1-smoothstep(0.0,0.25,age))
		var lunge=pow(maxf(0,sin(phase)),3) if z.act else 0.0
		var lean=0.04+0.19*lunge-0.17*impact
		var sway=lean+sin(phase)*0.075
		var bounce=absf(cos(phase))*1.8 if not z.lurk else 0.0
		var tint=Color(1,1-0.31*impact,1-0.42*impact,0.7 if z.lurk else 1.0)
		var anchor=origin+(p+Vector2(facing*(3*lunge-3*impact),0))*scale_factor
		if z.k:
			canvas.draw_set_transform(anchor,sway*facing,Vector2(facing,1)*actor_scale)
			canvas.draw_texture_rect(tex,Rect2(-18,-67-bounce,39,67),false,tint)
		else:
			# Drive the shuffle by distance so a stopped zombie keeps its footing.
			var stride=z.x*facing*PI/18.0+z.id*2.7
			var walking=not z.act and not z.lurk
			var bob=absf(cos(stride))*1.6 if walking else bounce
			var mirror=Vector2(facing,1)*actor_scale
			canvas.draw_set_transform(anchor,0,mirror)
			for side in [-1,1]:
				var reach=side*sin(stride)*6 if walking else 0.0
				var lift=maxf(0,side*cos(stride))*4 if walking else 0.0
				var hip=Vector2(side*3,-22-bob)
				var knee=Vector2(side*3+reach*0.5+2,-12-lift)
				var foot=Vector2(side*3+reach,-2-lift)
				var cloth=Color("#344749" if side==1 else "#253539")*tint
				canvas.draw_line(hip,knee,cloth,6,true)
				canvas.draw_line(knee+Vector2.UP,foot,cloth,5,true)
				canvas.draw_line(foot+Vector2.LEFT*3,foot+Vector2.RIGHT*5,Color("#202b2d")*tint,4,true)
			canvas.draw_set_transform(anchor+Vector2.UP*(21+bob)*actor_scale,sway*facing,mirror)
			var drag=sin(stride)*2.5 if walking else sin(phase)*1.3
			var reach_out=5*lunge-3*impact
			draw_zombie_arm(Vector2(6,-14),Vector2(14,-13+drag),Vector2(22+reach_out,-16+drag),coat.darkened(0.24),tint)
			canvas.draw_texture_rect_region(tex,Rect2(-22,-39,48,44),region,tint)
			draw_zombie_arm(Vector2(-3,-13),Vector2(6,-8-drag),Vector2(16+reach_out,-8-drag-6*lunge),coat,tint)
		canvas.draw_set_transform(origin,0,scale_factor)
	if z.hp<z.max or z.id==state.s.get("focus",0):
		var head=p-Vector2(0,69*actor_scale/scale_factor.y)
		canvas.draw_rect(Rect2(head-Vector2(11,2),Vector2(22,4)),OUTLINE)
		canvas.draw_rect(Rect2(head-Vector2(10,1),Vector2(20*clampf(z.hp/z.max,0,1),2)),Color("#ff7450"))
	if z.id==state.s.get("focus",0):
		canvas.draw_circle(p+Vector2(0,-2),12,Color("#ffc97a"),false,2)
