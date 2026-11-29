extends "res://source/enemies/npcs.gd"

var original_npc_health:int

func _ready():
	super()
	
	original_npc_health=moves.pathfind.npc_health
	update_player_count()
	Game.player_disconnected.connect(update_player_count.unbind(1))
	Game.player_connected.connect(update_player_count.unbind(2))
	word_builder.peer_attack_updated.connect(update_intents_if_not_already_updating.unbind(2))

func update_player_count():
	moves.pathfind.npc_health=maxi(Game.players.size()-main.dead_players.size(),1)*original_npc_health
	update_intents_if_not_already_updating()

func update_intents_if_not_already_updating():
	if intent_container and intent_container.intent_instances.all(func (intent)->bool:return not intent.anim_player.is_playing()):
		update_intents()

func get_concentration_penalty(reduced_per_health: int, damage: int = get_incoming_damage()) -> int:
	if main.is_player_turn or word_builder.waiting_for_peers_to_submit:
		damage+=word_builder.peer_attacks.values().reduce(
			func (acc:int,peer_attack_info)->int:
				return peer_attack_info.damage+acc,
			0)
	return super(reduced_per_health,damage)
