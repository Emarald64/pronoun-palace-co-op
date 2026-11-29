extends "res://source/enemies/big_sister.gd"

const MAX_HEALTH_VALUES=[176,1776,17776]

func _ready():
	super()
	
	update_player_count()
	Game.player_disconnected.connect(update_player_count.unbind(1))
	Game.player_connected.connect(update_player_count.unbind(2))
	word_builder.peer_attack_updated.connect(update_intents_if_not_already_updating.unbind(2))

func reseed(source_rng: RNG):
	var non_sync_rng=RNG.new()
	non_sync_rng.seed=source_rng.randi()^multiplayer.get_unique_id()
	super(non_sync_rng)

func update_player_count():
	moves.roll.per_health=maxi(Game.players.size()-main.dead_players.size(),1)*2
	if next_move=="roll":
		update_intents_if_not_already_updating()

func update_intents_if_not_already_updating():
	if intent_container and intent_container.intent_instances.all(func (intent)->bool:return not intent.anim_player.is_playing()):
		update_intents()

func _scale_health():
	super._scale_health()
	var new_health=health*maxi(Game.players.size(),1)
	var i=0
	#max_health = MAX_HEALTH_VALUES[i]
	while new_health>max_health:
		i+=1
		max_health = MAX_HEALTH_VALUES[i]
	health=new_health
	health_changed.emit()


func get_concentration_penalty(reduced_per_health: int, damage: int = get_incoming_damage()) -> int:
	if main.is_player_turn or word_builder.waiting_for_peers_to_submit:
		damage+=word_builder.peer_attacks.values().reduce(
			func (acc:int,peer_attack_info)->int:
				return peer_attack_info.damage+acc,
			0)
	return super(reduced_per_health,damage)
