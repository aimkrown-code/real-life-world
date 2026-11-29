extends CharacterBody3D
class_name DriveableCar

@export var acceleration: float = 10.0
@export var max_speed: float = 22.0
@export var reverse_speed: float = 8.0
@export var braking: float = 18.0
@export var steering_speed: float = 1.8

var speed: float = 0.0
var occupied: bool = false
var driver: WorldPlayer
var camera_pivot: Node3D
var driver_collision_layer: int
var driver_collision_mask: int

func _ready() -> void:
	_build_car()
	_build_camera()
	_setup_vehicle_input()

func _setup_vehicle_input() -> void:
	var actions := {
		"vehicle_accelerate": [KEY_W, KEY_Z, KEY_UP],
		"vehicle_reverse": [KEY_S, KEY_DOWN],
		"vehicle_left": [KEY_A, KEY_Q, KEY_LEFT],
		"vehicle_right": [KEY_D, KEY_RIGHT],
		"vehicle_brake": [KEY_SPACE]
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in actions[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)

func _build_car() -> void:
	var body_mesh := MeshInstance3D.new()
	var body := BoxMesh.new()
	body.size = Vector3(2.0, 0.65, 4.0)
	body_mesh.mesh = body
	body_mesh.position.y = 0.65
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.12, 0.24, 0.48)
	paint.metallic = 0.55
	paint.roughness = 0.32
	body_mesh.material_override = paint
	add_child(body_mesh)

	var cabin_mesh := MeshInstance3D.new()
	var cabin := BoxMesh.new()
	cabin.size = Vector3(1.65, 0.72, 1.9)
	cabin_mesh.mesh = cabin
	cabin_mesh.position = Vector3(0, 1.25, -0.15)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.2, 0.27, 0.82)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cabin_mesh.material_override = glass
	add_child(cabin_mesh)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.35, 4.0)
	collision.shape = shape
	collision.position.y = 0.7
	add_child(collision)

	for x in [-1.0, 1.0]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.38
			wheel_mesh.bottom_radius = 0.38
			wheel_mesh.height = 0.22
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.38, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.035, 0.04, 0.045)
			wheel.material_override = rubber
			add_child(wheel)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 2.1, 0)
	add_child(camera_pivot)
	var spring := SpringArm3D.new()
	spring.spring_length = 7.0
	spring.margin = 0.3
	camera_pivot.add_child(spring)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0.3, 0)
	camera.rotation_degrees.x = -10
	spring.add_child(camera)

func enter(player_node: WorldPlayer) -> void:
	if occupied:
		return
	occupied = true
	driver = player_node
	driver_collision_layer = driver.collision_layer
	driver_collision_mask = driver.collision_mask
	driver.collision_layer = 0
	driver.collision_mask = 0
	driver.visible = false
	driver.set_physics_process(false)
	camera_pivot.get_child(0).get_child(0).current = true

func exit_vehicle() -> void:
	if not occupied or driver == null:
		return
	occupied = false
	driver.global_position = global_position + global_basis.x * 2.0 + Vector3.UP
	driver.collision_layer = driver_collision_layer
	driver.collision_mask = driver_collision_mask
	driver.visible = true
	driver.set_physics_process(true)
	driver.camera_pivot.get_child(0).get_child(0).current = true
	driver = null
	speed = 0.0
	velocity = Vector3.ZERO

func _physics_process(delta: float) -> void:
	if not occupied:
		return
	if Input.is_action_just_pressed("interact"):
		exit_vehicle()
		return

	if Input.is_action_pressed("vehicle_accelerate"):
		speed = move_toward(speed, max_speed, acceleration * delta)
	elif Input.is_action_pressed("vehicle_reverse"):
		speed = move_toward(speed, -reverse_speed, acceleration * delta)
	elif Input.is_action_pressed("vehicle_brake"):
		speed = move_toward(speed, 0.0, braking * delta)
	else:
		speed = move_toward(speed, 0.0, acceleration * 0.22 * delta)

	var steering := Input.get_axis("vehicle_left", "vehicle_right")
	if absf(speed) > 0.4:
		rotate_y(-steering * steering_speed * delta * signf(speed) * clampf(absf(speed) / 7.0, 0.25, 1.0))
	var forward := -global_basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	move_and_slide()
