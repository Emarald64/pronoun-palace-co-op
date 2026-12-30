extends Node2D

const GRID_SIZE=22
const TILE_MASK_OFFSET = Vector2(-1, -1)
const TILE_TO_PREVIEW = 6
const PREVIEW_ROW_HEIGHT = 12

var tiles:Dictionary[Vector2i,Tile]
var preview_labels: Array[BoardPreviewLabel]
var tile_scene:PackedScene=load("res://source/tile/tile.tscn")
var num_rows:=4
var num_cols:=4
var preview_cols:=1
var queue:TileQueue=TileQueue.new()

@onready var tile_mask=%TileMask
@onready var preview_mask=%PreviewMask


func load_tiles_save_data(save:Dictionary):
	num_rows=save.size.rows
	num_cols=save.size.columns
	
	#print(save.queue)
	queue.load_save_data(save.queue)
	var new_tiles:Dictionary[Vector2i,Tile]
	for coord in save.tiles:
		var tile:Tile
		if coord in tiles and tiles[coord]:
			tile=tiles[coord]
			tile.show()
			tile.reparent(tile_mask)
			tiles.erase(coord)
		else:
			tile=tile_scene.instantiate()
			tile.is_preview=true
			tile.set_tile_info(TileInfo.new())
			tile_mask.add_child(tile)
		
		tile.position=get_coord_position(coord)
		
		tile.load_save_data(save.tiles[coord])
		tile.update()
		
		tile.z_index=10-coord.y
		new_tiles[coord]=tile
		#print(coord,tile.z_index)
	
	for tile in tiles.values():
		if tile:
			tile.queue_free()
	
	tiles=new_tiles
	update_previews()


func appear():
	%AnimPlayer.play("slide_in")


func disappear():
	%AnimPlayer.play_backwards("slide_in")


func update_previews():
	var unused_preview_labels: Array[BoardPreviewLabel] = preview_labels.duplicate()
	for x in num_cols:
		for y in 1:
			var preview: BoardPreviewLabel
			if unused_preview_labels.size() > 0:
				preview = unused_preview_labels.pop_front()
			else:
				preview = BoardPreviewLabel.new()
				preview_labels.append(preview)
				preview_mask.add_child(preview)

			var coord := Vector2i(x, y)
			preview.coordinate = coord
			var queued_tile := queue.get_preview(x, y)
			if queued_tile != null:
				if queued_tile.face_info.get_face_count() > 0:
					preview.text = queued_tile.face_info.get_face_text(0)
				else:
					preview.text = ""
			else:
				preview.text = "?"

			preview.position = get_preview_position(coord)

	for unused_label in unused_preview_labels:
		preview_labels.erase(unused_label)
		unused_label.queue_free()


func screenshake(intensity, duration):
	Game.screenshake(intensity, duration)


func get_coord_position(coord:Vector2i)->Vector2:
	var adjusted_column = (num_rows - 1) - coord.y
	return get_top_left_tile_local_position() + Vector2(coord.x * GRID_SIZE, adjusted_column * GRID_SIZE)


func get_top_left_tile_local_position():
	return Vector2(GRID_SIZE / 2.0, GRID_SIZE / 2.0) + TILE_MASK_OFFSET


func get_preview_position(preview_coord: Vector2i) -> Vector2:
	var x = get_top_left_tile_local_position().x + preview_coord.x * GRID_SIZE + TILE_TO_PREVIEW - GRID_SIZE / 2
	var y = PREVIEW_ROW_HEIGHT / 2
	return Vector2(x, y - 10)
