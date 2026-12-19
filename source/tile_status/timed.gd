extends Status

static var tiles_waiting_on_remove:=0

var time_left:=60000
var timer_decor:TileDecor
#var timer_label:DebossLabel
var timer:=GameTimer.new()
var stopped_timer:=false

var removing:=false


func _status_init() -> void:
	timer.stopped.connect(_on_timer_stopped)


func setup_tile():
	timer_decor=tile_sprite.add_decoration(CoOp.TILE_DECOR.TIMER)


func update_visuals():
	update_label()
	if tile.is_indestructible() and not stopped_timer:
		print("stopped timed timer")
		timer.stop()
		stopped_timer=true
	elif not tile.is_indestructible() and stopped_timer:
		print("restarted timed timer")
		timer.start()
		stopped_timer=false


func cleanup_tile():
	timer_decor.remove()


func apply(time:=60000):
	time_left=time
	if Game.main.is_player_turn:
		timer.start()
	update_label()

func update_tooltip():
	if tile.tooltip_collision and tile.tooltip_collision.is_displaying:
		var tooltip:GameTooltip=tile.tooltip_collision.tooltip
		var title=effect_data.get_string_group().get_string("name")
		for subtooltip:SubTooltip in tooltip.subtooltips:
			if subtooltip.get_node("%Title").text==title:
				subtooltip.set_description(effect_data.get_string_group().get_string("description",get_tooltip_context()))

func _process(_delta:float):
	if timer.is_running() and not tile.is_indestructible():
		update_label()
		update_tooltip()
		#print(timer.get_elapsed_time()," ", time_left)
		if not removing and timer.get_remaining_time(time_left)<=0:
			removing=true
			time_out()

func get_time_text()->String:
	if tile.is_indestructible():
		return "∞"
	if tile.has_status(Globals.TileStatus.MYSTERY):
		return "??"
	if not Game.main.is_player_turn:
		return str(time_left/1000)
	return str(timer.get_remaining_time(time_left)/1000)

func update_label():
	timer_decor.set_text(get_time_text())

func time_out():
	if tile.is_preview or tile.is_projectile:
		return
	
	tiles_waiting_on_remove+=1
	Game.main.interrupting_player=true
	await tile.word_builder.remove_tiles()
	var tile_board=tile.tile_board
	await tile_board.wait_for_idle_tiles()
	await tile_board.wait_for_idle()
	#if tile.has_status(TileStatus.BOMB):
		#await tile.get_status(TileStatus.BOMB).explode()
	tile_board.remove_tile(tile,{delete_tiles=false})
	tile_board.state_updated.connect(Game.player.recompose,ConnectFlags.CONNECT_ONE_SHOT)
	
	if not tile.has_status(TileStatus.BOMB):
		tile_board.launch_tile(tile)
	
	tiles_waiting_on_remove-=1 
	if tiles_waiting_on_remove<=0:
		assert(tiles_waiting_on_remove==0, "negative tiles waiting to be removed, you double removed a tile, you dumb idiot")
		Game.main.interrupting_player=false
	

func _on_timer_stopped(elapsed_time:int):
	if not stopped_timer:
		time_left-=elapsed_time

func get_tooltip_context():
	return {time=get_time_text(),bomb=tile.has_status(TileStatus.BOMB)}

func get_save_data() -> Variant:
	return timer.get_remaining_time(time_left)


func load_save_data(save: Variant) -> void:
	stopped_timer=true
	time_left=save
	if Game.main.is_player_turn:
		timer.start()
	update_visuals()

func preventing_dragging() ->bool:
	return time_left==0
