import { NpcDef } from '../types';

export const NPCS: NpcDef[] = [
  {
    id: 'hasan_usta',
    name: 'Usta Hasan',
    role: 'Rakip Tamirci (Hasan Oto)',
    shirtColor: '#415a77',
    pantsColor: '#26323f',
    hairColor: '#b8b8b8',
    skinColor: '#e5b895',
    rivalShopId: 'rival_hasan',
    lovedGifts: ['coffee_beans', 'motor_oil'],
    likedGifts: ['sucuk', 'antifreeze_can', 'bread'],
    dislikedGifts: ['energy_drink'],
    dialogues: {
      morning: [
        'Günaydın genç! Sanayide ayakta kalmak kolay değil, fiyatlarını iyi hesapla.',
        'Deden iyi ustaydı, bakalım o hurda Doğan SLX’i ayağa kaldırabilecek misin?',
      ],
      day: [
        'Ben 30 yıldır bu sanayideyim. Çok ucuz yaparsan batarsın, pahalı yaparsan müşteri bana gelir!',
        'Kış geldi mi antifriz ve aküden güzel ekmek çıkar, aklında olsun.',
      ],
      evening: [
        'Bugün de yorulduk. Ayşe Ablanın lokantasında bir kuru fasulye gider şimdi.',
      ],
      night: [
        'Gece sanayi sessiz olur ama çevre yolundan egzoz sesleri geliyor yine...',
      ],
    },
    schedule: [
      { startMin: 420, endMin: 510, scene: 'town_center', x: 15, y: 16, activity: 'Kahvaltı & Yürüyüş' },
      { startMin: 510, endMin: 1110, scene: 'rival_hasan', x: 5, y: 6, activity: 'Dükkanında Çalışıyor' },
      { startMin: 1110, endMin: 1260, scene: 'restaurant_interior', x: 6, y: 7, activity: 'Akşam Yemeği' },
      { startMin: 1260, endMin: 1560, scene: 'town_center', x: 14, y: 9, activity: 'Eve Dönüyor' },
    ],
  },
  {
    id: 'simsek_usta',
    name: 'Şimşek Kemal',
    role: 'Rakip Servis (Şimşek Oto)',
    shirtColor: '#b53a32',
    pantsColor: '#22242a',
    hairColor: '#29221d',
    skinColor: '#deb08a',
    rivalShopId: 'rival_simsek',
    lovedGifts: ['tuning_kit', 'energy_drink'],
    likedGifts: ['coffee_beans', 'motor_oil'],
    dislikedGifts: ['tomato'],
    dialogues: {
      morning: [
        'Hızlı iş, modern ekipman! Eski usul tamircilik devri bitti delikanlı.',
      ],
      day: [
        'Dükkanına bilgisayar ve lift almadan büyük işlere yetişemezsin. Benim fiyatlarım piyasanın nabzıdır.',
        'Modifiye işine girersen rekabet kızışır, haberin olsun!',
      ],
      evening: [
        'Akşam biraz dolaşayım, yarın yine tam gaz devam.',
      ],
      night: [
        'Gece yarışlarına katılan arabaların yarısını ben ayarladım!',
      ],
    },
    schedule: [
      { startMin: 420, endMin: 540, scene: 'industrial_zone', x: 26, y: 11, activity: 'Dükkanı Açıyor' },
      { startMin: 540, endMin: 1140, scene: 'rival_simsek', x: 5, y: 6, activity: 'Servis İşletiyor' },
      { startMin: 1140, endMin: 1320, scene: 'town_center', x: 27, y: 16, activity: 'Meydanda Sohbet' },
      { startMin: 1320, endMin: 1560, scene: 'valley_highway', x: 15, y: 22, activity: 'Gece Yarışlarını İzliyor' },
    ],
  },
  {
    id: 'ayse_abla',
    name: 'Ayşe Abla',
    role: 'KoçVadisi Lokantası',
    shirtColor: '#d97b54',
    pantsColor: '#4f3a32',
    hairColor: '#473026',
    skinColor: '#f0c8a8',
    lovedGifts: ['tomato', 'sucuk', 'cheese'],
    likedGifts: ['bread', 'coffee_beans'],
    dislikedGifts: ['motor_oil'],
    dialogues: {
      morning: [
        'Hoş geldin evladım, çorbalar kaynadı! Aç karnına sanayide çalışılmaz.',
      ],
      day: [
        'Öğle servisi çok yoğun! Evde yemek yapmaya vaktin olmazsa mutlaka uğra.',
      ],
      evening: [
        'Akşam yemeğine sıcak köfte ve iskender var, enerjiyi hemen toplarsın.',
      ],
      night: [
        'Dükkanı kapatıyorum kuzum, yarın görüşürüz.',
      ],
    },
    schedule: [
      { startMin: 420, endMin: 1320, scene: 'restaurant_interior', x: 8, y: 4, activity: 'Yemek Pişiriyor' },
      { startMin: 1320, endMin: 1560, scene: 'town_center', x: 21, y: 10, activity: 'Eve Yürüyor' },
    ],
  },
  {
    id: 'bakkal_ahmet',
    name: 'Bakkal Ahmet',
    role: 'Koç Market & Pazar',
    shirtColor: '#4a8552',
    pantsColor: '#363b42',
    hairColor: '#5c4b3b',
    skinColor: '#e6ba94',
    lovedGifts: ['coffee_beans', 'cheese'],
    likedGifts: ['bread', 'water'],
    dislikedGifts: ['antifreeze_can'],
    dialogues: {
      morning: [
        'Taze yumurta, domates, sucuk yeni geldi! Evde pişirirsen paran cebinde kalır.',
      ],
      day: [
        'Kasabanın en uygun malzemeleri bende. Enerji içeceği de getirdim gençler seviyor.',
      ],
      evening: [
        'Akşam yemeği malzemesi almayı unutma, gece aç kalma.',
      ],
      night: [
        'Kepenkleri indiriyorum, yarın sabah taze ekmekle buradayım.',
      ],
    },
    schedule: [
      { startMin: 420, endMin: 1290, scene: 'market_interior', x: 7, y: 4, activity: 'Tezgah Başında' },
      { startMin: 1290, endMin: 1560, scene: 'town_center', x: 9, y: 10, activity: 'Akşam Yürüyüşü' },
    ],
  },
  {
    id: 'memo_satici',
    name: 'Sokakçı Memo',
    role: 'Simitçi / Gece Kokoreççisi',
    shirtColor: '#d9a438',
    pantsColor: '#333640',
    hairColor: '#26201c',
    skinColor: '#d6a47c',
    vendorType: 'street_morning',
    lovedGifts: ['sucuk', 'cheese'],
    likedGifts: ['energy_drink', 'bread', 'water'],
    dislikedGifts: ['motor_oil'],
    dialogues: {
      morning: [
        'Sıcak simit, taze poğaça! İşe giderken ayaküstü hemen karnını doyur!',
      ],
      day: [
        'Öğleden sonra tezgahı kokoreç ve tost için hazırlıyorum.',
      ],
      evening: [
        'Tostlar kızardı, kokoreç cızır cızır! Gece çalışanların dostu Memo!',
      ],
      night: [
        'Yarışçılar gelmeden son ekmekleri bitirmeyelim, sıcak kokoreç var!',
      ],
    },
    schedule: [
      { startMin: 420, endMin: 810, scene: 'town_center', x: 21, y: 16, activity: 'Sabah Simit Tezgahı' },
      { startMin: 810, endMin: 1080, scene: 'industrial_zone', x: 17, y: 11, activity: 'Sanayi Tost Tezgahı' },
      { startMin: 1080, endMin: 1560, scene: 'town_center', x: 21, y: 16, activity: 'Gece Kokoreç & Tost' },
    ],
  },
  {
    id: 'galerici_selim',
    name: 'Galerici Selim',
    role: 'İkinci El Oto Pazarı',
    shirtColor: '#6d4c8c',
    pantsColor: '#222229',
    hairColor: '#3d3530',
    skinColor: '#e5b792',
    lovedGifts: ['coffee_beans', 'tuning_kit'],
    likedGifts: ['energy_drink', 'sucuk'],
    dislikedGifts: ['water'],
    dialogues: {
      morning: [
        'Oto pazarı açıldı! Kırık dökük ucuz araba bul, tamir et, kârla sat!',
      ],
      day: [
        'Dikkat et! Piyasada talep sürekli döner. Kimsenin aramadığı arabaya para bağlarsan elinde kalır!',
        'Kışın SUV iyi gider, yazın spor ve klasikler coşar. Piyasa ekranını takip et.',
      ],
      evening: [
        'Bugün birkaç güzel teklif geldi, arabalarını ilana koymayı unutma.',
      ],
      night: [
        'Gece pazar kapalı ama OtoNet üzerinden yeni araçlara bakabilirsin.',
      ],
    },
    schedule: [
      { startMin: 480, endMin: 1170, scene: 'industrial_zone', x: 29, y: 22, activity: 'Oto Pazarı Yönetiyor' },
      { startMin: 1170, endMin: 1320, scene: 'restaurant_interior', x: 8, y: 6, activity: 'Yemek Yiyor' },
      { startMin: 1320, endMin: 1560, scene: 'town_center', x: 30, y: 16, activity: 'Kasabada Geziyor' },
    ],
  },
  {
    id: 'yarisci_emre',
    name: 'Yarışçı Emre',
    role: 'Gece Yarış Organizasyonu',
    shirtColor: '#22262e',
    pantsColor: '#1a1c21',
    hairColor: '#9c2d2d',
    skinColor: '#e0b490',
    lovedGifts: ['tuning_kit', 'energy_drink'],
    likedGifts: ['motor_oil', 'coffee_beans'],
    dislikedGifts: ['tomato'],
    dialogues: {
      morning: [
        'Sabah sabah motor gürültüsü çekilmiyor... Akşam 21:00’den sonra konuşalım.',
      ],
      day: [
        'Her gece saat 21:00’de haritanın rastgele bir yerinde yasa dışı yarış başlıyor. Haritayı kontrol et!',
        'Scooterla bile katılabilirsin ama iyi para kazanmak için hızlı ve sağlam bir araba lazım.',
      ],
      evening: [
        'Saat yaklaşıyor! Benzinini doldur, hasarını tamir et. Start noktası birazdan belli olur.',
      ],
      night: [
        'Yarış zamanı! Haritadaki kırmızı dama bayrağına sür, start noktasında E’ye basıp gir!',
      ],
    },
    schedule: [
      { startMin: 420, endMin: 840, scene: 'town_center', x: 34, y: 16, activity: 'Kahve İçiyor' },
      { startMin: 840, endMin: 1200, scene: 'gas_station_shop', x: 6, y: 5, activity: 'Benzinlikte Takılıyor' },
      { startMin: 1200, endMin: 1560, scene: 'valley_highway', x: 18, y: 22, activity: 'Gece Yarışı Yönetiyor' },
    ],
  },
  {
    id: 'muhtar_kemal',
    name: 'Muhtar Kemal',
    role: 'KoçVadisi Muhtarı',
    shirtColor: '#6b533b',
    pantsColor: '#3a342d',
    hairColor: '#cfcfcf',
    skinColor: '#e3b896',
    lovedGifts: ['coffee_beans', 'bread', 'cheese'],
    likedGifts: ['tomato', 'water'],
    dislikedGifts: ['energy_drink'],
    dialogues: {
      morning: [
        'KoçVadisi’ne hoş geldin evlat! Dedenin dükkanını yeniden canlandıracağına inanıyorum.',
      ],
      day: [
        'Kasabamız küçük ama gönlü zengindir. İyi esnaflık yaparsan herkes seni tavsiye eder.',
        'Mevsimlere dikkat et; yaz sıcağı yorar, kış soğuğu dükkanı dondurur.',
      ],
      evening: [
        'Gece çok geç saatlere kadar ayakta kalma, yorgunluktan bayılırsan ertesi gün zor geçer.',
      ],
      night: [
        'İyi geceler genç usta, yarın bereketli olsun.',
      ],
    },
    schedule: [
      { startMin: 420, endMin: 960, scene: 'town_center', x: 24, y: 9, activity: 'Meydanda Halkla Sohbet' },
      { startMin: 960, endMin: 1200, scene: 'industrial_zone', x: 15, y: 11, activity: 'Sanayi Ziyareti' },
      { startMin: 1200, endMin: 1560, scene: 'town_center', x: 24, y: 9, activity: 'Muhtarlık Önü' },
    ],
  },
  // === YENİ ESNAF, HURDACI & GECE YARIŞÇISI NPC'LER ===
  {
    id: 'hurdaci_riza',
    name: 'Hurdacı Rıza',
    role: 'Hurdalık İşletmecisi',
    shirtColor: '#755436',
    pantsColor: '#2d2926',
    hairColor: '#8c857d',
    skinColor: '#d9a982',
    lovedGifts: ['motor_oil', 'coffee_beans'],
    likedGifts: ['sucuk', 'antifreeze_can'],
    dislikedGifts: ['tomato'],
    dialogues: {
      morning: ['Hurdalığa hoş geldin genç! Her sabah yığınların arasına 3 yeni parça düşer, gözünü dört aç!'],
      day: ['Çıkma parçaların kondisyonu değişkendir. Temizini ucuza yakalarsan garajda işini görür ya da Parçacı Tarık’a okutursun!'],
      evening: ['Hava kararıyor, demir yığınları arasında ayağına dikkat et.'],
      night: ['Gece hurdalık sessiz olur, yarın sabah yine taze hurda kamyonu inecek.'],
    },
    schedule: [
      { startMin: 420, endMin: 1260, scene: 'junk_shack_interior', x: 6, y: 4, activity: 'Hurda Ayıklıyor' },
      { startMin: 1260, endMin: 1560, scene: 'hurdalik', x: 12, y: 12, activity: 'Hurdalık Nöbetinde' },
    ],
  },
  {
    id: 'berber_salih',
    name: 'Berber Salih',
    role: 'KoçVadisi Erkek Kuaförü',
    shirtColor: '#f0f4f8',
    pantsColor: '#293241',
    hairColor: '#3a2b22',
    skinColor: '#edc19c',
    lovedGifts: ['coffee_beans', 'cheese'],
    likedGifts: ['water', 'bread'],
    dislikedGifts: ['motor_oil'],
    dialogues: {
      morning: ['Sıhhatler olsun ustam! Saç sakal tıraşıyla kasabada havan değişir!'],
      day: ['90’lar dik saç mı, modern fade mi, yoksa klasik usta bıyığı mı keselim?'],
      evening: ['Akşam yarış buluşmasına yakışıklı gitmek lazım, koltuğa buyur!'],
      night: ['Makasları temizliyorum, yarın yine beklerim.'],
    },
    schedule: [
      { startMin: 420, endMin: 1260, scene: 'barber_interior', x: 6, y: 4, activity: 'Tıraş Yapıyor' },
      { startMin: 1260, endMin: 1560, scene: 'town_center', x: 10, y: 17, activity: 'Meydanda Çay İçiyor' },
    ],
  },
  {
    id: 'terzi_seda',
    name: 'Modacı Seda',
    role: 'Kıyafet & Ayakkabı Butiği',
    shirtColor: '#c94c76',
    pantsColor: '#2c3040',
    hairColor: '#4a2b1f',
    skinColor: '#f5ccb0',
    lovedGifts: ['coffee_beans', 'energy_drink'],
    likedGifts: ['cheese', 'water'],
    dislikedGifts: ['antifreeze_can'],
    dialogues: {
      morning: ['Günaydın! Yeni sezon yarışçı ceketleri ve rahat spor ayakkabılar geldi!'],
      day: ['İyi bir spor ayakkabı alırsan kasabada yürürken çok daha hızlı hareket edersin.'],
      evening: ['Sanayi tulumundan sıkıldıysan akşam için havalı bir hoodie bakabilirsin!'],
      night: ['Vitrinleri düzenledim, iyi akşamlar!'],
    },
    schedule: [
      { startMin: 420, endMin: 1260, scene: 'clothes_interior', x: 6, y: 4, activity: 'Butik İşletiyor' },
      { startMin: 1260, endMin: 1560, scene: 'town_center', x: 18, y: 17, activity: 'Akşam Yürüyüşü' },
    ],
  },
  {
    id: 'parcaci_tarik',
    name: 'Parçacı Tarık',
    role: 'Sanayi Oto Yedek Parça',
    shirtColor: '#d97724',
    pantsColor: '#252b36',
    hairColor: '#221d1a',
    skinColor: '#e2b58e',
    lovedGifts: ['coffee_beans', 'sucuk'],
    likedGifts: ['motor_oil', 'energy_drink'],
    dislikedGifts: ['tomato'],
    dialogues: {
      morning: ['Hoş geldin usta! Dükkana kendin gelirsen parçayı BEKLEMEDEN anında alırsın!'],
      day: ['İstersen çırağını gönder, kuryeden çok daha hızlı alıp götürsün. Hurdalıktan bulduğun çıkma parçaları da satın alırım!'],
      evening: ['Stoklar tam! Yarına yağ, balata, turbo kiti ne lazımsa hazır.'],
      night: ['Dükkan açık, acil gece yarışı parçası lazım olursa buradayım.'],
    },
    schedule: [
      { startMin: 420, endMin: 1560, scene: 'parts_shop_interior', x: 6, y: 4, activity: 'Yedek Parça Satıyor' },
    ],
  },
  {
    id: 'driftci_berk',
    name: 'Driftçi Berk',
    role: '90s JDM Gece Yarışçısı',
    shirtColor: '#283655',
    pantsColor: '#1a1d26',
    hairColor: '#d9b44a',
    skinColor: '#edc29c',
    lovedGifts: ['tuning_kit', 'energy_drink'],
    likedGifts: ['motor_oil', 'coffee_beans'],
    dislikedGifts: ['tomato'],
    dialogues: {
      morning: ['Gece Silvia S15’in lastiklerini yaktık, yeni takım lazım...'],
      day: ['Sanayideki Neon & Ses dükkanından alt neon taktırdın mı? Gece fena parlıyor!'],
      evening: ['Saat 21:00’de buluşma noktasında toplanıyoruz! Arabanı modifiye et gel!'],
      night: ['Neonlar yandı, turbolar ıslık çalıyor! Bu gece asfaltı ağlatacağız!'],
    },
    schedule: [
      { startMin: 420, endMin: 1200, scene: 'tuner_neon_interior', x: 5, y: 5, activity: 'Neon & Ses Ayarlıyor' },
      { startMin: 1200, endMin: 1560, scene: 'valley_highway', x: 11, y: 16, activity: 'Gece Yarış Buluşması' },
    ],
  },
  {
    id: 'turbo_kaan',
    name: 'Turbo Kaan',
    role: 'Motor & NOS Ustası / Yarışçı',
    shirtColor: '#a82924',
    pantsColor: '#1f232b',
    hairColor: '#1e1b18',
    skinColor: '#dfa980',
    lovedGifts: ['tuning_kit', 'motor_oil'],
    likedGifts: ['energy_drink', 'sucuk'],
    dislikedGifts: ['water'],
    dialogues: {
      morning: ['2JZ Supra ve RB26 Skyline gibisi bir daha gelmez kardeşim!'],
      day: ['Motor & Performans dükkanında arabanı Twin-Turbo ve NOS ile canavara çeviriyoruz!'],
      evening: ['NOS tüplerini doldurduk, gece buluşmasında görüşürüz!'],
      night: ['SHIFT tuşuna basıp mavi nitro alevini açtığında kimse tutamaz seni!'],
    },
    schedule: [
      { startMin: 420, endMin: 1200, scene: 'tuner_engine_interior', x: 6, y: 4, activity: 'Turbo & NOS Kuruyor' },
      { startMin: 1200, endMin: 1560, scene: 'industrial_zone', x: 11, y: 14, activity: 'Sanayi Gece Yarışı' },
    ],
  },
];

export const NPC_MAP: Record<string, NpcDef> = Object.fromEntries(NPCS.map((n) => [n.id, n]));
