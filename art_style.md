# KocValley sanat tasarımı

Bu dosya oyunun görsel kurallarıdır. Projede çalışan herkes (insan ya da yapay zeka) görsel, arayüz, tabela, mini oyun veya metin eklemeden önce bunu okur. **Tasarımda bir şey değişirse aynı işte bu dosya da güncellenir** ve en alttaki değişiklik listesine bir satır eklenir.

## 1. Özet
- **Tür:** üstten hafif eğik bakışlı, sıcak renkli piksel sanatı. Stardew Valley sıcaklığı ile 90'lar ve 2000'lerin modifiye kültürü bir arada.
- **Gündüz** huzurlu kasaba: krem, ahşap, çim yeşili, kiremit. **Gece** sokak yarışı: koyu lacivert, asfalt, neon. **Pist günü** şenlik: damalı, kırmızı-beyaz bordür, flama, tribün.
- Her şey elle yapılmış, biraz kullanılmış ve sevimli görünür. Parlak plastik, düz vektör, degrade, bulanıklık ve gerçekçi doku kullanılmaz.
- Oyun içi bütün dünya ve arayüz görselleri kodla çizilir; yalnızca ana menü/uygulama amblemi (`logo_kocvalley.png` / `icon_512.png`) bu rehberin piksel sanatı ve `#23150e` dış çizgi kurallarına uygun olarak Nano Banana ile üretilir. Gerçek marka logosu eklenmez; araba ve dükkan adları uydurmadır.

## 2. Piksel ızgarası
| Kural | Değer |
|---|---|
| 1 sanat pikseli | 2 dünya pikseli |
| 1 karo | 16 sanat pikseli = 32 dünya pikseli |
| Süzgeç | her yerde `nearest` |
| Dünya görselleri | 1 kat kaydedilir, oyunda 2 kat çizilir |
| Arayüz parçaları | 2 kat kaydedilir, 1 kat çizilir |
| Simgeler | 16×16; ekranda 32, 48 ya da 64 |
| Görünüm | 1280×720 tabanlı, geniş ekranda büyür |

Aynı görselde farklı piksel boyu karışmaz. Döndürme yalnızca araçlarda ve parçacıklarda yapılır.

## 3. Işık, çizgi, gölge
- Işık **sol üstten** gelir: üst ve sol kenar açılır, alt ve sağ kenar koyulaşır.
- Dış çizgi 1 piksel ve koyu kahverengi: `#23150e`. Saf siyah kullanılmaz.
- Açma `#fff0cf` ile, koyultma `#1d1420` ile karıştırılır (`up()`, `dn()`). Bir malzeme 3-4 ton taşır.
- Yer gölgesi yumuşak değil lekeli elipstir, renk `#23150e` ya da `#221d26`, saydamlık 0,2-0,35.
- Doku azdır: birkaç çizik, pas lekesi, yama. Gürültü bütün yüzeye yayılmaz.

## 4. Renkler
**Arayüz ve ahşap**

| Ad | Renk | Yer |
|---|---|---|
| Mürekkep | `#2f1c10` | ana yazı |
| Yumuşak | `#6b4727` | ikincil yazı |
| Krem | `#fff3d6` | koyu zemin üstü yazı |
| Kağıt | `#f3e2bd` / `#fbf1d6` / `#d9bf8d` | pano içi, kart |
| Ahşap | `#4a2b1a` / `#7a4a2b` / `#a56a3c` | çerçeve |
| Demir | `#8d95a1` | köşebent, cıvata |
| Altın | `#f2b83a` | ödül, vurgu |
| Para yeşili | `#1f6f34` | tutarlar |
| Kırmızı | `#b3301f` | uyarı |

**Doğa ve zemin:** asfalt `#48464d`, kaldırım `#aca290`, toprak `#94795a`, arnavut kaldırımı `#b59f7e`, çakıl `#a39886`. Çim ve ağaç mevsime göre `season_variant` ile değişir: ilkbahar çiçekli, yaz koyu, sonbahar turuncu, kış karlı.

**Gece ve yarış:** asfalt pano `#26262f` / `#3a3a46`, camgöbeği `#36e0ee`, pembe `#ef4fb0`, nitro mavisi `#7df9ff`, lamba sarısı `#ffd98a`. Neon yalnızca gece yarışında, modifiye dükkanlarında ve oyuncunun araçlarında olur.

