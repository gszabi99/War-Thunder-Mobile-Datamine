from "dagor.localize" import loc
import "regexp2" as regexp2
from "%sqstd/functools.nut" import memoize
from "%sqstd/math.nut" import getRomanNumeral


let customLootboxImages = {
  every_day_award_first = "ui/gameuiskin/every_day_award_medium_pack.avif"

  event_small_season_1                 = "ui/gameuiskin/event_small.avif"

  event_special_tanks_christmas_2023   = "ui/gameuiskin/event_special_ships_christmas_2023.avif"
  event_special_tanks_april_2024       = "ui/gameuiskin/event_special_ships_april_2024.avif"
  event_special_tanks_anniversary_2024       = "ui/gameuiskin/event_special_anniversary_2024.avif"
  event_special_ships_anniversary_2024       = "ui/gameuiskin/event_special_anniversary_2024.avif"

  event_special_tanks_halloween_2024         = "ui/gameuiskin/event_special_halloween_2024.avif"
  event_special_ships_halloween_2024         = "ui/gameuiskin/event_special_halloween_2024.avif"
  event_special_air_halloween_2024           = "ui/gameuiskin/event_special_halloween_2024.avif"

  event_special_tanks_new_year_2025         = "ui/gameuiskin/event_special_ships_christmas_2024.avif"
  event_special_ships_new_year_2025         = "ui/gameuiskin/event_special_ships_christmas_2024.avif"
  event_special_air_new_year_2025           = "ui/gameuiskin/event_special_ships_christmas_2024.avif"

  event_special_gift_tanks_new_year_2025         = "ui/gameuiskin/event_christmas_gift_box.avif"
  event_special_gift_ships_new_year_2025         = "ui/gameuiskin/event_christmas_gift_box.avif"
  event_special_gift_air_new_year_2025           = "ui/gameuiskin/event_christmas_gift_box.avif"

  event_special_tanks_lunar_ny_2025         = "ui/gameuiskin/event_special_lunar_ny.avif"
  event_special_ships_lunar_ny_2025         = "ui/gameuiskin/event_special_lunar_ny.avif"
  event_special_air_lunar_ny_2025           = "ui/gameuiskin/event_special_lunar_ny.avif"

  event_special_tanks_russia_united_day_2026 = "ui/gameuiskin/event_special_russia_united_day_2026_box.avif"
  event_special_ships_russia_united_day_2026 = "ui/gameuiskin/event_special_russia_united_day_2026_box.avif"
  event_special_air_russia_united_day_2026 = "ui/gameuiskin/event_special_russia_united_day_2026_box.avif"
  event_special_tanks_china_national_day_2026 = "ui/gameuiskin/event_special_china_national_day_2026_box.avif"
  event_special_tanks_independence_2025       = "ui/gameuiskin/event_special_independence_2025.avif"
  event_special_ships_independence_2025       = "ui/gameuiskin/event_special_independence_2025.avif"
  event_special_air_independence_2025         = "ui/gameuiskin/event_special_independence_2025.avif"

  event_special_gift_tanks_anniversary_2025      = "ui/gameuiskin/event_anniversary_gift_box.avif"
  event_special_gift_ships_anniversary_2025      = "ui/gameuiskin/event_anniversary_gift_box.avif"
  event_special_gift_air_anniversary_2025        = "ui/gameuiskin/event_anniversary_gift_box.avif"

  april_event_2026_tanks      = "ui/gameuiskin/event_special_april_event_2026.avif"
  april_event_2026_ships      = "ui/gameuiskin/event_special_april_event_2026.avif"
  april_event_2026_air        = "ui/gameuiskin/event_special_april_event_2026.avif"

  new_year_event_2027_tanks     = "ui/gameuiskin/new_year_2027_lootbox.avif"
  new_year_event_2027_ships     = "ui/gameuiskin/new_year_2027_lootbox.avif"
  new_year_event_2027_air       = "ui/gameuiskin/new_year_2027_lootbox.avif"

  halloween_event_2026_tanks = "ui/gameuiskin/halloween_2026_lootbox.avif"
  halloween_event_2026_ships = "ui/gameuiskin/halloween_2026_lootbox.avif"
  halloween_event_2026_air = "ui/gameuiskin/halloween_2026_lootbox.avif"

  anniversary_event_2026_tanks      = "ui/gameuiskin/anniversary_2026_lootbox.avif"
  anniversary_event_2026_ships      = "ui/gameuiskin/anniversary_2026_lootbox.avif"
  anniversary_event_2026_air        = "ui/gameuiskin/anniversary_2026_lootbox.avif"

  operation_pass_infinite_lootbox_tanks           = "ui/gameuiskin/battle_pass_infinite_lootbox.avif"
  operation_pass_infinite_lootbox_ships           = "ui/gameuiskin/battle_pass_infinite_lootbox.avif"
  operation_pass_infinite_lootbox_air             = "ui/gameuiskin/battle_pass_infinite_lootbox.avif"

  event_special_china_tanks_spending_event        = "ui/gameuiskin/event_special_lunar_ny.avif"
  black_friday_2026_tanks_spending_box            = "ui/gameuiskin/wtm_lootbox_icon_black_friday.avif"
  black_friday_2026_ships_spending_box            = "ui/gameuiskin/wtm_lootbox_icon_black_friday.avif"
  black_friday_2026_air_spending_box              = "ui/gameuiskin/wtm_lootbox_icon_black_friday.avif"
  valentine_day_candy_lootbox                     = "ui/gameuiskin/valentine_day_candy_lootbox.avif"
  valentine_day_extra_reward_lootbox              = "ui/gameuiskin/valentine_day_candy_lootbox.avif"

  past_events_box_tanks_seasons_1_to_3 = "ui/gameuiskin/past_events_box_ships_seasons_1_to_3.avif"
  past_events_box_ships_seasons_1_to_4 = "ui/gameuiskin/past_events_box_ships_seasons_1_to_3.avif"
  past_events_box_tanks_seasons_1_to_4 = "ui/gameuiskin/past_events_box_ships_seasons_1_to_3.avif"
  past_events_box_tanks_seasons_1_to_5 = "ui/gameuiskin/past_events_box_ships_seasons_1_to_5.avif"
  past_events_box_ships_seasons_1_to_6 = "ui/gameuiskin/past_events_box.avif"
  past_events_box_tanks_seasons_1_to_6 = "ui/gameuiskin/past_events_box.avif"
  past_events_box_ships_seasons_1_to_7 = "ui/gameuiskin/past_events_box.avif"
  past_events_box_tanks_seasons_1_to_7 = "ui/gameuiskin/past_events_box.avif"
  past_events_box_ships_seasons_1_to_8 = "ui/gameuiskin/past_events_box_seasons_1_to_8.avif"
  past_events_box_tanks_seasons_1_to_8 = "ui/gameuiskin/past_events_box_seasons_1_to_8.avif"
  past_events_box_ships_seasons_1_to_9 = "ui/gameuiskin/past_events_box_seasons_1_to_9.avif"
  past_events_box_tanks_seasons_1_to_9 = "ui/gameuiskin/past_events_box_seasons_1_to_9.avif"
  past_events_box_ships_seasons_1_to_10 = "ui/gameuiskin/past_events_box_seasons_1_to_10.avif"
  past_events_box_tanks_seasons_1_to_10 = "ui/gameuiskin/past_events_box_seasons_1_to_10.avif"
  past_events_box_ships_seasons_1_to_11 = "ui/gameuiskin/past_events_box_seasons_1_to_11.avif"
  past_events_box_tanks_seasons_1_to_11 = "ui/gameuiskin/past_events_box_seasons_1_to_11.avif"
  past_events_box_ships_seasons_1_to_12 = "ui/gameuiskin/past_events_box_seasons_1_to_12.avif"
  past_events_box_tanks_seasons_1_to_12 = "ui/gameuiskin/past_events_box_seasons_1_to_12.avif"
  past_events_box_ships_seasons_1_to_13 = "ui/gameuiskin/past_events_box_seasons_1_to_13.avif"
  past_events_box_tanks_seasons_1_to_13 = "ui/gameuiskin/past_events_box_seasons_1_to_13.avif"
  past_events_box_ships_seasons_1_to_14 = "ui/gameuiskin/past_events_box_seasons_1_to_14.avif"
  past_events_box_tanks_seasons_1_to_14 = "ui/gameuiskin/past_events_box_seasons_1_to_14.avif"
  past_events_box_ships_seasons_1_to_15 = "ui/gameuiskin/past_events_box_seasons_1_to_15.avif"
  past_events_box_tanks_seasons_1_to_15 = "ui/gameuiskin/past_events_box_seasons_1_to_15.avif"
  past_events_box_tanks_seasons_1_to_16 = "ui/gameuiskin/past_events_box_seasons_1_to_16.avif"
  past_events_box_ships_seasons_1_to_16 = "ui/gameuiskin/past_events_box_seasons_1_to_16.avif"
  past_events_box_air_seasons_1_to_16 = "ui/gameuiskin/past_events_box_seasons_1_to_16.avif"
  past_events_box_tanks_seasons_1_to_17 = "ui/gameuiskin/past_events_box_seasons_1_to_17.avif"
  past_events_box_ships_seasons_1_to_17 = "ui/gameuiskin/past_events_box_seasons_1_to_17.avif"
  past_events_box_air_seasons_1_to_17 = "ui/gameuiskin/past_events_box_seasons_1_to_17.avif"
  past_events_box_tanks_seasons_1_to_18 = "ui/gameuiskin/past_events_box_seasons_1_to_18.avif"
  past_events_box_ships_seasons_1_to_18 = "ui/gameuiskin/past_events_box_seasons_1_to_18.avif"
  past_events_box_air_seasons_1_to_18 = "ui/gameuiskin/past_events_box_seasons_1_to_18.avif"
  past_events_box_tanks_seasons_1_to_19 = "ui/gameuiskin/past_events_box_seasons_1_to_19.avif"
  past_events_box_ships_seasons_1_to_19 = "ui/gameuiskin/past_events_box_seasons_1_to_19.avif"
  past_events_box_air_seasons_1_to_19 = "ui/gameuiskin/past_events_box_seasons_1_to_19.avif"
  past_events_box_tanks_seasons_1_to_20 = "ui/gameuiskin/past_events_box_seasons_1_to_20.avif"
  past_events_box_ships_seasons_1_to_20 = "ui/gameuiskin/past_events_box_seasons_1_to_20.avif"
  past_events_box_air_seasons_1_to_20 = "ui/gameuiskin/past_events_box_seasons_1_to_20.avif"
  past_events_box_tanks_seasons_1_to_21 = "ui/gameuiskin/past_events_box_seasons_1_to_21.avif"
  past_events_box_ships_seasons_1_to_21 = "ui/gameuiskin/past_events_box_seasons_1_to_21.avif"
  past_events_box_air_seasons_1_to_21 = "ui/gameuiskin/past_events_box_seasons_1_to_21.avif"
  past_events_box_tanks_seasons_1_to_22 = "ui/gameuiskin/past_events_box_seasons_1_to_22.avif"
  past_events_box_ships_seasons_1_to_22 = "ui/gameuiskin/past_events_box_seasons_1_to_22.avif"
  past_events_box_air_seasons_1_to_22 = "ui/gameuiskin/past_events_box_seasons_1_to_22.avif"
  past_events_box_tanks_seasons_1_to_23 = "ui/gameuiskin/past_events_box_seasons_1_to_23.avif"
  past_events_box_ships_seasons_1_to_23 = "ui/gameuiskin/past_events_box_seasons_1_to_23.avif"
  past_events_box_air_seasons_1_to_23 = "ui/gameuiskin/past_events_box_seasons_1_to_23.avif"
  past_events_box_tanks_seasons_1_to_24 = "ui/gameuiskin/past_events_box_seasons_1_to_24.avif"
  past_events_box_ships_seasons_1_to_24 = "ui/gameuiskin/past_events_box_seasons_1_to_24.avif"
  past_events_box_air_seasons_1_to_24 = "ui/gameuiskin/past_events_box_seasons_1_to_24.avif"
  past_events_box_tanks_seasons_1_to_25 = "ui/gameuiskin/past_events_box_seasons_1_to_25.avif"
  past_events_box_ships_seasons_1_to_25 = "ui/gameuiskin/past_events_box_seasons_1_to_25.avif"
  past_events_box_air_seasons_1_to_25 = "ui/gameuiskin/past_events_box_seasons_1_to_25.avif"
  past_events_box_tanks_seasons_1_to_26 = "ui/gameuiskin/past_events_box_seasons_1_to_26.avif"
  past_events_box_ships_seasons_1_to_26 = "ui/gameuiskin/past_events_box_seasons_1_to_26.avif"
  past_events_box_air_seasons_1_to_26 = "ui/gameuiskin/past_events_box_seasons_1_to_26.avif"
  past_events_box_tanks_seasons_1_to_27 = "ui/gameuiskin/past_events_box_seasons_1_to_27.avif"
  past_events_box_ships_seasons_1_to_27 = "ui/gameuiskin/past_events_box_seasons_1_to_27.avif"
  past_events_box_air_seasons_1_to_27 = "ui/gameuiskin/past_events_box_seasons_1_to_27.avif"
  past_events_box_tanks_seasons_1_to_28 = "ui/gameuiskin/past_events_box_seasons_1_to_28.avif"
  past_events_box_ships_seasons_1_to_28 = "ui/gameuiskin/past_events_box_seasons_1_to_28.avif"
  past_events_box_air_seasons_1_to_28 = "ui/gameuiskin/past_events_box_seasons_1_to_28.avif"
  past_events_box_tanks_seasons_1_to_29 = "ui/gameuiskin/past_events_box_seasons_1_to_29.avif"
  past_events_box_ships_seasons_1_to_29 = "ui/gameuiskin/past_events_box_seasons_1_to_29.avif"
  past_events_box_air_seasons_1_to_29 = "ui/gameuiskin/past_events_box_seasons_1_to_29.avif"
  past_events_box_tanks_seasons_1_to_30 = "ui/gameuiskin/past_events_box_seasons_1_to_30.avif"
  past_events_box_ships_seasons_1_to_30 = "ui/gameuiskin/past_events_box_seasons_1_to_30.avif"
  past_events_box_air_seasons_1_to_30 = "ui/gameuiskin/past_events_box_seasons_1_to_30.avif"
  past_events_box_tanks_seasons_1_to_31 = "ui/gameuiskin/past_events_box_seasons_1_to_31.avif"
  past_events_box_ships_seasons_1_to_31 = "ui/gameuiskin/past_events_box_seasons_1_to_31.avif"
  past_events_box_air_seasons_1_to_31 = "ui/gameuiskin/past_events_box_seasons_1_to_31.avif"
  past_events_box_tanks_seasons_1_to_32 = "ui/gameuiskin/past_events_box_seasons_1_to_32.avif"
  past_events_box_ships_seasons_1_to_32 = "ui/gameuiskin/past_events_box_seasons_1_to_32.avif"
  past_events_box_air_seasons_1_to_32 = "ui/gameuiskin/past_events_box_seasons_1_to_32.avif"
  past_events_box_tanks_seasons_1_to_33 = "ui/gameuiskin/past_events_box_seasons_1_to_33.avif"
  past_events_box_ships_seasons_1_to_33 = "ui/gameuiskin/past_events_box_seasons_1_to_33.avif"
  past_events_box_air_seasons_1_to_33 = "ui/gameuiskin/past_events_box_seasons_1_to_33.avif"
  past_events_box_tanks_seasons_1_to_34 = "ui/gameuiskin/past_events_box_seasons_1_to_34.avif"
  past_events_box_ships_seasons_1_to_34 = "ui/gameuiskin/past_events_box_seasons_1_to_34.avif"
  past_events_box_air_seasons_1_to_34 = "ui/gameuiskin/past_events_box_seasons_1_to_34.avif"
  past_events_box_tanks_seasons_1_to_35 = "ui/gameuiskin/past_events_box_seasons_1_to_35.avif"
  past_events_box_tanks_seasons_1_to_36 = "ui/gameuiskin/past_events_box_seasons_1_to_36.avif"
  past_events_box_tanks_seasons_1_to_37 = "ui/gameuiskin/past_events_box_seasons_1_to_37.avif"
  past_events_box_tanks_seasons_1_to_38 = "ui/gameuiskin/past_events_box_seasons_1_to_38.avif"
  past_events_box_ships_seasons_1_to_35 = "ui/gameuiskin/past_events_box_seasons_1_to_35.avif"
  past_events_box_ships_seasons_1_to_36 = "ui/gameuiskin/past_events_box_seasons_1_to_36.avif"
  past_events_box_ships_seasons_1_to_37 = "ui/gameuiskin/past_events_box_seasons_1_to_37.avif"
  past_events_box_ships_seasons_1_to_38 = "ui/gameuiskin/past_events_box_seasons_1_to_38.avif"
  past_events_box_air_seasons_1_to_35 = "ui/gameuiskin/past_events_box_seasons_1_to_35.avif"
  past_events_box_air_seasons_1_to_36 = "ui/gameuiskin/past_events_box_seasons_1_to_36.avif"
  past_events_box_air_seasons_1_to_37 = "ui/gameuiskin/past_events_box_seasons_1_to_37.avif"
  past_events_box_air_seasons_1_to_38 = "ui/gameuiskin/past_events_box_seasons_1_to_38.avif"

  main_s38_piece                             = "ui/images/collections/main_s38_piece.avif"
  main_s38_piece_uniq                        = "ui/images/collections/main_s38_piece_uniq.avif"
  main_s41_piece                             = "ui/images/collections/main_s41_piece.avif"
  main_s41_piece_uniq                        = "ui/images/collections/main_s41_piece_uniq.avif"
}

