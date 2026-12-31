extends Control
## Placeholder shelter view; final art and gameplay will be developed separately.

const ROOM_COST: Dictionary = {"materials": 3}
const ROOM_COLORS: Dictionary = {
	"Depo": Color("#546b69"),
	"Dinlenme": Color("#67738c"),
	"Atölye": Color("#947459"),
	"Su istasyonu": Color("#477b8b"),
}
var resource_label: Label
var time_label: Label
var clock_bar: ProgressBar
var status_label: Label
var speed_buttons: Dictionary = {}
var slots: Array[String] = ["Depo", "Dinlenme", "", "", "Atölye", ""]
var slot_cards: Array[PanelContainer] = []

func _ready() -> void:
	_build_interface()
	GameState.resources_changed.connect(_refresh_resources)
	GameState.clock_changed.connect(_refresh_clock)
	GameState.speed_changed.connect(_refresh_speed)
	_refresh_resources()
	_refresh_clock()
	_refresh_speed()

func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(9)
	style.set_content_margin_all(16)
	return style

func _label(value: String, font_size: int = 18) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _build_interface() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#17242e")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 40)
	margins.add_theme_constant_override("margin_right", 40)
	margins.add_theme_constant_override("margin_top", 26)
	margins.add_theme_constant_override("margin_bottom", 26)
	add_child(margins)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	margins.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	layout.add_child(header)
	var title := _label("PEACEMAKER", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	time_label = _label("", 20)
	header.add_child(time_label)
	for multiplier in [0.0, 1.0, 2.0]:
		var button := Button.new()
		button.text = "Duraklat" if multiplier == 0.0 else "%sx" % int(multiplier)
		button.toggle_mode = true
		button.pressed.connect(func(): GameState.set_speed(multiplier))
		header.add_child(button)
		speed_buttons[multiplier] = button
	clock_bar = ProgressBar.new()
	clock_bar.custom_minimum_size.y = 12
	clock_bar.show_percentage = false
	clock_bar.max_value = GameState.DAY_LENGTH_SECONDS
	layout.add_child(clock_bar)
	resource_label = _label("", 22)
	layout.add_child(resource_label)
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 24)
	layout.add_child(main)
	var shelter_panel := PanelContainer.new()
	shelter_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelter_panel.add_theme_stylebox_override("panel", _panel_style(Color("#253640")))
	main.add_child(shelter_panel)
	var shelter_layout := VBoxContainer.new()
	shelter_layout.add_theme_constant_override("separation", 12)
	shelter_panel.add_child(shelter_layout)
	shelter_layout.add_child(_label("SIĞINAK", 24))
	var rooms := GridContainer.new()
	rooms.columns = 3
	rooms.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rooms.add_theme_constant_override("h_separation", 10)
	rooms.add_theme_constant_override("v_separation", 10)
	shelter_layout.add_child(rooms)
	for index in range(slots.size()):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rooms.add_child(card)
		slot_cards.append(card)
		_render_room(index)
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size.x = 280
	sidebar.add_theme_stylebox_override("panel", _panel_style(Color("#29343d")))
	main.add_child(sidebar)
	var sidebar_layout := VBoxContainer.new()
	sidebar_layout.add_theme_constant_override("separation", 16)
	sidebar.add_child(sidebar_layout)
	sidebar_layout.add_child(_label("GÜNLÜK", 24))
	var info := _label("Sığınağı geliştirmek için boş oda alanlarını kullan.", 17)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sidebar_layout.add_child(info)
	status_label = _label("Boş bir odaya tıkla.", 18)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sidebar_layout.add_child(status_label)

func _render_room(index: int) -> void:
	var card: PanelContainer = slot_cards[index]
	for child in card.get_children():
		card.remove_child(child)
		child.queue_free()
	var room: String = slots[index]
	card.add_theme_stylebox_override("panel", _panel_style(ROOM_COLORS.get(room, Color("#35434f"))))
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 10)
	card.add_child(content)
	var name_label := _label("Boş alan" if room.is_empty() else room, 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(name_label)
	if room.is_empty():
		var build := Button.new()
		build.text = "Su istasyonu kur"
		build.tooltip_text = "3 malzeme"
		build.pressed.connect(_build_room.bind(index))
		content.add_child(build)
		var cost := _label("3 malzeme", 15)
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(cost)
	else:
		var detail := _label("Hazır", 16)
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(detail)

func _build_room(index: int) -> void:
	if not slots[index].is_empty():
		return
	if not GameState.spend(ROOM_COST):
		status_label.text = "Yeterli malzeme yok."
		return
	slots[index] = "Su istasyonu"
	_render_room(index)
	status_label.text = "Su istasyonu kuruldu. Üretim sistemi sonraki aşamada eklenecek."

func _refresh_resources() -> void:
	resource_label.text = "Yemek  %d     Su  %d     Malzeme  %d" % [
		GameState.get_resource("food"),
		GameState.get_resource("water"),
		GameState.get_resource("materials"),
	]

func _refresh_clock() -> void:
	var minutes: int = GameState.clock_minutes()
	time_label.text = "Gün %d  •  %02d:%02d%s" % [
		GameState.day, minutes / 60, minutes % 60, "  Gece" if GameState.is_night() else "  Gündüz"
	]
	clock_bar.value = GameState.elapsed_seconds

func _refresh_speed() -> void:
	for multiplier in speed_buttons:
		var button: Button = speed_buttons[multiplier]
		button.set_pressed_no_signal(multiplier == GameState.speed)
