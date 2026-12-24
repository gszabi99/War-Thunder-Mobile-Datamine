from "%globalsDarg/darg_library.nut" import *
from "android.platform" import isDownloadedFromGooglePlay, getBuildMarket
from "console" import register_command
from "dagor.clipboard" import set_clipboard_text
from "dagor.random" import rnd_float
from "json" import object_to_json_string
from "%sqstd/globalState.nut" import hardPersistWatched
from "%sqstd/json.nut" import saveJson
from "%sqstd/math.nut" import roundToDigits, round_by_value
from "%sqstd/platform.nut" import is_android, is_ios
from "%appGlobals/currenciesState.nut" import allCurrencies, currencyOrder, getDbgCurrencyCount
from "%appGlobals/customSettings.nut" import resetCustomSettings
from "%appGlobals/itemsState.nut" import itemsOrderFull
from "%appGlobals/profileStates.nut" import myUserId
from "%appGlobals/pServer/campaign.nut" import curCampaign, campProfile, setCampaign, campaignsList, campConfigs
import "%appGlobals/pServer/pServerApi.nut" as pServerApi
from "%appGlobals/pServer/profile.nut" import hasProfileUnits, campUnitsCfg, battleUnitsMaxMRank
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
import "%appGlobals/pServer/servProfile.nut" as servProfile
import "%appGlobals/pServer/unreleasedUnits.nut" as unreleasedUnits
from "%appGlobals/rewardType.nut" import G_CURRENCY, G_UNIT, G_UNIT_UPGRADE
from "%appGlobals/userstats/serverTime.nut" import serverTime
from "%rGui/components/msgBox.nut" import openMsgBox, msgBoxText
from "%rGui/components/scrollbar.nut" import makeSideScroll
from "%rGui/fightClub/fightClubState.nut" import curFcId
from "%rGui/unit/hangarUnit.nut" import mainHangarUnitName, hangarUnit
from "%rGui/unlocks/unlocks.nut" import resetUserstatAppData



let { add_unit_exp, add_player_exp, add_currency_no_popup, change_item_count, set_purch_player_type,
  check_new_offer, debug_offer_generation_stats, shift_all_offers_time, generate_fixed_type_offer, add_subscription_time,
  userstat_add_item, add_premium, remove_premium, add_unit, remove_unit, registerHandler, add_decal_by_name,
  add_decorator, set_current_decorator, remove_decorator, unset_current_decorator, add_all_decals, remove_decal_by_name,
  apply_profile_mutation, add_lootbox, get_base_lootbox_chances, get_my_lootbox_chances, remove_all_decals,
  reset_lootbox_counters, reset_profile_with_stats, renew_ad_budget, halt_goods_purchase, add_shop_goods,
  halt_offer_purchase, add_boosters, debug_apply_boosters_in_battle, debug_add_fc_rating, debug_add_fc_rating_raw,
  add_all_skins_for_unit, remove_all_skins_for_unit, upgrade_unit, downgrade_unit, add_blueprints,
  add_battle_mod, set_research_unit, add_slot_exp, validate_active_offer,
  shift_all_personal_goods_time, halt_personal_goods_purchase, apply_deeplink_reward, authorize_deeplink_reward,
  check_purchases_debug, reset_daily_counter, debug_apply_deserter_lock_time, debug_reset_deserters,
  add_currency_no_popup_by_full_id, get_profile, debug_apply_unit_rent, get_gdpr_report,
  get_purchases_list, userstat_start_personal_season, add_unit_skin, pp_get_config, pp_get_units, pp_add_rewards,
  add_unit_gold_today, get_configs_set, pp_get_currencies, add_unit_stats, debug_skip_event_delay
} = pServerApi


registerHandler("consolePrintResult",
  @(res) console_print(res?.error == null ? "SUCCESS" : "FAILED")) 
