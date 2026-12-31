extends RaceAddon
## The end of a round: slow motion and cinema bars, a flash, and a photo of the winner that slides in.
const SLOW = 1.1              # seconds of slow motion
var who := 0
var slow_t := 0.0
var t := 0.0                  # since the flash
var pic: ImageTexture = null

## This one has just won the round.
func take(winner: int) -> void:
	who = winner
	pic = null
	if Opt.on("photo"): slow_t = SLOW

func busy() -> bool:
	return slow_t > 0.0

## How much time passes in the race while dt passes for us. Once per tick.
func slow(dt: float) -> float:
	t += dt
	if slow_t <= 0.0: return dt
	if slow_t > 0.2 and slow_t - dt <= 0.2: _shoot()   # before the flash and the banner
	slow_t -= dt
	if slow_t <= 0.0:
		t = 0.0
		Sfx.play("pick", -4, 0.7)
	return dt * 0.22

func _shoot() -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty(): return
	var f := img.get_width() / 1920.0   # the window may be smaller than the game
	var at: Vector2 = (race.racers[who].car.position - race.cam.position) * race.cam.zoom.x + Race.HALF
	var c := Vector2(clampf(at.x, 360, 1560), clampf(at.y, 370, 810))
	img = img.get_region(Rect2i(Rect2((c - Vector2(360, 270)) * f, Vector2(720, 540) * f)))
	pic = ImageTexture.create_from_image(img)

func overlay(ci: CanvasItem) -> void:
	if race.state != "over": return
	if busy():   # cinema bars
		var h := 90.0 * minf((SLOW - slow_t) / 0.2, 1.0)
		ci.draw_rect(Rect2(0, 0, 1920, h + 14.0), Color(0.04, 0.03, 0.07))
		ci.draw_rect(Rect2(0, 1080 - h, 1920, h), Color(0.04, 0.03, 0.07))
		return
	if t < 0.25: ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 1, 0.8 * (1.0 - t / 0.25)))
	if pic == null: return
	var k := ease(clampf(t / 0.35, 0.0, 1.0), 0.3)
	ci.draw_set_transform(Vector2(1560, lerpf(1500, 760, k)), lerpf(0.5, 0.07, k))
	ci.draw_rect(Rect2(-242, -202, 500, 440), Color(0, 0, 0, 0.3))
	ci.draw_rect(Rect2(-250, -214, 500, 440), Color("fbf7ec"))
	ci.draw_texture_rect(pic, Rect2(-228, -192, 456, 342), false)
	ci.draw_string(ThemeDB.fallback_font, Vector2(-228, 204), "%s, round %d" % [Players.NAMES[who], race.round_no], HORIZONTAL_ALIGNMENT_CENTER, 456, 38, Color("3a3040"))
	ci.draw_set_transform(Vector2.ZERO)
