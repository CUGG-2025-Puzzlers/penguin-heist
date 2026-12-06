class_name ResultMenu 
extends Menu

@onready var _title				: Label = %Title
@onready var _cash_label		: Label = %CashLabel
@onready var _quota_bar			: ProgressBar = %QuotaBar
@onready var _players_container	: BoxContainer = %Players
@onready var _lobby_button		: Button   = %LobbyButton

const NO_ERROR: String = ""
const ERROR_INVALID_DISPLAY_NAME: String = "Display Name is invalid"
const ERROR_CONNECTION_FAILED   : String = "Failed to connect to server"

func _ready() -> void:
	_lobby_button.pressed.connect(_on_lobby_button_pressed)
	_lobby_button.disabled = false

func _on_lobby_button_pressed() -> void:
	GlobalEvents.request_map_change(Map.ID.GAME_LOBBY)
	GlobalEvents.request_menu_change(Menu.ID.GAME_LOBBY)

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
