extends Sprite2D


func _ready() -> void :
	$RichTextLabel.hide()


func _on_area_2d_body_entered(body: Node2D) -> void :
	if body.name.is_valid_int():
		$RichTextLabel.show()


func _on_area_2d_body_exited(body: Node2D) -> void :
	if body.name.is_valid_int():
		$RichTextLabel.hide()
