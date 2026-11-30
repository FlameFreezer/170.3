@tool
extends StaticBody3D

@export var mesh: MeshInstance3D
@export var color: Color = Color.WHITE:
	set(value):
		color = value
		var material: StandardMaterial3D = mesh.get_active_material(0)
		material.albedo_color = color
		mesh.set_surface_override_material(0, material)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
