class_name DreamLoomState
extends RefCounted

signal chapter_started(chapter: int)
signal cell_changed(row: int, column: int, color_id: int)
signal row_locked(row: int)
signal chapter_completed(result: Dictionary)
signal inventory_changed

const COLS: int = PatternData.COLS
const ROWS: int = PatternData.ROWS
const CHAPTER_COUNT: int = 5
const EMPTY: int = -1
const SLOT_ORDER: Array[int] = [1, 2, 5, 3, 4]
const PIECE_NAMES: Array[String] = [
	"",
	"Heart Diamond",
	"River Zigzag",
	"Star Bloom",
	"Dreamer's Eye",
	"Fu Dalu's Dream",
]
const PIECE_LORE: Array[String] = [
	"",
	"A first remembered shape, held carefully in the warp.",
	"A river path that carries the dream from one house to the next.",
	"Stars gather where patient hands make room for light.",
	"An ancestor's eye watches over the woven path.",
	"Fu Dalu's dream joins every remembered thread.",
]

var chapter: int = 1
var current_row: int = 0
var selected_yarn: int = PatternData.BEIGE
var errors: int = 0
var elapsed: float = 0.0
var pieces: Array[Dictionary] = []
var final_collected: bool = false
var _target: Array = []
var _woven: Array = []
var _row_locked: bool = false


func start_chapter(chapter_number: int) -> void:
	chapter = clampi(chapter_number, 1, CHAPTER_COUNT)
	current_row = 0
	selected_yarn = PatternData.BEIGE
	errors = 0
	elapsed = 0.0
	_row_locked = false
	_target = PatternData.pattern("house_%d" % chapter)
	_woven = _empty_grid()
	chapter_started.emit(chapter)


func tick(delta: float) -> void:
	if not is_complete() and delta > 0.0:
		elapsed += delta


func set_yarn(color_id: int) -> void:
	selected_yarn = clampi(color_id, PatternData.BEIGE, PatternData.BLACK)


func reset_row() -> void:
	if is_complete():
		return
	for column in range(COLS):
		_woven[current_row][column] = EMPTY
	_row_locked = false


func paint_cell(row: int, column: int, color_id: int) -> bool:
	if is_complete() or _row_locked or row != current_row:
		return false
	if column < 0 or column >= COLS:
		return false
	var color: int = clampi(color_id, PatternData.BEIGE, PatternData.BLACK)
	_woven[row][column] = color
	if color != int(_target[row][column]):
		errors += 1
	cell_changed.emit(row, column, color)
	return true


func row_is_complete() -> bool:
	if _row_locked:
		return false
	for column in range(COLS):
		if int(_woven[current_row][column]) != int(_target[current_row][column]):
			return false
	return true


func lock_row() -> bool:
	if not row_is_complete():
		return false
	_row_locked = true
	row_locked.emit(current_row)
	if current_row >= ROWS - 1:
		chapter_completed.emit(chapter_result())
		return true
	current_row += 1
	_row_locked = false
	return true


func is_complete() -> bool:
	return current_row >= ROWS - 1 and _row_locked


func chapter_result() -> Dictionary:
	return {
		"chapter": chapter,
		"name": PIECE_NAMES[chapter],
		"lore": PIECE_LORE[chapter],
		"errors": errors,
		"time": elapsed,
		"texture_path": "res://textured/chapter%d_%s.png" % [chapter, _texture_suffix(chapter)],
		"slot": SLOT_ORDER.find(chapter),
	}


func display_grid() -> Array:
	return _woven.duplicate(true)


func collect_piece() -> void:
	if not is_complete() or has_piece(chapter):
		return
	pieces.append(chapter_result())
	inventory_changed.emit()


func has_piece(chapter_number: int) -> bool:
	for piece in pieces:
		if int(piece.get("chapter", 0)) == chapter_number:
			return true
	return false


func can_start_chapter(chapter_number: int) -> bool:
	if chapter_number < 1 or chapter_number > CHAPTER_COUNT:
		return false
	if chapter_number == 1:
		return true
	return has_piece(chapter_number - 1)


func final_result() -> Dictionary:
	return {
		"name": "The Dream Cloth",
		"lore": "Five remembered dreams become one cloth: a path from the first diamond to Fu Dalu's dream.",
		"errors": _total_errors(),
		"time": _total_time(),
		"texture_path": "res://textured/full_cloth_all_5_pieces.png",
		"rank": _rank(),
	}


func collect_final_cloth() -> void:
	if pieces.size() < CHAPTER_COUNT:
		return
	final_collected = true
	inventory_changed.emit()


func _empty_grid() -> Array:
	var grid: Array = []
	for row_index in range(ROWS):
		var row: Array[int] = []
		row.resize(COLS)
		row.fill(EMPTY)
		grid.append(row)
	return grid


func _texture_suffix(chapter_number: int) -> String:
	match chapter_number:
		1:
			return "heart_diamond"
		2:
			return "river_zigzag"
		3:
			return "star_bloom"
		4:
			return "dreamers_eye"
		_:
			return "fu_dalu"


func _total_errors() -> int:
	var total: int = 0
	for piece in pieces:
		total += int(piece.get("errors", 0))
	return total


func _total_time() -> float:
	var total: float = 0.0
	for piece in pieces:
		total += float(piece.get("time", 0.0))
	return total


func _rank() -> String:
	var total_errors: int = _total_errors()
	if total_errors <= 10:
		return "Dreamkeeper"
	if total_errors <= 30:
		return "Thread Listener"
	return "Patient Weaver"
