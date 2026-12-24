from "%globalScripts/logs.nut" import *
from "dagor.localize" import loc
from "dagor.random" import rnd_int
from "eventbus" import eventbus_send,eventbus_subscribe
from "frp" import Watched
from "%sqstd/globalState.nut" import hardPersistWatched
from "%appGlobals/loginState.nut" import isAuthorized
from "clanServConfigs.nut" import updateClanConfigs
from "servConfigs.nut" import updateAllConfigs
import "servProfile.nut" as servProfile
from "types" import String, Array, Table


const PROGRESS_UNIT = "UnitInProgress"
const PROGRESS_CUR_UNIT = "CurUnitInProgress"
const PROGRESS_REWARD = "RewardInProgress"
const PROGRESS_SHOP = "ShopPurchaseInProgress"
const PROGRESS_SHOP_SLOT = "ShopGenSlotInProgress"
const PROGRESS_DECORATORS = "DecoratorInProgress"
const PROGRESS_SCH_REWARD = "SchRewardInProgress"
const PROGRESS_FIRST_REWARD = "FirstRewardInProgress"
const PROGRESS_LOOTBOX = "LootboxInProgress"
const PROGRESS_LEVEL = "LevelInProgress"
const PROGRESS_MODS = "ModsInProgress"
const PROGRESS_SKINS = "SkinsInProgress"
const PROGRESS_DECALS = "DecalsInProgress"
const PROGRESS_BOOSTER = "BoosterInProgress"
const PROGRESS_SLOT = "SlotInProgress"
const PROGRESS_PERSONAL_GOODS = "PersonalGoodsInProgress"
const PROGRESS_CAMPAIGN = "CampaignInProgress"
const PROGRESS_PREM_BONUS = "PremBonusInProgress"
const PROGRESS_QUEUE_PENALTY = "QueuePenaltyInProgress"
const PROGRESS_SLOTS_UNITS = "CampaignSlotsInProgress"
const PROGRESS_AD_BUDGET = "AdBudgetInProgress"
const PROGRESS_ITEM_CONVERSION = "ItemConversionInProgress"
const PROGRESS_ITEM_ACTIVATION = "ItemActivationInProgress"
const PROGRESS_SKIP_OFFER = "SkipOfferInProgress"
const PROGRESS_CLIENT_MISSION_REWARD = "ClientMissionRewardInProgress"
const PROGRESS_CLANS = "ClansInProgress"
const PROGRESS_LOOKUP_CLANS = "ClansLookupActive"
const PROGRESS_CLAN_INFO = "ClanInfoInProgress"
const PROGRESS_CLAN_JOIN_LIST = "ClanRequestsInProgress"
const PROGRESS_CLAN_USER_JOIN_REQUESTS = "ClanUserJoinRequestsInProgress"
const PROGRESS_CLAN_WAR = "ClanWarInProgress"
const PROGRESS_CLAN_WAR_INFO = "ClanWarInfoInProgress"
const PROGRESS_CLAN_WAR_ACTIVITY = "ClanWarActivityInProgress"
const PROGRESS_CLAN_WAR_REWARD_INFO = "ClanWarRewardInfoInProgress"
const PROGRESS_CLAN_JOIN_RESPONSE = "ClanRequestResponseInProgress"
const PROGRESS_CLAN_CHANGE_MEMBER = "ClanChangeMemberInProgress"
const PROGRESS_CLAN_LOGS = "ClanLogsInProgress"
const PROGRESS_CLAN_PROGRESS = "ClanProgressInProgress"
const PROGRESS_CLAN_PROGRESS_REWARD = "ClanProgressRewardInProgress"
const PROGRESS_UNIT_MASTERY_TIER = "UnitMasteryTierInProgress"
const PROGRESS_MIG_ACC_INFO = "MigAccInfoInProgress"
const PROGRESS_COLLECTION = "CollectionInProgress"
const PROGRESS_BATTLE_PASS = "BattlePassInProgress"
const PROGRESS_FIGHT_CLUB_MEMBERSHIP = "FightClubMembershipInProgress"

const CLAN_SERVER_PROJECT_ID = "war_thunder_mobile_clans"
const PROGRESS_CALENDAR_REWARD = "CalendarRewardInProgress"
const PROGRESS_EVENT_MAP_NODE = "EventMapNodeInProgress"

let handlers = {}
let requestData = persist("requestData", @() { id = rnd_int(0, 32767), callbacks = {} })
let lastProfileKeysUpdated = Watched({})
let progressList = {}
let progressUpdate = {}


function call(id, result, context) {
  if (id not in handlers)
    return
  let handler = handlers[id]
  if (handler.getfuncinfos().parameters.len() == 2)
    handler(result)
  else
    handler(result, context)
}

function callAll(execData, result) {
  if (execData instanceof String) {
    call(execData, result, null)
    return
  }
  if (execData instanceof Array) {
    foreach(e in execData)
      callAll(e, result)
    return
  }
  if (!(execData instanceof Table))
    return

  let { id = null, executeAfter = null } = execData
  call(id, result, execData)
  if (executeAfter != null)
    callAll(executeAfter, result)
}

function popCallback(uid, result) {
  if (uid in requestData.callbacks)
    callAll(requestData.callbacks.$rawdelete(uid), result)
}

function handleMessages(msg) {
  let result = msg.data?.result
  if (!result) {
    popCallback(msg.id, { error = "unknown error" }.__update(msg.data instanceof Table ? msg.data : { data = msg.data }))
    return
  }

  if (msg?.projectId == CLAN_SERVER_PROJECT_ID) {
    updateClanConfigs(result)
    popCallback(msg.id, result)
    return
  }

  updateAllConfigs(result)

  if (!(result?.isCustom ?? false))
    if (result?.full ?? false) {
      log("Full servProfile received")
      if ("removed" in result)
        logerr($"Not empty removed field on full profile update on '{msg?.method}'")
      servProfile.set(result)
      lastProfileKeysUpdated.set(result
        .map(@(v, k) v instanceof Table && k != "configs")
        .filter(@(v) v))
    }
    else {
      let newProfile = clone servProfile.get()
      let updatedKeys = {}
      foreach (k, v in result)
        if (!(v instanceof Table) || k == "configs" || k == "removed" || k == "custom_info")
          continue
        else {
          if (k == "receivedLvlRewards") {
            let curV = clone (newProfile?[k] ?? {})
            foreach (camp, list in v)
              curV[camp] <- (camp in curV) ? curV[camp].__merge(list) : list
            newProfile[k] <- curV
          }
          else
            newProfile[k] <- (k in newProfile) ? newProfile[k].__merge(v) : v
          updatedKeys[k] <- true
        }
      foreach(k, list in result?.removed ?? {})
        if (k in newProfile) {
          newProfile[k] = clone newProfile[k]
          foreach(id in list)
            if (id in newProfile[k])
              newProfile[k].$rawdelete(id)
          updatedKeys[k] <- true
        }
      if (updatedKeys.len() != 0) {
        servProfile.set(newProfile)
        lastProfileKeysUpdated.set(updatedKeys)
      }
    }

  popCallback(msg.id, result)
}

