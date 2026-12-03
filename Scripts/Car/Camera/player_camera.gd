extends Camera3D

@export var reticle: Control

@export var circleRadius: float

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	var detected = false
	var enemies: Array[Node] = get_tree().get_nodes_in_group('enemy_cars')
	for enemy: Enemy in enemies:
		if self.unproject_position(enemy.global_position).distance_to(self.get_viewport().size / 2) <= circleRadius:
			detected = true
			enemy.hp -= delta
			if enemy.hp <= 0.0:
				enemy.queue_free()
	if not detected:
		reticle.updateColor(Color(1,1,1,1))
		reticle.queue_redraw()
	else:
		reticle.updateColor(Color(1, 1, 0, 1))
		reticle.queue_redraw()
