extends Node3D

var selected_units: Array = []

@export var floor_size: Vector2 = Vector2(100.0, 100.0)

var floor_y := 0.796652

func _ready() -> void:
	var nav_mesh := NavigationMesh.new()
	var half_x := floor_size.x / 2.0
	var half_z := floor_size.y / 2.0

	# Sentido antihorario (CCW) visto desde arriba (+Y)
	nav_mesh.vertices = PackedVector3Array([
		Vector3(-half_x, floor_y, -half_z),
		Vector3(-half_x, floor_y,  half_z),
		Vector3( half_x, floor_y,  half_z),
		Vector3( half_x, floor_y, -half_z),
	])
	nav_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))

	var region_rid := NavigationServer3D.region_create()
	var map_rid := get_world_3d().navigation_map
	NavigationServer3D.region_set_map(region_rid, map_rid)
	NavigationServer3D.region_set_navigation_mesh(region_rid, nav_mesh)
	NavigationServer3D.region_set_enabled(region_rid, true)
	

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var camera = get_viewport().get_camera_3d()
		var mouse_pos = get_viewport().get_mouse_position()
		
		# Lanzamos un rayo desde la cámara hacia donde apunta el ratón
		var ray_origin = camera.project_ray_origin(mouse_pos)
		var ray_end = ray_origin + camera.project_ray_normal(mouse_pos) * 1000.0
		
		var space_state = get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		var result = space_state.intersect_ray(query)
		
		if result:
			var collider = result.collider
			
			# CLIC IZQUIERDO: Seleccionar unidad
			if event.button_index == MOUSE_BUTTON_LEFT:
				print("Hit: ", collider.name, " | In units group: ", collider.is_in_group("units"))
				# Limpiamos la selección anterior
				for unit in selected_units:
					if is_instance_valid(unit) and unit.has_method("set_selected"):
						unit.set_selected(false)
				selected_units.clear()
				
				# Si hacemos clic en algo del grupo "units"
				if collider.is_in_group("units"):
					selected_units.append(collider)
					collider.set_selected(true)
			
			# CLIC DERECHO: Mover unidades seleccionadas al punto del mapa
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				print("Target pos: ", result.position, " | Selected count: ", selected_units.size())
				if not selected_units.is_empty():
					var target_position = result.position
					for unit in selected_units:
						if is_instance_valid(unit) and unit.has_method("set_target_position"):
							unit.set_target_position(target_position)
