extends Node2D

# mmmmmm yes very basic

# the game (lol) and sub games should all be in their own little scenes
# main node should simply manage all of them
# so please change everything here eventually, this is just placeholder stuff

const MAIN_MENU_SCENE: PackedScene = preload("res://scenes/main_menu.tscn")
const SPACE_SCENE: PackedScene = preload("res://scenes/space.tscn")
const SHIP_INTERIOR_SCENE: PackedScene = preload("res://scenes/ship_interior.tscn")
const BUILD_CREATOR_SCENE: PackedScene = preload("res://scenes/build_creator.tscn")

@onready var main_menu: MainMenu = MAIN_MENU_SCENE.instantiate()
@onready var space: Node2D = SPACE_SCENE.instantiate()
@onready var ship_interior: Node2D = SHIP_INTERIOR_SCENE.instantiate()

var current_scene = null:
	set(new_value):
		if is_instance_valid(current_scene):
			remove_child(current_scene)
		add_child(new_value)
		current_scene = new_value
	get:
		return current_scene

func _ready() -> void:
	current_scene = main_menu
	
	Globals.requested_transition_to_build_creator.connect(fade_to_scene.bind(BUILD_CREATOR_SCENE.instantiate()))
	Globals.requested_transition_to_space.connect(fade_to_scene.bind(space))
	Globals.requested_transition_to_interior.connect(change_scene.bind(ship_interior))

func change_scene(new_scene) -> void:
	current_scene = new_scene

# fade to black, swap scenes while hidden, fade back in (this is the fade to black transition btw)
func fade_to_scene(new_scene: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	add_child(layer)

	var tween := create_tween()
	tween.tween_property(rect, "color:a", 1.0, 0.5)
	tween.tween_callback(change_scene.bind(new_scene))
	tween.tween_property(rect, "color:a", 0.0, 0.5)
	tween.tween_callback(layer.queue_free)
	
