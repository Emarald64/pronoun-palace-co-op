extends CharacterBody2D


signal landed

var run_speed = 20
var jump_speed = -600
var gravity = 2000
var grounded: bool = false

var has_double_jump := false
var used_double_jump := false

@onready var hitbox: Area2D = %Area2D
#@onready var camera: Camera2D = %Camera2D

#@export var authority:=0

func _enter_tree() -> void:
	set_multiplayer_authority(int(name))

func _process(delta: float) -> void :
	if not is_multiplayer_authority():
		return
	if not grounded and is_on_floor():
		grounded = true
		used_double_jump=false
		landed.emit()
	elif grounded and not is_on_floor():
		grounded = false
	if has_node("Camera2D"):
		$Camera2D.position = Vector2(20 * velocity.x / 100, 20 * velocity.y / 100)


func get_input() -> void :

	if not is_multiplayer_authority():
		return

	if velocity.x != 0:
		velocity.x *= 0.9

	var right = Input.is_action_pressed("ui_right")
	var left = Input.is_action_pressed("ui_left")
	var jump = Input.is_action_just_pressed("click_tile")

	if is_on_floor() and jump:
		velocity.y = jump_speed
	elif is_on_wall() and jump:
		velocity.y = jump_speed
		velocity.x = 1750 * get_wall_normal().x
	elif is_touching_orb() and jump:
		var orb: Node2D = get_touching_orb()
		if orb.is_in_group("dark_orb"):
			if orb.enabled:
				velocity.y = jump_speed
				orb.use()
		elif orb.is_in_group("bounce_orb"):
			velocity.y = - velocity.y
			orb.use()
		else:
			velocity.y = jump_speed
			orb.use()
	elif jump and has_double_jump and not used_double_jump:
		velocity.y = jump_speed
		used_double_jump=true

	if right:
		velocity.x += run_speed
	elif left:
		velocity.x -= run_speed


func _physics_process(delta) -> void :
	if not is_multiplayer_authority():
		return
	
	velocity.y += gravity * delta
	get_input()
	move_and_slide()


func is_touching_orb(is_dark: bool = false) -> bool:
	var areas: = hitbox.get_overlapping_areas()
	for area in areas:
		if is_dark:
			if area.is_in_group("dark_orb"):
				return true
		elif area.is_in_group("orb"):
			return true

	return false


func get_touching_orb(is_dark: bool = false) -> Node2D:
	var areas: = hitbox.get_overlapping_areas()
	for area in areas:
		if is_dark:
			if area.is_in_group("dark_orb"):
				return area.get_parent()
		elif area.is_in_group("orb"):
			return area.get_parent()

	return

func get_double_jump():
	has_double_jump=true
