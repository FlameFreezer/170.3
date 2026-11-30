extends Camera3D

@export var enemies: Array[Node3D]
@export var circleRadius: float

func _ready() -> void:
	print("Player camera entered the scene tree!")

func _process(delta: float) -> void:
	for enemy in self.get_tree().get_nodes_in_group('enemy_cars'):
		print(self.unproject_position(enemy.global_position))
		#if self.unproject_position(enemy.global_position).distance_to(self.get_viewport().size / 2) <= circleRadius:
			#print("Locking on enemy")
