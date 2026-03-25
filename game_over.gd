extends Control

func _ready():
	$Button.pressed.connect(_on_restart)

func _on_restart():
	get_tree().change_scene_to_file("res://Main.tscn")
