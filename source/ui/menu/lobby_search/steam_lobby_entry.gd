extends Control

var lobby_id:=0
signal pressed(lobby_id)
var character_icon_scene:PackedScene=load("res://mods/co-op/source/ui/menu/lobby_search/lobby_entry_character_icon.tscn")
var character_icons:Array
var difficulty:=11
var name_override:=""

func set_lobby_id(_lobby_id:int):
	lobby_id=_lobby_id
	
	lobby_updated()

func _join_pressed():
	pressed.emit(lobby_id)

func lobby_updated():
	if name_override.is_empty():
		var lobby_name= Steam.getLobbyData(lobby_id,"name")
		if lobby_name.is_empty():
			%Title.text=str(lobby_id)
		else:
			%Title.text=lobby_name
	else:
		%Title.text=name_override
	
	var difficulty_str=Steam.getLobbyData(lobby_id,"difficulty")
	if difficulty_str.is_valid_int():
		difficulty=int(difficulty_str)
		#%DifficultyIcon.set_difficulty(int(difficulty))
	else:
		difficulty=11
	%DifficultyIcon.set_difficulty(difficulty)
	
	var num_lobby_members=Steam.getNumLobbyMembers(lobby_id)
	%MemberCount.text=str(num_lobby_members)+"/"+str(Steam.getLobbyMemberLimit(lobby_id))
	
	update_characters(Steam.getLobbyData(lobby_id,"characters"))


func update_characters(characters_string:String):
	print("lobby ",lobby_id," character list ", characters_string)
	var new_character_icons:Array;
	#characters_string="lexicographer,".repeat(17)
	var characters=characters_string.split(",")
	if characters.size()>12:
		%CharacterIcons.add_theme_constant_override("separation",-8)
	elif characters.size()>10:
		%CharacterIcons.add_theme_constant_override("separation",-4)
	else:
		%CharacterIcons.add_theme_constant_override("separation",-2)
	#%CharacterIcons.add_theme_constant_override("separation")
	for character in characters.slice(0,16):
		if CharacterRegistry.has_data(character):
			var character_icon=character_icons.pop_front()
			if character_icon==null:
				character_icon=character_icon_scene.instantiate()
				#character_icon.show_locked_character=true
				%CharacterIcons.add_child(character_icon)
			character_icon.set_character(character,difficulty>0)
			new_character_icons.append(character_icon)
	for old_character_icon in character_icons:
		old_character_icon.queue_free()
	character_icons=new_character_icons


#func _on_mouse_entered():
	#%JoinContainer.show()
#
#
#func _on_mouse_exited():
	#%JoinContainer.hide()
