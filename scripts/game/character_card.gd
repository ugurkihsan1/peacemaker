extends Button
## Touch-friendly roster tile. Only active gameplay cards can be dragged.
var record: Dictionary = {}
var cdata: Dictionary = {}
var portrait: Texture2D

func _enter_tree() -> void:
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

var model
var mode = "sec"
var active = false
var compact = false
var transferring = false
var weapon_button: Button
var inspect_button: Button
signal inspect_pressed(id: String)
signal weapon_pressed(id: String)
const WEAPONS={
	"balta":preload("res://assets/hud/axe.svg"),
	"tabanca":preload("res://assets/hud/pistol.svg"),
	"tufek":preload("res://assets/hud/rifle.svg")
}

const TEXT = Color("#f0eadb")
const SECONDARY = Color("#c6beae")
const GOLD = Color("#dcb275")
const MINT = Color("#b5bd8f")
const METER_COLORS = [Color("#d77a60"), GOLD, Color("#91adb8"), MINT]

func _ready() -> void:
	custom_minimum_size.y = 82 if mode == "sec" else 96 if compact else 142
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	if mode=="oyun":
		size_flags_vertical=Control.SIZE_EXPAND_FILL
		custom_minimum_size.y=116
		accessibility_name=cdata.n+" · "+cdata.j
		inspect_button=Button.new()
		inspect_button.text="İncele  ›"
		inspect_button.accessibility_name=cdata.n+" · İncele"
		inspect_button.add_theme_font_size_override("font_size",19)
		for state in ["normal","hover","pressed"]:
			var plate=StyleBoxFlat.new()
			plate.set_corner_radius_all(8)
			plate.bg_color=Color("#122421") if state=="normal" else Color("#39544b")
			inspect_button.add_theme_stylebox_override(state,plate)
		inspect_button.add_theme_color_override("font_color",GOLD)
		add_child(inspect_button)
		inspect_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		inspect_button.offset_left=8
		inspect_button.offset_right=-8
		inspect_button.offset_top=-52
		inspect_button.offset_bottom=-7
		inspect_button.pressed.connect(func():inspect_pressed.emit(record.id))
		if record.arm in WEAPONS:
			weapon_button=Button.new()
			weapon_button.icon=WEAPONS[record.arm]
			weapon_button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
			weapon_button.tooltip_text=model.data.ARM[record.arm].n+" · Aktar"
			weapon_button.accessibility_name=weapon_button.tooltip_text
			for state in ["normal","hover","pressed","disabled"]:
				var box=StyleBoxFlat.new()
				box.set_corner_radius_all(3)
				box.bg_color=Color("#191917") if state in ["normal","disabled"] else Color("#544439")
				weapon_button.add_theme_stylebox_override(state,box)
			add_child(weapon_button)
			weapon_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			weapon_button.offset_left=-51
			weapon_button.offset_right=-5
			weapon_button.offset_top=5
			weapon_button.offset_bottom=51
			weapon_button.disabled=record.st=="out"
			weapon_button.pressed.connect(func():weapon_pressed.emit(record.id))

func caption(value: String, x: float, baseline: float, width: float, font_size: int, color: Color, centered := false, bold := false) -> void:
	var font = get_theme_font("font", "Title" if bold else "Label")
	var alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	var line = TextLine.new()
	line.add_string(value, font, font_size)
	line.width = width
	line.alignment = alignment
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.draw(get_canvas_item(),Vector2(x,baseline-line.get_line_ascent()),color)

func draw_portrait(center: Vector2, radius: float) -> void:
	draw_circle(center,radius,Color("#926342") if active else Color("#49473f"),true,-1,true)
	if portrait:
		var extent=portrait.get_size()
		extent*=radius*2.0/maxf(extent.x,extent.y)
		draw_texture_rect(portrait,Rect2(center-extent/2,extent),false)

