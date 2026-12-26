# KocValley — Oyun Tasarım Dokümanı (GDD)

> **Amaç:** Bu doküman, Web (TypeScript + HTML5 Canvas) prototipi tamamlanan **KocValley** projesinin **Godot Engine 4 (GDScript)** ve **Antigravity** ile geliştirilmeye devam edilmesi için tek kaynak referansıdır. Mevcut çalışan kodlar `src/`, tüm pixel-art görseller `public/assets/` altında yer alır.

---

## 1. Oyun Kimliği & Tür
- **Oyun Adı:** KocValley (Kasaba: **KoçVadisi**)
- **Tür:** Cozy Action Sandbox / Yaşam & İşletme Simülasyonu / 2D Pixel-Art RPG (Stardew Valley tarzı)
- **Hedef Platformlar:** Android (**yatay mod / `sensorLandscape`**, ekranda otomatik dokunmatik kontroller), Windows (masaüstü), Web.
- **Sanat Stili:** Stardew Valley esinli sıcak 16-bit pixel-art (`Nearest` texture filter, pixel-snap, Y-sıralı derinlik, mevsimsel renk paletleri, gündüz/gece ışıklandırması, alt neon efektleri).
- **Görsel Varlıklar:** `public/assets/` klasöründe hazır **121 adet PNG** (binalar, 12 standart + 7 adet 90s/2000s tuner aracı, NPC portreleri, ev/dükkan mobilyaları, sokak/sanayi/hurdalık prop’ları, 5 bölgeli dünya haritası, yeni oyun logosu).

---

## 2. Temel Hikaye & İlerleme Döngüsü
- Oyuncu, KoçVadisi sanayi sitesinde dedesinden kalan küçük bir oto tamir dükkanını (**Koç Oto Tamir**) devralan tecrübesiz genç bir ustadır.
- **Başlangıç Durumu:** Küçük bir bütçe (`3.500 TL`), düşük seviye (`Sv. 1`), ulaşımda `50cc Scooter` ve ev garajında kazalı/hurda halde duran **dede mirası 1994 Tofaş Doğan SLX**.
- **Seviye & Uzmanlık İlerlemesi:**
  - **Düşük Seviye:** Yağ değişimi, filtre değişimi, fren balata değişimi, antifriz değişimi.
  - **Orta Seviye:** Akü & buji, lastik & rot balans, debriyaj baskı balata, triger & devirdaim, amortisör/süspansiyon.
  - **İleri Seviye:** Komple motor revizyonu, şanzıman revizyonu, performans modifiyeleri (egzoz, chip tuning, turbo, NOS).
- **Dede Mirası Tofaş Doğan SLX (6 Aşamalı Ev Garajı Restorasyonu):**
  - Ev garajında durur; oyuncu seviye atladıkça ve parça topladıkça 6 aşamada restore eder.
  - **5. aşamada** motor çalışır ve dışarıda sürülebilir hale gelir; **6. aşamada** efsane SLX görünüm ve yüksek performansa ulaşır (satılamaz, aile yadigarıdır).
  - Oyuncu ev garajında da kendi araçlarını tamir/modifiye edebilir.

---

## 3. Açık Dünya Haritası & 5 Bölge (Ayrı Sahneler)
Her bölge ve girilebilir tüm binalar **ayrı sahne** olarak kurgulanır. Tüm binalarda tam duvar çarpışması uygulanır (hiçbir binanın veya eşyanın içinden geçilmez).

1. **Ev Mahallesi (`home_yard` — 42×28):**
   - Girilebilir: **Ev İçi** (yatak, ocak, tost makinesi, fırın, kahve makinesi, buzdolabı, dekorlar) ve **Ev Garajı** (Doğan SLX + ev tamir tezgahı).
   - Gölet, bahçe, komşu evleri, gelen kargo kutularının bırakıldığı kapı önü.
2. **Kasaba Merkezi (`town_center` — 64×44):**
   - Büyük meydan çeşmesi, otobüs durağı, gazete büfesi, gölet, trafik araçları, kaldırımda yürüyen NPC’ler, sevilebilir kedi/köpekler.
   - Girilebilir mağazalar: **Koç Market & Pazar**, **Ayşe Lokantası**, **Berber Salih**, **Kıyafet Butiği**, **Ayakkabı Dükkanı**, **Mobilya Mağazası**, **Beyaz Eşya & Mutfak Mağazası** + **2 Kiralık/Ticari Dükkan** + sokak satıcısı (sabah simit/poğaça, akşam tost/kokoreç).
