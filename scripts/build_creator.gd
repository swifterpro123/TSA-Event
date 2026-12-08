extends Node2D

const BASE_STATS := {"Forensics": 0, "Perception": 0, "Intelligence": 0, "Signal": 0}
# First stat gets +2, second gets +1. These two are also the proficiencies.
const SPECIALTIES := {
	"Investigator": ["Forensics", "Perception"],
	"Navigator": ["Signal", "Perception"],
	"Scientist": ["Forensics", "Intelligence"],
	"Analyst": ["Intelligence", "Signal"],
}
const SHORT_NAMES := {"Forensics": "For", "Perception": "Per", "Intelligence": "Int", "Signal": "Sig"}
const FULL_NAMES := {"Forensics": "Forensics", "Perception": "Perception", "Intelligence": "Intelligence", "Signal": "Signal Analysis"}

var _buttons := {}
var _selected := ""
var _specialty_line: Label

@onready var _bonus_label: Label = $UIText/InvestigatorBonus


func _ready() -> void:
	_setup_name_input()

	# The specialty line gets its own label so it can pop by itself.
	var info: Label = $UIText/InfoLabel
	info.text = "Race: Rokiurha\nPlanet: Naifa\nOccupation: Scout"
	_specialty_line = info.duplicate()
	_specialty_line.position.y += 3 * (info.get_line_height() + info.get_theme_constant("line_spacing"))
	$UIText.add_child(_specialty_line)
	_specialty_line.size = Vector2.ZERO # shrink to the text

	var group := ButtonGroup.new()
	for specialty: String in SPECIALTIES:
		_buttons[specialty] = _make_card(specialty, group)
	_buttons["Investigator"].button_pressed = true
	_select("Investigator")


func _setup_name_input() -> void:
	var label: Label = $UIText/NameLabel
	label.text = "Name: "
	var prefix_width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x

	var input := LineEdit.new()
	input.name = "NameInput"
	input.placeholder_text = "[input]"
	input.max_length = 16
	input.position = label.position + Vector2(prefix_width, -4) # -4 lines the text up with "Name:"
	input.add_theme_color_override("font_color", Color.WHITE)
	input.size = Vector2(538 - input.position.x, label.size.y) # 538 = inside edge of the file panel
	input.add_theme_font_size_override("font_size", label.get_theme_font_size("font_size"))
	input.add_theme_color_override("font_placeholder_color", Color.WHITE)
	# No box, so it looks like the rest of the text.
	input.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	input.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	input.text_submitted.connect(func(_text: String) -> void: input.release_focus())
	$UIText.add_child(input)

	# Clicking the "Name:" part starts typing too.
	label.size.x = prefix_width
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			input.grab_focus()
			input.edit())


func _make_card(specialty: String, group: ButtonGroup) -> Button:
	var label: Label = get_node("UIText/%sLabel" % specialty)
	var button := Button.new()
	button.name = specialty + "Button"
	button.flat = true
	button.toggle_mode = true
	button.button_group = group
	button.position = Vector2(label.offset_left - 9, 116)
	button.size = Vector2(90, 156)
	button.pivot_offset = button.size / 2
	$UIText.add_child(button)

	# The cards are painted into one image, so cut this card out to be able to scale it.
	var art: Sprite2D = $CharSelection
	var crop := AtlasTexture.new()
	crop.atlas = art.texture
	crop.region = Rect2(button.position - (art.position - art.texture.get_size() / 2), button.size)
	var picture := TextureRect.new()
	picture.texture = crop
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.visible = false
	button.add_child(picture)
	label.reparent(button)

	button.mouse_entered.connect(func() -> void:
		picture.visible = true
		_scale_to(button, 1.06))
	button.mouse_exited.connect(func() -> void:
		picture.visible = false
		_scale_to(button, 1.0))
	button.button_down.connect(_scale_to.bind(button, 0.94))
	button.button_up.connect(func() -> void:
		_scale_to(button, 1.06 if button.is_hovered() else 1.0))
	button.pressed.connect(_select.bind(specialty))
	return button


func _scale_to(node: Control, amount: float) -> void:
	_new_tween(node).tween_property(node, "scale", Vector2.ONE * amount, 0.1)


func _pop(node: Control) -> void:
	node.pivot_offset = Vector2(0, node.size.y / 2) # grow from the left edge, where the text is
	var tween := _new_tween(node)
	tween.tween_property(node, "scale", Vector2.ONE * 1.2, 0.08)
	tween.tween_property(node, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Stops the node's previous tween so quick clicks don't fight each other.
func _new_tween(node: Control) -> Tween:
	if node.has_meta("tween"):
		node.get_meta("tween").kill()
	var tween := node.create_tween()
	node.set_meta("tween", tween)
	return tween


# Always rebuilds from BASE_STATS, so bonuses never stack when switching.
func _select(specialty: String) -> void:
	if specialty == _selected:
		return
	var animate := _selected != "" # no pop when the screen first opens
	_selected = specialty

	var primary: String = SPECIALTIES[specialty][0]
	var secondary: String = SPECIALTIES[specialty][1]
	var bonuses := {primary: 2, secondary: 1}

	for stat: String in BASE_STATS:
		var bonus: int = bonuses.get(stat, 0)
		var value: Label = get_node("UIText/%sValue" % stat)
		value.text = str(BASE_STATS[stat] + bonus)
		if bonus > 0:
			value.text += " (+%d)" % bonus
			if animate:
				_pop(value)

	# The one bonus label moves to whichever card is selected.
	_bonus_label.reparent(_buttons[specialty], false)
	_bonus_label.position = Vector2(40, 74)
	_bonus_label.text = "+2 %s\n+1 %s" % [SHORT_NAMES[primary], SHORT_NAMES[secondary]]

	_specialty_line.text = "Specialty: " + specialty
	var proficiencies: Label = $UIText/ProficienciesList
	proficiencies.text = "-%s\n-%s" % [FULL_NAMES[primary], FULL_NAMES[secondary]]
	if animate:
		_pop(_specialty_line)
		_pop(proficiencies)
