class_name MainMenu
extends Node2D

@onready var canvas: CanvasLayer = $CanvasLayer

var started: bool = false

func _input(event: InputEvent) -> void:
	if event.is_pressed() and not started:
		started = true
		Globals.requested_transition_to_build_creator.emit()
		Globals.game_started.emit()
