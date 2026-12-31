extends Control
## SVG sprites and room furnishings were extracted from the supplied HTML.
## This renderer is independent of simulation; replace it freely during art production.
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
var origin=Vector2.ZERO
var scale_factor=1.0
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

func texture_for(path: String) -> Texture2D:
	if not textures.has(path):
		textures[path]=load(path) if ResourceLoader.exists(path) else null
	return textures[path]

func character_texture(id: String) -> Texture2D:
	var archetype=state.archetype(id)
	return texture_for("res://assets/characters/%s.svg" % archetype)

func view_transform() -> void:
	# On portrait screens crop unused sky, not rooms, so touch targets stay large.
	var framing_height=360.0 if size.x<size.y*1.6 else 446.0
	scale_factor=minf(size.x/404.0,size.y/framing_height)
	scale_factor=maxf(0.1,scale_factor)
	origin=Vector2(size.x/2-200*scale_factor,size.y-408*scale_factor)

func world_point(p: Vector2) -> Vector2:
	view_transform()
	return (p-origin)/scale_factor

func room_at(p: Vector2) -> int:
	if p.x<=state.XL or p.x>=state.XR or p.y<=92 or p.y>=390:
		return -1
	return mini(2,int((p.y-90)/100.0))*3+mini(2,int((p.x-state.XL)/state.CW))

func person_at(p: Vector2) -> String:
	var found=""
	var nearest=100.0
	for x in state.home():
		var dist=absf(p.x-x.x)
		if dist<17 and p.y<x.y+6 and p.y>x.y-74 and dist<nearest:
			found=x.id
			nearest=dist
	return found

func zombie_at(p: Vector2) -> int:
	for z in state.s.z:
		if absf(z.x-p.x)<22 and p.y<z.y+8 and p.y>z.y-76:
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
	var font=ThemeDB.fallback_font
	var w=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var p=Vector2(x-w/2,y)
	draw_string_outline(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,3,OUTLINE)
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func polygon(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),color)

func pine(x: float,h: float,c: Color) -> void:
	var y=290-h
	polygon([Vector2(x,y),Vector2(x+h*0.24,y+h*0.42),Vector2(x+h*0.14,y+h*0.42),
		Vector2(x+h*0.32,y+h*0.84),Vector2(x+h*0.05,y+h*0.84),Vector2(x+h*0.05,y+h),
		Vector2(x-h*0.05,y+h),Vector2(x-h*0.05,y+h*0.84),Vector2(x-h*0.32,y+h*0.84),
		Vector2(x-h*0.14,y+h*0.42),Vector2(x-h*0.24,y+h*0.42)],c)

