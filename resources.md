# KocValley — Geliştirme Repoları & Oyun Kaynakları

Bu dosya, KocValley projesini **Godot Engine 4 + Antigravity Masaüstü** ile geliştirirken kullanılacak GitHub repolarını ve 2D oyun geliştirme kaynaklarını listeler.

---

## 1. AI & Oyun Geliştirme GitHub Repoları

### Godot 4 + 2D Pixel-Art İçin Öncelikli Repolar
| Repo | Kullanım Amacı |
| --- | --- |
| https://github.com/hi-godot/godot-ai | Godot Engine için AI / MCP entegrasyonu, sahne ve GDScript üretimi |
| https://github.com/htdt/godogen | Godot 4 proje, sahne ve kod üretim skill/araçları |
| https://github.com/gamedev-skills/awesome-gamedev-agent-skills | Godot ve 2D oyun geliştirme için hazır ajan skill koleksiyonu |
| https://github.com/Donchitos/Claude-Code-Game-Studios | Oyun stüdyosu rolleri (Tasarım, Ekonomi Balansı, QA, UI) ve iş akışı |

### Opsiyonel (Tasarım & Stüdyo İş Akışı)
- https://github.com/WhiteTowerAI/ohmygame
- https://github.com/ZSeven-W/dsh-game-studio

### Diğer Motorlar / 3D İçin Arşivlenen Repolar (Godot 2D’de Gerekli Değil)
- https://github.com/majidmanzarpour/threejs-game-skills *(Three.js Web 3D)*
- https://github.com/ahujasid/mcp-for-blender *(Blender 3D)*
- https://github.com/CoplayDev/unity-mcp *(Unity)*
- https://github.com/EpicGames/unreal-engine-skills-for-claude-code-plugin *(Unreal Engine)*

---

## 2. Oyun Geliştirme, Sanat, Ses & Arayüz Kaynakları (20 Kaynak)

### Piksel Sanat, Harita, İkon, Font & Gölgelendirici
1. **game-icons.net** — `https://game-icons.net` — 4.000+ ücretsiz oyun ikonu (CC BY 3.0, kaynak belirterek kullanım).
2. **lospec.com** — `https://lospec.com` — Piksel sanatı renk paletleri ve piksel çizim araçları.
3. **mapeditor.org (Tiled)** — `https://www.mapeditor.org` — Ücretsiz açık kaynak 2D seviye/harita düzenleyici (Godot `TileMapLayer` ile uyumlu).
4. **fonts.google.com** — `https://fonts.google.com` — Açık lisanslı oyun yazı tipleri (ör. *Silkscreen*, *Nunito*, *Press Start 2P*).
5. **shadertoy.com** — `https://www.shadertoy.com` — Gölgelendirici (shader) örnekleri ve kaynak kodları (Godot CanvasItem Shader’a uyarlanabilir).
6. **thebookofshaders.com** — `https://thebookofshaders.com` — Sıfırdan shader programlama rehberi.

### Animasyon, Arayüz, Erişilebilirlik & Mimari
7. **easings.net** — `https://easings.net` — Animasyon ve oyun hissi (juice) için easing eğrileri.
8. **gameuidatabase.com** — `https://www.gameuidatabase.com` — Menü, HUD, envanter ve diyalog arayüz referansları.
9. **gameaccessibilityguidelines.com** — `https://gameaccessibilityguidelines.com` — Erişilebilirlik rehberi (yüksek okunabilirlik fontu, ekran sarsıntısı azaltma, dokunmatik ölçekleme).
10. **redblobgames.com** — `https://www.redblobgames.com` — Yol bulma (A*), ızgara matematiği ve prosedürel harita algoritmaları.
11. **gameprogrammingpatterns.com** — `https://gameprogrammingpatterns.com` — Oyun kodu mimarisi kitabı (State, Observer, Component, Event Queue vb.).

### Ses Efektleri & Müzik
12. **sfxr.me** — `https://sfxr.me` — Tek tıkla retro ses efektleri (para, tıklama, hasar, level atlama).
13. **beepbox.co** — `https://www.beepbox.co` — Tarayıcı tabanlı chiptune oyun müziği üretimi.
14. **freesound.org** — `https://freesound.org` — Çevre, sanayi, kasaba, doğa ve trafik ses efektleri (lisans kontrol edilerek).

### Öğrenme, Game Jam & Bağımsız Oyun Pazarlama
15. **gamedeveloper.com** — `https://www.gamedeveloper.com` — Geliştirici postmortem yazıları ve teknik makaleler.
16. **gdcvault.com/free** — `https://www.gdcvault.com/free` — Ücretsiz GDC konuşmaları arşivi.
17. **itch.io/jams** — `https://itch.io/jams` — Haftalık Game Jam etkinlikleri ve test topluluğu.
18. **steamdb.info** — `https://steamdb.info` — Steam oyuncu sayısı ve fiyat geçmişi analizi.
19. **gamalytic.com** — `https://gamalytic.com` — Bağımsız oyun tahmini satış verileri.
20. **howtomarketagame.com** — `https://howtomarketagame.com` — Bağımsız oyun pazarlama rehberi.

---

## 3. MacBook + Godot 4 Hızlı Başlangıç Komutları

```bash
# 1. Sunucudan temiz referans + varlıkları indir (node_modules / dist / android hariç)
mkdir -p ~/Projects/KocValley-Godot/web-reference
rsync -avz --progress \
  --exclude 'node_modules' --exclude 'dist' --exclude 'android' --exclude 'KocValley.apk' \
  koc@192.168.18.158:/DATA/AppData/kocvalley/ \
  ~/Projects/KocValley-Godot/web-reference/

# 2. Godot 4 kur (macOS Homebrew)
brew install --cask godot

# 3. Godot CLI kısayolu (Antigravity headless test için)
ln -sf /Applications/Godot.app/Contents/MacOS/Godot /usr/local/bin/godot
```
