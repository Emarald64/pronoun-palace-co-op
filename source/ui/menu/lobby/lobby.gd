extends MenuPanel

@export var lobby_player_scene:PackedScene
@export var character_select:Control
var player_blocks:Dictionary[int,Control]={}
#var character:="lexicographer"

func _ready() -> void:
	start_appearing.connect(_on_start_appearing)
	await get_tree().create_timer(.8).timeout
	Game.player_connected.connect(add_player)
	Game.player_disconnected.connect(remove_player)
	multiplayer.server_disconnected.connect(leave)
	%InviteFriendsButton.text=StringManager.get_string("mod/co-op/menu/invite")

func _on_start_appearing()->void:
	#%Start.disabled=not multiplayer.is_server()
	%SteamStuff.visible=Game.steam_lobby_id!=0
	$JoiningNotificationCooldown.start()
	if Game.steam_lobby_id:
		var lobby_id_array=PackedByteArray()
		lobby_id_array.resize(4)
		lobby_id_array.encode_u64(0,Game.steam_lobby_id&0xFFFFFFFF)
		%LobbyID.text="Lobby ID: "+Marshalls.raw_to_base64(lobby_id_array)
		Steam.setLobbyMemberData(Game.steam_lobby_id,"character",Game.player_info.character)
		Bridge.set_rich_presence_key("steam_player_group",str(Game.steam_lobby_id))
		#Bridge.set_rich_presence_key("steam_player_group_size",str(Game.players.size()))

func add_player(id:int,player_info:Dictionary)->void:
	if id not in player_blocks:
		#Bridge.set_rich_presence_key("steam_player_group_size",str(Game.players.size()))
		if active and $JoiningNotificationCooldown.is_stopped():
			# play join sound
			var bell_sound=Sounds.UI.ACHIEVEMENT_POPUP.duplicate()
			bell_sound.PLAY_FROM=.58
			AudioManager.play_sound(bell_sound)
		
		var block=lobby_player_scene.instantiate()
		block.set_player_info(player_info,id)
		%Players.add_child(block)
		player_blocks[id]=block
		#if player_info.steam_id and player_info.steam_id!=Bridge.own_user_id:
			#Steam.setPlayedWith(player_info.steam_id)
		#if Game.steam_lobby_id:
			##Bridge.set_rich_presence_key("steam_player_group_size",str(Game.players.size()))
			#if multiplayer.is_server():
				#var character_list=",".join(Game.players.values().map(func (player_data:Dictionary)->String:return player_data.character))
				#Steam.setLobbyData(Game.steam_lobby_id,"characters",character_list)


func update_player_info(player_id:int):
	player_blocks[player_id].set_player_info(Game.players[player_id],player_id)


func remove_player(id:int)->void:
	var block=player_blocks[id]
	player_blocks.erase(id)
	block.queue_free()


#func update_players_metadata():
	#if multiplayer.is_server():
		#var character_list=",".join(Game.players.values().map(func (player_data:Dictionary)->String:return player_data.character))
		#Steam.setLobbyData(Game.steam_lobby_id,"characters",character_list)


func start_game():
	var run_seed=Game.main_menu.get_node("%CharacterSelect").seed_button.get_seed()
	if run_seed==null:
		run_seed=randi()
	if Game.steam_lobby_id:
		Steam.setLobbyData(Game.steam_lobby_id,"seed",String.num_int64(run_seed, 16, true).lpad(8, "0"))
	Game.start_game.rpc(run_seed,Game.difficulty,Game.active_challenge)

func disappear(instant: bool = false)->void:
	for player_block in %Players.get_children():
		player_block.queue_free()
	player_blocks.clear()
	if Game.steam_lobby_id:
		Bridge.clear_rich_presence()
		menu_controller.menu_path.back()
	Game.kill_peer()
	super(instant)

func leave()->void:
	var in_steam_lobby=Game.steam_lobby_id!=0
	if in_steam_lobby:
		menu_controller.menu_path.pop_back()
		#await menu_controller.back()
	menu_controller.back()


func invite_friends() -> void:
	Steam.activateGameOverlayInviteDialog(Game.steam_lobby_id)
