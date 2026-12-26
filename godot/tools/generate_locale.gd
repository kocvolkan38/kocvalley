extends SceneTree
## Çevrilecek bütün metinleri toplar: kod, data/catalog.json, data/scenes.json, data/story.json ve data/sign_texts.json.
##  - locale/kocvalley.pot        boş şablon (yeni dil bunun kopyasıyla başlar)
##  - locale/<kod>.po             varsa yeni metinler eklenir, eski çeviriler korunur, eksikler ekrana yazılır
## Çalıştırma: godot --headless --path . -s tools/generate_locale.gd

const DIR := "res://locale/"
const SKIP_FILES := ["loc.gd", "pixel_font.gd", "ui_kit.gd", "pixel_art.gd"]
const JSON_FIELDS := ["name", "description", "desc", "bio", "title", "role", "label", "activity", "routeName", "morning", "day", "evening", "night", "goal", "summary", "place", "say", "note", "pick", "CAR_CATEGORY_LABELS"]
## Metne benzeyen ama gösterilmeyen sözcükler
const NOT_TEXT := ["SFX", "Music", "Master", "KocValley", "Button", "Label", "PanelContainer", "E", "F", "B", "P", "M", "I", "A", "D", "ESC", "NOS", "SHIFT", "SPACE", "F5", "F11", "WASD", "W", "S", "R", "MB", "TL", "RaceSession"]
## Bu çağrıların içindeki sözcükler gösterilmez, aranır
const NOT_CALL := ["Color(", "contains(", "has(", "==", "begins_with(", "Engine.get_singleton("]
const NOT_LINE := ["print(", "push_error(", "push_warning(", "get_sprite_car", "find_children(", "RegEx", "extends ", "class_name "]

var entries: Dictionary = {}   ## "bağlam\u0004msgid" -> {id, ctx, refs, notes}
## tanımlayıcılar: küçük harfli ad, camelCase, SABİT_AD
var _idre := RegEx.create_from_string("^([a-z0-9_./:@#%|+\\- ]*|[a-z0-9]+[A-Z][A-Za-z0-9]*|[A-Z]+_[A-Z_]+)$")
var _letter := RegEx.create_from_string("\\p{L}")
var _spec := RegEx.create_from_string("%(\\d+\\$)?[-+0 ]*\\d*(\\.\\d+)?[sdf]")

func _initialize() -> void:
	add("@language", "", "locale", "Dilin menüde görünecek kendi adı, örnek: English")
	add(".", "binlik ayırıcı", "locale", "Bin ayırıcısı: 1.000 içindeki nokta. İngilizcede virgül.")
	add(",", "ondalık ayırıcı", "locale", "Ondalık ayırıcısı: 4,5 içindeki virgül. İngilizcede nokta.")
	add("%d TL", "", "scripts/i18n/loc.gd", "Para: 3.800 TL")
	add("%%%d", "", "scripts/i18n/loc.gd", "Yüzde: %36. İngilizcede %d%% yazılır.")
	for dir in ["res://autoload", "res://scripts"]: _scan_dir(dir)
	_scan_json("res://data/catalog.json"); _scan_json("res://data/scenes.json"); _scan_json("res://data/story.json"); _scan_signs()
	_write(DIR + "kocvalley.pot", {}, "")
	for fn in DirAccess.get_files_at(DIR):
		if fn.get_extension() == "po": _merge(DIR + fn)
	print("METIN SAYISI %d" % entries.size())
	quit()

func add(id: String, ctx: String, ref: String, note: String = "") -> void:
	var key := ctx + "\u0004" + id
	if not entries.has(key): entries[key] = {"id": id, "ctx": ctx, "refs": [], "notes": []}
	var e: Dictionary = entries[key]
	if not ref in e["refs"] and e["refs"].size() < 3: e["refs"].append(ref)
	if note != "" and not note in e["notes"]: e["notes"].append(note)

# --- Kod --------------------------------------------------------------------
func _scan_dir(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir): _scan_dir(dir + "/" + sub)
	for fn in DirAccess.get_files_at(dir):
		if fn.get_extension() == "gd" and not fn in SKIP_FILES: _scan_script(dir + "/" + fn)

func _scan_script(path: String) -> void:
	var n := 0
	for line in FileAccess.get_file_as_string(path).split("\n"):
		n += 1
		var skip := false
		for q in NOT_LINE: skip = skip or line.contains(q)
		if skip: continue
		var i := 0
		while i < line.length():
			var ch := line[i]
			if ch == "#": break
			if ch != "\"":
				i += 1
				continue
			var j := i + 1; var lit := ""
			while j < line.length() and line[j] != "\"":
				if line[j] == "\\": j += 1
				j += 1
			lit = line.substr(i + 1, j - i - 1)
			var before := line.left(i).strip_edges(false, true); var after := line.substr(j + 1).strip_edges()
			i = j + 1
			var hidden := after.begins_with(":")
			for q in NOT_CALL: hidden = hidden or before.ends_with(q)
			if hidden or not _is_text(lit): continue
			var ctx := ""
			if after.begins_with(", \"sign\"") or line.contains("\"trade\": \""): ctx = "sign"
			add(lit.c_unescape(), ctx, path.trim_prefix("res://") + ":" + str(n))

