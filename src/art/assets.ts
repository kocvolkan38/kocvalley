export interface SpriteRegistry {
  // Buildings
  b_home?: HTMLImageElement;
  b_garage?: HTMLImageElement;
  b_shop_player?: HTMLImageElement;
  b_shop_rival?: HTMLImageElement;
  b_market?: HTMLImageElement;
  b_restaurant?: HTMLImageElement;
  b_townhall?: HTMLImageElement;
  b_gas_station?: HTMLImageElement;
  b_cottage?: HTMLImageElement;
  b_barber?: HTMLImageElement;
  b_clothes?: HTMLImageElement;
  b_shoes?: HTMLImageElement;
  b_furniture?: HTMLImageElement;
  b_appliances?: HTMLImageElement;
  b_parts?: HTMLImageElement;
  b_tuner_paint?: HTMLImageElement;
  b_tuner_body?: HTMLImageElement;
  b_tuner_neon?: HTMLImageElement;
  b_tuner_engine?: HTMLImageElement;
  b_vacant?: HTMLImageElement;
  b_junk_shack?: HTMLImageElement;

  // Vehicles (12 standard + 7 90s/2000s Tuner icons!)
  v_scooter?: HTMLImageElement;
  v_dogan_scrap?: HTMLImageElement;
  v_dogan_mid?: HTMLImageElement;
  v_dogan_mint?: HTMLImageElement;
  v_hatchback?: HTMLImageElement;
  v_sedan?: HTMLImageElement;
  v_suv?: HTMLImageElement;
  v_sport?: HTMLImageElement;
  v_pickup?: HTMLImageElement;
  v_van?: HTMLImageElement;
  v_taxi?: HTMLImageElement;
  v_classic_coupe?: HTMLImageElement;
  v_tuner_skyline?: HTMLImageElement;
  v_tuner_supra?: HTMLImageElement;
  v_tuner_rx7?: HTMLImageElement;
  v_tuner_civic?: HTMLImageElement;
  v_tuner_evo?: HTMLImageElement;
  v_tuner_e36?: HTMLImageElement;
  v_tuner_s15?: HTMLImageElement;

  // Nature & Town / Sanayi Landscaping Props
  p_tree_spring?: HTMLImageElement;
  p_tree_summer?: HTMLImageElement;
  p_tree_autumn?: HTMLImageElement;
  p_tree_winter?: HTMLImageElement;
  p_fountain?: HTMLImageElement;
  p_food_cart?: HTMLImageElement;

  prop_bench?: HTMLImageElement;
  prop_flowerbed?: HTMLImageElement;
  prop_cafe_table?: HTMLImageElement;
  prop_bush?: HTMLImageElement;
  prop_trash_bin?: HTMLImageElement;
  prop_notice_board?: HTMLImageElement;
  prop_bus_stop?: HTMLImageElement;
  prop_lamp?: HTMLImageElement;
  prop_tires?: HTMLImageElement;
  prop_barrels?: HTMLImageElement;
  prop_dumpster?: HTMLImageElement;
  prop_tea_stools?: HTMLImageElement;
  prop_engine_pallet?: HTMLImageElement;
  prop_cone?: HTMLImageElement;
  prop_compressor?: HTMLImageElement;
  prop_veggie_patch?: HTMLImageElement;
  prop_mailbox?: HTMLImageElement;
  prop_woodpile?: HTMLImageElement;
  prop_well?: HTMLImageElement;
  prop_fuel_island?: HTMLImageElement;
  prop_totem?: HTMLImageElement;
  prop_reeds?: HTMLImageElement;
  prop_hydrant?: HTMLImageElement;
  prop_planter_tree?: HTMLImageElement;
  prop_bike?: HTMLImageElement;
  prop_kiosk?: HTMLImageElement;
  prop_toolbox_cart?: HTMLImageElement;
  prop_car_jack?: HTMLImageElement;
  prop_rock?: HTMLImageElement;
  prop_signpost?: HTMLImageElement;
  prop_atm?: HTMLImageElement;
  prop_pier?: HTMLImageElement;
  prop_scrap_stack?: HTMLImageElement;
  prop_scrap_pile?: HTMLImageElement;
  prop_cargo_box?: HTMLImageElement;
  logo_kocvalley?: HTMLImageElement;

  // Interior Furniture & Clutter
  f_lift?: HTMLImageElement;
  f_cabinet?: HTMLImageElement;
  f_bed?: HTMLImageElement;
  in_kilim_rug?: HTMLImageElement;
  in_sofa?: HTMLImageElement;
  in_tv?: HTMLImageElement;
  in_kitchen?: HTMLImageElement;
  in_fridge?: HTMLImageElement;
  in_dining_table?: HTMLImageElement;
  in_plant?: HTMLImageElement;
  in_window?: HTMLImageElement;
  in_pegboard?: HTMLImageElement;
  in_workbench?: HTMLImageElement;
  in_parts_rack?: HTMLImageElement;
  in_tire_rack?: HTMLImageElement;
  in_market_shelf?: HTMLImageElement;
  in_cooler?: HTMLImageElement;
  in_checkout?: HTMLImageElement;
  in_benmari?: HTMLImageElement;
  in_lokanta_table?: HTMLImageElement;
  in_doner_grill?: HTMLImageElement;
  in_poster?: HTMLImageElement;
  in_extinguisher?: HTMLImageElement;

  // Buyable Home Appliances & Decor
  home_toaster?: HTMLImageElement;
  home_oven?: HTMLImageElement;
  home_espresso?: HTMLImageElement;
  home_bookshelf?: HTMLImageElement;
  home_aquarium?: HTMLImageElement;
  home_big_tv?: HTMLImageElement;
  home_luxury_sofa?: HTMLImageElement;

  // World map illustration
  world_map?: HTMLImageElement;
}