**Pist:** kırmızı `#c43c30`, krem beyazı `#efe8d8`, damalı `#17181d` / `#f4f0e6`, işaret sarısı `#f5d138`.

**Pist bölümleri birbirinden zeminle ayrılır:** ana pist kırmızı-beyaz bordür, karting mavi (`#2f7bbd`) - beyaz bordür ve renkli lastik dizisi, rallikros yarı asfalt yarı teker izli toprak ve saman balyası, drag düz asfalt üstünde şeritlerde koyu lastik izi ve kesik sarı orta çizgi.

**Çöl:** kum `#dcb26c`, kamp toprağı kumdan bir ton koyu, güneşte solmuş asfalt, kumla örtülen beyaz kenar çizgisi. Şenlik renkleri kırmızı, turuncu ve sarı günbatımıdır; gece lamba ve sahne ışığı taşır.

**Lig renkleri:** rallikros `#c9743a`, karting `#2f7bbd`, düzlük dragı `#e0463a`, pro drag `#8a5ac2`. Klas etiketleri: C yeşil, B mavi, A kırmızı.

## 5. Dünya
- **Binalar** önden görünür, renkli kiremit çatı ve taş temel taşır. Her binanın bir ayırt edici eşyası olur.
- **Eşyalar** kullanılmış görünür: yamalı saksı, eğri çit, yağ lekesi. Boş alan bırakılır, yürüme yolu açık kalır.
- **İnsanlar** büyük başlı ve sade yüzlüdür; kişiliği saç, sakal ve kıyafet taşır. Hepsi `PersonArt` ile parçalardan çizilir (saç, sakal, üst, mont, alt, ayakkabı, şapka, kask, eldiven, atkı, gözlük). Mont üstün üstüne biner, içindekinin rengi yakada görünür. Konuşma portresi aynı parçalardan gelir, yani dünyadaki kişiyle portresi hep aynıdır. Yeni kişi için resim değil, parça listesi yazılır.
- **Hayvanlar** (`PetArt`) kedi, köpek, tavuk ve kuşlardır: iri baş, iki tonlu tüy, kısa yürüyüş. Renk ve desen hayvana göre değişir. Sokak hayvanları çimende ve parkta gezer, asfaltta durmaz. Sahipli köpek yalnızca kaldırımda, tasmasıyla ve sahibinin yanında yürür.
- **Ağaçlar** (`tools/generate_trees.gd`, 48×64) yaprak kümelerinden kurulur: üstte açık, altta koyu küme, kenarda tek tük yaprak. Yedi tür vardır: çınar, kavak, çam, meyve, huş, söğüt, akçaağaç. Her türün dört mevsimi çizilir; ilkbaharda meyve çiçek açar, kışın yaprak dökülür, çam karlanır. Bölgenin türleri `world_stage.gd` içindeki `TREES` listesindedir. Rüzgarda tam piksel kayarlar.
- **Araçlar** 80×48 dünya pikselidir, üstten görünüşü yolda, yandan görünüşü menüde kullanılır; ikisi `tools/generate_cars.gd` içindeki aynı gövde tanımından çıkar. Tarz 90'lar ve 2000'lerin başı: köşeli sedan, sivri burunlu kupe, sıcak hatch, geniş kanat, yan etek, iri jant. Bir araba önce siluetinden tanınır, sonra farından ve stopundan. Boya `PixelArt.paint` ile renklenir; cam, lastik ve far boyanmaz. **Neon** üstten bakışta arabanın çevresinde, yandan bakışta yalnızca gövdenin altında, iki tekerin arasında ve yerde parlar. Motosiklet ve scooter üstü açık olduğundan sürerken oyuncunun başı, gövdesi ve gidonu tutan kolları üstten görünür.
- **Doğan SLX** köşeli üç hacimdir: düz kaput, dik ön cam, ince krom ızgara, dikdörtgen far, siyah tampon ve yan çıta. Restorasyon ilerledikçe pası azalır.
- **Pist araçlarında** tavanda beyaz yuvarlak içinde numara vardır, numara hep dik okunur.
- **Kart** küçük ve alçaktır (48×29, pistte rahat sığsın diye): açık boru şasi, yan havuzlar, ön tampon, direksiyon, arkada motor ve zincir, kasklı sürücü. Üstüne numara konmaz, çizimi kapatır.
- **Pro drag arabası** 80×48 çizilir: arkada dev geniş slikler, önde ince lastik, kaputtan taşan kompresör, kuyrukta denge tekeri. Bitişte kırmızı-beyaz çizgili paraşüt açılır.
- **Kupalar** (`tools/generate_trophies.gd`, 14×18): biçim yarış türünü, metal dereceyi (altın, gümüş, bronz), boy ve kaide klası anlatır. En görkemlisi çöl kupasıdır. Raf üç boydur: 4, 10 ve 21 göz.
- **Sarıkum Mili** yalnızca ilkbahar ve yaz şenliğinde doludur: sahne, yemek arabaları, balon, sergi arabaları, yol boyunca seyirci. Şenlik eşyası sahne dosyasında `only` işareti taşır, gölgesini zemin değil oyun çizer. Şenlik dışında yol boş ve sessizdir.
- **Mobilya dört yöne döner** ama resmi çevrilmez: yan ve arka görünüşü ayrı çizilir (`tools/generate_room_sides.gd`: `<ad>_l` önü sola, `<ad>_b` arkadan; önü sağa bakan `_l` görselinin aynasıdır). Saksı ve varil gibi yuvarlak eşya yalnızca aynalanır, halı ve lift gerçekten döner. Yeni eşya eklenince yan görünüşü de çizilir.
- **Oda bölme:** iç mekan ara duvarla bölünebilir (scenes.json `room.parts` ve `room.areas`). Her bölümün döşemesi ve duvar kağıdı ayrıdır; ara duvar üstten kalınlığıyla, kapı boşluğunda alnıyla görünür. Evde yatak odası böyledir.
- **Su birikintileri** (`tools/generate_puddles.gd`, `pud_0`-`pud_7`): yumuşak biçimli tek parça leke, üst kenarı koyu, alt kenarında ince açık çizgi. Yağmurla dolar, sonra yavaşça kurur. Yolda, kaldırımda, betonda ve toprakta olur; çimende ve çölde olmaz.
- **Bayrak** kullanılmaz (damalı yarış bayrağı ve renkli flama serbest).

