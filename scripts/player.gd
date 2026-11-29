extends CharacterBody3D
class_name WorldPlayer

@export var move_speed: float = 6.0
@export var acceleration: float = 18.0
@export var jump_velocity: float = 5.0
@export var mouse_sensitivity: float = 0.003

var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var move_input := Vector2.ZERO
var camera_pivot: Node3D
var touch_jump := false
var look_touch_id := -1
var last_look_position := Vector2.ZERO

func _ready() -> void:
	_build_visual()
	_build_camera()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_visual() -> void:
	var body_mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	body_mesh.mesh = capsule
	body_mesh.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.32, 0.72)
	body_mesh.material_override = material
	add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.55, 0)
	add_child(camera_pivot)
	var spring := SpringArm3D.new()
	spring.spring_length = 5.0
	spring.margin = 0.2
	camera_pivot.add_child(spring)
	var camera := Camera3D.new()
	camera.rotation_degrees.x = -12.0
	spring.add_child(camera)
	camera.current = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * mouse_sensitivity, -0.65, 0.35)
	elif event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			look_touch_id = event.index
			last_look_position = event.position
		elif not event.pressed and event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == look_touch_id:
		var drag_delta: Vector2 = event.position - last_look_position
		camera_pivot.rotate_y(-drag_delta.x * 0.006)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - drag_delta.y * 0.004, -0.65, 0.35)
		last_look_position = event.position

func _physics_process(delta: float) -> void:
	var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction_input := move_input
	if keyboard.length() > 0.05:
		direction_input = keyboard
	var basis := camera_pivot.global_transform.basis
	var direction := basis.x * direction_input.x + basis.z * direction_input.y
	direction.y = 0
	direction = direction.normalized()
	velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif touch_jump or Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
	touch_jump = false
	move_and_slide()
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)