let customRouletteImages = {
  event_special_tanks_new_year_2025 = "ui/images/event_bg_roulette_christmas_2024.avif"
  event_special_ships_new_year_2025 = "ui/images/event_bg_roulette_christmas_2024.avif"
  event_special_air_new_year_2025 = "ui/images/event_bg_roulette_christmas_2024.avif"

  event_special_gift_tanks_new_year_2025 = "ui/images/event_bg_roulette_christmas_2024.avif"
  event_special_gift_ships_new_year_2025 = "ui/images/event_bg_roulette_christmas_2024.avif"
  event_special_gift_air_new_year_2025   = "ui/images/event_bg_roulette_christmas_2024.avif"

  event_special_tanks_april_fools_2025 = "ui/images/event_bg_roulette_event_april_2025.avif"
  event_special_ships_april_fools_2025 = "ui/images/event_bg_roulette_event_april_2025.avif"
  event_special_air_april_fools_2025   = "ui/images/event_bg_roulette_event_april_2025.avif"

  april_event_2026_tanks = "ui/images/event_bg_event_april_2026.avif"
  april_event_2026_ships = "ui/images/event_bg_event_april_2026.avif"
  april_event_2026_air   = "ui/images/event_bg_event_april_2026.avif"

  new_year_event_2027_tanks     = "ui/bkg/login_bkg_new_year_2027.avif"
  new_year_event_2027_ships     = "ui/bkg/login_bkg_new_year_2027.avif"
  new_year_event_2027_air       = "ui/bkg/login_bkg_new_year_2027.avif"

  halloween_event_2026_tanks = "ui/images/event_bg_halloween_2026.avif"
  halloween_event_2026_ships = "ui/images/event_bg_halloween_2026.avif"
  halloween_event_2026_air = "ui/images/event_bg_halloween_2026.avif"

  anniversary_event_2026_tanks = "ui/bkg/login_bkg_anniversary_2026.avif"
  anniversary_event_2026_ships = "ui/bkg/login_bkg_anniversary_2026.avif"
  anniversary_event_2026_air   = "ui/bkg/login_bkg_anniversary_2026.avif"

  event_special_gift_tanks_anniversary_2025 = "ui/images/event_bg_roulette_event_anniversary_2025.avif"
  event_special_gift_ships_anniversary_2025 = "ui/images/event_bg_roulette_event_anniversary_2025.avif"
  event_special_gift_air_anniversary_2025   = "ui/images/event_bg_roulette_event_anniversary_2025.avif"

  event_special_gift_tanks_new_year_2025_26 = "ui/images/event_bg_roulette_christmas_2024.avif"
  event_special_gift_ships_new_year_2025_26 = "ui/images/event_bg_roulette_christmas_2024.avif"
  event_special_gift_air_new_year_2025_26   = "ui/images/event_bg_roulette_christmas_2024.avif"
  new_year_2025_26_tank_box_high_rank_fixed = "ui/images/event_bg_roulette_christmas_2024.avif"
  new_year_2025_26_ship_box_high_rank_fixed = "ui/images/event_bg_roulette_christmas_2024.avif"
  new_year_2025_26_air_box_high_rank_fixed   = "ui/images/event_bg_roulette_christmas_2024.avif"

  event_special_china_tanks_spending_event   = "ui/images/event_bg_lunar.avif"
  japan_tanks_spending_event_box             = "ui/images/event_bg_japan_tanks_early_access.avif"
  black_friday_2026_tanks_spending_box       = "ui/bkg/event_bg_black_friday_2026.avif"
  black_friday_2026_ships_spending_box       = "ui/bkg/event_bg_black_friday_2026.avif"
  black_friday_2026_air_spending_box         = "ui/bkg/event_bg_black_friday_2026.avif"

  valentine_day_candy_lootbox                = "ui/images/event_bg_valentine_day_2026.avif"
  valentine_day_extra_reward_lootbox         = "ui/images/event_bg_valentine_day_2026.avif"

}

