class_name ParkwerkPlayer
extends CharacterBody3D
## First-Person-Controller fuer PARKWERK.
##
## Laufen (WASD / linker Stick), Springen (Space / A), Sprinten (Shift),
## Maus-Look bei gefangener Maus. Esc gibt die Maus frei, Klick faengt sie
## wieder ein. Alle Aktionen kommen aus der Input Map in project.godot.

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.5
@export var jump_velocity: float = 5.2
@export var mouse_sensitivity: float = 0.0022

## Von ParkwerkMain gesetzt: true = keine Bewegungs-/Blicksteuerung
## (Menues offen). Maus-Modi und Esc verwaltet allein ParkwerkMain.
var controls_locked: bool = true

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_head.rotate_x(-event.relative.y * mouse_sensitivity)
		_head.rotation.x = clamp(_head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	if controls_locked:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed)
		move_and_slide()
		return

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()