## 6. Tabelalar
- Tabela **yalnızca dükkanda** olur. Evde, komşuda, dede garajında ve muhtarlıkta tabela yoktur; bina kendi görünüşüyle tanınır.
- Düz levha üstüne yazı yazılmaz. Her iş kolunun kendi biçimi, simgesi ve süsü vardır: berberde dönen direkler, yakıtta pompa, turbocuda salyangoz ve alev, markette meyve kasası ve tente, yarış giyimde kask ve damalı kuyruk.
- Yapı: sol 32 piksel simge (levhadan taşar), orta 8 piksel yazı kadar tekrarlanır, sağ 16 piksel süs. Çizimler `tools/generate_shop_signs.gd`, renk ve yazı payları `scripts/world/sign_painter.gd` içindeki `TRADES`.
- Harfler kabartmadır: altta ve sağda gölge rengi. Yazı resme **basılmaz**, oyun seçili dilde basar.
- Yol levhası, reklam panosu ve pist çadırı tabela değil dekordur; onlarda da yazı `text_c()` ile kaydedilir.

## 7. Arayüz
**Hava:** ahşap ve kağıt; yarışta asfalt ve neon. Sade, az parçalı, dünyayı kapatmayan.

- Ekranda sürekli duran şeyler azdır: sol üstte bölge adı ve görev düğmesi, sağ üstte durum kartı ve altında küçük kısayol düğmeleri, sağ altta küçük harita. **Alt ortada çubuk yoktur.**
- **Kısayol düğmesi:** 44 piksel kare, koyu ahşap zemin, tek simge. Tuş harfi yalnızca klavyede ve köşede küçük durur. Dokunmatikte harf çıkmaz.
- **Görev düğmesi:** kapalıyken simge ve bekleyen görev sayısını gösteren kırmızı balon. Yeni görevde kart 10 saniye açılır, sonra düğmeye küçülür. Dokununca açılır.
- **Tuş işareti nesnenin üstünde çıkar:** küçük balon, tuş kapağı ve kısa ad. Yalnızca o an yapılabilen iş gösterilir. Dokunmatikte tuş kapağı yerine işin simgesi olur.
- **Dinamik arayüz** (varsayılan açık): oyuncu 3 saniye yürüyünce göstergeler çekilir, durunca döner. Hız göstergesi, dokunmatik düğmeler ve nesne üstü işaretler kalır.
- **Dokunmatik düğmeler** yuvarlak pano üstünde simgedir; yürürken solda yön kolu, sürüşte solda sağ/sol yön okları (`←` / `→`), sağda başparmak yayına dizili gaz/fren/nitro/el freni düğmeleri yer alır; yerleri ve boyları oyuncuya göre ayarlanır. En küçük dokunma alanı 64 pikseldir. Düzenleme modunda arayüz panelleri gizlenir, yalnızca üstte küçük çıkış çubuğu ve seçili eşyada döndürme düğmesi kalır.
- Pencere: ahşap çerçeveli kağıt pano (`board`), başlık şeridi (`header`), kartlar (`card*`). Yarış ve yeraltı pencereleri koyu türlerini kullanır (`*_dark`).
- Düğme renkleri: yeşil = onay, kırmızı = çıkış ya da tehlike, altın = önemli seçim, krem = sıradan.
- **Yarış göstergeleri** koyu panodur (`hud_dark`). Sıra ve tur sol üstte, sıralama sağ üstte, uyarı ortadadır. Pitli yarışta sol panonun altına lastik, yakıt ve hasar çubukları eklenir. Drag'da altta yanan ışıklardan oluşan devir göstergesi çıkar (camgöbeği, altın, yeşil = vites anı, kırmızı = geç kaldın), hız kadranı gizlenir.
- Lig ekranı düzeni: üstte lig afişi, altında tek ana düğmeli sıradaki yarış kartı, solda takvim, sağda puan durumu. Parça seviyesi üç küçük kareyle gösterilir.
- Bileşenler `scripts/ui/ui_kit.gd` (`UiKit`) içindedir. Yeni ekran elle stil yazmaz, `UiKit` kullanır. Parçaları `tools/generate_ui_kit.gd` çizer.

