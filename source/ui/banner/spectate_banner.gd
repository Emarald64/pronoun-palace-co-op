extends Control


func set_player(id:int):
	$Label.text=StringManager.get_string("/mod/co-op/menu/spectate_banner",{name=Game.all_player_names[id]})
	%PlayerIcon.texture=await CoOp.get_character_icon(id,false)
