extends Node2D
#
# Velocity-based infinite parallax background
# Eliminates ALL teleport / wrap snapping.
#

@export var player_path: NodePath
@export var parallax_factors: Array[Vector2] = [Vector2(0.2, 0.2), Vector2(0.1, 0.1), Vector2(0.06, 0.06)]

var _player: Node2D
var _start_self_pos: Vector2
var _last_viewport_size: Vector2 = Vector2.ZERO
var _last_zoom: Vector2 = Vector2.ONE
var _layers: Array = []

# NEW: integrated velocity scroll accumulator
var _parallax_scroll := Vector2.ZERO


# --- Setup ---
func _ready():
	if player_path and has_node(player_path):
		_player = get_node(player_path)
	else:
		_player = get_tree().root.find_child("Player", true, false)

	_start_self_pos = global_position

	var sprite_children := []
	for c in get_children():
		if c is Sprite2D:
			sprite_children.append(c)

	if sprite_children.is_empty():
		push_warning("No Sprite2D children found — no parallax layers will render.")
		return

	for i in sprite_children.size():
		var s: Sprite2D = sprite_children[i]
		s.centered = true

		var parallax := parallax_factors[min(i, parallax_factors.size() - 1)]

		var layer := {
			"base": s,
			"tiles": [s],
			"parallax": parallax
		}
		_layers.append(layer)


# --- Main loop ---
func _process(delta: float) -> void:
	if not _player:
		return

	# Viewport + camera info
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size
	var camera := vp.get_camera_2d()

	var cam_center := _player.global_position
	var cam_zoom := Vector2.ONE
	if camera:
		cam_center = camera.global_position
		cam_zoom = camera.zoom

	var world_view_size := vp_size / cam_zoom
	var view_top_left := cam_center - world_view_size * 0.5

	# === NEW: apply velocity for parallax ===
	var vel := Vector2.ZERO

	if _player is RigidBody2D:
		vel = _player.linear_velocity
	elif _player.has_variable("velocity"):
		vel = _player.velocity

	_parallax_scroll += vel * delta

	# Update all layers
	for layer in _layers:
		_update_layer(layer, world_view_size, view_top_left)

	global_position = _start_self_pos


func _update_layer(layer: Dictionary, world_view_size: Vector2, view_top_left: Vector2) -> void:
	var base: Sprite2D = layer["base"]
	var tiles: Array = layer["tiles"]
	var parallax: Vector2 = layer["parallax"]

	# Tile size
	var tex_size := base.texture.get_size()
	var tile_size := tex_size * Vector2(abs(base.scale.x), abs(base.scale.y))

	# Parallax offset from integrated velocity
	var parallax_offset := _parallax_scroll * parallax

	# Wrap inside tile bounds
	var wrapped_offset := Vector2(
		fposmod(parallax_offset.x, tile_size.x),
		fposmod(parallax_offset.y, tile_size.y)
	)

	# --- Margin: extra tiles beyond viewport to prevent disappearing ---
	var margin_tiles = 3  # increase for safety

	var start_tile_x = int(floor((view_top_left.x - wrapped_offset.x) / tile_size.x)) - margin_tiles
	var end_tile_x   = int(ceil((view_top_left.x + world_view_size.x - wrapped_offset.x) / tile_size.x)) + margin_tiles
	var start_tile_y = int(floor((view_top_left.y - wrapped_offset.y) / tile_size.y)) - margin_tiles
	var end_tile_y   = int(ceil((view_top_left.y + world_view_size.y - wrapped_offset.y) / tile_size.y)) + margin_tiles

	var needed = (end_tile_x - start_tile_x) * (end_tile_y - start_tile_y)

	# Allocate tiles
	while tiles.size() < needed:
		var dup: Sprite2D = base.duplicate() as Sprite2D
		add_child(dup)
		dup.z_index = base.z_index
		dup.z_as_relative = base.z_as_relative
		tiles.append(dup)

	# Position tiles
	var idx := 0
	for y in range(start_tile_y, end_tile_y):
		for x in range(start_tile_x, end_tile_x):
			var tile_world_pos := Vector2(
				x * tile_size.x + wrapped_offset.x,
				y * tile_size.y + wrapped_offset.y
			)
			var local_pos := tile_world_pos - _start_self_pos
			local_pos = local_pos.round()  # avoid culling artifacts
			tiles[idx].position = local_pos
			tiles[idx].visible = true
			idx += 1

	# Hide extra tiles
	while idx < tiles.size():
		tiles[idx].visible = false
		idx += 1
