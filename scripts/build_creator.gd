extends Node2D

const BASE_STATS := {"Forensics": 0, "Perception": 0, "Intelligence": 0, "Signal": 0}
const SPECIALTIES := {
	"Investigator": ["Forensics", "Perception"],
	"Navigator": ["Signal", "Perception"],
	"Scientist": ["Forensics", "Intelligence"],
	"Analyst": ["Intelligence", "Signal"],
}
const SHORT_NAMES := {"Forensics": "For", "Perception": "Per", "Intelligence": "Int", "Signal": "Sig"}
const FULL_NAMES := {"Forensics": "Forensics", "Perception": "Perception", "Intelligence": "Intelligence", "Signal": "Signal Analysis"}

const CARD_CORNERS := {
	"Investigator": Vector2(42, -216),
	"Navigator": Vector2(146, -216),
	"Scientist": Vector2(250, -216),
	"Analyst": Vector2(353, -216),
}
const CARD_SIZE := Vector2(90, 156)
const FILE_PANEL_RIGHT := -58.0

var _bonus_offset: Vector2
var _buttons := {}
var _selected := ""
var _specialty_line: Label

@onready var _bonus_label: Label = $UIText/InvestigatorBonus


func _ready() -> void:
	_setup_name_input()

	var info: Label = $UIText/InfoLabel
	info.text = "Race: Rokiurha\nPlanet: Naifa\nOccupation: Scout"
	_specialty_line = info.duplicate()
	_specialty_line.position.y += 3 * (info.get_line_height() + info.get_theme_constant("line_spacing"))
	$UIText.add_child(_specialty_line)
	_specialty_line.size = Vector2.ZERO

	var group := ButtonGroup.new()
	for specialty: String in SPECIALTIES:
		_buttons[specialty] = _make_card(specialty, group)
	_bonus_offset = _bonus_label.position - _buttons["Investigator"].position
	_buttons["Investigator"].button_pressed = true
	_select("Investigator")

	var continue_button: TextureButton = $ContinueButton
	_add_button_animation(continue_button)
	
	# transitions to the space thingy when u click button
	continue_button.pressed.connect(func() -> void:
		continue_button.disabled = true
		Globals.requested_transition_to_space.emit())


func _setup_name_input() -> void:
	var label: Label = $UIText/NameLabel
	label.text = "Name: "
	var prefix_width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x

	var input := LineEdit.new()
	input.name = "NameInput"
	input.placeholder_text = "[input]"
	input.max_length = 16
	input.position = label.position + Vector2(prefix_width, -4)
	input.add_theme_color_override("font_color", Color.WHITE)
	var art: Sprite2D = $CharSelection
	var panel_edge: Vector2 = $UIText.get_transform().affine_inverse() * art.to_global(Vector2(FILE_PANEL_RIGHT, 0))
	input.size = Vector2(panel_edge.x - input.position.x, label.size.y)
	input.add_theme_font_size_override("font_size", label.get_theme_font_size("font_size"))
	input.add_theme_color_override("font_placeholder_color", Color.WHITE)
	input.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	input.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	input.text_submitted.connect(func(_text: String) -> void: input.release_focus())
	$UIText.add_child(input)

	label.size.x = prefix_width
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			input.grab_focus()
			input.edit())

# basically js creates an invis button over the ui cuz the sprite maker (rishi) did some goofy things
func _make_card(specialty: String, group: ButtonGroup) -> Button:
	var label: Label = get_node("UIText/%sLabel" % specialty)
	var button := Button.new()
	button.name = specialty + "Button"
	button.flat = true
	button.toggle_mode = true
	button.button_group = group
	var art: Sprite2D = $CharSelection
	var to_ui: Transform2D = $UIText.get_transform().affine_inverse()
	button.position = to_ui * art.to_global(CARD_CORNERS[specialty])
	button.size = CARD_SIZE * art.scale / $UIText.scale
	$UIText.add_child(button)

	var crop := AtlasTexture.new()
	crop.atlas = art.texture
	crop.region = Rect2(CARD_CORNERS[specialty] + art.texture.get_size() / 2, CARD_SIZE)
	var picture := TextureRect.new()
	picture.texture = crop
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = button.size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.visible = false
	button.add_child(picture)
	label.reparent(button)

	button.mouse_entered.connect(func() -> void: picture.visible = true)
	button.mouse_exited.connect(func() -> void: picture.visible = false)
	_add_button_animation(button)
	button.pressed.connect(_select.bind(specialty))
	return button

# lil tween 
func _add_button_animation(button: BaseButton) -> void:
	button.pivot_offset = button.size / 2
	button.mouse_entered.connect(_scale_to.bind(button, 1.06))
	button.mouse_exited.connect(_scale_to.bind(button, 1.0))
	button.button_down.connect(_scale_to.bind(button, 0.94))
	button.button_up.connect(func() -> void:
		_scale_to(button, 1.06 if button.is_hovered() else 1.0))


func _scale_to(node: Control, amount: float) -> void:
	_new_tween(node).tween_property(node, "scale", Vector2.ONE * amount, 0.1)


func _pop(node: Control) -> void:
	node.pivot_offset = Vector2(0, node.size.y / 2)
	var tween := _new_tween(node)
	tween.tween_property(node, "scale", Vector2.ONE * 1.2, 0.08)
	tween.tween_property(node, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _new_tween(node: Control) -> Tween:
	if node.has_meta("tween"):
		node.get_meta("tween").kill()
	var tween := node.create_tween()
	node.set_meta("tween", tween)
	return tween

# adds the + stuff
func _select(specialty: String) -> void:
	if specialty == _selected:
		return
	var animate := _selected != ""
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

	_bonus_label.reparent(_buttons[specialty], false)
	_bonus_label.position = _bonus_offset
	_bonus_label.text = "+2 %s\n+1 %s" % [SHORT_NAMES[primary], SHORT_NAMES[secondary]]

	_specialty_line.text = "Specialty: " + specialty
	var proficiencies: Label = $UIText/ProficienciesList
	proficiencies.text = "-%s\n-%s" % [FULL_NAMES[primary], FULL_NAMES[secondary]]
	if animate:
		_pop(_specialty_line)
		_pop(proficiencies)
