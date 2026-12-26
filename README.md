# KocValley

**KoçVadisi** kasabasında geçen Stardew Valley tarzı pixel-art tamirci dükkanı, oto ticaret, çırak yetiştirme ve gece sokak yarışı RPG oyunu.

## Çalıştırma (Tarayıcı)

```bash
npm install
npm run dev
```

Varsayılan port: **5173** (`0.0.0.0` üzerinden yerel ağ ve Android tarayıcılardan erişilebilir).

Üretim derlemesi:
```bash
npm run build
npm run preview
```

## Android (Capacitor) & Windows (Electron) Dönüşümü

- **Android**: `capacitor.config.ts` hazırdır:
  ```bash
  npm i @capacitor/core @capacitor/cli @capacitor/android
  npm run build
  npx cap add android
  npx cap sync
  ```
- **Windows**: `electron/main.cjs` hazırdır:
  ```bash
  npm i -D electron electron-builder
  npm run build
  npx electron electron/main.cjs
  ```

## Senaryo & Görev Ekleme

Kendi hikaye ve görevlerini eklemek için `src/data/scenarios.ts` dosyasındaki `SCENARIOS` dizisine yeni görev objeleri eklemen yeterlidir.
