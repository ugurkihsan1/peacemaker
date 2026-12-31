extends RefCounted
## Per-survivor presentation state. Strides follow distance travelled, even in slow motion.
const SLEEVES = {
	"defne": "#e9f1ee", "kemal": "#6b4a3a", "zeynep": "#ffc23d",
	"ferit": "#c93a35", "nilgun": "#f3e3c8", "can": "#3d6fa8",
	"yusuf": "#7f8f3d", "elif": "#8a5aa0", "riza": "#2b2b33", "hatice": "#4f8a83",
}
const BOOT = Color("#101b23")
const PANTS = Color("#283b49")
var previous: Vector2
var last_tick: float
var stride: float
var offset: float
var walking := false
var climbing := false
var sleeve: Color
var skin: Color

func _init(point: Vector2, tick: float, id: String, archetype: String, tone: String) -> void:
	previous = point
	last_tick = tick
	offset = (id.hash() % 997) * 0.01
	stride = offset
	sleeve = Color(SLEEVES.get(archetype, "#507e84"))
	skin = Color(tone)

func update(point: Vector2, tick: float) -> void:
	if tick == last_tick:
		return
	var delta = point - previous
	walking = delta.length_squared() > 0.0001 and delta.length() < 20
	climbing = walking and absf(delta.y) > absf(delta.x)
	if walking:
		stride += delta.length() * TAU / (32.0 if climbing else 39.0)
	previous = point
	last_tick = tick

func draw_leg(canvas: CanvasItem, side: int, hip: Vector2, swing: float, seated: bool) -> void:
	var foot = Vector2(side * 4.0, -2)
	var bend = 0.0
	if walking:
		var lift = maxf(0.0, side * cos(stride))
		foot += Vector2(side * swing * 7, -lift * 5)
		bend = lift * 4
	if climbing:
		foot = Vector2(side * 5.0, -8.0 - side * swing * 6)
		bend = side * 5
	if seated:
		foot.x += 7
		bend = 5
	var knee = (hip + foot) / 2 + Vector2(bend, -bend * 0.4)
	canvas.draw_line(hip, knee, PANTS, 5, true)
	canvas.draw_circle(knee, 2.5, PANTS, true, -1, true)
	canvas.draw_line(knee, foot, PANTS, 4.5, true)
	canvas.draw_line(foot + Vector2(-3,0), foot + Vector2(4,0), BOOT, 3.4, true)

func draw_arm(canvas: CanvasItem, shoulder: Vector2, side: int, swing: float, action: String, beat: float, repairing: bool) -> void:
	var hand = shoulder + Vector2(side * 4, 16)
	var elbow = shoulder + Vector2(side * 3, 8)
	if climbing:
		hand = shoulder + Vector2(side * 2, -8 + side * swing * 8)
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
	canvas.draw_circle(hand, 2.6, skin, true, -1, true)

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

func draw(canvas: CanvasItem, texture: Texture2D, actor: Dictionary, tick: float, ambient: float, repairing: bool, target: Vector2) -> void:
	var action: String = actor.act
	var breath = sin(ambient * 2.45 + offset)
	var beat = tick * (10.0 if action == "vur" else 5.5) + offset
	var swing = sin(stride)
	var seated = action == "otur"
	var attacking=action=="vur" and actor.arm!="" and actor.get("aim",[]).size()==2
	var phase=attack_phase(actor,tick) if attacking else 0.0
	var hip = Vector2(0, -18)
	var lean = 0.6 * sin(ambient * 1.6 + offset)
	if walking:
		hip.y -= absf(cos(stride)) * 1.9
		lean = 1.8 if not climbing else swing
	elif seated:
		hip.y += 8
	elif action == "cal" or action == "vur":
		lean = 2.8 + sin(beat) * 2.4
		hip.y += 1.2 * sin(beat)
	if attacking:
		var drive=smoothstep(0.22,0.43,phase)-smoothstep(0.45,0.83,phase)
		lean=-1+drive*6 if actor.arm=="balta" else 3-drive*3
		hip.y+=2+drive
	var shoulder = hip + Vector2(lean, -18.5 + breath * 0.85)
	for side in [-1, 1]:
		draw_leg(canvas, side, hip + Vector2(side * 2.6,0), swing, seated)
	if not attacking:
		draw_arm(canvas, shoulder - Vector2(6,0), -1, swing, action, beat, false)
	# Use the costume and head regions of the original 84 x 146 sprites.
	canvas.draw_texture_rect_region(texture, Rect2(shoulder.x - 6.5, shoulder.y - 3, 13, hip.y - shoulder.y + 4), Rect2(27,58,26,50))
	if not attacking:
		draw_arm(canvas, shoulder + Vector2(6,0), 1, swing, action, beat, repairing)
	var glance = sin(ambient * 1.1 + offset) * 0.8
	canvas.draw_texture_rect_region(texture, Rect2(shoulder + Vector2(-15 + glance,-31), Vector2(30,29)), Rect2(10,0,60,58))
	if attacking:
		draw_attack(canvas,actor,shoulder,target,phase)
