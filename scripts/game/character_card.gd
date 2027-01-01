extends Button
## Touch-friendly roster tile. Only active gameplay cards can be dragged.
var record: Dictionary = {}
var cdata: Dictionary = {}
var portrait: Texture2D
var model
var mode = "sec"
var active = false
var compact = false
var transferring = false
var weapon_button: Button
signal weapon_pressed(id: String)
const WEAPONS={
	"balta":preload("res://assets/hud/axe.svg"),
	"tabanca":preload("res://assets/hud/pistol.svg"),
	"tufek":preload("res://assets/hud/rifle.svg")
}

const TEXT = Color("#f4f2e8")
const SECONDARY = Color("#cec7b4")
const GOLD = Color("#ffd18c")
const MINT = Color("#aec8a6")
const METER_COLORS = [Color("#ef9189"), GOLD, Color("#77c7e4"), MINT]

func _ready() -> void:
	custom_minimum_size.y = 82 if mode == "sec" else 96 if compact else 142
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	if mode=="oyun":
		custom_minimum_size.y=116
		if record.arm in WEAPONS:
			weapon_button=Button.new()
			weapon_button.icon=WEAPONS[record.arm]
			weapon_button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
			weapon_button.tooltip_text=model.data.ARM[record.arm].n+" · Aktar"
			weapon_button.accessibility_name=weapon_button.tooltip_text
			for state in ["normal","hover","pressed","disabled"]:
				var box=StyleBoxFlat.new()
				box.set_corner_radius_all(3)
				box.bg_color=Color("#1b211e") if state in ["normal","disabled"] else Color("#515e49")
				weapon_button.add_theme_stylebox_override(state,box)
			add_child(weapon_button)
			weapon_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			weapon_button.offset_left=-44
			weapon_button.offset_right=-2
			weapon_button.offset_top=3
			weapon_button.offset_bottom=47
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
	draw_circle(center, radius, Color("#7b6646") if active else Color("#4a5146"),true,-1,true)
	if portrait:
		var bounds = Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2)
		# Exclude carried tools at the right edge of the full-body sprites.
		bounds.size.x *= 55.0/64.0
		draw_texture_rect_region(portrait,bounds,Rect2(8,0,55,64))

func _draw() -> void:
	if cdata.is_empty():
		return
	var w = size.x
	if mode == "sec":
		draw_portrait(Vector2(43,40),33)
		caption(cdata.n,85,37,w-122,22,TEXT,false,true)
		caption(cdata.j,85,63,w-89,17,SECONDARY)
		var mark = Vector2(w-24,28)
		if active:
			draw_circle(mark,12,MINT,true,-1,true)
			draw_polyline(PackedVector2Array([mark+Vector2(-6,0),mark+Vector2(-2,4),mark+Vector2(6,-5)]),Color("#242c23"),3,true)
		else:
			draw_circle(mark,10,Color("#868675"),false,2,true)
		return
	var task = model.job_text(record) if mode == "oyun" else "Geliyor" if active else "Kalıyor"
	var values = [record.hp,record.tok,record.en,record.mor]
	var base = size.y - 56
	if mode=="oyun":
		if active:
			draw_rect(Rect2(5,0,w-10,3),GOLD)
		draw_portrait(Vector2(w/2 if record.arm=="" else (w-42)/2,25),18)
		base=63
		if transferring:
			task="İptal" if active else "Dışarıda" if record.st=="out" else "Takas" if record.arm!="" else "Ver"
	elif compact:
		draw_portrait(Vector2(w/2-18,26),20)
		base = 66
	else:
		draw_portrait(Vector2(w/2,32),28)
	var in_trouble=mode=="oyun" and record.st in model.HELPLESS
	caption(cdata.n,3,base,w-6,18,GOLD if active else TEXT,true,true)
	caption(task,3,base+19,w-6,16,METER_COLORS[0] if in_trouble else MINT if transferring and record.st!="out" else SECONDARY,true)
	for i in range(values.size()):
		var bar = Rect2(10,base+27+i*6,w-20,4)
		if mode=="oyun":
			bar=Rect2(9,88+i*6,w-18,4)
		elif compact:
			bar = Rect2(w/2+7,12+i*8,31,5)
		draw_rect(bar,Color("#454c42"))
		bar.size.x *= clampf(values[i]/100,0,1)
		# A nearly empty energy bar blinks: this guard is about to fall asleep.
		var blink=i==2 and mode=="oyun" and record.st!="out" and record.en<15 and fmod(model.s.run,1.0)<0.5
		if blink:
			bar=Rect2(9,bar.position.y,w-18,4)
		draw_rect(bar,METER_COLORS[0] if blink else METER_COLORS[i])

func _get_drag_data(_pos: Vector2) -> Variant:
	if transferring or OS.has_feature("mobile") or mode != "oyun" or not model.free_person(record):
		return null
	var preview = TextureRect.new()
	preview.texture = portrait
	preview.custom_minimum_size = Vector2(42,73)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {"character":record.id}
