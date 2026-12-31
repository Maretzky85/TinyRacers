extends MenuScreen
## Is there a newer version, and what to do about it? See updater.gd.
var sel := 0

func open() -> void:
	Updater.me.asked = true
	sel = 0

## [title, lines, [[button, what it does]]]; the last button is also what B does.
func page() -> Array:
	var u := Updater.me
	var site := ["OPEN THE DOWNLOAD PAGE", func(): OS.shell_open(Updater.site)]
	var have := "You have %s. Your tracks, wins and settings stay." % Updater.mine()
	match u.state:
		"ready": return ["RESTART TO UPDATE?", ["Version %s is here. It is also installed when you quit the game." % u.news.version, have], [["RESTART NOW", u.restart], ["WHEN I QUIT", Callable()]]]
		"failed": return ["THE UPDATE FAILED", ["This version still works.", "No internet, or no room on the disk?"], [["TRY AGAIN", u.start] if u.can_swap() else site, site, ["NOT NOW", Callable()]]]
	if u.can_swap(): return ["VERSION %s IS OUT" % u.news.get("version", ""), [have, "It is fetched while you play."], [["UPDATE  (%d MB)" % u.megabytes(), u.start], ["NOT NOW", u.not_now]]]
	return ["VERSION %s IS OUT" % u.news.get("version", ""), [have, "This copy cannot replace itself: fetch the new one from the download page."], [site, ["NOT NOW", u.not_now]]]

func step(_dt: float) -> void:
	if main.t < 0.6: return   # a button meant for the menu is no answer
	var b: Array = page()[2]
	for dev in main.devs():
		var s := Players.get_state(dev)
		if s.ny_just != 0:
			sel = posmod(sel + int(s.ny_just), b.size())
			Sfx.play("bump", -8)
		if s.action_just or s.back_just:
			Sfx.play("pick")
			var what: Callable = b[sel if s.action_just else b.size() - 1][1]
			main.go("menu")
			if what.is_valid(): what.call()
			return

func draw(ci: Node2D) -> void:
	art.ground(ci)
	var p: Array = page()
	art.blocks(ci, Vector2(960, 80), "TINY RACERS", 84.0, main.t)
	art.sheet(ci, Rect2(250, 170, 1420, 750), art.PAPER, art.INK, 5)
	art.ink(ci, Vector2(960, 255), p[0], art.fit(p[0], 72, 1300), art.PINK)
	for k in p[1].size(): art.ink(ci, Vector2(960, 350 + k * 58), p[1][k], art.fit(p[1][k], 36, 1340))
	for k in p[2].size():
		var on: bool = k == sel
		var r := Rect2(520, 480 + k * 135, 880, 112).grow(6 if on else 0)
		art.sheet(ci, r, art.PINK if on else Color("e4e9f5"), Color.WHITE if on else art.INK, 4)
		art.ink(ci, r.get_center(), p[2][k][0], 46, Color.WHITE if on else art.INK)
	Hint.row(ci, Vector2(960, 990), [["ud", "choose"], ["ok", "OK"], ["back", str(p[2][-1][0]).to_lower()]], main.hint_dev(), 34)
