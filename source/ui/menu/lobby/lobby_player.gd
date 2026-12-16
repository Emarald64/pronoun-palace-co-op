extends Control

var player_id:int

func _ready():
	Game.difficulty_changed.connect(update_player_icon)

func set_player_info(player_info:Dictionary,id:int):
	player_id=id
	%Name.text=player_info.name
	update_player_icon()
	#if Game.is_playtester(id):
		#%CharacterIcon.texture=load("res://mods/co-op/arte/ui/bug.png")
		#%CharacterIcon.hframes=1
		#%CharacterIcon.vframes=1
	#else:
		#%CharacterIcon.set_character(player_info.character,true)

func update_player_icon():
	%CharacterIcon.texture=await CoOp.get_character_icon(player_id,true)


func kick_player():
	if multiplayer.is_server():
		if randi_range(0,10)==0:
			AudioManager.play_sound(load("res://mods/co-op/sounds/renren_kill_this_guy_now.wav"))
		else:
			AudioManager.play_sound(Sounds.SPELLS.GUNSHOT)
		multiplayer.multiplayer_peer.disconnect_peer(player_id)
	else:
		push_error("tried to kick player ", player_id, " as non-server")


func _on_mouse_entered() -> void:
	if player_id!=1 and multiplayer.is_server():
		%ServerButtons.show()


func _on_mouse_exited() -> void:
	if %ServerButtons:
		%ServerButtons.hide()
