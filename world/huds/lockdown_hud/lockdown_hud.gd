extends CanvasLayer
## threat meter and lockdown banner

const COLOR_LOW: Color = Color(0.3, 0.9, 0.3)
const COLOR_MID: Color = Color(1, 0.8, 0.15)
const COLOR_HIGH: Color = Color(1, 0.2, 0.15)

@onready var _banner: Label = $Banner
@onready var _bar: ProgressBar = $ThreatMeter/Bar

var _fill_style: StyleBoxFlat
var _pulse_tween: Tween

func _ready() -> void:
	_fill_style = _bar.get_theme_stylebox("fill") as StyleBoxFlat
	GlobalEvents.threat_updated.connect(_on_threat_updated)

func _on_threat_updated(threat: float, lockdown: Lockdown.State, seconds_to_lockdown: float) -> void:
	_set_threat(threat)

	match lockdown:
		Lockdown.State.COUNTDOWN:
			_show_banner("ALARM - LOCKDOWN IN %d" % ceili(seconds_to_lockdown))
		Lockdown.State.LOCKED:
			_show_banner("LOCKDOWN")
		_:
			_hide_banner()

## green -> yellow -> red
func _set_threat(threat: float) -> void:
	_bar.value = threat
	if threat < 50.0:
		_fill_style.bg_color = COLOR_LOW.lerp(COLOR_MID, threat / 50.0)
	else:
		_fill_style.bg_color = COLOR_MID.lerp(COLOR_HIGH, (threat - 50.0) / 50.0)

func _show_banner(text: String) -> void:
	_banner.text = text
	if _banner.visible:
		return
	_banner.visible = true

	# pulse from the middle
	_banner.pivot_offset = _banner.size / 2.0
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(_banner, "scale", Vector2(1.15, 1.15), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(_banner, "scale", Vector2.ONE, 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _hide_banner() -> void:
	if not _banner.visible:
		return
	_banner.visible = false

	_pulse_tween.kill()
	_banner.scale = Vector2.ONE
