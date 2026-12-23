extends MenuPanel

var lobby_entries:Array[Control]=[]
var hidden_lobby_entries:Array[Control]=[]
var lobby_entries_by_id:Dictionary[int,Control]={}
var lobby_entry_scene:PackedScene=load("res://mods/co-op/source/ui/menu/lobby_search/steam_lobby_entry.tscn")
var loading_friends_lobbies:Dictionary[int,int]={}
var did_first_refresh:=false

@export var filter_menu:MenuPanel

signal go_to_join_menu

#signal apply_filters

func _ready():
	Steam.lobby_match_list.connect(set_lobby_ids)
	start_appearing.connect(_on_start_appear)
	Steam.lobby_data_update.connect(_on_lobby_data_update)


func _on_start_appear() -> void:
	if not did_first_refresh:
		did_first_refresh=true
		initial_refresh()
	else:
		filter_menu.apply_filters()

func refresh_lobbies():
	for lobby_entry in lobby_entries:
		lobby_entry.hide()
	%SearchingLobbies.show()
	%NoLobbies.hide()
	lobby_entries_by_id.clear()
	hidden_lobby_entries=lobby_entries
	lobby_entries=[]
	loading_friends_lobbies.clear()
	%SectionedPanel.update_panels()
	#apply_filters.emit()
	#Steam.addRequestLobbyListStringFilter("seed","",Steam.LobbyComparison.LOBBY_COMPARISON_EQUAL)
	#add_lobby_entry(0)
	#add_lobby_entry(0)
	#add_lobby_entry(0)
	if get_parent().filter_menu.is_friends_lobbies():
		get_friends_lobbies()
	else:
		Steam.requestLobbyList()
		print("requested lobbies refresh")

func get_friends_lobbies():
	const PROPAL_STEAM_ID=3618850
	#var lobby_id_to_friends={}
	print("getting friends' lobbies")
	for i in Steam.getFriendCount(Steam.FRIEND_FLAG_IMMEDIATE):
		var friend_id=Steam.getFriendByIndex(i,Steam.FRIEND_FLAG_IMMEDIATE)
		var game_info=Steam.getFriendGamePlayed(friend_id)
		#print(friend_id,": ",game_info)
		#print(friend_id,game_info)
		if not game_info.is_empty() and game_info.id==PROPAL_STEAM_ID and game_info.lobby is not String and game_info.lobby>0:
			if game_info.lobby not in loading_friends_lobbies:
				Steam.requestLobbyData(game_info.lobby)
				loading_friends_lobbies[game_info.lobby]=friend_id
				print("found new friend lobby ", game_info.lobby)
			#else:
				#loading_friends_lobbies[game_info.lobby].append(friend_id)
	
	#%SearchingLobbies.hide()
	#for lobby_id in loading_friends_lobbies:
		#add_lobby_entry(lobby_id)
	
	if loading_friends_lobbies.is_empty():
		%SearchingLobbies.hide()
		%NoLobbies.show()

func set_lobby_ids(lobby_ids:Array):
	#print_debug(lobby_ids)
	#var new_lobby_entries:Array[Control]=[]
	
	for lobby_id in lobby_ids:
		add_lobby_entry(lobby_id)
	
	#for old_lobby_entry in lobby_entries:
		#old_lobby_entry.queue_free()
	
	#lobby_entries=new_lobby_entries
	%SearchingLobbies.hide()
	if lobby_ids.is_empty():
		%NoLobbies.show()


func add_lobby_entry(lobby_id:int,name_override:=""):
	var lobby_entry:Control
	if hidden_lobby_entries.is_empty():
		lobby_entry=lobby_entry_scene.instantiate()
		%SectionedPanel.contents_box.add_child(lobby_entry)
		lobby_entry.pressed.connect(join_lobby)
	else:
		lobby_entry=hidden_lobby_entries.pop_front()
		lobby_entry.show()
	lobby_entry.name_override=name_override
	lobby_entry.set_lobby_id(lobby_id)
	lobby_entries.append(lobby_entry)
	lobby_entries_by_id[lobby_id]=lobby_entry
	%SectionedPanel.update_panels()
	%SearchingLobbies.hide()


func join_lobby(lobby_id:int):
	if not active: return
	AudioManager.play_sound(Sounds.UI.MENU_BUTTON)
	Steam.joinLobby(lobby_id)
	Game.steam_lobby_id=lobby_id
	var lobby_joined=await Steam.lobby_joined
	var lobby_joined_response=lobby_joined[3]
	if lobby_joined_response==Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		print("joined lobby ",lobby_id," successfuly")
		AudioManager.play_sound(Sounds.UI.FORWARD_PAPER)
		go_to_join_menu.emit()
	else:
		push_error("error joining lobby, code: ",lobby_joined_response)

func _on_lobby_data_update(success:bool,lobby_id:int,_member_id:int):
	if success:
		print("lobby data update: ",lobby_id," ",Steam.getLobbyData(lobby_id,"characters"))
		#print()
		if lobby_id in lobby_entries_by_id:
			lobby_entries_by_id[lobby_id].lobby_updated()
		if lobby_id in loading_friends_lobbies:
			if CoOp.can_join_lobby(lobby_id) \
			and (Steam.getLobbyData(lobby_id,"seed")==" ") != get_parent().filter_menu.is_rejoining_game():
				add_lobby_entry(lobby_id,Steam.getFriendPersonaName(loading_friends_lobbies[lobby_id]))
				#add_lobby_entry(lobby_id)
				#add_lobby_entry(lobby_id)
			
			loading_friends_lobbies.erase(lobby_id)
			
			if loading_friends_lobbies.is_empty() and lobby_entries.is_empty():
				%SearchingLobbies.hide()
				%NoLobbies.show()


func initial_refresh():
	get_friends_lobbies()
	if loading_friends_lobbies.is_empty():
		filter_menu.apply_filters()
	else:
		filter_menu.set_friends_only(true)


func join_entered_lobby_id():
	var id_text:String=%LobbyID.text
	var lobby_id=Marshalls.base64_to_raw(id_text).decode_u32(0) | 0x0186000000000000
	join_lobby(lobby_id)
