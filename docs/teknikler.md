# Kullanılan teknikler

Oyunun nasıl çizildiği, sürüldüğü ve hızlı tutulduğu.

## 1. Kodla üretilen piksel çizim

- Görsellerin çoğunu `godot/tools/generate_*.gd` betikleri çizer. Bir çizim değişecekse betik değişir ve yeniden çalıştırılır.
- Ortak temel `tools/pixel_kit.gd` dosyasıdır: nokta, dikdörtgen, elips, dış çizgi, ahşap, pas ve yaprak kümeleri.
- 1 sanat pikseli dünyada 2 pikseldir. Dış çizgi rengi `#23150e`. Açık tonlar sıcağa, koyu tonlar mora kayar.
- Rastgelelik sabit tohumludur: betik yeniden çalışınca aynı görsel çıkar.
- İnsanlar ve hayvanlar oyun sırasında parçalardan birleştirilir (`person_art.gd`, `pet_art.gd`) ve bellekte saklanır. Böylece saç, kıyafet ve yüz ifadesi serbestçe karışır.

## 2. Dünyanın çizimi

- Dünya düğümlerden değil, tek bir çizim listesinden oluşur (`world_stage.gd`). Her karede görünen nesneler toplanır, ayak hizasına (y) göre sıralanır ve çizilir.
- Katmanlar alttan üste: su, suya düşen görüntüler, zemin, birikintiler, gölgeler, toplamalı ışık (neon, far, lamba), nesneler, oyuncunun önündekiler, efektler (parçacık, yağmur, yazı).
- Liste karede bir kez hazırlanır (`_collect_items`); çizim, yansıma ve arkası görünme aynı listeyi kullanır.
- Bölge zeminleri önceden pişirilmiş büyük resimlerdir. Bitki ve ağaç örtüsü mevsime göre değişir.
- Ekran dışındaki nesneler listeye hiç girmez.
- İç mekanlar aynı listeyi kullanır; eşya yerleşimi `room_view.gd` dosyasındadır.

**Yansıma** (`world_mirror.gd`, `ripple.gdshader`)

- Pişmiş zeminde suyun yeri saydamdır. Su ve ters çizilen görüntüler zeminin altına konur; kıyı biçimini zemin keser.
- Birikintiler çocuklarını kendi biçimine kırpan bir katmandadır (`clip_children`); yansımalar o katmanın içinde çizilir. Yerleri bölgenin tohumundan gelir, hep aynı çukurlar dolar.
- Gölgelendirici her satırı ayrı kaydırır, kayma tam sanat pikselidir. Kıyıda duranın görüntüsü suyun başladığı yerden iner.
- Gece ışık izleri karanlık örtüsünün üstüne satır satır çizilir ve birikintinin dolu aralığına kırpılır.

**Arkası görünme** (`see_through.gdshader`): oyuncunun gövdesindeki altı noktadan en az ikisi önündeki eşyanın dolu pikseline denk gelirse, öndeki katman oyuncunun çevresinde saydamlaşır.

## 3. Çarpışma

- Motorun fizik gövdeleri yerine katı karo tablosu ve dikdörtgen listesi kullanılır. İkisi de `scenes.json` içindedir.
- Yarışta arabalar kapsül sayılır. İki kapsülün en yakın noktaları bulunur, araçlar ayrılır ve hızları paylaştırılır (`CarPhysics.contact`).

## 4. Sürüş fiziği

- Hız, aracın burnuna göre ileri ve yana olmak üzere ikiye ayrılır. Yana kayma tutunmayla söner. El freni ve toprak tutunmayı azaltır; drift buradan doğar.
- Hız arttıkça dönüş yarıçapı büyür, bu yüzden viraj öncesi fren gerekir.
- Oyuncu ve rakipler aynı `CarPhysics.step` işlevini çağırır.
- Şanzıman hız oranından vites seçer, geçişte gücü keser. Her vites farklı bir devire düşer ve motor sesi vitese göre değişir. İbre motor devrini gösterir.
- Kamera vites ve nitroda kısa bir itme alır, driftte hafifçe titrer.
- Göstergedeki hız fizikten ayrıdır: `CarPhysics.kmh(piksel, yer)` görüntüdeki ölçeğe çevirir. Sayı saniyede yaklaşık 12 kez yazılır, titremez.

