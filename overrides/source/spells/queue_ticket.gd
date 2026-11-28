extends "res://source/spells/queue_ticket.gd"

func is_tile_selectable(tile: Tile) -> bool:
	return (
		tile.get_coord().y==tile.tile_board.num_rows-1
		and not tile.is_indestructible()
	)
