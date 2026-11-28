extends "res://source/enemies/npcs.gd"

func _ready():
	super()
	
	word_builder.peer_attack_updated.connect(func (_id:int,submitted:bool):
		if not submitted:
			update_intents()
	)


func get_concentration_penalty(reduced_per_health: int, damage: int = get_incoming_damage()) -> int:
	return super(
		reduced_per_health*maxi(1,Game.players.size()-main.dead_players.size()),
		damage+word_builder.peer_attacks.values().reduce(
			func (acc:int,peer_attack_info)->int:
				return peer_attack_info.damage+acc,
			0)
		)
