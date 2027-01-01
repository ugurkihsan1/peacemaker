extends RefCounted
## Per-survivor presentation state. Strides follow distance travelled, even in slow motion.
const SLEEVES = {
	"defne":"#d7e4da", "kemal":"#846047", "zeynep":"#dfa143", "ferit":"#ac463c", "nilgun":"#e5cfab",
	"can":"#426e88", "yusuf":"#879055", "elif":"#80628a", "riza":"#42454d", "hatice":"#568078",
}
const SHEETS=[preload("res://assets/characters/survivors_a.png"),preload("res://assets/characters/survivors_b.png")]
# Front, profile and back have slightly different baselines in the painted sheets.
const HEADS=[
	[Rect2(46,4,229,302),Rect2(334,0,295,308),Rect2(690,4,237,306)],
	[Rect2(34,330,259,300),Rect2(340,328,286,304),Rect2(685,334,256,278)],
	[Rect2(37,638,289,322),Rect2(323,638,321,330),Rect2(697,642,244,328)],
	[Rect2(37,972,250,298),Rect2(334,976,289,288),Rect2(685,976,250,280)],
	[Rect2(37,1280,247,312),Rect2(320,1282,318,332),Rect2(682,1282,253,336)],
	[Rect2(25,8,283,306),Rect2(328,12,289,300),Rect2(661,14,280,286)],
	[Rect2(43,328,241,310),Rect2(322,332,313,304),Rect2(679,332,253,288)],
	[Rect2(13,650,301,298),Rect2(325,654,301,292),Rect2(658,656,295,280)],
	[Rect2(52,958,229,312),Rect2(337,958,292,312),Rect2(685,960,232,294)],
	[Rect2(34,1280,268,318),Rect2(325,1284,313,320),Rect2(670,1284,262,302)]
]
const ROWS=["defne","kemal","zeynep","ferit","nilgun","can","yusuf","elif","riza","hatice"]
static func portrait(archetype: String) -> AtlasTexture:
	var index=maxi(0,ROWS.find(archetype))
	var face=AtlasTexture.new()
	face.atlas=SHEETS[0 if index<5 else 1]
	face.region=HEADS[index][0]
	face.filter_clip=true
	return face

var row: int
var travel_side := 0
var just_landed := false
const BOOT = Color("#201d1e")
const PANTS = Color("#354140")
const STRIDE_LENGTH=32.0
var build: float
var previous: Vector2
var last_tick: float
var stride: float
var offset: float
var walking := false
var climbing := false
var sleeve: Color
var skin: Color

func _init(point: Vector2, tick: float, id: String, archetype: String, tone: String) -> void:
	row = maxi(0,ROWS.find(archetype))
	previous = point
	last_tick = tick
	offset = (id.hash() % 997) * 0.01
	stride = offset
	build = {"ferit":1.2,"kemal":1.08,"zeynep":0.94,"riza":1.08}.get(archetype,1.0)
	sleeve = Color(SLEEVES.get(archetype, "#507e84")).lerp(Color("#504b42"),0.19)
	skin = Color(tone)

func update(point: Vector2, tick: float, units_per_step: Vector2, on_floor: bool) -> void:
	if tick == last_tick:
		climbing = not on_floor
		return
	var delta = point - previous
	walking = delta.length_squared() > 0.0001 and delta.length() < 20
	just_landed = on_floor and climbing and absf(delta.y)>absf(delta.x)
	climbing = not on_floor
	walking = walking and (climbing or absf(delta.x)>absf(delta.y))
	travel_side = int(signf(delta.x)) if walking and not climbing else 0
	if walking:
		stride += (delta * units_per_step).length() * TAU / STRIDE_LENGTH
	previous = point
	last_tick = tick

# Local y=0 is the floor surface. A planted boot moves opposite the body
# at exactly its horizontal speed for the first half of each stride.
func sole_position(side: int, seated: bool) -> Vector2:
	if climbing:
		return Vector2(side*5,-7-side*sin(stride)*6)
	if seated:
		return Vector2(6+side*4,0)
	if not walking:
		return Vector2(side*4.3*build,0)
	var phase=fposmod(stride/TAU+(0.5 if side<0 else 0.0),1.0)
	var reach=STRIDE_LENGTH/4.0
	if phase<0.5:
		return Vector2(reach-phase*STRIDE_LENGTH,0)
	var t=(phase-0.5)*2
	return Vector2(lerpf(-reach,reach,smoothstep(0,1,t)),-5*sin(t*PI))

