## Attach to a MeshInstance3D. Fits a private material when the scene starts.
extends MeshInstance3D

const Fit = preload("res://addons/gemlab/optics/fit.gd")

## Choose a .tres from addons/gemlab/materials.
@export var preset: ShaderMaterial = preload("res://addons/gemlab/materials/diamond.tres")

func _ready() -> void:
	refit()

## Call after replacing mesh or preset at runtime, never once per frame.
func refit() -> void:
	if mesh == null or preset == null:
		push_warning("GEMLAB requires a mesh and a material preset.")
		return
	material_override = Fit.apply(mesh, preset)
