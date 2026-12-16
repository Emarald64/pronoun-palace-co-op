extends Node2D


var player#: Player = $"/root/Main/Player"
@onready var sprite: Sprite2D = $Sprite2D
@onready var anim_player: AnimationPlayer = $AnimPlayer


func use() -> void :
	anim_player.play("use")

func set_player(new_player):
	player=new_player
