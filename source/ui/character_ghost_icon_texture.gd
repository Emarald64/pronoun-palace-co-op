extends AtlasTexture

func set_character(character:String,_trans:=true):
	var char_index=Globals.CHARACTER_ORDER.find(character)
	if char_index==-1:
		char_index=0
	region.position.x=char_index*34+1
