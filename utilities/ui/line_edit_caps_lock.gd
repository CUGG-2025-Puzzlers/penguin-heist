extends LineEdit

func _ready() -> void:
	text_changed.connect(_on_text_changed)

func _on_text_changed(new_text: String) -> void:
	var caps_text: String = new_text.to_upper()
	if new_text != caps_text:
		var old_caret_column: int = caret_column
		text = caps_text
		caret_column = old_caret_column