registerHandler("consolePrint", console_print) 
registerHandler("consolePrintError",
  @(res) console_print(res?.error == null ? "SUCCESS" : console_print(res))) 

let infoTextOvr = {
  size = FLEX_H
  halign = ALIGN_LEFT,
  preformatted = FMT_KEEP_SPACES | FMT_NO_WRAP
}.__update(fontTiny)

registerHandler("onDebugLootboxChances",
  function(res) {
    let data = clone res
    data?.$rawdelete("isCustom")
    if ("percents" in data)
      data.percents = data.percents.map(@(v)
        $"{v > 0.1 ? round_by_value(v, 0.01) : roundToDigits(v, 2)}%")
    let text = object_to_json_string(data, true)
    openMsgBox({
      uid = "debug_lootbox_chances"
      text = makeSideScroll(msgBoxText(text, infoTextOvr))
      wndOvr = { size = const [hdpx(1100), hdpx(1000)] }
      buttons = [
        { text = "COPY", cb = @() set_clipboard_text(text) }   
        { id = "ok", styleId = "PRIMARY", isDefault = true }   
      ]
    })
  })

registerHandler("onDebugCheckPurchases",
  function(res) {
    let data = res?.custom_info ?? {}
    local text = data.len() == 0 ? "No purchases"
      : "\n".join(
          data
            .map(@(v, k) { k, v })
            .values()
            .sort(@(a, b) !a.v <=> !b.v
              || a.k <=> b.k)
            .map(@(r) $"{r.k} = {r.v}"))

    openMsgBox({
      uid = "debug_check_purchases"
      text = makeSideScroll(msgBoxText(text, infoTextOvr))
      wndOvr = { size = const [hdpx(1100), hdpx(1000)] }
      buttons = [
        { text = "COPY", cb = @() set_clipboard_text(text) }   
        { id = "ok", styleId = "PRIMARY", isDefault = true }   
      ]
    })
  })

registerHandler("onDebugPurchasesList",
  function(res) {
    let { purchases = {}, purchaseApplyErrors = {}, totalPurchases = 0, subscriptions = [] } = res
    let textArr = []
    if (res?.error != null)
      textArr.append("FAILED")
    else {
      if (subscriptions.len() > 0)
        textArr.append("\n".join(
          subscriptions
            .sort()
            .map(@(v) $"  {v}")
            .insert(0, "Subscriptions:")))

      textArr.append($"Total purchases: {totalPurchases}")

      if (purchases.len() > 0)
        textArr.append("\n".join(
          purchases
            .map(@(v, k) { k, v })
            .values()
            .sort(@(a, b) !a.v <=> !b.v
              || a.k <=> b.k)
            .map(@(r) $"  {r.k} = {r.v}")
            .insert(0, "Purchases:")))

      if (purchaseApplyErrors.len() > 0)
        textArr.append("\n".join(
          purchaseApplyErrors
            .map(@(v, k) { k, v })
            .values()
            .sort(@(a, b) a.k <=> b.k)
            .map(@(r) $"  {r.k} = {r.v}")
            .insert(0, "Purchases apply errors:")))
    }

    let text = "\n\n".join(textArr)
    openMsgBox({
      uid = "debug_purchases_list"
      text = makeSideScroll(msgBoxText(text, infoTextOvr))
      wndOvr = { size = const [hdpx(1100), hdpx(1000)] }
      buttons = [
        { text = "COPY", cb = @() set_clipboard_text(text) }   
        { id = "ok", styleId = "PRIMARY", isDefault = true }   
      ]
    })
  })

registerHandler("upgradeUnit",
  @(res, context) res?.error != null ? console_print("FAILED") 
    : upgrade_unit(context.name, "consolePrintResult"))
registerHandler("downgradeUnit",
  @(res, context) res?.error != null ? console_print("FAILED") 
    : downgrade_unit(context.name, "consolePrintResult"))

