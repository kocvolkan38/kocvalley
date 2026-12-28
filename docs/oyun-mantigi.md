# Oyun mantığı

KocValley'nin kuralları: gün nasıl geçer, para nereden gelir, yarışlar nasıl işler. Rakamlar "Orta" ekonomiye göredir ve koddan alınmıştır; asıl kaynak her zaman koddur.

## 1. Oyunun döngüsü

Oyuncu dedesinden kalan Koç Oto Tamir'i yeniden ayağa kaldırır. Gündüz tamir eder, akşam yarışır, kazandığını alete, arabaya ve yeni dükkanlara yatırır.

```
tamir ve ticaret  ->  para ve ustalık  ->  alet, araba, işletme
        ^                                          |
        +------------  yarış ve hikaye  <----------+
```

## 2. Zaman, enerji ve gün sonu

- Gerçek 1 saniye oyunda 1,6 dakikadır. Gün 07:00'de başlar. Gün kendiliğinden bitmez: oyuncu yatınca, gece bayılınca ya da sabahı edince biter ve sebebi ekranda yazar.
- Menü, mini oyun ve yarış sırasında saat durur.
- Mevsim 14 gündür. Sıra: ilkbahar, yaz, sonbahar, kış. Yıl ilkbaharda artar.
- Tamir, hurda sökme ve mesai enerji ister. Yemek enerji ve tokluk verir, uyku enerjiyi doldurur.
- **Enerji ve tokluk** %25 ve %10'a düşünce uyarı çıkar. Sıfıra inince 30 saniye tanınır; bu sürede yenip içilmez ya da uyunmazsa oyuncu bayılır. Gece yarısından sonra enerji kendiliğinden erir.
- **Bayılma:** 21:00'den önceyse rastgele birkaç saat geçer, dükkan ve işletmeler bundan zarar görür. 21:00'den sonraysa ertesi sabah uyanılır, bir şey kaybedilmez.
- **Dükkanlar 21:00'de kapanır.** Ev, garaj, kendi dükkanın ve benzinlik açık kalır. Akşam yaya ve trafik azalır.
- **Hava:** her günün havası tarihinden hesaplanır. Yağmur ihtimali ilkbaharda %42, yazın %14, sonbaharda %50, kışın %22'dir. Yağmurda trafik yavaşlar, yolda birikinti oluşur; çöle yağmaz.
- **Çay ocağı:** çay ve simit satılır, ikisi de enerji ve tokluk verir. 21:00'de kapanır.
- Gün kapanınca (`Sim.sleep_and_advance_day`) sırayla şunlar olur: kira ve çırak ücreti düşülür, işletmelerin hesabı yapılır, gün sonu raporu hazırlanır, tarih ilerler, kargo gelir, satılık araçlara teklif çıkar, gece yarışı ve piyasa yenilenir, yeni günün başlangıcında otomatik kayıt alınır (otomatik kayıt yalnızca uyuduktan sonra sabah alınır).

## 3. Tamir dükkanı

- Müşteri aracıyla gelir ve sıraya girer. Dükkan mesai saatleri **09:00–18:00** arasıdır; bu saatler dışında yeni müşteri gelmez, 18:00'de bekleyen müşteriler gün sonu ayrılır. Bekledikçe sabrı azalır, çok beklerse gider.
- 13 iş vardır. Her iş seviye, parça ve bazıları da alet ister. Alet yoksa o müşteri geri döner; kaçan para o aletin kartında yazar.
- İş bir mini oyunla yapılır. Yalnızca 3 yıldızda bahşiş (+%25) kazanılır; 1 ve 2 yıldızda normal ücret ödenir.
- Fiyatı oyuncu belirler. Usta Hasan ve Şimşek Servis'in fiyatları iki günde bir değişir.
- Dükkanın hızı (`shop_momentum`, 5-100) müşteri sıklığını etkiler. İyi iş artırır, ilgisizlik ve kaçan müşteri düşürür.
- Çıraklar mesai saatleri içinde (**09:00–18:00**) çalışır, gündelik alır ve moralleri vardır. Sabah 09:00'da dükkan kapısından yürüyerek içeri girerler, mesai boyunca eşyaların etrafından dolaşarak dükkan içinde gezinip işlere yardım ederler, 18:00'de mesai bitince kapıdan yürüyerek çıkıp giderler. Çırakla sohbet edilebilir, 15 dakikalığına çay almaya gönderilebilir (+22 enerji, +12 tokluk) ya da toplu yedek parça almaya yollanabilir (aynı seferde verilen tüm siparişleri 15 dk sonra tek seferde dükkan girişine bırakır).
- Kargo veya çırakla gelen siparişler dükkan girişinin içine kargo kutusu olarak bırakılır; kutuya tıklanınca/dokunulunca kutu açılma animasyonu oynar, çıkan ürünler ve miktarları sırayla yukarı süzülerek envantere eklenir.

