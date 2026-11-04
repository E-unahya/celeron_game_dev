extends CharacterBody3D

class_name Player

@export var SPEED = 5.0
@export var JUMP_VELOCITY = 12.0

@export var accel: float = 15.0  # 加速の鋭さ
@export var friction: float = 10.0 # 摩擦（止まりやすさ）
@export var fall_gravity_mult : float = 0.04 # どれくらい早く落ちるのか
@export var low_jump_mult : float = 0.02 # ジャンプボタンをHanasitaTokiniGensokusuru

## 攻撃中です
@export var attack_now : bool = false

## 所持しているフルーツの数、後々、cfgファイルに読み込む
@export_range(0, 100, 1.0) var fruits_counter : int = 0

## クラッシュ的にダイヤとかのポジションにするべきか？コインを


## プレイヤーのアニメーションツリー
@onready var animation_player : AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var animation_tree = get_node("AnimationTree")
var state_machine : AnimationNodeStateMachinePlayback

@onready var character_armature : Node3D = get_node_or_null("CharacterArmature")

## The RayCast is Judge shadow position
@onready var shadow_ray_cast_3d: RayCast3D = $ShadowRayCast3D
@onready var shadow_mesh: MeshInstance3D = $ShadowMesh

@onready var spin_area: Area3D = $SpinArea
@onready var spin_collision: CollisionShape3D = $SpinArea/SpinCollision
@onready var debug_label: Label = $DebugLabel

@export var check_point : Vector3

# 残りライフポイントを入れるべきか？
@export var zanki : int = 3

# 特殊なカメラのときはこいつの出番
@export var special_camera : Camera3D = null

signal dead
signal still_alive

var rotation_speed : float = 5.0

var target_rotation : float = 0.0

var coyote_time : float = 0.15
var coyote_time_counter : float = 0.0

var is_dead : bool = false
var _spin_attack_active: bool = false

# ダメージを受けたときの管理、ハザード編
enum Hazard {
	NONE = -1,
	CYLINDER = 0,
	SAW = 1,
	SPIKE_TRAP = 2
}

func _ready() -> void:
	check_point = self.global_position
	animation_tree.active = true
	state_machine = animation_tree.get("parameters/playback")
	state_machine.travel("IdleAndRun")
	_set_spin_attack_active(false, true)

func _physics_process(delta: float) -> void:
	var current_gravity = get_gravity() * 2.5
	if not is_on_floor():
		if velocity.y < 3:
			# 1. 落下中は重力を強くして「キレ」を出す
			current_gravity *= fall_gravity_mult
		elif velocity.y > -3:
			# なんでか知らないけどこれで動きが安定するっぽい、まじ意味不明
			if not Input.is_action_just_released("ui_accept"):
				current_gravity.y *= low_jump_mult
		else:
			current_gravity = get_gravity()
		coyote_time_counter -= delta
		velocity += current_gravity
	else:
		coyote_time_counter = coyote_time

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and ( is_on_floor() or coyote_time_counter > 0.0):
		velocity.y = JUMP_VELOCITY
		coyote_time_counter = 0.0

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var input_direction := Vector3(input_dir.x, 0, input_dir.y).normalized()
	var move_direction := Vector3.ZERO

	if input_direction:
		if special_camera:
			var special_camera_basis = special_camera.global_transform.basis

			var forward = special_camera_basis.z
			forward.y = 0
			var right = special_camera_basis.x
			right.y = 0
			# カメラから見た「前」と「右」に、入力を掛け合わせる
			move_direction = (forward.normalized() * input_direction.z) + (right.normalized() * input_direction.x)
			move_direction = move_direction.normalized()

			# 3. 実際にプレイヤーを動かすベクトルに適用
			velocity.x = move_direction.x * SPEED
			velocity.z = move_direction.z * SPEED
		else:
			move_direction = input_direction
			velocity.x = lerp(velocity.x ,move_direction.x * SPEED, accel * delta)
			velocity.z = lerp(velocity.z, move_direction.z * SPEED, accel * delta)
			# rotateさせるのどうすればいい？

		if move_direction.length() > 0.0:
			target_rotation = atan2(-move_direction.x, -move_direction.z)
			character_armature.rotation.y = lerp_angle(
				character_armature.rotation.y,
				target_rotation,
				rotation_speed * delta
			)
	else:
		velocity.x = lerp(velocity.x, 0.0, friction * delta)
		velocity.z = lerp(velocity.z, 0.0, friction * delta)	
	# ここからトラップに落ちたらの処理

	# Check Shadow Position
	if shadow_ray_cast_3d.is_colliding():
		shadow_mesh.show()
		var shadow_mesh_position : Vector3
		if velocity.y < 0:
			shadow_mesh_position = shadow_ray_cast_3d.get_collision_point() + Vector3(0, 0.3, 0)
		else:
			shadow_mesh_position = shadow_ray_cast_3d.get_collision_point() + Vector3(0, 0.05, 0)
		shadow_mesh.global_position = shadow_mesh_position
	
	if velocity.x > 10 or velocity.z > 10 or velocity.x < -10 or velocity.z < -10:
		debug_label.text = "Current Gravity is " + str(current_gravity)+"\n velocity is " + str(velocity)
		velocity = velocity.normalized()
	move_and_slide()


func _process(_delta: float) -> void:
	# あるきのアニメーションを実装するためにこのようにしている
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := Vector3(input_dir.x, 0, input_dir.y).normalized()
	if not is_on_floor():
		state_machine.travel("JumpStateMachine")
	else:
		state_machine.travel("IdleAndRun")

	if velocity.length() > 0.1:
		animation_tree.set("parameters/IdleAndRun/IdleAndRun/blend_amount", direction.length())
	if Input.is_action_just_pressed("spin_attack"):
		state_machine.travel("SpinAttack")

	attack_now = state_machine.get_current_node() == "SpinAttack"
	_set_spin_attack_active(attack_now)

	# 死んだときのプロセス
	if is_dead:
		die()


## SpinArea の表示状態は物理当たり判定を有効化しないため、両方をスピン状態に同期する。
func _set_spin_attack_active(active: bool, force: bool = false) -> void:
	if not force and _spin_attack_active == active:
		return

	_spin_attack_active = active
	spin_area.visible = active
	spin_area.monitoring = active
	spin_collision.set_deferred("disabled", not active)


func _on_rakka_area_body_entered(body: Node3D) -> void:
	if body is Player:
		# TODO ここで落下音がピューってなってそれが終わったらリロードの処理を行う
		die()


func bounce(bounce_num: float = 1.0) -> void:
	velocity.y = JUMP_VELOCITY * bounce_num
	coyote_time_counter = 0.0


func die() -> void:
	state_machine.travel("Death")
	velocity = Vector3.ZERO
	move_and_slide()
	if zanki == 0:
		await get_tree().create_timer(1.0).timeout
		dead.emit()
	else:
		set_physics_process(false)
		set_process(false)
		await get_tree().create_timer(1.0).timeout
		is_dead = false
		global_position = check_point
		still_alive.emit()
		# TODO、再生するアニメーションをなんとか導入する。
		set_process(true)
		set_physics_process(true)
