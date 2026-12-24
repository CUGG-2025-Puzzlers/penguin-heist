class_name Item
extends InteractableEntity

var old_layer: int
var old_mask: int
var hand: Marker3D
var is_held: bool:
	set(value):
		is_held = value
		_apply_held_state()

#region Node Overrides

func _ready() -> void:
	super._ready()
	
	old_layer = 1
	old_mask = 1
	_apply_held_state()

func _process(_delta: float) -> void:
	if is_instance_valid(hand) and _replicator.has_authority():
		global_transform = hand.global_transform

#endregion

#region Event Handlers

func _on_authority_requested(_id: int) -> bool:
	return not is_held

	super._on_authority_changed(has_authority)
	drop()

#endregion

func interact(new_hand: Marker3D, player) -> void:
	print("Picked up fish")
	_replicator.want_authority(true)
	while not _replicator.has_authority():
		await get_tree().process_frame
	prompt.hide()
	hand = new_hand
	player.pick_up(self)
	is_held = true

func drop() -> void:
	print("Dropped fish")

	if is_instance_valid(hand):
		hand = null
		
	is_held = false

	self.sleeping = false

func _apply_held_state() -> void:
	if is_held:
		self.freeze = true
		self.collision_layer = 0
		self.collision_mask = 0
	else:
		self.collision_layer = old_layer
		self.collision_mask = old_mask
		self.freeze = false