func draw_leg(canvas: CanvasItem, side: int, hip: Vector2, seated: bool) -> void:
	var sole=sole_position(side,seated)
	var ankle=sole+Vector2(0,-3)
	var bend=5.0 if seated else side*3.5 if climbing else 1.1-sole.y*0.7
	var knee=hip.lerp(ankle,0.51)+Vector2(bend,-bend*0.3)
	var color=PANTS.darkened(0.24) if side<0 else PANTS
	canvas.draw_polyline(PackedVector2Array([hip,knee,ankle]),color,6.1*build,true)
	canvas.draw_circle(knee,3*build,color,true,-1,true)
	var rim=Vector2(-2*build,0)
	canvas.draw_polyline([hip+rim,knee+rim,ankle+rim],color.lightened(0.14),1.1,true)
	canvas.draw_line(knee-rim,knee+rim+Vector2(0,2),color.darkened(0.45),1.2,true)
	if climbing:
		canvas.draw_rect(Rect2(sole-Vector2(3,6),Vector2(6,6)),BOOT)
		return
	canvas.draw_colored_polygon(PackedVector2Array([sole+Vector2(-3,-6),sole+Vector2(2,-6),
		sole+Vector2(3,-3),sole+Vector2(5,-2),sole+Vector2(5,0),sole+Vector2(-3,0)]),BOOT)
	canvas.draw_line(sole+Vector2(-2,-4),sole+Vector2(2,-4),Color("#89674e"),1.1)

func draw_arm(canvas: CanvasItem, shoulder: Vector2, side: int, swing: float, action: String, beat: float, repairing: bool) -> void:
	var hand = shoulder + Vector2(side * 1.5, 19.5)
	var elbow = shoulder + Vector2(side * 2, 10)
	if climbing:
		hand = shoulder + Vector2(side * 4, -9 + side * swing * 8)
		elbow = shoulder + Vector2(side * 7, 3 + side * swing * 5)
	elif walking:
		hand += Vector2(-side * swing * 8, -absf(swing) * 3)
		elbow.x -= side * swing * 4
	elif action == "cal" or action == "vur":
		var reach = 0.5 + 0.5 * sin(beat + side * 0.8)
		hand = shoulder + Vector2(8 + reach * 10, 11 * reach - 4 if action == "cal" else -1)
		elbow = shoulder + Vector2(5 + reach * 4, 7 - reach * 3)
	elif action == "ye" and side == 1:
		hand = shoulder + Vector2(-4, 1 + sin(beat) * 8)
		elbow = shoulder + Vector2(6,5)
	elif action == "otur":
		hand = shoulder + Vector2(7,12)
	var cloth = sleeve.darkened(0.2) if side == -1 else sleeve
	canvas.draw_line(shoulder, elbow, cloth, 5.2, true)
	canvas.draw_circle(elbow, 2.6, cloth, true, -1, true)
	canvas.draw_line(elbow, hand, cloth, 4.5, true)
	canvas.draw_line(shoulder-Vector2(1,0),elbow-Vector2(1,0),cloth.lightened(0.17),1.2,true)
	canvas.draw_line(hand.lerp(elbow,0.2),hand.lerp(elbow,0.4),cloth.darkened(0.18),5.1,true)
	if repairing and side == 1:
		var direction = Vector2.UP.rotated(0.35 + sin(beat + 0.8) * 0.95)
		var head = hand + direction * 10
		var crossbar = direction.orthogonal() * 4
		canvas.draw_line(hand - direction * 3, head, Color("#da9757"), 2.5, true)
		canvas.draw_line(head - crossbar, head + crossbar, Color("#c2cfd0"), 4.5, true)
		if sin(beat + 0.8) > 0.95:
			for spark in [-1, 0, 1]:
				var ray = Vector2.RIGHT.rotated(spark * 0.65 - 0.6)
				canvas.draw_line(head + ray * 4, head + ray * 7, Color("#ffd681"), 1.5, true)
	canvas.draw_line(hand,hand+(hand-elbow).normalized()*3.3,skin.darkened(0.18),3.5,true)

static func attack_phase(actor: Dictionary, tick: float) -> float:
	var period=0.82 if actor.arm=="tufek" else 0.46 if actor.arm=="tabanca" else 0.72
	return fposmod(tick/period+(actor.id.hash()%997)/997.0,1.0)

func grip(canvas: CanvasItem, joint: Vector2, hand: Vector2, side: int) -> void:
	var elbow=joint.lerp(hand,0.48)+Vector2(-2,clampf(12-joint.distance_to(hand)*0.42,2,9))
	var cloth=sleeve if side==1 else sleeve.darkened(0.23)
	canvas.draw_polyline(PackedVector2Array([joint,elbow,hand]),cloth,5,true)
	canvas.draw_circle(hand,2.7,skin,true,-1,true)

