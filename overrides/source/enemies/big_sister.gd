extends "res://source/enemies/big_sister.gd"

const MAX_HEALTH_VALUES=[176,1776,17776]

func _scale_health():
	super._scale_health()
	var i=0
	max_health = MAX_HEALTH_VALUES[i]
	while health>max_health:
		i+=1
		max_health = MAX_HEALTH_VALUES[i]
	health_changed.emit()

func get_concentration_penalty(reduced_per_health: int, damage: int = get_incoming_damage()) -> int:
	return super(
		reduced_per_health*Game.players.size(),
		damage+word_builder.peer_attacks.values().reduce(func (peer_attack,acc:int)->int:return peer_attack.damage+acc,0)
		)
