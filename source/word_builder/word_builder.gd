extends WordBuilder

var peer_attacks:Dictionary[int,Dictionary]={}
#var damage_indecators:Dictionary[int,Control]={}
var player_total_damage:Dictionary[int,int]={}
#@export var damage_indecator_holder:Control
#@export var total_attack_label:Label
#@export var total_attack_container:Control
#var submitted_count:=0
var last_turn_damage:=0

var bonus_damage:=0

var heighest_candy_round_value:=0
var heighest_cany_round_tiles:Array[Tile]

var waiting_for_peers_to_submit:=false
var log_all_damage_updates:=false

var edjusted_peers_ui:=false
var ending_turn:=false

var others_queued_words:Dictionary[int,PackedStringArray]={}
var others_submitted_words:Dictionary[int,PackedStringArray]={}

signal all_peers_submitted
signal peer_attack_updated(id:int,submit:bool)

func _ready() -> void:
	super()
	Game.player_disconnected.connect(player_disconnected)
	finished_updating_stats.connect(_on_finished_updating_stats)

@rpc("any_peer")
func peer_submitted_word(peer_damage:int,peer_defense:int,valid:bool,health:int,words:PackedStringArray,peer_bruise:int):
	others_queued_words[multiplayer.get_remote_sender_id()]=words
	peer_stats_updated(peer_damage,peer_defense,valid,true,health,peer_bruise)
	
	#submitted_count+=1
	if have_all_other_players_submitted():
		all_peers_submitted.emit()

@rpc("any_peer","unreliable_ordered")
func peer_stats_updated(peer_damage:int,peer_defense:int,valid:bool,submitted:bool,health:int,peer_bruise:int):
	#if main.candy_round:
		#return
	var id=multiplayer.get_remote_sender_id()
	if id not in Game.players:
		push_error("recived stats from non-registed player %s"%id)
		breakpoint
	var attack_info={
		damage=peer_damage,
		defense=peer_defense,
		valid=valid,
		submitted=submitted,
		health=health,
		bruise=peer_bruise,
		}
	if submitted or log_all_damage_updates:
		print("attack: ",id,attack_info)
	else:
		print_verbose("attack: ",attack_info)
	peer_attacks[id]=attack_info
	
	main.peers_ui.update_damage_indecator(id,attack_info)
	main.peers_ui.update_total_damage_counter(get_total_damage())
	
	peer_attack_updated.emit(id,submitted)

func get_peer_priority(peer_id:int)->int: 
	if peer_id not in peer_attacks:
		return -200000
	if peer_id in main.dead_players:
		return -100000
	var priority:int=peer_attacks[peer_id].damage*1000+peer_attacks[peer_id].defense
	#if peer_attacks[peer_id].valid:
		#priority+=1000000
	return priority

func send_attack_and_wait()->void:
	peer_submitted_word.rpc(get_attack_value(),defense,is_submitting,player.health,get_words().words,bruise)
	var enemy=main.enemy
	if not have_all_other_players_submitted():
		word_hint.label.text=StringManager.get_string("mod/co-op/misc/word_hint/wait_for_submit")
		word_hint.appear()
		
		waiting_for_peers_to_submit=true
		print("waiting for other players to submit")
		await all_peers_submitted
		
		print("other players submited")
		waiting_for_peers_to_submit=false
		word_hint.disappear()
		#verses_label.hide()
	damage=get_attack_value()
	var my_id=multiplayer.get_unique_id()
	if my_id in player_total_damage:
		player_total_damage[my_id]+=damage
	else:
		player_total_damage[my_id]=damage
	
	#if main.enemy.id==Enemies.HOUSEBROKEN and main.enemy.passcode in get_words().words:
		#var health_scaling=main.enemy._get_health_scaling()
		#damage+=health_scaling[clampi(Game.balance.enemy_health,0,health_scaling.size()-1)]
	
	var bite_healing:=0
	last_turn_damage=damage
	for id in peer_attacks:
		if id not in main.dead_players:
			var peer_attack=peer_attacks[id]
			damage+=peer_attack.damage
			if id in player_total_damage:
				player_total_damage[id]+=peer_attack.damage
			else:
				player_total_damage[id]=peer_attack.damage
				
			if id in others_submitted_words:
				others_submitted_words[id].append_array(others_queued_words[id])
			else:
				others_submitted_words[id]=others_queued_words[id]

			if enemy.next_move=="bite" and enemy.moves.bite.damage>peer_attack.defense:
				bite_healing+=enemy.moves.bite.damage-peer_attack.defense+peer_attack.bruise
			#damage_indecators[id].hide()
	print("attacking for ",damage," id: ",multiplayer.get_unique_id())
	main.peers_ui.reset_peers()
	others_queued_words.clear()
	#submitted_count=0
	#if main.enemy.id==Enemies.NOBODY and damage>=main.enemy.health:
		##Beat the shit out of Nobody when killing her
		#for i in mini(8,Game.players.size()-main.dead_players.size()-1):
			#await player.attack(enemy,damage)
	if not is_submitting:
		await player.attack(enemy,damage)
		peer_attacks.clear()
		bonus_damage=0
	if bite_healing>0 and damage<enemy.health:
		if enemy.id==Enemies.CHIMERA and bite_healing + enemy.health> enemy.max_health:
			enemy.max_health=bite_healing + enemy.health
		enemy.heal(bite_healing)