lastProfileKeysUpdated.whiteListMutatorClosure(handleMessages)

eventbus_subscribe("profile_srv.response", handleMessages)

function checkHandlerId(id) {
  if (id not in handlers)
    logerr($"Not registered pServerApi callback id: {id}")
}

function addCallback(idStr, cb) {
  if (cb instanceof String) {
    requestData.callbacks[idStr] <- cb
    checkHandlerId(cb)
  }
  else if (cb instanceof Table) {
    if (cb?.id instanceof String) {
      requestData.callbacks[idStr] <- cb
      checkHandlerId(cb.id)
    } else
      logerr($"Bad type of pServerApi callback id: {type(cb?.id)}. String required.")
  }
  else if (cb instanceof Array)
    requestData.callbacks[idStr] <- cb
  else
    logerr($"Bad type of pServerApi callback data: {type(cb)}. String, table or array required")
}

function onProgressChange(id, value, isInProgress) {
  let update = progressUpdate?[id]
  let watch = progressList?[id]
  if (update == null || watch == null)
    return
  update(watch, isInProgress, value)
}

eventbus_subscribe($"profile_srv.progressChange", @(m) onProgressChange(m.id, m.value, m.isInProgress))

function request(data, cb = null) {
  requestData.id = requestData.id + 1
  let idStr = requestData.id.tostring()
  if (cb != null)
    addCallback(idStr, cb)

  let { progressId = null, progressValue = null } = data
  if (progressId != null)
    onProgressChange(progressId, progressValue, true)

  eventbus_send("profile_srv.request", { id = idStr, data })
}

function mkProgressImpl(id, update, defValue = null) {
  if (id in progressUpdate)
    logerr($"Duplicate pServerApi progress create {id}")
  else {
    progressUpdate[id] <- update
    progressList[id] <- hardPersistWatched($"pServerApi.progress.{id}", defValue)
    progressList[id].whiteListMutatorClosure(update)
  }
  return progressList[id]
}

let mkProgress = @(id, defValue = null)
  mkProgressImpl(id, @(watch, isInProgress, value) watch.set(isInProgress ? value : defValue), defValue)

let mkMultiProgress = @(id) mkProgressImpl(id,
  function(watch, isInProgress, value) {
    if ((watch.get()?[value] ?? false) == isInProgress)
      return
    watch.mutate(function(v) {
      if (isInProgress)
        v[value] <- true
      else
        v.$rawdelete(value)
    })
  },
  {})

function registerHandler(id, handler) {
  if (id in handlers) {
    logerr($"pServerApi handler {id} is already registered")
    return
  }
  let {parameters, varargs} = handler.getfuncinfos()
  let nargs = parameters.len() - 1
  if (nargs == 1 || nargs == 2 || varargs)
    handlers[id] <- handler
  else
    logerr($"pServerApi handler {id} has wrong number of parameters. Should be 1 or 2 or vargved")
}

function localizePServerError(err) {
  if (err instanceof Table && "message" in err) {
    let msg = loc($"error/{err.message}", err.message)
    let code = "code" in err ? $"(code: {err.code})" : ""
    return { bqLocId = err.message, text = "\n".join([msg, code], true) }
  }
  if (err instanceof String)
    return { bqLocId = err, text = loc($"error/{err}", err) }
  return { bqLocId = "profile server internal error", text = loc("matching/SERVER_ERROR_INTERNAL") }
}

isAuthorized.subscribe(function(v) {
  if (v)
    return
  servProfile.set({})
  updateAllConfigs({ configs = {} })
})