register_command(function(exp) {
  let name = mainHangarUnitName.get()
  if (name not in campUnitsCfg.get())
    return $"Unit '{name}' not exists"
  if (name not in hasProfileUnits.get())
    return $"Unit '{name}' not own"
  add_unit_exp(name, exp, "consolePrintResult")
  return "OK"
}, "meta.add_cur_unit_exp")

register_command(@(gold) add_unit_gold_today(mainHangarUnitName.get(), gold, "consolePrintResult"),
  "meta.add_cur_unit_gold_today")
register_command(function(unitName, gold) {
  if (unitName not in campUnitsCfg.get())
    return $"Unit '{unitName}' not exists"
  if (unitName not in hasProfileUnits.get())
    return $"Unit '{unitName}' not own"
  add_unit_gold_today(unitName, gold, "consolePrintResult")
  return "Unit found"
}, "meta.add_unit_gold_today")

register_command(@() resetCustomSettings(), "meta.reset_custom_settings")

allCurrencies.each(@(c)
  register_command(@(count) add_currency_no_popup(c, count, "consolePrintResult"), $"meta.add_{c}"))
register_command(@(currencyId, count) add_currency_no_popup_by_full_id(currencyId, count, "consolePrintResult"),
    $"meta.add_currency_by_full_id")

register_command(@(exp) add_player_exp(curCampaign.get(), exp, "consolePrintResult"), "meta.add_player_exp")
register_command(@(name, count) change_item_count(name, count, "consolePrintResult"), "meta.add_item")
register_command(@(seconds) seconds < 0
    ? remove_premium(-seconds, "consolePrintResult")
    : add_premium(seconds, "consolePrintResult"),
  "meta.add_premium")
register_command(@(seconds) add_subscription_time("premium", seconds, "consolePrintResult"), "meta.add_subs_premium")
register_command(@(seconds) add_subscription_time("vip", seconds, "consolePrintResult"), "meta.add_subs_vip")
register_command(@(unitName) add_unit(unitName, "consolePrintResult"), "meta.add_unit")
register_command(@(unitName) remove_unit(unitName, "consolePrintResult"), "meta.remove_unit")
register_command(@() add_unit(mainHangarUnitName.get(), "consolePrintResult"), "meta.add_hangar_unit")
register_command(@() remove_unit(mainHangarUnitName.get(), "consolePrintResult"), "meta.remove_hangar_unit")
register_command(@(name, count) add_blueprints(name, count, "consolePrintResult"), "meta.add_blueprints")
register_command(@(count) add_blueprints(mainHangarUnitName.get(), count, "consolePrintResult"), "meta.add_blueprints_hangar_unit")
register_command(@(name) add_battle_mod(name, 3600 * 24 * 30, "consolePrintResult"), "meta.add_battle_mod")

register_command(@(name) set_current_decorator(name, "consolePrintResult"), "meta.set_current_decorator")
register_command(@(name) add_decorator(name, "consolePrintResult"), "meta.add_decorator")
register_command(@(name) remove_decorator(name, "consolePrintResult"), "meta.remove_decorator")
register_command(@(name) unset_current_decorator(name, "consolePrintResult"), "meta.unset_current_decorator")
register_command(@(id) apply_profile_mutation(id, "consolePrintResult"), "meta.apply_profile_mutation")
register_command(@(id) add_lootbox(id, 1, "consolePrintResult"), "meta.add_lootbox")
register_command(@(id, count) add_lootbox(id, count, "consolePrintResult"), "meta.add_lootbox_several")
register_command(@(id) halt_goods_purchase(id, "consolePrintResult"), "meta.halt_goods_purchase")
register_command(@(id) add_shop_goods(id, "consolePrintResult"), "meta.add_shop_goods")
register_command(@(id) halt_offer_purchase(id, "consolePrintResult"), "meta.halt_offer_purchase")
register_command(@(slotIdx, exp) add_slot_exp(curCampaign.get(), slotIdx, exp, "consolePrintResult"), "meta.add_slot_exp")

