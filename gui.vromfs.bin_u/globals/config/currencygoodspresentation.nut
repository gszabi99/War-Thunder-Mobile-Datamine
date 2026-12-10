from "math" import max
from "%appGlobals/currenciesState.nut" import WP, GOLD, WARBOND, EVENT_KEY, NYBOND, NYTOKEN, PLATINUM, APRILINTEL,
  APRILMAPPIECE, APRILDOUBLON, BLACKFRIDAYBOND, HOTMAYBOND, INDEPENDENCEBOND, CHINABOND, RUSSIABOND, ANNIVERSARYBOND, ANNIVERSARYTOKEN,
  HALLOWEENBOND, HALLOWEENTOKEN, VALENTINEBOND, CANDYBOND, LOLLIPOPBOND, CHOCOLATEBOND, LUNARBOND, UKBOND, JAPANBOND, MAPTOKEN
from "currencyPresentation.nut" import getBaseCurrency, getSeasonStr, getCurrencyBigIcon


let presentations = {
  [WP] = [
    { img = "shop_lions_01.avif", amountAtLeast = 0 }
    { img = "shop_lions_02.avif", amountAtLeast = 40000 }
    { img = "shop_lions_03.avif", amountAtLeast = 90000 }
    { img = "shop_lions_04.avif", amountAtLeast = 200000 }
    { img = "shop_lions_05.avif", amountAtLeast = 300000 }
    { img = "shop_lions_06.avif", amountAtLeast = 500000 }
    { img = "shop_lions_07.avif", amountAtLeast = 1000000 }
  ],
  [GOLD] = [
    { img = "shop_eagles_01.avif", amountAtLeast = 0 }
    { img = "shop_eagles_02.avif", amountAtLeast = 400 }
    { img = "shop_eagles_03.avif", amountAtLeast = 1200 }
    { img = "shop_eagles_04.avif", amountAtLeast = 2400 }
    { img = "shop_eagles_05.avif", amountAtLeast = 4000 }
    { img = "shop_eagles_06.avif", amountAtLeast = 8000 }
  ],
  [PLATINUM] = [
    { img = "shop_wolves_01.avif", amountAtLeast = 200 }
    { img = "shop_wolves_02.avif", amountAtLeast = 500 }
    { img = "shop_wolves_03.avif", amountAtLeast = 1000 }
    { img = "shop_wolves_04.avif", amountAtLeast = 5000 }
    { img = "shop_wolves_05.avif", amountAtLeast = 10000 }
  ],
  [NYBOND] = [
    { img = "nybond_goods_2027_01.avif", amountAtLeast = 0 }
    { img = "nybond_goods_2027_02.avif", amountAtLeast = 500 }
    { img = "nybond_goods_2027_03.avif", amountAtLeast = 1500 }
  ],
  [NYTOKEN] = [
    { img = "nytoken_goods_2027_01.avif", amountAtLeast = 0 }
    { img = "nytoken_goods_2027_02.avif", amountAtLeast = 50 }
    { img = "nytoken_goods_2027_03.avif", amountAtLeast = 150 }
  ],
  [APRILINTEL] = [
    { img = "aprilintel_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "aprilintel_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "aprilintel_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [APRILMAPPIECE] = [
    { img = "aprilmappiece_goods_01.avif", amountAtLeast = 0 }
    { img = "aprilmappiece_goods_02.avif", amountAtLeast = 10 }
  ],
  [APRILDOUBLON] = [
    { img = "aprildoublon_goods_01.avif", amountAtLeast = 0 }
    { img = "aprildoublon_goods_02.avif", amountAtLeast = 1001 }
    { img = "aprildoublon_goods_03.avif", amountAtLeast = 3000 }
  ],
  [WARBOND] = [
    { img = "warbond_goods_01.avif", amountAtLeast = 0 }
    { img = "warbond_goods_02.avif", amountAtLeast = 2000 }
    { img = "warbond_goods_03.avif", amountAtLeast = 10000 }
  ],
  [EVENT_KEY] = [
    { img = $"event_keys_01.avif", amountAtLeast = 0 }
    { img = $"event_keys_02.avif", amountAtLeast = 2 }
    { img = $"event_keys_03.avif", amountAtLeast = 10 }
  ],
  [BLACKFRIDAYBOND] = [
    { img = "blackfridaybond_goods_01_2026.avif", amountAtLeast = 0 }
    { img = "blackfridaybond_goods_02_2026.avif", amountAtLeast = 500 }
    { img = "blackfridaybond_goods_03_2026.avif", amountAtLeast = 1500 }
  ],
  [HOTMAYBOND] = [
    { img = "hotmaybond_goods_01.avif", amountAtLeast = 0 }
    { img = "hotmaybond_goods_01.avif", amountAtLeast = 500 }
    { img = "hotmaybond_goods_01.avif", amountAtLeast = 1000 }
  ],
  [INDEPENDENCEBOND] = [
    { img = "independencebond_goods_01.avif", amountAtLeast = 0 }
    { img = "independencebond_goods_02.avif", amountAtLeast = 600 }
    { img = "independencebond_goods_03.avif", amountAtLeast = 3000 }
  ],
  [CHINABOND] = [
    { img = "chinabond_goods_01.avif", amountAtLeast = 0 }
    { img = "chinabond_goods_02.avif", amountAtLeast = 600 }
    { img = "chinabond_goods_03.avif", amountAtLeast = 3000 }
  ],
  [RUSSIABOND] = [
    { img = "russiabond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "russiabond_goods_2026_02.avif", amountAtLeast = 600 }
    { img = "russiabond_goods_2026_03.avif", amountAtLeast = 3000 }
  ],
  [ANNIVERSARYBOND] = [
    { img = "anniversarybond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "anniversarybond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "anniversarybond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [ANNIVERSARYTOKEN] = [
    { img = "anniversarytoken_goods_2026_01.avif", amountAtLeast = 0 }
  ],
  [HALLOWEENBOND] = [
    { img = "halloweenbond_goods_2025_01.avif", amountAtLeast = 0 }
    { img = "halloweenbond_goods_2025_02.avif", amountAtLeast = 500 }
    { img = "halloweenbond_goods_2025_03.avif", amountAtLeast = 1500 }
  ],
  [HALLOWEENTOKEN] = [
    { img = "halloweentoken_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "halloweentoken_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "halloweentoken_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [VALENTINEBOND] = [
    { img = "valentinebond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "valentinebond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "valentinebond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [CANDYBOND] = [
    { img = "candybond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "candybond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "candybond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [LOLLIPOPBOND] = [
    { img = "lollipopbond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "lollipopbond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "lollipopbond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [CHOCOLATEBOND] = [
    { img = "chocolatebond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "chocolatebond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "chocolatebond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [LUNARBOND] = [
    { img = "lunarbond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "lunarbond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "lunarbond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [UKBOND] = [
    { img = "ukbond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "ukbond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "ukbond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [JAPANBOND] = [
    { img = "japanbond_goods_2026_01.avif", amountAtLeast = 0 }
    { img = "japanbond_goods_2026_02.avif", amountAtLeast = 500 }
    { img = "japanbond_goods_2026_03.avif", amountAtLeast = 1500 }
  ],
  [MAPTOKEN] = [
    { img = "maptoken_01_s40.avif", amountAtLeast = 0 }
    { img = "maptoken_02_s40.avif", amountAtLeast = 3 }
    { img = "maptoken_03_s40.avif", amountAtLeast = 4 }
  ]
}

let ctors = {
  [WARBOND] = @(season) [
    {
      img = season != ""
        ? $"warbond_goods_season_{season}_01.avif"
        : "warbond_goods_01.avif"
      fallbackImg = "warbond_goods_01.avif"
      amountAtLeast = 0
    }
    {
      img = season != ""
        ? $"warbond_goods_season_{season}_02.avif"
        : "warbond_goods_02.avif"
      fallbackImg = "warbond_goods_02.avif"
      amountAtLeast = 2000
    }
    {
      img = season != ""
        ? $"warbond_goods_season_{season}_03.avif"
        : "warbond_goods_03.avif"
      fallbackImg = "warbond_goods_03.avif"
      amountAtLeast = 10000
    }
  ],
  [EVENT_KEY] = @(season) [
    {
      img = season != ""
        ? $"event_keys_season_{season}_01.avif"
        : "event_keys_01.avif"
      fallbackImg = "event_keys_01.avif"
      amountAtLeast = 0
    }
    {
      img = season != ""
        ? $"event_keys_season_{season}_02.avif"
        : "event_keys_02.avif"
      fallbackImg = "event_keys_02.avif"
      amountAtLeast = 2
    }
    {
      img = season != ""
        ? $"event_keys_season_{season}_03.avif"
        : "event_keys_03.avif"
      fallbackImg = "event_keys_03.avif"
      amountAtLeast = 10
    }
  ],
}

let defaultCtor = @(curId) [
  {
    img = getCurrencyBigIcon(curId).slice(14), 
    amountAtLeast = 0
  }
]

function mkPresentation(id) {
  let baseId = getBaseCurrency(id)
  let seasonCtor = ctors?[baseId]
  if (seasonCtor != null)
    return seasonCtor(getSeasonStr(id))
  return presentations?[baseId] ?? defaultCtor(id)
}

function getPresentationFull(id) {
  if (id not in presentations)
    presentations[id] <- mkPresentation(id)
  return presentations[id]
}

function getCurrencyGoodsPresentation(id, amount = null) {
  let full = getPresentationFull(id)
  if (amount == null)
    return full[0]
  let nextIdx = full.findindex(@(v) v.amountAtLeast > amount) ?? full.len()
  return full[max(0, nextIdx - 1)]
}

return getCurrencyGoodsPresentation
