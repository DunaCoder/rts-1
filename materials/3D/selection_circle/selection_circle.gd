@tool
extends Node3D

@export_range(0.1, 50.0, 0.05) var radius: float = 1.0:
	set(value):
		radius = value
		_update_ring()

@export_range(0.01, 2.0, 0.01) var thickness: float = 0.08:
	set(value):
		thickness = value
		_update_ring()

@export var color: Color = Color(0.2, 1.0, 0.3, 0.9):
	set(value):
		color = value
		_update_ring()

@onready var _ring_mesh: MeshInstance3D = $RingMesh


func _ready() -> void:
	_setup_ring()
	_update_ring()


func _setup_ring() -> void:
	if not is_instance_valid(_ring_mesh):
		return

	if not (_ring_mesh.mesh is TorusMesh):
		_ring_mesh.mesh = TorusMesh.new()

	var torus := _ring_mesh.mesh as TorusMesh
	torus.rings = 48
	torus.ring_segments = 16

	if not (_ring_mesh.material_override is StandardMaterial3D):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring_mesh.material_override = mat


func _update_ring() -> void:
	if not is_instance_valid(_ring_mesh):
		return
	if not (_ring_mesh.mesh is TorusMesh) or not (_ring_mesh.material_override is StandardMaterial3D):
		_setup_ring()

	var torus := _ring_mesh.mesh as TorusMesh
	var mat := _ring_mesh.material_override as StandardMaterial3D

	var inner_r := maxf(0.05, radius - thickness * 0.5)
	var outer_r := inner_r + thickness
	torus.inner_radius = inner_r
	torus.outer_radius = outer_r

	mat.albedo_color = color
