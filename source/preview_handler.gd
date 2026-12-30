extends Node

const SPECTATE_BANNER_SCENE=preload("res://mods/co-op/source/ui/banner/spectate_banner.tscn")
var preview_id:int
var previewed_by:Array[int]
var phone_board_appeared:=false
var word_tiles:Array[Tile]

@export var preview_board:Node2D
@export var preview_phone_board:Node2D
@export var word_center:Node2D
@export var preview_spell_container:SpellContainer

func _ready():
	Game.main.game_state_updated.connect(send_preview)
	Game.player_disconnected.connect(on_player_disconnect)


func preview_player(id:int):
	preview_id=id
	set_multiplayer_authority(id)
	subscribe_preview.rpc_id(id)
	Game.main.coop_spell_effects.in_coop_spell_animation=true
	
	#set up preview
	var banner=SPECTATE_BANNER_SCENE.instantiate()
	banner.set_player(id)
	Game.main.spell_banner.show_banner(banner)
	
	Game.spell_container.hide()
	Game.main.tile_container.hide()
	Game.main.word_builder.intent_container.hide()
	preview_spell_container.show()
	preview_board.appear()
	
	
	AudioManager.play_sound(Sounds.GENERIC.BOARD_IN)


func stop_preview(force:=false):
	set_multiplayer_authority(1)
	if not force:
		unsubscribe_preview.rpc_id(preview_id)
	preview_id=0
	
	Game.main.coop_spell_effects.in_coop_spell_animation=false
	
	# clean up preview
	Game.main.spell_banner.hide_banner()
	preview_board.disappear()
	AudioManager.play_sound(Sounds.GENERIC.BOARD_OUT)
	if phone_board_appeared:
		preview_phone_board.disappear()
		
	phone_board_appeared=false
	preview_board.position.x=240
	
	Game.spell_container.show()
	Game.main.tile_container.show()
	Game.main.word_builder.intent_container.show()
	clear_preview_spells()
	preview_spell_container.hide()
	
	for tile in word_tiles:
		if tile:
			tile.hide()


@rpc("any_peer")
func subscribe_preview():
	var id=multiplayer.get_remote_sender_id()
	if id not in previewed_by:
		previewed_by.append(id)
	else:
		push_error("previewed by %s multiple times without unsubscribing" % id)
	recieve_preview.rpc_id(id,generate_preview_data())


@rpc("any_peer")
func unsubscribe_preview():
	previewed_by.erase(multiplayer.get_remote_sender_id())


func generate_preview_data()->Dictionary:
	return {
		board=Game.tile_board.get_tile_state_save_data(),
		phone_board=Game.main.phone_board.get_tile_state_save_data(),
		word=Game.word_builder.tiles.map(
			func (tile:Tile):
				return [
					tile.get_coord(),
					tile.tile_board!=Game.tile_board
				]),
		spells=Game.spell_container.get_save_data()
	}


func send_preview():
	var data=generate_preview_data()
	for id in previewed_by:
		recieve_preview.rpc_id(id,data)

@rpc
func recieve_preview(data:Dictionary):
	print("recived preview")
	preview_board.load_tiles_save_data(data.board)
	
	if not data.phone_board.tiles.is_empty():
		if not phone_board_appeared:
			phone_board_appeared=true
			preview_phone_board.appear()
			preview_board.position.x=180
		preview_phone_board.load_tiles_save_data(data.phone_board)
	
	var tile_spacing=26
	if data.word.size()>=13:
		tile_spacing=22
	
	for i in data.word.size():
		var tile:Tile
		if not data.word[i][1]:
			tile=preview_board.tiles[data.word[i][0]]
		else:
			tile=preview_phone_board.tiles[data.word[i][0]]
		tile.reparent(word_center)
		tile.position=Vector2((tile_spacing*i)-(tile_spacing*(data.word.size()-1)/2),0)
		word_tiles.append(tile)
	
	clear_preview_spells()
	preview_spell_container.load_save_data(data.spells)


func on_player_disconnect(peer_id:int):
	if peer_id==preview_id:
		stop_preview(true)
	previewed_by.erase(peer_id)

func clear_preview_spells():
	for player_spell in preview_spell_container.player_spells:
		player_spell.queue_free()
	preview_spell_container.player_spells.clear()
