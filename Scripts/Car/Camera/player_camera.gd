extends Camera3D

@export var reticle: Control

@export var circleRadius: float

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	var detected = false
	var enemies: Array[Node] = get_tree().get_nodes_in_group('enemy_cars')
	for enemy: Enemy in enemies:
		var angle_to_enemy: float = (enemy.global_position - self.global_position).angle_to(global_transform.basis * Vector3.FORWARD)
		
		# Raycast (probably should exist elsewhere, but this is a prototype)
		var space_state = self.get_world_3d().direct_space_state
		var raycast_query = PhysicsRayQueryParameters3D.create(self.global_position, enemy.global_position)
		raycast_query.collide_with_areas = true
		var isVisible: bool = space_state.intersect_ray(raycast_query).collider is Enemy
		if self.unproject_position(enemy.global_position).distance_to(self.get_viewport().size / 2) <= circleRadius && angle_to_enemy < PI / 2 && isVisible:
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
