import { ScenarioQuest } from '../types';

/**
 * GENİŞLETİLEBİLİR SENARYO SİSTEMİ
 * İleride eklenecek ana hikaye ve yan görevler buraya kolayca eklenebilir.
 * NPC'ler ile konuşulduğunda koşulu sağlayan aktif senaryolar otomatik tetiklenir.
 */
export const SCENARIOS: ScenarioQuest[] = [
  {
    id: 'intro_welcome',
    title: 'KoçVadisi’nde Yeni Başlangıç',
    giverNpcId: 'muhtar_kemal',
    description: 'Muhtar Kemal ile tanış ve dedenin mirası hakkında ilk bilgileri al.',
    triggerDay: 1,
    triggerMinLevel: 1,
    dialogueLines: [
      'Hoş geldin genç usta! Deden Rahmetli Ali Usta bu vadinin en sevilen tamircisiydi.',
      'Sanayideki küçük dükkan seni bekliyor. Önce telefondan birkaç temel parça sipariş et ve müşteri kabul etmeye başla.',
      'Evin garajındaki o kazalı Doğan SLX de dedenin göz bebeğiydi. Zamanla seviye atladıkça onu yeniden dirilteceğine eminim!',
    ],
    rewardMoney: 350,
    rewardXp: 30,
  },
  {
    id: 'rival_challenge',
    title: 'Sanayide Rekabet',
    giverNpcId: 'hasan_usta',
    description: 'Rakip dükkan sahibi Usta Hasan ile fiyat politikası üzerine konuş.',
    triggerMinLevel: 2,
    dialogueLines: [
      'Bakıyorum yavaş yavaş elin alışmaya başlamış delikanlı.',
      'Fiyatlarını çok kırarsan dükkan kirasını bile çıkaramazsın. Ama kalite ve ekipmanla müşteriyi çekebilirsin.',
      'İleride çırak tutarsan işlerin hızlanır ama maaş ve yemek masrafını sakın unutma!',
    ],
    rewardMoney: 250,
    rewardXp: 45,
  },
  {
    id: 'night_race_intro',
    title: 'Gece Asfaltının Çağrısı',
    giverNpcId: 'yarisci_emre',
    description: 'Yarışçı Emre’den gece sokak yarışlarının kurallarını öğren.',
    triggerMinLevel: 2,
    dialogueLines: [
      'Saat 21:00’den sonra KoçVadisi’nin asfaltı bizimdir.',
      'Her gece haritanın rastgele bir bölgesinde yarış açılır. Haritadan yerini görüp aracınla başlangıç çizgisine gel!',
      'Dikkat: Hasarlı araba yavaş gider, benzinsiz kalırsan yolda kalırsın. Bol şans!',
    ],
    rewardMoney: 300,
    rewardXp: 50,
  },
];