## 4. İşletmeler

Kasabada beş dükkan yeri vardır; üçü başta boştur. Kiralanabilir ya da satın alınabilir. Altı iş kolu vardır ve her birinin uygun olduğu bölge farklıdır.

| İş | Mesai oyunları | Arıza |
| --- | --- | --- |
| Oto yıkama | araba yıkama, cam silme | bozulan pompa |
| Oto elektrik | devre kurma, kablo bağlama | açılmayan test cihazı |
| Kafe ve tost | tost pişirme, sipariş verme | ısınmayan makine |
| Büfe | para üstü, sipariş verme | takılan kepenk |
| Modifiye stüdyosu | folyo kaplama, boya | kopan kayış |
| Oto galeri | pazarlık, cam silme | açılmayan kaput |

**Para iki yoldan gelir**

1. *Mesai.* Dükkan başına günde iki kez, 08:00-21:30 arası. Bir saat ve 9 enerji harcar. Oyundaki puan kasaya giren parayı ve itibarı belirler. İkinci mesai %35 daha az kazandırır.
2. *Gece hesabı.* Dükkan gün boyu kendi satar. Cirosu itibara, malzemeye, arızaya, elemana ve o günün kalabalığına bağlıdır. Kira, 60 TL fatura ve varsa 190 TL eleman gündeliği düşülür.

**İlgilenilmezse**

- Mesai yapılmayan her gün itibar 7 düşer, 15'te durur.
- Her gün bir koli malzeme harcanır. Malzeme bitince ciro %38 azalır.
- Arıza olursa mesai yapılamaz ve ciro %25 azalır. Oyuncu mini oyunla onarır ya da ustaya 260 TL öder.
- Eleman itibarı ortada tutar ve rafı boş bırakmaz ama gündeliğini alır.

**Beklenen sonuç** (Orta ekonomi, kiralık dükkan, 14 günlük ortalama, benzetimle ölçüldü)

| Durum | Uygun yerde | Uygunsuz yerde |
| --- | --- | --- |
| Günde iki mesai | 800 ile 1.650 TL arası kar | 380 TL kar ile 260 TL zarar arası |
| Günde bir mesai | 500 ile 1.130 TL arası kar | çoğunlukla zarar |
| Yalnızca eleman | başabaşa yakın | zarar |
| Boş bırakılırsa | 25 ile 170 TL arası zarar | 185 ile 300 TL arası zarar |

Satın alınan dükkanda kira olmadığı için sonuç günde yaklaşık 300 TL daha iyidir. "Çok zor" ekonomide yalnızca uygun yerdeki ve düzenli ilgilenilen dükkan para bırakır.

Kural dosyası: `godot/scripts/shop/business.gd`. Bütün ayar sayıları dosyanın başındadır.

## 5. Ekonomi zorluğu

| Düzey | Kazanç | Gider | Satış değeri |
| --- | --- | --- | --- |
| Kolay | ×1,5 | ×1,0 | ×1,2 |
| Orta | ×1,0 | ×1,0 | ×1,0 |
| Zor | ×0,65 | ×1,0 | ×0,88 |
| Çok zor | ×0,65 | ×1,35 | ×0,88 |

Bütün para `Economy.earn`, `Economy.cost` ve `Economy.resale` işlevlerinden geçer. Zorluk oyun içinde değişirse kira, ilan ve tarife de yeni düzeye taşınır.

## 6. Araçlar ve sürüş

