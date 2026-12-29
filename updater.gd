class_name Updater
extends Node
## Is there a newer version on the site? Fetches it while the game goes on, and puts it in the place of this one: Linux AppImage and Windows. Everything else gets a button to the download page.
## No drawing here: the question (state "update") and the menu line are in main.gd. The same as core/updater.gd of Final Invoice, where the design is written down. Test: tools/updater.sh.
static var stall := 60.0            ## seconds without a byte: given up
const AGAIN := 300.0             ## no answer: the next look
static var site := "https://sikoramarek.com/games/tiny-racers/"
static var on := false           ## finished builds only; tests switch it on
static var me: Updater
var state := ""                  ## "" nothing new, "offer", "loading", "ready", "failed"
var news := {}                   ## {version, url, size, sha256}
var target := ""                 ## the file this game runs out of, "" = it cannot be replaced
var asked := false               ## the question was shown since the start of the game
var http := HTTPRequest.new()
var wait := 1.0
var busy := false
var ran := 0.0
var got := 0
var still := 0.0

static func mine() -> String: return str(ProjectSettings.get_setting("application/config/version", "0"))
static func system() -> String: return {"Windows": "windows", "macOS": "mac"}.get(OS.get_name(), "linux")

## "0.9" is older than "0.48": numbers, not letters.
static func newer(a: String, b: String) -> bool:
	var p := a.split(".")
	var q := b.split(".")
	for i in 3:
		var x := int(p[i]) if i < p.size() else 0
		var y := int(q[i]) if i < q.size() else 0
		if x != y: return x > y
	return false

