extends Area3D

class_name Bouncer

@export var bounce :float = 1.7

func _ready() -> void:
	$AnimationPlayer.play("Bouncer_Idle")

func _on_body_entered(body: Node3D) -> void:
	$AnimationPlayer.play("Bouncer_Bounce")
	if Input.is_action_pressed("ui_accept"):
		bounce += 0.3
	body.bounce(bounce)
	await $AnimationPlayer.animation_finished
	$AnimationPlayer.play("Bouncer_Idle")