register_command(@(id) get_my_lootbox_chances(id, "onDebugLootboxChances"), "meta.debug_lootbox_chances_my")
register_command(@(id) get_base_lootbox_chances(id, "onDebugLootboxChances"), "meta.debug_lootbox_chances_base")
register_command(@(id) reset_lootbox_counters(id, "consolePrintResult"), "meta.reset_lootbox_counters")

register_command(@() renew_ad_budget("consolePrintResult"), "meta.renew_ad_budget")

register_command(@(name, count) add_boosters({ [name] = count }, "consolePrintResult"), "meta.add_booster")
register_command(
  @(count) add_boosters(serverConfigs.get()?.allBoosters.map(@(_) count) ?? {}, "consolePrintResult"),
  "meta.add_all_boosters")
register_command(
  @() debug_apply_boosters_in_battle(servProfile.get()?.boosters.filter(@(v) v.battlesLeft > 0 && !v.isDisabled).keys() ?? [], "consolePrintResult"),
  "meta.debug_apply_boosters_in_battle")

register_command(@(statName, amount)
  add_unit_stats(mainHangarUnitName.get(), statName, amount, "consolePrintResult"),
  "meta.add_hangar_units_stats")

register_command(@() upgrade_unit(mainHangarUnitName.get(), "consolePrintResult"), "meta.upgrade_hangar_unit")
register_command(@() downgrade_unit(mainHangarUnitName.get(), "consolePrintResult"), "meta.downgrade_hangar_unit")
register_command(@()
  add_all_skins_for_unit(mainHangarUnitName.get(),
    hangarUnit.get()?.isUpgraded || hangarUnit.get()?.isPremium || !hangarUnit.get()?.isUpgradeable ? "consolePrintResult"
      : { id = "upgradeUnit", name = mainHangarUnitName.get() })
  "meta.add_all_skins_for_hangar_unit")
register_command(@()
  remove_all_skins_for_unit(mainHangarUnitName.get(),
    !hangarUnit.get()?.isUpgraded ? "consolePrintResult"
      : { id = "downgradeUnit", name = mainHangarUnitName.get() })
  "meta.remove_all_skins_for_hangar_unit")
register_command(@(skinName) add_unit_skin(mainHangarUnitName.get(), skinName, "consolePrintResult"),
  "meta.add_unit_skin")
register_command(@() add_all_decals("consolePrintResult"), "meta.add_all_decals")
register_command(@(id) add_decal_by_name(id, "consolePrintResult"), "meta.add_decal_by_name")
register_command(@() remove_all_decals("consolePrintResult"), "meta.remove_all_decals")
register_command(@(id) remove_decal_by_name(id, "consolePrintResult"), "meta.remove_decal_by_name")

register_command(function(count) {
  foreach(c in currencyOrder)
    add_currency_no_popup(c, max(1, count * getDbgCurrencyCount(c) / 10))
  foreach (item in itemsOrderFull)
    change_item_count(item, count)

  let seconds = count * 60
  if (seconds < 0)
    remove_premium(-seconds, "consolePrintResult")
  else
    add_premium(seconds, "consolePrintResult")
}, "meta.add_all_items_and_currency")

registerHandler("onCheatShiftTime", @(_) check_new_offer(curCampaign.get(), "consolePrintResult"))

register_command(@() shift_all_offers_time(86400, "onCheatShiftTime"),
  "meta.gen_next_day_offer")
register_command(@(minutes) shift_all_offers_time(minutes * 60, "consolePrintResult"),
  "meta.shift_offer_time_minutes")
register_command(@() debug_offer_generation_stats(curCampaign.get(), "consolePrint"),
  "meta.debug_offer_generation_stats")