- **Portre çerçevesi:** konuşma portresi, çırak kartı, telefon ve mini oyun dahil her portre ahşap ve pirinç köşeli aynı çerçevede durur (`UiKit.portrait`, `UiKit.draw_portrait`). Çerçevesiz portre kullanılmaz.
- **Geri düğmesi:** başka bir pencereden ya da telefondan açılan her ekranda Kapat'ın yanında Geri vardır. Esc ve gamepad'de iptal düğmesi de bir adım geri gider.
- **Gamepad simgeleri:** bağlanan alete göre çizilir; Xbox'ta renkli harf, PlayStation'da şekil (`pad_xb_*`, `pad_ps_*`). Ayarlardaki şema gamepad'in kendisidir, her düğmenin işi çizgiyle yanına yazılır (`tools/generate_gamepad.gd`).

**Yazı:** başlık, etiket ve sayılar `PixelFont` (16 / 24 / 32). İki satırdan uzun açıklama Nunito (15, büyük yazı açıkken 18). Aynı karta en çok iki yazı boyu.

**Görünüş ekranı** (berber, giyim, ayakkabı, yarış giyim, evdeki gardırop ve ayna): solda büyük ve dönebilen önizleme, sağda parça kartları. Kart gerçek karakterin üstünde gösterir; satın alınan parça "Dolabında" yazar. Kıyafetler bölmelere ayrılır, her bölmenin 16×16 simgesi vardır (`Wardrobe.CATS`); gardırop yalnızca alınmış parçaları gösterir. Berberde düğme "Tıraş ol" yazar.
**Dünya haritası** (`scripts/ui/world_map_view.gd`): ahşap masaya serilmiş kabartmalı vadi haritası. Bölgeler kendi küçük binalarıyla görünür, yollar ve dere akar; mevsim, gece ve yağmur haritaya da yansır. Bölge seçilince sağda kartı açılır.
**Kupa rafı:** kupa göze sürüklenir ya da önce kupaya sonra göze tıklanır. Rafa sığmayan "Alt göz"de bekler.
**Açılış fragmanı** (`scripts/ui/intro_player.gd`): oyun açılırken 8 hızlı oyun-içi piksel sanat sahnesi (oto tamir, gece sokak yarışı, pist, pit stop, karting, pro drag, rallikros, Sarıkum Mili çöl yarışı) 144 BPM epik aksiyon müziğiyle (`assets/intro/intro_music.ogg`) akar; ardından `KOÇVADİSİ` logosu ekranın ortasına vurur, sola kayar ve ana menü sağdan sahneye girer. ESC, Boşluk ya da "Jeneriği Geç" ile anında atlanır; giriş ekranından "Jeneriği İzle" ile tekrar oynatılır.
**Köşe haritası** (`scripts/ui/corner_minimap.gd`): her dış bölgenin gerçek pişmiş `groundArt` zemininden üretilir; nehir ve su karoları saydam/siyah boşluk bırakmadan durgun mavi çizilir; `#23150e` çizgili bina çatıları, sağ üstte pusula gülü, yönlü oyuncu oku ve parklı araç işareti taşır. Yarışta otomatik koyu asfalt (`hud_dark`) görünümüne geçer; tıklayınca Dünya Haritasını açar.
**Hikaye sahnesi** (`scripts/story/story_scene.gd`): üstte ve altta siyah şerit, sol üstte bölüm ve yer kartı, altta kağıt konuşma kutusu. Portre konuşana göre solda, oyuncuda sağdadır ve ruh haline göre kaş, göz, ağız değiştirir (`PersonArt.portrait_mood`: sakin, güler, kahkaha, sert, üzgün, şaşkın). Konuşanlar oyuncunun çevresinde durur, yalnızca konuşanın adı yazar. Göstergeler ve bildirimler sahne bitene kadar gizlidir. Seçenekler konuşma kutusunun içinde, uyumlu çerçeve (`inset`) altında numaralı olarak açılır. Sahne sonunda kazancı ve sıradaki işi gösteren küçük bir kart çıkar.
**Görev defteri:** Hikaye, Yan hikayeler ve Hedefler sekmeleri. Sıradaki iş en üstte, bitenler altta yeşil durur.
**Hız göstergesi:** kompakt (`240×116`) düzenle ekranı boğmadan sol altta durur; küçük ibre deviri, sayı hızı, yanındaki kutu vitesi, altındaki pencere km sayacını (çoğu araçta analog tamburlu, lüks/spor araçlarda dijital LCD) ve alt satırda yanıp sönen düşük yakıt ikazlı yakıt çubuğunu gösterir. Sağ üst durum kartında araç yakıtı tekrar edilmez. Vites büyürken devir gözle görülür düşer, sonra toparlar. Takılı olmayan şey yazılmaz; nitro yoksa satırı da yoktur. Sayı görüntüdeki hızla uyuşur: sokakta virajda 50-60, düzlükte 80-110 km/s. Yeni bir yer eklenirse çarpanı `CarPhysics.PLACE_KMH` içine yazılır; hız başka yerde elle çevrilmez.
**İşletme penceresi** (`scripts/ui/business_board.gd`): üstte dükkanın resmi, itibar çubuğu, malzeme kolileri ve son yedi günün karı (yeşil yukarı) ile zararı (kırmızı aşağı). Altında yapılacak işler, her biri tek düğmeyle. Boş dükkanda her iş için ilgilenince ve boş bırakınca beklenen günlük para yan yana yazar. İlgi isteyen dükkanın tabelası üstünde ünlem, kalabalık günde yıldız zıplar.

