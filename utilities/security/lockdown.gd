class_name Lockdown

enum State {
	CALM,      ## no alarm
	ALERT,     ## alarm on, threat dropping
	COUNTDOWN, ## shutter coming down
	LOCKED,    ## shutter shut
}
