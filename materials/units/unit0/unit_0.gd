extends CharacterBody3D

@export var movement_speed: float = 5.0
@export var acceleration: float = 20.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var selection_ring: MeshInstance3D = $SelectionRing
@onready var path_line: MeshInstance3D = $PathLine

var is_selected: bool = false


func _ready() -> void:
	set_physics_process(false)

	if selection_ring:
		selection_ring.visible = false

	navigation_agent.velocity_computed.connect(_on_velocity_computed)
	navigation_agent.target_reached.connect(_on_target_reached)


func set_target_position(target_pos: Vector3) -> void:
	print("finished: ", navigation_agent.is_navigation_finished(), " | next: ", navigation_agent.get_next_path_position(), " | pos: ", global_position)
	navigation_agent.target_position = target_pos
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if navigation_agent.is_navigation_finished():
		_on_target_reached()
		return

	if is_selected:
		draw_navigation_path()

	var next_location: Vector3 = navigation_agent.get_next_path_position()
	var direction: Vector3 = next_location - global_position
	direction.y = 0.0

	var desired_velocity: Vector3 = Vector3.ZERO
	if direction.length_squared() > 0.0001:
		desired_velocity = direction.normalized() * movement_speed

	var new_velocity: Vector3 = velocity.move_toward(desired_velocity, acceleration * delta)
	navigation_agent.set_velocity(new_velocity)


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	safe_velocity.y = 0.0
	velocity = safe_velocity

	if velocity.length_squared() > 0.0001:
		var look_target: Vector3 = global_position + Vector3(velocity.x, 0.0, velocity.z)
		if global_position.distance_to(look_target) > 0.001:
			look_at(look_target, Vector3.UP)

	move_and_slide()


func _on_target_reached() -> void:
	velocity = Vector3.ZERO
	clear_path_visual()
	set_physics_process(false)


func set_selected(selected: bool) -> void:
	is_selected = selected
	if selection_ring:
		selection_ring.visible = selected
	if not selected:
		clear_path_visual()


func draw_navigation_path() -> void:
	if not path_line or not path_line.mesh is ImmediateMesh:
		return

	var im: ImmediateMesh = path_line.mesh
	im.clear_surfaces()

	var points: PackedVector3Array = navigation_agent.get_current_navigation_path()
	if points.size() < 2:
		return

	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for pt in points:
		var local_pt: Vector3 = global_transform.affine_inverse() * pt
		local_pt.y += 0.05
		im.surface_add_vertex(local_pt)
	im.surface_end()


func clear_path_visual() -> void:
	if path_line and path_line.mesh is ImmediateMesh:
		(path_line.mesh as ImmediateMesh).clear_surfaces()
