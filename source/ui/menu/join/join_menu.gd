extends MenuPanel

@export var lobby:MenuPanel
var icon_scene: PackedScene = load("res://source/ui/menu/character_select/character_selector_icon.tscn")
var icons:Array[CharacterSelectorIcon]=[]
#var character:=Globals.CHARACTERS.LEXICOGRAPHER

func _ready()->void:
	start_appearing.connect(_on_start_appearing)
	start_disappearing.connect(_on_start_disappearing)
	multiplayer.connection_failed.connect(connection_failed)
	multiplayer.connected_to_server.connect(connection_ok)


#func appear(instant: bool = false, reset_position: bool = true)->void:
	#super(instant,reset_position)

func _on_start_appearing()->void:
	var selectable_characters:=CharacterRegistry.get_data_with_flag(Globals.CHARACTER_FLAGS.SELECTABLE)
	
	if icons.is_empty():
		for character_data in selectable_characters:
			var icon: CharacterSelectorIcon = icon_scene.instantiate()
			icon.get_node("%CharacterIcon").show_locked_character=true
			icon.set_character(character_data.id, true)
			icons.append(icon)

		var selector_icons: Array[SelectorIcon] = []
		selector_icons.assign(icons)
		%IconSelector.set_icons(selector_icons)
		
	var selected_character=SaveManager.get_save_data().selected_character
	%IconSelector.set_initial_selection(selectable_characters.find_custom(func(a: GameData): return a.id == selected_character))
	select_character(selected_character)
	%Name.clear()
	if Bridge.steam_initialized:
		Game.player_info.name=Bridge.get_username(Bridge.own_user_id)
	else:
		Game.player_info.name="Client"
	%Name.placeholder_text=Game.player_info.name
	
	get_tree().create_timer(0.02).timeout.connect($ConnectButton.appear_complete)


func _on_start_disappearing():
	get_tree().create_timer(0.02).timeout.connect($ConnectButton.disappear_complete)


func connect_to_server() -> void:
	AudioManager.play_sound(Sounds.UI.MENU_BUTTON)
	var address:String=%IP.text
	if address.is_empty():
		address="127.0.0.1"
	var port:=int(%Port.value)
	var peer:=ENetMultiplayerPeer.new()
	var error=peer.create_client(address,port)
	if error:
		push_error("failed to connect to server ",error_string(error))
		%Status.text="failed to connect to server. "+error_string(error)
	else:
		multiplayer.multiplayer_peer=peer
		%Status.text="Connecting..."

func connection_failed()->void:
	push_error("connection failed")
	if active:
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		%Status.text="Connection Failed"

func connection_ok()->void:
	if active:
		print("Connected sucessfully")
		AudioManager.play_sound(Sounds.UI.FORWARD_PAPER)
		%Status.text=""
		menu_controller.set_menu(lobby)


func _on_icon_selector_selected(icon: SelectorIcon) -> void:
	select_character(icon.character)


func select_character(character:String):
	SaveManager.get_save_data().selected_character = character
	var character_data=CharacterRegistry.get_data(character)
	%CharacterTitle.key=character_data.get_string("select_title")
	Game.player_info.character=character


func _on_name_changed(new_text: String) -> void:
	if new_text.is_empty():
		if Bridge.steam_initialized:
			Game.player_info.name=Bridge.get_username(Bridge.own_user_id)
		else:
			Game.player_info.name="Client"
	else:
		Game.player_info.name=new_text