3. **Sanayi & Modifiye Bölgesi (`industrial_zone` — 66×44):**
   - **Koç Oto Tamir** (oyuncu dükkanı), rakip dükkanlar (**Hasan Oto**, **Şimşek Servis**), **Parçacı Tarık** (anında yedek parça alımı + çıkma parça satışı), **İkinci El Oto Pazarı**, **Çırak İlan Panosu** ve **2 Kiralık/Ticari Atölye**.
   - **4 Ayrı 90s/2000s Tuner Modifiye Dükkanı:**
     1. **Boya Atölyesi** (özel renkler + yarış şeritleri)
     2. **Kaporta & Bodykit** (street lip, widebody, karbon kaput, ducktail & GT kanat)
     3. **Neon & Ses Sistemi** (alt neon / underglow, 8000K Xenon far, bagaj subwoofer)
     4. **Motor & Turbo** (spor egzoz, coilover, twin-turbo, `SHIFT` ile çalışan mavi alevli NOS)
4. **Vadi Yolu & Benzinlik (`valley_highway` — 58×38):**
   - **KoçPetrol** benzin istasyonu + marketi, nehir, piknik alanı, geniş gece yarışı otoyolu ve **1 Kiralık Yol Dükkanı**.
5. **Hurdalık Bölgesi (`hurdalik` — 52×36):**
   - Ezilmiş hurda araç yığınları ve demir tepeleri.
   - **Günlük 3 adet rastgele çıkma parça** düşer (`%20–%95` değişken kondisyon). Bu parçalar civata sökme mini-oyunuyla toplanır; ev garajında tamirde kullanılabilir veya **Hurdacı Rıza** / **Parçacı Tarık**’a satılabilir.
   - Girilebilir: **Hurdacı Rıza’nın Kulübesi** (günlük değişken kondisyonlu parça alım/satımı).
6. **Dünya Haritası (`world_map`):**
   - 5 bölge arası hızlı seyahat ve aktif gece yarışının konum işareti.

---

## 4. Ekonomi, Rekabet & Kiralık İşletmeler
- **Dinamik Fiyatlandırma:** Oyuncu tüm tamir hizmetlerinin fiyatını kendi belirler.
  - Fiyat artarsa müşteriler rakip dükkanlara (Hasan Oto / Şimşek Servis) kaçar, talep düşer.
  - Fiyat çok düşerse talep artar ama parça, kira, elektrik ve çırak giderleriyle geçim zorlaşır.
- **Kiralık / Satılık Ticari İşletmeler:**
  - Haritada 5 ticari dükkan slotu vardır (`ai_open`, `vacant`, `player_rented`, `player_owned`).
  - Esnaf (AI) dükkanları iş yapamadığında kapanıp boşa (`vacant`) düşer.
  - Uzun süre tutulanmayan boş dükkanların günlük kirası her gün düşer (taban kiranın `%50`’sine kadar).
  - Oyuncu kiraladığı/satın aldığı dükkanda ne iş yapacağını seçer: **Oto Yıkama**, **Oto Elektrik**, **Kafe & Tost**, **Büfe**, **Modifiye Stüdyosu**, **Oto Galeri**.
  - **Konum–İşletme Uyumu:** Bölgeyle uyumsuz iş (ör. Kasabada Oto Elektrik) çok az müşteri çeker ve zarar ettirebilir; uyumlu iş (ör. Sanayide Oto Elektrik / Kasabada Kafe) yüksek pasif gelir getirir.

---

## 5. Araçlar, 90s/2000s Tuner, Al-Sat & Gece Yarışları
- **Araç Filosu:** Scooter, Doğan SLX, Hatchback, Sedan, SUV, Spor GT, Pikap, Kargo Van, Klasik Coupe + **7 gerçek 90s/2000s Tuner efsanesi:**
  - `1999 Nissan Skyline GT-R R34`, `1998 Toyota Supra MK4 (2JZ)`, `1995 Mazda RX-7 FD3S`, `1999 Honda Civic Type-R EK9`, `1999 Mitsubishi Lancer Evo VI`, `1996 BMW E36 M3`, `2000 Nissan Silvia S15`.
- **İkinci El Ticaret & Talep Riski:**
  - Sıfır araçlar internetten (**OtoNet**), ikinci el araçlar Sanayi Oto Pazarından alınır.
  - Hasarlı araç ucuza alınıp tamir/modifiye edilerek kârla satılabilir; ancak araç kategorisi talebi 2 günde bir ve mevsime göre dalgalanır (**tutmayan araca para harcayıp elde kalma riski**).
- **Hasar & Yakıt Sistemi:** Çarpışmalarda kondisyon düşer; yakıt sürdükçe azalır ve KoçPetrol’den doldurulur.
- **Gece Yasa Dışı Sokak Yarışları (`21:00–02:00`):**
  - Her gece haritanın rastgele bir bölgesinde start–checkpoint–bitiş rotası açılır.
  - Yarış noktasında alt neonları yanan park halindeki modifiyeli tuner araçlar ve yarışçı NPC’ler buluşur. Giriş ücreti verip dereceye girerek yüksek ödül kazanılır.

