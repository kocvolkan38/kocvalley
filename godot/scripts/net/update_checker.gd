class_name UpdateChecker
extends RefCounted
## Akıllı hibrit GitHub güncelleyici:
## - Normal güncellemelerde kocvalley.pck dosyasını oyun içinden indirip kapatmadan anında uygular.
## - Büyük / çekirdek güncellemelerde kocvalley.apk dosyasını canlı ilerleme çubuğuyla oyun içinden indirip kurulumu başlatır.

const REPO := "kocvolkan38/kocvalley"
const REPO_URL := "https://github.com/kocvolkan38/kocvalley"
const API_LATEST := "https://api.github.com/repos/kocvolkan38/kocvalley/releases/latest"
const RELEASES_URL := "https://github.com/kocvolkan38/kocvalley/releases"

const UPDATE_DIR := "user://update"
const TMP_PATH := "user://update/download.tmp"
const PATCH_PATH := "user://update/kocvalley.pck"
const PATCH_META := "user://update/patch_meta.json"
const APK_PATH := "user://update/kocvalley.apk"

static var active_patch_version: String = ""

static func base_apk_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1.0.5")).strip_edges()

static func current_version() -> String:
	return active_patch_version if active_patch_version != "" else base_apk_version()

static func _clean_ver(s: String) -> String:
	var c: String = s.strip_edges()
	if c.begins_with("v") or c.begins_with("V"):
		c = c.substr(1)
	return c

static func release_notes_url(tag: String = "") -> String:
	var t: String = tag.strip_edges()
	if t != "":
		return "%s/tag/%s" % [RELEASES_URL, t]
	var cur: String = current_version()
	return "%s/tag/%s" % [RELEASES_URL, cur if cur.begins_with("v") else "v" + cur]

static func _parse_ver(s: String) -> Array[int]:
	var clean: String = _clean_ver(s).to_lower().split("-")[0]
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

## Açılışta (Catalog._ready başında) kaydedilmiş .pck yamasını otomatik uygular.
## Daha yeni bir APK kurulmuşsa eski yama temizlenir.
static func apply_saved_patch() -> void:
	if not FileAccess.file_exists(PATCH_META) or not FileAccess.file_exists(PATCH_PATH):
		return
	var f := FileAccess.open(PATCH_META, FileAccess.READ)
	if f == null: return
	var meta: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (meta is Dictionary):
		_clear_saved_patch()
		return
	var saved_apk: String = str(meta.get("apk_version", ""))
	var patch_ver: String = _clean_ver(str(meta.get("version", "")))
	if saved_apk != base_apk_version() or not is_newer(patch_ver, base_apk_version()):
		_clear_saved_patch()
		return
	if not _verify_magic(PATCH_PATH, PackedByteArray([0x47, 0x44, 0x50, 0x43])): # "GDPC"
		_clear_saved_patch()
		return
	if ProjectSettings.load_resource_pack(PATCH_PATH, true):
		active_patch_version = patch_ver

static func _clear_saved_patch() -> void:
	for p in [PATCH_PATH, PATCH_META]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	active_patch_version = ""

static func _verify_magic(path: String, magic: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 4096:
		if f: f.close()
		return false
	var head: PackedByteArray = f.get_buffer(magic.size())
	f.close()
	return head == magic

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
		var notes: String = str(d.get("body", ""))
		var apk_url: String = ""
		var apk_size: int = 0
		var pck_url: String = ""
		var pck_size: int = 0
		for a in d.get("assets", []):
			if not (a is Dictionary): continue
			var nm: String = str(a.get("name", "")).to_lower()
			var dl: String = str(a.get("browser_download_url", ""))
			var sz: int = int(a.get("size", 0))
			if nm == "kocvalley.apk" or (nm.ends_with(".apk") and apk_url == ""):
				apk_url = dl; apk_size = sz
			elif nm == "kocvalley.pck" or (nm.ends_with(".pck") and pck_url == ""):
				pck_url = dl; pck_size = sz
		var force_apk: bool = "[APK-REQUIRED]" in notes.to_upper()
		var mode: String = "pck" if (pck_url != "" and not force_apk) else "apk"
		var newer: bool = tag != "" and is_newer(tag, cur)
		on_done.call({
			"ok": true,
			"has_update": newer,
			"current": cur,
			"latest": tag if tag != "" else ("v" + cur),
			"release_url": html_url,
			"apk_url": apk_url,
			"apk_size": apk_size,
			"pck_url": pck_url,
			"pck_size": pck_size,
			"mode": mode,
			"notes": notes,
			"error": ""
		})
	)
	var err: int = req.request(API_LATEST, PackedStringArray(["User-Agent: KocValley-Updater", "Accept: application/vnd.github+json"]))
	if err != OK:
		req.queue_free()
		on_done.call({"ok": false, "current": current_version(), "error": "İstek başlatılamadı."})