func _draw() -> void:
	if cdata.is_empty():
		return
	var w = size.x
	if mode == "sec":
		draw_portrait(Vector2(42,41),32)
		caption(cdata.n,89,36,w-120,25,Color("#1c2825"),false,true)
		caption(cdata.j,89,61,w-91,17,Color("#39413a"))
		if active:
			var mark=Vector2(w-22,21)
			draw_arc(mark,13,0,TAU,32,Color("#ab381b"),2,true)
			draw_polyline(PackedVector2Array([mark+Vector2(-7,-1),mark+Vector2(-2,5),mark+Vector2(10,-10)]),Color("#ab381b"),3,true)
		return
	var task = "Geliyor" if active else "Kalıyor"
	var values = [record.hp,record.tok,record.en,record.mor]
	var base = size.y - 56
	if mode=="oyun":
		draw_survivor(values)
		return
	if compact:
		draw_portrait(Vector2(w/2-18,26),20)
		base = 66
	else:
		draw_portrait(Vector2(w/2,32),28)
	caption(cdata.n,3,base,w-6,18,GOLD if active else TEXT,true,true)
	caption(task,3,base+19,w-6,16,SECONDARY,true)
	for i in range(values.size()):
		var bar = Rect2(10,base+27+i*6,w-20,4)
		if compact:
			bar = Rect2(w/2+7,12+i*8,31,5)
		draw_rect(bar,Color("#43413c"))
		bar.size.x *= clampf(values[i]/100,0,1)
		draw_rect(bar,METER_COLORS[i])

func draw_survivor(values:Array) -> void:
	var w=size.x
	var tall=size.y>=390
	var compact_row=size.y<250
	var dense=size.y<216
	var task=model.job_text(record)
	if transferring:
		task="İptal" if active else "Dışarıda" if record.st=="out" else "Takas" if record.arm!="" else "Ver"
	var accent=METER_COLORS[0] if record.st in model.HELPLESS else GOLD if transferring else MINT
	if tall:
		draw_portrait(Vector2(w/2,83),59)
		caption(cdata.n,8,177,w-16,32,GOLD if active else TEXT,true,true)
		caption(cdata.j,8,202,w-16,18,SECONDARY,true)
		caption(task,8,231,w-16,22,accent,true,true)
	else:
		var r=23 if compact_row else 30
		draw_portrait(Vector2(r+10,r+11),r)
		var start=r*2+19
		var space=w-start-(50 if weapon_button else 8)
		caption(cdata.n,start,32,space,22,GOLD if active else TEXT,false,true)
		caption(task if dense else cdata.j,start,52,space,16,accent if dense else SECONDARY)
		if dense:
			for i in range(4):
				var x=10+(i%2)*(w-12)/2
				var y=75+floori(i/2.0)*21
				caption(["Sağlık","Tokluk","Enerji","Moral"][i],x,y,50,15,SECONDARY)
				caption(str(roundi(values[i])),x+50,y,36,16,METER_COLORS[i],true,true)
			return
		caption(task,12,76 if compact_row else 96,w-24,18,accent,false,true)
	var first=264 if tall else 95 if compact_row else 122
	var step=(size.y-first-64)/3.0
	var names=["Sağlık","Tokluk","Enerji","Moral"]
	for i in range(4):
		var y=roundf(first+step*i)
		var warning=i==2 and record.st!="out" and record.en<15 and fmod(model.s.run,1.0)<0.5
		var color=METER_COLORS[0] if warning else METER_COLORS[i]
		caption(names[i],12,y,54,16,SECONDARY)
		var track=Rect2(70,y-9,w-117,6)
		draw_rect(track,Color("#111e1b"))
		track.size.x*=clampf(values[i]/100,0,1)
		draw_rect(track,color)
		caption(str(roundi(values[i])),w-42,y,36,17,color,true,true)


func _get_drag_data(_pos: Vector2) -> Variant:
	if transferring or OS.has_feature("mobile") or mode != "oyun" or not model.free_person(record):
		return null
	var preview = TextureRect.new()
	preview.texture = portrait
	preview.custom_minimum_size = Vector2(58,62)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {"character":record.id}
