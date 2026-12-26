# Dil dosyaları

Oyunun kaynak dili Türkçedir. Türkçe metinler kodda ve `data/*.json` içinde durur; çeviri yalnızca ekrana yazarken yapılır. Kayıt dosyaları dilden bağımsızdır, oyuncu dili istediği an değiştirebilir.

## Yeni dil eklemek
1. `kocvalley.pot` dosyasını dil koduyla kopyala: `en.po`, `de.po`, `ru.po`…
2. Dosyanın başındaki `Language:` satırına aynı kodu yaz.
3. `msgstr` satırlarını doldur (Poedit gibi bir programla da açılır). İlk üç kayıt ayardır: dilin kendi adı, binlik ve ondalık ayırıcı.
4. Oyunu aç: dil, **Ayarlar → Dil** satırında kendiliğinden görünür. Boş bırakılan metinler Türkçe kalır.

## Metin eklendiğinde ya da değiştiğinde
```
godot --headless --path . -s tools/generate_locale.gd
```
Şablonu yeniler, var olan `.po` dosyalarına yeni metinleri ekler, eski çevirileri korur. Eksik sayısını ve bozuk `%s`/`%d` kalıplarını ekrana yazar. Türkçe metni değişen kayıt yeni sayılır ve yeniden çevrilir.

## Hikaye metinleri
Hikayenin kaynağı proje kökündeki `diyalog.md` dosyasıdır; `data/story.json` elle düzeltilmez. Diyalog değişince sırayla:
```
godot --headless --path . -s tools/build_story.gd
godot --headless --path . -s tools/generate_locale.gd
```
İlk araç dosyayı denetler; hata bulursa satırını yazar ve oyundaki hikayeye dokunmaz.

## Çevirirken
- `%s` metin, `%d` sayı, `%.1f` ondalıklı sayı, `%%` yüzde işaretidir. Sıra değişecekse numara ver: `%2$s – %1$d`.
- ` — `, ` | ` ve `: ` ekranda parçalara ayrılır (etiket, bilgi levhası). Aynen koru.
- `[E]`, `[F]` gibi köşeli ayraçlar tuş resmine dönüşür. Aynen koru.
- `msgctxt "sign"` olanlar **tabeladır**. Yol levhası ve eşya üstü yazılar büyük harfle yazılır. Açıklamadaki piksel sınırına dikkat et: sığmayan yazı önce küçülür, dükkan tabelasında iki satıra iner, yine sığmazsa kısaltılır.

## Kodda yeni metin
- Düz metin `Loc.t("Metin")`, değer içeren metin `Loc.f("%s: %d TL", [ad, fiyat])`. `UiKit` ve menü yardımcıları verilen metni kendisi çevirir.
- Metinleri `+` ile birleştirme; dillerin söz dizimi farklıdır.
- Dükkan tabelası: `scenes.json` içindeki `sign`. Eşya üstü yazı: `tools/pixel_kit.gd` içindeki `text()`; resme basılmaz, `data/sign_texts.json` dosyasına yazılır.

## Yazı tipi
`PixelFont` Latin alfabeli Avrupa dillerini ve Kirili tam içerir. Yunanca Nunito'dan pikselleştirilir. Çince, Japonca, Korece ve Arapça için `assets/fonts` altına ayrıca yazı tipi eklemek gerekir.