## What latest.json says about our system, or {} if anything in it is not as it should be.
static func read(text: String, sys: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK or not j.data is Dictionary: return {}
	var files = j.data.get("files")
	var f = files.get(sys) if files is Dictionary else null
	if not f is Dictionary or not j.data.get("version") is String or not f.get("url") is String or not f.get("sha256") is String or not (f.get("size") is float or f.get("size") is int): return {}
	var ok := RegEx.create_from_string("^\\d{1,6}\\.\\d{1,6}(\\.\\d{1,6})?$").search(j.data.version) != null
	ok = ok and RegEx.create_from_string("^[0-9a-f]{64}$").search(f.sha256) != null and f.size > 0 and f.size < 2e9
	ok = ok and f.url.begins_with(site + "files/") and RegEx.create_from_string("^[A-Za-z0-9._-]+$").search(f.url.trim_prefix(site + "files/")) != null
	return {"version": j.data.version, "url": f.url, "size": int(f.size), "sha256": f.sha256} if ok else {}

## APPIMAGE may come from another program that started us: it counts only if we really run inside of it.
static func own_file(os: String, exe: String, appimage: String, appdir: String) -> String:
	if os == "Windows": return exe
	if os == "Linux" and appimage.is_absolute_path() and appdir != "" and exe.begins_with(appdir.trim_suffix("/") + "/"): return appimage
	return ""

static func _writable(f: String) -> bool:
	if f == "" or not FileAccess.file_exists(f): return false
	var probe := f + ".try"
	if FileAccess.file_exists(probe): return false
	var a := FileAccess.open(probe, FileAccess.WRITE)
	if a == null: return false
	a.close()
	return DirAccess.remove_absolute(probe) == OK

func _ready() -> void:
	me = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	http.max_redirects = 0
	http.use_threads = true
	http.accept_gzip = false          # the size is counted in bytes on the way
	add_child(http)
	if not OS.has_feature("template"): return
	on = true
	target = own_file(OS.get_name(), OS.get_executable_path(), OS.get_environment("APPIMAGE"), OS.get_environment("APPDIR"))
	if not _writable(target): target = ""

func can_swap() -> bool: return target != ""
func megabytes() -> int: return ceili(news.get("size", 0) / 1e6)
func percent() -> int: return clampi(int(100.0 * got / maxf(1.0, news.get("size", 0))), 0, 99)

## Has the menu a line for it? EXTRAS can switch it all off, but what was started is finished.
func shows() -> bool: return state in ["loading", "ready"] or state != "" and Opt.on("updates")

## Should the menu ask now?
func asks() -> bool: return state == "offer" and not asked and Opt.on("updates") and Opt.no_update != news.version

func not_now() -> void:
	Opt.no_update = news.version
	Opt._write()

func _process(dt: float) -> void:
	if not on: return
	ran += dt
	if ran > 5.0 and target != "":          # this version runs, the one before is not needed any more
		ran = -1e9 if not FileAccess.file_exists(target + ".old") or DirAccess.remove_absolute(target + ".old") == OK else 0.0
	if state == "loading" and http.download_file != "":
		still = 0.0 if http.get_downloaded_bytes() != got else still + dt
		got = http.get_downloaded_bytes()
		if still > stall: http.cancel_request(); http.request_completed.emit(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
	if state != "" or busy or not Opt.on("updates"): return
	wait -= dt
	if wait > 0.0: return
	wait = AGAIN
	var n := await _look()
	if n.is_empty(): return
	wait = INF
	if not newer(n.version, mine()):
		if target != "" and FileAccess.file_exists(target + ".new"): DirAccess.remove_absolute(target + ".new")
		return
	news = n
	if can_swap() and FileAccess.file_exists(target + ".new"):          # fetched last time, but never started
		if await _whole(target + ".new"):
			state = "ready"
			return
		DirAccess.remove_absolute(target + ".new")
	state = "offer"

func _look() -> Dictionary:
	busy = true
	http.timeout = 15.0
	http.download_file = ""
	http.body_size_limit = 65536
	var r := []
	if http.request(site + "latest.json", ["User-Agent: TinyRacers/" + mine()]) == OK: r = await http.request_completed
	busy = false
	return read(r[3].get_string_from_utf8(), system()) if r.size() == 4 and r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else {}

## Asks the site again first: the files of older versions are deleted there.
func start() -> void:
	if state in ["loading", "ready"] or not can_swap(): return
	state = "loading"
	got = 0
	still = 0.0
	var n := await _look()
	if n.is_empty() or not newer(n.version, mine()): return _fail()
	news = n
	var f := target + ".new"
	http.timeout = 0.0
	http.body_size_limit = news.size
	http.download_file = f
	if http.request(news.url, ["User-Agent: TinyRacers/" + mine()]) != OK: return _fail()
	var r: Array = await http.request_completed
	http.download_file = ""          # closes the file
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200 or not await _whole(f): return _fail()
	state = "ready"

func _fail() -> void:
	http.download_file = ""
	if FileAccess.file_exists(target + ".new"): DirAccess.remove_absolute(target + ".new")
	state = "failed"

## Size and checksum, beside the game: it may take a second.
func _whole(f: String) -> bool:
	var a := FileAccess.open(f, FileAccess.READ)
	if a == null or a.get_length() != news.size: return false
	a.close()
	var sum := [""]
	var job := WorkerThreadPool.add_task(func(): sum[0] = FileAccess.get_sha256(f))
	while not WorkerThreadPool.is_task_completed(job): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(job)
	return sum[0] == news.sha256

## The new file gets the name of the old one. A running program may be renamed on both systems, but not overwritten.
func swap() -> bool:
	var fresh := target + ".new"
	var old := target + ".old"
	if state != "ready" or not FileAccess.file_exists(fresh): return false
	if OS.get_name() != "Windows" and FileAccess.set_unix_permissions(fresh, 493) != OK: return false          # 493 = rwxr-xr-x
	if FileAccess.file_exists(old) and DirAccess.remove_absolute(old) != OK: return false
	if DirAccess.rename_absolute(target, old) != OK: return false
	if DirAccess.rename_absolute(fresh, target) == OK: return true
	DirAccess.rename_absolute(old, target)
	return false

## The game ends and a fetched version waits: the player said yes to it, so the next start is the new one. If it does not work, the button is there again next time.
## Steam's own "exit game" may end us without this.
func _exit_tree() -> void: swap()

## Tests put their own here.
var launch := func(f: String) -> bool: return OS.create_process(f, []) > 0
var quit := func(): get_tree().quit()

func restart() -> void:
	if not swap(): return _fail()
	if launch.call(target): return quit.call()
	DirAccess.remove_absolute(target)
	DirAccess.rename_absolute(target + ".old", target)
	_fail()
