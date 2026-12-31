extends Node
## Updates a pretend game from tools/fake_site.py. Run by tools/updater.sh. The question is answered with a (pretend) gamepad.
var fails := 0
var dir := ""
var game := ""
var up: Updater
var body := PackedByteArray()
var m: Node
const A = 0
const B = 1

func check(ok: bool, what: String) -> void:
	if ok: return
	fails += 1
	print("FAIL: ", what)

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func until(f: Callable, what: String, t := 8.0) -> void:
	while t > 0.0 and not f.call():
		await wait(0.05)
		t -= 0.05
	check(f.call(), what)

func put(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()

func text(path: String) -> String: return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "-"

## What the site says from now on.
func release(version: String, name := "game.bin", o := {}) -> void:
	put(dir + "/site/files/" + name, body)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(body)
	var f := {"url": Updater.site + "files/" + name, "size": body.size(), "sha256": h.finish().hex_encode()}
	f.merge(o, true)
	put(dir + "/site/latest.json", JSON.stringify({"version": version, "files": {Updater.system(): f}}).to_utf8_buffer())

## A game that has just been started.
func fresh(can := true) -> void:
	up.state = ""          # as if somebody pulled the plug: nothing is installed on the way out
	up.queue_free()
	await up.tree_exited
	put(game, "old game".to_utf8_buffer())
	up = Updater.new()
	m.add_child(up)
	up.target = game if can else ""
	up.wait = 0.0

func tap(b: int) -> void:
	Players.fake_down = {0: [b]}
	await wait(0.1)
	Players.fake_down = {}
	await wait(0.1)

func menu_text() -> String: return m.screens.menu.update_line() if m.screens.menu.entries.has("update") else ""

func rules() -> void:
	for q in [["0.48", "0.47", true], ["0.47", "0.47", false], ["0.9", "0.48", false], ["1.0", "0.99", true], ["0.48.1", "0.48", true], ["0.48", "0.48.0", false], ["0.100", "0.99", true]]: check(Updater.newer(q[0], q[1]) == q[2], "newer %s %s" % [q[0], q[1]])
	check(Updater.own_file("Linux", "/tmp/.mount_a/x", "/home/m/g.AppImage", "/tmp/.mount_a") == "/home/m/g.AppImage", "an AppImage knows its file")
	check(Updater.own_file("Linux", "/home/m/build/x", "/home/m/other.AppImage", "/tmp/.mount_a") == "", "never the file of the program that started us")
	check(Updater.own_file("Linux", "/tmp/.mount_ab/x", "/home/m/other.AppImage", "/tmp/.mount_a") == "", "nor of one with a similar folder")
	check(Updater.own_file("Linux", "/home/m/x", "", "") == "" and Updater.own_file("macOS", "/a", "/b", "/") == "", "a plain copy and a Mac: by hand")
	check(Updater.own_file("Windows", "C:/g.exe", "", "") == "C:/g.exe", "Windows: the exe")
	var good := {"url": Updater.site + "files/a.exe", "size": 5, "sha256": "a".repeat(64)}
	check(Updater.read(JSON.stringify({"version": "0.49", "files": {"windows": good}}), "windows").get("size") == 5, "a good answer")
	for bad in [{"url": "https://evil.example/files/a.exe"}, {"url": Updater.site + "files/../a"}, {"url": 5}, {"size": 0}, {"size": "5"}, {"size": 3e9}, {"sha256": "a"}, {"sha256": null}]:
		var f := good.duplicate()
		f.merge(bad, true)
		check(Updater.read(JSON.stringify({"version": "0.49", "files": {"windows": f}}), "windows").is_empty(), "refused: " + str(bad))
	for t in ["", "<html>", "[]", "{}", "{\"version\":\"0.49\",\"files\":[]}", JSON.stringify({"version": "9; rm", "files": {"windows": good}}), JSON.stringify({"version": "0.49", "files": {"mac": good}})]: check(Updater.read(t, "windows").is_empty(), "refused: " + t)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[1]
	game = dir + "/game/My Game.AppImage"
	Updater.site = "http://127.0.0.1:%s/" % a[0]
	Updater.on = true
	Opt.save = true          # the folder is a temporary one
	body.resize(3000000)
	body.fill(65)
	rules()
	Players.fake = [0]
	m = load("res://main.tscn").instantiate()
	add_child(m)
	up = Updater.me
	await fresh()
	await wait(1.6)
	check(up.state == "" and m.state == "menu" and menu_text() == "", "no answer from the site: nothing shows")
	release(Updater.mine())
	await fresh()
	await wait(0.6)
	check(up.state == "", "the same version is no news")
	release("99.1")
	Opt.values.updates = false
	await fresh()
	await wait(0.6)
	check(up.state == "", "switched off in EXTRAS: the site is not asked")
	Opt.values.updates = true
	# found during a race: not a word until the menu
	m.chooser = "pad0"
	m.enter_lobby("racers")
	for j in m.lobby.joined: j.ready = true
	await wait(0.4)
	check(m.state == "play", "a race runs")
	up.wait = 0.0
	await until(func(): return up.state == "offer", "found while racing")
	await wait(2.0)
	check(m.state == "play" and not up.asked, "never asks during a race")
	m.pause(true)
	await wait(1.4)
	check(m.state == "play" and m.paused and not up.asked, "nor in the pause")
	m.pause(false)
	m._on_finished([0, 1, 2, 3])
	await wait(1.4)
	check(m.state == "result" and not up.asked, "nor over the result")
	m.enter_setup("racers")
	await wait(1.4)
	check(m.state == "setup" and not up.asked, "nor before the next race")
	m.to_menu()
	Players.fake_down = {0: [JOY_BUTTON_DPAD_DOWN]}
	await wait(1.6)
	check(m.state == "menu", "not while somebody is choosing")
	Players.fake_down = {}
	await until(func(): return m.state == "update", "the menu asks")
	await tap(A)
	check(m.state == "update" and up.state == "offer", "a button hammered through is no answer")
	await wait(0.7)
	await tap(B)
	check(m.state == "menu" and Opt.no_update == "99.1" and menu_text() == "UPDATE", "B: not now, the line stays")
	check("not_now=\"99.1\"" in text("user://extras.cfg"), "and it is remembered")
	await fresh()
	await wait(2.0)
	check(m.state == "menu" and up.state == "offer" and menu_text() == "UPDATE", "does not ask again after a new start")
	m.screens.menu.sel = m.screens.menu.entries.size() - 1
	Opt.values.updates = false
	await wait(0.1)
	check(menu_text() == "" and m.screens.menu.entries[m.screens.menu.sel] == "quit", "switched off: the line goes, the choice stays")
	Opt.values.updates = true
	await wait(0.1)
	check(m.screens.menu.entries[m.screens.menu.sel] == "quit", "and back")
	await tap(JOY_BUTTON_DPAD_LEFT)
	check(m.screens.menu.entries[m.screens.menu.sel] == "update", "the line can be reached")
	await tap(A)
	await wait(0.7)
	await tap(JOY_BUTTON_DPAD_DOWN)
	check(m.screens.update.sel == 1, "down: the second button")
	await tap(JOY_BUTTON_DPAD_UP)
	await tap(A)
	await until(func(): return up.state == "ready", "fetched, is " + up.state)
	check(m.state == "menu" and text(game) == "old game" and menu_text() == "RESTART TO UPDATE", "nothing is replaced before the restart")
	await fresh()
	await until(func(): return up.state == "ready", "fetched last time, still there", 3.0)
	var ran := []
	up.launch = func(f): ran.append(f); return true
	up.quit = func(): ran.append("quit")
	await wait(0.1)
	m.screens.menu.sel = m.screens.menu.entries.find("update")
	await tap(A)
	await wait(0.7)
	await tap(A)
	check(ran == [game, "quit"] and FileAccess.get_file_as_bytes(game) == body and text(game + ".old") == "old game", "swapped, the old one is kept")
	check(FileAccess.get_unix_permissions(game) == 493, "and may be started")
	up.ran = 10.0
	await wait(0.2)
	check(not FileAccess.file_exists(game + ".old"), "the old one goes when the new one runs")
	# quitting installs it, but only what is whole and was asked for
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	up._exit_tree()
	check(text(game) == "old game", "quit without a yes: nothing changes")
	await up.start()
	up._exit_tree()
	check(FileAccess.get_file_as_bytes(game) == body and text(game + ".old") == "old game" and FileAccess.get_unix_permissions(game) == 493, "quit with a fetched one: it is in place")
	up._exit_tree()
	check(FileAccess.get_file_as_bytes(game) == body, "and only once")
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	await up.start()
	DirAccess.remove_absolute(game + ".old")
	DirAccess.make_dir_absolute(game + ".old")
	put(game + ".old/x", body)
	up._exit_tree()
	check(text(game) == "old game" and FileAccess.file_exists(game + ".new"), "it cannot be put in place: the old one stays, the new one waits")
	DirAccess.remove_absolute(game + ".old/x")
	DirAccess.remove_absolute(game + ".old")
	DirAccess.remove_absolute(game + ".new")
	# it does not start: the old one comes back
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	await up.start()
	up.launch = func(_f): return false
	up.quit = func(): check(false, "must not quit")
	up.restart()
	check(up.state == "failed" and text(game) == "old game" and DirAccess.get_files_at(dir + "/game").size() == 1, "a new one that does not start is taken back")
	# damaged, wrong length, gone, stuck
	Updater.stall = 1.0
	for q in [["wrong sum", "game.bin", {"sha256": "b".repeat(64)}], ["too long", "game.bin", {"size": 2999999}], ["too short", "game.bin", {"size": 3000001}], ["missing", "game.bin", {"url": Updater.site + "files/none"}], ["stuck", "stall.bin", {}]]:
		release("99.1", q[1], q[2])
		await fresh()
		await until(func(): return up.state == "offer", q[0] + ": offer")
		up.start()
		await until(func(): return up.state == "failed", q[0] + ": failed, is " + up.state)
		check(text(game) == "old game" and DirAccess.get_files_at(dir + "/game").size() == 1, q[0] + ": the game is untouched, nothing is left behind")
	release("99.2")
	up.start()
	await until(func(): return up.state == "ready" and up.news.version == "99.2", "try again takes the newest")
	DirAccess.remove_absolute(game + ".new")
	# a copy that cannot replace itself
	await fresh(false)
	m.go("menu")
	await until(func(): return m.state == "update", "asks for the next version")
	check(m.screens.update.page()[2][0][0] == "OPEN THE DOWNLOAD PAGE", "by hand")
	up.start()
	check(up.state == "offer", "and never tries to")
	# the last word has tools/updater.sh: this program really quits now
	await fresh()
	await until(func(): return up.state == "offer", "offer")
	await up.start()
	check(up.state == "ready" and text(game) == "old game", "ready to quit")
	print("updater ok" if fails == 0 else "updater FAILED: %d" % fails)
	print("all done")
	get_tree().quit()
