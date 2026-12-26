# Yapı ağacı

Projede ne nerede durur. Kodun nasıl çalıştığı için: [kod-yapisi.md](kod-yapisi.md).

## 1. Kök klasör

```
kocvalley/
├── godot/              OYUN: bütün geliştirme burada
├── docs/               bu belgeler
├── AGENTS.md           projede çalışanlar için kısa notlar (CLAUDE.md buna bağlanır)
├── art_style.md        görsel kurallar ve değişiklik günlüğü
├── senaryo.md          hikayenin olay örgüsü ve kararların nedeni
├── diyalog.md          sahnelerin kaynağı; data/story.json bundan üretilir
├── game_design_doc.md  ilk tasarım belgesi (web döneminden)
├── resources.md        başvuru bağlantıları
└── src/ public/ android/ electron/ dist/ ...   eski web sürümü, kullanılmıyor
```

## 2. Oyun klasörü

```
godot/
├── project.godot       motor ayarları, tuşlar, otomatik yüklenenler
├── scenes/main.tscn    tek sahne: dünya, oyuncu, arayüz
├── autoload/           her yerden erişilen tekil parçalar
├── scripts/
│   ├── economy/        ekonomi zorluğu
│   ├── entities/       oyuncu
│   ├── i18n/           dil katmanı
│   ├── minigame/       mini oyunlar
│   ├── race/           fizik, rakipler, yarışlar ve ligler
│   ├── shop/           tamir aletleri ve işletmeler
│   ├── story/          hikaye motoru ve sahnesi
│   ├── ui/             pencereler ve göstergeler
│   └── world/          dünya, iç mekanlar, insanlar, tabelalar
├── data/               oyunun verileri (JSON)
├── locale/             çeviri şablonu ve kuralları
├── assets/             görseller ve yazı tipleri
├── tools/              görsel, hikaye ve dil üreticileri
└── addons/godot_ai/    editör eklentisi, oyunun parçası değil
```

## 3. Dosyalar

Satır sayıları 27 Aralık 2026 tarihlidir.

### Otomatik yüklenenler (`autoload/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `catalog.gd` | 202 | JSON verilerini yükler, ekonomi düzeyine göre fiyatlar |
| `game_state.gd` | 470 | Oyunun durumu, saat, başlangıç değerleri, kayıt ve yükleme |
| `iso.gd` | 144 | İzometrik denemeden kalan hesaplar |
| `juice.gd` | 72 | Ekran sarsıntısı, uçan yazılar, geçiş kararması |
| `pixel_art.gd` | 366 | Araç, karo ve yol dokularını hazırlar ve bellekte tutar |
| `retro_audio.gd` | 503 | Müzik ve ses efektlerini kodla üretir |
| `scene_router.gd` | 58 | Bölgeler ve iç mekanlar arası geçiş |
| `sim.gd` | 1069 | Tamir, müşteri, çırak, alışveriş, araç alım satımı, hedefler ve gün sonu |
| `underground.gd` | 392 | Araç performansı, dyno, nitro, gece yarışı ve buluşma |

### Ekonomi (`scripts/economy/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `economy.gd` | 64 | Ekonomi zorluğu; bütün fiyat ve kazançlar buradan geçer |

### Oyuncu (`scripts/entities/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `player.gd` | 509 | Oyuncunun yürüyüşü, araca binmesi, sürüşü ve kamera hissi |

### Dil (`scripts/i18n/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `loc.gd` | 110 | Dil katmanı |

### Mini oyunlar (`scripts/minigame/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `mini_games.gd` | 55 | Mini oyun kataloğu: ad -> sahne, iş -> oyun listesi |
| `mini_pit.gd` | 131 | Pit durağı oyunları: ne kadar hızlı biterse durak o kadar kısa sürer |
| `mini_scene.gd` | 140 | Mini oyun sahnesinin temeli |
| `mini_shop.gd` | 294 | İşletme mesaileri: tost, sipariş, para üstü, yıkama, devre, folyo ve pazarlık |
| `mini_workshop.gd` | 487 | Dükkan ve garaj mini oyunları |

