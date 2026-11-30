extends Control

@export var radius: float
var color: Color

func _draw() -> void:
	draw_arc(get_viewport().size / 2, radius, 0, 360, 16, color)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	color = Color(1,1,1,1)

func updateColor(color: Color) -> void:
	self.color = color

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
