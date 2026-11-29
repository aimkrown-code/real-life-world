extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CAR_SCRIPT = preload("res://scripts/vehicle.gd")

var player: WorldPlayer
var car: DriveableCar
var joystick_touch := -1
var joystick_origin := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var joystick_visual: Control

func _ready() -> void:
	_setup_input()
	_build_environment()
	_spawn_player()
	_spawn_vehicle()
	_build_hud()

func _setup_input() -> void:
	var actions := {
		"move_forward": [KEY_W, KEY_Z, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_Q, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"interact": [KEY_E]
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in actions[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)

func _process(_delta: float) -> void:
	if player == null or car == null or car.occupied:
		return
	if Input.is_action_just_pressed("interact") and player.global_position.distance_to(car.global_position) < 4.5:
		car.enter(player)

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.88)
	env.ambient_light_energy = 0.7
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.1
	add_child(sun)
	var ground := StaticBody3D.new()
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	ground_mesh.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.22, 0.36, 0.23)
	ground_mat.roughness = 1.0
	ground_mesh.material_override = ground_mat
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(180, 0.5, 180)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.25
	ground.add_child(ground_collision)
	add_child(ground)
	_add_box(Vector3(0, 0.015, 0), Vector3(12, 0.03, 150), Color(0.12, 0.13, 0.15), false)
	_add_box(Vector3(0, 0.025, 0), Vector3(3.2, 0.035, 150), Color(0.78, 0.76, 0.62), false)
	for side in [-1, 1]:
		_add_box(Vector3(side * 7.5, 0.08, 0), Vector3(2.5, 0.16, 150), Color(0.55, 0.54, 0.49), true)
	for z in range(-60, 65, 20):
		for x in [-28, -16, 16, 28]:
			var height := 5.0 + float(abs(x * 3 + z * 7) % 13)
			var width := 8.0 + float(abs(x + z) % 4)
			var color := Color(0.48, 0.51, 0.55) if (x + z) % 2 == 0 else Color(0.72, 0.61, 0.48)
			_add_building(Vector3(x, height * 0.5, z), Vector3(width, height, 10), color)

func _add_box(pos: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var parent: Node3D = StaticBody3D.new() if solid else Node3D.new()
	parent.position = pos
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		parent.add_child(collision)
	add_child(parent)

func _add_building(pos: Vector3, size: Vector3, color: Color) -> void:
	var building := StaticBody3D.new()
	building.position = pos
	building.name = "Building"
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	mesh_instance.material_override = material
	building.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	building.add_child(collision)
	for floor_index in range(maxi(1, int(size.y / 3.0))):
		for window_side in [-1, 1]:
			var window := MeshInstance3D.new()
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(1.1, 1.0, 0.08)
			window.mesh = window_mesh
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.16, 0.28, 0.36)
			glass.metallic = 0.15
			window.material_override = glass
			window.position = Vector3(window_side * size.x * 0.23, -size.y * 0.5 + 1.8 + floor_index * 2.6, -size.z * 0.5 - 0.06)
			building.add_child(window)
	add_child(building)

func _spawn_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.position = Vector3(0, 1.2, 8)
	add_child(player)

func _spawn_vehicle() -> void:
	car = CAR_SCRIPT.new()
	car.name = "PlayerCar"
	car.position = Vector3(3.2, 0.0, 8.0)
	add_child(car)

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	var title := Label.new()
	title.text = "REAL LIFE : WORLD  •  PC GAMEPLAY PROTOTYPE"
	title.position = Vector2(24, 18)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color.WHITE)
	hud.add_child(title)
	var hint := Label.new()
	hint.text = "ZQSD/WASD : marcher  |  E : entrer/sortir du véhicule  |  Souris : regarder  |  Espace : frein en voiture"
	hint.position = Vector2(24, 48)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96))
	hud.add_child(hint)
	var jump := Button.new()
	jump.text = "SAUT"
	jump.size = Vector2(112, 72)
	jump.anchor_left = 1.0
	jump.anchor_top = 1.0
	jump.anchor_right = 1.0
	jump.anchor_bottom = 1.0
	jump.offset_left = -145
	jump.offset_top = -120
	jump.offset_right = -30
	jump.offset_bottom = -40
	jump.add_theme_font_size_override("font_size", 20)
	jump.button_down.connect(_jump_down)
	hud.add_child(jump)
	joystick_visual = Control.new()
	joystick_visual.set_anchors_preset(Control.PRESET_FULL_RECT)
	joystick_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_visual.draw.connect(_draw_joystick)
	hud.add_child(joystick_visual)

func _jump_down() -> void:
	if player:
		player.touch_jump = true

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < get_viewport().get_visible_rect().size.x * 0.42 and joystick_touch == -1:
			joystick_touch = event.index
			joystick_origin = event.position
			_update_joystick(event.position)
		elif not event.pressed and event.index == joystick_touch:
			joystick_touch = -1
			joystick_vector = Vector2.ZERO
			if player:
				player.move_input = Vector2.ZERO
			joystick_visual.queue_redraw()
	elif event is InputEventScreenDrag and event.index == joystick_touch:
		_update_joystick(event.position)

func _update_joystick(pos: Vector2) -> void:
	joystick_vector = ((pos - joystick_origin) / 65.0).limit_length(1.0)
	if player:
		player.move_input = joystick_vector
	joystick_visual.queue_redraw()

func _draw_joystick() -> void:
	if joystick_touch != -1:
		joystick_visual.draw_circle(joystick_origin, 58.0, Color(0.05, 0.08, 0.12, 0.35))
		joystick_visual.draw_circle(joystick_origin + joystick_vector * 48.0, 25.0, Color(0.85, 0.9, 1.0, 0.7))
