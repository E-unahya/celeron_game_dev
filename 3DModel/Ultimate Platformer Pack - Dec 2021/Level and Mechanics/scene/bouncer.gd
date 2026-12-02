extends Area3D

class_name Bouncer

@export var bounce :float = 1.7
## ジャンプボタンを押したときのジャンプ力
var bounce_input_jump :float = bounce + 0.3

func _ready() -> void:
	$AnimationPlayer.play("Bouncer_Idle")

func _on_body_entered(body: Node3D) -> void:
	$AnimationPlayer.play("Bouncer_Bounce")
	if Input.is_action_pressed("ui_accept"):
		body.bounce(bounce_input_jump)
	else:
		body.bounce(bounce)
	await $AnimationPlayer.animation_finished
	$AnimationPlayer.play("Bouncer_Idle")