return {
  registerHandler
  callHandler = callAll
  localizePServerError
  lastProfileKeysUpdated

  unitInProgress = mkProgress(PROGRESS_UNIT)
  curUnitInProgress = mkProgress(PROGRESS_CUR_UNIT)
  rewardInProgress = mkProgress(PROGRESS_REWARD)
  shopPurchaseInProgress = mkProgress(PROGRESS_SHOP)
  shopGenSlotInProgress = mkProgress(PROGRESS_SHOP_SLOT)
  decoratorInProgress = mkProgress(PROGRESS_DECORATORS)
  schRewardInProgress = mkMultiProgress(PROGRESS_SCH_REWARD)
  firstRewardInProgress = mkProgress(PROGRESS_FIRST_REWARD)
  lootboxInProgress = mkProgress(PROGRESS_LOOTBOX)
  levelInProgress = mkProgress(PROGRESS_LEVEL)
  modsInProgress = mkProgress(PROGRESS_MODS)
  skinsInProgress = mkProgress(PROGRESS_SKINS)
  decalsInProgress = mkProgress(PROGRESS_DECALS)
  boosterInProgress = mkProgress(PROGRESS_BOOSTER)
  slotInProgress = mkProgress(PROGRESS_SLOT)
  personalGoodsInProgress = mkProgress(PROGRESS_PERSONAL_GOODS)
  campaignInProgress = mkProgress(PROGRESS_CAMPAIGN)
  isPremBonusInProgress = mkProgress(PROGRESS_PREM_BONUS, false)
  isQueuePenaltyInProgress = mkProgress(PROGRESS_QUEUE_PENALTY, false)
  campaignSlotsInProgress = mkProgress(PROGRESS_SLOTS_UNITS)
  adBudgetInProgress = mkProgress(PROGRESS_AD_BUDGET)
  ItemConversionInProgress = mkProgress(PROGRESS_ITEM_CONVERSION)
  itemActivationInProgress = mkProgress(PROGRESS_ITEM_ACTIVATION)
  skipOfferInProgress = mkProgress(PROGRESS_SKIP_OFFER)
  clientMissionRewardInProgress = mkProgress(PROGRESS_CLIENT_MISSION_REWARD)
  clansInProgress = mkProgress(PROGRESS_CLANS)
  clansLookupInProgress = mkProgress(PROGRESS_LOOKUP_CLANS, false)
  clanInfoInProgress = mkMultiProgress(PROGRESS_CLAN_INFO)
  clanRequestsInProgress = mkProgress(PROGRESS_CLAN_JOIN_LIST)
  clanUserJoinRequestsInProgress = mkProgress(PROGRESS_CLAN_USER_JOIN_REQUESTS)
  clanWarRequestInProgress = mkProgress(PROGRESS_CLAN_WAR)
  clanWarInfoRequestInProgress = mkMultiProgress(PROGRESS_CLAN_WAR_INFO)
  clanWarActivityInProgress = mkMultiProgress(PROGRESS_CLAN_WAR_ACTIVITY)
  clanWarRewardInfoInProgress = mkProgress(PROGRESS_CLAN_WAR_REWARD_INFO)
  clanRequestResponseInProgress = mkMultiProgress(PROGRESS_CLAN_JOIN_RESPONSE)
  clanChangeMemberInProgress = mkMultiProgress(PROGRESS_CLAN_CHANGE_MEMBER)
  clanLogsInProgress = mkProgress(PROGRESS_CLAN_LOGS)
  clanProgressInProgress = mkMultiProgress(PROGRESS_CLAN_PROGRESS)
  clanProgressRewardInProgress = mkProgress(PROGRESS_CLAN_PROGRESS_REWARD)
  unitMasteryTierInProgress = mkProgress(PROGRESS_UNIT_MASTERY_TIER)
  migAccInfoInProgress = mkProgress(PROGRESS_MIG_ACC_INFO)
  isCalendarRewardInProgress = mkProgress(PROGRESS_CALENDAR_REWARD, false)
  eventMapNodeInProgress = mkProgress(PROGRESS_EVENT_MAP_NODE)
  collectionInProgress = mkProgress(PROGRESS_COLLECTION)
  battlePassInProgress = mkProgress(PROGRESS_BATTLE_PASS)
  fightClubMembershipInProgress = mkProgress(PROGRESS_FIGHT_CLUB_MEMBERSHIP)

  get_profile  = @(sysInfo = {}, cb = null) request({
    method = "get_profile"
    params = { sysInfo }
  }, cb)
  get_all_configs = @(cb = null) request({ method = "get_all_configs" }, cb)
  check_purchases = @(cb = null) request({ method = "check_purchases" }, cb)
  check_purchases_debug = @(cb = null) request({ method = "check_purchases_debug" }, cb)
  get_purchases_list = @(cb = null) request({ method = "get_purchases_list" }, cb)
  reset_profile = @(cb = null) request({ method = "reset_profile" }, cb)
  reset_profile_with_stats = @(cb = null) request({ method = "reset_profile_with_stats" }, cb)
  get_default_battle_data = @(cb = null) request({ method = "get_default_battle_data" }, cb)
  unlock_all_common_units = @(cb = null) request({ method = "unlock_all_common_units" }, cb)
  unlock_all_premium_units = @(cb = null) request({ method = "unlock_all_premium_units" }, cb)
  unlock_all_units = @(cb = null) request({ method = "unlock_all_units" }, cb)
  unlock_all_units_and_upgrade = @(cb = null) request({ method = "unlock_all_units_and_upgrade" }, cb)
  unlock_all_unreleased_units = @(cb = null) request({ method = "unlock_all_unreleased_units" }, cb)
  royal_beta_units_unlock = @(cb = null) request({ method = "royal_beta_units_unlock" }, cb)
  generate_full_offline_profile = @(cb = null) request({ method = "generate_full_offline_profile" }, cb)
  process_currency_write_off = @(cb = null) request({ method = "process_currency_write_off" }, cb)
  add_all_decals = @(cb = null) request({ method = "add_all_decals" }, cb)
  remove_all_decals = @(cb = null) request({ method = "remove_all_decals" }, cb)
  get_cur_time = @(cb = null) request({ method = "get_cur_time" }, cb)
  debug_reset_unit_rent = @(cb = null) request({ method = "debug_reset_unit_rent" }, cb)
  get_gdpr_report = @(cb = null) request({ method = "get_gdpr_report_client" }, cb)
  reset_ab_tests = @(cb = null) request({ method = "reset_ab_tests" }, cb)
  pp_get_config = @(cb = null) request({ method = "pp_get_config_client" }, cb)
  reset_free_gold_use = @(cb = null) request({ method = "reset_free_gold_use" }, cb)
  reset_collection_progress = @(cb = null) request({ method = "reset_collection_progress" }, cb)

  reset_campaigns = @(campaigns, cb = null) request({
    method = "reset_campaigns"
    params = { campaigns }
    progressId = PROGRESS_CAMPAIGN
    progressValue = campaigns[0]
  }, cb)

  add_player_exp = @(campaign, playerExp, cb = null) request({
    method = "add_player_exp_common"
    params = { campaign, playerExp }
  }, cb)

  add_decorator = @(name, cb = null) request({
    method = "add_decorator_common"
    params = { name }
  }, cb)

  set_current_decorator = @(name, cb = null) request({
    method = "set_current_decorator"
    params = { name }
    progressId = PROGRESS_DECORATORS
    progressValue = name
  }, cb)

  remove_decorator = @(name, cb = null) request({
    method = "remove_decorator_common"
    params = { name }
  }, cb)

  buy_decorator = @(name, currencyId, price, cb = null) request({
    method = "buy_decorator"
    params = { name, currencyId, price }
    progressId = PROGRESS_DECORATORS
    progressValue = name
  }, cb)

  unset_current_decorator = @(decorType , cb = null) request({
    method = "unset_current_decorator"
    params = { decorType }
    progressId = PROGRESS_DECORATORS
    progressValue = decorType
  }, cb)

  mark_decorators_seen = @(names, cb = null) request({
    method = "mark_decorators_seen"
    params = { names }
  }, cb)

  mark_decorators_unseen = @(names, cb = null) request({
    method = "mark_decorators_unseen"
    params = { names }
  }, cb)

  get_player_level_rewards = @(campaign, level, cb = null) request({
    method = "get_player_level_rewards"
    params = { campaign, level }
    progressId = PROGRESS_REWARD
    progressValue = level
  }, cb)

  set_current_campaign = @(campaign, cb = null) request({
    method = "set_current_campaign"
    params = { campaign }
  }, cb)

  add_unit_exp = @(unitName, exp, cb = null) request({
    method = "add_unit_exp_common"
    params = { unitName, exp }
  }, cb)

  set_seen_player_level = @(campaign, level, cb = null) request({
    method = "set_seen_player_level"
    params = { campaign, level }
  }, cb)

  set_seen_unit_level = @(unitName, level, cb = null) request({
    method = "set_seen_unit_level"
    params = { unitName, level }
  }, cb)

  add_slot_attributes = @(campaign, slotIdx, attributes, totalSpCost, cb = null) request({
    method = "add_slot_attributes"
    params = { campaign, slotIdx, attributes, totalSpCost }
    progressId = PROGRESS_SLOT
    progressValue = slotIdx
  }, cb)

  buy_slot_level = @(campaign, slotIdx, curLevel, tgtLevel, expLeft, price, cb = null) request({
    method = "buy_slot_level"
    params = { campaign, slotIdx, curLevel, tgtLevel, expLeft, price }
    progressId = PROGRESS_SLOT
    progressValue = slotIdx
  }, cb)

  add_slot_exp = @(campaign, slotIdx, exp, cb = null) request({
    method = "add_slot_exp_common"
    params = { campaign, slotIdx, exp }
  }, cb)

  reset_slot_skills = @(campaign, slotIdx, currencyId, price, cb = null) request({
    method = "reset_slot_skills"
    params = { campaign, slotIdx, currencyId, price }
    progressId = PROGRESS_SLOT
    progressValue = slotIdx
  }, cb)

  reset_slots_level = @(campaign, slots, currencyId, price, cb = null) request({
    method = "reset_slots_level"
    params = { campaign, slots, currencyId, price }
    progressId = PROGRESS_SLOT
    progressValue = -1
  }, cb)

  buy_unit = @(unitName, currencyId, price, cb = null) request({
    method = "buy_unit"
    params = { unitName, currencyId, price }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  buy_upgrade_unit = @(unitName, price, cb = null) request({
    method = "buy_upgrade_unit"
    params = { unitName, price }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  halt_unit_purchase = @(unitName, cb = null) request({
    method = "halt_unit_purchase_common"
    params = { unitName }
  }, cb)

  set_current_unit = @(unitName, cb = null) request({
    method = "set_current_unit"
    params = { unitName }
    progressId = PROGRESS_CUR_UNIT
    progressValue = unitName
  }, cb)

  add_unit = @(unitName, cb = null) request({
    method = "add_unit_common"
    params = { unitName }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  remove_unit = @(unitName, cb = null) request({
    method = "remove_unit_common"
    params = { unitName }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  upgrade_unit = @(unitName, cb = null) request({
    method = "upgrade_unit_common"
    params = { unitName }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  downgrade_unit = @(unitName, cb = null) request({
    method = "downgrade_unit_common"
    params = { unitName }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  get_battle_data_for_overrided_preset = @(preset, unitList, cb = null)
    request({
      method = "get_battle_data_for_overrided_preset"
      params = { preset, unitList }
    }, cb)

  get_battle_data_jwt = @(unitId, cb = null) request({
    method = "get_battle_data_jwt"
    params = { unitId }
  }, cb)

  get_battle_data_slots_jwt = @(unitList, cb = null) request({
    method = "get_battle_data_slots_jwt"
    params = { unitList }
  }, cb)

  get_queue_data_jwt = @(unitName, cb = null) request({
    method = "get_queue_data_jwt"
    params = { unitName }
  }, cb)

  get_queue_data_slots_jwt = @(unitList, cb = null) request({
    method = "get_queue_data_slots_jwt"
    params = { unitList }
  }, cb)

  add_unit_attributes = @(unitName, attributes, totalSpCost, cb = null) request({
    method = "add_unit_attributes"
    params = { unitName, attributes, totalSpCost }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  buy_unit_mod = @(unitName, modName, currencyId, price, cb = null) request({
    method = "buy_unit_mod"
    params = { unitName, modName, currencyId, price }
    progressId = PROGRESS_MODS
    progressValue = modName
  }, cb)

  enable_unit_mod = @(unitName, modName, enable, cb = null) request({
    method = "enable_unit_mod"
    params = { unitName, modName, enable }
    progressId = PROGRESS_MODS
    progressValue = modName
  }, cb)

  add_subscription_time = @(subsId, duration, cb = null) request({
    method = "add_subscription_time"
    params = { subsId, duration }
  }, cb)

  add_premium = @(duration, cb = null) request({
    method = "add_premium"
    params = { duration }
  }, cb)

  remove_premium = @(duration, cb = null) request({
    method = "remove_premium"
    params = { duration }
  }, cb)

  set_session_id_for_premium_bonus = @(sessionId, cb = null) request({
    method = "set_session_id_for_premium_bonus"
    params = { sessionId }
  }, cb)

  buy_player_level = @(campaign, curLevel, expLeft, price, cb = null) request({
    method = "buy_player_level"
    params = { campaign, curLevel, expLeft, price }
    progressId = PROGRESS_LEVEL
    progressValue = curLevel
  }, cb)

  buy_unit_level = @(unitName, curLevel, tgtLevel, expLeft, price, cb = null) request({
    method = "buy_unit_level"
    params = { unitName, curLevel, tgtLevel, expLeft, price }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  add_shop_goods = @(shopId, cb = null) request({
    method = "add_shop_goods_common"
    params = { shopId }
  }, cb)

  buy_goods = @(shopId, currencyId, price, count = 1, cb = null) request({
    method = "buy_goods"
    params = { shopId, currencyId, price, count }
    progressId = PROGRESS_SHOP
    progressValue = shopId
  }, cb)

  halt_goods_purchase = @(shopId, cb = null) request({
    method = "halt_goods_purchase_common"
    params = { shopId }
  }, cb)

  increase_goods_limit = @(goodsId, currencyId, price, cb = null) request({
    method = "increase_goods_limit"
    params = { goodsId, currencyId, price }
    progressId = PROGRESS_SHOP
    progressValue = goodsId
  }, cb)

  buy_goods_slot = @(goodsId, slotIdx, currencyId, price, cb = null) request({
    method = "buy_goods_slot"
    params = { goodsId, slotIdx, currencyId, price }
    progressId = PROGRESS_SHOP
    progressValue = goodsId
  }, cb)

  gen_goods_slots = @(goodsId, currencyId, price, cb = null) request({
    method = "gen_goods_slots"
    params = { goodsId, currencyId, price }
    progressId = PROGRESS_SHOP_SLOT
    progressValue = goodsId
  }, cb)

  reset_reward_slots = @(cb = null) request({ method = "reset_reward_slots" }, cb)

  debug_apply_items_in_battle = @(items, cb = null) request({
    method = "debug_apply_items_in_battle"
    params = { items }
  }, cb)

  change_item_count = @(name, count, cb = null) request({
    method = "change_item_count_common"
    params = { name, count }
  }, cb)

  userstat_add_item = @(itemdef, count, externalTag, cb = null) request({
    method = "userstat_add_item"
    params = { itemdef, count, externalTag }
  }, cb)

  add_currency_no_popup = @(currency, count, cb = null) request({
    method = "add_currency_no_popup"
    params = { currency, count }
  }, cb)

  add_currency_no_popup_by_full_id = @(currency, count, cb = null) request({
    method = "add_currency_no_popup_by_full_id"
    params = { currency, count }
  }, cb)

  apply_client_mission_reward = @(campaign, missionId, cb = null) request({
    method = "apply_client_mission_reward"
    params = { campaign, missionId }
    progressId = PROGRESS_CLIENT_MISSION_REWARD
    progressValue = missionId
  }, cb)

  apply_first_battles_reward = @(campaign, rewardId, units, cb = null) request({
    method = "apply_first_battles_reward"
    params = { campaign, rewardId, units }
    progressId = PROGRESS_FIRST_REWARD
    progressValue = rewardId
  }, cb)

  apply_scheduled_reward = @(rewardId, cb = null) request({
    method = "apply_scheduled_reward"
    params = { rewardId }
    progressId = PROGRESS_SCH_REWARD
    progressValue = rewardId
  }, cb)

  reset_scheduled_reward_timers = @(cb = null) request({
    method = "reset_scheduled_reward_timers"
  }, cb)

  send_to_bq_offer = @(campaign, info, cb = null) request({
    method = "send_to_bq_offer"
    params = { campaign, info }
  }, cb)

  clear_unseen_purchases = @(list, cb = null) request({
    method = "clear_unseen_purchases"
    params = { list }
  }, cb)

  set_purch_player_type = @(playerType, cb = null) request({
    method = "set_purch_player_type_common"
    params = { playerType }
  }, cb)

  validate_active_offer = @(campaign, cb = null) request({
    method = "validate_active_offer"
    params = { campaign }
  }, cb)

  skip_offer = @(campaign, cb = null) request({
    method = "skip_offer"
    params = { campaign }
    progressId = PROGRESS_SKIP_OFFER
    progressValue = ""
  }, cb)

  check_new_offer = @(campaign, cb = null) request({
    method = "check_new_offer"
    params = { campaign }
  }, cb)

  get_skip_offer_availability = @(campaign, cb = null) request({
    method = "get_skip_offer_availability"
    params = { campaign }
    progressId = PROGRESS_SKIP_OFFER
    progressValue = ""
  }, cb)

  buy_offer = @(campaign, offerId, currencyId, price, cb = null) request({
    method = "buy_offer"
    params = { campaign, offerId, currencyId, price }
    progressId = PROGRESS_SHOP
    progressValue = offerId
  }, cb)

  halt_offer_purchase = @(offerId, cb = null) request({
    method = "halt_offer_purchase"
    params = { offerId }
  }, cb)

  debug_offer_generation_stats = @(campaign, cb = null) request({
    method = "debug_offer_generation_stats"
    params = { campaign }
  }, cb)

  debug_offer_possible_units = @(cb = null) request({
    method = "debug_offer_possible_units"
    params = {}
  }, cb)

  shift_all_offers_time = @(time, cb = null) request({
    method = "shift_all_offers_time"
    params = { time }
  }, cb)

  generate_fixed_type_offer = @(campaign, offerType, cb = null) request({
    method = "generate_fixed_type_offer"
    params = { campaign, offerType }
  }, cb)

  open_lootbox = @(id, cb = null) request({
    method = "open_lootbox"
    params = { id }
    progressId = PROGRESS_LOOTBOX
    progressValue = id
  }, cb)

  open_lootbox_several = @(id, count, cb = null) request({
    method = "open_lootbox_several"
    params = { id, count }
    progressId = PROGRESS_LOOTBOX
    progressValue = id
  }, cb)

  add_lootbox = @(id, count, cb = null) request({
    method = "add_lootbox"
    params = { id, count }
  }, cb)

  buy_lootbox = @(id, currencyId, price, count, cb = null) request({
    method = "buy_lootbox"
    params = { id, currencyId, price, count }
    progressId = PROGRESS_LOOTBOX
    progressValue = id
  }, cb)

  buy_event_map_node = @(eventId, nodeId, currencyId, price, cb = null) request({
    method = "buy_event_map_node"
    params = { eventId, nodeId, currencyId, price }
    progressId = PROGRESS_EVENT_MAP_NODE
    progressValue = nodeId
  }, cb)

  receive_event_map_node_reward = @(eventId, nodeId, cb = null) request({
    method = "receive_event_map_node_reward"
    params = { eventId, nodeId }
    progressId = PROGRESS_EVENT_MAP_NODE
    progressValue = nodeId
  }, cb)

  get_my_lootbox_chances = @(id, cb = null) request({
    method = "get_my_lootbox_chances"
    params = { id }
  }, cb)

  get_base_lootbox_chances = @(id, cb = null) request({
    method = "get_base_lootbox_chances"
    params = { id }
  }, cb)

  reset_lootbox_counters = @(id, cb = null) request({
    method = "reset_lootbox_counters"
    params = { id }
  }, cb)

  reset_mutations_timestamp = @(cb = null) request({ method = "reset_mutations_timestamp" }, cb)

  apply_profile_mutation = @(id, cb = null) request({
    method = "apply_profile_mutation"
    params = { id }
  }, cb)

  renew_ad_budget = @(cb = null) request({
    method = "renew_ad_budget"
    params = {}
    progressId = PROGRESS_AD_BUDGET
    progressValue = ""
  }, cb)

  speed_up_unlock_progress = @(id, cb = null) request({
    method = "speed_up_unlock_progress"
    params = { id }
    progressId = PROGRESS_AD_BUDGET
    progressValue = ""
  }, cb)

  enable_unit_skin = @(unitName, vehicleName, skinName, cb = null) request({
    method = "enable_unit_skin"
    params = { unitName, vehicleName, skinName }
    progressId = PROGRESS_SKINS
    progressValue = unitName
  }, cb)

  buy_unit_skin = @(unitName, skinName, currencyId, price, cb = null) request({
    method = "buy_unit_skin"
    params = { unitName, skinName, currencyId, price }
    progressId = PROGRESS_SKINS
    progressValue = unitName
  }, cb)

  add_all_skins_for_unit = @(unitName, cb = null) request({
    method = "add_all_skins_for_unit"
    params = { unitName }
    progressId = PROGRESS_SKINS
    progressValue = unitName
  }, cb)

  remove_all_skins_for_unit = @(unitName, cb = null) request({
    method = "remove_all_skins_for_unit"
    params = { unitName }
    progressId = PROGRESS_SKINS
    progressValue = unitName
  }, cb)

  add_unit_skin = @(unitName, skinName, cb = null) request({
    method = "add_unit_skin_common"
    params = { unitName, skinName }
    progressId = PROGRESS_SKINS
    progressValue = unitName
  }, cb)

  add_boosters = @(list, cb = null) request({
    method = "add_boosters"
    params = { list }
  }, cb)

  debug_apply_boosters_in_battle = @(boosters, cb = null) request({
    method = "debug_apply_boosters_in_battle"
    params = { boosters }
  }, cb)

  buy_booster = @(name, currencyId, price, cb = null) request({
    method = "buy_booster"
    params = { name, currencyId, price }
    progressId = PROGRESS_BOOSTER
    progressValue = name
  }, cb)

  toggle_booster_activation = @(name, isDisabled, cb = null) request({
    method = "toggle_booster_activation"
    params = { name, isDisabled }
    progressId = PROGRESS_BOOSTER
    progressValue = name
  }, cb)

  toggle_item_activation = @(name, isDisabled, cb = null) request({
    method = "toggle_item_activation"
    params = { name, isDisabled }
    progressId = PROGRESS_ITEM_ACTIVATION
    progressValue = name
  }, cb)

  add_blueprints = @(name, count, cb = null) request({
    method = "add_blueprints_common"
    params = { name, count }
    progressId = PROGRESS_UNIT
    progressValue = name
  }, cb)

  add_battle_mod = @(id, time, cb = null) request({
    method = "add_battle_mod"
    params = { id, time }
  }, cb)

  set_unit_to_slot = @(unitName, slotId, cb = null) request({
    method = "set_unit_to_slot"
    params = { unitName, slotId }
    progressId = PROGRESS_SLOTS_UNITS
    progressValue = slotId
  }, cb)

  clear_unit_slot = @(campaign, slotId, cb = null) request({
    method = "clear_unit_slot"
    params = { campaign, slotId }
    progressId = PROGRESS_SLOTS_UNITS
    progressValue = slotId
  }, cb)

  apply_slot_preset = @(preset, campaign, cb = null) request({
    method = "apply_slot_preset"
    params = { preset, campaign }
    progressId = PROGRESS_SLOTS_UNITS
    progressValue = campaign
  }, cb)

  buy_unit_slot = @(campaign, slotId, costGold, cb = null) request({
    method = "buy_unit_slot"
    params = { campaign, slotId, costGold }
  }, cb)

  set_research_unit = @(campaign, unitName, cb = null) request({
    method = "set_research_unit"
    params = { campaign, unitName }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  buy_unit_research = @(unitName, campaign, costGold, exp, cb = null) request({
    method = "buy_unit_research"
    params = { unitName, campaign, costGold, exp }
    progressId = PROGRESS_UNIT
    progressValue = unitName
  }, cb)

  apply_prize_tickets = @(id, rewardIndexes, cb = null) request({
    method = "apply_prize_tickets"
    params = { id, rewardIndexes }
    progressId = PROGRESS_REWARD
    progressValue = rewardIndexes
  }, cb)

  check_new_personal_goods = @(cb = null) request({
    method = "check_new_personal_goods"
    progressId = PROGRESS_PERSONAL_GOODS
    progressValue = ""
  }, cb)

  shift_all_personal_goods_time = @(time, cb = null) request({
    method = "shift_all_personal_goods_time"
    params = { time }
    progressId = PROGRESS_PERSONAL_GOODS
    progressValue = ""
  }, cb)

  buy_personal_goods = @(goodsId, groupId, variantId, currencyId, price, cb = null) request({
    method = "buy_personal_goods"
    params = { goodsId, groupId, variantId, currencyId, price }
    progressId = PROGRESS_PERSONAL_GOODS
    progressValue = goodsId
  }, cb)

  halt_personal_goods_purchase = @(goodsId, cb = null) request({
    method = "halt_personal_goods_purchase"
    params = { goodsId }
    progressId = PROGRESS_PERSONAL_GOODS
    progressValue = goodsId
  }, cb)

  apply_deeplink_reward = @(id, campaign, cb = null) request({
    method = "apply_deeplink_reward"
    params = { id, campaign }
  }, cb)

  authorize_deeplink_reward = @(id, cb = null) request({
    method = "authorize_deeplink_reward_common"
    params = { id }
  }, cb)

  reset_daily_counter = @(counterId, cb = null) request({
    method = "reset_daily_counter"
    params = { counterId }
  }, cb)

  get_premium_daily_bonus = @(cb = null) request({
    method = "get_premium_daily_bonus"
    progressId = PROGRESS_PREM_BONUS
    progressValue = true
  }, cb)

  reset_queue_penalty = @(penaltyId, price, currencyId, cb = null) request({
    method = "reset_queue_penalty_v2"
    params = { penaltyId, price, currencyId }
    progressId = PROGRESS_QUEUE_PENALTY
    progressValue = true
  }, cb)

  debug_apply_deserter_lock_time = @(sessionId, campaign, timestamp, maxMRank, cb = null) request({
    method = "debug_apply_deserter_lock_time"
    params = { sessionId, campaign, timestamp, maxMRank }
  }, cb)

  debug_reset_deserters = @(cb = null) request({
    method = "debug_reset_deserters"
    params = {}
  }, cb)

  buy_decal = @(decalName, currencyId, price, cb = null) request({
    method = "buy_decal"
    params = { decalName, currencyId, price }
    progressId = PROGRESS_DECALS
    progressValue = decalName
  }, cb)

  add_decal_by_name = @(decalName, cb = null) request({
    method = "add_decal_by_name_common"
    params = { decalName }
    progressId = PROGRESS_DECALS
    progressValue = decalName
  }, cb)

  remove_decal_by_name = @(decalName, cb = null) request({
    method = "remove_decal_by_name_common"
    params = { decalName }
    progressId = PROGRESS_DECALS
    progressValue = decalName
  }, cb)

  mark_offer_seen = @(campaign, offerId, cb = null) request({
    method = "mark_offer_seen"
    params = { campaign, offerId }
  }, cb)

  buy_slots_exp = @(campaign, currencyId, expList, cb = null) request({
    method = "buy_slots_exp"
    params = { campaign, currencyId, expList }
    progressId = PROGRESS_SLOT
    progressValue = -1
  }, cb)

  debug_apply_unit_rent = @(sessionId, campaign, timestamp, cb = null) request({
    method = "debug_apply_unit_rent"
    params = { sessionId, campaign, timestamp }
  }, cb)

  convert_items = @(campaign, itemConversions, cb = null) request({
    method = "convert_items"
    params = { campaign, itemConversions }
    progressId = PROGRESS_ITEM_CONVERSION
    progressValue = ""
  }, cb)

  userstat_start_personal_season = @(seasonId, index, cb = null) request({
    method = "userstat_start_personal_season"
    params = { seasonId, index }
  }, cb)

  toggle_ab_test = @(id, cb = null) request({
    method = "toggle_ab_test"
    params = { id }
  }, cb)

  apply_last_battle_ad_reward = @(sessionId, cb = null) request({
    method = "apply_last_battle_ad_reward"
    params = { sessionId }
    progressId = PROGRESS_AD_BUDGET
    progressValue = ""
  }, cb)

  pp_get_units = @(units, cb = null) request({
    method = "pp_get_units_client"
    params = { units }
  }, cb)

  pp_add_rewards = @(rewards, cb = null) request({
    method = "pp_add_rewards_client"
    params = { rewards }
  }, cb)

  pp_get_currencies = @(cb = null) request({ method = "pp_get_currencies_client" }, cb)

  add_unit_gold_today = @(unitName, diff, cb = null) request({
    method = "add_unit_gold_today"
    params = { unitName, diff }
  }, cb)

  get_configs_set = @(idx, cb = null) request({
    method = "get_configs_set"
    params = { idx }
  }, cb)

  clan_lookup = @(query, after, limit, cb = null) request({
    method = "clan_lookup"
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_LOOKUP_CLANS
    progressValue = true
    params = { query, after, limit }
  }, cb)

  clan_create = @(userProjectId, info, cb = null) request({
    method = "clan_create"
    progressId = PROGRESS_CLANS
    progressValue = true
    params = { userProjectId, info }
  }, cb)

  clan_update = @(clanId, texts, privacy, cb = null) request({
    method = "clan_change_info"
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLANS
    progressValue = true
    userid = clanId
    params = { info = { texts }.__update(privacy != null ? { privacy } : {}) }
  }, cb)

  get_static_clans_data = @(cb = null) request({
    method = "get_static_data"
    projectId = CLAN_SERVER_PROJECT_ID
  }, cb)

  clan_update_login_timestamp = @(clanId, cb = null) request({
    method = "clan_update_login_timestamp"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
  }, cb)

  get_user_clan_info = @(userId, cb = null) request({
    method = "get_user_clan_info"
    projectId = CLAN_SERVER_PROJECT_ID
    params = { userId }
  }, cb)

  refresh_clan_public_info = @(userProjectId, cb = null) request({
    method = "refresh_clan_public_info"
    projectId = CLAN_SERVER_PROJECT_ID
    params = { userProjectId }
  }, cb)

  get_clan_info = @(clanId, cb = null) request({
    method = "get_clan_info"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_INFO
    progressValue = clanId
  }, cb)

  send_join_request = @(clanId, userProjectId, message, cb = null) request({
    method = "send_join_request"
    progressId = PROGRESS_CLANS
    progressValue = true
    params = { clanId, userProjectId, message }
  }, cb)

  clan_leave = @(clanId, cb = null) request({
    method = "clan_leave"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLANS
    progressValue = true
  }, cb)

  clan_join_list = @(clanId, cb = null) request({
    method = "clan_join_list"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_JOIN_LIST
    progressValue = true
  }, cb)

  clan_complete_request = @(clanId, accept, requestorId, requestorProjectId, cb = null) request({
    method = "clan_complete_request"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_JOIN_RESPONSE
    progressValue = requestorId
    params = { accept, requestorId, requestorProjectId }
  }, cb)

  clan_reject_all_requests = @(clanId, cb = null) request({
    method = "clan_reject_all_requests"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_JOIN_RESPONSE
    progressValue = -1
  }, cb)

  get_user_join_requests = @(userProjectId, cb = null) request({
    method = "get_user_join_requests"
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_USER_JOIN_REQUESTS
    progressValue = true
    params = { userProjectId }
  }, cb)

  clan_get_clan_war = @(clanId, seasonId, cb = null) request({
    method = "clan_get_clan_war"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_WAR_INFO
    progressValue = seasonId
    params = { seasonId }
  }, cb)

  clan_get_clan_war_activity = @(clanId, seasonId, campaign, cb = null) request({
    method = "clan_get_clan_war_activity"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_WAR_ACTIVITY
    progressValue = seasonId
    params = { seasonId, campaign }
  }, cb)

  clan_userstat_get_members_stats = @(clanId, seasonId, cb = null) request({
    method = "clan_userstat_get_members_stats"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_PROGRESS
    progressValue = seasonId
    params = { seasonId }
  }, cb)

  set_clan_war_session_id = @(clanWarId, seasonIdx, campaign, sessionId, cb = null) request({
    method = "set_clan_war_session_id"
    params = { clanWarId, seasonIdx, campaign, sessionId }
  }, cb)

  set_clan_war_break_session_id = @(clanWarId, seasonIdx, sessionId, cb = null) request({
    method = "set_clan_war_break_session_id"
    params = { clanWarId, seasonIdx, sessionId }
  }, cb)

  select_clan_war_campaign = @(clanWarId, seasonIdx, campaign, cb = null) request({
    method = "select_clan_war_campaign"
    params = { clanWarId, seasonIdx, campaign }
    progressId = PROGRESS_CLAN_WAR
    progressValue = true
  }, cb)

  receive_clan_war_reward = @(clanWarId, seasonIdx, cb = null) request({
    method = "receive_clan_war_reward"
    params = { clanWarId, seasonIdx }
    progressId = PROGRESS_CLAN_WAR
    progressValue = true
  }, cb)

  get_clan_war_reward_info = @(clanWarId, seasonIdx, cb = null) request({
    method = "get_clan_war_reward_info"
    params = { clanWarId, seasonIdx }
    progressId = PROGRESS_CLAN_WAR_REWARD_INFO
    progressValue = true
  }, cb)

  clan_change_grade = @(clanId, targetUserId, newGrade, cb = null) request({
    method = "clan_change_grade"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_CHANGE_MEMBER
    progressValue = targetUserId
    params = { targetUserId, newGrade }
  }, cb)

  clan_transfer_ownership = @(clanId, targetUserId, cb = null) request({
    method = "clan_transfer_ownership"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_CHANGE_MEMBER
    progressValue = targetUserId
    params = { targetUserId }
  }, cb)

  clan_kick_user = @(clanId, targetUser, cb = null) request({
    method = "clan_kick_user"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_CHANGE_MEMBER
    progressValue = targetUser
    params = { targetUser }
  }, cb)

  clan_get_user_token = @(clanId, cb = null) request({
    method = "clan_get_user_token"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
  }, cb)

  clan_get_logs = @(clanId, maxLog, lastEndOid = "", cb = null) request({
    method = "clan_get_logs"
    userid = clanId
    projectId = CLAN_SERVER_PROJECT_ID
    progressId = PROGRESS_CLAN_LOGS
    progressValue = true
    params = { maxLog, lastEndOid }
  }, cb)

  get_clan_progress = @(clanProgressId, seasonIdx, cb = null) request({
    method = "get_clan_progress"
    params = { progressId = clanProgressId, seasonIdx }
    progressId = PROGRESS_CLAN_PROGRESS
    progressValue = seasonIdx
  }, cb)

  receive_clan_progress_reward = @(clanProgressId, seasonIdx, value, cb = null) request({
    method = "receive_clan_progress_reward"
    params = { progressId = clanProgressId, seasonIdx, value }
    progressId = PROGRESS_CLAN_PROGRESS_REWARD
    progressValue = seasonIdx
  }, cb)

  increase_vehicle_mastery_tier = @(unitName, masteryTier, cb = null) request({
    method = "increase_vehicle_mastery_tier"
    params = { unitName, masteryTier }
    progressId = PROGRESS_UNIT_MASTERY_TIER
    progressValue = unitName
  }, cb)

  add_unit_stats = @(unitName, statName, amount, cb = null) request({
    method = "add_unit_stats"
    params = { unitName, statName, amount }
  }, cb)

  get_migrate_acc_info = @(cb = null) request({
    method = "get_migrate_acc_info"
    progressId = PROGRESS_MIG_ACC_INFO
    progressValue = true
  }, cb)

  increase_calendar_value = @(calendarId, cb = null) request({
    method = "increase_calendar_value"
    params = { calendarId }
    progressId = PROGRESS_CALENDAR_REWARD
  }, cb)

  shift_all_calendars_time = @(cb = null) request({
    method = "shift_all_calendars_time"
  }, cb)

  update_calendars_activity = @(cb = null) request({
    method = "update_calendars_activity"
  }, cb)

  debug_skip_event_delay = @(campaign, cb = null) request({
    method = "debug_skip_event_delay"
    params = { campaign }
  }, cb)

  convert_collection_doubles = @(collectionId, cb = null) request({
    method = "convert_collection_doubles"
    params = { collectionId }
    progressId = PROGRESS_COLLECTION
    progressValue = collectionId
  }, cb)

  receive_puzzle_reward = @(collectionId, puzzleId, cb = null) request({
    method = "receive_puzzle_reward"
    params = { collectionId , puzzleId }
    progressId = PROGRESS_COLLECTION
    progressValue = collectionId
  }, cb)

  mark_puzzle_pieces_seen = @(collectionId, puzzleId, seenMask, cb = null) request({
    method = "mark_puzzle_pieces_seen"
    params = { collectionId, puzzleId, seenMask }
  }, cb)

  receive_collection_reward = @(collectionId, cb = null) request({
    method = "receive_collection_reward"
    params = { collectionId }
    progressId = PROGRESS_COLLECTION
    progressValue = collectionId
  }, cb)

  receive_bp_reward = @(bpId, pageIdx, slotIdx, cost, cb = null) request({
    method = "receive_bp_reward"
    params = { bpId, pageIdx, slotIdx, cost }
    progressId = PROGRESS_BATTLE_PASS
    progressValue = bpId
  }, cb)

  buy_fight_club_membership = @(fcId, seasonIdx, currencyId, price, cb = null) request({
    method = "buy_fight_club_membership"
    params = { fcId, seasonIdx, currencyId, price }
    progressId = PROGRESS_FIGHT_CLUB_MEMBERSHIP
    progressValue = fcId
  }, cb)

  debug_add_fc_rating = @(fcId, userId, action, diff, cb = null) request({
    method = "debug_add_fc_rating"
    params = { fcId, userId, action, diff }
  }, cb)

  debug_add_fc_rating_raw = @(fcId, userId, action, diff, cb = null) request({
    method = "debug_add_fc_rating_raw"
    params = { fcId, userId, action, diff }
  }, cb)
}
