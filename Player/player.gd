extends RigidBody2D

@export var THRUST_FORCE: float = 200.0
@export var ROTATION_SPEED: float = 2.0
@export var bullet_scene: PackedScene

@onready var marker: Marker2D = $Marker2D

func _physics_process(delta):
	# Update marker position and rotation
	var mouse_position = get_global_mouse_position()
	if marker:
		var direction_to_mouse = (mouse_position - global_position).normalized()

		# Set marker position at a fixed distance from the player
		var marker_distance := 23.0  # Adjust this value as needed
		marker.global_position = global_position + direction_to_mouse * marker_distance

		# Rotate marker to point towards the mouse
		marker.rotation = direction_to_mouse.angle()
	else:
		push_error("Marker node not found!")

	# Check for mouse click to instantiate a bullet and apply impulse
	if Input.is_action_just_pressed("L_click") and bullet_scene:
		var bullet = bullet_scene.instantiate()
		get_parent().add_child(bullet)
		# Spawn bullet at marker position if available, otherwise at player
		if marker:
			bullet.global_position = marker.global_position
		else:
			bullet.global_position = global_position
		# Calculate impulse direction away from the player
		var direction = (mouse_position - global_position).normalized()
		var impulse_strength := 300.0  # Adjust this value as needed
		# Apply the player's velocity to the bullet to avoid collision
		var player_velocity = linear_velocity
		bullet.apply_central_impulse((direction * impulse_strength) + player_velocity)

	# Rotate the player (Asteroids-like rotation)
	if Input.is_action_pressed("player_left"):
		apply_torque_impulse(-ROTATION_SPEED)
	elif Input.is_action_pressed("player_right"):
		apply_torque_impulse(ROTATION_SPEED)

	# Apply thrust
	if Input.is_action_pressed("player_up"):
		var thrust := Vector2(0, -THRUST_FORCE).rotated(rotation)
		apply_central_force(thrust)

# Improved screen wrapping logic using _integrate_forces approach
func _integrate_forces(state):
	var xform = state.transform
	var screen_size = get_viewport_rect().size
	xform.origin.x = wrapf(xform.origin.x, 0.0, screen_size.x)
	xform.origin.y = wrapf(xform.origin.y, 0.0, screen_size.y)
	state.transform = xform
