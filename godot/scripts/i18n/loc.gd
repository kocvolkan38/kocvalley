class_name Loc
extends RefCounted
## Dil katmanı. Kaynak dil Türkçedir: koddaki ve data/*.json içindeki Türkçe metin, çeviri dosyasının msgid'idir.
##  - Loc.t("Metin")            düz metin
##  - Loc.f("%s: %d TL", [a, b]) biçimli metin; çeviride sıra değişirse %2$s %1$d yazılabilir.
##    Metin olan değerler (parça adı, bölge adı…) kendiliğinden çevrilir.
##  - Loc.t("KOÇ MARKET", "sign") bağlamlı metin (tabelalar "sign" bağlamındadır)
## Kayıt dosyasında ve oyun mantığında hep Türkçe kaynak durur, çeviri yalnızca gösterirken yapılır.
## Yeni dil: locale/<kod>.po dosyası eklemek yeterli (bkz. locale/README.md).

const DIR := "res://locale"
const SOURCE := "tr"
const SETTINGS := "user://settings.cfg"

static var language: String = SOURCE
static var _names: Dictionary = {SOURCE: "Türkçe"}
static var _loaded: bool = false
static var _group_sep: String = "."
static var _decimal_sep: String = ","
static var _spec: RegEx
static var missing: Dictionary = {}   ## geliştirme: watch açıkken çevirisi bulunmayan metinler
static var watch: bool = false

## Çeviri dosyalarını yükler, kayıtlı dili (yoksa sistem dilini) seçer.
static func setup() -> void:
	if not _loaded:
		_loaded = true
		for fn in ResourceLoader.list_directory(DIR):
			if fn.get_extension() != "po": continue
			var tr_res: Translation = load(DIR + "/" + fn)
			if tr_res == null: continue
			TranslationServer.add_translation(tr_res)
			var own: String = str(tr_res.get_message("@language"))
			_names[tr_res.locale] = own if own != "" else TranslationServer.get_locale_name(tr_res.locale)
	var cfg := ConfigFile.new()
	var want: String = OS.get_locale_language()
	if cfg.load(SETTINGS) == OK: want = str(cfg.get_value("game", "language", want))
	_apply(want if _names.has(want) else SOURCE)

## Seçilebilir diller: [{"code", "name"}]
static func languages() -> Array:
	var out: Array = []
	for code in _names: out.append({"code": code, "name": _names[code]})
	return out

static func set_language(code: String) -> void:
	if not _names.has(code): return
	_apply(code)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("game", "language", code)
	cfg.save(SETTINGS)

static func _apply(code: String) -> void:
	language = code
	TranslationServer.set_locale(code)
	_group_sep = "."; _decimal_sep = ","
	if code != SOURCE:
		_group_sep = t(".", "binlik ayırıcı"); _decimal_sep = t(",", "ondalık ayırıcı")

static func t(text: String, ctx: String = "") -> String:
	if language == SOURCE or text == "": return text
	var out := String(TranslationServer.translate(text, ctx))
	if watch and out == text: missing[text] = ctx
	return out

static func f(text: String, args: Variant, ctx: String = "") -> String:
	return fill(t(text, ctx), args if args is Array else [args])

## Kalıbı doldurur: %s %d %+d %.1f %% ve sıralı %2$s; sayıları seçili dilin ayırıcılarıyla yazar.
static func fill(pattern: String, args: Array) -> String:
	if _spec == null: _spec = RegEx.create_from_string("%(?:(\\d+)\\$)?([-+0 ]*)(\\d*)(?:\\.(\\d+))?([sdf%])")
	var out := ""
	var at := 0
	var next := 0
	for m in _spec.search_all(pattern):
		out += pattern.substr(at, m.get_start() - at)
		at = m.get_end()
		if m.get_string(5) == "%":
			out += "%"
			continue
		var idx: int = next
		if m.get_string(1) != "": idx = int(m.get_string(1)) - 1
		else: next += 1
		if idx >= args.size():
			push_error("Çeviri kalıbı uymuyor: " + pattern)
			continue
		var piece: String
		match m.get_string(5):
			"d": piece = number(int(args[idx]))
			"f": piece = decimal(float(args[idx]), int(m.get_string(4)) if m.get_string(4) != "" else 2)
			_: piece = t(args[idx]) if args[idx] is String else str(args[idx])
		if "+" in m.get_string(2) and float(args[idx]) >= 0.0: piece = "+" + piece
		if m.get_string(3) != "": piece = piece.lpad(int(m.get_string(3)), "0" if "0" in m.get_string(2) else " ")
		out += piece
	return out + pattern.substr(at)

static func number(n: int) -> String:
	var s := str(absi(n))
	var i: int = s.length() - 3
	while i > 0:
		s = s.insert(i, _group_sep)
		i -= 3
	return ("-" if n < 0 else "") + s

static func decimal(x: float, digits: int = 1) -> String:
	var parts := String.num(x, digits).pad_decimals(digits).split(".")
	return number(int(parts[0])) + (_decimal_sep + parts[1] if digits > 0 else "") if x >= 0.0 or int(parts[0]) != 0 else "-0" + _decimal_sep + parts[1]

static func money(n: int) -> String: return f("%d TL", n)
