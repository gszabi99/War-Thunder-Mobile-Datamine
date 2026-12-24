from "%globalsDarg/darg_library.nut" import *
from "%globalsDarg/components/mkAnimBg.nut" import mkBgImageWithFallback
import "complex_ship_1.nut" as mkLayersComplexShip1
import "loading_new_year_2026.nut" as mkLayersNewYear2026
import "loading_valentines_day_2026.nut" as mkLayersValentinesDay2026


let { parse_unix_time = @(_) 0 } = require_optional("dagor.iso8601") 


let mkSingleImageLayers = @(image) [{
  moveX = sh(10)
  children = mkBgImageWithFallback(image)
}]

let parseTime = @(timeRange) {
  start = typeof(timeRange?.start) == "string" ? parse_unix_time(timeRange.start) : timeRange?.start,
  end = typeof(timeRange?.end) == "string" ? parse_unix_time(timeRange.end) : timeRange?.end,
  season = timeRange?.season
  seasonIdx = timeRange?.seasonIdx
}









let screensList = {
  simple_ship_1 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_1.avif")
  }
  simple_ship_2 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_2.avif")
  }
  simple_ship_3 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_3.avif")
  }
  simple_ship_4 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_4.avif")
  }
  simple_ship_5 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_5.avif")
  }
  simple_ship_6 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_6.avif")
  }
  simple_ship_7 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_7.avif")
  }
  simple_ship_9 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_9.avif")
  }
  simple_ship_10 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_10.avif")
  }
  complex_ship_1 = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = mkLayersComplexShip1
  }
  new_year_2026 = {
    weight = 0.0
    mkLayers = mkLayersNewYear2026
  }
  valentines_day_2026 = {
    weight = 0.0
    mkLayers = mkLayersValentinesDay2026
  }
  simple_tank_1 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_1.avif")
  }
  simple_tank_2 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_2.avif")
  }
  simple_tank_3 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_3.avif")
  }
  simple_tank_4 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_4.avif")
  }
  simple_tank_5 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_5.avif")
  }
  simple_tank_6 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_6.avif")
  }
  simple_tank_7 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_7.avif")
  }
  simple_tank_8 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_8.avif")
  }
  simple_tank_9 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_9.avif")
  }
  simple_tank_10 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_10.avif")
  }
  event_pony = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_april_fools_2024.avif")
  }
  simple_tank_12 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_12.avif")
  }
  simple_tank_13 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_13.avif")
  }
  simple_tank_14 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_14.avif")
  }
  event_anniversary = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_anniversary_2024.avif")
  }
  event_anniversary_2025 = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_anniversary_2025.avif")
  }
  event_anniversary_2026 = {
    weight = 2.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_anniversary_2026.avif")
    timeRange = {
      season = "event_anniversary_season"
    }
  }
  simple_tank_16 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_16.avif")
  }
  event_halloween_2026 = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_halloween_2026.avif")
    timeRange = {
      season = "event_halloween_season"
      seasonIdx = 3
    }
  }
  event_halloween = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_halloween_2024.avif")
  }
  event_new_year_26_27 = {
    weight = 2.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_new_year_2027.avif")
    timeRange = {
      season = "event_christmas_season"
      seasonIdx = 4
    }
  }
  event_new_year_25_26 = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_new_year_2026.avif")
    timeRange = {
      start = "2025-12-22T10:00"
      end = "2026-01-08T10:00"
    }
  }
  simple_tank_18 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_18.avif")
  }
  simple_tank_19 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_19.avif")
  }
  event_christmas = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_new_year_2025.avif")
  }
  event_lunar_ny = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_lunar_ny_2025.avif")
  }
  event_lunar_ny_2026 = {
    weight = 2.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_lunar_ny_2026.avif")
    timeRange = {
      start = "2026-02-05T10:00"
      end = "2026-02-19T10:00"
    }
  }
  april_event_2026 = {
    weight = 2.0
    mkLayers = @() mkSingleImageLayers("ui/images/event_bg_event_april_2026.avif")
    timeRange = {
      season = "event_april_fools_season"
    }
  }
  event_april_fools = {
    camp = [ "ships" ]
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_april_fools_2025.avif")
  }
  event_black_friday_2025 = {
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_black_friday_2025.avif")
  }
  event_china_tanks_early_access = {
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_35.avif")
  }
  simple_tank_20 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_22.avif")
  }
  simple_tank_21 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_24.avif")
  }
  simple_tank_22 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_25.avif")
  }
  simple_tank_23 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_26.avif")
  }
  simple_tank_24 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_27.avif")
  }
  simple_tank_25 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_28.avif")
  }
  simple_tank_26 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_30.avif")
  }
  simple_tank_27 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_31.avif")
  }
  simple_tank_28 = {
    camp = [ "tanks" ]
    weight = 0.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_33.avif")
  }
  simple_tank_29 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_37.avif")
  }
  simple_tank_30 = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_38.avif")
  }
  major_s36_thunder_blossom = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_39.avif")
    timeRange = {
      season = "season"
      seasonIdx = 36
    }
  }
  simple_airplane_1 = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_1.avif")
  }
  simple_airplane_3 = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_3.avif")
  }
  simple_airplane_4 = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_4.avif")
  }
  simple_airplane_5 = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_5.avif")
  }
  simple_airplane_6 = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_6.avif")
  }
  simple_airplane_7 = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_7.avif")
  }
  simple_airplane_8 = {
    camp = [ "air" ]
    weight = 2.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_8.avif")
  }
  simple_airplane_9 = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_9.avif")
  }
  major_s37_final_frontier = {
    camp = [ "air" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_a_10_s37.avif")
    timeRange = {
      season = "season"
      seasonIdx = 37
    }
  }
  major_s38_launch_protocol = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_40_s38.avif")
    timeRange = {
      season = "season"
      seasonIdx = 38
    }
  }
  major_s39_battle_allies = {
    camp = [ "tanks" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_41_s39.avif")
    timeRange = {
      season = "season"
      seasonIdx = 39
    }
  }
  major_s40_polar_conquest = {
    camp = [ "ships" ]
    weight = 1.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_s_11_s40.avif")
    timeRange = {
      season = "season"
      seasonIdx = 40
    }
  }
  major_s41_battle_scene = {
    camp = [ "tanks" ]
    weight = 3.0
    mkLayers = @() mkSingleImageLayers("ui/bkg/login_bkg_t_42_s41.avif")
    timeRange = {
      season = "season"
      seasonIdx = 41
    }
  }
}.map(@(v) "timeRange" not in v ? v :
  v.__merge({timeRange = parseTime(v.timeRange)}))

return {
  screensList
}
