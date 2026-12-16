extends Node2D

const PLAYER_SCENE=preload("res://mods/co-op/flatformer/source/player.tscn")
var player:Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if multiplayer.is_server():
		for id in Game.players:
			var current_player=PLAYER_SCENE.instantiate()
			current_player.name=str(id)
			if id==1:
				player=current_player
				var camera=Camera2D.new()
				camera.position_smoothing_enabled=true
				player.add_child(camera)
			#current_player.set_multiplayer_authority(id)
			$Players.add_child(current_player,true)



func _on_player_spawned(node: Node) -> void:
	if node.is_multiplayer_authority():
		player=node
		var camera=Camera2D.new()
		camera.position_smoothing_enabled=true
		player.add_child(camera)
		camera.name="Camera2D"
		get_tree().call_group("orb","set_player",player)
