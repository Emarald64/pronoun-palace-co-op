extends "res://mods/co-op/flatformer/source/orb.gd"


var enabled: bool = true



func set_player(new_player):
	super(new_player)
	player.landed.connect(_player_landed)

func _player_landed() -> void :
	if not enabled:
		_enable()


func _enable() -> void :
	enabled = true
	anim_player.play("enable")


func _disable() -> void :
	enabled = false
	anim_player.play("disable")


func use() -> void :
	_disable()
