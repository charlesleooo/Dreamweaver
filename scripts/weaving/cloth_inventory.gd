class_name ClothInventory
extends Control

signal weave_chapter_pressed(chapter: int)
signal back_to_menu_pressed

@onready var slots: HBoxContainer = $Panel/Slots
@onready var detail: Label = $Panel/Detail
@onready var action_button: Button = $Panel/ActionButton

var _next_chapter: int = 0


func _ready() -> void:
	action_button.pressed.connect(_on_action_pressed)


func show_inventory(pieces: Array[Dictionary], final_cloth: bool, highlighted_slot: int) -> void:
	visible = true
	_clear_slots()
	for slot_index in range(5):
		var slot: Panel = _build_slot(slot_index, pieces, highlighted_slot)
		slots.add_child(slot)
	if final_cloth:
		slots.add_child(_build_final_slot(highlighted_slot == 5))
		detail.text = "Final cloth collected. Every dream has found its place."
		_next_chapter = 0
		action_button.text = "Back to menu"
	else:
		var collected: int = pieces.size()
		_next_chapter = collected + 1
		detail.text = "Collected cloth %d / 5" % collected
		action_button.text = "Weave chapter %d" % _next_chapter


func clear_inventory() -> void:
	visible = false
	_clear_slots()


func set_chapter_callback(callback: Callable) -> void:
	if not weave_chapter_pressed.is_connected(callback):
		weave_chapter_pressed.connect(callback)


func _build_slot(slot_index: int, pieces: Array[Dictionary], highlighted_slot: int) -> Panel:
	var panel: Panel = Panel.new()
	panel.custom_minimum_size = Vector2(170.0, 250.0)
	var label: Label = Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color8(70, 48, 34))
	label.text = "?"
	for piece in pieces:
		if int(piece.get("slot", -1)) != slot_index:
			continue
		var texture_path: String = str(piece.get("texture_path", ""))
		var texture: Texture2D = load(texture_path) as Texture2D
		if texture == null:
			push_error("ClothInventory could not load cloth texture: %s" % texture_path)
			break
		var image: TextureRect = TextureRect.new()
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(image)
		label.text = str(piece.get("name", "Collected cloth"))
		break
	panel.add_child(label)
	if slot_index == highlighted_slot:
		panel.modulate = Color(1.0, 0.88, 0.58, 1.0)
	return panel


func _build_final_slot(highlighted: bool) -> Panel:
	var panel: Panel = Panel.new()
	panel.custom_minimum_size = Vector2(170.0, 250.0)
	var texture: Texture2D = load("res://textured/full_cloth_all_5_pieces.png") as Texture2D
	if texture == null:
		push_error("ClothInventory could not load the final cloth texture")
	else:
		var image: TextureRect = TextureRect.new()
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(image)
	var label: Label = Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color8(245, 232, 199))
	label.text = "Final cloth"
	panel.add_child(label)
	if highlighted:
		panel.modulate = Color(1.0, 0.88, 0.58, 1.0)
	return panel


func _clear_slots() -> void:
	if slots == null:
		return
	while slots.get_child_count() > 0:
		var child: Node = slots.get_child(0)
		slots.remove_child(child)
		child.queue_free()


func _on_action_pressed() -> void:
	if _next_chapter > 0:
		weave_chapter_pressed.emit(_next_chapter)
	else:
		back_to_menu_pressed.emit()