func _draw() -> void:
	if state==null or visuals.is_empty():
		return
	view_transform()
	var s=state.s
	var left=-origin.x/scale_factor
	var top=-origin.y/scale_factor
	var width=size.x/scale_factor
	var height=size.y/scale_factor
	draw_set_transform(origin,0,Vector2.ONE*scale_factor)
	var look=visuals.LOOK.get(s.pl,visuals.LOOK.orman)
	var night=s.night
	var migrating=s.p=="goc"
	var sky1=Color("#081f29") if night else Color(look.d[0])
	var sky2=Color("#2b6470") if night else Color(look.d[1])
	for i in range(36):
		var a=lerpf(top,288,i/36.0)
		var b=lerpf(top,288,(i+1)/36.0)
		draw_rect(Rect2(left,a,width,b-a+1),sky1.lerp(sky2,i/35.0))
	draw_circle(Vector2(330 if night else 70, maxf(top+40,30) if night else 150),16 if night else 34,Color("#ffeed6") if night else Color("#ffe2a6"))
	if s.pl=="orman" or migrating:
		var x=left-40
		var i=0
		while x<left+width+40:
			pine(x,92+(i*37)%46,Color("#14404a") if night else Color(look.f))
			i+=1
			x+=26+(i*29)%18
		x=left-15
		i=0
		while x<left+width+40:
			pine(x,64+(i*37)%46,Color("#0e323a") if night else Color(look.n))
			i+=1
			x+=24+(i*29)%22
	else:
		for layer in range(2):
			var x=left
			var i=0
			while x<left+width:
				var w=26+(i*37)%34
				var y=(210 if layer==0 else 250)-(i*53)%(90 if layer==0 else 60)
				draw_rect(Rect2(x,y,w+1,288-y),Color("#15444f") if night and layer==0 else Color("#0f343e") if night else Color(look.f if layer==0 else look.n))
				x+=w
				i+=1
	draw_rect(Rect2(left,288,width,maxf(140,top+height-288)),Color("#1c2f33") if night else Color(look.e))
	draw_rect(Rect2(left,288,width,7),Color("#2c4a4f") if night else Color(look.g))
	if migrating:
		draw_rect(Rect2(left,294,width,46),Color("#4a4542"))
		for x in range(int(left),int(left+width),46):
			draw_line(Vector2(x,317),Vector2(x+26,317),Color("#ffe2a6"),2)
		text_center("%d. durak" % (s.no+1),200,255,22)
		if s.car>0:
			var vehicle=texture_for("res://assets/vehicles/%s.svg" % ("kamyonet" if s.car==1 else "minibus"))
			if vehicle:
				draw_texture_rect(vehicle,Rect2(235,232,115 if s.car==1 else 125,76),false)
		for i in range(s.team.size()):
			var x=s.team[i]
			var tex=character_texture(x.id)
			if tex:
				draw_texture_rect(tex,Rect2(65+i*25,250,38,67),false)
		return
	draw_shelter(s,look)
	if s.p=="sec":
		return
	for x in state.home():
		for y in state.home():
			if x.id<y.id and absf(x.x-y.x)<70 and absf(x.y-y.y)<10:
				var r=state.rel(x.id,y.id)
				if r:
					draw_line(Vector2(x.x,x.y-64),Vector2(y.x,y.y-64),Color("#8fdc9a") if r>0 else Color("#ff7450"),1.4,true)
	for z in s.z:
		draw_zombie(z)
	for x in state.home():
		draw_person(x)
	for fx in s.fx:
		if fx.k=="fire":
			var cx=35 if fx.side=="L" else 365
			draw_circle(Vector2(cx,273),29,Color(1,0.3,0.15,fx.t/1.1*0.6))
		elif fx.k=="num":
			text_center(str(fx.v),fx.x,fx.y-12*(1-fx.t),12,Color("#ffc97a"))
		elif fx.k=="die" or fx.k=="zdie":
			draw_circle(Vector2(fx.x,fx.y-3),8,Color(0.75,0.25,0.2,fx.t/2.0))
	if armed:
		text_center("Molotof: sol veya sağ tarafa tıkla",200,55,15,Color("#ffc97a"))

func draw_shelter(s: Dictionary,look: Dictionary) -> void:
	if look.get("open",0):
		for x in [57,150,245,336]:
			draw_rect(Rect2(x,91,7,201),Color("#6b4426"))
		draw_rect(Rect2(50,88,300,6),Color("#6b4426"))
		for i in range(3):
			var x=46+i*102
			polygon([Vector2(x,90),Vector2(x+52,64 if i!=1 else 58),Vector2(x+106,88)],Color("#c9a86a"))
		draw_rect(Rect2(52,290,296,108),Color("#2b1f18"))
	else:
		draw_rect(Rect2(50,80,300,14),Color(look.frame))
		draw_rect(Rect2(56,90,288,304),Color("#0d343d"))
		if s.pl=="okul":
			draw_rect(Rect2(176,52,48,30),Color("#8a4a3a"))
			draw_circle(Vector2(200,66),9,INK)
			draw_polyline(PackedVector2Array([Vector2(200,60),Vector2(200,67),Vector2(205,67)]),OUTLINE,2)
		elif s.pl=="benzin":
			draw_rect(Rect2(30,70,340,12),Color("#d9523f"))
			draw_rect(Rect2(30,78,340,4),INK)
		elif s.pl=="kopru":
			draw_polyline(PackedVector2Array([Vector2(-20,60),Vector2(200,20),Vector2(420,60)]),Color(look.frame),4)
	for i in range(9):
		var r=s.rooms[i]
		var p=Vector2(state.XL+state.CW*(i%3)+1,state.floor_y(i)-96)
		var rect=Rect2(p,Vector2(state.CW-2,96))
		var kind=r.t if r.t!="" else r.b
		var color=Color(visuals.WALL.get(r.t,"#1a3a42"))
		if look.get("open",0):
			color.a=0.34 if i>=3 and i<6 else 0.86
		draw_rect(rect,color)
		if r.t=="":
			draw_dashed_line(p+Vector2(5,5),p+Vector2(state.CW-7,5),Color("#4a7d88"),2,5)
			draw_dashed_line(p+Vector2(5,91),p+Vector2(state.CW-7,91),Color("#4a7d88"),2,5)
			draw_dashed_line(p+Vector2(5,5),p+Vector2(5,91),Color("#4a7d88"),2,5)
			draw_dashed_line(p+Vector2(state.CW-7,5),p+Vector2(state.CW-7,91),Color("#4a7d88"),2,5)
			if kind=="":
				var center=p+Vector2(state.CW/2,44)
				draw_line(center-Vector2(9,0),center+Vector2(9,0),Color("#8fc7d6"),4)
				draw_line(center-Vector2(0,9),center+Vector2(0,9),Color("#8fc7d6"),4)
		if kind!="":
			var texture=texture_for("res://assets/rooms/%s.svg" % kind)
			if texture!=null:
				draw_texture_rect(texture,Rect2(p-Vector2(0,2),Vector2(state.CW-2,98)),false,Color(1,1,1,1 if r.t!="" else 0.35))
		if i%3==1:
			var ladder=Color(0,0,0,0.3)
			draw_rect(Rect2(p+Vector2(37,0),Vector2(4,96)),ladder)
			draw_rect(Rect2(p+Vector2(51,0),Vector2(4,96)),ladder)
			for y in range(10,90,16):
				draw_rect(Rect2(p+Vector2(37,y),Vector2(18,3)),ladder)
		if r.p>0:
			draw_rect(Rect2(p+Vector2(6,20),Vector2((state.CW-14)*minf(1,r.p),3)),Color("#8fdc9a"))
		if selected_room==i:
			draw_rect(rect,Color("#ffc97a"),false,3)
		text_center(state.data.ROOM[r.t].n if r.t!="" else "Kuruluyor" if r.b!="" else "Boş yer",p.x+rect.size.x/2,p.y+15,13)
	for side in ["L","R"]:
		var px=state.XL-8 if side=="L" else state.XR-3
		var strength=s.door[side]/state.door_max()
		for j in range(5):
			if strength>j/5.0:
				draw_rect(Rect2(px,280-j*9,18,5),Color("#b88052"))
				if side=="R":
					polygon([Vector2(px+18,280-j*9),Vector2(px+24,282-j*9),Vector2(px+18,285-j*9)],Color("#c99f6b"))
		draw_rect(Rect2(px+(5 if side=="L" else 0),241,5,48),Color("#6b4426") if strength>0 else Color("#352821"))
		text_center("%d/%d" % [roundi(s.door[side]),int(state.door_max())],px-6 if side=="L" else px+20,209,13,Color("#ff958c") if strength<0.3 else INK)
		if s.p=="oyun":
			var count=state.side_count(side)
			var text="? zombi" if not s.night and state.ev()=="sis" else "%d zombi" % count
			text_center(text,px-15 if side=="L" else px+28,306,13,Color("#ffc97a"))

