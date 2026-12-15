extends MenuPanel

var run_seed:String
signal refresh

func _ready():
	var metadata=SaveManager.get_save().get_saved_run(false).metadata
	if SaveFile.get_run_playable(metadata,false).playable:
		run_seed=metadata.seed
	else:
		%RejoinGame.hide()
	#start_appearing.connect(_on_start_appearing)

#func _on_start_appearing():
	#apply_filters()


func is_rejoining_game() -> bool:
	return %CheckSeed.button_pressed


func is_friends_lobbies() -> bool:
	return %FriendsLobbies.is_friends_only()

func set_friends_only(active:bool):
	%FriendsLobbies.set_friends_only(active)


func apply_filters():
	if not is_friends_lobbies():
		Steam.addRequestLobbyListDistanceFilter(%Distance.get_selected_id())
		#var metadata=SaveManager.get_save().get_saved_run(false)
		if not Input.is_key_pressed(KEY_PAGEDOWN):
			Steam.addRequestLobbyListStringFilter("co-op_version",CoOp.COOP_VERSION,Steam.LobbyComparison.LOBBY_COMPARISON_EQUAL)
			Steam.addRequestLobbyListStringFilter("seed",run_seed if is_rejoining_game() else " ",Steam.LobbyComparison.LOBBY_COMPARISON_EQUAL)
	refresh.emit()
