extends "res://source/spells/pawn.gd"

func is_tile_selectable(tile: Tile) -> bool:
	return tile_board.tile_on_board(tile) and super(tile)
