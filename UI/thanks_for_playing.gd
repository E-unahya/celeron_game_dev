extends Node3D


func _ready() -> void:
	$Character/AnimationPlayer.play("Wave")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		Global.go_to_stage("res://Stages/StageSelect.tscn")