let imgIdBySeason = {
  event_small = @(season) $"event_small_{season}",
}

let defaultSeasonImages = [
  { re = regexp2(@"^event_tanks_(medium|big)_season_\d+$"), mkImg = @(id) $"ui/gameuiskin/{id.replace("tanks", "ships")}.avif" },
  { re = regexp2(@"^event_air_(medium|big)_season_\d+$"),   mkImg = @(id) $"ui/gameuiskin/{id.replace("air", "ships")}.avif" },
]

const defaultBgImage = "ui/images/bp_bg_01.avif"

let lootboxPreviewBg = { 
  event_special_gift_tanks_new_year_2025         = { bg = "ui/images/event_bg_christmas_2024.avif" }
  event_special_gift_ships_new_year_2025         = { bg = "ui/images/event_bg_christmas_2024.avif" }
  event_special_gift_air_new_year_2025           = { bg = "ui/images/event_bg_christmas_2024.avif" }

  event_special_tanks_russia_united_day_2026 = { bg = "ui/bkg/login_bkg_unitedwestand_2026.avif" }
  event_special_ships_russia_united_day_2026 = { bg = "ui/bkg/login_bkg_unitedwestand_2026.avif" }
  event_special_air_russia_united_day_2026 = { bg = "ui/bkg/login_bkg_unitedwestand_2026.avif" }
  event_special_tanks_china_national_day_2026 = { bg = "ui/images/event_bg_event_china_national_day.avif" }
  event_special_tanks_independence_2025          = { bg = "ui/images/event_bg_event_independence_day.avif" }
  event_special_ships_independence_2025          = { bg = "ui/images/event_bg_event_independence_day.avif" }
  event_special_air_independence_2025            = { bg = "ui/images/event_bg_event_independence_day.avif" }

  event_special_gift_tanks_anniversary_2025         = { bg = "ui/images/event_bg_anniversary_2025.avif" }
  event_special_gift_ships_anniversary_2025         = { bg = "ui/images/event_bg_anniversary_2025.avif" }
  event_special_gift_air_anniversary_2025           = { bg = "ui/images/event_bg_anniversary_2025.avif" }

  past_events_box_tanks_seasons_1_to_32             = { bg = "ui/images/event_bg_season_35.avif" }
  past_events_box_ships_seasons_1_to_32             = { bg = "ui/images/event_bg_season_35.avif" }
  past_events_box_air_seasons_1_to_32               = { bg = "ui/images/event_bg_season_35.avif" }
  past_events_box_tanks_seasons_1_to_33             = { bg = "ui/images/event_bg_season_36.avif" }
  past_events_box_ships_seasons_1_to_33             = { bg = "ui/images/event_bg_season_36.avif" }
  past_events_box_air_seasons_1_to_33               = { bg = "ui/images/event_bg_season_36.avif" }
  past_events_box_tanks_seasons_1_to_34             = { bg = "ui/images/event_bg_season_37.avif" }
  past_events_box_ships_seasons_1_to_34             = { bg = "ui/images/event_bg_season_37.avif" }
  past_events_box_air_seasons_1_to_34               = { bg = "ui/images/event_bg_season_37.avif" }
  past_events_box_tanks_seasons_1_to_35             = { bg = "ui/images/event_bg_season_38.avif" }
  past_events_box_tanks_seasons_1_to_36             = { bg = "ui/images/event_bg_season_39.avif" }
  past_events_box_tanks_seasons_1_to_37             = { bg = "ui/images/event_bg_season_40.avif" }
  past_events_box_tanks_seasons_1_to_38             = { bg = "ui/images/event_bg_season_41.avif" }
  past_events_box_ships_seasons_1_to_35             = { bg = "ui/images/event_bg_season_38.avif" }
  past_events_box_ships_seasons_1_to_36             = { bg = "ui/images/event_bg_season_39.avif" }
  past_events_box_ships_seasons_1_to_37             = { bg = "ui/images/event_bg_season_40.avif" }
  past_events_box_ships_seasons_1_to_38             = { bg = "ui/images/event_bg_season_41.avif" }
  past_events_box_air_seasons_1_to_35               = { bg = "ui/images/event_bg_season_38.avif" }
  past_events_box_air_seasons_1_to_36               = { bg = "ui/images/event_bg_season_39.avif" }
  past_events_box_air_seasons_1_to_37               = { bg = "ui/images/event_bg_season_40.avif" }
  past_events_box_air_seasons_1_to_38               = { bg = "ui/images/event_bg_season_41.avif" }

  event_special_china_tanks_spending_event         = { bg = "ui/images/event_bg_lunar.avif" }
  japan_tanks_spending_event_box                   = { bg = "ui/images/event_bg_japan_tanks_early_access.avif", bgColor = 0xFF999999 }
  uk_air_spending_event_box                        = { bg = "ui/images/event_bg_uk_air_early_access.avif" }
  black_friday_2026_tanks_spending_box             = { bg = "ui/bkg/event_bg_black_friday_2026.avif" }
  black_friday_2026_ships_spending_box             = { bg = "ui/bkg/event_bg_black_friday_2026.avif" }
  black_friday_2026_air_spending_box               = { bg = "ui/bkg/event_bg_black_friday_2026.avif" }

  valentine_day_candy_lootbox                      = { bg = "ui/images/event_bg_valentine_day_2026.avif" }
  valentine_day_extra_reward_lootbox               = { bg = "ui/images/event_bg_valentine_day_2026.avif" }

  april_event_2026_tanks = { bg = "ui/images/event_bg_event_april_2026.avif" }
  april_event_2026_ships = { bg = "ui/images/event_bg_event_april_2026.avif" }
  april_event_2026_air   = { bg = "ui/images/event_bg_event_april_2026.avif" }

  new_year_event_2027_tanks     = { bg = "ui/bkg/login_bkg_new_year_2027.avif", bgColor = 0xFF999999 }
  new_year_event_2027_ships     = { bg = "ui/bkg/login_bkg_new_year_2027.avif", bgColor = 0xFF999999 }
  new_year_event_2027_air       = { bg = "ui/bkg/login_bkg_new_year_2027.avif", bgColor = 0xFF999999 }

  halloween_event_2026_tanks = { bg = "ui/images/event_bg_halloween_2026.avif", bgColor = 0xFF999999 }
  halloween_event_2026_ships = { bg = "ui/images/event_bg_halloween_2026.avif", bgColor = 0xFF999999 }
  halloween_event_2026_air = { bg = "ui/images/event_bg_halloween_2026.avif", bgColor = 0xFF999999 }

  anniversary_event_2026_tanks = { bg = "ui/bkg/login_bkg_anniversary_2026.avif", bgColor = 0xFF999999 }
  anniversary_event_2026_ships = { bg = "ui/bkg/login_bkg_anniversary_2026.avif", bgColor = 0xFF999999 }
  anniversary_event_2026_air   = { bg = "ui/bkg/login_bkg_anniversary_2026.avif", bgColor = 0xFF999999 }
}

