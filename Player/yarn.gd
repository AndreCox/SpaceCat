extends RigidBody2D

func _process(delta):
	if not fetch_viewport_rect().has_point(global_position):
		queue_free()

func fetch_viewport_rect() -> Rect2:
	return get_viewport().get_visible_rect()