func _is_text(s: String) -> bool:
	if s in NOT_TEXT or s.contains("://") or s.begins_with("#"): return false
	var bare := _spec.sub(s.c_unescape(), "", true)
	if _letter.search(bare) == null: return false
	return _idre.search(s) == null

# --- Veri -------------------------------------------------------------------
func _scan_json(path: String) -> void: _walk(JSON.parse_string(FileAccess.get_file_as_string(path)), "", path.get_file(), "")

func _walk(o: Variant, key: String, file: String, owner: String) -> void:
	if o is Dictionary:
		if o.has("trade") and o.has("text"):
			add(o["text"], "sign", file, "Dükkan tabelası; kısa olmalı")
			if o.has("sub"): add(o["sub"], "sign", file, "Tabelanın alt satırı; kısa olmalı")
			return
		for k in o: _walk(o[k], key if key == "CAR_CATEGORY_LABELS" else k, file, str(o.get("id", owner)))
	elif o is Array:
		for v in o: _walk(v, key, file, owner)
	elif o is String and key in JSON_FIELDS and _letter.search(o) != null:
		add(o, "", file + (" " + owner if owner != "" else ""))
		if key == "routeName": add(o + " (Ters)", "", file, "Aynı rotanın ters yönü")

func _scan_signs() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sign_texts.json"))
	for spr in d["sprites"]:
		for q in d["sprites"][spr]: add(q["t"], "sign", "sign_texts.json " + spr, "En çok %d piksel; büyük harf yaklaşık 5 piksel" % int(q["x1"] - q["x0"]))
	for z in d["ground"]:
		for q in d["ground"][z]: add(q["t"], "sign", "sign_texts.json " + z, "Yere ya da duvara boyanmış yazı")

# --- Dosya ------------------------------------------------------------------
func _q(s: String) -> String: return "\"" + s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n") + "\""

func _write(path: String, done: Dictionary, lang: String) -> void:
	var out := "msgid \"\"\nmsgstr \"\"\n\"Project-Id-Version: KocValley\\n\"\n\"Language: %s\\n\"\n\"MIME-Version: 1.0\\n\"\n\"Content-Type: text/plain; charset=UTF-8\\n\"\n\"Content-Transfer-Encoding: 8bit\\n\"\n" % lang
	for key in entries:
		var e: Dictionary = entries[key]
		out += "\n"
		for nt in e["notes"]: out += "#. " + nt + "\n"
		for r in e["refs"]: out += "#: " + r + "\n"
		if e["ctx"] != "": out += "msgctxt " + _q(e["ctx"]) + "\n"
		out += "msgid " + _q(e["id"]) + "\nmsgstr " + _q(done.get(key, "")) + "\n"
	FileAccess.open(path, FileAccess.WRITE).store_string(out)

func _read(path: String) -> Dictionary:
	var out := {}; var cur := {"msgctxt": "", "msgid": "", "msgstr": ""}; var field := ""
	for line in (FileAccess.get_file_as_string(path) + "\n\n").split("\n"):
		if line.strip_edges() == "":
			if cur["msgid"] != "" and cur["msgstr"] != "": out[cur["msgctxt"] + "\u0004" + cur["msgid"]] = cur["msgstr"]
			cur = {"msgctxt": "", "msgid": "", "msgstr": ""}; field = ""
			continue
		if line.begins_with("#"): continue
		for k in cur.keys():
			if line.begins_with(k + " "): field = k
		if field != "": cur[field] += line.substr(line.find("\"") + 1, line.rfind("\"") - line.find("\"") - 1).c_unescape()
	return out

func _merge(path: String) -> void:
	var done := _read(path); var lang := path.get_file().get_basename(); var missing := 0; var bad := 0
	for key in entries:
		if not done.has(key): missing += 1
		elif _kinds(entries[key]["id"]) != _kinds(done[key]):
			bad += 1; print("  %s: %%s/%%d kalıbı uymuyor: %s" % [lang, entries[key]["id"]])
	var gone := 0
	for key in done:
		if not entries.has(key): gone += 1
	_write(path, done, lang)
	print("%s: %d/%d çevrildi, %d eksik, %d kalıp hatası, %d kullanılmayan silindi" % [lang, entries.size() - missing, entries.size(), missing, bad, gone])

func _kinds(s: String) -> Array:
	var k: Array = []
	for m in _spec.search_all(s): k.append(m.get_string().right(1))
	k.sort()
	return k