func draw_person(x: Dictionary) -> void:
	var tex=character_texture(x.id)
	var p=Vector2(x.x,x.y)
	var h=67.0
	if x.id==selected_id:
		draw_circle(p+Vector2(0,-2),13,Color("#ffc97a"),false,2)
	if tex!=null:
		if x.act=="uyu":
			draw_set_transform(origin+p*scale_factor, -PI/2,Vector2.ONE*scale_factor)
			draw_texture_rect(tex,Rect2(-19,-h,38,h),false)
			draw_set_transform(origin,0,Vector2.ONE*scale_factor)
		else:
			var bob=sin(state.s.run*9+x.x)*1.2 if x.act=="cal" or x.st=="git" or x.st=="kos" else 0.0
			draw_texture_rect(tex,Rect2(p+Vector2(-19,-h+bob),Vector2(38,h)),false)
	if x.hp<98:
		draw_rect(Rect2(p+Vector2(-13,-73),Vector2(26,3)),OUTLINE)
		draw_rect(Rect2(p+Vector2(-12,-72),Vector2(24*clampf(x.hp/100,0,1),1.5)),Color("#ff7450"))
	if x.sayT>0:
		text_center(x.say,p.x,p.y-78,11)
	if x.get("act","")=="vur" and x.get("aim",[]).size()==2:
		var target=Vector2(x.aim[0],x.aim[1])
		draw_line(p+Vector2(0,-28),target,Color("#ffe2a6") if x.get("shot",false) else Color("#c7a276"),1.2,true)

func draw_zombie(z: Dictionary) -> void:
	var tex=texture_for("res://assets/characters/%s.svg" % ("raider" if z.k else "zombie"))
	var p=Vector2(z.x,z.y)
	if tex!=null:
		draw_texture_rect(tex,Rect2(p+Vector2(-19,-67),Vector2(38,67)),false,Color(1,1,1,0.7 if z.lurk else 1.0))
	draw_rect(Rect2(p+Vector2(-13,-73),Vector2(26,4)),OUTLINE)
	draw_rect(Rect2(p+Vector2(-12,-72),Vector2(24*clampf(z.hp/z.max,0,1),2)),Color("#ff7450"))
	if z.id==state.s.get("focus",0):
		draw_circle(p+Vector2(0,-2),12,Color("#ffc97a"),false,2)
