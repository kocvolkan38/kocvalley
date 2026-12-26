extends Node
## True 2:1 Diamond Isometric projection & easing math (easings.net / redblobgames.com)
## All gameplay simulation, physics, tilemaps, collisions, and portals stay in logical
## grid coordinates (wx = tx * T, wy = ty * T). Every visual element, camera position,
## and pointer click converts cleanly through Iso.

const T: float = 32.0
const ISO_W: float = 64.0
const ISO_H: float = 32.0
const HALF_W: float = 32.0
const HALF_H: float = 16.0

## Convert logical world pixel coordinates (wx, wy) to 2:1 isometric screen coordinates.
func world_to_iso(wx: float, wy: float) -> Vector2:
	var gx: float = wx / T
	var gy: float = wy / T
	return Vector2((gx - gy) * HALF_W, (gx + gy) * HALF_H)

func vec_to_iso(wpos: Vector2) -> Vector2:
	return world_to_iso(wpos.x, wpos.y)

## Convert tile grid coordinates (gx, gy) directly to isometric screen coordinates.
func grid_to_iso(gx: float, gy: float) -> Vector2:
	return Vector2((gx - gy) * HALF_W, (gx + gy) * HALF_H)

## Exact inverse: convert isometric screen coordinates back to logical world pixels (wx, wy).
func iso_to_world(ix: float, iy: float) -> Vector2:
	var gx: float = (ix / HALF_W + iy / HALF_H) * 0.5
	var gy: float = (iy / HALF_H - ix / HALF_W) * 0.5
	return Vector2(gx * T, gy * T)

func iso_vec_to_world(ipos: Vector2) -> Vector2:
	return iso_to_world(ipos.x, ipos.y)

## Convert screen-space directional input (WASD / joystick) to logical grid-space direction
## so pressing Right moves right on screen (+ix), Up moves up on screen (-iy), etc.
func screen_dir_to_world_dir(sdir: Vector2) -> Vector2:
	if sdir.length_squared() < 0.0001:
		return Vector2.ZERO
	# Inverse of Jacobian: d(ix) = (dgx - dgy)*HALF_W, d(iy) = (dgx + dgy)*HALF_H
	var dgx: float = sdir.x / HALF_W + sdir.y / HALF_H
	var dgy: float = sdir.y / HALF_H - sdir.x / HALF_W
	return Vector2(dgx, dgy).normalized()

## Convert a logical world direction vector to isometric screen direction.
func world_dir_to_iso_dir(wdir: Vector2) -> Vector2:
	if wdir.length_squared() < 0.0001:
		return Vector2.ZERO
	var ix: float = (wdir.x - wdir.y) * HALF_W
	var iy: float = (wdir.x + wdir.y) * HALF_H
	return Vector2(ix, iy).normalized()

## Isometric depth key (larger = closer to camera = drawn later).
func depth_of(wx: float, wy: float) -> float:
	return (wx + wy) * 0.5

## Exact 4 corners of a single 2:1 isometric tile diamond (Top, Right, Bottom, Left).
func tile_diamond(tx: int, ty: int, pad: float = 0.5) -> PackedVector2Array:
	var top: Vector2 = grid_to_iso(float(tx), float(ty))
	var right: Vector2 = grid_to_iso(float(tx + 1), float(ty))
	var bottom: Vector2 = grid_to_iso(float(tx + 1), float(ty + 1))
	var left: Vector2 = grid_to_iso(float(tx), float(ty + 1))
	if pad > 0.0:
		var c: Vector2 = (top + bottom) * 0.5
		top += (top - c).normalized() * pad
		right += (right - c).normalized() * pad
		bottom += (bottom - c).normalized() * pad
		left += (left - c).normalized() * pad
	return PackedVector2Array([top, right, bottom, left])

## Exact 4 corners of an arbitrary logical-world rectangle projected into isometric space.
## Order: Top (x,y), Right (x+w,y), Bottom (x+w,y+h), Left (x,y+h).
func rect_diamond(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		world_to_iso(x, y),
		world_to_iso(x + w, y),
		world_to_iso(x + w, y + h),
		world_to_iso(x, y + h),
	])

## Bounding box in isometric screen space for a scene of (cols x rows) tiles.
func scene_iso_bounds(cols: int, rows: int) -> Rect2:
	var p_top: Vector2 = grid_to_iso(0.0, 0.0)
	var p_right: Vector2 = grid_to_iso(float(cols), 0.0)
	var p_bottom: Vector2 = grid_to_iso(float(cols), float(rows))
	var p_left: Vector2 = grid_to_iso(0.0, float(rows))
	var min_x: float = p_left.x
	var max_x: float = p_right.x
	var min_y: float = p_top.y
	var max_y: float = p_bottom.y
	return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)

## Easing curves (easings.net) for smooth animations & UI juice
func ease_out_cubic(t: float) -> float:
	var u: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u

func ease_in_out_sine(t: float) -> float:
	return -(cos(PI * clampf(t, 0.0, 1.0)) - 1.0) * 0.5

func ease_out_back(t: float) -> float:
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	var x: float = clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + c3 * x * x * x + c1 * x * x

## Realistic flat undercarriage neon light spilling onto the asphalt under a rotated car chassis!
## Matches real-world tubular underglow: crisp white-hot linear edge right beneath side skirts & bumpers
## with smoothly feathered flat isometric light bleed on the road.
func draw_flat_underglow(ci: CanvasItem, wpos: Vector2, angle: float, neon_col: Color, half_len: float, half_wid: float, is_night: bool) -> void:
	var fwd := Vector2.RIGHT.rotated(angle)
	var right := Vector2(-fwd.y, fwd.x)
	var strength: float = 1.0 if is_night else 0.42

	# 4 smoothly feathered flat isometric ground bleed polygons hugging the rotated chassis!
	var layers := [
		[1.48, 1.92, 0.09 * strength],
		[1.30, 1.58, 0.18 * strength],
		[1.16, 1.32, 0.32 * strength],
		[1.05, 1.14, 0.52 * strength],
	]
	for ly in layers:
		var L: float = half_len * float(ly[0])
		var W: float = half_wid * float(ly[1])
		var poly := PackedVector2Array([
			vec_to_iso(wpos + (-fwd * L - right * W)),
			vec_to_iso(wpos + ( fwd * L - right * W)),
			vec_to_iso(wpos + ( fwd * L + right * W)),
			vec_to_iso(wpos + (-fwd * L + right * W)),
		])
		var c := neon_col
		c.a = float(ly[2])
		ci.draw_colored_polygon(poly, c)

	# Straight glowing neon tube core hugging the chassis skirt & bumper perimeter flat on asphalt!
	var c0: Vector2 = vec_to_iso(wpos + (-fwd * (half_len * 0.96) - right * (half_wid * 1.04)))
	var c1: Vector2 = vec_to_iso(wpos + ( fwd * (half_len * 0.96) - right * (half_wid * 1.04)))
	var c2: Vector2 = vec_to_iso(wpos + ( fwd * (half_len * 0.96) + right * (half_wid * 1.04)))
	var c3: Vector2 = vec_to_iso(wpos + (-fwd * (half_len * 0.96) + right * (half_wid * 1.04)))
	var loop := PackedVector2Array([c0, c1, c2, c3, c0])
	var tube_outer := neon_col.lightened(0.45); tube_outer.a = 0.80 * strength
	var tube_core := neon_col.lightened(0.84); tube_core.a = 0.94 * strength
	ci.draw_polyline(loop, tube_outer, 4.2)
	ci.draw_polyline(loop, tube_core, 1.7)
