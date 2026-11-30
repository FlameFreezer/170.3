extends Camera3D

@export var circleRadius: float

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	for enemy in self.get_tree().get_nodes_in_group('enemy_cars'):
		if self.unproject_position(enemy.global_position).distance_to(self.get_viewport().size / 2) <= circleRadius:
			print("Locking on enemy")
