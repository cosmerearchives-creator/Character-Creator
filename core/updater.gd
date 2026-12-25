extends Node
# Finds newer Android builds in the GitHub releases, prereleases included.
# Downloads only on request. Android asks the user to approve every install.

signal changed
signal progressed

const REPO = "cosmerearchives-creator/Character-Creator"
const API = "https://api.github.com/repos/" + REPO + "/releases?per_page=15"
const PAGE = "https://github.com/" + REPO + "/releases"
const FILES = PAGE + "/download/"
const LIMIT = 500 * 1024 * 1024
var state := "idle" # idle, checking, current, found, downloading, ready, failed
var message := ""
var release := {}
var current: String = ProjectSettings.get_setting("application/config/version","0")
var folder := "user://updates"
var settings := "user://settings.cfg"
var http: HTTPRequest
var percent := -1

static func on_android() -> bool:
	return OS.get_name() == "Android" and OS.has_feature("template")

static func numbers(version: String) -> Array:
	var result = Array(version.trim_prefix("v").get_slice("-",0).split(".")).map(func(part):return int(part))
	result.resize(3)
	return result.map(func(part):return part if part != null else 0)

static func newer(candidate: String, installed: String) -> bool:
	return numbers(candidate) > numbers(installed)

# Returns the highest usable release. Entries without a verifiable APK are ignored.
static func pick(releases, installed: String) -> Dictionary:
	var best := {}
	if not releases is Array:
		return best
	var pattern = RegEx.create_from_string("^v\\d+\\.\\d+\\.\\d+(-[a-z]+\\.\\d+)?$")
	for item in releases:
		if not item is Dictionary or item.get("draft",false) or not pattern.search(str(item.get("tag_name",""))):
			continue
		var version = str(item.tag_name).trim_prefix("v").get_slice("-",0)
		if not newer(version,best.get("version",installed)):
			continue
		var assets = item.get("assets")
		if not assets is Array:
			continue
		for asset in assets:
			if not asset is Dictionary:
				continue
			var url = str(asset.get("browser_download_url",""))
			var digest = str(asset.get("digest",""))
			var size = int(asset.get("size",0)) if asset.get("size") is float or asset.get("size") is int else 0
			if url.begins_with(FILES) and url.ends_with(".apk") and digest.begins_with("sha256:") and digest.length()==71 and size>0 and size<LIMIT:
				best = {"version":version,"name":str(item.get("name",version)),"notes":str(item.get("body","")).left(1500),"url":url,"sha256":digest.trim_prefix("sha256:").to_lower(),"size":size}
				break
	return best

func _ready():
	set_process(false)
	for file in ["update.apk","update.part"]:
		if FileAccess.file_exists(folder.path_join(file)):
			DirAccess.remove_absolute(folder.path_join(file))
	if on_android() and automatic():
		check()

func automatic() -> bool:
	var file = ConfigFile.new()
	file.load(settings)
	return file.get_value("updates","automatic",true) == true

func set_automatic(value: bool):
	var file = ConfigFile.new()
	file.load(settings)
	file.set_value("updates","automatic",value)
	file.save(settings)

func become(value: String, text := ""):
	state = value
	message = text
	changed.emit()

func request(url: String, callback: Callable) -> bool:
	http = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(callback)
	if state == "downloading":
		http.download_file = folder.path_join("update.part")
		http.download_chunk_size = 1 << 20
		http.use_threads = true
	else:
		http.timeout = 20
		http.body_size_limit = 4 << 20
	return http.request(url,["Accept: application/vnd.github+json" if state=="checking" else "Accept: application/octet-stream"]) == OK

func drop_request():
	set_process(false)
	if is_instance_valid(http):
		http.queue_free()
	http = null

func check():
	if state in ["checking","downloading"]:
		return
	become("checking","Checking GitHub…")
	if not request(API,checked):
		drop_request()
		become("failed","Could not reach GitHub.")

func checked(result, code, _headers, body):
	drop_request()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		become("failed","GitHub is busy. Try again in an hour." if code in [403,429] else "Could not reach GitHub.")
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not data is Array:
		become("failed","Could not read the release list.")
		return
	release = pick(data,current)
	if release.is_empty():
		become("current","You have the newest version.")
	else:
		become("found","Version %s is available." % release.version)

func download():
	if state not in ["found","failed"] or release.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder)
	percent = -1
	become("downloading","Downloading…")
	if not request(release.url,downloaded):
		drop_request()
		become("failed","Could not start the download.")
		return
	set_process(true)

func cancel():
	if state == "downloading":
		http.cancel_request()
		drop_request()
		DirAccess.remove_absolute(folder.path_join("update.part"))
		become("found","Download canceled.")

func _process(_delta):
	var now = clampi(int(100.0*http.get_downloaded_bytes()/release.size),0,100)
	if now != percent:
		percent = now
		progressed.emit()

func downloaded(result, code, _headers, _body):
	drop_request()
	var part = folder.path_join("update.part")
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(part)
		become("failed","The download did not finish. Try again.")
	elif FileAccess.get_sha256(part) != release.sha256:
		DirAccess.remove_absolute(part)
		become("failed","The download was damaged and has been removed. Try again.")
	elif DirAccess.rename_absolute(part,folder.path_join("update.apk")) != OK:
		become("failed","Could not store the update. Check free space.")
	else:
		become("ready","Downloaded and verified.")

# The Android build of shell_open shares this file with the system installer.
func install():
	if state != "ready":
		return
	if not on_android() or OS.shell_open(ProjectSettings.globalize_path(folder.path_join("update.apk"))) != OK:
		OS.shell_open(PAGE)
