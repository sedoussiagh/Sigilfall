class_name BoardProjection
extends RefCounted
## Turns tile coordinates into pixels and back. Isometric or seen from above: only the axes change.
## A tile (x, y) covers x..x+1 and y..y+1, so its center is at +0.5.

const CENTER: Vector2 = Vector2(0.5, 0.5)
## Height / width of an isometric tile: a camera at about 45 degrees (docs/05 section 3).
const ISO_RATIO: float = 0.66
## Room above the board for volumes, in tile widths.
const HEADROOM: float = 0.9

var isometric: bool
var map_size: Vector2i
## Pixel length of a tile edge, seen flat. Sizes of volumes and texts derive from it.
var unit: float
var _to_pixels: Transform2D


func _init(size_in_tiles: Vector2i, area: Vector2, is_isometric: bool) -> void:
	isometric = is_isometric
	map_size = size_in_tiles
	if isometric:
		var diagonal: float = map_size.x + map_size.y
		var half: float = floorf(minf(area.x / diagonal, area.y / (diagonal * ISO_RATIO + HEADROOM * 2.0)))
		var x_axis: Vector2 = Vector2(half, half * ISO_RATIO)
		var y_axis: Vector2 = Vector2(-half, half * ISO_RATIO)
		unit = half * sqrt(2.0)
		var board_size: Vector2 = Vector2(diagonal * half, diagonal * half * ISO_RATIO)
		var corner: Vector2 = (area - board_size) * 0.5 + Vector2(map_size.y * half, HEADROOM * half * 0.5)
		_to_pixels = Transform2D(x_axis, y_axis, corner.floor())
	else:
		unit = floorf(minf(area.x / map_size.x, area.y / map_size.y))
		var origin: Vector2 = ((area - Vector2(map_size) * unit) * 0.5).floor()
		_to_pixels = Transform2D(Vector2(unit, 0), Vector2(0, unit), origin)


## Pixel of any point given in tile coordinates.
func point(at: Vector2) -> Vector2:
	return _to_pixels * at


func center_of(tile: Vector2) -> Vector2:
	return point(tile + CENTER)


func tile_at(pixel: Vector2) -> Vector2i:
	return Vector2i((_to_pixels.affine_inverse() * pixel).floor())


## Upwards on the screen. Volumes are flat when seen from above.
func up(height: float) -> Vector2:
	return Vector2(0, -height * unit) if isometric else Vector2.ZERO


## Outline of a tile, shrunk by `margin` (in tiles) on every side.
func tile_outline(tile: Vector2i, margin: float) -> PackedVector2Array:
	return square(Vector2(tile) + CENTER, 0.5 - margin)


## Square lying on the ground.
func square(center: Vector2, half: float) -> PackedVector2Array:
	return [
		point(center + Vector2(-half, -half)), point(center + Vector2(half, -half)),
		point(center + Vector2(half, half)), point(center + Vector2(-half, half))]


## Circle lying on the ground.
func circle(center: Vector2, radius: float, points: int = 28) -> PackedVector2Array:
	var outline: PackedVector2Array = []
	for i: int in points:
		outline.append(point(center + Vector2.from_angle(TAU * i / points) * radius))
	return outline
