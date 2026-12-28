class_name Wardrobe
extends RefCounted
## Oyuncunun görünümü: hangi parçalar dolabında, neyin değişmesi kaça patlar, kayıtta nasıl durur.
## Kıyafet bir kez alınır, sonra evdeki gardıropta bedava giyilir ve renklenir. Saç ve sakal berberde değişir.

const SKINS := ["#f6d7ba", "#ecc39e", "#dba982", "#c8936a", "#a8744e", "#7d5238"]
const DYES := ["#f4f0e6", "#b8bcc6", "#4a4f5c", "#22262e", "#c8402f", "#e07a2c", "#f2c230", "#3f8f5a", "#2c6da8", "#283655", "#7a4c9c", "#d8637a", "#6b4a30", "#3aa8a8"]
const SLOTS := {"top": "topStyle", "coat": "coatStyle", "bottom": "bottomStyle", "hat": "hatStyle", "gloves": "gloveStyle", "neck": "neckStyle", "glasses": "glasses"}
const STARTERS := ["top_overall", "top_tshirt", "coat_none", "bottom_pants", "hat_none", "hat_cap", "gloves_none", "neck_none", "glasses_none", "shoe_boot"]
## Dolap bölmeleri: [ad, simge, takıldığı yer]. Bir yere birden çok bölme düşebilir (şapka ve kask aynı başa takılır).
const CATS := {
	"tee": ["Tişört", "shirt", "top"], "shirt": ["Gömlek", "buttonup", "top"], "knit": ["Kazak", "knit", "top"], "work": ["Tulum ve takım", "coverall", "top"], "coat": ["Mont", "coat", "coat"],
	"pants": ["Pantolon", "pants", "bottom"], "hat": ["Şapka", "cap", "hat"], "helmet": ["Kask", "helmet", "hat"], "gloves": ["Eldiven", "glove", "gloves"], "neck": ["Atkı", "scarf", "neck"], "glasses": ["Gözlük", "glasses", "glasses"], "shoe": ["Ayakkabı", "shoe", "shoe"]
}
## Boyanabilen yer: [başlık, kayıttaki alan] listesi
const TINTS := {"top": [["Kumaş", "shirtColor"], ["Detay", "accentColor"]], "coat": [["Kumaş", "coatColor"]], "bottom": [["Kumaş", "pantsColor"]], "hat": [["Renk", "hatColor"]], "gloves": [["Renk", "gloveColor"]], "neck": [["Renk", "neckColor"]], "shoe": [["Renk", "shoeColor"]]}
## Kariyer başında verilen görünüm.
const FRESH := {"skinColor": "#ecc39e", "fem": false, "hairStyle": "short", "hairColor": "#2e2017", "beardStyle": "none", "hatStyle": "cap", "hatColor": "#cc392b", "glasses": "none",
	"topStyle": "overall", "shirtColor": "#e8e2d2", "accentColor": "#2c6da8", "bottomStyle": "pants", "pantsColor": "#2c6da8", "shoeColor": "#693d22", "shoeId": "shoe_boot", "walkSpeedBonus": 0,
	"coatStyle": "none", "coatColor": "#283655", "gloveStyle": "none", "gloveColor": "#22262e", "neckStyle": "none", "neckColor": "#c8402f"}

static func item(id: String) -> Dictionary:
	for list in [Catalog.CLOTHES_CATALOG, Catalog.SHOES_CATALOG]:
		for it in list: if it["id"] == id: return it
	return {}

static func items(slot: String) -> Array:
	return Catalog.SHOES_CATALOG if slot == "shoe" else Catalog.CLOTHES_CATALOG.filter(func(i: Dictionary) -> bool: return i["slot"] == slot)

## Bir bölmedeki parçalar. race: yalnızca yarış mağazasında satılanlar (1), satılmayanlar (0), hepsi (-1).
static func in_cat(cat: String, race: int = -1) -> Array:
	var all: Array = Catalog.SHOES_CATALOG if cat == "shoe" else Catalog.CLOTHES_CATALOG.filter(func(i: Dictionary) -> bool: return i["cat"] == cat)
	return all if race < 0 else all.filter(func(i: Dictionary) -> bool: return bool(i.get("race", false)) == (race == 1))

static func owns(id: String) -> bool:
	return id in GameState.s.get("ownedClothes", []) or id in GameState.s.get("ownedShoes", [])