## Akıllı hibrit indirme & uygulama: .pck ise oyunu kapatmadan uygular, .apk ise indirip kurulumu açar.
static func start_download(host: Node, info: Dictionary, on_stage: Callable, on_done: Callable) -> HTTPRequest:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(UPDATE_DIR))
	if FileAccess.file_exists(TMP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))

	var mode: String = str(info.get("mode", "apk"))
	var url: String = str(info.get("pck_url", "")) if mode == "pck" else str(info.get("apk_url", ""))
	if url == "":
		mode = "apk"
		url = str(info.get("apk_url", ""))
	if url == "":
		on_done.call({"ok": false, "error": "İndirme dosyası bulunamadı."})
		return null

	var req := HTTPRequest.new()
	req.use_threads = true
	req.download_file = TMP_PATH
	req.max_redirects = 8
	req.timeout = 0.0
	host.add_child(req)
	on_stage.call(0.02, "Bağlantı kuruluyor...")

	req.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, _body: PackedByteArray) -> void:
		req.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			if FileAccess.file_exists(TMP_PATH):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))
			on_done.call({"ok": false, "error": "İndirme başarısız (kod %d)." % code if code > 0 else "Bağlantı koptu."})
			return

		on_stage.call(0.90, "Dosyalar doğrulanıyor...")
		var latest_ver: String = _clean_ver(str(info.get("latest", "")))
		if mode == "pck":
			if not _verify_magic(TMP_PATH, PackedByteArray([0x47, 0x44, 0x50, 0x43])):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))
				on_done.call({"ok": false, "error": "İndirilen yama paketi bozuk."})
				return
			on_stage.call(0.95, "Paket açılıyor ve uygulanıyor...")
			if FileAccess.file_exists(PATCH_PATH):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH_PATH))
			var ren_err: int = DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP_PATH), ProjectSettings.globalize_path(PATCH_PATH))
			if ren_err != OK:
				on_done.call({"ok": false, "error": "Yama dosyası kaydedilemedi."})
				return
			var mf := FileAccess.open(PATCH_META, FileAccess.WRITE)
			if mf:
				mf.store_string(JSON.stringify({"version": latest_ver, "apk_version": base_apk_version()}))
				mf.close()
			if not ProjectSettings.load_resource_pack(PATCH_PATH, true):
				_clear_saved_patch()
				on_done.call({"ok": false, "error": "Paket oyuna yüklenemedi."})
				return
			active_patch_version = latest_ver
			on_stage.call(1.0, "Güncelleme tamamlandı! Oyun yenileniyor...")
			on_done.call({"ok": true, "mode": "pck", "version": latest_ver})
		else:
			if not _verify_magic(TMP_PATH, PackedByteArray([0x50, 0x4B, 0x03, 0x04])):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_PATH))
				on_done.call({"ok": false, "error": "İndirilen APK dosyası bozuk."})
				return
			on_stage.call(0.96, "APK kuruluma hazırlanıyor...")
			if FileAccess.file_exists(APK_PATH):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(APK_PATH))
			var ren_err: int = DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP_PATH), ProjectSettings.globalize_path(APK_PATH))
			if ren_err != OK:
				on_done.call({"ok": false, "error": "APK kaydedilemedi."})
				return
			on_stage.call(1.0, "Kurulum penceresi açılıyor...")
			var open_err: int = OS.shell_open(ProjectSettings.globalize_path(APK_PATH))
			if open_err != OK:
				OS.shell_open(str(info.get("apk_url", info.get("release_url", RELEASES_URL))))
			on_done.call({"ok": true, "mode": "apk", "version": latest_ver})
	)

	var err: int = req.request(url, PackedStringArray(["User-Agent: KocValley-Updater"]))
	if err != OK:
		req.queue_free()
		on_done.call({"ok": false, "error": "İndirme başlatılamadı."})
		return null
	return req

static func open_release_notes(release_url: String = "") -> void:
	OS.shell_open(release_url if release_url != "" else release_notes_url())