func have_all_other_players_submitted()->int:
	return Game.players.keys().all(
		func (player_id)->bool:
			return (player_id in peer_attacks and peer_attacks[player_id].submitted) or player_id in main.dead_players
	)

func submit_word() -> void :
	if not main.candy_round:
		await super()

func on_player_turn_ending() -> void :
	main.coop_spell_effects.party_telephone_word=""
	if not main.candy_round and not player.is_dead:
		await send_attack_and_wait()
		
		# clear out of board tiles from party phone
		#if not main.phone_board.is_slid_out:
			##main.phone_board.remove_tiles(main.phone_board.get_tiles())
			#main.tile_board.prepare_to_animate()
			#var tween=create_tween()
			#tween.tween_property(main.tile_board,"position:x",240,.4)
			#tween.finished.connect(main.tile_board.finish_animating)
			#
			#await main.phone_board.slide_out()
	await super()

func confirm_word(do_end_turn: = true, do_charge_spells: = true):
	# track wildcards for stats
	ending_turn=do_end_turn
	for tile in get_all_tiles():
		if tile.has_status(TileStatus.DICE):
			main.extra_stats.dice_used+=1
		if tile.has_effect(Globals.TileEffect.SLASHED):
			main.extra_stats.slashes_used+=1
		for face in tile.faces:
			for letter in face:
				if letter in Letters.NUMBERS:
					main.extra_stats.numbers_used+=1
				if letter in Letters.GREEK_WILDCARDS:
					main.extra_stats.greek_letters_used+=1
				if letter in Letters.SUITS:
					main.extra_stats.suits_used+=1
	
	#if not do_end_turn:
		#bonus_damage+=damage
		#damage=0
	await super(do_end_turn,do_charge_spells)
	
	if do_end_turn:
		var current_encounter=main.run_stats.get_current_encounter()
		if current_encounter!=null:
			current_encounter.damage[-1]=last_turn_damage
	ending_turn=false

func player_disconnected(id:int)->void:
	peer_attacks.erase(id)
	main.peers_ui.remove_peer(id)
	if have_all_other_players_submitted():
		all_peers_submitted.emit()

func get_attack_value()->int:
	if main.enemy!=null and main.enemy.id==Enemies.HOUSEBROKEN and main.enemy.passcode in get_words().words:
		#print("housebroken word spelled")
		var health_scaling=main.enemy._get_health_scaling()
		return damage+bonus_damage+health_scaling[clampi(Game.balance.enemy_health,0,health_scaling.size()-1)]
	return damage+bonus_damage

@rpc("any_peer")
func resend_submitted():
	if waiting_for_peers_to_submit:
		peer_submitted_word.rpc_id(multiplayer.get_remote_sender_id(),get_attack_value(),defense,can_submit(),player.health,get_words().words,bruise)
	else:
		peer_stats_updated.rpc_id(multiplayer.get_remote_sender_id(),get_attack_value(),defense+player.defense,can_submit(),false,player.health,bruise)

func get_repeat_word(word_list: WordList) -> String:
	var own_repeat_word=super(word_list)
	if not own_repeat_word.is_empty():
		return own_repeat_word
	if main.enemy!=null and main.enemy.id==Enemies.NOBODY and not main.enemy.given_word.is_empty():
		for word in word_list.words:
			if main.enemy.given_word==word:
				return word
	for word in word_list.words:
		if word==main.coop_spell_effects.party_telephone_word:
			return word
		for id in others_submitted_words:
			if word in others_submitted_words[id] \
			and (main.enemy==null or main.enemy.id!=Enemies.HOUSEBROKEN or word!=main.enemy.passcode):
				return word
	
	return ""