## Eski kayıt: tek parça kombinler yeni parçalara çevrilir, renkler korunur.
static func ensure() -> void:
	var s: Dictionary = GameState.s
	if not s.has("appearance"): s["appearance"] = FRESH.duplicate()
	var a: Dictionary = s["appearance"]
	if not a.has("topStyle"):
		var sh := str(a.get("shirtColor", "#2c6da8"))
		var old: Dictionary = {"#c9382e": ["leather", "#f4f0e6"], "#222630": ["hoodie", "#3aa8a8"], "#3a7d4c": ["shirt", "#e8e2d2"], "#593326": ["leather", "#22262e"], "#d99826": ["racing", "#22262e"]}
		if old.has(sh): a["topStyle"] = old[sh][0]; a["accentColor"] = old[sh][1]
		else: a["topStyle"] = "overall"; a["accentColor"] = "#2c6da8"; a["shirtColor"] = "#e8e2d2"; a["pantsColor"] = "#2c6da8"
		match str(a.get("hatStyle", "cap_red")):
			"cap_red": a["hatStyle"] = "cap"; a["hatColor"] = "#cc392b"
			"cap_black": a["hatStyle"] = "cap"; a["hatColor"] = "#262933"
			"beanie": a["hatColor"] = "#2d6b5e"
		for sho in Catalog.SHOES_CATALOG: if str(sho["color"]) == str(a.get("shoeColor", "")): a["shoeId"] = sho["id"]
	for k in FRESH: if not a.has(k): a[k] = FRESH[k]
	if str(a["topStyle"]) in ["jacket", "leather", "racing", "vest"]: # montlar ayrı bölmeye geçti: altına tişört gelir
		a["coatStyle"] = a["topStyle"]; a["topStyle"] = "tshirt"
		if a["coatStyle"] == "vest": a["coatColor"] = a["accentColor"]; a["accentColor"] = "#f4f0e6"
		else: a["coatColor"] = a["shirtColor"]; a["shirtColor"] = a["accentColor"]; a["accentColor"] = "#4a4f5c"
	var own: Array = s.get("ownedClothes", [])
	var has: Array = []
	for id in own: if not item(str(id)).is_empty(): has.append(str(id))
	for id in STARTERS: if id not in has: has.append(id)
	for slot in SLOTS:
		for it in items(slot): if str(it["value"]) == str(a[SLOTS[slot]]) and it["id"] not in has: has.append(it["id"])
	s["ownedClothes"] = has
	var shoes: Array = s.get("ownedShoes", ["shoe_boot"])
	if str(a["shoeId"]) not in shoes: shoes.append(str(a["shoeId"]))
	s["ownedShoes"] = shoes

## Taslağı giymenin bedeli: alınacak parçalar ve berber işleri. Her satır {name, price, id}.
static func bill(draft: Dictionary, mode: String) -> Array:
	var a: Dictionary = GameState.s["appearance"]
	var out: Array = []
	if mode != "create":
		for q in [["hairStyle", Catalog.BARBER_HAIR_STYLES], ["beardStyle", Catalog.BARBER_BEARD_STYLES]]:
			if str(draft[q[0]]) == str(a[q[0]]): continue
			for it in q[1]: if it["id"] == draft[q[0]]: out.append({"name": it["name"], "price": int(it["price"]), "id": ""})
		if str(draft["hairColor"]) != str(a["hairColor"]): out.append({"name": "Saç boyası", "price": Economy.cost(140), "id": ""})
	for slot in SLOTS:
		for it in items(slot): if str(it["value"]) == str(draft[SLOTS[slot]]) and not owns(it["id"]): out.append({"name": it["name"], "price": int(it["price"]), "id": it["id"]})
	if not owns(str(draft["shoeId"])): var sh := item(str(draft["shoeId"])); out.append({"name": sh["name"], "price": int(sh["price"]), "id": sh["id"]})
	return out

static func total(b: Array) -> int:
	var n: int = 0
	for q in b: n += int(q["price"])
	return n

## Taslağı öder ve giyer.
static func apply(draft: Dictionary, mode: String) -> bool:
	var b := bill(draft, mode)
	var n := total(b)
	if int(GameState.s["money"]) < n: return false
	GameState.s["money"] = int(GameState.s["money"]) - n
	GameState.record_stat("expenseShop", n)
	for q in b:
		var id: String = q["id"]
		if id == "": continue
		var key: String = "ownedShoes" if id.begins_with("shoe_") else "ownedClothes"
		GameState.s[key].append(id)
	var sh := item(str(draft["shoeId"]))
	draft["walkSpeedBonus"] = int(sh.get("speedBonus", 0))
	GameState.s["appearance"] = draft.duplicate()
	GameState.s["lookDone"] = true
	GameState.save_game(); GameState.state_changed.emit()
	return true
