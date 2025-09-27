extends CharacterBody3D

# Player nodes

@onready var head = $head
@onready var standing_collision_shape = $standing_collision_shape
@onready var crouching_collision_shape = $crouching_collision_shape
@onready var ray_cast_3d = $RayCast3D

# Speed vars

var current_speed = 5.0

const WALKING_SPEED = 5.0
const SPRINTING_SPEED = 8.0
const CROUCHING_SPEED = 3.0
const SLIDING_SPEED = 15.0

# Movement vars

const JUMP_VELOCITY = 4.5

var direction = Vector3.ZERO

var lerp_speed = 10.0

# Input vars

const MOUSE_SENS = 0.05
var crouching_depth = -0.5

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event):
	# Mouse logic
	if event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x * MOUSE_SENS))
		head.rotate_x(deg_to_rad(-event.relative.y * MOUSE_SENS))
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))
		
func _physics_process(delta):
	# Handle movement state
	
	# Sliding
	if Input.is_action_pressed("sprint") and Input.is_action_pressed("crouch"):
		if current_speed == WALKING_SPEED or current_speed == SPRINTING_SPEED:  # Initialize sliding speed only once
			current_speed = SLIDING_SPEED
		current_speed = max(lerp(current_speed, 0.0, 1 * delta), 0.0)  # Ensure speed never goes below 0
	elif Input.is_action_pressed("sprint"):
		current_speed = SPRINTING_SPEED
	else:
		current_speed = WALKING_SPEED
	
	# Crouching
	if Input.is_action_pressed("crouch"):
		if !Input.is_action_pressed("sprint"):
			current_speed = CROUCHING_SPEED
			
		head.position.y = lerp(head.position.y, 1.8 + crouching_depth, delta * lerp_speed)
		standing_collision_shape.disabled = true
		crouching_collision_shape.disabled = false
		
	elif !ray_cast_3d.is_colliding():
		# Standing
		standing_collision_shape.disabled = false
		crouching_collision_shape.disabled = true
		
		head.position.y = lerp(head.position.y, 1.8, delta * (lerp_speed * 0.5))  # Smoother rise
	
	# Add gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle jump
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle movement/deceleration
	var input_dir = Input.get_vector("left", "right", "forward", "backward")
	direction = lerp(direction, (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(), delta * lerp_speed)
	
	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	move_and_slide()