let defEventLootboxScaleBySlot = {
  ["0"] = 0.6,
  ["1"] = 0.9,
  ["2"] = 1.0,
}

let eventLootboxScale = {
  ["ui/gameuiskin/battle_pass_infinite_lootbox.avif"] = 0.8,
  ["ui/gameuiskin/lucky_box.avif"] = 0.8,
  ["ui/gameuiskin/guaranteed_box.avif"] = 0.8,
  ["ui/gameuiskin/every_day_award_medium_pack.avif"] = 0.5,
  ["ui/gameuiskin/every_day_award_big_pack_1.avif"] = 0.8,
  ["ui/gameuiskin/every_day_award_big_pack_2.avif"] = 0.9,
  event_special_tanks_anniversary_2024 = 1.2,
  event_special_ships_anniversary_2024 = 1.2,
  ["ui/gameuiskin/event_ships_big_season_25.avif"] = 1.2,
  ["ui/gameuiskin/event_ships_big_season_31.avif"] = 1.25,
  ["ui/gameuiskin/event_ships_big_season_35.avif"] = 1.6,
  ["ui/gameuiskin/event_ships_big_season_36.avif"] = 1.7,
  ["ui/gameuiskin/event_special_april_event_2026.avif"] = 1.5,
  ["ui/gameuiskin/anniversary_2026_lootbox.avif"] = 1.5,
  ["ui/gameuiskin/event_ships_big_season_37.avif"] = 1.2,
  ["ui/gameuiskin/event_ships_big_season_38.avif"] = 1.5,
  ["ui/gameuiskin/event_ships_medium_season_39.avif"] = 0.8,
  ["ui/gameuiskin/event_ships_big_season_39.avif"] = 1.5,
  ["ui/gameuiskin/event_ships_big_season_40.avif"] = 1.5,
  ["ui/gameuiskin/event_ships_big_season_41.avif"] = 1.2,
  ["ui/gameuiskin/new_year_2027_lootbox.avif"] = 1.8,
}

