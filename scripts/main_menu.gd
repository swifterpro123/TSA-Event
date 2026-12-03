class_name MainMenu
extends Node2D

@onready var canvas: CanvasLayer = $CanvasLayer

func _input(event: InputEvent) -> void:
	if event.is_pressed():
		Globals.start_pressed.emit()
