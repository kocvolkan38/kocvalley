# KocValley diyalogları

Bu dosya oyundaki hikaye sahnelerinin **kaynağıdır**. Burada bir satırı değiştirip aşağıdaki komutu çalıştırınca oyun da değişir:

```
godot --headless --path godot -s tools/build_story.gd
```

Olay örgüsü ve kararların nedeni [senaryo.md](senaryo.md) dosyasındadır.

**Yazım düzeni**

- `## kod | Başlık` bölümü, `### kod | Başlık` sahneyi açar. Kodlar kayıt dosyasında durur, sonradan değiştirilmez.
- `**Kişi** (yüz): söz` konuşmadır. Yüzler: sakin, güler, kahkaha, sert, üzgün, şaşkın (`gözlüksüz` eklenirse gözlük çıkar). `**Sen**` oyuncudur.
- `*metin*` anlatımdır.
- `- [A] cevap {etki}` oyuncunun seçeneğidir. Altına iki boşlukla yazılan satırlar o seçeneğin karşılığıdır.
- `{kazandı}` ve `{kaybetti}` satırları yarış sonucuna göre ayrılır, `{herkes}` ayrımı bitirir.
- Sahne alanları: `Görev`, `Yer`, `Tetik` (`sahne` ya da `kişi`), `Saat`, `Koşul`, `Ver`, `Enerji`, `Ödül`, `Sonra`.
- Koşullar: `iş` (bitirilen müşteri işi), `aşama` (Doğan SLX), `alet`, `kalp kişi`, `lig` (bir lig yarışı), `kupa` (lig atlama), `pist`, `uyku` (önceki sahneden sonra uyumak), `doğan` (Doğan'ı sürmek), `final`, `bölüm`.
- Para ödülleri "Normal" ekonomiye göredir; oyun, seçilen zorluğa göre kendisi çevirir.

---

# Ana hikaye

## c1 | İlk Yağ Lekesi

- Özet: Dedenin kepengini açtın. Muhtar defteri verdi, Ayşe Abla çorba getirdi, Usta Hasan iki hafta süre biçti.

### c1a | Kepenk Açılıyor

- Görev: Sanayideki Koç Oto Tamir'e git, dükkanın kepengini aç.
- Yer: Koç Oto Tamir
- Tetik: sahne repair_shop
- Ödül: xp 20

*Paslı kepenk gıcırdayarak kalkar. İçeriden motor yağı ve eski toz kokusu gelir.*

**Muhtar Kemal** (güler): Günaydın evlat! Nihayet kilit döndü ha? Bu kepengi aylardır kapalı görmek sanayinin tadını kaçırıyordu.

**Muhtar Kemal** (sakin): Dükkanın evrakı burada. Bir de dedenin çekmecesinden şu yağlı defter çıktı. Kim hangi arabayı getirmiş, neresi ağrıyormuş, hepsi içinde.

*Koç Ali Usta'nın Defteri artık sende. Görevlerin bu deftere yazılacak.*

**Ayşe Abla** (güler): Durun durun, aç karnına bismillah denmez! Hoş geldin kuzum, ben lokantacı Ayşe. Mercimek yeni indi ocaktan, bazlaması da yanında.

- [A] Ellerine sağlık Ayşe Abla, tam da acıkmıştım! {ayse_abla +2}
  **Ayşe Abla** (kahkaha): Afiyet bal şeker olsun! Deden de böyleydi, çorbayı görünce İngiliz anahtarını bırakırdı.
- [B] Zahmet etmişsin abla. Önce şu dükkanı bir toparlayayım. {ayse_abla +1}
  **Ayşe Abla** (sert): Olmaz öyle şey! Sanayide aç kalanın eli titrer, somunu yalama yapar. Masaya bırakıyorum, mutlaka ye.

*Yan dükkanın kapısı sertçe açılır. Kapıda kolları kavuşmuş, eli bezli bir usta durur.*

**Usta Hasan** (sert): Demek Ali'nin torunu sensin. Dışarıdaki scooter da senin herhalde.

**Muhtar Kemal** (üzgün): Hasan, ilk günden başlama gözünü seveyim.

**Usta Hasan** (sert): Yalan mı? Ekrana bakıp video izlemekle usta olunmaz. Burada yağ eline siner, tırnağından üç gün çıkmaz. İki haftaya kepengi kapatıp kaçmazsan o zaman konuşuruz.

- [A] İki hafta sonra çayını içmeye gelirim o zaman usta. {hasan_usta +2}
  **Usta Hasan** (şaşkın): Hıh. Dili de dedesi gibi sivriymiş. Göreceğiz bakalım.
- [B] Dedemin adını yere düşürmeyeceğim, göreceksin. {hasan_usta +1}
  **Usta Hasan** (sert): Büyük laf etme yeğen. Bu sanayi çok büyük laf yuttu.
- [C] Haklısın usta, öğrenecek çok şeyim var. {hasan_usta +1}
  **Usta Hasan** (sakin): En azından haddini biliyorsun. Hadi, ilk müşterin yolda, oyalanma.

**Muhtar Kemal** (üzgün): Kusuruna bakma. Dedenle otuz yıl omuz omuza çalıştılar, sonra aralarına kara kedi girdi. Üç iş bitir de yanıma uğra, sanayi seni konuşuyor mu bir bakalım.

### c1b | Sanayi Seni Konuşuyor

- Görev: Kasaba merkezinde ya da sanayide Muhtar Kemal'i bul, ilk işleri anlat.
- Yer: KoçVadisi
- Tetik: kişi muhtar_kemal
- Koşul: iş 3
- Ödül: para 600; xp 50; ün 2; ayrıcalık lokma; kalp muhtar_kemal 1

**Muhtar Kemal** (güler): Gel evlat gel! Balatasını değiştirdiğin adam kahvede üç masa gezdi, "Ali Usta'nın eli geri gelmiş" diye anlattı.

**Sen**: Daha yağ ve balata işi yapıyorum muhtarım.

**Muhtar Kemal** (sakin): Deden de öyle başladı. Al, bu onun ilk takımı. Lokmaların kromu gitti ama dişleri sapasağlam.

*Dedenin lokma takımını aldın. Elin alıştı: müşteri işleri artık daha az enerji istiyor.*

**Muhtar Kemal** (üzgün): Bir de evinin garajında, brandanın altında bir araba yatar. Yıllardır kimse adını anmaz. Sen de usul usul bak olur mu?

## c2 | Brandanın Altındaki Sır

- Özet: Brandanın altından 1994 model bordo bir Doğan SLX çıktı. Torpidoda dedenin notu vardı: önce Rıza'ya uğra.

### c2a | Gece Kuşu

- Görev: Evinin garajına gir, brandanın altındaki arabaya bak.
- Yer: Ev Garajı
- Tetik: sahne home_garage
- Ödül: xp 25

*Gri brandayı çekersin, toz bulutu dağılır. Altında çamurluğu ezik, farı kırık ama hatları hala heybetli bir araba durur: 1994 model bordo Doğan SLX.*

*Torpidodan sararmış bir harita ile katlanmış bir kağıt düşer. Haritada tek bir viraj daire içine alınmış.*

*"Sisli Viraj, 1999. Şasi sağlam, kalbi bekliyor. Bir gün bunu toplayacak el çıkarsa önce Rıza'ya uğrasın. A. K."*

**Sen** (şaşkın): Dede, sen ne sakladın bu arabada?

### c2b | Ölü Demirler

- Görev: Hurdalığa git, Hurdacı Rıza'ya notu göster.
- Yer: Rıza Hurda
- Tetik: kişi hurdaci_riza
- Ödül: xp 25; parça filter_kit 1; parça motor_oil 1

**Hurdacı Rıza** (sert): Yanlış yere geldin evlat. Sıfır parça arıyorsan Parçacı Tarık sanayide. Burada sadece ölü demir var.

**Sen**: Dedemin garajındaki 94 model bordo Doğan için geldim. Notta senin adın yazıyor.

*Rıza'nın elindeki çay bardağı havada kalır. Uzun bir sessizlik olur.*

**Hurdacı Rıza** (şaşkın): Bordo SLX. Demek brandayı kaldırdın. Kimsenin adını anmadığı Gece Kuşu'nu uyandırmaya niyetlisin.

- [A] Bu araba neden kaza yaptı Rıza Amca? Herkes bir şey saklıyor. {hurdaci_riza +1}
  **Hurdacı Rıza** (üzgün): Her sırrın bir zamanı var. Daha anahtar tutalı kaç gün oldu? Önce arabayı ayağa kaldır, sonra konuşuruz.
- [B] Ben sadece dedemin arabasını yeniden yürütmek istiyorum. {hurdaci_riza +2}
  **Hurdacı Rıza** (güler): İyi dedin. Demir çürür ama niyet sağlamsa yeniden can bulur.

**Hurdacı Rıza** (sakin): Al şu yağla filtreyi, donmuş motora ilk ilaç budur. Lazım olanı yığınların dibinde ara, iyi parça hep en dipte kalır. Bir de bundan şimdilik kimseye bahsetme.

### c2c | İlk Nefes

- Görev: Hurdacı Rıza'ya arabanın ilk nefesini aldığını söyle.
- Yer: Rıza Hurda
- Tetik: kişi hurdaci_riza
- Koşul: aşama 1
- Ödül: para 700; xp 60; parça brake_pad 1; kalp hurdaci_riza 1

**Sen** (güler): Pasını temizledim, yağını değiştirdim. Motor kilitli değilmiş Rıza Amca, elle dönüyor.

**Hurdacı Rıza** (şaşkın): Dönüyor ha? Yirmi küsur yıldır yatan motor. Deden her ay gizlice gidip krankı çevirirdi, demek boşa değilmiş.

**Hurdacı Rıza** (sakin): Sırada fren var. Al, bu balata takımını onun için ayırmıştım. Frenini kimseye bırakma, kendi elinle yap. Bu arabanın freni önemlidir.

**Sen**: Neden özellikle freni?

**Hurdacı Rıza** (üzgün): Dedim ya evlat, zamanı var.

## c3 | Sanayide Rüştünü İspat

- Özet: Şimşek Servis'in geri çevirdiği traktörü sen çalıştırdın. Şimşek Kemal bozuldu, Çırak Arda kapıya dayandı.

### c3a | Bilgisayarın Okumadığı Traktör

- Görev: Dükkanına uğra. Kapıda seni bekleyen biri var.
- Yer: Koç Oto Tamir
- Tetik: sahne repair_shop
- Saat: 08:00-20:00
- Koşul: alet 1; aşama 2; iş 8
- Enerji: 12
- Ödül: para 1000; xp 90; ün 4

*Kapıda dumanlar içinde eski bir traktör durur. Yanında Şimşek Kemal, elinde tabletiyle.*

**Şimşek Kemal** (sert): Boşuna uğraşma. Cihazı bağlayacak soketi bile yok. Bu hurdanın yeri müze, benim servisim değil.

**Muhtar Kemal** (üzgün): Hasat kapıda Şimşek. Köylü bu traktörsüz ne yapsın?

- [A] Soketi yoksa sesi vardır. Bir marşa basın bakayım. {simsek_usta +1}
  *Kulağını bloğa dayarsın. Mazot hortumunda ince bir hava tıslaması var. Bir kelepçe sıkarsın, motor tok tok çalışır.*
- [B] Müze dediğin şey bu vadiyi doyuruyor Şimşek. {muhtar_kemal +1}
  *Mazot hattını elinle takip edersin. Çatlamış bir kelepçe hava emiyormuş. Değiştirirsin, motor tok tok çalışır.*

**Muhtar Kemal** (kahkaha): Hay eline sağlık! On dakikada, tek kelepçeyle!

**Şimşek Kemal** (sert): Şans. Eski kafayla bir iki iş daha tutarsın, sonra müşteri hız ister.

*Şimşek Kemal gider. Kapının kenarında tabure taşıyan bir genç, demin beri her hareketini izliyormuş.*

**Çırak Arda** (şaşkın): Usta, ben çay ocağından Arda. Ne olur beni yanına al. Dört yıldır tabure taşıyorum, elime bir kere anahtar verseler dünyalar benim olur.

- [A] Panoya adını yazdır Arda, seninle konuşacağız. {cirak_arda +2}
  **Çırak Arda** (kahkaha): Yazdırdım bile usta! İlk günden beri orada!
- [B] Önce şu yeri bir süpür, elinin düzenini göreyim. {cirak_arda +1}
  **Çırak Arda** (güler): Süpürge nerede usta? Buldum! Adımı panoya da yazdırdım, haberin olsun!

*Arda artık çırak panosunda. İstersen işe alabilirsin.*

## c4 | Gece 21:00'den Sonra

- Özet: Memo'nun tezgahından gelen sesin peşine düştün. Berk'in diferansiyelini topladın, asfaltın üçlüsü seni aralarına aldı.

### c4a | İkinci Vardiya

- Görev: Akşam 18:00'den sonra meydanda Sokakçı Memo'nun tezgahına uğra.
- Yer: Memo'nun Tezgahı
- Tetik: kişi memo_satici
- Saat: 18:00-26:00
- Ödül: xp 25; kalp memo_satici 1

**Sokakçı Memo** (kahkaha): Oo kimler gelmiş! Usta, mesai bitti mi? Yarım ekmek bol kimyonlu yapayım, yağ elinde kalmasın midene insin!

*Uzaktan tiz bir turbo ıslığı, ardından lastik sesi gelir.*

**Sokakçı Memo** (güler): Duydun mu? Kasabanın ikinci vardiyası başlıyor. Emre'nin tayfası her akşam vadi yolunda toplanır. Bir uğra, ama Nuri Amca'ya yakalanma.

**Sen**: Nuri Amca kim?

**Sokakçı Memo** (güler): Emekli trafik komiseri. Her şeyi bilir, hiçbir şeyi görmez. Dedenin satranç arkadaşıydı, sana kıyamaz.

### c4b | Berk'in Diferansiyeli

- Görev: Akşam 20:00'den sonra vadi yolunda Yarışçı Emre'yi bul. Çantanda bir debriyaj takımı olsun.
- Yer: Vadi Yolu
- Tetik: kişi yarisci_emre
- Saat: 20:00-26:00
- Ver: clutch_kit 1
- Enerji: 14
- Ödül: para 1800; xp 90

*Farları açık üç araba yarım daire park etmiş. Berk arabasının altında söylenir, Kaan kaputa yaslanmış çekirdek çitler.*

**Yarışçı Emre** (sert): Burası çay bahçesi değil. Yolunu mu şaşırdın?

**Driftçi Berk** (üzgün): Emre bırak şimdi onu! Diferansiyel yine kilitledi, yarınki buluşmaya yetişmeyecek bu araba!

**Turbo Kaan** (kahkaha): Dur dur, bu Koç Ali Usta'nın torunu değil mi? Hani scooterla sanayiyi turlayan!

*Emre'nin yüzündeki sert ifade bir an kaybolur.*

**Yarışçı Emre** (şaşkın): Ali Usta'nın torunu musun? Deden bu vadide direksiyonu en temiz tutan insandı. Ama soyadı burada bilet kesmez.

**Yarışçı Emre** (sakin): Tamircisin madem, göster kendini. Gece yarısından önce şu arabayı yürüt. Yürütürsen bizdensin.

- [A] Kriko getirin, feneri de biriniz tutsun. {driftci_berk +2; yarisci_emre +1}
  **Driftçi Berk** (kahkaha): Lafa bak! Feneri ben tutuyorum usta, buyur!
- [B] Karşılığında bana gece yarışlarının düzenini anlatacaksınız. {turbo_kaan +2; yarisci_emre +1}
  **Turbo Kaan** (kahkaha): Tam sanayi esnafı çıktı bu! Sevdim seni.

*Getirdiğin debriyaj balatalarını kilitli diferansiyele uydurursun. İki saat sonra Berk'in arabası boş alanda kusursuz bir daire çizer.*

**Yarışçı Emre** (güler): Tamam. Üç lig var: Mahalle, Sanayi, Gece. Her gece 21:00'de bir yarış olur, yerini haritadan görürsün. Kimse kimseye vurmaz, vuran bir daha gelmez.

### c4c | Bizdensin

- Görev: Mahalle Ligi'nde bir yarış bitir, sonra Yarışçı Emre ile konuş.
- Yer: KoçVadisi
- Tetik: kişi yarisci_emre
- Koşul: lig 1
- Ödül: para 1200; xp 80; parça body_kit_parts 1

**Yarışçı Emre** (güler): Seni izledim. Virajda frene geç basıyorsun ama çizgini bozmuyorsun. Bunu kimden öğrendin?

**Sen**: Kimseden. Elim kendi gidiyor.

**Yarışçı Emre** (üzgün): Deden de aynen böyle söylerdi.

*Emre bir şey söyleyecek gibi olur, vazgeçer.*

**Yarışçı Emre** (sakin): Garajdaki Doğan'ı duydum. Kaportası için şu saç takımını al. Bizden olsun. Kaportayı da kahvedeki Cemil Usta'ya sor, vadide ondan iyisi yok.

## c5 | Fırça'nın Dönüşü

- Özet: Cemil Usta küstüğü mesleğe Doğan için döndü. Ezik çamurluk ona bir şey fısıldadı: bu araba duvara frensiz girmiş.

### c5a | Kahvedeki Usta

- Görev: Gündüz KoçVadisi Lokantası'nda oturan Cemil Usta ile konuş.
- Yer: KoçVadisi Lokantası
- Tetik: kişi cemil_usta
- Ödül: xp 30

**Cemil Usta** (sert): Boya işi mi? Ben o defteri kapattım. Fırın borca gitti, fırça da çöpe.

**Ayşe Abla** (güler): Yalan söylüyor kuzum. Fırçası cebinde, her sabah masada kurutuyor.

- [A] Usta, araba 94 model bordo bir Doğan SLX. {cemil_usta +2}
  **Cemil Usta** (şaşkın): Bordo SLX mi? O rengi Ali'ye ben karmıştım. Üç gün uğraştım tutturana kadar.
- [B] Senin gibi bir ustanın kahvede oturması yazık değil mi? {cemil_usta +1}
  **Cemil Usta** (üzgün): Yazık tabii. Kimin arabası bu? Ali'nin mi? O bordoyu ona ben karmıştım.

**Cemil Usta** (sakin): Sen sacı düzelt, şasiyi doğrult, ben gelir bir bakarım. Macun sürme! Macun yalan söyler, sac söylemez.

### c5b | Sac Yalan Söylemez

- Görev: Doğan'ın kaportasını bitir, sonra garajda Cemil Usta'yı dinle.
- Yer: Ev Garajı
- Tetik: sahne home_garage
- Koşul: aşama 3
- Ödül: xp 60; kalp cemil_usta 1

*Cemil Usta parmaklarını çamurluğun iç kıvrımında gezdirir, sonra yere çömelip uzun uzun bakar.*

**Cemil Usta** (şaşkın): Tuhaf. Frene basan arabanın burnu yere kapanır, ezik aşağıdan başlar. Bu dümdüz girmiş.

**Sen**: Yani?

**Cemil Usta** (sert): Yani bu araba duvara çarparken hiç yavaşlamamış. Ali Usta gibi adam frene basmaz mı? Basmış da tutmamış.

*Garajda bir süre yalnızca ampulün cızırtısı duyulur.*

**Cemil Usta** (üzgün): Herkese "hata bendeydi" dedi. Değilmiş işte. Bunu kim biliyorsa yıllardır içinde taşıyor.

### c5c | Doğru Bordo

- Görev: Modacı Seda'ya döşeme kumaşını ve bordo tonunu sor.
- Yer: Seda Moda
- Tetik: kişi terzi_seda
- Ödül: para 900; xp 70; parça suspension_kit 1; kalp terzi_seda 1

**Modacı Seda** (güler): Doksanlar döşemesi mi? Bir dakika, bende o kumaşın son topu var. Kareli, ortasında ince kırmızı iplik.

**Modacı Seda** (sakin): Cemil Usta bordoyu bana da anlattı. "Vişne değil, şarap değil, akşam güneşi vurmuş kiremit" dedi. Adam şair, haberi yok.

- [A] Döşemeyi aslına uygun yapalım, dedem görse tanısın. {terzi_seda +2}
  **Modacı Seda** (güler): Tanıyacak. Dikişi bile aynı sıklıkta atacağım.
- [B] Aslına uysun ama biraz da benden bir şey olsun. {terzi_seda +2}
  **Modacı Seda** (kahkaha): İşte bunu seviyorum! Tavan döşemesine küçük bir yıldız işlerim, sadece sen bilirsin.

**Modacı Seda** (sakin): Kumaş hazır olunca haber veririm. Bu arada Tarık'ın bana borcu vardı, amortisör takımıyla ödedi. Ben ne yapayım amortisörü, al götür.

## c6 | Kırık Pirinç Somun

- Özet: Rıza yirmi küsur yıldır sakladığı fren rekorunu verdi. Usta Hasan'la yüzleştin; suçlu o değildi, anahtarı o gece ortada kalmıştı.

### c6a | Çelik Kutu

- Görev: Hurdacı Rıza'nın güvenini kazan, sonra fren meselesini ona sor.
- Yer: Rıza Hurda
- Tetik: kişi hurdaci_riza
- Koşul: aşama 4; kalp hurdaci_riza 4
- Ödül: xp 60

**Sen** (sert): Rıza Amca, Cemil Usta çamurluğa baktı. Fren tutmamış. Zamanı geldi mi artık?

*Rıza kapıyı kilitler, sobanın arkasından küçük bir çelik kutu çıkarır.*

**Hurdacı Rıza** (üzgün): Kaza sabahı çamurun içinde buldum. Fren hortumunun pirinç rekoru. Bak dişlerine, kendi kendine gevşememiş, biri anahtarla açmış.

**Hurdacı Rıza** (üzgün): Ali'ye götürdüm. "Sakla" dedi. "O şirket bir daha bu vadiye göz dikerse çıkarırsın. Dikmezse bir gün torunum gelir, ona verirsin."

- [A] Bunca yıl nasıl taşıdın bunu tek başına? {hurdaci_riza +2}
  **Hurdacı Rıza** (sakin): Taşımadım evlat, o beni taşıdı. Al artık, sırtım rahat etsin.
- [B] Bu ağız ölçüsü sıradan bir anahtara benzemiyor. {hurdaci_riza +1}
  **Hurdacı Rıza** (sert): Benzemez. Vadide o ölçü tek kişide vardı. Usta Hasan'ın duvarında.

**Hurdacı Rıza** (sakin): Hasan'a gitmeden önce iki kere düşün. Bazı sorular sorulduktan sonra geri alınmaz.

### c6b | Usta Hasan'ın Tezgahı

- Görev: Öğleden sonra Usta Hasan'ın dükkanına git, somunu masaya koy.
- Yer: Usta Hasan'ın Dükkanı
- Tetik: kişi hasan_usta @rival_hasan
- Saat: 14:00-18:30
- Ödül: xp 90; ayrıcalık hasan; parça engine_parts 1

**Usta Hasan** (sakin): Kapatıyorum yeğen. Yağın mı bitti?

*Pirinç somunu masanın ortasına bırakırsın. Metalin sesi dükkanda yankılanır. Usta Hasan'ın eli havada kalır.*

**Usta Hasan** (şaşkın): Bunu nereden buldun?

**Sen** (sert): Rıza 1999 gecesinden beri saklıyormuş. Doğan'ın arka fren rekoru, biri bilerek gevşetmiş. Ve bu ölçü yalnız senin duvardaki anahtara uyuyor.

*Usta Hasan gözlüğünü çıkarıp masaya koyar. İlk kez yaşlı görünür.*

**Usta Hasan** (üzgün): Demek sen de benden şüphelendin. Otuz yıllık kardeşimin frenine dokunur muyum ben?

**Usta Hasan** (sert): O gece tartıştık, doğru! Çünkü direksiyona ben geçmek istedim. "Ali, dizin ağrıyor, bırak ben süreyim" dedim. Beni garajdan çıkarıp kapıyı yüzüme kapattı.

**Usta Hasan** (üzgün): "Senin küçük kızın evde bekliyor Hasan" dedi. "Bu riski ben alırım." Ben de sinirden takımı tezgahta bırakıp kahveye yürüdüm. Dükkanın kapısı açıktı. Sabah o anahtar yerinde yoktu.

- [A] Özür dilerim usta. O gece senin canın da dedem kadar yanmış. {hasan_usta +3}
  **Usta Hasan** (üzgün): Geçti evlat. Deden bana hiç küsmedi. Ben kendime küstüm, onu durduramadım diye.
- [B] O açık kapıdan kim girdi usta? {hasan_usta +2}
  **Usta Hasan** (sert): O akşam sanayide takım elbiseli şirket adamları vardı. Bir de borçtan başını kaldıramayan biri. Adını günahını almadan söylemem.

**Usta Hasan** (sakin): Motoru getir. Ali'nin yarım bıraktığını beraber bitireceğiz. Şu piston takımını da onun için saklamıştım. Bu sefer kapı kilitli olacak.

*Usta Hasan motor sırlarını açtı: motor ve şanzıman işlerinde daha çok bahşiş alacaksın.*

### c6c | Tutanakta Yazmayan

- Görev: Nuri Amca'yı bul, 1999 kazasını sor.
- Yer: KoçVadisi
- Tetik: kişi nuri_amca
- Ödül: para 1500; xp 80; kalp nuri_amca 1

**Nuri Amca** (sakin): Geleceğini biliyordum. O geceki tutanağı ben tuttum. Şah mı, at mı?

*Önündeki satranç tahtasını sana doğru iter.*

- [A] At. Kimsenin beklemediği yerden gelir. {nuri_amca +2}
  **Nuri Amca** (güler): Deden de atı severdi. Beni kaç kere köşeden mat etti.
- [B] Bana tutanağı anlat Nuri Amca. {nuri_amca +1}
  **Nuri Amca** (sakin): Sabırsızsın. Deden de öyleydi, hep vezirle açardı.

**Nuri Amca** (üzgün): Yolda tek metre fren izi yoktu. "Fren tutmadı mı Ali?" dedim. "Hata bende, öyle yaz" dedi. Israr ettim, "Yazarsan bir gencin hayatı biter" dedi.

**Sen** (şaşkın): Bir genç mi? Kim?

**Nuri Amca** (üzgün): Söylemedi. Ama hastane kapısında üç gün bekleyen iki çocuk vardı. Emre ile Berk. Deden o duvarı onlara çarpmamak için seçti. Bunu bil yeter.

## c7 | Karanlıktaki Kıvılcım

- Özet: Zeynep tesisatı yenilerken torpidonun arkasında bir kaset buldu. Dedenin sesi, Galerici Selim'in adını söyledi.

### c7a | Lehimci

- Görev: Sanayideki Yıldız Elektrik'in önünde Lehimci Zeynep ile konuş. Çantanda bir akü ve buji seti olsun.
- Yer: Yıldız Elektrik
- Tetik: kişi lehimci_zeynep
- Koşul: aşama 5
- Ver: battery_plugs 1
- Ödül: xp 50

**Lehimci Zeynep** (sakin): Motor yürüyor ama farlar göz kırpıyor, değil mi? Sokaktan geçerken duydum. Şarj dinamosu şarkı söylüyor.

**Sen** (şaşkın): Bunu sesinden mi anladın?

**Lehimci Zeynep** (güler): Usta Hasan kulağıyla motor dinler, ben kablo dinlerim. Büyük şehirde bin satır kod yazıyordum, kimse yüzüme bakmıyordu. Burada röle değiştiriyorum, dua ediyorlar.

- [A] Tesisatı baştan döşeyelim. Yarım iş istemem. {lehimci_zeynep +2}
  **Lehimci Zeynep** (güler): İşte benim müşterim! Her kabloyu ayrı renk çekeceğim.
- [B] Farlar yansın yeter, gerisi idare eder. {lehimci_zeynep +1}
  **Lehimci Zeynep** (sert): "İdare eder" diyen arabalar gece yolda kalır. Baştan döşüyorum, itiraz istemem.

**Lehimci Zeynep** (sakin): Akü sende, kablo bende. Akşam garajına gelirim, torpidoyu sökmemiz lazım.

### c7b | Torpidonun Arkası

- Görev: Akşam evinin garajında Zeynep'e yardım et.
- Yer: Ev Garajı
- Tetik: sahne home_garage
- Saat: 17:00-26:00
- Ödül: xp 50

**Lehimci Zeynep** (şaşkın): Dur, fenere bak hele. Torpidonun arkasında bantlanmış bir şey var.

*Sarı bir koli bandının altından eski bir kaset çıkar. Üzerinde kurşun kalemle tek kelime: "Torunuma."*

**Sen** (şaşkın): Bu dedemin yazısı.

**Lehimci Zeynep** (üzgün): Bant rutubet görmüş, böyle çalarsak kopar. Önce temizlemek lazım. İspirto, pamuk, bir de çalışan eski bir teyp kafası. Bakkal Ahmet'in deposunda vardır, o hiçbir şeyi atmaz.

### c7c | Hiçbir Şeyi Atmayan Adam

- Görev: Bakkal Ahmet'ten eski teybi iste.
- Yer: Bereket Market
- Tetik: kişi bakkal_ahmet
- Ödül: xp 30; kalp bakkal_ahmet 1

**Bakkal Ahmet** (güler): Teyp mi? Var tabii. Karım "at şunları" dedi, "bir gün biri gelir" dedim. Yirmi beş yıl bekledim, haklı çıktım!

- [A] Borcum ne kadar Ahmet Abi? {bakkal_ahmet +1}
  **Bakkal Ahmet** (güler): Borç mu? Eve gidip "bak, lazım oldu" diyeceğim. Ondan büyük kazanç mı olur?
- [B] Yengeye benden selam söyle, haklıymışsın. {bakkal_ahmet +2}
  **Bakkal Ahmet** (kahkaha): Söylerim! Hatta gel sen söyle, bana inanmaz!

*Eski teybi, ispirtoyu ve pamuğu aldın.*

### c7d | Torunuma

- Görev: Akşam garajda kaseti dinle.
- Yer: Ev Garajı
- Tetik: sahne home_garage
- Saat: 17:00-26:00
- Ödül: para 2000; xp 120; kalp lehimci_zeynep 1

*Zeynep bandı pamukla siler, kaseti yerine oturtur. Cızırtı, bir öksürük, sonra tanıdık bir ses.*

**Koç Ali Usta**: Torunum, bunu dinliyorsan arabayı yürütmüşsün. Aferin. Demek inadın bana çekmiş.

**Koç Ali Usta**: Kazadan bir ay sonra dolduruyorum bunu. O gece frenim boşaldı. Kimin yaptırdığını biliyorum. O somunu masaya koydum, "Sanayiden elinizi çekin, ben de susayım" dedim. Çektiler.

**Koç Ali Usta**: Garajın anahtarını onlara veren çocuk ise borca batmıştı, ne yapacaklarını bilmiyordu. Hastaneye geldi, kapıda ağladı. Adını yazdırsam ömrü biterdi. Yazdırmadım.

*Bantta uzaktan ikinci bir ses duyulur: "Ali Usta, geçmiş olsun demeye geldim. Ben, Selim."*

**Lehimci Zeynep** (şaşkın): Selim mi? Galerici Selim mi?

**Koç Ali Usta**: Ona kızma. Ama borcunu da unutturma. Ha, bir de Hasan'a söyle, kapıyı yüzüne kapattığım için hakkını helal etsin.

*Teyp "tık" diye durur. Garajda uzun süre kimse konuşmaz.*

## c8 | Selim'in Borcu

- Özet: Selim her şeyi anlattı ve sözünü tuttu: parçaların artık daha ucuz. Aynı gün Büyük Gece Yarışı duyuruldu.

### c8a | Selim'in İtirafı

- Görev: Akşamüstü oto pazarında, el ayak çekilince Galerici Selim'e kaseti dinlet.
- Yer: İkinci El Oto Pazarı
- Tetik: kişi galerici_selim @industrial_zone
- Saat: 17:00-19:30
- Ödül: xp 110; ayrıcalık selim

*Teybi kaputun üstüne koyup tuşa basarsın. Selim gülerek dinlemeye başlar. Kendi sesini duyunca güneş gözlüğünü çıkarır.*

**Galerici Selim** (şaşkın, gözlüksüz): Ali Usta bunu kasete mi çekmiş? Demek baştan beri biliyordu.

**Sen** (sert): Seni kimseye söylememiş Selim. Neden yaptın?

**Galerici Selim** (üzgün, gözlüksüz): Gençtim, ahmaktım. Borcum boyumu aşmıştı. "Yedek anahtarı ver, motorun fotoğrafını çekeceğiz" dediler. Yemin ederim sadece fotoğraf sandım.

**Galerici Selim** (üzgün, gözlüksüz): Hastanede yüzüne bakamadım. O bana ne dedi biliyor musun? "Borcunu bana değil, bir gün bu dükkana gelecek torunuma ödeyeceksin."

- [A] Dedem affettiyse bana kin tutmak düşmez. Ama artık dürüst olacaksın. {galerici_selim +3}
  **Galerici Selim** (üzgün, gözlüksüz): Söz. Bu sefer gerçekten söz.
- [B] Bunu unutmayacağım. Şimdi dedeme verdiğin sözü tutma vakti. {galerici_selim +1}
  **Galerici Selim** (üzgün, gözlüksüz): Unutma zaten. Ben de unutmuyorum.

**Galerici Selim** (sakin, gözlüksüz): Şehirdeki bütün toptancılarla konuştum. Bundan sonra parçayı geliş fiyatına yakın alacaksın. Bir de kulağını aç: o şirket geri dönüyor. Bu sefer kapıdan, takım elbiseyle.

*Selim sözünü tuttu: yedek parçalar kalıcı olarak yüzde 10 indirimli.*

### c8b | Büyük Gece Yarışı

- Görev: Ertesi gün dükkanına uğra. Sanayide bir duyuru var.
- Yer: Koç Oto Tamir
- Tetik: sahne repair_shop
- Koşul: uyku 1
- Ödül: para 2500; xp 80

**Muhtar Kemal** (üzgün): Haberler kötü evlat. Şehirden bir yatırımcı geldi, sanayinin yenileme ihalesini istiyor. Kağıtta "yenileme" yazıyor, planda depo çizili.

**Şimşek Kemal** (güler): Abartma muhtar. Sponsor bir gece yarışı düzenliyor, adı Büyük Gece Yarışı. Kazanan, ihalenin kime gideceğini söyleyecek. Direksiyonda da ben varım.

**Usta Hasan** (sert): 1999'da da böyle başlamıştı. Aynı şirket, aynı iddia, aynı viraj.

**Şimşek Kemal** (şaşkın): Ne şirketi? Bana spor markası dediler.

- [A] Sana ne dediklerini boş ver Şimşek. Ben de yarışacağım. {simsek_usta +1}
  **Şimşek Kemal** (sert): Neyle? Garajdaki Doğan'la mı? Peki. Rakibim olsun yeter ki.
- [B] Gece Kuşu yarım kalan turunu tamamlayacak. {hasan_usta +1; muhtar_kemal +1}
  **Muhtar Kemal** (şaşkın): Aynı arabayla, aynı virajda. Ali bunu duysa bıyığını burardı.

**Usta Hasan** (sakin): O zaman lafı bırakıp işe bakalım. Liglerde bir kupa kaldır ki seni çizgiye alsınlar. Arabanın da boyası, döşemesi bitsin. Sonrasını bana bırak.

## c9 | Eski Toprak, Yeni Turbo

- Özet: Bütün sanayi bir gece Koç Oto Tamir'de toplandı. Hasan dinledi, Kaan turboyu taktı, Zeynep haritayı yazdı. Gece Kuşu uyandı.

### c9a | Işıkları Sönmeyen Dükkan

- Görev: Akşam 19:00'dan sonra dükkanına gel. Bütün ekip orada olacak.
- Yer: Koç Oto Tamir
- Tetik: sahne repair_shop
- Saat: 19:00-26:00
- Koşul: aşama 6; kupa 1
- Enerji: 10
- Ödül: xp 250; ayrıcalık gece_kusu

*Doğan SLX dükkanın ortasında parlar. Kaputu açık, etrafı kalabalık. Çay buharı motor sıcağına karışır.*

**Lehimci Zeynep** (güler): Ateşleme haritası tamam! 4.500 devirden sonra bu araba kanatlanıyor. Yalnız Kaan, basıncı bir tık kıs, pistonları uzaya yollamayalım.

**Turbo Kaan** (kahkaha): Korkma Zeynep, bu döküm blok taş gibidir, taş! Hasan Usta, doğru söylemiyor muyum?

**Usta Hasan** (sert): Susun bakayım iki saniye.

*Usta Hasan uzun tornavidayı motora dayar, sapını kulağına yaslar.*

**Usta Hasan** (güler): Hah! Üçüncü silindirdeki şıkırtı kesildi. İşte bu, Ali'nin ayarı!

**Ayşe Abla** (kahkaha): Saat üç olmuş, hala buradasınız deli fişekler! Bırakın anahtarları da iki lokma sıcak börek yiyin.

**Çırak Arda** (şaşkın): Usta, bu araba canlı gibi duruyor.

**Cemil Usta** (üzgün): Bordo tuttu. Akşam güneşi vurmuş kiremit. Tam o renk.

**Usta Hasan** (sakin): Al anahtarı evlat. İlk marş senin hakkın.

- [A] Gel usta, beraber çevirelim. {hasan_usta +3}
  *Usta Hasan'ın eli elinin üstüne gelir. Kontak döner.*
- [B] Bu sana dede. {hasan_usta +1; ayse_abla +1; hurdaci_riza +1}
  *Kontağı çevirirsin. Herkes nefesini tutar.*

*Kısa bir marş sesi, ardından tok, derin bir kükreme. Raftaki anahtarlar şıngırdar. Gece Kuşu uyandı!*

*Doğan SLX'e turbo, nitro ve özel motor haritası takıldı.*

## c10 | Sisli Viraj'da Büyük Final

- Özet: 1999'da yarım kalan tur tamamlandı. Sanayi yerinde duruyor, girişinde de bir plaket var.

### c10a | Başlangıç Çizgisi

- Görev: Ertesi geceden itibaren 21:00'den sonra Doğan SLX ile vadi yoluna git.
- Yer: Sisli Viraj
- Tetik: sahne valley_highway
- Saat: 21:00-25:00
- Koşul: uyku 1; doğan 1
- Sonra: yarış
- Ödül: xp 50

*Yol kenarına fenerler dizilmiş. Sis, farların önünde pamuk gibi durur. Kasabanın yarısı burada, öbür yarısı yolda.*

**Şimşek Kemal** (sakin): İtiraf edeyim, 94 model bir arabayı bu hale getirmek büyük iş. Ama nostalji kronometreden saniye silmez. Hazır mısın?

- [A] Bu araba sadece demir değil Şimşek. Arkasında bütün sanayi var. {simsek_usta +1}
  **Şimşek Kemal** (şaşkın): Benim arkamda da bir sponsor var. Garip, seninki daha kalabalık duruyor.
- [B] Konuşmayı bırak, ışığı bekle. {turbo_kaan +1}
  **Şimşek Kemal** (güler): İşte bu! Gaz kesmek yok, anlaştık.

**Yarışçı Emre** (üzgün): Bir şey söylemem lazım. O gece yolun kenarındaki çocuk bendim. Yanımda da Berk vardı. Deden bizi gördü, direksiyonu duvara kırdı.

**Driftçi Berk** (üzgün): Yarışta sana kıyak geçmeyeceğiz. O bunu istemezdi. Ama o virajı bu sefer sen alacaksın.

**Nuri Amca** (sert): Bana bakın çocuklar! Bu gece resmen burada değilim, gözlüğüm de evde kaldı. Tek kural var: birbirinize değmek yok!

**Nuri Amca** (güler): Deden yukarıdan izliyor. Üç, iki, bir...

### c10b | Yarım Kalan Tur

- Görev: Büyük Gece Yarışı'nı bitir.
- Yer: Sisli Viraj
- Tetik: sahne valley_highway
- Koşul: final 1
- Ödül: xp 300; ün 10

{kazandı}

*Kornalar çalar, fenerler havaya kalkar. Şimşek Kemal arabasından iner, Doğan'ın kaputuna usulca elini koyar.*

**Şimşek Kemal** (güler): Sisli Viraj'ın çıkışında beni geçtin. Bir Doğan'la! Sözümü geri alıyorum. Bu vadinin en iyi tamircisi sensin.

{kaybetti}

*Çizgiyi önde geçemedin. Yine de kornalar çalar, fenerler havaya kalkar: Gece Kuşu bu kez virajı dönmüştür.*

**Şimşek Kemal** (şaşkın): Milyonluk motorla 94 model arabaya karşı ecel terleri döktüm. Bu iş kronometreye yazılmaz ama ben biliyorum. Rövanşı ne zaman istersen gece buradayım.

{herkes}

*Usta Hasan pirinç somunu Şimşek Kemal'in avucuna bırakır, 1999 gecesini üç cümleyle anlatır.*

**Şimşek Kemal** (sert): Yani beni aynı oyunun direksiyonuna oturttular. İhale kağıdını yırtacağım. Bu sanayiye benim imzamla kimse dokunamaz.

**Yarışçı Emre** (kahkaha): Vadinin yarım kalan turu bitti!

**Usta Hasan** (üzgün): Bitti Ali. Bitti kardeşim.

### c10c | Altın Anahtar

- Görev: Ertesi sabah sanayiye gel, herkes seni bekliyor.
- Yer: Sanayi Girişi
- Tetik: sahne industrial_zone
- Saat: 07:00-20:00
- Koşul: uyku 1
- Ödül: para 10000; xp 300; ün 15; ayrıcalık altin_anahtar

*Bütün kasaba sanayinin girişinde. Muhtar Kemal son vidayı sıkar, elindeki bezle pirinç plaketi parlatır.*

*"Koç Ali Usta ve Torunu. Vadinin Altın Anahtarı."*

**Muhtar Kemal** (güler): Fırsat bu fırsat, konuşma hazırlamıştım. Dört sayfa!

**Ayşe Abla** (kahkaha): Sonra okursun muhtar, börek soğuyor!

**Galerici Selim** (güler): Plaketin vidaları benden. Bu sefer faturasız.

**Usta Hasan** (güler): İyi iş çıkardın yeğen. Ama havaya girme. Dükkanın önünde üç müşteri var, biri şanzıman kaçırıyor. Hadi iş başına!

*Altın Anahtar: işletmelerin artık yüzde 25 daha çok kazandırıyor. Hikaye bitti, vadi devam ediyor.*

---

# Yan hikayeler

## y_hasan | Paslı Çaydanlık

- Kişi: hasan_usta
- Açılış: bölüm c1; kalp hasan_usta 3
- Özet: Beli tutulan Usta Hasan'ın radyatörünü gizlice bitirdin. Ertesi gün iki bardak çayla geldi.

### y_hasan_a | Tutulan Bel

- Görev: Usta Hasan'ın dükkanına uğra. Çantanda bir antifriz olsun.
- Yer: Usta Hasan'ın Dükkanı
- Tetik: kişi hasan_usta @rival_hasan
- Ver: antifreeze_can 1
- Enerji: 10
- Ödül: xp 40

*Usta Hasan eli belinde, yarım sökülmüş bir radyatörün başında durur.*

**Usta Hasan** (sert): Ne bakıyorsun? Dinleniyorum. İnsan dinlenemez mi?

- [A] Sen otur usta, ben şu yerleri bir süpüreyim. {hasan_usta +1}
  *Usta Hasan homurdanarak oturur, beş dakika sonra uyuklar. Radyatörü takar, antifrizini doldurur, dükkanı süpürürsün.*
- [B] Belin tutulmuş usta. Radyatörü ben bitiriyorum. {hasan_usta +1}
  *"Bitiremezsin" der, sonra sandalyeye çöker. Uyandığında radyatör takılı, dükkan süpürülmüş olur.*

### y_hasan_b | İki Bardak Çay

- Görev: Ertesi gün kendi dükkanına uğra.
- Yer: Koç Oto Tamir
- Tetik: sahne repair_shop
- Koşul: uyku 1
- Ödül: para 500; xp 60; kalp hasan_usta 2

*Usta Hasan kapıda, elinde iki bardak tavşan kanı çay.*

**Usta Hasan** (sakin): Radyatör kendi kendine takılmış dün. Tuhaf iş.

**Sen** (güler): Olur öyle şeyler usta.

**Usta Hasan** (güler): Çaydanlık paslı ama çayı iyidir. Bir daha tek başına radyatör takma. Beni uyandır, en azından küfrederek yardım ederim.

## y_simsek | Arıza Kodu P0000

- Kişi: simsek_usta
- Açılış: bölüm c3; kalp simsek_usta 2
- Özet: Şimşek Kemal'in cihazı karbüratörlü bir klasiği okuyamadı. Kararı sen verdin.

### y_simsek_a | Okunmayan Araba

- Görev: Şimşek Servis'e uğra, Şimşek Kemal'in yüzü asık.
- Yer: Şimşek Servis
- Tetik: kişi simsek_usta @rival_simsek
- Enerji: 8
- Ödül: xp 60

**Şimşek Kemal** (üzgün): Cihaz "arıza yok" diyor. Araba da çalışmıyor. Yaşlı koleksiyoncu yarım saattir bana bakıyor.

*Kaputun altında pırıl pırıl bir karbüratör durur. Bilgisayara bağlanacak hiçbir şeyi yok.*

- [A] Jiklesi yapışmış. Gel, elinle hisset. {simsek_usta +3; para 600}
  **Şimşek Kemal** (şaşkın): Tık etti. Şu küçücük şey mi durdurmuş koca arabayı? Bunu bana kimse göstermemişti.
- [B] Tabletine sorsaydın ya Şimşek. {simsek_usta -1; ün 1}
  **Şimşek Kemal** (sert): Hak ettim galiba. Müşteri senin dükkana gidiyor, güle güle kullan.

## y_ayse | Sanayinin Öğle Zili

- Kişi: ayse_abla
- Açılış: bölüm c1; kalp ayse_abla 4
- Özet: Ayşe Abla'nın üç tekerlekli yemek arabasını topladın, kırmızıya boyadın. Sanayi yine sıcak yemek yiyor.

### y_ayse_a | Susan Zil

- Görev: Lokantada Ayşe Abla ile konuş.
- Yer: KoçVadisi Lokantası
- Tetik: kişi ayse_abla
- Ödül: xp 20

**Ayşe Abla** (üzgün): Üç tekerlekli motorum yattı kuzum. Yıllardır onunla sanayiye yemek taşırdım, zilini duyan çırak koşardı.

**Sen**: Ben bir bakayım mı?

**Ayşe Abla** (güler): Bakarsan akü ölmüş diyorlar, kasası da çürümüş. Eline geçerse bir akü seti, bir de saç boya takımı getir. Gerisi sende.

### y_ayse_b | Kırmızı Üç Teker

- Görev: Ayşe Abla'ya akü seti ve kaporta seti götür.
- Yer: KoçVadisi Lokantası
- Tetik: kişi ayse_abla
- Ver: battery_plugs 1; body_kit_parts 1
- Enerji: 15
- Ödül: para 2600; xp 110; ün 3; kalp ayse_abla 2

*Arka avluda aküyü takar, kasayı düzeltip kıpkırmızı boyarsın. Zili de zımparalarsın.*

**Ayşe Abla** (şaşkın): Bu benim motorum mu? Gelin arabası olmuş bu!

- [A] Zilini bir çal da sanayi duysun abla. {ayse_abla +1}
  *Zil çalar. Sanayinin öbür ucundan bir çırak "Yemek geldi!" diye bağırır.*
- [B] İlk servis benden olsun, kasaya ben bineyim. {ayse_abla +1; memo_satici +1}
  *Kasada kuru fasulye tenceresine sarılıp sanayiyi turlarsın. Memo kahkahadan tezgahı düşürür.*

**Ayşe Abla** (güler): Deden her perşembe kuru fasulye isterdi. Senin tabağın da artık ocakta hep hazır.

## y_riza | Sarmaşıklı Minibüs

- Kişi: hurdaci_riza
- Açılış: bölüm c6; kalp hurdaci_riza 6
- Özet: Rıza'nın kimseyi yaklaştırmadığı minibüsü bir kez daha çalıştırdın. Sırf sesini duysun diye.

### y_riza_a | En Arka Köşe

- Görev: Hurdacı Rıza'ya arka köşedeki sarmaşıklı minibüsü sor. Çantanda bir motor yağı ve bir akü seti olsun.
- Yer: Rıza Hurda
- Tetik: kişi hurdaci_riza
- Ver: motor_oil 1; battery_plugs 1
- Enerji: 15
- Ödül: xp 120; ün 2; parça gearbox_parts 1

**Hurdacı Rıza** (üzgün): O satılık değil. Hanımla o minibüsle bütün Türkiye'yi gezdik. O gideli marşına basmadım.

- [A] Satın almaya değil, sesini duymaya geldim. {hurdaci_riza +2}
  *Rıza uzun uzun yüzüne bakar, sonra sarmaşıkları eliyle aralar.*
- [B] İstersen sadece aküsünü takarım, sen basarsın. {hurdaci_riza +2}
  *Rıza cebinden bir anahtar çıkarır. Demek hep yanında taşıyormuş.*

*Yağını değiştirir, aküsünü bağlarsın. Marş iki kere öksürür, üçüncüde motor mırıldanmaya başlar.*

**Hurdacı Rıza** (üzgün): Bu sesi duyunca o yan koltukta haritayı ters tutardı. Hep ters tutardı.

**Hurdacı Rıza** (güler): Sağ ol evlat. Şu şanzıman dişlilerini al, yeni gibidir. En iyi parçalar en dipte kalır demiştim.

## y_memo | İki Vardiya Tek Yürek

- Kişi: memo_satici
- Açılış: bölüm c4; kalp memo_satici 3
- Özet: Ayakta uyuyan Memo'nun tezgahına akülü bir ısıtıcı ve lamba kurdun. O da sana gecenin haberlerini taşıyor.

### y_memo_a | Ayakta Uyuyan Adam

- Görev: Sokakçı Memo'ya bir akü seti götür.
- Yer: Memo'nun Tezgahı
- Tetik: kişi memo_satici
- Ver: battery_plugs 1
- Enerji: 8
- Ödül: para 1500; xp 80; kalp memo_satici 2

*Memo elinde maşa, ayakta uyuyor. Bir simit yavaşça tepsiden kayar.*

**Sokakçı Memo** (şaşkın): Simit! Kokoreç! Hangisiydi? Sabah altıda simit, gece birde kokoreç, arada bir yerde uyku olacaktı.

- [A] Sana akülü bir ısıtıcı kuruyorum. Ateş bekleme, otur. {memo_satici +1}
  **Sokakçı Memo** (kahkaha): Oturmak mı? O neydi, unutmuşum!
- [B] Şu lambayı da takayım, seni karanlıkta bulsunlar. {memo_satici +1}
  **Sokakçı Memo** (güler): Usta bu tezgah artık uzaydan görünür!

**Sokakçı Memo** (güler): Dün gece Kaan egzozu patlatınca Nuri Amca'nın balkondan terlik uçtu. Bundan sonra gecenin haberi önce sana.

## y_vitrin | Kasabanın Vitrini

- Kişi: berber_salih
- Açılış: bölüm c5; kalp berber_salih 2
- Özet: Salih ile Seda'nın bitmeyen vitrin kavgasını, ikisini aynı işe ortak ederek bitirdin.

### y_vitrin_a | Salih'in Derdi

- Görev: Berber Salih'e uğra.
- Yer: Ustura Salih
- Tetik: kişi berber_salih
- Ödül: xp 25

**Berber Salih** (sert): Seda Hanım meydandaki vitrine manken koymuş. Mankenin saçı berbat! Karşımda sabahtan akşama o saç duruyor, müşterim kaçıyor.

- [A] Mankenin saçını sen yap o zaman. {berber_salih +2}
  **Berber Salih** (şaşkın): Ben mi? Dur bir dakika. Fena fikir değil bu.
- [B] Seda da senin tabelandan şikayetçiydi. {berber_salih +1}
  **Berber Salih** (şaşkın): Tabelamın nesi varmış! Peki, git sor bakalım ne istiyormuş.

### y_vitrin_b | Tek Vitrin

- Görev: Modacı Seda'ya ortak vitrin fikrini anlat.
- Yer: Seda Moda
- Tetik: kişi terzi_seda
- Ödül: para 1600; xp 90; ün 3; kalp berber_salih 1; kalp terzi_seda 1

**Modacı Seda** (sert): Salih mi yollamış seni? Söyle ona, mankenin saçı bilerek öyle. Adı "dağınık modern".

- [A] Ortak vitrin yapın: kıyafet senden, saç ondan, direksiyon benden. {terzi_seda +2}
  **Modacı Seda** (kahkaha): Direksiyon mu? Retro sürücü köşesi! Bunu şehirde yapsalar kapıda kuyruk olur.
- [B] Salih mankeni tıraş etmek istiyor, bence de haklı. {berber_salih +2}
  **Modacı Seda** (kahkaha): Peki tamam, getirsin makasını. Ama kahküle dokunursa ustura bende kalır.

*Akşama meydanda yeni vitrin hazırdır: deri mont, eldiven, direksiyon ve saçı kusursuz bir manken.*

## y_uclu | Asfaltın Üçlüsü

- Kişi: driftci_berk
- Açılış: bölüm c6; pist 1; kalp driftci_berk 3
- Özet: Berk'in tek hayali gerçek bir pistte yan gitmekti. Onu KoçVadisi Pisti'ne sen yazdırdın.

### y_uclu_a | Işıkların Altında

- Görev: Driftçi Berk ile konuş. Çantanda bir lastik takımı olsun.
- Yer: Morötesi
- Tetik: kişi driftci_berk
- Ver: tire_set 1
- Enerji: 10
- Ödül: para 2200; xp 130; ün 2

**Driftçi Berk** (üzgün): Hep boş alanda dönüyorum usta. Bir kere tribünün önünde, hakemin karşısında yan gitsem. Ama kayıt parası, lastik derken olmuyor.

- [A] Lastikler benden, kaydını da yaptırdım. Sıradaki pist gününde çizgidesin. {driftci_berk +3}
  **Driftçi Berk** (şaşkın): Şaka yapıyorsun. Yapmıyorsun. Emre! EMRE! Duydun mu!
- [B] Lastik benden, cesaret senden. Git kaydını kendin yaptır. {driftci_berk +2}
  **Driftçi Berk** (güler): Haklısın. Elimin titrediğini kimseye söyleme ama.

**Yarışçı Emre** (güler): Hastane kapısında üç gün bekleyen iki çocuktuk. Deden çıkınca "Size bir şey olmadıysa araba da düzelir" demişti. Düzeldi işte.

**Turbo Kaan** (kahkaha): Tribünde en çok ben bağıracağım, haberiniz olsun!

## y_zeynep | Kablonun Ucundaki Hayat

- Kişi: lehimci_zeynep
- Açılış: bölüm c7; kalp lehimci_zeynep 4
- Özet: Zeynep'in babası, kızının sanayide kablo bağlamasını kabullenemiyordu. Bir gün kapıdan içeri baktı.

### y_zeynep_a | Kapıdaki Adam

- Görev: Lehimci Zeynep'e akşam yemeğinde ya da işinin başında uğra. Çantanda bir modifiye kiti olsun.
- Yer: Yıldız Elektrik
- Tetik: kişi lehimci_zeynep
- Ver: tuning_kit 1
- Enerji: 12
- Ödül: para 4200; xp 140; ün 3; kalp lehimci_zeynep 2

**Lehimci Zeynep** (üzgün): Babam yine aradı. "Kızım, sen mühendissin, o yağın içinde işin ne" dedi. Haklı mı bilmiyorum artık.

- [A] Gel, ona yaptığın işi gösterelim. Bir teşhis köşesi kuralım. {lehimci_zeynep +2}
  **Lehimci Zeynep** (şaşkın): Eski arabaya yeni beyin okutan bir köşe mi? Vadide yok böyle bir şey!
- [B] Sen yağın içinde değil, işin içindesin. {lehimci_zeynep +2}
  **Lehimci Zeynep** (güler): Bunu tişörte yazdıracağım. Hadi, aklımda bir teşhis köşesi var, yardım et.

*İki saatte kabloları çeker, ekranı asarsınız. Kapıda, şapkası elinde yaşlı bir adam durur. Ne zamandır oradaymış, bilmezsiniz.*

*Adam ekrana bakar, sonra kızının lehim kokan ellerine. "Çay içer misiniz?" der. "Ben ısmarlıyorum."*

**Lehimci Zeynep** (üzgün): Duydun mu? Çay ısmarladı. Babam sanayide çay ısmarladı.

---

# Mevsim olayları

## e_ilkbahar | Bahar Bakımı Şenliği

- Mevsim: spring 7
- Açılış: bölüm c1
- Özet: Meydan eski traktörler ve klasiklerle doldu.

### e_ilkbahar_a | Meydanda Klasikler

- Görev: Bugün kasaba meydanında Bahar Bakımı Şenliği var. Akşam 18:00'e kadar uğra.
- Yer: Kasaba Meydanı
- Tetik: sahne town_center
- Saat: 09:00-18:00
- Ödül: xp 60; ün 2

*Meydanda traktörler, yetmişlerden kalma sedanlar, sepetli motorlar yan yana dizilmiş.*

**Muhtar Kemal** (güler): Hoş geldin evlat! Bir köşe sana ayırdım. Ne yapmak istersin?

- [A] Hızlı bakım standı açayım, kim ne getirirse. {para 1200}
  *Gün boyu yağ, buji, far ampulü değiştirirsin. Kuyruğun sonu akşama kadar görünmez.*
- [B] Köylünün traktörlerine bedava bakayım. {ün 5; muhtar_kemal +2}
  *Akşama tezgahın üstü yumurta, peynir ve kavanoz kavanoz reçelle dolar.*

**Ayşe Abla** (güler): En iyi klasik ödülünü kim aldı dersin? Bakkal Ahmet'in dedesinden kalma bisiklet!

## e_yagmur | Yağmurun Çıkardığı Sandık

- Mevsim: spring 4
- Açılış: bölüm c2
- Özet: Yağmur, hurdalığın yamacından bir sandık çıkardı.

### e_yagmur_a | Yağlı Kağıt

- Görev: Hurdacı Rıza seni çağırıyor: yağmur yamacı kaydırmış, altından bir şey çıkmış.
- Yer: Rıza Hurda
- Tetik: kişi hurdaci_riza
- Ödül: xp 40; parça timing_kit 1; kalp hurdaci_riza 1

**Hurdacı Rıza** (şaşkın): Dün gece yamaç kaydı, altından şu sandık çıktı. Yağlı kağıda sarılı, doksanlardan kalma sıfır parça!

**Hurdacı Rıza** (güler): Benim işime yaramaz. Sen kullan, sandığı bana bırak. Kediye yatak olur.

## e_yaz | Gece Pazarı ve Neon Şov

- Mevsim: summer 9
- Açılış: bölüm c4
- Özet: Sanayi caddesi bir geceliğine pazar yeri oldu.

### e_yaz_a | Işıklar Yanınca

- Görev: Bu akşam 20:00'den sonra sanayide Gece Pazarı var.
- Yer: Sanayi Bölgesi
- Tetik: sahne industrial_zone
- Saat: 20:00-25:00
- Ödül: xp 70; ün 3

*Cadde boyunca neonlar yanmış. Memo iki mangalı birden yelliyor, Ayşe Abla soğuk şerbet dağıtıyor.*

**Driftçi Berk** (kahkaha): Usta, neon yarışmasında jüri eksik! Oyun kime?

- [A] Berk'in moru. Arabanın altı gece gibi. {driftci_berk +2; para 700}
  **Driftçi Berk** (kahkaha): Duydunuz mu! Usta söyledi, itiraz yok!
- [B] Zeynep'in yanıp sönen haritası. Bu el işi. {lehimci_zeynep +2; para 700}
  **Lehimci Zeynep** (şaşkın): Ben yarışmaya girmemiştim ki! O tabelanın devresiydi!

**Turbo Kaan** (güler): Ses yarışmasını ben kazandım. Kimse duymadı ama, kulaklar gitti.

## e_hararet | Hararet Dalgası

- Mevsim: summer 5
- Açılış: bölüm c1
- Özet: Sıcakta yolda kalan turist konvoyunu kurtardın.

### e_hararet_a | Üç Kaput Birden

- Görev: Vadi yolunda üç araç hararet yapmış. 19:00'a kadar bir antifrizle yetiş.
- Yer: Vadi Yolu
- Tetik: sahne valley_highway
- Saat: 08:00-19:00
- Ver: antifreeze_can 1
- Enerji: 14
- Ödül: para 2200; xp 90; ün 4

*Yol kenarında üç kaput açık, üç buhar bulutu, elinde haritayla bir rehber.*

- [A] Kimse kapağı açmasın! Önce motor soğuyacak. {ün 1}
  *Yirmi dakika gölgede beklersiniz. Sonra suyu, antifrizi, sabırla doldurursun.*
- [B] Suyu olan getirsin, ben hortumlara bakayım. {ün 1}
  *Turistler şişelerini uzatır. Çatlak hortumu bulup sararsın, üç motor da susuzluğunu giderir.*

*Rehber dükkanının adını defterine yazar: "Koç Oto Tamir. Vadide durulacak yer."*

## e_sonbahar | Arabalı Sinema

- Mevsim: autumn 8
- Açılış: bölüm c4
- Özet: Hasat konvoyundan sonra boş tarlaya beyaz perde gerildi.

### e_sonbahar_a | Beyaz Perde

- Görev: Bu akşam 19:00'dan sonra vadi yolunda arabalı sinema var.
- Yer: Vadi Yolu
- Tetik: sahne valley_highway
- Saat: 19:00-25:00
- Ödül: xp 70

*Traktörler ve kamyonetler yan yana. Perde rüzgarda hafifçe dalgalanır, film eski bir aşk hikayesi.*

**Ayşe Abla** (üzgün): Bu sahnede hep ağlarım. Mendili olan var mı?

- [A] Ayşe Abla'nın yanına otur, mendili uzat. {ayse_abla +2}
  **Ayşe Abla** (güler): Sağ ol kuzum. Bak şimdi kavuşacaklar.
- [B] Usta Hasan'la çekirdek paylaş. {hasan_usta +2}
  **Usta Hasan** (sert): Bu filmdeki arabanın rölantisi bozuk. Bütün film boyunca buna baktım.
- [C] Emre'nin arabasının tavanına çık. {yarisci_emre +2}
  **Yarışçı Emre** (güler): Tavana dikkat et, yeni pasta attım. Yıldızlar da filmden güzel zaten.

## e_yabanci | Sisli Gecenin Yabancısı

- Mevsim: autumn 11
- Açılış: bölüm c2
- Özet: Plakası çamurlu bir araba geldi, yüzünü göstermeden gitti.

### e_yabanci_a | Dedenin Selamı

- Görev: Bu gece 20:00'den sonra dükkanında ol. Kapıda bir far ışığı var.
- Yer: Koç Oto Tamir
- Tetik: sahne repair_shop
- Saat: 20:00-26:00
- Ver: motor_oil 1
- Enerji: 8
- Ödül: xp 100; parça tuning_kit 1

*Sisin içinden siyah bir spor araba çıkar. Plakası çamurlu. Cam iki parmak aralanır.*

**Yabancı**: Yağ ve fren. Çabuk olursa iyi olur.

*Yağını değiştirir, frenini ayarlarsın. Şoför kaputun açılışını, elinin hareketini dikkatle izler.*

- [A] Seni bir yerden tanıyor muyum? {ün 1}
  **Yabancı**: Stop lambamı tanırsın belki.
- [B] Fren tamam. Virajlarda sisi kolla. {ün 1}
  **Yabancı**: Bana bunu en son yıllar önce biri söylemişti.

*Araba sise karışır. Tezgahta sarılı bir paket ve bir not kalır: "Dedenin selamı var."*

## e_kis | Sobabaşı Çay Gecesi

- Mevsim: winter 12
- Açılış: bölüm c4
- Özet: Bütün sanayi Usta Hasan'ın sobasının etrafında toplandı.

### e_kis_a | Kestaneler Patlarken

- Görev: Bu akşam 18:00'den sonra Usta Hasan'ın dükkanında çay gecesi var.
- Yer: Usta Hasan'ın Dükkanı
- Tetik: sahne rival_hasan
- Saat: 18:00-25:00
- Ödül: xp 80; ün 2

*Kuzine soba kıpkırmızı. Kestaneler patlar, dışarıda kar sessizce birikir.*

**Bakkal Ahmet** (güler): Yıl sonu çekilişi! Herkes birine hediye alacak. Kağıdı çek bakalım!

- [A] Muhtar Kemal çıktı. Kasket hediye edeyim. {muhtar_kemal +2}
  **Muhtar Kemal** (kahkaha): Yedinci kasketim! Haftanın her gününe bir tane oldu!
- [B] Şimşek Kemal çıktı. Ona bir jikle hediye edeyim. {simsek_usta +2}
  **Şimşek Kemal** (güler): Duvara asacağım bunu. Tabletin yanına.
- [C] Nuri Amca çıktı. Satranç atı oyayım. {nuri_amca +2}
  **Nuri Amca** (şaşkın): Kaybettiğim atın aynısı. Bunu Ali çalmıştı, biliyor musun?

*Çekilişte sana da bir zarf çıkar. İçinde bütün esnafın elinden birer satır yazı var.*

## e_kar | Buzlu Geçit

- Mevsim: winter 6
- Açılış: bölüm c1
- Özet: Karda kalan erzak kamyonetini kurtardın.

### e_kar_a | Ahmet'in Kamyoneti

- Görev: Bakkal Ahmet'in kamyoneti vadi yolunda kara saplandı. Bugün yetiş.
- Yer: Vadi Yolu
- Tetik: sahne valley_highway
- Saat: 09:00-25:00
- Enerji: 18
- Ödül: para 1500; xp 100; ün 5; kalp bakkal_ahmet 2

**Bakkal Ahmet** (üzgün): Kasabanın bir haftalık unu bu kasada! Tekerler boşa dönüyor!

- [A] Zinciri ön tekere takalım, ben halatı bağlarım. {bakkal_ahmet +1}
  *Halat gerilir, kamyonet bir öne bir arkaya sallanır, sonra kardan sıyrılır.*
- [B] Kasadaki kum torbası nerede? Tekerin altına dökelim. {bakkal_ahmet +1}
  *Kum buzu tutar. Kamyonet homurdanarak yola çıkar.*

**Bakkal Ahmet** (kahkaha): Yarın bütün kasaba ekmek yerken seni konuşacak!

---

# Kalp sözleri

Bir kişiyle kalp sayısı eşiğe gelince, konuştuğunda bu sözü bir kez söyler. Sonra sıradan sözlerinin arasına katılır.

## hasan_usta

- 1 (sert): Elin yağa bulaştı diye usta oldun sanma. Şu on üçlük anahtarı ver, ne kadar sıkıyorsun görelim.
- 4 (sakin): Deden de senin gibi inatçıydı. Bir gün şanzıman indirdik, sabaha kadar uyumadık. Neyse, çay koydum, iki dakika soluklan.
- 8 (güler): Bakma sana ters baktığıma yeğen. Bu sanayinin ışığı sen gelince yeniden yandı. Dükkanımın anahtarı sende dursun, ne olur ne olmaz.

## simsek_usta

- 1 (sert): Hala elle yağ mı boşaltıyorsun? Hız çağındayız. Müşteri beklemeyi sevmez.
- 4 (sakin): Dün gönderdiğin müşterinin rot ayarı fena olmamış. Hakkını yemeyeyim, elin yatkın.
- 8 (güler): Ben parça değiştiriyorum, sen arabaya ruh üflüyorsun. Çizgide karşılaşırsak gaz kesmek yok ama, anlaşalım!

## ayse_abla

- 1 (güler): Hoş geldin kuzum, yüzün gözün hep is olmuş. Gel otur şuraya, mercimek yeni indi ocaktan.
- 4 (güler): Deden her perşembe kuru fasulye isterdi, yanına da bol turşu. Sen de aynısın, tabağı sıyırıyorsun maşallah.
- 8 (güler): Bu kasabanın en büyük zenginliği ne biliyor musun? Akşam kepengi indirince kapını çalacak birinin olması. Sen bizim evladımızsın artık.

## hurdaci_riza

- 1 (sakin): Buraya herkes çöp diye bakar. Halbuki her hurdanın içinde yarım kalmış bir hikaye yatar. Ayağına dikkat et, çivi çok.
- 4 (güler): Senin gözün keskin. Çoğu kişi tenekeye bakar geçer, sen temiz bloğu üç metreden seçiyorsun.
- 8 (güler): Deden "Rıza, en iyi parçalar en dipte kalır" derdi. Haklıymış. Geceleri rahat uyuyorum artık.

## memo_satici

- 1 (kahkaha): Sabah çıtır simit, gece bol kimyonlu kokoreç! İkisinin arası mı? Arası yok, uyku zayıflara göre!
- 4 (güler): Gel hele. Dün gece Kaan egzozu patlatınca Nuri Amca'nın balkondan terlik uçtu, görmen lazımdı!
- 8 (güler): Sana yarım değil üç çeyrek ekmek yapıyorum, baharatı da benden. Bu kasabada gece lambası yanan iki kişi biziz zaten.

## berber_salih

- 1 (güler): Bu saçla mı geziyorsun? Otur hele, ayıp olmuş sana.
- 4 (güler): Enseni toparlarken anlatayım. Selim dün akşam şehirden iki tane temiz jant indirmiş. Benden duymuş olma!
- 8 (sakin): Bu koltukta herkes konuşur, ben dinlerim. Senin arkandan bir kere kötü laf duymadım. Bunu da benden duymuş ol.

## terzi_seda

- 1 (güler): Tulumun bile bir duruşu var. Yakasını düzelt, müşteri önce onu görür.
- 4 (sakin): Araba dediğin sadece demir değil. Rengi, dikişi, döşemesi sahibini anlatır.
- 8 (güler): Şehirdeki defilelerde herkes birbirine bakardı. Burada insanlar birbirini görüyor. Dönmeyeceğim galiba.

## yarisci_emre

- 1 (sakin): Hız kolay. Zor olan, ne zaman yavaşlayacağını bilmek.
- 4 (güler): Yanıma çizgiye geliyorsun, aynamda seni görünce rahatlıyorum. Bunu her rakibe söylemem.
- 8 (üzgün): O gece farlar üzerimize geliyordu. Deden direksiyonu kırmasa bugün burada olmazdım. O Doğan yürüyorsa önünde kimse duramaz.

## driftci_berk

- 1 (güler): Lastik kokusu parfüm gibidir! Yalnız annem öyle düşünmüyor.
- 4 (güler): Şu arka kampanalara bir el atsan da virajda yüzümüzü kara çıkarmasa?
- 8 (sakin): Yan giderken her şey yavaşlıyor, biliyor musun? Korkmuyorum artık. O gece korkmuştum.

## turbo_kaan

- 1 (kahkaha): Sessiz araba mı olur? Sessiz arabanın derdi vardır!
- 4 (güler): Basıncı 1,2 bara çekersek blok ağlar mı? Ağlasın, biz de kulağımızla dinleriz!
- 8 (sakin): Dükkanımın tabelasında ateş var ama içimi ısıtan sizin tayfa. Bunu Berk'e söyleme, dalga geçer.

## galerici_selim

- 1 (güler): Bu araba mı? Pazarda tek! Yani, bu renkte. Bu kapıyla.
- 4 (sakin): Sana bir sır: kaputu parlak arabanın altına mutlaka bak. Bunu müşteriye söylemem.
- 8 (güler): Eskiden kimsenin gözüne bakamazdım. Şimdi sabahları aynaya bakıp gülüyorum. Dişim de güzelmiş.

## muhtar_kemal

- 1 (güler): Muhtarlık dediğin iki mühür, bin dert. Dertsiz gelen ilk kişi sensin.
- 4 (güler): Dedenle ben aynı sıradaydık. Sınavda ona bakardım. Hep yanlış yazmış.
- 8 (sakin): Bu kasabayı tabelalar değil, akşam yanan ışıklar ayakta tutar. Seninki en geç sönen.

## bakkal_ahmet

- 1 (güler): Veresiye defterim var ama kalemim yok. Kalemi kaybettim diyorum, herkes anlıyor.
- 4 (güler): Dedenin eski hesabı duruyor bende: iki ekmek, bir gazoz. Silmedim, hatırası var.
- 8 (sakin): Dükkanı oğluma bırakacaktım, o şehri seçti. Sen bu vadiyi seçtin ya, içim rahatladı.

## parcaci_tarik

- 1 (sakin): Parçanın doğrusu, numarasıyla konuşur. Müşterinin tarifiyle değil.
- 4 (güler): Biri "şöyle yuvarlak bir şey" dedi, doğru parçayı verdim. Otuz yıllık tecrübe!
- 8 (güler): Sana ayırdığım rafa kimse dokunamaz. Üstüne adını yazdım, tozunu bile ben alıyorum.

## lehimci_zeynep

- 1 (güler): Kırmızı kablo artı, siyah kablo eksi. Gerisi cesaret.
- 4 (sakin): Büyük şehirde bin satır kod yazıyordum, kimse yüzüme bakmıyordu. Burada bir far yanıyor, amca dua edip gidiyor.
- 8 (güler): Gece Kuşu'nun haritasını sakladım. Bir gün senin torunun gelirse ona da bir harita lazım olur.

## cemil_usta

- 1 (sert): Zımparayı dairesel değil, düz vuracaksın! Kim öğretti sana bunu?
- 4 (sakin): Küsmüştüm ben. Mesleğe değil, telaşa. Sen acele etmiyorsun, sevdim onu.
- 8 (güler): Fırçalarımı sana bırakacağım. Yok, ölmüyorum. Emekli olup balığa gideceğim.

## cirak_arda

- 1 (güler): Usta, anahtarları boy sırasına dizdim. Sonra bir de renk sırasına dizdim.
- 4 (şaşkın): Bugün bir motorun sesini dinledim, triger dedim. Trigermiş! Ben dedim, trigermiş!
- 8 (güler): Bir gün benim de dükkanım olursa kapısına seni yazacağım. Küçük harfle, havalanma diye.

## nuri_amca

- 1 (sakin): Ben emekliyim evlat. Gördüğümü yazmam, duyduğumu unuturum. Kemerini tak yeter.
- 4 (güler): Dün gece on bir araba geçti. Üçünün sol farı sönüktü. Söyle de yaptırsınlar.
- 8 (üzgün): Dedenle yarım kalan bir oyunumuz var, tahta hala kurulu. Hamle sırası ondaydı. Gel bir gün sen oyna.