## 8. Mini oyunlar
- Çizilmiş bir **sahne** olur: motor bloğu, jant, kablo demeti, tezgah. Sahne 300×150 sanat pikselidir ve 2 kat gösterilir; temel sınıf `scripts/minigame/mini_scene.gd`. Yalnızca çubuk ve düğmeden oluşan oyun yapılmaz.
- Kuralı tek cümle anlatır. Fare, klavye ve dokunma ile oynanır. 5-20 saniye sürer.
- Hedef bölge yeşil, tehlike kırmızı, oyuncunun elindeki şey altın ya da krem renktedir. Renkle birlikte biçim de değişir.
- Dönen parçalar (bijon, kasnak, jant) sahne içinde döndürülebilir; "döndürme yok" kuralının istisnası budur (dünyada yalnızca araçlar, halı ve lift döner).
- Pit oyunları aynı kurala uyar ama 5-10 saniyede biter, her pitte başka oyun gelir. Çabukluk pit süresini kısaltır.
- İşletme mesaileri dükkanın kendi yerinde geçer: ahşap tezgah (`bg_counter`), fayanslı yıkama (`bg_wash`), devre levhası (`bg_board`). Müşterisi olan oyunda portre solda durur ve ruh hali yüzünden okunur; kalan müşteri sağ üstte küçük kutularla sayılır.
- Her vuruşta küçük sarsıntı, kıvılcım ya da damla ve ses olur. Sonuç tek satır ve yıldızla verilir.