### Yarış (`scripts/race/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `car_physics.gd` | 69 | Oyuncunun ve yarış rakiplerinin ortak sürüş fiziği |
| `desert_mile.gd` | 217 | Sarıkum Mili: çölde kapatılmış asfaltta 1 millik yasal drag |
| `drag_run.gd` | 230 | Drag kalkışı: lastik ısıtma, start ağacı, tepki, vites ve düz çizgi |
| `drift_score.gd` | 51 | Pistteki drift gösterisinin puanı |
| `gearbox.gd` | 53 | Beş ileri otomatik şanzıman |
| `motor_garage.gd` | 125 | Lig araçları: karting garajı ve pro drag atölyesi |
| `motor_league.gd` | 330 | Pist kompleksinin dört ayrı ligi: rallikros, karting, düzlük dragı ve pro drag |
| `pit_stop.gd` | 217 | Uzun pist yarışlarının pit kuralları: lastik, yakıt, hasar ve yağmur; pit yolu, kutular ve ekibin işi |
| `race_ai.gd` | 62 | Rakip sürücü |
| `race_car.gd` | 67 | Yarıştaki bir araç: rakip ya da oyuncunun yarış kaydı |
| `race_hud.gd` | 266 | Yarış içi göstergeler: sıra, tur, süre, sıralama listesi, start ışıkları ve uyarılar |
| `race_path.gd` | 146 | Yol ortasından geçen kapalı yarış rotası |
| `race_session.gd` | 488 | Bir yarışın tamamı: grid, geri sayım, turlar, sıralama, temaslar ve bitiş |
| `race_view.gd` | 232 | Yarışın dünyadaki görüntüsü: start çizgisi, asfalt okları, viraj levhaları, bekleyen ve yarışan araçlar |
| `street_league.gd` | 273 | Sokak ligi: üç lig, her birinde yedi sabit rakip ve bir lig ağası |
| `track_day.gd` | 373 | Pist günleri: KoçVadisi Pisti'nde gündüz, bir güne sığan yarış programı |
| `trophies.gd` | 144 | Kupalar ve dükkandaki kupa rafı |

### Dükkan ve işletmeler (`scripts/shop/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `business.gd` | 210 | İşletmelerin kuralları: mesai, itibar, malzeme, arıza, eleman ve gece hesabı |
| `shop_hours.gd` | 18 | Dükkanların kapanış saati (21:00) ve gece açık kalan yerler |
| `workshop.gd` | 68 | Dükkanın alet düzeni: hangi iş hangi alet ya da makineyi ister |

### Hikaye (`scripts/story/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `story.gd` | 309 | Hikaye motoru: ana bölümler, yan hikayeler, mevsim olayları ve kalp sözleri |
| `story_scene.gd` | 264 | Hikaye sahnesi: sinema şeritleri, yer ve saat etiketi, büyük portreli konuşma kutusu, seçenekler ve ödül kartı |