let eventLootboxShiftPos = {
  ["ui/gameuiskin/event_ships_big_season_25.avif"] = [0, -0.15],
  ["ui/gameuiskin/event_ships_big_season_35.avif"] = [0, -0.1],
  ["ui/gameuiskin/event_ships_big_season_36.avif"] = [0, -0.1],
  ["ui/gameuiskin/event_ships_big_season_38.avif"] = [-0.03, -0.15],
  ["ui/gameuiskin/event_ships_big_season_39.avif"] = [-0.03, -0.15],
  ["ui/gameuiskin/event_ships_big_season_41.avif"] = [0, -0.05],
}

let customGoodsLootboxScale = {
  event_special_gift_tanks_new_year_2025 = 0.7
  event_special_gift_ships_new_year_2025 = 0.7
  event_special_gift_air_new_year_2025   = 0.7
}

let lootboxCountPos = {
  new_year_event_2027_tanks = [-0.1, 0.35]
  new_year_event_2027_ships = [-0.1, 0.35]
  new_year_event_2027_air   = [-0.1, 0.35]
}

let customLocId = {
  event_small = "lootbox/every_day_award_small_pack"
}

let lootboxLocIdByNamePart = {
  ["_medium_season_"] = "lootbox/every_day_award_medium_pack",
  ["_big_season_"] = "lootbox/every_day_award_big_pack_1",
  ["_subbox_"] = "lootbox/lucky",
  ["_fixed_"] = "lootbox/guaranteed",
  ["leagues_bronze_"] = "lootbox/leaguesBronze",
  ["leagues_silver_"] = "lootbox/leaguesSilver",
  ["leagues_gold_"] = "lootbox/leaguesGold",
  ["leagues_platinum_"] = "lootbox/leaguesPlatinum"
}