func draw_attack(canvas: CanvasItem, actor: Dictionary, shoulder: Vector2, target: Vector2, phase: float) -> void:
	var steel=Color("#b4c6ca")
	var wood=Color("#ba7349")
	var back=shoulder-Vector2(5,0)
	var front=shoulder+Vector2(5,0)
	if actor.arm=="balta":
		# Raise slowly, cut through the target, then recover.
		var swing=smoothstep(0.22,0.49,phase)-smoothstep(0.55,1.0,phase)
		var hand=front+Vector2(4+7*swing,-12+19*swing)
		var axis=Vector2.UP.rotated(0.08+1.83*swing)
		var head=hand+axis*15
		var blade=axis.rotated(PI/2)
		grip(canvas,back,hand-axis*5,-1)
		canvas.draw_line(hand-axis*8,head+axis*3,BOOT,4.5,true)
		canvas.draw_line(hand-axis*8,head+axis*3,wood,2.8,true)
		canvas.draw_colored_polygon(PackedVector2Array([head-axis*3-blade*3,head+axis*3-blade*3,head+axis*5+blade*7,head-axis*5+blade*7]),steel)
		canvas.draw_line(head-axis*5+blade*7,head+axis*5+blade*7,Color.WHITE,1.6,true)
		grip(canvas,front,hand,1)
		if phase>0.29 and phase<0.49:
			canvas.draw_arc(hand,19,axis.angle()-0.95,axis.angle(),12,Color(1,0.85,0.59,0.55),1.7,true)
		return
	var rifle=actor.arm=="tufek"
	var kick=smoothstep(0.32,0.39,phase)-smoothstep(0.39,0.68,phase)
	var pivot=shoulder+Vector2(1,1)
	var axis=pivot.direction_to(target).rotated(-kick*(0.13 if rifle else 0.22))
	var down=axis.rotated(PI/2)
	var hand=pivot+axis*((9 if rifle else 12)-3*kick)
	var tip=hand+axis*(21 if rifle else 10)
	grip(canvas,back,hand+axis*(8 if rifle else 1)+down*2,-1)
	if rifle:
		canvas.draw_line(pivot-axis*2,hand+axis*11,wood,5.5,true)
	canvas.draw_line(hand+down*6,hand-down*2,BOOT,4,true)
	canvas.draw_line(hand-axis*3,tip,BOOT,5,true)
	canvas.draw_line(hand-axis*2-down,tip-down,steel,1.6,true)
	grip(canvas,front,hand+down*2,1)
	if phase>=0.32 and phase<0.43:
		var flash=Color("#ffcf79")
		canvas.draw_circle(tip,8,Color(1,0.64,0.24,0.22))
		canvas.draw_colored_polygon(PackedVector2Array([tip+down*3,tip+axis*9,tip-down*3]),flash)
		if (target-tip).dot(axis)>10:
			canvas.draw_line(tip+axis*5,target,Color(1,0.87,0.61,0.65),1,true)

func draw_back(canvas: CanvasItem, shoulder: Vector2, hip: Vector2) -> void:
	var width=16*build
	var coat=Rect2(shoulder.x-width/2,shoulder.y-3,width,hip.y-shoulder.y+5)
	canvas.draw_rect(coat,sleeve)
	canvas.draw_rect(Rect2(coat.position,Vector2(3,coat.size.y)),sleeve.darkened(0.18))
	canvas.draw_rect(Rect2(coat.position.x,coat.end.y-3,width,3),sleeve.darkened(0.23))
	var center=coat.get_center()
	match ROWS[row]:
		"defne":
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				canvas.draw_line(center-axis*4,center+axis*4,Color("#b94b3a"),2.5)
		"zeynep":
			canvas.draw_rect(Rect2(center-Vector2(5,4),Vector2(10,8)),Color("#fff0c8"))
			canvas.draw_line(center-Vector2(0,3),center+Vector2(0,3),BOOT,2)
		"nilgun","yusuf":
			var strap=Color("#98424b") if ROWS[row]=="nilgun" else Color("#384e50")
			for side in [-1,1]:
				canvas.draw_line(center+Vector2(5*side,-10),center+Vector2(4*side,4),strap,2.5)
			canvas.draw_line(center+Vector2(-8,4),center+Vector2(8,4),strap,3)
		"can","riza":
			canvas.draw_line(center+Vector2(-7,8),center+Vector2(7,-10),Color("#764633"),3.5)

