extends SceneTree
## diyalog.md dosyasını okuyup data/story.json üretir. Hatalı satırları numarasıyla yazar; hata varsa dosyaya dokunmaz.
## Çalıştır: godot --headless --path godot -s tools/build_story.gd

const SRC := "../diyalog.md"
const OUT := "res://data/story.json"
const MOODS := {"sakin": "calm", "güler": "smile", "kahkaha": "laugh", "sert": "stern", "üzgün": "sad", "şaşkın": "wow"}
const NEEDS := {"iş": "jobs", "aşama": "stage", "alet": "tools", "kalp": "hearts", "lig": "league", "kupa": "cups", "pist": "track", "uyku": "slept", "doğan": "dogan", "final": "final", "bölüm": "chapter"}
const GAINS := {"para": "money", "xp": "xp", "ün": "rep", "parça": "part", "kalp": "hearts", "ayrıcalık": "perk"}
const PERKS := ["lokma", "hasan", "selim", "gece_kusu", "altin_anahtar"]
const SECTIONS := {"Ana hikaye": "main", "Yan hikayeler": "side", "Mevsim olayları": "events", "Kalp sözleri": "hearts"}

var ids := {"Sen": "me", "Koç Ali Usta": "ali_usta", "Yabancı": "stranger"}
var npcs := {}; var parts := {}; var scenes := {}
var errors: Array[String] = []
var n: int = 0
var used := {}

func _initialize() -> void:
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	for q in cat["NPCS"]: ids[str(q["name"])] = q["id"]; npcs[q["id"]] = 1
	for q in cat["PARTS"]: parts[q["id"]] = 1
	scenes = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes.json"))["scenes"]
	var out := {"main": [], "side": [], "events": [], "hearts": {}}
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join(SRC))
	var sec := ""; var ch := {}; var beat := {}; var pick := {}; var cond := ""; var who := ""
	var re_say := RegEx.create_from_string("^\\*\\*(.+?)\\*\\*\\s*(?:\\((.+?)\\))?:\\s*(.+)$")
	var re_pick := RegEx.create_from_string("^- \\[[A-D]\\] (.+?)\\s*(?:\\{(.+)\\})?$")
	var re_heart := RegEx.create_from_string("^- (\\d+) \\((.+?)\\): (.+)$")
	for raw in text.split("\n"):
		n += 1
		var line := raw.strip_edges()
		if line == "" or line == "---": continue
		if line.begins_with("# "): sec = SECTIONS.get(line.substr(2), ""); ch = {}; beat = {}; continue
		if sec == "": continue
		if sec == "hearts":
			var hm := re_heart.search(line)
			if line.begins_with("## "):
				who = line.substr(3); out["hearts"][who] = []
				if not npcs.has(who): _err("kişi yok: " + who)
			elif hm: out["hearts"][who].append({"at": int(hm.get_string(1)), "mood": _mood(hm.get_string(2)), "say": _type(hm.get_string(3))})
			continue
		if line.begins_with("## "):
			var q := line.substr(3).split(" | "); ch = {"id": q[0], "title": _type(q[1]), "summary": "", "beats": []}; beat = {}
			_once(q[0]); out[sec].append(ch); continue
		if line.begins_with("### "):
			var q := line.substr(4).split(" | "); beat = {"id": q[0], "title": _type(q[1]), "need": [], "take": {}, "gain": [], "lines": []}
			_once(q[0]); ch["beats"].append(beat); pick = {}; cond = ""; continue
		if line in ["{kazandı}", "{kaybetti}", "{herkes}"]: cond = {"{kazandı}": "won", "{kaybetti}": "lost", "{herkes}": ""}[line]; pick = {}; continue
		var target: Array = pick["then"] if raw.begins_with("  ") and not pick.is_empty() else beat.get("lines", [])
		var pm := re_pick.search(line)
		if pm and not beat.is_empty():
			pick = {"pick": _type(pm.get_string(1)), "gain": _gains(pm.get_string(2)), "then": []}
			if beat["lines"].is_empty() or not beat["lines"][-1].has("picks"): beat["lines"].append(_if({"picks": []}, cond))
			beat["lines"][-1]["picks"].append(pick); continue
		var sm := re_say.search(line)
		if sm:
			if not raw.begins_with("  "): pick = {}
			if not ids.has(sm.get_string(1)): _err("kişi yok: " + sm.get_string(1)); continue
			var d := {"who": ids[sm.get_string(1)], "mood": "calm", "say": _type(sm.get_string(3))}
			for m in sm.get_string(2).split(", ", false):
				if m == "gözlüksüz": d["bare"] = true
				else: d["mood"] = _mood(m)
			target.append(_if(d, cond if target != pick.get("then") else "")); continue
		if line.begins_with("- ") and line.contains(": "):
			_field(ch if beat.is_empty() else beat, line.substr(2).get_slice(": ", 0), line.substr(line.find(": ") + 2), beat.is_empty()); continue
		if line.begins_with("*") and line.ends_with("*"):
			if not raw.begins_with("  "): pick = {}
			target.append(_if({"note": _type(line.trim_prefix("*").trim_suffix("*"))}, cond if raw[0] != " " else "")); continue
		_err("anlaşılmadı: " + line.left(60))
	for s in ["main", "side", "events"]: for c in out[s]: for b in c["beats"]:
		if not b.has("at"): errors.append("%s: Tetik yok" % b["id"])
		if not b.has("goal"): errors.append("%s: Görev yok" % b["id"])
		if b["lines"].is_empty(): errors.append("%s: söz yok" % b["id"])
		for l in b["lines"]: if l.has("picks") and l["picks"].size() < 2: errors.append("%s: tek seçenek" % b["id"])
	if not errors.is_empty():
		for e in errors: print("HATA ", e)
		quit(1); return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", false)); f.close()
	print("HIKAYE TAMAM: %d bölüm, %d yan hikaye, %d olay, %d sahne" % [out["main"].size(), out["side"].size(), out["events"].size(), used.size() - out["main"].size() - out["side"].size() - out["events"].size()])
	quit()