export const SPRITES: SpriteRegistry = {};

export const PORTRAIT_URLS: Record<string, string> = {
  hasan_usta: './assets/portrait_hasan_usta.png',
  simsek_usta: './assets/portrait_simsek_usta.png',
  ayse_abla: './assets/portrait_ayse_abla.png',
  bakkal_ahmet: './assets/portrait_bakkal_ahmet.png',
  memo_satici: './assets/portrait_memo_satici.png',
  galerici_selim: './assets/portrait_galerici_selim.png',
  yarisci_emre: './assets/portrait_yarisci_emre.png',
  muhtar_kemal: './assets/portrait_muhtar_kemal.png',
};

const ASSET_MANIFEST: Array<[keyof SpriteRegistry, string]> = [
  ['b_home', './assets/b_home.png'],
  ['b_garage', './assets/b_garage.png'],
  ['b_shop_player', './assets/b_shop_player.png'],
  ['b_shop_rival', './assets/b_shop_rival.png'],
  ['b_market', './assets/b_market.png'],
  ['b_restaurant', './assets/b_restaurant.png'],
  ['b_townhall', './assets/b_townhall.png'],
  ['b_gas_station', './assets/b_gas_station.png'],
  ['b_cottage', './assets/b_cottage.png'],
  ['b_barber', './assets/b_barber.png'],
  ['b_clothes', './assets/b_clothes.png'],
  ['b_shoes', './assets/b_shoes.png'],
  ['b_furniture', './assets/b_furniture.png'],
  ['b_appliances', './assets/b_appliances.png'],
  ['b_parts', './assets/b_parts.png'],
  ['b_tuner_paint', './assets/b_tuner_paint.png'],
  ['b_tuner_body', './assets/b_tuner_body.png'],
  ['b_tuner_neon', './assets/b_tuner_neon.png'],
  ['b_tuner_engine', './assets/b_tuner_engine.png'],
  ['b_vacant', './assets/b_vacant.png'],
  ['b_junk_shack', './assets/b_junk_shack.png'],

  ['v_scooter', './assets/v_scooter.png'],
  ['v_dogan_scrap', './assets/v_dogan_scrap.png'],
  ['v_dogan_mid', './assets/v_dogan_mid.png'],
  ['v_dogan_mint', './assets/v_dogan_mint.png'],
  ['v_hatchback', './assets/v_hatchback.png'],
  ['v_sedan', './assets/v_sedan.png'],
  ['v_suv', './assets/v_suv.png'],
  ['v_sport', './assets/v_sport.png'],
  ['v_pickup', './assets/v_pickup.png'],
  ['v_van', './assets/v_van.png'],
  ['v_taxi', './assets/v_taxi.png'],
  ['v_classic_coupe', './assets/v_classic_coupe.png'],
  ['v_tuner_skyline', './assets/v_tuner_skyline.png'],
  ['v_tuner_supra', './assets/v_tuner_supra.png'],
  ['v_tuner_rx7', './assets/v_tuner_rx7.png'],
  ['v_tuner_civic', './assets/v_tuner_civic.png'],
  ['v_tuner_evo', './assets/v_tuner_evo.png'],
  ['v_tuner_e36', './assets/v_tuner_e36.png'],
  ['v_tuner_s15', './assets/v_tuner_s15.png'],

  ['p_tree_spring', './assets/p_tree_spring.png'],
  ['p_tree_summer', './assets/p_tree_summer.png'],
  ['p_tree_autumn', './assets/p_tree_autumn.png'],
  ['p_tree_winter', './assets/p_tree_winter.png'],
  ['p_fountain', './assets/p_fountain.png'],
  ['p_food_cart', './assets/p_food_cart.png'],

  ['prop_bench', './assets/prop_bench.png'],
  ['prop_flowerbed', './assets/prop_flowerbed.png'],
  ['prop_cafe_table', './assets/prop_cafe_table.png'],
  ['prop_bush', './assets/prop_bush.png'],
  ['prop_trash_bin', './assets/prop_trash_bin.png'],
  ['prop_notice_board', './assets/prop_notice_board.png'],
  ['prop_bus_stop', './assets/prop_bus_stop.png'],
  ['prop_lamp', './assets/prop_lamp.png'],
  ['prop_tires', './assets/prop_tires.png'],
  ['prop_barrels', './assets/prop_barrels.png'],
  ['prop_dumpster', './assets/prop_dumpster.png'],
  ['prop_tea_stools', './assets/prop_tea_stools.png'],
  ['prop_engine_pallet', './assets/prop_engine_pallet.png'],
  ['prop_cone', './assets/prop_cone.png'],
  ['prop_compressor', './assets/prop_compressor.png'],
  ['prop_veggie_patch', './assets/prop_veggie_patch.png'],
  ['prop_mailbox', './assets/prop_mailbox.png'],
  ['prop_woodpile', './assets/prop_woodpile.png'],
  ['prop_well', './assets/prop_well.png'],
  ['prop_fuel_island', './assets/prop_fuel_island.png'],
  ['prop_totem', './assets/prop_totem.png'],
  ['prop_reeds', './assets/prop_reeds.png'],
  ['prop_hydrant', './assets/prop_hydrant.png'],
  ['prop_planter_tree', './assets/prop_planter_tree.png'],
  ['prop_bike', './assets/prop_bike.png'],
  ['prop_kiosk', './assets/prop_kiosk.png'],
  ['prop_toolbox_cart', './assets/prop_toolbox_cart.png'],
  ['prop_car_jack', './assets/prop_car_jack.png'],
  ['prop_rock', './assets/prop_rock.png'],
  ['prop_signpost', './assets/prop_signpost.png'],
  ['prop_atm', './assets/prop_atm.png'],
  ['prop_pier', './assets/prop_pier.png'],
  ['prop_scrap_stack', './assets/prop_scrap_stack.png'],
  ['prop_scrap_pile', './assets/prop_scrap_pile.png'],
  ['prop_cargo_box', './assets/prop_cargo_box.png'],
  ['logo_kocvalley', './assets/logo_kocvalley.png'],

  ['f_lift', './assets/f_lift.png'],
  ['f_cabinet', './assets/f_cabinet.png'],
  ['f_bed', './assets/f_bed.png'],
  ['in_kilim_rug', './assets/in_kilim_rug.png'],
  ['in_sofa', './assets/in_sofa.png'],
  ['in_tv', './assets/in_tv.png'],
  ['in_kitchen', './assets/in_kitchen.png'],
  ['in_fridge', './assets/in_fridge.png'],
  ['in_dining_table', './assets/in_dining_table.png'],
  ['in_plant', './assets/in_plant.png'],
  ['in_window', './assets/in_window.png'],
  ['in_pegboard', './assets/in_pegboard.png'],
  ['in_workbench', './assets/in_workbench.png'],
  ['in_parts_rack', './assets/in_parts_rack.png'],
  ['in_tire_rack', './assets/in_tire_rack.png'],
  ['in_market_shelf', './assets/in_market_shelf.png'],
  ['in_cooler', './assets/in_cooler.png'],
  ['in_checkout', './assets/in_checkout.png'],
  ['in_benmari', './assets/in_benmari.png'],
  ['in_lokanta_table', './assets/in_lokanta_table.png'],
  ['in_doner_grill', './assets/in_doner_grill.png'],
  ['in_poster', './assets/in_poster.png'],
  ['in_extinguisher', './assets/in_extinguisher.png'],

  ['home_toaster', './assets/home_toaster.png'],
  ['home_oven', './assets/home_oven.png'],
  ['home_espresso', './assets/home_espresso.png'],
  ['home_bookshelf', './assets/home_bookshelf.png'],
  ['home_aquarium', './assets/home_aquarium.png'],
  ['home_big_tv', './assets/home_big_tv.png'],
  ['home_luxury_sofa', './assets/home_luxury_sofa.png'],

  ['world_map', './assets/world_map.png'],
];

