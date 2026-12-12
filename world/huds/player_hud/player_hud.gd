extends HUD

@onready var countdown_control: Control = %CountdownTimer
@onready var countdown_label : Label = %Countdown
@onready var quota_label     : Label = %Quota
@onready var snowball_counter: Label = %SnowballCounter

func _ready() -> void:
	GlobalEvents.update_countdown_requested.connect(_update_countdown)
	GlobalEvents.update_quota_requested.connect(_update_quota)
	GlobalEvents.update_snowball_count_requested.connect(_update_snowball_count)

func _update_countdown(seconds_left : int) -> void:
	if not countdown_control.visible:
		countdown_control.visible = true
	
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
