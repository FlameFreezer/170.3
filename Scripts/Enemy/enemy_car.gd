class_name Enemy extends RigidBody3D

@export var hp: float = 2.0
@export var speed: float

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	self.global_position.y = player.global_position.y
	var forward: Vector3 = transform.basis * Vector3.FORWARD
	#self.global_position += forward * speed * delta
	var new_dir: Vector3 = (player.global_position - global_position).normalized()
	var axis: Vector3 = forward.cross(new_dir)
	rotate_y(forward.angle_to(new_dir) * signf(axis.y))
	move_and_collide(forward * speed * delta)
