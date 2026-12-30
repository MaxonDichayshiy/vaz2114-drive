extends Node3D

# Lightweight procedural VAZ-2114-inspired prototype.
# Geometry is an approximation for driving tests, not a scan or CAD-accurate model.

var car: CharacterBody3D
var car_visual: Node3D
var camera: Camera3D
var speed_kmh := 0.0
var steering := 0.0
var throttle := 0.0
var brake := 0.0
var reverse_input := 0.0
var camera_mode := 0
var speed_label: Label
var gear_label: Label
var touch_layer: CanvasLayer

const MAX_SPEED := 42.0
const REVERSE_SPEED := 11.0
const ACCELERATION := 13.0
const BRAKING := 25.0
const DRAG := 3.2

func _ready() -> void:
	_setup_input()
	_make_world()
	_make_car()
	_make_camera()
	_make_hud()

func _physics_process(delta: float) -> void:
	if car == null:
		return
	var forward_speed := -car.velocity.dot(car.global_transform.basis.z)
	var target_accel := 0.0
	if Input.is_action_pressed("accelerate"):
		target_accel += ACCELERATION
	if Input.is_action_pressed("reverse"):
		if forward_speed > 1.0:
			target_accel -= BRAKING
		else:
			target_accel -= ACCELERATION * 0.65
	if Input.is_action_pressed("brake"):
		target_accel = -sign(forward_speed) * BRAKING
		car.velocity -= car.velocity * minf(DRAG * delta, 1.0)
		car.velocity += -car.global_transform.basis.z * target_accel * delta
	else:
		car.velocity += -car.global_transform.basis.z * target_accel * delta
		if absf(target_accel) < 0.01:
			car.velocity -= car.velocity * minf(DRAG * delta * 0.45, 1.0)

	var local_speed := -car.velocity.dot(car.global_transform.basis.z)
	var steer_input := Input.get_axis("steer_right", "steer_left")
	var steer_strength := clampf(absf(local_speed) / 8.0, 0.12, 1.0)
	steering = lerpf(steering, steer_input, minf(delta * 4.5, 1.0))
	car.rotate_y(steering * steer_strength * delta * 1.55 * signf(local_speed if absf(local_speed) > 0.2 else 1.0))
	car.velocity.y -= 24.0 * delta
	car.move_and_slide()
	speed_kmh = car.velocity.length() * 3.6
	if speed_label:
		speed_label.text = "%03d" % int(round(speed_kmh))
	if gear_label:
		gear_label.text = "R" if local_speed < -0.5 else ("D" if local_speed > 0.5 else "N")
	_update_camera(delta)

func _setup_input() -> void:
	var actions := {
		"accelerate": [KEY_W, KEY_UP],
		"reverse": [KEY_S, KEY_DOWN],
		"steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT],
		"brake": [KEY_SPACE]
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in actions[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)

func _make_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.86)
	env.ambient_light_energy = 0.75
	world_env.environment = env
	add_child(world_env)

	var ground := StaticBody3D.new()
	ground.position.y = -0.35
	var ground_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(220.0, 0.5, 520.0)
	ground_mesh.mesh = plane
	ground_mesh.material_override = _mat(Color(0.20, 0.34, 0.22))
	ground.add_child(ground_mesh)
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = plane.size
	ground_shape.shape = ground_box
	ground.add_child(ground_shape)
	add_child(ground)

	_add_box(self, Vector3(0, -0.04, -100), Vector3(11.0, 0.12, 420.0), Color(0.16, 0.17, 0.19))
	for z in range(-300, 120, 12):
		_add_box(self, Vector3(0, 0.035, float(z)), Vector3(0.13, 0.025, 5.0), Color(0.9, 0.88, 0.72))
	for side in [-1.0, 1.0]:
		_add_box(self, Vector3(side * 5.45, 0.03, -100), Vector3(0.12, 0.04, 420), Color(0.88, 0.86, 0.78))
		for z in range(-240, 100, 34):
			_add_box(self, Vector3(side * 9.0, 2.0, float(z)), Vector3(5.5, 4.0, 7.0), Color(0.42, 0.46, 0.48))
			_add_box(self, Vector3(side * 9.0, 4.05, float(z)), Vector3(5.8, 0.18, 7.3), Color(0.25, 0.28, 0.31))

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	add_child(sun)

