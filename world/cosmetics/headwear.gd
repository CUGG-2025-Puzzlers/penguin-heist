class_name Headwear
extends Item

@onready var _model: Node3D = $Model

var _worn_model: Node3D


func _process(delta: float) -> void:
	super._process(delta)
	_update_model_visibility()


func _exit_tree() -> void:
	_remove_worn_model()


func on_spawn(marker: Marker3D, target: Node3D = null) -> void:
	if target is PlayerController:
		interact(marker, target)


func _apply_held_state() -> void:
	super._apply_held_state()
	_update_model_visibility()


func _on_authority_changed(has_authority: bool) -> void:
	super._on_authority_changed(has_authority)
	_update_model_visibility()


func _update_model_visibility() -> void:
	if not is_instance_valid(_model):
		return

	var show_remote_headwear := (
		is_held and Fusion.is_connected_to_photon() and not _replicator.has_authority()
	)
	var socket: Marker3D
	if show_remote_headwear:
		socket = _get_wearer_socket()

	# Keep the replicated pickup visible until the remote wearer is available.
	_model.visible = not is_held or (show_remote_headwear and socket == null)
	if socket != null:
		_attach_worn_model(socket)
	else:
		_remove_worn_model()


func _get_wearer_socket() -> Marker3D:
	var owner_id := _replicator.get_owner_id()
	if owner_id == -1:
		return null

	for node in get_tree().get_nodes_in_group("players"):
		var player := node as PlayerController
		if player != null and player.is_node_ready() and not player.is_queued_for_deletion():
			if player._replicator.get_owner_id() == owner_id:
				var socket := player.get_headwear_socket()
				if is_instance_valid(socket) and socket.is_inside_tree() and not socket.is_queued_for_deletion():
					return socket
	return null


func _attach_worn_model(socket: Marker3D) -> void:
	if is_instance_valid(_worn_model):
		if _worn_model.get_parent() != socket:
			_worn_model.reparent(socket, false)
		return

	# The pickup keeps its original mesh so it can appear again on drop.
	_worn_model = _model.duplicate(0) as Node3D
	_worn_model.visible = true
	socket.add_child(_worn_model)


func _remove_worn_model() -> void:
	if is_instance_valid(_worn_model):
		_worn_model.hide()
		_worn_model.queue_free()
	_worn_model = null
