extends HUD

@onready var countdown_control: Control = %CountdownTimer
@onready var countdown_label : Label = %Countdown
@onready var lockdown_hud: Control = %LockdownHUD
@onready var quota_label     : Label = %Quota
@onready var snowball_counter: Label = %SnowballCounter

@onready var _interaction_control: Control = %InteractionPrompt
@onready var _interaction_key_label: Label = %KeyLabel
@onready var _interaction_prompt_label: Label = %ItemPromptLabel

var _interaction_key: Key = Key.KEY_E

func _ready() -> void:
	GlobalEvents.round_started.connect(_on_round_started)
	GlobalEvents.update_countdown_requested.connect(_update_countdown)
	GlobalEvents.threat_updated.connect(lockdown_hud.update_threat)
	GlobalEvents.update_quota_requested.connect(_update_quota)
	GlobalEvents.update_snowball_count_requested.connect(_update_snowball_count)
	GlobalEvents.show_interaction_prompt_requested.connect(_on_show_interaction_prompt_requested)
	GlobalEvents.hide_interaction_prompt_requested.connect(_on_hide_interaction_prompt_requested)
	
	_capture_mouse()

func _unhandled_input(_event: InputEvent) -> void:
	# Mouse capturing
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_capture_mouse()
	elif Input.is_key_pressed(KEY_ESCAPE):
		_release_mouse()

func _exit_tree() -> void:
	_release_mouse()

func _on_round_started() -> void:
	_capture_mouse()

## Sets the mouse to be hidden and locked at the center of the window
func _capture_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

## Sets the mouse to be shown and able to move around
func _release_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_show_interaction_prompt_requested(prompt: String) -> void:
	var key_string: String = OS.get_keycode_string(_interaction_key)
	_interaction_key_label.text = "Press [%s] to" % key_string
	_interaction_prompt_label.text = prompt
	_interaction_control.show()

func _on_hide_interaction_prompt_requested() -> void:
	_interaction_prompt_label.text = ""
	_interaction_control.hide()

func _update_countdown(seconds_left : int) -> void:
	if not countdown_control.visible:
		countdown_control.visible = true
		lockdown_hud.show()
	
	var timer_min : int = seconds_left / 60
	var timer_sec : int = seconds_left - (timer_min * 60)
	# print("Minutes left: " + str(timer_min))
	# print("Seconds left: " + str(timer_sec))
	countdown_label.text = "%d:%02d" % [timer_min, timer_sec]

func _update_quota(cur_cash : int, quota : int) -> void:
	if not quota_label.visible:
		quota_label.visible = true
	
	quota_label.text = "$%d/$%d" % [cur_cash, quota]

func _update_snowball_count(count: int, capacity: int) -> void:
	snowball_counter.text = "Snowballs: %d / %d" % [count, capacity]