func _make_car() -> void:
	car = CharacterBody3D.new()
	car.name = "VAZ2114"
	car.position = Vector3(0, 1.0, 0)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.72, 1.25, 3.85)
	collision.shape = shape
	collision.position.y = 0.15
	car.add_child(collision)
	car_visual = Node3D.new()
	car.add_child(car_visual)

	# Body shell, hood, cabin and bumpers.
	_add_box(car_visual, Vector3(0, 0.05, 0), Vector3(1.78, 0.62, 3.85), Color(0.035, 0.20, 0.58))
	_add_box(car_visual, Vector3(0, 0.40, 0.48), Vector3(1.62, 0.45, 1.55), Color(0.035, 0.23, 0.64))
	_add_box(car_visual, Vector3(0, 0.63, -0.52), Vector3(1.48, 0.72, 1.72), Color(0.025, 0.17, 0.43))
	_add_box(car_visual, Vector3(0, 0.66, -0.52), Vector3(1.50, 0.45, 1.60), Color(0.10, 0.16, 0.20))
	_add_box(car_visual, Vector3(0, 0.72, -1.88), Vector3(1.82, 0.24, 0.16), Color(0.07, 0.07, 0.08))
	_add_box(car_visual, Vector3(0, -0.20, 1.94), Vector3(1.84, 0.24, 0.16), Color(0.08, 0.08, 0.09))
	_add_box(car_visual, Vector3(0, 0.30, 2.0), Vector3(0.55, 0.18, 0.05), Color(0.95, 0.88, 0.68))
	for x in [-0.66, 0.66]:
		_add_box(car_visual, Vector3(x, 0.28, -1.94), Vector3(0.32, 0.20, 0.07), Color(0.72, 0.04, 0.035))
		_add_box(car_visual, Vector3(x, 0.20, 1.78), Vector3(0.28, 0.15, 0.08), Color(0.96, 0.91, 0.78))
		_add_box(car_visual, Vector3(x, 0.02, 0.0), Vector3(0.045, 0.35, 3.05), Color(0.02, 0.08, 0.22))
		_add_box(car_visual, Vector3(x * 1.30, 0.40, -0.10), Vector3(0.28, 0.20, 0.12), Color(0.025, 0.03, 0.035))
		for z in [-1.28, 1.28]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.36
			cylinder.bottom_radius = 0.36
			cylinder.height = 0.22
			wheel.mesh = cylinder
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x * 1.02, -0.27, z)
			wheel.material_override = _mat(Color(0.035, 0.04, 0.045))
			car_visual.add_child(wheel)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.17
			hub_mesh.bottom_radius = 0.17
			hub_mesh.height = 0.23
			hub.mesh = hub_mesh
			hub.rotation_degrees.z = 90
			hub.position = wheel.position
			hub.material_override = _mat(Color(0.48, 0.50, 0.53))
			car_visual.add_child(hub)
	add_child(car)

func _make_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70.0
	add_child(camera)
	camera.position = Vector3(0, 4.5, 7.8)
	camera.look_at(car.global_position, Vector3.UP)

func _update_camera(delta: float) -> void:
	if camera == null or car == null:
		return
	var back := 7.8 if camera_mode == 0 else 3.4
	var height := 4.5 if camera_mode == 0 else 2.1
	var target := car.global_position + car.global_transform.basis * Vector3(0, height, back)
	camera.global_position = camera.global_position.lerp(target, minf(delta * 5.0, 1.0))
	camera.look_at(car.global_position + Vector3(0, 0.7, 0), Vector3.UP)

func _make_hud() -> void:
	touch_layer = CanvasLayer.new()
	add_child(touch_layer)
	var panel := ColorRect.new()
	panel.color = Color(0.015, 0.025, 0.04, 0.62)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(190, 94)
	touch_layer.add_child(panel)
	speed_label = Label.new()
	speed_label.position = Vector2(34, 18)
	speed_label.add_theme_font_size_override("font_size", 46)
	speed_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1))
	panel.add_child(speed_label)
	var units := Label.new()
	units.text = "КМ/Ч"
	units.position = Vector2(128, 57)
	units.add_theme_font_size_override("font_size", 14)
	panel.add_child(units)
	gear_label = Label.new()
	gear_label.position = Vector2(165, 18)
	gear_label.add_theme_font_size_override("font_size", 22)
	panel.add_child(gear_label)

	var title := Label.new()
	title.text = "ВАЗ-2114  •  ТЕСТ-ДРАЙВ"
	title.anchor_left = 0.5
	title.anchor_right = 0.5
	title.position = Vector2(-135, 18)
	title.size = Vector2(270, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_font_size_override("font_size", 16)
	touch_layer.add_child(title)

	_add_touch_button("◀", Vector2(24, -100), "steer_left", true)
	_add_touch_button("▶", Vector2(112, -100), "steer_right", true)
	_add_touch_button("ГАЗ", Vector2(-190, -100), "accelerate", false)
	_add_touch_button("ТОРМ", Vector2(-100, -100), "brake", false)
	_add_action_button("КАМЕРА", Vector2(-112, 22), _toggle_camera)
	_add_action_button("СБРОС", Vector2(-112, 66), _reset_car)
	_add_help()

func _add_touch_button(caption: String, offset: Vector2, action: String, left_side: bool) -> void:
	var b := Button.new()
	b.text = caption
	b.anchor_left = 0.0 if left_side else 1.0
	b.anchor_right = 0.0 if left_side else 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.position = offset
	b.size = Vector2(78, 72)
	b.add_theme_font_size_override("font_size", 20)
	b.button_down.connect(func(): Input.action_press(action))
	b.button_up.connect(func(): Input.action_release(action))
	touch_layer.add_child(b)

func _add_action_button(caption: String, offset: Vector2, callback: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.position = offset
	b.size = Vector2(94, 38)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(callback)
	touch_layer.add_child(b)

func _add_help() -> void:
	var hint := Label.new()
	hint.text = "W/↑ газ   S/↓ назад   A/D поворот   ПРОБЕЛ тормоз   C камера   R сброс"
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.position = Vector2(-240, -30)
	hint.size = Vector2(480, 22)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	touch_layer.add_child(hint)

func _toggle_camera() -> void:
	camera_mode = 1 - camera_mode

func _reset_car() -> void:
	car.global_position = Vector3(0, 1.0, 0)
	car.rotation = Vector3.ZERO
	car.velocity = Vector3.ZERO
	speed_kmh = 0.0

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_C:
			_toggle_camera()
		elif event.physical_keycode == KEY_R:
			_reset_car()

func _add_box(parent: Node, pos: Vector3, dimensions: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _mat(color)
	parent.add_child(mesh_instance)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material
