extends Control

enum PlayerColor{
	default,
	submitted,
	dead,
}

@export var color_changing_shadow_cloners:Array[ShadowCloner]
@export var base_attack_sprite_texture:Texture2D
@export var shadow_materials:Dictionary[PlayerColor,Material]
@export var disabled_shadow_materials:Dictionary[PlayerColor,Material]

@onready var button:Button=$Button
var peer_id:=0
var dead:=false
var disabled:=false
var peers_ui

func _ready() -> void:
	%AttackSprite.texture=base_attack_sprite_texture.duplicate()
	%HeartSprite.texture=%HeartSprite.texture.duplicate()
	#$HoverHandler.disabled=true
	$TooltipCollision.enabled=false


func setup(id:int)->void:
	Game.player.selection_started.connect(update_selecting)
	Game.player.selection_finished.connect(stop_selecting)
	%Name.text=Game.players[id].name
	peer_id=id
	if id in Game.main.dead_players:
		set_dead(true)


func update_stats(damage_info:Dictionary):
	if not dead:
		%AttackSprite.texture.region.position=Vector2(73,91) if damage_info.valid else Vector2(90,145)

	%AttackLabel.text=str(damage_info.damage)
	%DefendLabel.text=str(damage_info.defense)
	
	if Game.players[peer_id].character == Globals.CHARACTERS.EX:
		if damage_info.health == 15:
			%HealthLabel.text = "15.0%"
		else:
			var abv: float = maxf(0, damage_info.health - 0.5)
			%HealthLabel.text = str(abv) + "%"
		%HealthLabel.position.x=-4
	else:
		%HealthLabel.text=str(damage_info.health)
		%HealthLabel.position.x=-12
	
	#print(damage_info)
	$Panel.self_modulate=Color("aaff96") if damage_info.submitted else Color.WHITE
	update()


func update():
	update_character_icon()
	update_selecting()
	update_shadow_color()

#func set_character(character:String)->void:
	#%CharacterIcon.set_character(character,true)

func set_dead(_dead:bool):
	dead=_dead
	if dead:
		$Panel.add_theme_stylebox_override("panel",load("res://mods/co-op/source/ui/sidebar/menu_ticket_left_dead.tres"))
		%AttackSprite.texture=load("res://mods/co-op/arte/intents/candy_round_healing.png")
		$Panel/MarginContainer.add_theme_constant_override("margin_right",10)
	else:
		$Panel.remove_theme_stylebox_override("panel")
		%AttackSprite.texture=base_attack_sprite_texture.duplicate()
		$Panel/MarginContainer.add_theme_constant_override("margin_right",4)
	%DefendSprite.visible=not dead
	%AttackSprite.get_node("ShadowCloner").clone_parent()
	$Panel.get_node("ShadowCloner").clone_parent()
	
	update()
	%CharacterIcon.get_node("ShadowCloner").clone_parent()

func update_character_icon():
	%CharacterIcon.texture=await CoOp.get_character_icon(peer_id)
	if Game.players[peer_id].character==Globals.CHARACTERS.CRYPTOLOGIST:
		%HeartSprite.texture.region.position=Vector2(73,3)
	else:
		%HeartSprite.texture.region.position=Vector2(1,3)


func update_shadow_color():
	var state=PlayerColor.default
	var current_shadow_materials=shadow_materials
	if disabled:
		current_shadow_materials=disabled_shadow_materials
	if peer_id in Game.word_builder.peer_attacks and Game.word_builder.peer_attacks[peer_id].submitted:
		state=PlayerColor.submitted
	elif dead:
		state=PlayerColor.dead
	
	var shadow_material=current_shadow_materials[state]
	for shadow_cloner in color_changing_shadow_cloners:
		shadow_cloner.shadow_material=shadow_material


func _on_button_pressed() -> void:
	if is_selecting_players():
		Game.main.player.selected.emit(peer_id)
		AudioManager.play_sound(Sounds.SPELLS.SPELL_CLICK)
	else:
		if Game.main.preview_handler.preview_id:
			Game.main.preview_handler.stop_preview()
		elif Game.main.is_game_actionable():
			start_player_spectate()
		peers_ui.update_all_selecting()
		Game.main.game_state_updated.emit()


func update_selecting()->void:
	if is_selecting_players():
		set_disabled(Game.player.passes_selection_condition(peer_id))
		$TooltipCollision.enabled=Game.player.active_spell.has_method("_generate_peer_tooltip")
	elif Game.main.player.is_selecting():
		set_disabled(true,false)
	elif Game.main.preview_handler.preview_id:
		set_disabled(peer_id!=Game.main.preview_handler.preview_id)
		if peer_id==Game.main.preview_handler.preview_id:
			%Name.text="Stop Viewing"
		else:
			%Name.text=Game.players[peer_id].name
	else:
		%Name.text=Game.players[peer_id].name


func set_disabled(_disabled:bool, update_color:=true):
	#var selection_valid=Game.player.passes_selection_condition(peer_id)
	$Button.disabled=_disabled
	$HoverHandler.set_disabled(_disabled)
	if update_color:
		disabled=_disabled
		modulate=Color.WHITE if not disabled else Color.GRAY
		update_shadow_color()


static func is_selecting_players()->bool:
	return (Game.main.player.is_selecting(CoOp.PEER_SELECTION_TYPE) or Game.main.force_allow_select_player) and Game.main.player.is_selecting()

func stop_selecting():
	$TooltipCollision.enabled=false
	$TooltipCollision.clear_tooltip()
	set_disabled(false)
	#modulate=Color.WHITE

func _on_generate_tooltip(tooltip:GameTooltip):
	#print("peer ui tried making tooltip")
	Game.player.active_spell._generate_peer_tooltip(tooltip,peer_id)


func start_player_spectate():
	Game.main.preview_handler.preview_player(peer_id)