### Arayüz (`scripts/ui/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `android_phone.gd` | 359 | Oyuncunun telefonu: ana ekran, uygulamalar, 4 kasa rengi ve 6 duvar kağıdı |
| `binds.gd` | 179 | Tuş atamaları ve gamepad: hangi iş hangi tuşta, bağlanan aletin türü, cihazda saklama |
| `business_board.gd` | 107 | İşletme penceresinin parçaları: boş dükkanda iş seçimi, senin dükkanında durum kartı ve işler |
| `controls_board.gd` | 152 | Kontroller penceresi: klavye tuşları ve gamepad şeması, yeni tuş atama |
| `corner_minimap.gd` | 254 | Köşe haritası: gerçek groundArt piksel zemini, çatılı binalar, pusula gülü, yönlü oyuncu oku ve yarışta koyu pano |
| `dialogue_box.gd` | 176 | Ekranın altında konuşma penceresi: portre, isim, kalpler ve Sohbet / Hediye / Tezgah sekmeleri |
| `dyno_widget.gd` | 49 | Dyno ekranı: güç ve tork eğrileri canlı çizilir |
| `hud.gd` | 2253 | Oyun arayüzü: göstergeler, menü pencereleri, harita, duraklatma ve giriş ekranı |
| `intro_player.gd` | 499 | Açılış fragmanı: 8 hızlı oyun-içi piksel sanat sahnesi, 144 BPM epik müzik ve logo-menü geçişi |
| `key_cap.gd` | 42 | Bir işin tuşu: klavyede harfli kapak, gamepadde düğme simgesi |
| `league_board.gd` | 187 | Sokak ligi ekranlarının parçaları: lig basamakları, sezon takvimi, puan tablosu, lig ağası ve sonuç afişi |
| `look_studio.gd` | 197 | Görünüm ekranı: berber, giyim, yarış giyim, ayakkabı, gardırop ve ayna; solda canlı önizleme, sağda bölmeler |
| `mile_board.gd` | 92 | Sarıkum Mili ekranının parçaları: afiş, hazırlık listesi, eleme tablosu, sonuç afişi |
| `motor_board.gd` | 142 | Dört pist liginin ekran parçaları: lig afişi, sezon takvimi, parça kartları, sezon sonu afişi |
| `pad_nav.gd` | 166 | Pencerelerde gamepad ile gezinme |
| `pixel_font.gd` | 219 | Oyunun kendi piksel yazı tipi |
| `quest_box.gd` | 100 | Görev kutusu: kapalıyken simge ve bekleyen görev sayısı |
| `quick_button.gd` | 50 | Küçük kısayol düğmesi: tek simge, köşede tuş harfi (yalnızca klavyede) ve isteğe bağlı bildirim balonu |
| `repair_minigame.gd` | 173 | Mini oyun penceresi: başlık, kural, çizilmiş sahne ve sonuç |
| `speedo_widget.gd` | 62 | Sürüş göstergesi: ibre motor devrini, rakam hızı gösterir; vites, nitro çubuğu ve drift puanı |
| `touch_controls.gd` | 227 | Dokunmatik kontroller: solda yön kolu, sağda başparmak yayına dizili düğmeler |
| `track_board.gd` | 158 | Pist günü ekranlarının parçaları: kupa kartları, etap listesi, puan tablosu, günün podyumu |
| `trophy_shelf.gd` | 92 | Kupa rafı ekranı: kupayı tut, istediğin göze bırak |
| `ui_kit.gd` | 247 | Arayüzün ortak parçaları: ahşap pano, emaye düğme, etiket, tuş kapağı, çubuk, simge |
| `ui_prefs.gd` | 34 | Cihaza ait arayüz ayarları (kayıt dosyasından bağımsız): boyut, dinamik gizleme, dokunmatik düzen |
| `vinyl_studio_widget.gd` | 285 | Katmanlı vinil tasarımı: 12 desen, 12 renk, konum, ölçek, açı, saydamlık ve katman sırası |
| `workshop_board.gd` | 108 | Alet ekranının parçaları: ilerleme çubuğu ve iş listesi satırları |
| `world_hints.gd` | 90 | Nesnenin üstünde beliren etkileşim balonları: klavyede tuş kapağı, dokunmatikte işin simgesi |
| `world_map_data.gd` | 26 | Dünya haritasının yer planı; çizen araç da oyundaki pencere de buradan okur |
| `world_map_view.gd` | 138 | M ile açılan dünya haritası: mevsim, gece ve yağmura göre canlı vadi |

### Dünya (`scripts/world/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `person_art.gd` | 686 | Bütün insanlar tek yerden çizilir: oyuncu, kasabalılar, yayalar, kalabalık ve konuşma portreleri |
| `pet_art.gd` | 150 | Sokak ve bahçe hayvanları: kedi, köpek, güvercin, martı ve tavuk |
| `room_view.gd` | 410 | İç mekanlar: eşyaların yeri, dört yöne dönmesi, ara duvarlar, çizim ve katı alanlar |
| `sign_painter.gd` | 172 | Dünyadaki bütün yazıları seçili dilde basar |
| `traffic.gd` | 152 | Bölge trafiği: şeritler, saate göre araba sayısı, takip mesafesi ve kavşakta yol verme |
| `vitals.gd` | 43 | Enerji ve tokluk: uyarılar, tanınan süre ve bayılma |
| `wardrobe.gd` | 104 | Oyuncunun görünümü: kıyafet bölmeleri, dolaptaki parçalar, renkler ve değişimin fiyatı |
| `weather.gd` | 45 | Günün havası; tarihten hesaplanır, kayda yazılmaz |
| `world_mirror.gd` | 204 | Suya ve birikintilere düşen yansımalar, birikintilerin yeri, damla halkaları ve yağmur |
| `world_stage.gd` | 1651 | Dünyanın çizimi ve işleyişi: zemin, nesneler, ışık, trafik, kasabalılar, etkileşim |

