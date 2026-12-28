# Kullanılan teknolojiler

## Oyun

| Konu | Seçim | Not |
| --- | --- | --- |
| Motor | Godot 4.8 | `godot/project.godot` |
| Dil | GDScript | oyun ve çizim araçları |
| Çizim | GL Compatibility | eski bilgisayar ve telefonda da çalışır |
| Çözünürlük | 1280×720 tuval | `canvas_items`, en-boy oranı genişler |
| Veri | JSON | `godot/data/` |
| Çeviri | gettext (`.pot`, `.po`) | kaynak dil Türkçe |
| Kayıt | JSON dosyası | `user://` klasörü |
| Ayarlar | ConfigFile | `user://settings.cfg` |
| Ses | `AudioStreamGenerator` + OGG | oyun içi müzik ve efektler kodla üretilir; açılış fragmanında `assets/intro/intro_music.ogg` çalar |
| Görsel | PNG | dünya/arayüz görselleri `godot/tools/` betikleriyle, animasyonlu VFX ve özel dekorlar `tools/sprite_forge/` (`agent-sprite-forge` OKLab palet kilidi) ile üretilir |

## Yazı tipleri

- **Kendi piksel yazı tipimiz** (`scripts/ui/pixel_font.gd`): başlık, etiket, düğme ve sayılar. Türkçe, Latin ve Kiril harfleri vardır.
- **Nunito**: uzun açıklamalar.
- **Silkscreen**: eski sürümden kalan dosyalar.

Yayına çıkmadan önce iki dış yazı tipinin lisans dosyaları projeye eklenmelidir; şu an klasörde yoktur.

## Geliştirme ortamı

- **Godot AI eklentisi** (`godot/addons/godot_ai`): editörü yapay zeka aracına bağlar. Oyunun çalışması için gerekli değildir. `project.godot` içindeki `_mcp_game_helper` otomatik yüklemesi de ona aittir; yayın sürümünden önce ikisi birlikte kapatılmalıdır.
- **Git**: ana ve varsayılan dal `main`; canlı Web sürümü `gh-pages` dalından yayınlanır.
- **Sprite Forge (`agent-sprite-forge`)**: proje içi `.agents/skills/` ve `.venv/` altında kuruludur; `tools/sprite_forge/palette_locked/palette.json` (48 renk OKLab kilidi) ve `tools/sprite_forge/kocvalley_forge.py` ile kademeli animasyonlu VFX/dekor üretimi ve piksel QA yapılır.

## Eski web sürümü

Proje bir web prototipi olarak başladı. Kökteki `src/`, `public/`, `index.html`, `vite.config.ts` ve `package.json` ona aittir: TypeScript, Vite, HTML5 Canvas, Android için Capacitor 6, Windows için Electron. `KocValley.apk`, `dist/` ve `android/` da bu dönemdendir.

Godot sürümü bu dosyaları kullanmaz. Yeni özellikler yalnızca `godot/` içine eklenir.

## Kullanılmayanlar

- `assets/shaders/` içindeki iki gölgelendirici ve `autoload/iso.gd`, izometrik denemeden kalmıştır.
- Godot'un fizik gövdeleri, gezinme sistemi ve TileMap düğümü kullanılmaz; bunların yerini kendi kodumuz alır (bkz. [teknikler.md](teknikler.md)).

## Platform durumu

Oyun macOS'ta geliştirildi ve denendi. Dokunmatik arayüz hazırdır. Android için dışa aktarma ayarı (`godot/export_presets.cfg`, `arm64-v8a`, GL Compatibility, sürüm imzalı APK) ve Web için WebAssembly + PWA (`[preset.1]`, tek iş parçacıklı, GitHub Pages) dışa aktarma ayarı eklenmiştir; yerel anahtar deposu (`*.keystore`) ve `godot/export_credentials.cfg` Git dışında tutulur.
