const eventBgFallback = "ui/images/event_bg.avif"

let genParams = {
  name = @(name) name
  locId = @(name) $"events/name/{name}"
  icon = @(name) $"ui/gameuiskin#icon_event_{name}.svg"
  image = @(name)  name.startswith("season_")
    ? $"ui/gameuiskin#banner_event_{name}.avif"
    : $"ui/gameuiskin#icon_{name}_shop.avif"
  color = @(_) 0xA5FF2B00
  imageOffset = @(_) [0, 0]
  imageSizeMul = @(_) 1.0
  imageTabOffset = @(_) [0, 0]
  bg = @(name) name == "" ? eventBgFallback : $"ui/images/event_bg_{name}.avif"
  gamercardItems = @(_) []
  mapQuestsArt = @(_) {} 
  mapHelpTokensLocId = @(_) "treeEvent/help/getMapTokens"
  mapHelpRouteImage = @(_) null

  
  bgUnits = @(_) null 
  hasConsumablePlate = @(_) false
  
  
}

let presentations = {
  season_5 = { color = 0xA500A556 }
  season_6 = { imageOffset = [0, -0.06] }
  season_7 = { color = 0xA584C827, imageOffset = [0, -0.08] }
  season_8 = { color = 0xA50A65B1 }
  season_9 = { color = 0XA57E34FF }
  season_11 = { color = 0xFFFFBB10 }
  season_12 = { color = 0xFFFF8000 }
  season_13 = { color = 0xFF2E87D9 }
  season_14 = { color = 0xFF00A556 }
  season_15 = { color = 0xFF5C67FB, imageSizeMul = 2 }
  season_16 = { color = 0xFF85C523 }
  season_17 = { color = 0xB3E50606 }
  season_18 = { color = 0xFFFFBB10 }
  season_19 = { color = 0xFF9CB3Df }
  season_20 = { color = 0xFF2F48EC }
  season_21 = { color = 0xFFFE6F71 }
  season_22 = { color = 0xFFE9AB11, imageSizeMul = 1.8 }
  season_23 = { color = 0xFFBC0022 }
  season_24 = { color = 0xFFFC7724 }
  season_25 = { color = 0xFFADDB76 }
  season_26 = { color = 0xFFC3EBFF }
  season_27 = { color = 0xFFE9AB10 }
  season_28 = { color = 0xFF397EE6 }
  season_29 = { color = 0xFF36B388 }
  season_30 = { color = 0xFFBC0022 }
  season_31 = { color = 0xFF8FDE16 }
  season_32 = { color = 0xFFFE5D18 }
  season_33 = { color = 0xFFCF142B }
  season_34 = { color = 0xFF2A4C94 }
  season_35 = { color = 0xFFE97611 }
  season_36 = { color = 0xFFFE6F71 }
  season_37 = { color = 0xFF191970 }
  season_38 = { color = 0xFFCC0000, dimColor = 0x80000000 }
  season_39 = { color = 0xFFE9AB11, bg = "ui/images/event_s39_background.avif" }
  season_40 = { color = 0xFFC3EBFF }
  season_41 = { color = 0xFF0047AB }
  nybond                       = { bg = "ui/bkg/login_bkg_new_year_2027.avif" }
  blackfridaybond              = { bg = "ui/bkg/event_bg_black_friday_2026.avif" }
  event_black_friday_season    = { bg = "ui/images/event_bg_season_14.avif" }
  black_friday_2026 = {
    bg = "ui/bkg/event_bg_black_friday_2026.avif"
    icon = "ui/gameuiskin#icon_event_black_friday_2025.svg"
  }
  black_friday_2025            = {
    image = $"ui/gameuiskin/icon_event_event_black_friday_shop.avif",
    bg = "ui/images/event_bg_season_27.avif"
  }
  event_new_year               = {
    icon = "ui/gameuiskin#icon_event_christmas.svg",
    bg = "ui/images/event_bg_christmas_2024.avif",
    gamercardItems = [ "firework_kit" ]
  }
  china_tanks_early_access        = {
    bg = "ui/images/event_bg_lunar.avif"
  }
  event_lunar_ny_season        = {
    icon = "ui/gameuiskin#icon_event_event_lunar_ny_season.svg",
    bg = "ui/images/event_bg_lunar.avif",
    gamercardItems = [ "firework_kit" ]
  }
  patrick_day_2026  = {
    icon = "ui/gameuiskin#icon_event_patrick_day.svg"
  }
  event_april_2025  = {
    icon = "ui/gameuiskin#icon_event_april_2025.svg",
    bg = "ui/images/event_bg_event_april_2025.avif"
  }
  season_37_main_event = {
    icon = "ui/gameuiskin#icon_event_april_2025.svg"
    mapSceneBg = "ui/images/event_s37_background.avif"
    bgMap = {
      image = "ui/images/event_s37_monitor.avif"
      offs = [80, 170, 190, 170] 
    }
  }
  season_40_main_event = {
    locId = "events/name/season_40"
    icon = "ui/gameuiskin#icon_event_season_40.svg"
    mapSceneBg = "ui/images/event_s40_background.avif"
    mapQuestsArt = {
      page_1_main_1_season_40 = { image = "ui/images/collections/event_map_s40_01.avif" }
      page_1_main_2_season_40 = { image = "ui/images/collections/event_map_s40_02.avif" }
      page_2_main_1_season_40 = { image = "ui/images/collections/event_map_s40_03.avif" }
      page_2_main_2_season_40 = { image = "ui/images/collections/event_map_s40_04.avif" }
      page_2_main_3_season_40 = { image = "ui/images/collections/event_map_s40_05.avif" }
      page_3_main_1_season_40 = { image = "ui/images/collections/event_map_s40_06.avif" }
      page_3_main_2_season_40 = { image = "ui/images/collections/event_map_s40_07.avif" }
      page_3_main_3_season_40 = { image = "ui/images/collections/event_map_s40_08.avif" }
      page_4_main_1_season_40 = { image = "ui/images/collections/event_map_s40_09.avif" }
      page_4_main_2_season_40 = { image = "ui/images/collections/event_map_s40_10.avif" }
    }
    mapHelpTokensLocId = "treeEvent/help/getMapTokens/season_40"
    mapHelpRouteImage = "ui/gameuiskin#event_s40_tutor.avif"
  }
  april_event_2026  = {
    image = $"ui/gameuiskin/icon_event_april_2026_shop.avif",
    icon = "ui/gameuiskin#icon_event_april_2026.svg",
    bg = "ui/images/event_bg_event_april_2026.avif"
    bgUnits = ["us_bulldog", "germ_trixter", "ussr_sht_1", "cn_victor"]
  }
  hot_may                      = {
    icon = "ui/gameuiskin#icon_event_hot_may.svg",
    bg = "ui/images/event_bg_season_20.avif"
  }
  hotmaybond                   = { bg = "ui/images/event_bg_season_20.avif" }
  event_russia_united_day      = {
    icon = "ui/gameuiskin#icon_event_russia_united_day_2026.svg"
    image = "ui/gameuiskin#icon_event_russia_united_day_2026_shop.avif"
    bg = "ui/bkg/login_bkg_unitedwestand_2026.avif"
  }
  russiabond                  = { bg = "ui/bkg/login_bkg_unitedwestand_2026.avif" }
  event_china_national_day     = {
    icon = "ui/gameuiskin#icon_event_china_national_day_2026.svg"
    image = "ui/gameuiskin#icon_event_china_national_day_2026_shop.avif"
  }
  chinabond                    = { bg = "ui/images/event_bg_event_china_national_day.avif" }
  independencebond             = { bg = "ui/images/event_bg_event_independence_day.avif" }
  anniversary_2025             = { bg = "ui/images/event_bg_anniversary_2025.avif", gamercardItems = [ "firework_kit" ] }
  anniversarybond              = { bg = "ui/bkg/login_bkg_anniversary_2026.avif" }
  anniversary_2026             = {
    image = $"ui/gameuiskin/icon_event_anniversary_2026_shop.avif",
    icon = "ui/gameuiskin#icon_event_anniversary_2026.svg",
    bg = "ui/bkg/login_bkg_anniversary_2026.avif"
    bgColor = 0xFF999999,
    descLocId = "events/toBattle/anniversary_2026"
  }
  anniversarytoken             = { bg = "ui/bkg/login_bkg_anniversary_2026.avif" }
  halloween_2025               = { bg = "ui/images/event_bg_halloween_2025.avif" }
  halloween_2026               = {
    icon = "ui/gameuiskin#icon_event_halloween_2025.svg"
    bg = "ui/bkg/login_bkg_halloween_2026.avif"
    dimColor = 0x80000000
    descLocId = "events/toBattle/halloween_2026"
  }
  new_year_2027                = {
    icon = "ui/gameuiskin#icon_event_christmas.svg"
    bg = "ui/bkg/login_bkg_new_year_2027.avif"
    bgColor = 0xFF999999,
    gamercardItems = [ "firework_kit" ]
  }
  nytoken                      = { bg = "ui/bkg/login_bkg_new_year_2027.avif" }
  new_year_2026                = {
    image = $"ui/gameuiskin/icon_event_christmas_shop.avif",
    icon = "ui/gameuiskin#icon_event_christmas.svg",
    bg = "new_year_2026",
    gamercardItems = [ "firework_kit" ]
  }
  valentine_day_2026                = {
    image = $"ui/gameuiskin/icon_event_valentine_day_shop.avif",
    icon = "ui/gameuiskin#icon_event_event_valentine_day.svg",
    bg = "ui/images/event_bg_valentine_day_2026.avif"
  }
  lunar_ny_2026                = {
    image = $"ui/gameuiskin/icon_event_lunar_ny_shop.avif",
    icon = "ui/gameuiskin#icon_event_event_lunar_ny_season.svg",
    bg = "ui/images/event_bg_lunar_ny_2026.avif",
    gamercardItems = [ "firework_kit" ]
  }
  uk_spending                = {
    image = $"ui/gameuiskin/icon_uk_spending_shop.avif",
    bg = "ui/images/event_bg_uk_air_early_access.avif",
  }
  uk_air_release                = {
    bg = "ui/images/event_bg_uk_air_early_access.avif",
    icon = "ui/gameuiskin#icon_event_uk_spending.svg",
  }
  japan_spending                = {
    image = $"ui/gameuiskin/icon_japan_tanks_spending_shop.avif",
    bg = "ui/images/event_bg_japan_tanks_early_access.avif",
    bgColor = 0xFF999999,
    icon = "ui/gameuiskin#icon_event_japan_tanks_spending.svg",
  }
  collectors_pass_tanks         = {
    image = $"ui/gameuiskin#events_chest_icon.svg"
    icon = "ui/gameuiskin#events_chest_icon.svg"
    bg = "ui/images/blueprint_folder_bg_tanks.avif",
  }
  collectors_pass_ships         = {
    image = $"ui/gameuiskin#events_chest_icon.svg"
    icon = "ui/gameuiskin#events_chest_icon.svg"
    bg = "ui/images/ship_blueprint_bg.avif",
  }
  collectors_pass_air           = {
    image = $"ui/gameuiskin#events_chest_icon.svg"
    icon = "ui/gameuiskin#events_chest_icon.svg"
    bg = "ui/images/air_beta_access_bg.avif",
  }
  aprilintel                   = { bg = "ui/images/event_bg_event_april_2026.avif" }
  halloweenbond                = { bg = "ui/bkg/login_bkg_halloween_2026.avif" }
  halloweentoken               = { bg = "ui/bkg/login_bkg_halloween_2026.avif" }
  valentinebond                = { bg = "ui/images/event_bg_valentine_day_2026.avif" }
  candybond                    = { bg = "ui/images/event_bg_valentine_day_2026.avif" }
  lollipopbond                 = { bg = "ui/images/event_bg_valentine_day_2026.avif" }
  chocolatebond                = { bg = "ui/images/event_bg_valentine_day_2026.avif" }
  lunarbond                    = { bg = "ui/images/event_bg_lunar.avif" }
  japanbond                    = { bg = "ui/images/event_bg_japan_tanks_early_access.avif", bgColor = 0xFF999999 }
  event_leyte_battle           = { imageSizeMul = 1.4 }
  tank_constructor_birthday    = { image = $"ui/gameuiskin/icon_event_event_black_friday_shop.avif" }
  event_litvyak_birthday       = { bg = "ui/images/event_bg_season_36.avif" }
  bmpt_2026_1 = {
    icon = "ui/gameuiskin#icon_event_bmpt_2026_prem.svg"
    bg = "ui/images/event_bg_season_37.avif"
  }
  bmpt_2026_2 = {
    icon = "ui/gameuiskin#icon_event_bmpt_2026_72.svg"
    bg = "ui/images/event_bg_season_37.avif"
  }
  offers_event                 = { locId = "events/name/challenge", bg = "ui/images/event_bg_season_35.avif" }
  premiere_challenge_first     = { locId = "events/name/challenge", bg = "ui/images/event_bg_season_35.avif" }
  premiere_challenge_second    = { locId = "events/name/challenge", bg = "ui/images/event_bg_season_35.avif" }
  rerun_offers_event           = { locId = "events/name/challenge", bg = "ui/images/event_bg_season_35.avif" }
  yearly_achievements          = { locId = "mainmenu/yearlyAchievements" }
}

let seasonFlagsRotation = {
  ship = ["major_banner_buoy_even", "major_banner_buoy_odd"],
  tank = ["major_banner_even", "major_banner_odd"],
  air = ["major_banner_wall_even", "major_banner_wall_odd"],
}

let eventSectionOrder = { daily = 0, weekly = 1 }

function mkEventPresentation(name) {
  let res = presentations?[name] ?? {}
  foreach (id, gen in genParams)
    if (id not in res)
      res[id] <- gen(name)
  return res
}

let cache = {}

function getEventPresentation(name) {
  let n = name ?? ""
  if (n not in cache)
    cache[n] <- mkEventPresentation(n)
  return cache[n]
}

return {
  getEventPresentation
  eventBgFallback
  seasonFlagsRotation
  eventSectionOrder
}
