extends MenuScreen
## The rules of the picked game, see Opt.SETUP.
var row := 0                # main.enter_setup() starts at the first question, back from the cars it stays

func step(_dt: float) -> void:
	if main.t < 0.2: return
	var qs: Array = Opt.SETUP[main.pending]
	for dev in main.devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0:
			row = posmod(row + int(s.ny_just), qs.size())
			Sfx.play("bump", -8)
		elif s.nx_just != 0:
			Opt.set_pick(main.pending, qs[row], int(s.nx_just))
			Sfx.play("pick", -4)
		if s.back_just:
			main.go(main.picked_in())
			return
		if s.action_just:
			Sfx.play("pick")
			main.enter_lobby(main.pending)
			return

func draw(ci: Node2D) -> void:
	art.ground(ci)
	var id: String = main.pending
	art.blocks(ci, Vector2(960, 80), {"gp": "GRAND PRIX", "mix": "MIX"}.get(id, art.NAMES.get(id, id)), 92.0, main.t)
	if main.screens.race.has(id): main.screens.race.picture(ci, id, Vector2(480, 500), 0.8, false)
	else: art.photo(ci, id, Vector2(480, 500), 0, true, main.t, 1.5)
	var qs: Array = Opt.SETUP[id]
	var h := 165.0
	var y := 500.0 - qs.size() * h * 0.5
	for k in qs.size():
		var on: bool = k == row
		var r := Rect2(930, y + k * h, 890, h - 22).grow(6 if on else 0)
		art.sheet(ci, r, art.PINK if on else art.PAPER, Color.WHITE if on else art.INK, 5)
		var col := Color.WHITE if on else art.INK
		var at: int = Opt.pick(id, qs[k])
		art.ink(ci, r.get_center() + Vector2(0, -44), qs[k][1], 28, Color(col, 0.8))
		art.ink(ci, r.get_center() + Vector2(0, 4), qs[k][2][at], art.fit(qs[k][2][at], 48, 720), col)
		for q in qs[k][2].size():   # how many answers there are, and which one this is
			ci.draw_circle(r.get_center() + Vector2((q - (qs[k][2].size() - 1) * 0.5) * 26, 50), 7.0 if q == at else 4.5, col if q == at else Color(col, 0.4))
		if on: art.side_arrows(ci, r, main.t, 22.0)
	if id == "racers" and Opt.answers(id).get("night", 0) == 1 and _why_not() != "": art.tape(ci, Vector2(960, 905), _why_not(), 34, Color("ffe66b"))
	Hint.row(ci, Vector2(960, 985), [["ok", "on to the cars"], ["ud", "question"], ["lr", "answer"], ["back", "back"]], main.hint_dev(), 34)

## NIGHT was chosen, but it will not get dark.
func _why_not() -> String:
	return RacePlan.never_dark(main.screens.race.track_sel - 1)