## 9. Hareket ve efekt
- Hareket az kareli ve keskindir. Arayüz geçişi 0,15-0,25 saniye.
- **Animasyonlu piksel VFX (`scripts/world/fx_art.gd`):** nitro alevi (`fx_nitro`), vites/turbo egzoz patlaması (`fx_backfire`), lastik dumanı (`fx_smoke`), toprak/çöl tozu (`fx_dust`), atölye kaynak/cıvata kıvılcımı (`fx_spark`) ve yarış birinciliği konfetisi (`fx_confetti`) 1× sanat pikselinde kare kare çizilir ve oyunda 2× `nearest` ölçekle oynatılır.
- Uzun dragda hararet çubuğu camgöbeğinden kırmızıya döner; motor kaynarsa kırmızı yazı çıkar.
- Yağmur eğik, ikişer piksellik açık mavi çizgilerdir ve ekranı hafif lacivertler; her damla düştüğü yerde iki karelik sıçrama bırakır, suda ve birikintide halka açar.
- **Yansıma** ayna gibi durmaz. Suya düşen görüntü satır satır tam piksel kayar, akıntıyla kopar, kıyıdan uzaklaştıkça silinir (`assets/shaders/ripple.gdshader`). Kişi, bina, ağaç, lamba, eşya ve araç yansır. Gece lamba, tabela ve far ışığı suda titreyen dikey iz bırakır.
- **Arkası görünme:** oyuncu bina, ağaç ya da büyük eşyanın arkasında kalınca yalnızca çevresi yuvarlak açılır. Kenarı yumuşak geçer ama piksel ızgarasına oturur (`see_through.gdshader`). Yumuşak geçişe yalnızca burada ve ışıkta izin vardır.
- Işık halkası yalnızca lamba, far, neon ve ekranda. Ekran sarsıntısı kısa olur ve ayardan azaltılabilir.
- **Sürüş hissi:** vites geçişinde kamera gidiş yönünde küçük bir itme alır, nitro açılınca daha güçlü bir itme ve ince titreşim, driftte kaymayla artan hafif titreşim olur. Hiçbiri yolu okumayı zorlaştırmaz.
- **Final gecesi:** soluk mavi, yavaş akan sis; yol boyunca elinde fener tutan kasabalılar. Seyirci çimende durur, asfalta basmaz. Yol o gece trafiğe kapalıdır. Kazanılan plaket sanayi girişine dikilir (`tools/generate_plaque.gd`).

## 10. Metin
- Kaynak dil Türkçe. Cümle kısa, sıcak ve doğrudan; kasaba esnafı gibi konuşur.
- **Şapkalı a kullanılmaz:** dükkan, hala, kar, tezgah, kağıt.
- Her metin `Loc.t()` ya da `Loc.f()` ile yazılır. Ayrıntı: `godot/locale/README.md`.

## 11. Yeni görsel eklerken
1. Mevcut dünya parçaları için `godot/tools/pixel_kit.gd` üzerine kurulu bir araç yaz ya da var olanı genişlet (`generate_*_props.gd`, `generate_*_ground.gd`, `generate_room_props.gd`, `generate_shop_signs.gd`, `generate_ui_kit.gd`).
2. Animasyonlu VFX, özel sahne dekoru veya dış kaynaklı piksel sanat varlıkları için `agent-sprite-forge` tabanlı `tools/sprite_forge/kocvalley_forge.py` boru hattını kullan: her çıktı `tools/sprite_forge/palette_locked/palette.json` (48 renkli OKLab KocValley palet kilidi) üzerinden geçirilir ve `pixel_qa.py --strict` (0 yarı saydam piksel, 0 palet dışı piksel) denetiminden geçer.
3. Çalıştır: `godot --headless --path godot -s tools/<araç>.gd` veya `.venv/bin/python tools/sprite_forge/build_assets.py`. PNG dosyası elle düzeltilmez, kaynak betik/spec düzeltilir.
4. Oyunda gerçek ölçüde ekran görüntüsü al: gündüz, gece ve bir uzun dilde.

