extends CharacterBody3D

var camera: Camera3D = null
@export var speed: float = 100.
@export var look_speed: float = .75
@export var mouse_sensitivity := 1.
@export var joylook_sensitivity := 1.
@export var camera_look_dir := Vector2.ZERO
@export var camera_look_decay := 30.

func find_camera() -> Camera3D:
	for node in get_children():
		if node is Camera3D:
			return node
	return null

func _ready() -> void:
	if camera == null:
		camera = find_camera()

func move_camera(delta: float):
	rotate_y(camera_look_dir.x * delta)
	camera.rotate_x(camera_look_dir.y * delta)
	camera_look_dir = lerp(camera_look_dir, Vector2.ZERO, delta * camera_look_decay)
	if camera_look_dir.length() < 0.1:
		camera_look_dir = Vector2.ZERO

func normalize_limit(vec: Vector2) -> Vector2:
	if vec.length() > 1.0:
		return vec.normalized()
	return vec

func _input(event: InputEvent) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion:
		var where: Vector2 = (-event.relative * mouse_sensitivity)
		camera_look_dir = normalize_limit(where) * look_speed * (camera_look_dir.length() + 1.)
	elif event.is_action("look"):
		var where := (Input.get_vector("look_left", "look_right", "look_up", "look_down") * joylook_sensitivity)
		camera_look_dir = normalize_limit(where) * look_speed * (camera_look_dir.length() + 1.)

func move_player(delta: float):
	var dir2D := Input.get_vector("left", "right", "up", "down").rotated(-rotation.y)
	dir2D = normalize_limit(dir2D)
	velocity = Vector3(dir2D.x, 0.0, dir2D.y) * speed * delta
	move_and_slide()

func _process(delta: float) -> void:
	move_player(delta)
	move_camera(delta)