func _err(t: String) -> void: errors.append("satır %d: %s" % [n, t])
func _once(id: String) -> void:
	if used.has(id): _err("kod iki kez: " + id)
	used[id] = 1
func _if(d: Dictionary, cond: String) -> Dictionary:
	if cond != "": d["if"] = cond
	return d
func _mood(m: String) -> String:
	if not MOODS.has(m): _err("yüz yok: " + m)
	return MOODS.get(m, "calm")

## Oyundaki yazım: kıvrık kesme ve tırnak
func _type(t: String) -> String:
	if t.contains("â") or t.contains("î"): _err("şapkalı harf: " + t.left(40))
	t = t.replace("'", "’"); var o := ""; var open := true
	for c in t:
		if c == "\"": o += "“" if open else "”"; open = not open
		else: o += c
	return o

func _minutes(t: String) -> int: return int(t.get_slice(":", 0)) * 60 + int(t.get_slice(":", 1))

func _field(o: Dictionary, k: String, v: String, head: bool) -> void:
	if head:
		match k:
			"Özet": o["summary"] = _type(v)
			"Kişi": o["npc"] = v; if not npcs.has(v): _err("kişi yok: " + v)
			"Açılış": o["open"] = _needs(v)
			"Mevsim": o["season"] = v.get_slice(" ", 0); o["day"] = int(v.get_slice(" ", 1))
			_: _err("alan yok: " + k)
		return
	match k:
		"Görev": o["goal"] = _type(v)
		"Yer": o["place"] = _type(v)
		"Tetik":
			var q := v.split(" ")
			if q[0] == "sahne": o["at"] = {"scene": q[1]}
			elif q[0] == "kişi":
				o["at"] = {"npc": q[1]}
				if not npcs.has(q[1]): _err("kişi yok: " + q[1])
				if q.size() > 2: o["at"]["scene"] = q[2].trim_prefix("@")
			else: _err("tetik: " + v)
			if o["at"].has("scene") and not scenes.has(o["at"]["scene"]): _err("sahne yok: " + v)
		"Saat": o["time"] = [_minutes(v.get_slice("-", 0)), _minutes(v.get_slice("-", 1))]
		"Koşul": o["need"] = _needs(v)
		"Ver":
			for q in v.split("; "):
				o["take"][q.get_slice(" ", 0)] = int(q.get_slice(" ", 1)); if not parts.has(q.get_slice(" ", 0)): _err("parça yok: " + q)
		"Enerji": o["energy"] = int(v)
		"Ödül": o["gain"] = _gains(v)
		"Sonra": o["race"] = true; if v != "yarış": _err("sonra: " + v)
		_: _err("alan yok: " + k)

func _needs(v: String) -> Array:
	var out := []
	for q in v.split("; "):
		var w := q.split(" ")
		if not NEEDS.has(w[0]): _err("koşul yok: " + q); continue
		if w[0] == "kalp" and not npcs.has(w[1]): _err("kişi yok: " + q)
		if w[0] == "kalp": out.append(["hearts", w[1], int(w[2])])
		elif w[0] == "bölüm": out.append(["chapter", w[1], 1])
		else: out.append([NEEDS[w[0]], "", int(w[1])])
	if out.size() != v.split("; ").size(): _err("koşul eksik okundu: " + v)
	return out

func _gains(v: String) -> Array:
	var out := []
	for q in v.split("; ", false):
		var w := q.split(" ")
		if npcs.has(w[0]): out.append(["hearts", w[0], int(w[1])]); continue
		if not GAINS.has(w[0]): _err("ödül yok: " + q); continue
		match w[0]:
			"parça", "kalp":
				out.append([GAINS[w[0]], w[1], int(w[2])])
				if not (parts if w[0] == "parça" else npcs).has(w[1]): _err("bulunamadı: " + q)
			"ayrıcalık": out.append(["perk", w[1], 1]); if not w[1] in PERKS: _err("ayrıcalık yok: " + q)
			_: out.append([GAINS[w[0]], "", int(w[1])])
	return out
