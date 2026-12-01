extends AtlasTexture

func set_character(character:String,trans:=true):
	region.position.x=Globals.CHARACTER_ORDER.find(character)*34+1
