extends MenuPanel

var lobby_entries:Array[Control]=[]
var lobby_entries_by_id:Dictionary[int,Control]={}
var lobby_entry_scene:PackedScene=load("res://mods/co-op/source/ui/menu/lobby_search/steam_lobby_entry.tscn")
signal go_to_join_menu

#signal apply_filters

func _ready():
	Steam.lobby_match_list.connect(_on_lobby_match_list)
	start_appearing.connect(_on_start_appear)
	Steam.lobby_data_update.connect(_on_lobby_data_update)

func _on_start_appear() -> void:
	refresh_lobbies()

func refresh_lobbies():
	for lobby_entry in lobby_entries:
		lobby_entry.hide()
	%SectionedPanel.update_panels()
	#apply_filters.emit()
	#Steam.addRequestLobbyListStringFilter("seed","",Steam.LobbyComparison.LOBBY_COMPARISON_EQUAL)
	Steam.requestLobbyList()
	print("requested lobbies refresh")

func _on_lobby_match_list(lobby_ids:Array):
	#print_debug(lobby_ids)
	var new_lobby_entries:Array[Control]=[]
	
	for lobby_id in lobby_ids:
		var lobby_entry:Control
		if lobby_entries.is_empty():
			lobby_entry=lobby_entry_scene.instantiate()
			%SectionedPanel.contents_box.add_child(lobby_entry)
			lobby_entry.pressed.connect(join_lobby)
		else:
			lobby_entry=lobby_entries.pop_front()
			lobby_entry.show()
		lobby_entry.set_lobby_id(lobby_id)
		new_lobby_entries.append(lobby_entry)
		lobby_entries_by_id[lobby_id]=lobby_entry
	
	for old_lobby_entry in lobby_entries:
		old_lobby_entry.queue_free()
	
	lobby_entries=new_lobby_entries
	%SectionedPanel.update_panels()

func join_lobby(lobby_id:int):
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
	if success and lobby_id in lobby_entries_by_id:
		lobby_entries_by_id[lobby_id].lobby_updated()