let lootboxImageByNamePart = {
  ["_subbox_"] = "ui/gameuiskin/lucky_box.avif",
  ["_fixed_"] = "ui/gameuiskin/guaranteed_box.avif",
  ["leagues_bronze_"] = "ui/gameuiskin#league_lootbox_bronze.avif",
  ["leagues_silver_"] = "ui/gameuiskin#league_lootbox_silver.avif",
  ["leagues_gold_"] = "ui/gameuiskin#league_lootbox_gold.avif",
  ["leagues_platinum_"] = "ui/gameuiskin#league_lootbox_platinum.avif"
}

function getLootboxPreviewBg(name) {
  if (lootboxPreviewBg?[name])
    return lootboxPreviewBg[name]
  let season = name!=null ? regexp2(@"_season_(\d+)$").multiExtract("\\1", name)?[0] : null
  
  lootboxPreviewBg[name ?? ""] <- { bg = season ? $"ui/images/event_bg_season_{season}.avif" : defaultBgImage }

  return lootboxPreviewBg[name ?? ""]
}

let defaultImgFilenameCache = {}
function getDefaultImgFilename(id) {
  if (id not in defaultImgFilenameCache) {
    local fn = null
    foreach (v in defaultSeasonImages)
      if (v.re.match(id)) {
        fn = v.mkImg(id)
        break
      }

    if (fn == null)
      foreach (part, imgName in lootboxImageByNamePart)
        if (id.indexof(part) != null)
          fn = imgName

    defaultImgFilenameCache[id] <- fn ?? $"ui/gameuiskin/{id}.avif"
  }
  return defaultImgFilenameCache[id]
}