func resolve_tile_words(use_tiles) -> WordList:
	var priority_words: = PackedStringArray()
	var depriority_words: = PackedStringArray()
	var priority_flag: WordDictionary.WordFlags = WordDictionary.WordFlags.NONE

	var passcode:=""
	if Game.enemy != null and Game.enemy.id == Enemies.HOUSEBROKEN:
		passcode=Game.enemy.passcode

	if Game.balance.no_repeat_words:
		if passcode.is_empty():
			depriority_words.append_array(main.run_stats.get_words())
			for id in others_submitted_words:
				depriority_words.append_array(others_submitted_words[id])
		else:
			for word in main.run_stats.get_words():
				if word!=passcode:
					depriority_words.append(word)
			for id in others_submitted_words:
				for word in others_submitted_words[id]:
					if word!=passcode:
						depriority_words.append(word)
		depriority_words.append(main.coop_spell_effects.party_telephone_word)
		if main.enemy!=null and main.enemy.id==Enemies.NOBODY and not main.enemy.given_word.is_empty():
			depriority_words.append(main.enemy.given_word)

	if Game.enemy != null:
		if Game.enemy.id == Enemies.HOUSEBROKEN:
			priority_words.append(passcode)
		elif Game.enemy.id == Enemies.LUMP:
			if not Game.enemy.category_queue.is_empty():
				priority_flag = Globals.WORD_CATEGORY_FLAGS[Game.enemy.category_queue[0]]

	return WordUtility.resolve_tile_words(use_tiles, priority_words, depriority_words, priority_flag)

func add_warning(warning_id: String, context: Dictionary = {}) -> void:
	if warning_id==WARNINGS.REPEAT_WORD and "word" in context:
		if main.enemy!=null and main.enemy.id==Enemies.NOBODY and not main.enemy.given_word.is_empty() and context.word==main.enemy.given_word:
			context.name=StringManager.get_string("enemy/nobody/name")
			return super(warning_id,context)
		for id in others_submitted_words:
			if id in Game.players and context.word in others_submitted_words[id]:
				context.name=Game.players[id].name
				break
		if context.word==main.coop_spell_effects.party_telephone_word:
			context.phone=true
	super(warning_id,context)

func update_stats() -> void :
	# hide crit chance durring candy round
	var show_crit_chance=SaveManager.get_show_crit_chance_enabled()
	if main.candy_round:
		SaveManager.set_show_crit_chance_enabled(false)
	super()
	
	if not main.candy_round:
		if is_submitting:
			if ending_turn:
				damage=get_total_damage()
				peer_attacks.clear()
				bonus_damage=0
			else:
				bonus_damage+=damage
				damage=0
				is_damaging=false
		elif main.is_player_turn:
			peer_stats_updated.rpc(get_attack_value(),defense,can_submit(),false,player.health,bruise)
			main.peers_ui.update_total_damage_counter(get_total_damage())
	else:
		peer_stats_updated.rpc(heighest_candy_round_value,0,false,false,0,0)
		SaveManager.set_show_crit_chance_enabled(show_crit_chance)


func get_total_damage()->int:
	return peer_attacks.keys().reduce(
		func (accum:int,peer_id:int)->int:
			if peer_id in main.dead_players:
				return accum
			return accum+peer_attacks[peer_id].damage
	,get_attack_value())

#func clear_word(charges_spells: = true):
	#await super(charges_spells)
	#var phone_tiles=main.phone_board.tile_map.values()

func _on_finished_updating_stats(_words):
	if main.candy_round:
		var current_candy_round_value:int=self_heal
		if player.id==Globals.CHARACTERS.CHILD:
			current_candy_round_value/=2
		
		if current_candy_round_value>heighest_candy_round_value and can_submit():
			heighest_candy_round_value=current_candy_round_value
			heighest_cany_round_tiles=tiles.filter(func (tile:Tile)->bool:return tile.has_status(TileStatus.CANDY))
		
		add_intent(
			CoOp.INTENTS.CANDY_ROUND_HEALING,
			{
				heal=heighest_candy_round_value,
				halved=player.id==Globals.CHARACTERS.CHILD
			},
			heighest_cany_round_tiles.filter(func (tile):return is_instance_valid(tile))
		)
	elif not is_submitting:
		if bonus_damage!=0:
			add_intent(CoOp.INTENTS.BONUS_DAMAGE,{damage=bonus_damage})
