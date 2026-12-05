class_name CharacterIconTexture
extends AtlasTexture

func set_character(character:String,trans:=true):
	var character_data:= CharacterRegistry.get_data(character)
	if character_data==null:
		atlas=load("res://mods/co-op/arte/ui/unknown_character.png")
		region=Rect2(0,0,32,32)
	else:
		atlas=character_data.get_icon_texture(trans)
		region.size=atlas.get_size()/Vector2(character_data.get_icon_hv_frames(trans))
		region.position=region.size*Vector2(character_data.get_icon_frame_coords(trans))
