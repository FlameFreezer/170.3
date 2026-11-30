extends Camera3D

var lockTime: float = 2
var maxLockTime: float = 2
@export var reticle: Control

@export var circleRadius: float

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	var detected = false
	for enemy in self.get_tree().get_nodes_in_group('enemy_cars'):
		if self.unproject_position(enemy.global_position).distance_to(self.get_viewport().size / 2) <= circleRadius:
			print("detected", lockTime)
			if lockTime > 0:
				lockTime -= delta
				detected = true
			else:
				enemy.queue_free()
				lockTime = maxLockTime
				detected = false
			reticle.updateColor(Color(1, 1, 0, 1))
			reticle.queue_redraw()
		else:
			reticle.updateColor(Color(1, 1, 1, 1))
			reticle.queue_redraw()
	if not detected:
		lockTime = maxLockTime
		reticle.updateColor(Color(1,1,1,1))
		reticle.queue_redraw()