### Üretici araçlar (`tools/`)

| Dosya | Satır | İşi |
| --- | ---: | --- |
| `build_story.gd` | 161 | diyalog.md dosyasını okuyup data/story.json üretir |
| `generate_cars.gd` | 452 | Bütün arabalar: üstten (v\_\*) ve yandan (vs\_\*) görünüş, 80x48 ve 80x36 sanat pikseli, burun sağda |
| `generate_desert_ground.gd` | 73 | Sarıkum Mili'nin zemini (desert\_ground, desert\_veg\_summer): kumulların ortasında 1 millik asfalt ve kamp alanı |
| `generate_desert_props.gd` | 324 | Sarıkum Çölü'nün eşyaları (ds\_\*.png): kamp çadırları, kaktüsler, kayalar, vaha, su geçidi, terk edilmiş yapılar |
| `generate_gamepad.gd` | 99 | Gamepad şemaları (Xbox, PlayStation) ve düğme simgeleri |
| `generate_home_ground.gd` | 27 | Ev mahallesinin zemini (home\_ground, home\_veg\_\*, home\_over\_\*) |
| `generate_iso_8dir_and_ui.gd` | 483 | Eski sürümden kalan üretici |
| `generate_iso_sprites.gd` | 1080 | Eski izometrik denemeden kalan üretici |
| `generate_junk_ground.gd` | 28 | Hurdalığın zemini (junk\_ground, junk\_veg\_\*, junk\_over\_\*) |
| `generate_locale.gd` | 149 | Çevrilecek bütün metinleri toplar: kod, data/catalog.json, data/scenes.json, data/story.json ve data/sign\_texts.json |
| `generate_minigame_art.gd` | 413 | Mini oyun sahneleri ve parçaları (assets/ui/mini/\*.png) |
| `generate_motor_cars.gd` | 79 | Yarış kartları (v\_kart\_\*, vs\_kart\_\*): boru şasi, geniş arka slikler, yan havuzlar, sağda motor, sürücü ve kask |
| `generate_plaque.gd` | 27 | Hikaye sonunda sanayi girişine dikilen Altın Anahtar plaketi (ind\_plaque, 40×48): taş kaide, pirinç levha, anahtar kabartması |
| `generate_puddles.gd` | 31 | Yağmur birikintileri (pud\_0-7) |
| `generate_rich_buildings_and_neon.gd` | 815 | Dükkan binaları ve araç altı neon ışıkları |
| `generate_room_props.gd` | 651 | İç mekan eşyaları (i\_\*.png) |
| `generate_room_sides.gd` | 164 | Eşyaların yan (\_l) ve arka (\_b) görünüşleri ile data/room\_facings.json |
| `generate_rooms.gd` | 276 | İç mekanların kabuğu: zemin, duvarlar, kapı eşiği ve zemine düşen gölgeler (room\_&lt;id>.png) |
| `generate_sanayi_ground.gd` | 148 | Sanayi bölgesinin zemini (ind\_ground, ind\_veg\_\*, ind\_over\_\*) |
| `generate_sanayi_props.gd` | 371 | Sanayi bölgesinin eşya sprite'ları (ind\_\*.png) ve yumuşak ışık dokuları |
| `generate_shop_signs.gd` | 182 | Dükkan tabelaları: her iş kolunun kendi biçimi, simgesi ve süsü vardır |
| `generate_stardew_hd_sprites.gd` | 666 | İlk dönem eşya ve bina çizimleri |
| `generate_strip_ground.gd` | 30 | Eski havaalanındaki drag pistinin zemini (strip\_\*) |
| `generate_town_ground.gd` | 36 | Kasaba merkezinin zemini (town\_ground, town\_veg\_\*, town\_over\_\*) |
| `generate_track_ground.gd` | 134 | KoçVadisi Pisti'nin zemini (pist\_ground, pist\_veg\_\*, pist\_over\_\*) |
| `generate_track_props.gd` | 327 | KoçVadisi Pisti'nin eşya sprite'ları (tr\_\*.png): tribün, pit garajları, kule, panolar, seyirciler |
| `generate_trees.gd` | 106 | Ağaçlar: tree\_&lt;tür>\_&lt;mevsim>.png, 48×64 sanat pikseli, gövde dibi (24, 61) |
| `generate_trophies.gd` | 99 | Kupalar (trophies.png: satır = tür, sütun = klas\*3 + derece), üç boy kupa rafı (i\_trophy1-3) ve boy aynası |
| `generate_ui_kit.gd` | 420 | Arayüz parçaları: dokuz dilimli paneller, düğmeler, çubuklar (2 kat kaydedilir), simgeler ve dükkan tabelası zeminleri (1 kat) |
| `generate_valley_ground.gd` | 29 | Vadi yolunun zemini (valley\_ground, valley\_veg\_\*, valley\_over\_\*) |
| `generate_world_map.gd` | 256 | Dünya haritası: kabartmalı vadi, bölgelerin küçük binaları, yollar ve dere; her mevsim ayrı çizilir |
| `generate_zone_props.gd` | 389 | Kasaba, ev mahallesi, hurdalık ve vadi yolunun eşya sprite'ları (z\_\*.png) |
| `import_nb_iso_assets.gd` | 176 | Eski izometrik görselleri keser |
| `pixel_kit.gd` | 252 | Piksel çizim takımı: bölge eşyalarını üreten araçların ortak temeli |
| `pixel_text.gd` | 39 | Tabelalar için 5 piksel yüksekliğinde, Türkçe harfli küçük piksel yazı |
| `slice_nano_banana_iso.gd` | 93 | Eski izometrik görselleri keser |
| `zone_ground.gd` | 604 | Bölge zemini pişirici: her bölgenin ground\_\*.gd dosyası bunu genişletir |

