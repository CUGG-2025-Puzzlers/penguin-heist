class_name ResultMenu 
extends Menu

@onready var _title				: Label = %Title
@onready var _cash_label		: Label = %CashLabel
@onready var _quota_bar			: ProgressBar = %QuotaBar
@onready var _players_container	: BoxContainer = %Players
@onready var _countdown: Label = %Countdown

const RETURN_SECONDS := 8.0
var _remaining := RETURN_SECONDS

func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0:
		_countdown.text = "Returning to lobby in %d..." % ceili(_remaining)
		return

	_countdown.text = "Returning to lobby..."
	if Fusion.is_master_client():
		set_process(false)
		GlobalEvents.request_map_change(Map.ID.GAME_LOBBY)

func display_results(results: Dictionary) -> void:
	if results["success"]:
		_title.text = "Heist Successful!"
	else:
		_title.text = "Heist Failed..."
	
	_cash_label.text = "$%d / $%d" % [results["cash"], results["quota"]]
	
	_quota_bar.max_value = results["quota"]
	_quota_bar.value = results["cash"]
	
	for player in results["players"].values():
		var label := Label.new()
		var status := "Escaped!" if player["escaped"] else "Left Behind..."
		
		label.text = "%s - %s" % [player["username"], status]
		_players_container.add_child(label)
