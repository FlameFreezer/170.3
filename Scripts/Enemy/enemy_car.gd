class_name Enemy extends RigidBody3D

@export var hp: float = 2.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	self.global_position = self.global_position.lerp(self.get_tree().get_first_node_in_group("player").global_position, delta / 10)