func draw_jacket(canvas: CanvasItem, shoulder: Vector2, hip: Vector2, width: float, profile: bool) -> void:
	var seam=shoulder+Vector2(width*0.65 if profile else 0,0)
	var waist=hip+Vector2(seam.x-shoulder.x,0)
	var shade=sleeve.darkened(0.44)
	var collar=Color("#393533") if row!=1 else Color("#cebe9e")
	for side in [-1,1]:
		var outer=shoulder+Vector2(width*side,-1)
		var hem=hip+Vector2(width*side,2)
		var fold=outer.lerp(hem,0.62)-Vector2(side,0)
		var dye=sleeve.darkened(0.17 if side<0 else 0.05)
		canvas.draw_colored_polygon([seam-Vector2(0,3),outer,fold,hem,waist+Vector2(0,2)],dye)
		canvas.draw_line(outer,fold,shade,1.2,true)
		canvas.draw_line(hem,waist+Vector2(0,2),shade,2,true)
		canvas.draw_line(fold,waist-Vector2(0,4),shade,0.8,true)
		canvas.draw_line(outer,seam-Vector2(0,3),dye.lightened(0.2),1.7,true)
	canvas.draw_line(seam,waist,shade,1.3,true)
	canvas.draw_colored_polygon([seam+Vector2(-4,-2),seam+Vector2(3,-2),seam+Vector2(0,7)],collar)
	if row in [2,4,5,6,8]:
		var strap=Color("#503729") if row!=4 else Color("#753b3a")
		canvas.draw_line(shoulder+Vector2(width-2,-2),hip-Vector2(width,3),strap,2.6,true)
		canvas.draw_rect(Rect2(hip-Vector2(width+1,7),Vector2(6,7)),strap)
		canvas.draw_rect(Rect2(hip-Vector2(width,6),Vector2(4,1.5)),Color("#b09768"))
	elif row==0:
		var badge=shoulder+Vector2(3.5,7)
		for axis in [Vector2.DOWN,Vector2.RIGHT]:
			canvas.draw_line(badge-axis*2.5,badge+axis*2.5,Color("#a33c31"),1.8,true)
	else:
		canvas.draw_line(shoulder+Vector2(1,8),shoulder+Vector2(width-1,7),shade,2,true)
		for i in range(3):
			canvas.draw_circle(seam.lerp(waist,0.45+i*0.21),0.7,Color("#c7ae86"))

func draw(canvas: CanvasItem, actor: Dictionary, tick: float, ambient: float, repairing: bool, target: Vector2) -> void:
	var action: String = actor.act
	var breath = sin(ambient * 2.45 + offset)
	var beat = tick * (10.0 if action == "vur" else 5.5) + offset
	var swing = sin(stride) if climbing else cos(stride)
	var seated = action == "otur"
	var rear=climbing or just_landed
	var attacking=not rear and action=="vur" and actor.arm!="" and actor.get("aim",[]).size()==2
	var profile=travel_side!=0 or attacking or seated or repairing
	var phase=attack_phase(actor,tick) if attacking else 0.0
	var hip = Vector2(0, -26)
	var lean = 0.6 * sin(ambient * 1.6 + offset)
	if walking:
		hip.y -= absf(sin(stride)) * 1.35
		lean = 1.8 if not climbing else swing
	elif seated:
		hip.y += 13
	elif action == "cal" or action == "vur":
		lean = 2.8 + sin(beat) * 2.4
		hip.y += 1.2 * sin(beat)
	if attacking:
		var drive=smoothstep(0.22,0.43,phase)-smoothstep(0.45,0.83,phase)
		lean=-1+drive*6 if actor.arm=="balta" else 3-drive*3
		hip.y+=2+drive
	if seated:
		for edge in [-7,4]:
			canvas.draw_rect(Rect2(edge,-11,3,11),Color("#573928"))
		canvas.draw_rect(Rect2(-10,-13,20,4),Color("#b57f50"))
	var shoulder = hip + Vector2(lean, -20.5 + breath * 0.55)
	for side in [-1, 1]:
		draw_leg(canvas, side, hip + Vector2(side * (1.4 if walking and not climbing else 3.0)*build,0), seated)
	var half_width=5.8 if profile and not rear else 7.2
	half_width*=build
	var arm_span=2.0 if walking and not climbing else 7*build
	if not attacking:
		draw_arm(canvas,shoulder-Vector2(arm_span,0),-1,swing,action,beat,false)
	if rear:
		draw_arm(canvas,shoulder+Vector2(arm_span,0),1,swing,action,beat,false)
		draw_back(canvas,shoulder,hip)
	else:
		draw_jacket(canvas,shoulder,hip,half_width,profile)
		if not attacking:
			draw_arm(canvas,shoulder+Vector2(arm_span,0),1,swing,action,beat,repairing)
	canvas.draw_rect(Rect2(shoulder+Vector2(-3,-6),Vector2(6,6)),skin.darkened(0.13))
	var view=2 if rear else 1 if profile else 0
	var src: Rect2=HEADS[row][view]
	var height=17.5 if row in [2,4,6,7] else 16.5
	var width=height*src.size.aspect()
	var glance=1.4 if view==1 else 0.0 if rear else sin(ambient*1.1+offset)*0.48
	var head=Rect2(shoulder+Vector2(glance-width/2,-height-1.8),Vector2(width,height))
	canvas.draw_texture_rect_region(SHEETS[0 if row<5 else 1],head,src)
	if attacking:
		draw_attack(canvas,actor,shoulder,target,phase)
