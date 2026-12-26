// Android / iOS wrapping via Capacitor:
// npm i @capacitor/core @capacitor/cli @capacitor/android && npx cap add android && npm run build && npx cap sync
const config = {
  appId: 'com.kocvalley.game',
  appName: 'KocValley',
  webDir: 'dist',
  server: {
    androidScheme: 'https',
  },
  android: {
    allowMixedContent: true,
  },
};

export default config;