**Kontrol listesi:** dış çizgi `#23150e` mi · ışık sol üstten mi · piksel boyu tek mi · yanındaki eşyayla aynı doygunlukta mı · yazı resme basılmamış mı · dokunmatikte seçilebiliyor mu · 1280×720'de taşma var mı.

## 12. Değişiklikler
- **2026-12-26:** Rehber oluşturuldu. Dükkan tabelaları iş koluna göre yeniden çizildi, ev ve kurum tabelaları kalktı. Alt çubuk kaldırıldı, tuş işaretleri nesnenin üstüne taşındı.
- **2026-12-26:** Pit stop, rallikros, karting ve iki drag pisti eklendi. Bölüm zeminleri, lig renkleri, kart ve pro drag ölçüleri, yarış göstergeleri, yağmur ve toz kuralları yazıldı.
- **2026-12-26:** Arabalar, kartlar, insanlar, hayvanlar, ağaç ve bitkiler yeniden çizildi. Araç ölçüsü 80×48, kart 60×36 oldu. Saç, sakal ve kıyafet sistemi, kupalar ve raf, Sarıkum Mili şenliği eklendi.
- **2026-12-26:** Hikaye sahneleri, ruh hali portreleri, görev defteri sekmeleri, sisli final gecesi ve plaket eklendi. Vites, nitro ve drift hissi, tasmalı köpek ve yandan neon kuralları yazıldı. Kart ölçüsü 48×29 oldu.
- **2026-12-26:** Hız göstergesi gerçek ölçeğe çekildi. İşletme penceresi, dükkan üstü uyarı simgesi ve yedi yeni mini oyun sahnesi eklendi.
- **2026-12-26:** Hızlı kurgulu oyun-içi piksel sanat açılış fragmanı (`scripts/ui/intro_player.gd`, logo ortaya vurup sola kayarak menüyü açar) ve oyunun `groundArt` zeminine uyumlu pusulalı/yönlü köşe haritası (`scripts/ui/corner_minimap.gd`) eklendi.
- **2026-12-26:** Köşe haritasında nehirler durgun mavi çizilir hale getirildi, hız göstergesi kompaktlaştı, hikaye seçenekleri konuşma kutusu içine çerçeveli taşındı, motosiklette üstten sürücü çizimi eklendi, binalardaki bayrak ve "DEDEDEN TORUNA" alt yazısı kaldırıldı.
- **2026-12-27:** Dokunmatik sürüşte sol/sağ yön okları eklendi, düzenleme modunda arayüz gizleme ve döndürme dokunma koruması eklendi, gece yarışçıları serbest yarışır hale getirildi ve start kenarına Yarış Organizatörü eklendi.
- **2026-12-27:** Dünya haritası ve portre çerçeveleri yenilendi. Mobilyaya yan ve arka görünüş, eve yatak odası ve 20 yeni eşya, giyime mont, eldiven, atkı ve yarış parçaları, piste yarış giyim mağazası eklendi. Su ve birikinti yansımaları, yağmur, arkası görünme, gamepad simgeleri ve Geri düğmesi kuralları yazıldı.
- **2026-12-27:** Ana menüye 16×16 piksel sanat `github` simgesi ve açılışta otomatik güncelleme denetimiyle beliren "Güncelle" düğmesi eklendi.
- **2026-12-27:** Gündüz-akşam-gece geçişleri `Daylight` ile 24 saatlik kesintisiz eğriye alındı; güneşin gün boyu doğudan batıya hareketine göre yönlü bina/ağaç/araç gölgeleri ve akşam lambalarının yumuşak yanması eklendi. Gece sokak yarışçıları komşu sahnelerden sürerek gelip yol kenarına tek sıra park eder; organizatörle yarışa girerken yumuşak kararma-açılma geçişiyle start çizgisine dizilirler.
- **2026-12-28:** Ev, garaj ve tamir dükkanındaki duvar saatleri (`i_w_clock`) oyun saatini 15 dakikalık çeyrek aralıklarla gösteren canlı akrep-yelkovanla çizilir hale getirildi.
- **2026-12-28:** Ana menü ve uygulama logosu (`logo_kocvalley.png`, `icon_512.png`) Nano Banana ile pirinç çerçeveli, 90'lar tuner sedan ve anahtar temalı piksel sanat amblemine yükseltildi.
- **2026-12-28:** `agent-sprite-forge` proje içi `.agents/skills` altında kuruldu; 48 renkli kilitli OKLab KocValley paleti oluşturuldu; 6 animasyonlu piksel VFX (`fx_nitro`, `fx_backfire`, `fx_smoke`, `fx_dust`, `fx_spark`, `fx_confetti`) ve 4 animasyonlu özel dekor (`prop_race_flag`, `prop_hand_flag`, `prop_fest_lantern`, `prop_shop_diag`) `FxArt` üzerinden oyuna bağlandı.
- **2026-12-28:** `UiKit.slider` ahşap-pirinç kaydırma çubuğu (sürüş hassasiyeti ayarı) eklendi; garaj duvar saati diğer duvar nesneleriyle çakışmayacak şekilde yeniden konumlandırıldı.
- **2026-12-28:** Hız göstergesine analog/dijital km sayacı ve yanıp sönen ikazlı yakıt göstergesi eklendi (sağ üst yakıt çubuğu kaldırıldı); yürüme/koşma tozu yalnızca toprak/kum zeminle sınırlandı; yakıt bitince araç yolda kalır ve telefondan çağrılan palet kilitli `prop_tow_truck` çekiciyle animasyonlu olarak Vadi Petrol'e taşınır.
- **2026-12-28:** Tofaş Doğan SLX, Şahin ve Kartal SLX çizimleri (`tools/generate_cars.gd`) yenilendi: arka C/D direği çıkıntı hatası giderildi, Kartal'a büyük bagaj yan camı ve dikey 3 renkli stop, Doğan/Şahin'e eğimli C direği, ızgara ve köşeli yatay 3 renkli Tofaş stopu eklendi.
- **2026-12-28:** Varsayılan Godot Engine açılış ekranı kaldırılarak oyunun sanat diline uygun 640×360 piksel sanat yükleme ekranı (`assets/sprites/boot_splash.png`, `tools/sprite_forge/build_boot_splash.py`) ve Web için ahşap-pirinç canlı ilerleme çubuklu özel HTML kabuğu (`godot/web/shell.html`) eklendi.
- **2026-12-28:** Tüm Tofaş serisi (`dogan_scrap`, `dogan_mid`, `dogan_mint`, `sahin`, `kartal`, `drag_dogan`) C/D sütunu oranları, arka kelebek camı bölmesi ve düz kaput çizgisiyle yeniden çizildi; GitHub ana sayfası için piksel sanat Web oynama düğmesi (`docs/assets/play_web_button.png`) ve dükkan girişinde tıklanarak açılan animasyonlu kargo kutuları eklendi.
- **2026-12-28:** Katmanlı viniller, yarış şeritleri ve karbon kaput `v_*_m` / `vs_*_m` gövde boya maskesine kilitlendi (camlar, lastikler ve farlar asla boyanmaz); tüm modifiye dükkanlarına yandan ve üstten canlı "satın almadan önce dene" önizleme ekranı (`TunerPreviewWidget`) eklendi.
- **2026-12-29:** Harita penceresi **Mahalle Haritası** (`LocalMapView`, dükkan/işletme/etkinlik/yol çıkışı simgeli) ve **Şehir Haritası** (`WorldMapView`) olarak iki sekmeye ayrıldı; haritalardaki büyük portre çerçevesi kaldırılıp yerine portreli kompakt konum işareti (`LocalMapView.draw_player_pin`) konuldu. Pist yarışlarına kırmızı-beyaz yönlü viraj tabelaları ve kullanılmayan düzen kollarını kapatan kırmızı-beyaz yarış bariyerleri, otoyol batı çıkışına eski havaalanı yol bağlantısı ve ahşap-pirinç yol tabelaları, büyük su birikintilerine mavi su sıçrama efekti ve basılı tutmalı yakıt pompası penceresi (`FuelPumpWidget`) eklendi.