let offerTypes = ["start", "startFollowUp", "gold", "blueprint", "branch", "premUnit", "blueprintUpgraded"]
foreach (ot in offerTypes) {
  let offerType = ot
  register_command(@() generate_fixed_type_offer(curCampaign.get(), offerType, "consolePrintResult"),
    $"meta.generate_offer_{offerType}")
}
register_command(@() validate_active_offer(curCampaign.get()),
  "meta.validate_active_offer")

foreach (cmd in ["get_all_configs", "reset_profile", "reset_free_gold_use", "unlock_all_unreleased_units",
  "unlock_all_common_units", "unlock_all_premium_units", "unlock_all_units", "unlock_all_units_and_upgrade",
  "check_purchases", "reset_mutations_timestamp", "reset_scheduled_reward_timers", "debug_reset_unit_rent",
  "shift_all_calendars_time", "reset_collection_progress"
]) {
  let action = pServerApi[cmd]
  register_command(@() action("consolePrintResult"), $"meta.{cmd}")
}

let isHuaweiBuild = getBuildMarket() == "appgallery"
let installStore = is_android && isHuaweiBuild ? "huawei"
  : is_android && isDownloadedFromGooglePlay() ? "google"
  : is_ios ? "iOS"
  : "other"

register_command(@() get_profile({ installStore }, "consolePrintResult"), "meta.get_profile")
register_command(@() check_purchases_debug("onDebugCheckPurchases"), "meta.check_purchases_debug")
register_command(@() get_purchases_list("onDebugPurchasesList"), "meta.get_purchases_list")

register_command(@() get_configs_set(0, "consolePrintResult"), "meta.get_all_configs_set_0")
register_command(@() get_configs_set(1, "consolePrintResult"), "meta.get_all_configs_set_1")
register_command(@() get_configs_set(2, "consolePrintResult"), "meta.get_all_configs_set_full")


register_command(function() {
  reset_profile_with_stats("consolePrintResult")
  resetUserstatAppData()
},
  $"meta.reset_profile_with_stats")

let pPlayerTypes = {
  newbie = ""
  standard = "standard"
  whale = "whale"
}
pPlayerTypes.each(@(pType, id) register_command(@() set_purch_player_type(pType), $"meta.set_purch_player_type_{id}"))


register_command(@(id, count) userstat_add_item(id, count, "userStat", "consolePrintResult"), "meta.userstat_add_item")
register_command(@(id) userstat_start_personal_season(id, 1, "consolePrintResult"), "meta.userstat_start_season")
register_command(function(id) {
    let tags = [
      { table = "ships_event_leaderboard", mode = "ships", tillPlaces = [10, 100], place = 8, tillPercent = [5, 10, 20], percent = 4 }
      { table = "tanks_event_leaderboard", mode = "tanks", place = 50342, tillPercent = [50], percent = 44 }
      { table = "wp_event_leaderboard", mode = "battle_common", tillPlaces = [100], place = 17 }
    ]
    userstat_add_item(id, 1, object_to_json_string(tags, false), "consolePrintResult")
    return "Sent"
  },
  $"meta.add_lb_reward")

register_command(@(unitname) set_research_unit("air", unitname), "meta.set_research_unit")

register_command(@() shift_all_personal_goods_time(3600, "consolePrintResult"), "meta.shift_personal_goods_1_hour")
register_command(@() shift_all_personal_goods_time(24 * 3600, "consolePrintResult"), "meta.shift_personal_goods_1_day")
register_command(@() shift_all_personal_goods_time(7 * 24 * 3600, "consolePrintResult"), "meta.shift_personal_goods_7_days")
register_command(@() shift_all_personal_goods_time(30 * 24 * 3600, "consolePrintResult"), "meta.shift_personal_goods_30_days")
register_command(@(goodsId) halt_personal_goods_purchase(goodsId, "consolePrintResult"), "meta.halt_personal_goods_purchase")

