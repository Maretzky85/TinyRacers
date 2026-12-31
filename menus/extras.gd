extends MenuScreen
## Switches for everything in Opt.DEFS, in the columns of Opt.GROUPS.
var col := 0
var row := 0

func _id() -> String: return Opt.GROUPS[col][1][row]

func step(_dt: float) -> void:
	if main.t < 0.2: return
	for dev in main.devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0: row = posmod(row + int(s.ny_just), Opt.GROUPS[col][1].size())
		elif s.nx_just != 0:
			col = posmod(col + int(s.nx_just), Opt.GROUPS.size())
			row = mini(row, Opt.GROUPS[col][1].size() - 1)
		if s.ny_just != 0 or s.nx_just != 0: Sfx.play("bump", -8)
		if s.action_just:
			Opt.toggle(_id())
			Sfx.play("pick")
		if s.back_just:
			main.go("menu")
			return

func draw(ci: Node2D) -> void:
	art.ground(ci)
	art.blocks(ci, Vector2(960, 72), "EXTRAS", 84.0, main.t)
	for g in Opt.GROUPS.size():
		var r := Rect2(40 + g * 464, 145, 448, 730)
		art.sheet(ci, r, art.PAPER, art.INK, 4)
		art.ink(ci, r.position + Vector2(224, 40), Opt.GROUPS[g][0], 32, art.PINK)
		for k in Opt.GROUPS[g][1].size():
			var d: Array = Opt.def(Opt.GROUPS[g][1][k])
			var here: bool = g == col and k == row
			var b := Rect2(r.position + Vector2(10, 74 + k * 71), Vector2(428, 65))
			var c := art.line(ci, b, here)
			var on: bool = Opt.on(d[0])
			art.ink(ci, Vector2(b.position.x + 166, b.get_center().y), d[1], art.fit(d[1], 28, 300), c if on or here else Color(art.INK, 0.45))
			var s := Rect2(b.end.x - 98, b.get_center().y - 21, 82, 42)
			art.box(ci, s, Color("35c46a") if on else Color("b9bfd0"), 21, 3, Color.WHITE)
			ci.draw_circle(Vector2(s.end.x - 21 if on else s.position.x + 21, s.get_center().y), 15.0, Color.WHITE)
	var id: String = _id()
	art.tape(ci, Vector2(960, 925), Opt.def(id)[2], 34, Color("ffe66b"))
	Hint.row(ci, Vector2(960, 1015), [["move", "choose"], ["ok", "on or off"], ["back", "back"]], main.hint_dev(), 32)