- 26 model vardır. Her aracın son hızı, ivmesi, yol tutuşu, kondisyonu ve yakıtı vardır.
- Parça, turbo basıncı, motor yazılımı ve dişli oranı bu değerleri değiştirir (`Underground.drive_stats`).
- Şanzıman beş ileri otomatiktir. Vites büyürken güç 0,20 saniye kesilir ve devir düşer.
- Hızlı araç virajda fren ister: dönüş, hız arttıkça yol tutuşla sınırlanır.
- Nitro yalnızca takılı olan araçta çalışır. El freni kaydırır.
- Turbo takılı araçlarda devirle yükselen türbin ıslığı, yüksek devirde gaz bırakınca ve vites geçişlerinde gerçekçi blow-off / flutter sesi duyulur.
- Stok motorlu araçlarda egzoz patlaması ve alev çıkmaz. Motor/egzoz modifiye edildikçe (`Underground.exhaust_mod_level`) yüksek devirli vites geçişlerinde ve yüksek devirde gaz bırakıldığında (overrun) olasılıksal egzoz patlaması ve ayrı bir olasılıkla egzoz alevi oluşur.
- `H` tuşu korna çalar; ses araç türüne göre değişir (scooter, klasik çift ton, spor/tuner, kamyonet/SUV havalı korna, sedan, kart).
- Araç satış noktalarında (OtoNet, İkinci El Oto Pazarı, telefon OtoNet) 2 dakikalık hasarsız ve ücretsiz test sürüşü yapılabilir; test sürüşündeki hasar veya yakıt tüketimi oyuncuyu etkilemez.
- Dış bölgeler arası yol geçişleri karşılıklı kenarlardan bağlanır (soldan çıkınca yeni bölgenin sağından, alttan çıkınca üstünden girilir). Vadi Otoyolu doğudan KoçVadisi Pisti'ne, batıdan Eski Havaalanı (Drag Pisti) yoluna sürerek bağlanır.
- **Çekiş tipi ve su birikintisi fiziği:** Her aracın çekiş düzeni (`AWD`, `RWD`, `FWD`) tanımlıdır. Büyük su birikintilerinden geçerken 4 çeker (`AWD`) araçlar rahatça geçer; arkadan itiş (`RWD`) araçlarda kontrollü hafif arka kayma ve hafif hız düşüşü, önden çekiş (`FWD`) araçlarda hafif önden kayma (understeer) ve hafif hız düşüşü yaşanır (spin atmaz).
- **Kondisyon hasarı ayarı:** Çarpışmalarda aracın kondisyonunun düşmesi ve düşük kondisyonun hız/ivmeyi etkilemesi Ayarlar → Oynanış altından kapatılıp açılabilir.
- **Basılı tutmalı yakıt dolumu:** Vadi Petrol yakıt pompasında düğmeye veya `E`/`Boşluk` tuşuna basılı tutularak yakıt doldurulur; erken bırakıldığında yalnızca o ana kadar dolan litre kadar ücret ödenir.
- **Yaya tepkisi ve kaldırım güvenliği:** Araçla üzerine sürülen yayalar panikleyip (`!`) kenara kaçar; kasabalılar ve Turbo Kaan yol ortasında değil kaldırım ve mekan önlerinde dolaşır.

**Hız göstergesi.** Araba ekranda 80 pikseldir ve gerçekte yaklaşık 4,3 metredir. Gösterge bu orana göre yazar, böylece sayı görüntüyle uyuşur.

| Yer | Pikselden km/s'ye çarpan | Yarışta görülen |
| --- | --- | --- |
| Sokak ve açık dünya | 0,20 | virajda 55-60, düzlükte en çok 90-108 |
| KoçVadisi Pisti | 0,26 | virajda yaklaşık 83, düzlükte en çok 129 |
| Düzlük dragı | 0,42 | |
| Pro drag | 0,46 | |
| Çöl mili | 0,52 | bitişte yaklaşık 300 |

Drag şeritleri ekranda kısaltılmış uzun yollar olduğu için çarpanları büyüktür. Dyno, galeri ve yarış öncesi kartlarında yazan "son hız" aracın uzun, boş düz yoldaki sınırıdır. Fizik bu çarpanlardan etkilenmez.

## 7. Yarışlar

