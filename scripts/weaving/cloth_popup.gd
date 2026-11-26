class_name ClothPopup
extends Control

signal collect_pressed

@onready var cloth_image: TextureRect = $Card/ClothImage
@onready var title_label: Label = $Card/Title
@onready var lore_label: Label = $Card/Lore
@onready var stats_label: Label = $Card/Stats
@onready var collect_button: Button = $Card/CollectButton


func _ready() -> void:
	z_index = 300
	collect_button.pressed.connect(_on_collect_pressed)


func show_piece(data: Dictionary) -> void:
	title_label.text = "You have woven the %s" % str(data.get("name", "cloth"))
	lore_label.text = "The thread remembers every patient pass of the weft.\n%s" % str(data.get("lore", ""))
	_set_card_details(data)


func show_final(data: Dictionary) -> void:
	title_label.text = "You have collected all five weaved cloth"
	lore_label.text = "Every chapter has left its dream in the warp. Their colors, names, and memories now rest together in the complete cloth."
	_set_card_details(data)


func hide_popup() -> void:
	visible = false


func _set_card(data: Dictionary, eyebrow: String) -> void:
	title_label.text = "%s\n%s" % [eyebrow, str(data.get("name", "Collected cloth"))]
	lore_label.text = str(data.get("lore", ""))
	_set_card_details(data)


func _set_card_details(data: Dictionary) -> void:
	var errors: int = int(data.get("errors", 0))
	var time: float = float(data.get("time", 0.0))
	var stats: String = "ERRORS %d    TIME %s" % [errors, _format_time(time)]
	if data.has("rank"):
		stats += "\nRANK %s" % str(data.get("rank", ""))
	stats_label.text = stats
	visible = true
	var path: String = str(data.get("texture_path", ""))
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		push_error("ClothPopup could not load cloth texture: %s" % path)
		return
	cloth_image.texture = texture


func _on_collect_pressed() -> void:
	collect_pressed.emit()


func _format_time(seconds: float) -> String:
	var total: int = maxi(0, int(seconds))
	return "%d:%02d" % [int(total / 60.0), total % 60]