register_command(@(id) authorize_deeplink_reward(id, "consolePrintError"), "meta.authorize_deeplink_reward")
register_command(@(id) apply_deeplink_reward(id, curCampaign.get(), "consolePrintError"), "meta.apply_deeplink_reward")

let counters = ["offer_skip", "daily_prem_gold"]
counters.each(@(id)
  register_command(@() reset_daily_counter(id, "consolePrintError"), $"meta.reset_daily_counter.{id}"))

let fakeSessionId = hardPersistWatched("pServerConsoleCmd.fakeSessionId", 0)
register_command(
  function() {
    fakeSessionId.set(fakeSessionId.get() + 1)
    debug_apply_deserter_lock_time(fakeSessionId.get(), curCampaign.get(), serverTime.get(), battleUnitsMaxMRank.get())
  },
  "meta.debug_apply_deserter_lock_time")
register_command(@() debug_apply_unit_rent(1, curCampaign.get(), serverTime.get()),
  "meta.debug_apply_unit_rent")
register_command(@() debug_reset_deserters(), "meta.debug_reset_deserters")
register_command(@() debug_skip_event_delay(curCampaign.get(), "consolePrintResult"), "meta.skip_events_newbie_delay")

register_command(
  function() {
    if (mainHangarUnitName.get() != null)
      set_clipboard_text(mainHangarUnitName.get())
    console_print(mainHangarUnitName.get()) 
  },
  "meta.copy_hangar_unit_name_to_clipboard")

registerHandler("saveJson",
  function(res, context) {
    if (res?.error != null) {
      console_print(console_print(res)) 
      return
    }

    let data = clone (res?.custom_info ?? res)
    data.$rawdelete("isCustom")
    saveJson(context.file, data, { logger = console_print })
  })

register_command(@() get_gdpr_report({ id = "saveJson", file = "wtmGDPR.json" }), "meta.get_gdpr_report")
register_command(@() pp_get_config({ id = "saveJson", file = "wtmPPCfg.json" }), "meta.pp_get_config")
register_command(@() pp_get_currencies({ id = "saveJson", file = "wtmPPCurrencies.json" }), "meta.pp_get_currencies")
register_command(@(unitsStr)
    pp_get_units(unitsStr.replace(" ", ";").split(";"), { id = "saveJson", file = "wtmPPUnits.json" }),
  "meta.pp_get_units")

register_command(@(unitsStr, isUpgraded)
    pp_add_rewards(
      unitsStr.replace(" ", ";").split(";").map(@(id) { gType = isUpgraded ? G_UNIT_UPGRADE : G_UNIT, id }),
      { id = "saveJson", file = "wtmPPAddUnits.json" }),
  "meta.pp_add_units")
register_command(@(currenciesStr, count)
    pp_add_rewards(
      currenciesStr.replace(" ", ";").split(";").map(@(id) { gType = G_CURRENCY, id, count }),
      { id = "saveJson", file = "wtmPPAddCurrencies.json" }),
  "meta.pp_add_currencies")

function printAllCampData(printFunc) {
  let wasCampaign = curCampaign.get()
  foreach (c in campaignsList.get()) {
    setCampaign(c)
    let data = clone campProfile.get()
    data.$rawdelete("prevUnits")
    data.$rawdelete("prevItems")
    data.$rawdelete("prevCampaign")
    printFunc(c, data)
  }
  setCampaign(wasCampaign)
}

register_command(@(folder) printAllCampData(@(camp, data) saveJson($"{folder}/{camp}.json", data, { logger = console_print })),
  "meta.save_all_campaigns_to_json")

register_command(@() printAllCampData(function(camp, data) {
    console_print($"Campaign {camp} data:")
    console_print(object_to_json_string(data, true))
  }),
  "meta.print_all_campaigns_data")