**Sokak ligi** (21:00'den sonra). Üç lig: Mahalle, Sanayi, Gece. Her ligde yedi sabit rakip ve bir lig ağası vardır. Sezonlar 5, 6 ve 7 yarıştır. Puanlar 10, 6, 3, 1. İlk üçe giren lig ağasıyla finale çıkar, onu yenen bir üst lige geçer. Akşam yarış saatinde rakipler sokakta kendi aralarında canlı yarışır; oyuncu start kenarındaki Yarış Organizatörü ile konuşup katıldığında sahne yeniden açılarak tüm araçlar başlangıç çizgisinde start bekler.

**Pist günü** (üç günde bir, kayıt 09:00-21:00). Üç kupa vardır: Halk Günü, Kulüp Kupası ve Vadi Pro Serisi. Bir günde tur yarışı, drift gösterisi ve grid yarışı koşulur. Pist yarışlarında pistin dışına (çim/kaçış alanı) çıkan araç belirgin biçimde yavaşlar; aktif pist düzeni kırmızı-beyaz viraj yön tabelaları ve kullanılmayan kolları kapatan kırmızı-beyaz pist bariyerleriyle işaretlenir. Uzun yarışlarda pit durağı vardır: lastik, yakıt, hasar ve yağmur.

**Pistteki dört lig.** Her birinde C, B ve A klası bulunur.

| Lig | Araç | Biçim |
| --- | --- | --- |
| Vadi Rallikros | kendi araban | asfalt ve toprak, dört yarış |
| KoçVadisi Karting | kiralık ya da kendi kartın | dar pist, beş yarış |
| Düzlük Drag | kendi araban | sekiz sürücü, eleme |
| Pro Drag | drag aracı | eski havaalanı, sekiz sürücü, eleme |

**Sarıkum Mili.** Oyunun en büyük yarışıdır. Gece Ligi sezonunu ilk üçte bitiren davet alır. İlkbahar ve yazın 13. günü koşulur, 16 sürücü elemeyle yarışır, giriş 5.000 TL, birincilik 250.000 TL'dir.

**Rakipler hile yapmaz.** Oyuncuyla aynı fizik denklemini kullanır; farkı arabaları ve sürüş becerileri yaratır. Yalnızca bazı lig ağalarının motoru biraz daha güçlüdür (en çok %7). Kupalar dükkandaki rafta sergilenir, raf dolunca büyür.

## 8. Hikaye ve kasaba

- 10 ana bölüm, 8 yan hikaye, 8 mevsim olayı ve 18 kasabalının kalp sözleri vardır.
- Sahneler koşula bağlıdır: biten iş sayısı, Doğan SLX'in aşaması, alınan alet, kalp düzeyi, lig yarışı, kupa ya da geçen gün.
- Ana hikaye Sisli Viraj'daki final yarışıyla biter. Bazı sahneler kalıcı bir kazanç verir; örneğin Altın Anahtar işletme cirosunu %25 artırır.
- Doğan SLX altı aşamada toplanır.
- Kasabalılara hediye verilir, balık tutulur, hurdalıktan parça sökülür, araba alınıp satılır.

## 9. Ev ve kıyafet

- Ev iki bölümdür: salon ve yatak odası. Yatak odasında yatak, gardırop ve boy aynası vardır. Ev bahçesinden veya garajdan aktif araç **Ev Garajı** içine park edilebilir veya tekrar bahçeye çıkarılabilir.
- Marketten alınan yiyecek ve içecekler doğrudan tüketilmez, çantadaki Kiler bölümüne eklenir; doğrudan yenebilenler Çanta'dan yenebilir, pişirme malzemeleri evde mutfakta kullanılır.
- Tamir dükkanındaki tamir alanı penceresinde **Aracım** sekmesi bulunur; oyuncu kendi aktif aracını tamir edebilir, yağ bakımını yapabilir ve stoktaki parçalarını doğrudan kendi aracına takabilir.
- Harita penceresinde **Mahalle Haritası** (bulunulan bölgedeki işletmeler, dükkanlar, etkinlikler, görevler ve yol çıkışları) ile **Şehir Haritası** sekmeleri bulunur.
- 27 ev eşyası satılır (salon, yatak odası, mutfak, eğlence, duvar). Bir kısmı en yüksek enerjiyi artırır; kitaplık ve maket vitrini tecrübe kazandırır.
- Ev, garaj ve dükkanda eşyalar taşınır ve dört yöne döndürülür. Eşya kapıyı ya da yolu kapatacaksa konmaz. Duvardaki eşya duvarda kalır, dönmez.
- Satın alınan kıyafet gardıropta bölmesine göre durur ve bedava değiştirilir. Seda Moda günlük, Taban Kundura ayakkabı, pistteki **Pole Yarış Giyim** yalnızca yarış kıyafeti satar.

## 10. Tuşlar

Bütün tuşlar ve gamepad düğmeleri Ayarlar > Kontroller ekranından değiştirilir. Bağlanan gamepad Xbox ya da PlayStation olarak tanınır, ekrandaki işaretler ona göre değişir. Aşağıdakiler varsayılan klavye tuşlarıdır.

| Tuş | Yürürken | Sürerken |
| --- | --- | --- |
| W A S D ya da oklar | yürü | gaz, fren, direksiyon |
| E ya da Boşluk | kullan, konuş | Boşluk: el freni |
| F | araca bin | araçtan in (veya test sürüşünü bitir) |
| H | | korna çal |
| Shift | koş | nitro |
| P, M | telefon, harita | telefon, harita |
| B, R | eşya yerleştir, eşyayı döndür | |
| F5, F11, Esc | kaydet, tam ekran, duraklat | aynı |

Dokunmatik ekranda bunların yerini yön kolu ve düğmeler alır; yerleri ayarlardan değiştirilebilir.

## 11. Kayıt

Oyun tek dosyaya yazılır: `user://kocvalley_save_v1.json`. Uyuyunca kendiliğinden, F5 ile elle kaydedilir. Yeni oyunda eski kaydın yedeği `kocvalley_save_v1.onceki.json` adıyla saklanır. Eski kayıtta olmayan alanlar yüklenirken tamamlanır.
