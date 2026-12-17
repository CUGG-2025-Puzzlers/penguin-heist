extends Node

enum SFX {
	CAPTURE,
	SNOWBALL_HIT,
	FISH_SLAP,
	FISH_PICKUP,
	IMPRISON,
	ON_STUNNED,
	CASH_DEPOSIT,
	SEEN_ALERT,
	REFILL_SNOW,
	WADDLE_STEP,
	WEAR_HAT,
}

const SOUNDS = {
	SFX.WEAR_HAT: preload("res://audio/wearing_hat.wav"),
	SFX.CAPTURE: preload("res://audio/caught_scream.wav"),
	SFX.SNOWBALL_HIT: [
		preload("res://audio/snowball_hit1.wav"),
		preload("res://audio/snowball_hit2.wav"),
		preload("res://audio/snowball_hit3.wav"),
	],
	SFX.FISH_SLAP: preload("res://audio/fish_slap.wav"),
	SFX.FISH_PICKUP: preload("res://audio/fish_pickup.wav"),
	SFX.IMPRISON: preload("res://audio/imprison.wav"),
	SFX.ON_STUNNED: preload("res://audio/on_stunned.wav"),
	SFX.CASH_DEPOSIT: preload("res://audio/cash_deposit.wav"),
	SFX.SEEN_ALERT: preload("res://audio/seen_alert.wav"),
	SFX.REFILL_SNOW: preload("res://audio/refill_snow.wav"),
	SFX.WADDLE_STEP: [
		preload("res://audio/waddle_step_01.wav"),
		preload("res://audio/waddle_step_02.wav"),
		preload("res://audio/waddle_step_03.wav"),
		preload("res://audio/waddle_step_04.wav"),
		preload("res://audio/waddle_step_05.wav"),
		preload("res://audio/waddle_step_06.wav"),
		preload("res://audio/waddle_step_07.wav"),
		preload("res://audio/waddle_step_08.wav"),
	],
}

const VOLUME_DB = {
	SFX.SEEN_ALERT: 48.0,
	SFX.WADDLE_STEP: -22.0,
	SFX.FISH_SLAP: -12.0,
	SFX.SNOWBALL_HIT: -4.0,
	SFX.FISH_PICKUP: -12.0,
	SFX.ON_STUNNED: -5.0,
	SFX.REFILL_SNOW: -4.0,
	SFX.WEAR_HAT: -16.0,
}

func _ready() -> void:
	Fusion.register_broadcast_receiver(self)

func _exit_tree() -> void:
	Fusion.unregister_broadcast_receiver(self)

func play_3d(sound: SFX, pos: Vector3) -> void:
	var source = SOUNDS[sound]
	var variant_index := randi_range(0, source.size() - 1) if source is Array else 0
	var pitch := randf_range(0.9, 1.1)
	_play_local(sound, pos, variant_index, pitch)
	if Fusion.is_in_room():
		Fusion.rpc(_play_local, sound, pos, variant_index, pitch)

# Never relay received sounds. The originating peer already played its copy.
@rpc("any_peer", "call_remote", "unreliable")
func _play_local(sound: int, pos: Vector3, variant_index: int, pitch: float) -> void:
	if not SOUNDS.has(sound) or not pos.is_finite() or not (pitch >= 0.89 and pitch <= 1.11):
		return
	var source = SOUNDS[sound]
	if source is Array:
		if variant_index < 0 or variant_index >= source.size():
			return
		source = source[variant_index]
	var player := AudioStreamPlayer3D.new()
	player.volume_db = VOLUME_DB.get(sound, 0.0)
	player.stream = source
	player.bus = "SFX"
	player.pitch_scale = pitch
	
	add_child(player)
	player.global_position = pos
	
	player.finished.connect(player.queue_free)
	player.play()
