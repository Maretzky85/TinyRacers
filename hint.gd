class_name Hint
## Pictures of buttons, so that nobody has to know what "A" is on which controller. They follow the buttons each pad has
## on the CONTROLLERS screen. The four face buttons are shown by place: makers print different letters on them.
const DARK = Color("2a2350")
const LIT = {"ok": Color("35c46a"), "alt": Color("35c46a"), "back": Color("ff4d5e"), "start": Color("ffc928")}
const FACE = {0: Vector2(0, 1), 1: Vector2(1, 0), 2: Vector2(-1, 0), 3: Vector2(0, -1)}
const SHORT = {4: "SELECT", 6: "START", 7: "L3", 8: "R3", 9: "L", 10: "R", 104: "LT", 105: "RT"}
const CAPS = {"kb1": {"ok": "ENTER", "alt": "ENTER", "back": "BACKSPACE", "start": "ESC", "move": "", "ud": "", "lr": ""},
	"kb2": {"ok": "SPACE", "alt": "SPACE", "back": "Q", "start": "ESC", "move": "WASD", "ud": "W S", "lr": "A D"}}

## Whose buttons to show when several may press: whoever pressed last, else the first pad.
static func who(devs: Array) -> String:
	if devs.has(Players.last): return Players.last
	for d: String in devs:
		if d.begins_with("pad"): return d
	return devs[0] if not devs.is_empty() else "kb1"

static func _button(dev: String, what: String) -> int:
	return int(Players.keys.get(dev, Players.KEYS)[what])

static func _word(dev: String, what: String) -> String:
	if not dev.begins_with("pad"): return CAPS.get(dev, CAPS.kb1)[what]
	return "" if what in ["move", "ud", "lr"] else SHORT.get(_button(dev, what), "")

static func _wide(s: String, size: float) -> float:
	return ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x

static func width(dev: String, what: String, s: float) -> float:
	var w := _word(dev, what)
	return s if w == "" else maxf(s, _wide(w, s * 0.44) + s * 0.6)

static func _write(ci: CanvasItem, p: Vector2, s: String, size: float, col: Color) -> void:
	var f := ThemeDB.fallback_font
	var q := p + Vector2(_wide(s, size) * -0.5, size * 0.36)
	ci.draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), maxi(1, int(size / 14.0)), col)
	ci.draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), col)

static func _arrows(ci: CanvasItem, p: Vector2, what: String, r: float, col: Color) -> void:
	for d: Vector2 in {"ud": [Vector2.UP, Vector2.DOWN], "lr": [Vector2.LEFT, Vector2.RIGHT]}.get(what, [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]):
		var o := d.orthogonal() * r * 0.32
		ci.draw_colored_polygon(PackedVector2Array([p + d * r * 0.86, p + d * r * 0.42 + o, p + d * r * 0.42 - o]), col)

## One button of this device, s high, middle at p. down: it is being pressed.
static func draw(ci: CanvasItem, p: Vector2, dev: String, what: String, s: float, down := false) -> void:
	var w := _word(dev, what)
	if w != "" or not dev.begins_with("pad"):   # a key, or a button with a name
		var r := Rect2(p - Vector2(width(dev, what, s), s * 0.86) * 0.5, Vector2(width(dev, what, s), s * 0.86))
		CarModels.box(ci, Rect2(r.position + Vector2(0, s * 0.08), r.size), Color("8d93b0"), int(s * 0.2))
		CarModels.box(ci, r, LIT.get(what, Color.WHITE) if down else Color.WHITE, int(s * 0.2))
		if w == "": _arrows(ci, p, what, s * 0.46, DARK)
		else: _write(ci, p, w, s * 0.44, DARK)
		return
	if what in ["move", "ud", "lr"]:   # the stick
		ci.draw_circle(p, s * 0.5, Color.WHITE)
		ci.draw_circle(p, s * 0.46, DARK)
		_arrows(ci, p, what, s * 0.44, Color.WHITE)
		ci.draw_circle(p, s * 0.13, Color("8d93b0"))
		return
	diamond(ci, p, s, {_button(dev, what): LIT.get(what, Color("ffc928"))}, [_button(dev, what)] if down else [])

## The four face buttons; lit: {button: colour}, the others are grey.
static func diamond(ci: CanvasItem, p: Vector2, s: float, lit: Dictionary, down := []) -> void:
	ci.draw_circle(p, s * 0.56, Color.WHITE)
	ci.draw_circle(p, s * 0.52, DARK)
	for b in FACE:
		var q: Vector2 = p + FACE[b] * s * 0.3
		if lit.has(b):
			ci.draw_circle(q, s * 0.215, Color.WHITE)
			ci.draw_circle(q, s * (0.215 if down.has(b) else 0.175), lit[b])
		else: ci.draw_circle(q, s * 0.12, Color("7d79a8"))

## items: [[what, text], ...] side by side, middle at mid. Returns nothing; with paper = true on a dark strip.
static func row(ci: CanvasItem, mid: Vector2, items: Array, dev: String, size: float, strip := true, col := Color.WHITE) -> void:
	var g := size * 1.55
	var gap := size * 1.3
	var total := -gap
	for q in items: total += width(dev, q[0], g) + size * 0.4 + _wide(q[1], size) + gap
	if strip: CarModels.box(ci, Rect2(mid - Vector2(total * 0.5 + size, size * 1.1), Vector2(total + size * 2.0, size * 2.2)), DARK, int(size * 0.5))
	var x := mid.x - total * 0.5
	for q in items:
		var w := width(dev, q[0], g)
		draw(ci, Vector2(x + w * 0.5, mid.y), dev, q[0], g)
		x += w + size * 0.4
		var t := _wide(q[1], size)
		_write(ci, Vector2(x + t * 0.5, mid.y), q[1], size, col)
		x += t + gap