let loadedStarted = false;

export function preloadPixelAssets(): Promise<void> {
  if (loadedStarted) return Promise.resolve();
  loadedStarted = true;

  return Promise.all(
    ASSET_MANIFEST.map(
      ([key, src]) =>
        new Promise<void>((resolve) => {
          const img = new Image();
          img.onload = () => {
            SPRITES[key] = img;
            resolve();
          };
          img.onerror = () => resolve();
          img.src = src;
        })
    )
  ).then(() => {});
}

const tintCache = new Map<string, HTMLCanvasElement>();

export function getTintedVehicleImage(
  baseImg: HTMLImageElement,
  hexColor: string,
  cacheId: string
): HTMLCanvasElement {
  const key = `${cacheId}_${hexColor}`;
  const hit = tintCache.get(key);
  if (hit) return hit;

  const c = document.createElement('canvas');
  c.width = baseImg.naturalWidth;
  c.height = baseImg.naturalHeight;
  const ctx = c.getContext('2d')!;
  ctx.imageSmoothingEnabled = false;
  ctx.drawImage(baseImg, 0, 0);

  const imgData = ctx.getImageData(0, 0, c.width, c.height);
  const d = imgData.data;
  const n = parseInt(hexColor.replace('#', ''), 16);
  const tr = (n >> 16) & 255;
  const tg = (n >> 8) & 255;
  const tb = n & 255;

  for (let i = 0; i < d.length; i += 4) {
    const a = d[i + 3];
    if (a < 128) continue;
    const r = d[i];
    const g = d[i + 1];
    const b = d[i + 2];
    const lum = (r + g + b) / 3;
    const sat = Math.max(r, g, b) - Math.min(r, g, b);
    if (lum > 110 && sat < 38) {
      const f = lum / 235;
      d[i] = Math.min(255, Math.round(tr * f));
      d[i + 1] = Math.min(255, Math.round(tg * f));
      d[i + 2] = Math.min(255, Math.round(tb * f));
    }
  }
  ctx.putImageData(imgData, 0, 0);
  tintCache.set(key, c);
  return c;
}
