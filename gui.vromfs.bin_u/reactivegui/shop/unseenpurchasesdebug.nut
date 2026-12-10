from "%globalsDarg/darg_library.nut" import *
from "console" import register_command


let unseenPurchasesDebug = mkWatched(persist, "unseenPurchasesDebug", null)

let fakeUnseenPurchases = {
  [-1] = {
    source = "lootbox"
    firstPurchaseGoods = [
      { id = "gold", gType = "currency", count = 500 }
    ]
    lostGoods = [
      { id = "playerExp", gType = "booster", count = 2 },
    ]
    goods = [
      { id = "wp", gType = "currency", count = 2000 },
      { id = "main_s38", gType = "piece", subId = "common:1:7", count = 1 },
      { id = "gold", gType = "currency", count = 1000 },
      { id = "warbond", gType = "currency", count = 100 },
      { id = "eventKey", gType = "currency", count = 50 },
      { id = "premium", gType = "premium", count = 30 },
      { id = "ship_tool_kit", gType = "item", count = 20 },
      { id = "back_20", gType = "decal", count = 1 },
      { id = "ship_smoke_screen_system_mod", gType = "item", count = 15 },
      { id = "tank_tool_kit_expendable", gType = "item", count = 50 },
      { id = "tank_extinguisher", gType = "item", count = 30 },
      { id = "firework_kit", gType = "item", count = 3 },
      { id = "ircm_kit", gType = "item", count = 3 },
      { id = "cardicon_crosspromo", gType = "decorator", count = 0 },
      { id = "captain-lieutenant", gType = "decorator", count = 0 },
      { id = "pilot", gType = "decorator", count = 0 },
      { id = "cannon", gType = "decorator", count = 0 },
      { id = "bullet", gType = "decorator", count = 0 },
      { id = "spare", gType = "item", count = 100 },
      { id = "ussr_sub_pr641", gType = "unit", count = 1 },
      { id = "ussr_t_34_85_d_5t", gType = "unit", count = 1 },
      { id = "uk_destroyer_tribal", gType = "unitUpgrade", count = 1 },
      { id = "ussr_t_34_85_d_5t", gType = "unitUpgrade", count = 1 },
      { id = "playerExp", gType = "booster", count = 2 },
      { id = "germ_ru251", subId = "fiction", gType = "skin", count = 0 },
      { id = "uk_destroyer_tribal", subId = "upgraded", gType = "skin", count = 0 },
      { id = "air_cbt_access", gType = "battleMod", count = 36000 },
      { id = "japan_branch_access", gType = "battleMod", count = 36000 },
      { id = "april_fools_unit_1", gType = "battleMod", count = 36000 },
      { id = "april_fools_unit_2", gType = "battleMod", count = 36000 },
      { id = "april_fools_unit_3", gType = "battleMod", count = 36000 },
      { id = "april_fools_unit_4", gType = "battleMod", count = 36000 },
      { id = "main_s39", gType = "bpPoints", count = 75 },
      { id = "lb_air_fightclub_top_1_persent", gType = "medal", count = 0 },
    ]
  }
}

let toggle = @() unseenPurchasesDebug.set(unseenPurchasesDebug.get() == null ? fakeUnseenPurchases : null)

register_command(toggle, "ui.debug.unseenPurchasesFake")

return unseenPurchasesDebug
