# Kod yapısı

Kodun parçaları, sorumlulukları ve birbirleriyle konuşma biçimi. Dosya listesi için: [yapi-agaci.md](yapi-agaci.md).

## 1. Genel düzen

```
            data/*.json
                 |
              Catalog
                 |
GameState.s <- kurallar (Sim, Underground, scripts/race, shop, story, economy)
     |                              ^
     | sinyaller                    | işlev çağrısı
     v                              |
WorldStage  -- eylem sinyali -->  GameHUD  -->  mini oyun, telefon, pencereler
```

- **Durum tek yerdedir:** `GameState.s` sözlüğü. Kayıt dosyası bu sözlüğün kendisidir.
- **Kurallar durum tutmaz.** `StreetLeague`, `Workshop`, `Business`, `Story` gibi sınıflar statik işlevlerdir; `GameState.s` okur ve yazar.
- **Ekran kural bilmez.** Pencereler kuralı çağırır, sonucu gösterir.

## 2. Sahne ağacı

```
Main
├── WorldStage (Node2D)      dünya, trafik, kasabalılar, yarış görüntüsü
│   ├── WorldMirror katmanları   su, birikinti, yansıma
│   └── Player (Node2D)      yürüme ve sürüş
│       └── Camera2D
└── HUD (CanvasLayer)        göstergeler, pencereler, telefon, mini oyun, hikaye sahnesi, açılış jeneriği
```

## 3. Otomatik yüklenenler

| Ad | İşi |
| --- | --- |
| `Catalog` | JSON verilerini yükler, ekonomiye göre fiyatlar |
| `GameState` | durum, saat, kayıt, bildirim |
| `Sim` | tamir, müşteri, çırak, alışveriş, hedefler, gün sonu |
| `Underground` | araç performansı, dyno, nitro, gece yarışı |
| `SceneRouter` | bölgeler arası geçiş |
| `PixelArt` | araç ve karo dokuları |
| `RetroAudio` | müzik ve efekt üretimi |
| `Juice` | ekran sarsıntısı, uçan yazı, geçiş |
| `Iso` | eski denemeden kaldı, kullanılmıyor |

## 4. Sinyaller

| Kaynak | Sinyal | Ne zaman |
| --- | --- | --- |
| `GameState` | `state_changed` | para, eşya, görev değişti |
| `GameState` | `time_changed`, `day_changed` | dakika ve gün ilerledi |
| `GameState` | `notification_pushed` | ekranda bildirim çıkacak |
| `GameState` | `daily_report_ready` | gün kapandı |
| `SceneRouter` | `scene_loaded` | bölge değişti |
| `WorldStage` | `interact_action_triggered` | oyuncu bir nesneyi kullandı |
| `WorldStage` | `hints_changed` | nesne üstü işaretler değişti |
| `WorldStage` | `race_finished` | yarış bitti, ödül hesaplandı |
| `RaceSession` | `pit_called` | araç pit kutusuna girdi |
| `RepairMinigame` | `finished` | mini oyun kapandı |

## 5. Örnek akış: işletmede mesai

1. Oyuncu kapıda E'ye basar. `WorldStage`, `business_slot` eylemini gönderir.
2. `GameHUD._open_business_modal` pencereyi açar, `BusinessBoard` içini kurar.
3. "Mesaiye başla" `Business.shift_block` ile denetlenir, `MiniGames` bir oyun seçer.
4. `RepairMinigame` oyunu oynatır ve `finished` gönderir.
5. `Business.work(dükkan, puan)` parayı, itibarı, enerjiyi ve saati günceller.
6. Gece `Sim.sleep_and_advance_day`, `Business.settle()` ile günü kapatır; sonuç gün sonu raporuna girer.

## 6. Örnek akış: yarış

1. Lig sınıfı bir `setup` sözlüğü hazırlar: rota, tur, rakipler, ödül.
2. `RaceSession` gridi kurar, `RacePath` rotayı böler.
3. Her karede oyuncu `PlayerController`, rakipler `RaceAI` ile karar verir. İkisi de `Gearbox` ve `CarPhysics` kullanır.
4. Bitişte ilgili lig sınıfının `settle` işlevi puanı ve parayı yazar, `Trophies` kupayı verir.

## 7. Sık yapılan eklemeler

| İstek | Yapılacak |
| --- | --- |
| Yeni tamir işi | `catalog.json` SERVICES'e ekle, `MiniGames.JOBS` listesine oyununu yaz |
| Yeni mini oyun | `MiniScene`'den sınıf türet, `MiniGames.make` içine ekle, çizimini `generate_minigame_art.gd` ile üret |
| Yeni işletme türü | `catalog.json` BUSINESS_TYPE_INFO ve `Business.KINDS` |
| Yeni ev eşyası | `catalog.json` HOME_ITEMS (`room`, `sprite`), `scenes.json` home_interior `props` (varsayılan yeri), çizimi `generate_room_props.gd` ve yan görünüşü `generate_room_sides.gd` |
| Yeni kıyafet | `catalog.json` CLOTHES_CATALOG (`slot`, `cat`, yarış mağazasınınsa `race`), çizimi `person_art.gd` |
| Yeni tuş | `Binds.ACTIONS` |
| Yeni araba | `catalog.json` CAR_MODELS, çizimi `generate_cars.gd` |
| Yeni pencere | `GameHUD` içinde aç, içini ayrı bir `*_board.gd` dosyasında kur |
| Yeni hikaye sahnesi | `diyalog.md`, sonra `build_story.gd` |
| Yeni dil | `locale/<kod>.po` |
| Yeni kayıt alanı | ilgili sınıfın `ensure()` işlevinde varsayılanını ver |

## 8. Yazım kuralları

- Dosya ve değişken adları İngilizce, yorum ve ekran metni Türkçe. Dosyanın ilk `##` satırı ne işe yaradığını anlatır.
- Ekrana çıkan her metin `Loc.t` ya da `Loc.f` ile yazılır. Metinlerde şapkalı a kullanılmaz.
- Para `Economy` işlevlerinden geçer. Hız göstergesi `CarPhysics.kmh` ile yazılır.
- Kimlikler (`biz_town_west`, `oto_yikama`) kayıtta durur, sonradan değiştirilmez.
- Tek satırlık `if a: x; if b: y` yazımından sonra `else` gelmez; `else` içteki koşula bağlanır.
- Görsel ve arayüz için önce [art_style.md](../art_style.md) okunur.

## 9. Bilinen yükler

- `hud.gd` (yaklaşık 2.080 satır) ve `world_stage.gd` (yaklaşık 1.600 satır) büyüktür. Yeni ekranlar ayrı `*_board.gd` dosyalarına yazılmalı, eskiler elden geçtikçe taşınmalıdır.
- Kökteki eski web kodu artık kullanılmaz ama silinmemiştir.
- Otomatik testler projede değildir (bkz. [teknikler.md](teknikler.md), 11. bölüm).
