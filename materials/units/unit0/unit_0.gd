extends CharacterBody3D

@export var movement_speed: float = 5.0
@export var acceleration: float = 25.0
@export var arrival_distance: float = 0.25

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var selection_ring: MeshInstance3D = $SelectionRing
@onready var path_line: MeshInstance3D = $PathLine

var is_selected: bool = false
var _has_target: bool = false


func _ready() -> void:
	set_physics_process(false)

	if selection_ring:
		selection_ring.visible = false

	if not navigation_agent.velocity_computed.is_connected(_on_velocity_computed):
		navigation_agent.velocity_computed.connect(_on_velocity_computed)
	if not navigation_agent.target_reached.is_connected(_on_target_reached):
		navigation_agent.target_reached.connect(_on_target_reached)


func set_target_position(target_pos: Vector3) -> void:
	_has_target = true
	navigation_agent.target_position = target_pos
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not _has_target:
		_stop_unit()
		return

	# Comprobación doble de llegada (ignorando Y) para evitar que oscile en el destino
	var flat_pos := Vector2(global_position.x, global_position.z)
	var flat_target := Vector2(navigation_agent.target_position.x, navigation_agent.target_position.z)
	if navigation_agent.is_navigation_finished() or flat_pos.distance_to(flat_target) <= arrival_distance:
		_stop_unit()
		return

	if is_selected:
		draw_navigation_path()

	var next_location: Vector3 = navigation_agent.get_next_path_position()
	var direction: Vector3 = next_location - global_position
	direction.y = 0.0

	var desired_velocity: Vector3 = Vector3.ZERO
	if direction.length_squared() > 0.0025:
		desired_velocity = direction.normalized() * movement_speed

	var new_velocity: Vector3 = velocity.move_toward(desired_velocity, acceleration * delta)

	if navigation_agent.avoidance_enabled:
		navigation_agent.set_velocity(new_velocity)
	else:
		_apply_movement(new_velocity)


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	if not _has_target:
		return
	safe_velocity.y = 0.0
	_apply_movement(safe_velocity)


func _apply_movement(vel: Vector3) -> void:
	if vel.length_squared() < 0.01:
		velocity = Vector3.ZERO
		move_and_slide()
		return

	velocity = vel

	# Rotación segura en Y sin look_at (en Godot el frente local es -Z)
	var target_yaw := atan2(-velocity.x, -velocity.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 0.25)

	move_and_slide()


func _on_target_reached() -> void:
	_stop_unit()


func _stop_unit() -> void:
	_has_target = false
	velocity = Vector3.ZERO
	if navigation_agent.avoidance_enabled:
		navigation_agent.set_velocity(Vector3.ZERO)
	clear_path_visual()
	set_physics_process(false)


func set_selected(selected: bool) -> void:
	is_selected = selected
	if selection_ring:
		selection_ring.visible = selected
	if not selected:
		clear_path_visual()


func draw_navigation_path() -> void:
	if not path_line or not (path_line.mesh is ImmediateMesh):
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
	if path_line and (path_line.mesh is ImmediateMesh):
		(path_line.mesh as ImmediateMesh).clear_surfaces()