---

## 6. Zaman, Mevsimler, Yorgunluk, Yemek & Kişiselleştirme
- **Gece/Gündüz & Takvim:** `07:00–02:00` (gece 02:00’de bayılma cezası). 4 mevsim (İlkbahar, Yaz, Sonbahar, Kış — her mevsim 14 gün).
  - Mevsimler çalışma hızını, enerji tüketimini ve parça/hizmet talebini etkiler (dükkan klima/ısıtıcısı bu cezayı dengeler).
- **Enerji & Tokluk:** Marketten malzeme alıp evde pişirmek (Ocak, Tost Makinesi, Fırın, Kahve Makinesi) en ekonomik yoldur; alternatif olarak Lokanta veya Sokak Satıcısı kullanılabilir.
- **Karakter Özelleştirme:** Berberde saç modeli/rengi/sakal, Kıyafet Butiğinde kombinler, Ayakkabı Dükkanında yürüme hızı artıran ayakkabılar alınır (sprite anında güncellenir).

---

## 7. Çırak Sistemi, Kargo, Dükkan/Ev Özelleştirme & Mini-Oyunlar
- **Çıraklar:** Zeka (hızlı level atlama), Zanaat (kalite & bahşiş), Hız (tamir süresi kısaltma) statlarına sahiptir; günlük maaş ve yemek gideri vardır.
- **Kargo & Teslimat Kuralları:**
  - **Fiziksel mağazadan taşınabilir ürün:** Anında teslim.
  - **Fiziksel mağazadan ağır mobilya/beyaz eşya:** Ertesi sabah kargo kutusu.
  - **Online sipariş (EvModa vb.):** 2 gün kargo süresi.
  - **Yedek parça hız hiyerarşisi:** Parçacı Tarık’a kendin git (**Anında**) > Dükkandan Çırak Gönder (**~15 dk**) > Kurye/Online sipariş (**~45–75 dk**).
  - **Kargo Açma & Serbest Eşya Yerleştirme:** Kargolar Ev/Garaj/Dükkan içinde açılabilir; **`B` tuşu (Yerleştirme Modu)** ile eşyaların yeri serbestçe değiştirilebilir.
- **4 Çeşitli Mini-Oyun:**
  1. Tork Anahtarı Zamanlama Barı (fren/debriyaj/mekanik)
  2. Yağ & Antifriz Dolum Ölçeri (basılı tut–bırak)
  3. Elektrik / ECU Kablo Renk Eşleştirme (akü/buji/chip)
  4. Paslı Civata Hızlı Tıklama Sökümü (hurdalık & Doğan SLX kaporta)

---

## 8. NPC’ler, Hediyeleşme, Ses & Android Telefon Arayüzü
- **Saatlik NPC Programları:** Her NPC günün saatine göre farklı mekanlarda bulunur ve yaşar (senaryo sistemi `src/data/scenarios.ts` ile kolayca genişletilebilir).
- **Hediyeleşme:** NPC’nin sevdiği/sevmediği ürünlere göre hediye verilir; arkadaşlık kalpleri arttıkça kasabada ün artar ve tamir dükkanına müşteri akışı güçlenir.
- **Android Telefon UI:** Gerçek Android telefon ekranı görünümü; 4 tema, 6 duvar kağıdı; uygulamalar: ParçaSepeti, OtoNet, EvModa, Piyasa, GeceYarışı, Sanayiİlan, İşletmeler, Kargolarım, Haritalar, Görevler, Ayarlar.
- **Bölgesel Ses Tasarımı:** Sanayide sanayi ambiyansı, kasabada kasaba sesi, vadide doğa sesi, geçen araçlarda trafik geçiş sesi, kedi/köpek sesleri ve chiptune arka plan müziği.

---

## 9. Godot 4 Portu İçin Mevcut Referans Dosyaları
- Veri & Kataloglar: `src/data/catalog.ts`, `src/data/npcs.ts`, `src/data/scenarios.ts`, `src/data/objectives.ts`
- Veri Tipleri & State: `src/types.ts`, `src/state/gameState.ts`
- Simülasyon & Ekonomi: `src/engine/simulation.ts`
- Haritalar & Çarpışma: `src/world/scenes.ts`
- Oyun Döngüsü & Çizim: `src/engine/game.ts`, `src/art/pixelArt.ts`, `src/art/assets.ts`
- Mini-Oyunlar & Arayüz: `src/ui/repairMinigame.ts`, `src/ui/uiManager.ts`, `src/ui/touchControls.ts`
- Pixel-Art Üretim Scriptleri: `scripts/generate_*.py`
