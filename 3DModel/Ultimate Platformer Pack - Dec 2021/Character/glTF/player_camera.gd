extends Camera3D

@export var follow_target : CharacterBody3D
@export var offset: Vector3 = Vector3(0, 5, 6) # プレイヤーとの距離
@export var offrotate : Quaternion = Quaternion(-0.258819,0,0,0.965926)
@export var smooth_speed: float = 10.0 # 追従の滑らかさ

var default_offset = offset
var default_offrotate = offrotate

var two_d_platformer_offset = Vector3(0, 2, 8) # 2Dアクション用のプレイヤーの距離
var two_d_offrotate : Quaternion = Quaternion()

func _ready() -> void:
	if follow_target:
		global_position = follow_target.global_position + offset
		transform.basis = Basis(offrotate)

func _process(delta: float) -> void:
	if follow_target:
		var target_position : Vector3 = follow_target.global_position + offset
		global_position = global_position.lerp(target_position, smooth_speed * delta)


func _on_ohiwa_rakka_area_body_entered(body: Node3D) -> void:
	if body is Player:
		offset = Vector3(0, 3, 12)
		rotation = Vector3(0, 0, 0)


func _on_rakka_area_body_entered(body: Node3D) -> void:
	if body is Player:
		pass


func _on_player_still_alive(player:Player) -> void:
	follow_target = player


func _on_two_d_platform_area_body_entered(body: Node3D) -> void:
	if body is Player:
		offset = two_d_platformer_offset
		transform.basis = Basis(two_d_offrotate)


func _on_two_d_platform_area_body_exited(body: Node3D) -> void:
	if body is Player:
		offset = default_offset
		transform.basis = Basis(default_offrotate)