function getLootboxImage(id, season) {
  let finalId = imgIdBySeason?[id](season) ?? id
  return customLootboxImages?[finalId] ?? getDefaultImgFilename(finalId)
}

let getRouletteImage = @[pure, nodiscard](id) customRouletteImages?[id] ?? defaultBgImage

let mkTagLayers = @(image) [{
  image
  size = const [0.35, 0.35]
  pos = const [-0.04, 0.2]
}]

let lootboxLayers = {
  event_special_gift_tanks_new_year_2025 = mkTagLayers("ui/gameuiskin/event_christmas_gift_tag_tanks.avif")
  event_special_gift_ships_new_year_2025 = mkTagLayers("ui/gameuiskin/event_christmas_gift_tag_ships.avif")
  event_special_gift_air_new_year_2025   = mkTagLayers("ui/gameuiskin/event_christmas_gift_tag_planes.avif")

  event_special_gift_tanks_anniversary_2025 = mkTagLayers("ui/gameuiskin/event_christmas_gift_tag_tanks.avif")
  event_special_gift_ships_anniversary_2025 = mkTagLayers("ui/gameuiskin/event_christmas_gift_tag_ships.avif")
  event_special_gift_air_anniversary_2025   = mkTagLayers("ui/gameuiskin/event_christmas_gift_tag_planes.avif")
}

