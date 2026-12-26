import { GameState, SceneId } from '../types';

export interface MilestoneDef {
  id: string;
  title: string;
  hint: string;
  targetScene: SceneId;
  rewardMoney: number;
  rewardXp: number;
  isComplete: (s: GameState) => boolean;
}

/**
 * Live Cozy Sandbox Objective Tracker
 * Guides new players seamlessly through the entire core loop while keeping full sandbox freedom!
 */
export const MILESTONES: MilestoneDef[] = [
  {
    id: 'm_visit_garage',
    title: 'Dedenin Garajına Bak',
    hint: 'Evin yanındaki Ev Garajına gir ve hurda Doğan SLX’i incele.',
    targetScene: 'home_garage',
    rewardMoney: 200,
    rewardXp: 25,
    isComplete: (s) => s.currentScene === 'home_garage' || Boolean(s.scenarioFlags['visited_garage']),
  },
  {
    id: 'm_ride_scooter',
    title: 'Scooterla Sanayiye Git',
    hint: 'Bahçede F tuşuyla Scooter’a bin, doğu/kuzey yolundan Sanayi Bölgesine sür!',
    targetScene: 'industrial_zone',
    rewardMoney: 250,
    rewardXp: 30,
    isComplete: (s) => s.currentScene === 'industrial_zone' || s.currentScene === 'repair_shop',
  },
  {
    id: 'm_first_repair',
    title: 'İlk Müşterini Tamir Et',
    hint: 'Koç Oto Tamir’e gir, tamir alanında E’ye basıp ilk işi tamamla!',
    targetScene: 'repair_shop',
    rewardMoney: 400,
    rewardXp: 45,
    isComplete: (s) => s.todayStats.jobsCompleted >= 1 || s.level >= 2,
  },
  {
    id: 'm_meet_muhtar',
    title: 'Kasaba Meydanında Muhtarla Tanış',
    hint: 'Kasaba Merkezine git ve Muhtar Kemal ile konuş (!).',
    targetScene: 'town_center',
    rewardMoney: 300,
    rewardXp: 35,
    isComplete: (s) => s.completedScenarios.includes('intro_welcome'),
  },
  {
    id: 'm_dogan_stage1',
    title: 'Doğan SLX: İlk Restorasyon',
    hint: 'Ev Garajında dedenin Tofaş Doğan SLX’inin 1. aşamasını tamamla!',
    targetScene: 'home_garage',
    rewardMoney: 500,
    rewardXp: 65,
    isComplete: (s) => (s.vehicles.find((v) => v.isHeritage)?.heritageStage ?? 0) >= 1,
  },
  {
    id: 'm_customize_shop',
    title: 'Dükkanını Özelleştir',
    hint: 'Dükkanında masa, bilgisayar veya ekipman satın alıp kur.',
    targetScene: 'repair_shop',
    rewardMoney: 450,
    rewardXp: 55,
    isComplete: (s) => s.ownedFurniture.length >= 1,
  },
  {
    id: 'm_hire_apprentice',
    title: 'İlk Çırağını İşe Al',
    hint: 'Sanayi İlan Panosundan veya dükkan masandan bir çırak tut!',
    targetScene: 'industrial_zone',
    rewardMoney: 600,
    rewardXp: 80,
    isComplete: (s) => s.apprentices.length >= 1,
  },
  {
    id: 'm_dogan_drive',
    title: 'Efsaneyi Dirilt (Doğan SLX 5/6)',
    hint: 'Seviye atlayarak Doğan SLX’in motorunu çalıştırıp yola çıkar!',
    targetScene: 'home_garage',
    rewardMoney: 2500,
    rewardXp: 200,
    isComplete: (s) => (s.vehicles.find((v) => v.isHeritage)?.heritageStage ?? 0) >= 5,
  },
];

export function getActiveMilestone(state: GameState): MilestoneDef | null {
  for (const m of MILESTONES) {
    if (!state.scenarioFlags[`done_${m.id}`]) {
      return m;
    }
  }
  return null;
}
