extends Control

@export var radius: float

func _draw() -> void:
	draw_arc(get_viewport().size / 2, radius, 0, 360, 16, Color(1, 1, 1, 1))

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