register_command(function() {
    let myUnits = hasProfileUnits.get()
    let { allUnits = {} } = serverConfigs.get()
    let res = {}
    foreach(u, _ in myUnits)
      getSubArray(res, allUnits?[u].campaign ?? "unknown").append(u)
    res.each(@(l) l.sort())
    console_print(object_to_json_string(res, true))
  },
  "meta.print_all_units_list")

register_command(function() {
    let { allUnits = {}, unitResearchExp = {}, allBlueprints = {}, ovrOnlyUnits = {} } = serverConfigs.get()
    let unreleased = unreleasedUnits.get()
    let all = {}
    foreach (name, u in allUnits) {
      let { campaign = "", isCollectible = false, isPremium = false, isHidden = false } = u
      if (name in unreleased || name in ovrOnlyUnits)
        continue
      let listId = name in unitResearchExp ? "research"
        : name in allBlueprints ? "blueprint"
        : isCollectible ? "collectible"
        : isPremium && !isHidden ? "premium"
        : isPremium ? "seasonPremimum"
        : "other"
      getSubArray(getSubTable(all, campaign), listId).append(name)
    }

    let order = ["research", "blueprint", "premium", "seasonPremimum", "collectible", "other"]
    let campaigns = all.keys().sort()
    let countsText = "\n".join(campaigns.map(function(c) {
      let resArr = [$"{c}:"]
      foreach (id in order)
        if (id in all[c])
          resArr.append($"  {id} = {all[c][id].len()}")
      return "\n".join(resArr)
    }))
    let listText = "\n\n".join(campaigns.map(function(c) {
      let resArr = [$"{c}:"]
      foreach (id in order)
        if (id in all[c]) {
          resArr.append($"  {id}:")
          all[c][id].sort()
          foreach (u in all[c][id])
            resArr.append($"    {u}")
        }
      return "\n".join(resArr)
    }))
    let fullText = "\n\n".concat(countsText, listText)

    openMsgBox({
      uid = "debug_all_units_by_type"
      text = makeSideScroll(msgBoxText(fullText, infoTextOvr))
      wndOvr = { size = const [hdpx(1100), hdpx(1000)] }
      buttons = [
        { text = "COPY", cb = @() set_clipboard_text(fullText) }   
        { id = "ok", styleId = "PRIMARY", isDefault = true }   
      ]
    })
  },
  "meta.show_all_units_by_type")

function printAllCampConfigs(printFunc) {
  let wasCampaign = curCampaign.get()
  foreach (c in campaignsList.get()) {
    setCampaign(c)
    printFunc(c, campConfigs.get())
  }
  setCampaign(wasCampaign)
}

register_command(@(folder) printAllCampConfigs(@(camp, data) saveJson($"{folder}/{camp}_config.json", data, { logger = console_print })),
  "meta.save_all_campaigns_configs_to_json")

register_command(@() printAllCampConfigs(function(camp, data) {
    console_print($"Campaign {camp} config:")
    console_print(object_to_json_string(data, true))
  }),
  "meta.print_all_campaigns_configs")

let genFcDiffByAction = {
  kill = @() rnd_float(5.0, 100.0),
  ["kill.earlyLeave"] = @() rnd_float(5.0, 100.0),
  death = @() min(rnd_float(-100.0, 50.0), 0.0),
  ["death.earlyLeave"] = @() min(rnd_float(-100.0, 50.0), 0.0),
}

genFcDiffByAction.each(@(genDiff, action)
  register_command(
    function(userId) {
      let diff = genDiff()
      console_print($"Add {diff} rating to fight club {curFcId.get()}")
      debug_add_fc_rating(curFcId.get(), userId, action, diff, "consolePrintResult")
    },
    $"meta.debug_add_fight_club_{action}"))

register_command(
  function(diff) {
    console_print($"Add {diff} rating to fight club {curFcId.get()}")
    debug_add_fc_rating_raw(curFcId.get(), myUserId.get(), "admin", diff, "consolePrintResult")
  },
  $"meta.debug_add_fight_club_rating_raw")