## 4. Veri dosyaları

| Dosya | İçinde ne var |
| --- | --- |
| `data/catalog.json` | parçalar, işler, eşyalar, yemekler, araçlar, modifiye, giyim, işletme türleri, kasabalılar, yarış rotaları |
| `data/scenes.json` | 28 oynanır alan ve dünya haritası: karolar, katı alanlar, binalar, eşyalar, geçişler, trafik yolları, ışıklar |
| `data/story.json` | hikaye sahneleri; elle değiştirilmez, `diyalog.md` dosyasından üretilir |
| `data/sign_texts.json` | tabela yazıları |
| `data/room_facings.json` | hangi eşyanın yan ve arka görünüşü var; `generate_room_sides.gd` üretir |

## 5. Görseller

| Klasör | İçinde ne var |
| --- | --- |
| `assets/sprites/` | arabalar, binalar, zeminler, eşyalar, ağaçlar, kupalar |
| `assets/intro/` | açılış fragmanı aksiyon müziği (`intro_music.ogg`) |
| `assets/ui/kit/` | panel, düğme ve çubuk parçaları |
| `assets/ui/icons/` | simgeler |
| `assets/ui/mini/` | mini oyun sahneleri ve parçaları |
| `assets/ui/signs/` | tabela zeminleri |
| `assets/fonts/` | Nunito ve Silkscreen |
| `assets/shaders/` | `ripple` (dalgalı yansıma) ve `see_through` (arkası görünme); `*_iso` dosyaları eski denemeden kalma |
| `assets/nano_banana_iso/` | eski denemeden kalanlar |

## 6. Üreticileri çalıştırma

Komutlar `godot/` klasöründe çalışır. Yeni görsel ya da sınıf eklendikten sonra Godot editöründe proje bir kez taranmalıdır.

```bash
godot --headless --path . -s tools/generate_minigame_art.gd
```

```bash
godot --headless --path . -s tools/build_story.gd
```

```bash
godot --headless --path . -s tools/generate_locale.gd
```
