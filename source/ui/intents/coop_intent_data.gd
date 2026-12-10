extends IntentData

func get_frame(_context: Dictionary) -> int:
	if id in CoOp.INTENT_FRAME:
		return CoOp.INTENT_FRAME[id]
	else:
		push_error("coop intent data used for non coop intent")
		return 0 

func get_scene_path() -> String:
	return "res://mods/co-op/source/ui/intents/coop_intent.tscn"

@warning_ignore("unused_parameter")
func get_status_tooltips(context: Dictionary) -> Array[Dictionary]:
	if id in CoOp.INTENT_STATUSES:
		return get_status_info(CoOp.INTENT_STATUSES[id])

	return []
