class_name DreamLoom
extends Control

const SCENE: String = "res://scenes/minigames/DreamLoom.tscn"
const FONT_BODY: Font = preload("res://assets/fonts/CrimsonPro-Regular.ttf")
const UI_CREAM: Color = Color("#F5E8C7")
const UI_GOLD: Color = Color("#C99A4B")
const UI_WOOD: Color = Color("#6B4A2E")

@onready var popup: ClothPopup = $ClothPopup
@onready var inventory: ClothInventory = $ClothInventory
@onready var loom_area: Control = $LoomArea
@onready var header: Label = $Header
@onready var status: Label = $Status
@onready var yarn_bar: HBoxContainer = $YarnBar
@onready var inventory_button: Button = $InventoryButton

var loom_state: DreamLoomState = DreamLoomState.new()
var _board: DreamLoomBoard
var _yarn_buttons: Array[Button] = []
var _in_final_assembly: bool = false


func _ready() -> void:
	_build_yarn_buttons()
	inventory_button.pressed.connect(_open_inventory)
	popup.collect_pressed.connect(_on_popup_collect)
	inventory.set_chapter_callback(_on_chapter_requested)
	inventory.back_to_menu_pressed.connect(_on_back_to_menu)
	loom_state.cell_changed.connect(_on_cell_changed)
	loom_state.row_locked.connect(_on_row_locked)
	loom_state.chapter_completed.connect(_on_chapter_completed)
	start_chapter(1)
	set_process(true)


func _process(delta: float) -> void:
	loom_state.tick(delta)
	if _board != null:
		_board.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo or _in_final_assembly:
		return
	match key.keycode:
		KEY_1, KEY_KP_1:
			_select_yarn(PatternData.BEIGE)
		KEY_2, KEY_KP_2:
			_select_yarn(PatternData.RED)
		KEY_3, KEY_KP_3:
			_select_yarn(PatternData.BLACK)
		KEY_R:
			loom_state.reset_row()
			_refresh_status()
		KEY_I:
			_open_inventory()


func start_chapter(chapter_number: int) -> void:
	if not loom_state.can_start_chapter(chapter_number):
		return
	_in_final_assembly = false
	inventory.clear_inventory()
	popup.hide_popup()
	loom_state.start_chapter(chapter_number)
	header.text = "Dream Loom  ·  Chapter %d / %d  ·  %s" % [
		chapter_number,
		DreamLoomState.CHAPTER_COUNT,
		DreamLoomState.PIECE_NAMES[chapter_number],
	]
	if _board == null:
		_board = DreamLoomBoard.new()
		_board.custom_minimum_size = Vector2(700.0, 500.0)
		_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_board.cell_pressed.connect(_on_cell_pressed)
		loom_area.add_child(_board)
	_board.state = loom_state
	_board.queue_redraw()
	_refresh_status()
	_refresh_yarn_buttons()


func _build_yarn_buttons() -> void:
	for color_id in range(3):
		var button: Button = Button.new()
		button.text = PatternData.yarn_label(color_id)
		button.custom_minimum_size = Vector2(200.0, 68.0)
		button.add_theme_font_override("font", FONT_BODY)
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(_select_yarn.bind(color_id))
		yarn_bar.add_child(button)
		_yarn_buttons.append(button)


func _select_yarn(color_id: int) -> void:
	loom_state.set_yarn(color_id)
	_refresh_yarn_buttons()
	_refresh_status()


func _refresh_yarn_buttons() -> void:
	for color_id in range(_yarn_buttons.size()):
		var button: Button = _yarn_buttons[color_id]
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = PatternData.yarn_color(color_id).darkened(0.25 if color_id == loom_state.selected_yarn else 0.55)
		style.border_color = UI_GOLD if color_id == loom_state.selected_yarn else UI_WOOD
		style.set_border_width_all(2 if color_id == loom_state.selected_yarn else 1)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_color_override("font_color", UI_CREAM)


func _on_cell_pressed(row: int, column: int) -> void:
	if _in_final_assembly:
		return
	if loom_state.paint_cell(row, column, loom_state.selected_yarn):
		if loom_state.row_is_complete():
			loom_state.lock_row()
		_refresh_status()


func _on_cell_changed(_row: int, _column: int, _color_id: int) -> void:
	_refresh_status()


func _on_row_locked(row: int) -> void:
	status.text = "ROW %02d LOCKED — keep weaving." % [row + 1]
	_refresh_status()


func _on_chapter_completed(result: Dictionary) -> void:
	popup.show_piece(result)
	_refresh_status()


