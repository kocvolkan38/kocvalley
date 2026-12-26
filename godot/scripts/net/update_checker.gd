class_name UpdateChecker
extends RefCounted
## GitHub Releases üzerinden sürüm kontrolü, APK güncelleme bağlantısı ve sürüm notları.

const REPO := "kocvolkan38/kocvalley"
const API_LATEST := "https://api.github.com/repos/kocvolkan38/kocvalley/releases/latest"
const RELEASES_URL := "https://github.com/kocvolkan38/kocvalley/releases"

static func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1.0.1")).strip_edges()

static func release_notes_url(tag: String = "") -> String:
	var t: String = tag.strip_edges()
	if t != "":
		return "%s/tag/%s" % [RELEASES_URL, t]
	var cur: String = current_version()
	return "%s/tag/%s" % [RELEASES_URL, cur if cur.begins_with("v") else "v" + cur]

static func _parse_ver(s: String) -> Array[int]:
	var clean: String = s.strip_edges().to_lower()
	if clean.begins_with("v"): clean = clean.substr(1)
	clean = clean.split("-")[0]
	var out: Array[int] = []
	for p in clean.split("."):
		out.append(int(p) if p.is_valid_int() else 0)
	while out.size() < 3:
		out.append(0)
	return out

static func is_newer(remote_tag: String, local_ver: String) -> bool:
	var a: Array[int] = _parse_ver(remote_tag)
	var b: Array[int] = _parse_ver(local_ver)
	for i in range(mini(a.size(), b.size())):
		if a[i] != b[i]: return a[i] > b[i]
	return false

static func check_latest(host: Node, on_done: Callable) -> void:
	var req := HTTPRequest.new()
	req.timeout = 12.0
	host.add_child(req)
	req.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		req.queue_free()
		var cur: String = current_version()
		if res != HTTPRequest.RESULT_SUCCESS or code != 200:
			on_done.call({"ok": false, "current": cur, "error": "Sunucuya ulaşılamadı (kod %d)." % code if code > 0 else "İnternet bağlantısı kurulamadı."})
			return
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if not (parsed is Dictionary):
			on_done.call({"ok": false, "current": cur, "error": "Sürüm bilgisi okunamadı."})
			return
		var d: Dictionary = parsed
		var tag: String = str(d.get("tag_name", "")).strip_edges()
		var html_url: String = str(d.get("html_url", RELEASES_URL))
		var apk_url: String = ""
		for a in d.get("assets", []):
			if not (a is Dictionary): continue
			var nm: String = str(a.get("name", "")).to_lower()
			var dl: String = str(a.get("browser_download_url", ""))
			if nm == "kocvalley.apk":
				apk_url = dl
				break
			if nm.ends_with(".apk") and apk_url == "":
				apk_url = dl
		var newer: bool = tag != "" and is_newer(tag, cur)
		on_done.call({
			"ok": true,
			"has_update": newer,
			"current": cur,
			"latest": tag if tag != "" else ("v" + cur),
			"release_url": html_url,
			"apk_url": apk_url,
			"notes": str(d.get("body", "")),
			"error": ""
		})
	)
	var err: int = req.request(API_LATEST, PackedStringArray(["User-Agent: KocValley-Updater", "Accept: application/vnd.github+json"]))
	if err != OK:
		req.queue_free()
		on_done.call({"ok": false, "current": current_version(), "error": "İstek başlatılamadı."})

static func open_update_download(apk_url: String, release_url: String) -> void:
	var target: String = apk_url if apk_url != "" else (release_url if release_url != "" else RELEASES_URL)
	OS.shell_open(target)

static func open_release_notes(release_url: String = "") -> void:
	OS.shell_open(release_url if release_url != "" else release_notes_url())