## 5. Rakip sürücüler

- Rota, köşeleri yuvarlatılmış ve eşit aralıklı noktalara bölünmüş bir çizgidir. Her noktanın viraj yarıçapı önceden bilinir (`race_path.gd`).
- Rakip ileriye bakar, virajın kaldırdığı hızı hesaplar ve ona göre fren yapar. Düzlükte kendi şeridinde kalır, virajda içe girer, önü kapalıysa yan şeride geçer.
- Beceri değeri virajı ne kadar hızlı alabildiğini belirler.

## 6. Mini oyunlar

- Her oyun `MiniScene` sınıfından türer ve birkaç işlev doldurur: kur, ilerlet, çiz, dokunmayı al, bitir.
- Sahne 300×150 sanat pikselidir ve iki kat çizilir.
- Fare, klavye ve dokunma aynı işlevlere gelir. Klavyede oklar oyunun verdiği noktalar arasında gezer ya da imleci sürer.
- Sonuç 0 ile 1 arası bir puandır. Tamirde bahşişe, pitte süreye, işletmede kasaya ve itibara çevrilir.
- Devre oyununda önce çözüm yolu çizilir, sonra parçalar döndürülür; bu yüzden her bulmaca çözülebilir. 400 tohumla denendi.

## 7. Arayüz

- Bütün pencereler `UiKit` parçalarıyla kurulur. Paneller dokuz dilimli piksel resimlerdir.
- Ekran parçaları ayrı dosyalardadır (`league_board.gd`, `business_board.gd` gibi); `hud.gd` onları açar ve kapatır.
- Oyuncu yürürken göstergeler çekilir, durunca döner.
- Açılan pencereler bir geri yığınında tutulur; Geri düğmesi bir öncekine döner.
- Tuşlar `binds.gd` içinde tanımlanır, cihaza kaydedilir ve `InputMap` buradan kurulur. En son kullanılan alet (klavye, Xbox, PlayStation) işaretlerin görünüşünü belirler. Menülerde gamepad ile gezinme `pad_nav.gd` dosyasındadır.
- Etkileşim işaretleri nesnenin üstünde belirir. Yakında birden çok nesne varsa en yakını seçilir.

## 8. Hikaye üretimi

`senaryo.md` (olay örgüsü) → `diyalog.md` (sahneler) → `tools/build_story.gd` → `data/story.json` → oyun. Diyalog düz metindir; betik hatalı satırı numarasıyla söyler ve hata varsa oyunun dosyasına dokunmaz.

## 9. Çeviri

- Koddaki Türkçe metin aynı zamanda çeviri anahtarıdır. Metinler `Loc.t` ve `Loc.f` ile yazılır.
- `tools/generate_locale.gd` kodu ve verileri tarar, şablonu üretir. Şu an 2.928 metin vardır.
- Tabelalar da seçili dilde basılır (`sign_painter.gd`).
- Uzun diller için ekranlar yapay olarak uzatılmış metinlerle denenir.

## 10. Hız

- Doku, portre ve tabela bir kez üretilir, sonra bellekten kullanılır.
- Küçük harita bölge başına bir kez pişirilir.
- Zemin karoları tek ağda toplanır.
- Yansıma ve arkası görünme yalnızca ekranda su, birikinti ya da öndeki eşya varken çalışır.
- Son ölçüm (geliştirme bilgisayarı, 1280×720, kare sınırı kapalı): kasabada kuru gündüz 93, en ağır durum olan yağmurlu gecede 62 kare.

## 11. Denge ve deneme

- Kurallar arayüzden ayrıdır, bu yüzden ekran açmadan denenebilir.
- Yarışlar otomatik sürücüyle, işletmeler günlük benzetimle ölçülür.
- Bu denemeleri yapan betikler geliştirme sırasında geçici klasörde tutuldu ve **projeye eklenmedi**. Kalıcı olması istenirse `godot/tests/` altına taşınmalıdır.