let isNum = regexp2(@"^\d+$")

let lootboxPrefixes = ["past_events_box"]

let getLootboxName = memoize(function parseString(id) {
  if (id in customLocId)
    return loc(customLocId[id])

  foreach (prefix in lootboxPrefixes) {
    if (id.startswith(prefix)) {
      local parts = id.slice(prefix.len() + 1).split("_")
      if (parts.len() != 0 && isNum.match(parts[0]))
        return loc($"lootbox/{prefix}", {num = getRomanNumeral(parts[0].tointeger())})
    }
  }

  foreach (part, locId in lootboxLocIdByNamePart)
    if (id.indexof(part) != null)
      return loc(locId)

  return loc($"lootbox/{id}")
})

let getEventLootboxSizeMul = @(name, season, eventSlot) eventLootboxScale?[name]
  ?? eventLootboxScale?[getLootboxImage(name, season)]
  ?? defEventLootboxScaleBySlot?[eventSlot] ?? 1.0

let getEventLootboxShiftPos = @(name, season) eventLootboxShiftPos?[name]
  ?? eventLootboxShiftPos?[getLootboxImage(name, season)]
  ?? [0, 0]

let getLootboxCountPos = @(name) lootboxCountPos?[name] ?? [-0.1, 0.15]

return {
  getLootboxImage
  getRouletteImage
  getLootboxName
  customGoodsLootboxScale
  getLootboxPreviewBg

  getEventLootboxSizeMul
  getEventLootboxShiftPos
  getLootboxCountPos
  lootboxLayers
}
