extends HUD
@onready var countdown_label : Label = %Countdown
@onready var quota_label : Label = %Quota

func _ready() -> void:
	GlobalEvents.update_countdown_requested.connect(_update_countdown)
	GlobalEvents.update_quota_requested.connect(_update_quota)

func _update_countdown(seconds_left : int) -> void:
	if not countdown_label.visible:
		countdown_label.visible = true
	
	var timer_min : int = seconds_left / 60
	var timer_sec : int = seconds_left - (timer_min * 60)
	# print("Minutes left: " + str(timer_min))
	# print("Seconds left: " + str(timer_sec))
	countdown_label.text = "Time Remaining: %d:%02d" % [timer_min, timer_sec]

func _update_quota(cur_cash : int, quota : int) -> void:
	if not quota_label.visible:
		quota_label.visible = true
	
	quota_label.text = "$%d/$%d" % [cur_cash, quota]
