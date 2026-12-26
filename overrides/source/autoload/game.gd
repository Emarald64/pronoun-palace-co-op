extends "res://source/autoload/game.gd"

var players:Dictionary[int,Dictionary]={}
#var id_remaps:Dictionary[int,int]
var player_info = {
	name="Client",
	character="lexicographer",
	steam_id=0,
	dont_bug_me=false,
}
var all_player_names:Dictionary[int,String]={}
var upnp:UPNP
var sync_start:=false
var steam_lobby_id:=0
#var coop:CoOp
signal player_connected(peer_id:int,player_info)
signal player_disconnected(peer_id:int)

func _ready() -> void:
	super()
	multiplayer.peer_connected.connect(_on_other_connected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	var cmdline_args:= OS.get_cmdline_args()
	var steam_id_pos:=cmdline_args.find("-steamid")
	if steam_id_pos!=-1 and steam_id_pos+1<cmdline_args.size():
		player_info.steam_id=int(cmdline_args[steam_id_pos+1])
	elif Bridge.own_user_id!=null:
		player_info.steam_id=Bridge.own_user_id
	Steam.screenshot_ready.connect(tag_screenshot)
	Steam.join_requested.connect(_on_join_lobby_requested)

@rpc("call_local")
func start_game(run_seed:int, _difficulty:int, challenge:String):
	print("starting game")
	difficulty=_difficulty
	DailyManager.set_process(false)
	AudioManager.fade_music()
	AudioManager.fade_sounds()
	
	active_challenge=challenge
	if not active_challenge.is_empty():
		run_modifiers=Challenges.get_challenge_data(active_challenge)
	
	debug_run = false
	new_run_character = player_info.character
	new_run_seed = run_seed
	active_daily = null
	is_seeded = true
	loading_run_save = null
	get_tree().change_scene_to_file("res://source/main.tscn")
	#start_run(player_info.character,run_seed)

@rpc
func load_joining_game(host_save:Dictionary)->void:
	var save=SaveManager.get_save().get_saved_run()
	loading_run_save=merge_saves(host_save,save)
	if loading_run_save==null:
		#multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		kill_peer()
		if main_menu!=null and main_menu.menu_controller!=null:
			if main_menu.menu_controller.currently_processing:
				await main_menu.menu_controller.done_processing
			main_menu.menu_controller.back()
		return
	if loading_run_save.metadata.character!=player_info.character:
		player_info.character=loading_run_save.metadata.character
		register_player.rpc(player_info)
	DailyManager.set_process(false)
	AudioManager.fade_music()
	AudioManager.fade_sounds()
	get_tree().change_scene_to_file("res://source/main.tscn")

@rpc
func set_difficulty(_difficulty:int):
	difficulty=_difficulty
	difficulty_changed.emit()

@rpc("any_peer","call_local")
func set_original_id(original_id:int):
	var id=multiplayer.get_remote_sender_id()
	#id_remaps[original_id]=id
	word_builder.others_submitted_words[id]=word_builder.others_submitted_words.get(original_id,PackedStringArray())
	word_builder.player_total_damage[id]=word_builder.player_total_damage.get(original_id,0)
	word_builder.others_submitted_words.erase(original_id)
	word_builder.player_total_damage.erase(original_id)
	
	#main.strawman_taps[id]=main.strawman_taps.get(original_id,0)

func merge_saves(host_save:Dictionary,local_save:Dictionary):
	#print_debug()
	if host_save.metadata.seed==local_save.metadata.seed or (Input.is_key_pressed(KEY_PAGEDOWN) and Bridge.is_debug_build()):
		const COPPIED_DATA=[
			"act_events",
			"background",
			"enemy",
			"showing_act_end_summary",
			"rng",
			"act_event_index"
		]
		
		if host_save.metadata.seed!=local_save.metadata.seed:
			local_save.data.mod_data["co-op"].original_id=0
		
		var tiles_to_remove:Array[Vector2i]=[]
		if "enemy" in local_save.data and ("enemy" not in host_save.data or local_save.data.enemy.id!=host_save.data.enemy.id):
			# on diffrent enemy
			if local_save.data.enemy.id==Enemies.BRUTALIST:
				for coord in local_save.data.board.tiles:
					var tile_save=local_save.data.board.tiles[coord]
					if "statuses" in tile_save:
						if tile_save.type==Globals.TileType.DEFENSE:
							tile_save.statuses.erase(Globals.TileStatus.ENHANCED)
						tile_save.statuses.erase(Globals.TileStatus.LINKED)
			elif local_save.data.enemy.id==Enemies.RECEIVER and local_save.data.enemy.save.saved_board!=null:
				local_save.data.board.merge(local_save.data.enemy.save.saved_board,true)
			#elif "enemy" in host_save.data and host_save.data.enemy.id==Enemies.RECEIVER:
				#host_save.data.enemy.save.saved_board=local_save.data.board
			for coord in local_save.data.board.tiles:
				var tile_save=local_save.data.board.tiles[coord]
				if "statuses" in tile_save and (
					(Globals.TileStatus.BOMB in tile_save.statuses and local_save.data.enemy.id in [Enemies.PARADIGM,Enemies.COPYCAT])
					or (Globals.TileStatus.SHADOW in tile_save.statuses and local_save.data.enemy.id == Enemies.BIG_SISTER) 
					or (Globals.TileStatus.DICE in tile_save.statuses and local_save.data.enemy.id == Enemies.OMELAS) 
					or Globals.TileStatus.ETERNAL in tile_save.statuses
				):
					tiles_to_remove.append(coord)
		
		if local_save.data.run_stats.is_tracking_encounter!=host_save.data.run_stats.is_tracking_encounter \
		or local_save.data.run_stats.encounter_history.size() != local_save.data.run_stats.encounter_history.size() \
		or local_save.data.run_stats.encounter_history[-1].turns != local_save.data.run_stats.encounter_history[-1].turns:
			#difrent turn 
			
			#remove tiles which are removed at the end of the turn
			print('on diffrent turn')
			for coord in local_save.data.board.tiles:
				var tile_save=local_save.data.board.tiles[coord]
				if "statuses" in tile_save:
					for status in tile_save.statuses:
						if StatusRegistry.get_data(status).destroy_on_turn_end:
							tiles_to_remove.append(coord)
							break 
			
			# recharge auto range spells
			
			
			if local_save.data.run_stats.encounter_history.size() != local_save.data.run_stats.encounter_history.size() \
			and host_save.data.run_stats.is_tracking_encounter:
				print("on diffrent enemy")
				local_save.data.run_stats.encounter_history.push_back(local_save.data.run_stats.encounter_history[-1].merged({
					initial_hp=local_save.data.player.health,
					time_spent=0,
					turns=0,
					words = [],
					damage = [],
				},true))
			#local_save.data.run_stats.turns_taken=host_save.data.run_stats.turns_taken
		if not tiles_to_remove.is_empty():
			for coord_to_remove in tiles_to_remove:
				local_save.data.board.tiles.erase(coord_to_remove)
		host_save.metadata.character=local_save.metadata.character
		local_save.metadata=host_save.metadata
		local_save.data.board.lock_amount=host_save.data.board.lock_amount
		host_save.data.board.size.erase("restock_depth")
		local_save.data.board.size=host_save.data.board.size
		for key in COPPIED_DATA:
			if key in host_save.data:
				local_save.data[key]=host_save.data[key]
			else:
				local_save.data.erase(key)
		
		return local_save

func _on_connected()->void:
	print("connected to server")
	var peer_id=multiplayer.get_unique_id()
	if player_info.name.is_empty():
		if Bridge.steam_initialized:
			player_info.name=Bridge.get_username(Bridge.own_user_id)
		else:
			player_info.name="Client"
	players[peer_id]=player_info
	all_player_names[peer_id]=player_info.name
	player_connected.emit(peer_id,player_info)
	#ask_to_send_register.rpc()
	#register_player.rpc(player_info)


func _on_other_connected(id:int)->void:
	print(id, " connected")
	if multiplayer.is_server():
		if main!=null:
			if enemy!=null and enemy.id=="nobody":
				multiplayer.multiplayer_peer.disconnect_peer(id)
			else:
				load_joining_game.rpc_id(id,{metadata=main.get_save_metadata(),data=main.get_save_data()})
		else:
			# send the difficulty so the other player's character icons can have the right trans-ness in the lobby
			set_difficulty.rpc_id(id,difficulty)
	register_player.rpc_id(id,player_info)

func _on_peer_disconnected(id:int)->void:
	print(id, " disconnected")
	if id in players:
		players.erase(id)
		player_disconnected.emit(id)
		_on_lobby_players_changed()
	else:
		print(id, " disconnected, but was already removed from the player list")

func get_player_name(id:int)->String:
	if id in all_player_names:
		return all_player_names[id]
	push_error("unknown player name for id ",id)
	return "???"


@rpc("any_peer")
func ask_to_send_register():
	print("asked to send register")
	register_player.rpc_id(multiplayer.get_remote_sender_id(),player_info)


@rpc("any_peer")
func register_player(other_player_info)->void:
	var id=multiplayer.get_remote_sender_id()
	var new_player=id not in players
	players[id]=other_player_info
	all_player_names[id]=other_player_info.name
	#id_remaps[id]=id
	print(id, " registered", other_player_info, " new: ",new_player)
	if new_player:
		_on_lobby_players_changed()
		player_connected.emit(id,other_player_info)

func tag_screenshot(screenshot_handle:int,result:Steam.Result):
	if result==Steam.Result.RESULT_OK and multiplayer.has_multiplayer_peer():
		if is_in_run():
			main.extra_stats.screenshots_taken+=1
		for player_id in players:
			if player_id!=multiplayer.get_unique_id() and players[player_id].steam_id!=0:
				Steam.tagUser(screenshot_handle,players[player_id].steam_id)

func is_in_run():
	return super() and main!=null

func return_to_menu():
	kill_peer()
	super()

func kill_peer():
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	if steam_lobby_id:
		Steam.leaveLobby(steam_lobby_id)
		steam_lobby_id=0
	if upnp!=null:
		upnp.delete_port_mapping(multiplayer.multiplayer_peer.host.get_local_port())
	Bridge.set_rich_presence_key("steam_player_group_size","")
	Bridge.set_rich_presence_key("steam_player_group","")
	players.clear()
	all_player_names.clear()


## run when the user selects to join a friends lobby from the steam friends list
func _on_join_lobby_requested(lobby_id:int, _friend_id:int):
	Steam.joinLobby(lobby_id)
	if is_in_run():
		print("returning to main menu to join lobby")
		return_to_menu()
		await get_tree().scene_changed
		await get_tree().process_frame
	print("joining lobby ",lobby_id)
	steam_lobby_id=lobby_id
	var lobby_joined=await Steam.lobby_joined
	var lobby_joined_response=lobby_joined[3]
	if lobby_joined_response==Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		print("joined lobby ",lobby_id," successfuly")
		#await Game.main_menu.screen_wipe.anim_player.animation_finished
		main_menu.menu_controller.set_menu(Game.main_menu.get_node("HUD/Steam Join Menu"))
		#else:
			#push_error("error connecting peer to lobby: ",error_string(peer_error))
	else:
		push_error("error joining lobby, code: ",lobby_joined_response) 


func _on_lobby_players_changed():
	Bridge.set_rich_presence_key("steam_player_group_size",str(players.size()))
	if multiplayer.is_server() and steam_lobby_id!=0:
		var character_list=",".join(Game.players.values().map(func (player_data:Dictionary)->String:return player_data.character))
		Steam.setLobbyData(Game.steam_lobby_id,"characters",character_list)
