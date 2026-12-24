extends Node2D
## The table never changes, but it is thousands of shapes. This keeps it in a world of its own and paints it piece by
## piece into textures; the race only shows those. Night and lamps fall on the pieces like on anything else.
const SIZE = 1024.0           # world pixels per piece
const POOL = 24               # textures kept
const EDGE = 2.0              # overlap, so no seams show
var still: Node2D             # the live drawing, moved into `table`
var race
var table: SubViewport
var res := 1.0                # texture pixels per world pixel
var made := {}                # Vector2i: {vp, used}
var tick := 0

func setup() -> void:
	# Larger than needed: the renderer has no smoothing for 2D, so this is what makes edges soft.
	res = clampf(get_window().size.y / 1080.0 * (1.0 if Opt.on("light") else 1.5), 0.5, 2.0)
	table = SubViewport.new()
	table.size = Vector2i(2, 2)
	table.disable_3d = true
	table.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(table)
	still.reparent(table, false)

func _process(_dt: float) -> void:
	if table == null: return
	tick += 1
	var v: Rect2 = race._view().grow(40.0)
	var next = null            # one piece ahead of time per frame
	var best := INF
	var wide := v.grow(400.0)
	for y in range(floori(wide.position.y / SIZE), floori(wide.end.y / SIZE) + 1):
		for x in range(floori(wide.position.x / SIZE), floori(wide.end.x / SIZE) + 1):
			var k := Vector2i(x, y)
			if made.has(k):
				made[k].used = tick
				continue
			var box := Rect2(Vector2(k) * SIZE, Vector2(SIZE, SIZE))
			if v.intersects(box): _make(k)   # needed now; painted before this frame is shown
			else:
				var d := box.get_center().distance_squared_to(v.get_center())
				if d < best:
					best = d
					next = k
	if next != null: _make(next)
	queue_redraw()

func _make(k: Vector2i) -> void:
	var vp: SubViewport
	if made.size() < POOL:
		vp = SubViewport.new()
		vp.size = Vector2i(Vector2.ONE * ceilf((SIZE + EDGE * 2.0) * res))
		vp.disable_3d = true
		vp.gui_disable_input = true
		vp.world_2d = table.world_2d
		add_child(vp)
	else:
		var old = null
		for q in made:
			if old == null or made[q].used < made[old].used: old = q
		vp = made[old].vp
		made.erase(old)
	vp.canvas_transform = Transform2D(0.0, Vector2.ONE * res, 0.0, (Vector2.ONE * EDGE - Vector2(k) * SIZE) * res)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	made[k] = {"vp": vp, "used": tick}

func _draw() -> void:
	var v: Rect2 = race._view().grow(40.0)
	for k in made:
		var box := Rect2(Vector2(k) * SIZE, Vector2(SIZE, SIZE))
		if v.intersects(box): draw_texture_rect_region(made[k].vp.get_texture(), box, Rect2(Vector2.ONE * EDGE * res, Vector2.ONE * SIZE * res))
