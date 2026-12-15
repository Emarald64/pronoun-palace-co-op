extends "res://mods/co-op/source/ui/menu/join/join_menu.gd"

var joining_game:=false

func _on_start_appearing()->void:
	super()
	joining_game=false
	var lobby_id_array=PackedByteArray()
	lobby_id_array.resize(8)
	lobby_id_array.encode_u64(0,Game.steam_lobby_id)
	%LobbyInfo.text="Lobby id: "+Marshalls.raw_to_base64(lobby_id_array)
	Bridge.set_rich_presence_display("#Custom")
	Bridge.set_rich_presence_key("custom", StringManager.get_string("mod/co-op/misc/rich_presence/lobby"))

func connect_to_server() -> void:
	AudioManager.play_sound(Sounds.UI.MENU_BUTTON)
	var peer:=SteamMultiplayerPeer.new()
	peer.server_relay=not Steam.getLobbyData(Game.steam_lobby_id,"no_server_relay")=="true"
	print("server relay: ",peer.server_relay)
	var error=peer.connect_to_lobby(Game.steam_lobby_id)
	if error:
		push_error("failed to connect to server ",error_string(error))
		%Status.text="failed to connect to server. "+error_string(error)
	else:
		multiplayer.multiplayer_peer=peer
		%Status.text="Connecting..."

func disappear(instant: bool = false) -> void:
	if not joining_game:
		print("left lobby")
		Steam.leaveLobby(Game.steam_lobby_id)
		Game.steam_lobby_id=0
		Bridge.clear_rich_presence()
	await super(instant)

func connection_ok():
	if menu_controller.menu_path.back()==self:
		menu_controller.menu_path.pop_back()
	joining_game=true
	super()
