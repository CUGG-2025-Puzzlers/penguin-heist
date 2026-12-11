extends Menu

@onready var _display_name_label_spawner: FusionSpawner = %DisplayNameLabelSpawner
@onready var _room_code_label: Label = %RoomCodeLabel
@onready var _start_game_button: Button = %StartGameButton
@onready var _leave_game_button: Button = %LeaveGameButton

const ROOM_CODE_NOT_IN_ROOM: String = "Not In Room..."
const ROOM_CODE_PREFIX     : String = "Room Code:"

const KEY_GAME_STARTED : String = "Game Started"

var selected_map: Map.ID
var game_started: bool = false

func _ready() -> void:
	if Fusion.is_master_client():
		_enable_start_button()
	
	_leave_game_button.pressed.connect(_on_leave_game_pressed)
	GlobalEvents.became_master_client.connect(_on_became_master_client)
	
	_spawn_local_player_label()
	_set_room_code_label_text()
	
	# TODO: Change map selection to be from player input
	selected_map = Map.ID.BANK

#region Event Handlers

func _on_became_master_client() -> void:
	if not Fusion.get_room().custom_properties[KEY_GAME_STARTED]:
		_enable_start_button()

func _on_start_game_pressed() -> void:
	Fusion.get_room().set_properties({ KEY_GAME_STARTED : true})
	GlobalEvents.request_map_change(selected_map)
	_start_game_button.visible = false

func _on_leave_game_pressed() -> void:
	Fusion.leave_room()

#endregion

func _enable_start_button() -> void:
	_start_game_button.visible = true
	
	if not _start_game_button.pressed.is_connected(_on_start_game_pressed):
		_start_game_button.pressed.connect(_on_start_game_pressed)

func _spawn_local_player_label() -> void:
	var display_name_label: Label = _display_name_label_spawner.spawn() as Label
	display_name_label.text = GameSettings.display_name

func _set_room_code_label_text() -> void:
	if not Fusion.is_in_room():
		_room_code_label.text = ROOM_CODE_NOT_IN_ROOM
		return
	
	var room_code: String = Fusion.get_room().room_name
	_room_code_label.text = "%s %s" % [ROOM_CODE_PREFIX, room_code]
