extends Button
## A compact portrait/status button with native Godot drag-and-drop.
var record: Dictionary={}
var cdata: Dictionary={}
var portrait: Texture2D
var model
var mode="sec"
var active=false

func _ready() -> void:
	custom_minimum_size=Vector2(124,150)
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL

func label_at(value:String,p:Vector2,sz:int,color:Color) -> void:
	var f=ThemeDB.fallback_font
	# Keep Turkish names and job text inside narrow mobile cards.
	var available=size.x-12
	while value.length()>0 and f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>available:
		value=value.left(value.length()-1)
	var w=f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(f,Vector2(p.x-w/2,p.y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func _draw() -> void:
	if cdata.is_empty():
		return
	var w=size.x
	if active:
		draw_rect(Rect2(2,2,w-4,size.y-4),Color("#ffc97a"),false,2)
	if portrait:
		# Crop the upper part of the supplied full-body SVG for the portrait.
		draw_texture_rect_region(portrait,Rect2(w/2-26,8,52,55),Rect2(8,0,64,68))
	label_at(cdata.n,Vector2(w/2,85),20,Color("#ffeed6"))
	if mode=="sec":
		label_at(cdata.j,Vector2(w/2,108),15,Color("#bcd3cd"))
		label_at("Seçildi" if active else "Seç",Vector2(w/2,133),17,Color("#ffc97a") if active else Color("#bcd3cd"))
	else:
		label_at(model.job_text(record) if mode=="oyun" else "geliyor" if active else "kalıyor",Vector2(w/2,106),16,Color("#bcd3cd"))
		var values=[record.hp,record.tok,record.en,record.mor]
		var colors=[Color("#ff958c"),Color("#ffc97a"),Color("#7fd0e6"),Color("#8fdc9a")]
		for i in range(4):
			draw_rect(Rect2(10,113+i*7,w-20,5),Color("#254b54"))
			draw_rect(Rect2(10,113+i*7,(w-20)*clampf(values[i]/100,0,1),5),colors[i])

func _get_drag_data(_pos: Vector2) -> Variant:
	if OS.has_feature("mobile") or mode!="oyun" or not model.free_person(record):
		return null
	var preview=TextureRect.new()
	preview.texture=portrait
	preview.custom_minimum_size=Vector2(42,73)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {"character":record.id}