func _refresh_status() -> void:
	if _in_final_assembly:
		status.text = "FINAL ASSEMBLY — five pieces join into one cloth."
		return
	var row_number: int = mini(loom_state.current_row + 1, DreamLoomState.ROWS)
	status.text = "ROW %02d / %02d    ERRORS %d    TIME %s" % [
		row_number,
		DreamLoomState.ROWS,
		loom_state.errors,
		_format_time(loom_state.elapsed),
	]


func _open_inventory() -> void:
	if _in_final_assembly:
		return
	popup.hide_popup()
	inventory.show_inventory(loom_state.pieces, loom_state.final_collected, _latest_slot())


func _on_popup_collect() -> void:
	var card: Control = popup.get_node("Card")
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(card, "position", Vector2(900.0, 20.0), 0.35)
	tween.tween_property(card, "scale", Vector2(0.2, 0.2), 0.35)
	tween.tween_property(card, "modulate:a", 0.0, 0.35)
	tween.chain()
	tween.tween_callback(_finish_collect)


func _finish_collect() -> void:
	var card: Control = popup.get_node("Card")
	card.position = Vector2(260.0, 70.0)
	card.scale = Vector2.ONE
	card.modulate.a = 1.0
	if _in_final_assembly:
		loom_state.collect_final_cloth()
		popup.hide_popup()
		inventory.show_inventory(loom_state.pieces, true, 5)
		return
	loom_state.collect_piece()
	popup.hide_popup()
	if loom_state.chapter >= DreamLoomState.CHAPTER_COUNT:
		_show_final_assembly()
		return
	inventory.show_inventory(loom_state.pieces, false, _latest_slot())


func _show_final_assembly() -> void:
	_in_final_assembly = true
	inventory.clear_inventory()
	status.text = "FINAL ASSEMBLY — five pieces join into one cloth."
	await get_tree().create_timer(0.5).timeout
	popup.show_final(loom_state.final_result())


func _on_chapter_requested(chapter_number: int) -> void:
	start_chapter(chapter_number)


func _on_back_to_menu() -> void:
	inventory.clear_inventory()
	var fader: Node = get_node_or_null("/root/SceneFader")
	var account: Node = get_node_or_null("/root/AccountManager")
	if fader != null and account != null:
		fader.call("fade_to_scene", account.get("MAIN_MENU_SCENE"))


func _latest_slot() -> int:
	if loom_state.pieces.is_empty():
		return -1
	return int(loom_state.pieces[loom_state.pieces.size() - 1].get("slot", -1))


func _format_time(seconds: float) -> String:
	var total: int = maxi(0, int(seconds))
	return "%d:%02d" % [int(total / 60.0), total % 60]


class DreamLoomBoard extends Control:
	signal cell_pressed(row: int, column: int)

	var state: DreamLoomState

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		resized.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		if not event is InputEventMouseButton:
			return
		var click: InputEventMouseButton = event as InputEventMouseButton
		if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
			return
		var cell: Vector2i = _cell_at(click.position)
		if cell.x < 0:
			return
		cell_pressed.emit(cell.y, cell.x)
		accept_event()

	func _draw() -> void:
		if state == null:
			return
		var rect: Rect2 = _grid_rect()
		draw_rect(rect.grow(24.0), Color("#2A1810"))
		draw_rect(rect.grow(24.0), UI_GOLD, false, 2.0)
		var cell_size: Vector2 = rect.size / Vector2(DreamLoomState.COLS, DreamLoomState.ROWS)
		var grid: Array = state.display_grid()
		for row in range(DreamLoomState.ROWS):
			for column in range(DreamLoomState.COLS):
				var value: int = int(grid[row][column])
				var color: Color = Color("#211611") if value < 0 else PatternData.yarn_color(value)
				var cell: Rect2 = Rect2(rect.position + Vector2(column, row) * cell_size, cell_size)
				draw_rect(cell, color)
				draw_rect(cell, Color(1.0, 0.9, 0.7, 0.18), false, 1.0)
		draw_rect(
			Rect2(rect.position + Vector2(0.0, state.current_row * cell_size.y), Vector2(rect.size.x, cell_size.y)),
			Color(UI_GOLD, 0.18),
			false,
			3.0
		)

	func _grid_rect() -> Rect2:
		var side: float = minf(size.x - 24.0, size.y - 24.0)
		return Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))

	func _cell_at(position: Vector2) -> Vector2i:
		var rect: Rect2 = _grid_rect()
		if not rect.has_point(position):
			return Vector2i(-1, -1)
		var local: Vector2 = position - rect.position
		var column: int = clampi(int(local.x / rect.size.x * DreamLoomState.COLS), 0, DreamLoomState.COLS - 1)
		var row: int = clampi(int(local.y / rect.size.y * DreamLoomState.ROWS), 0, DreamLoomState.ROWS - 1)
		return Vector2i(column, row)
