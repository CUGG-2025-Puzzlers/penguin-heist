extends Menu

@onready var _display_name_input: LineEdit = %DisplayNameInput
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
	pass
