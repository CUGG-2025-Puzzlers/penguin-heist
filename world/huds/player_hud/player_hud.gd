extends HUD
@onready var countdown : Label = %Countdown

func _ready() -> void:
	GlobalEvents.update_countdown_requested.connect(_update_countdown)

func _update_countdown(seconds_left : int) -> void:
	if not countdown.visible:
		countdown.visible = true
	
	var timer_min : int = seconds_left / 60
	var timer_sec : int = seconds_left - (timer_min * 60)
	# print("Minutes left: " + str(timer_min))
	# print("Seconds left: " + str(timer_sec))
	countdown.text = "Time Remaining: %d:%02d" % [timer_min, timer_sec]
