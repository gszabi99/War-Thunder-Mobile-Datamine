from "%globalsDarg/darg_library.nut" import *
from "auth_wt" import getCountryCode
from "blkGetters" import get_local_custom_settings_blk
from "console" import register_command
from "dagor.localize" import doesLocTextExist
from "dagor.system" import DBGLEVEL
from "dagor.workcycle" import deferOnce
from "eventbus" import eventbus_send
from "types" import Integer
from "%sqstd/platform.nut" import is_pc
import "%appGlobals/config/infoPopupPresentation.nut" as getInfoPopupPresentation
from "%appGlobals/curCircuitOverride.nut" import getCurCircuitOverride
from "%appGlobals/loginState.nut" import isOnlineSettingsAvailable
from "%appGlobals/pServer/campaign.nut" import campConfigs, curCampaign, firstLoginTime, subscriptions
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%appGlobals/timeoutExt.nut" import resetExtTimeout, clearExtTimer
from "%appGlobals/userstats/serverTime.nut" import getServerTime, isServerTimeValid
from "%rGui/shop/platformGoods.nut" import platformGoods
from "%rGui/state/profilePremium.nut" import subsTypeId


const SAVE_ID = "infoPopups"
const REPEAT_SHOW_TIME_SPREAD = 28 * 24 * 3600 
let infoPopupsCfg = Computed(@() campConfigs.get()?.infoPopups ?? [])
let popupToShow = Watched(null)
let debugPopup = mkWatched(persist, "debugPopup", null)

function isTimeInRange(timeRange, time, spread = 0) {
  let { start = 0, end = 0 } = timeRange
  return (start - spread <= time && (end <= 0 || end + spread >= time))
}

let getNextTime = @(curNextTime, newTime) newTime <= 0 ? curNextTime
  : curNextTime <= 0 ? newTime
  : min(curNextTime, newTime)

let getSavedPopup = @(cfg, id) !(cfg?[id] instanceof Integer)
  ? (cfg?[id] ?? { lastTime = 0, count = 0 })
  : { lastTime = cfg[id], count = 1 }

function getSavedShowCount(savedPopup, timeRange) {
  let lastShowTime = savedPopup.lastTime
  return (lastShowTime > 0 && isTimeInRange(timeRange, lastShowTime, REPEAT_SHOW_TIME_SPREAD)) ? savedPopup.count : 0
}

function isFitConditions(condition, subsTypeIdV, subscriptionsV, platformGoodsV) {
  let { subscriptionType = null, subscriptionPlatform = null, platformShopCurrency = null } = condition
  if (subscriptionType != null && subscriptionType != subsTypeIdV)
      return false
  if (subscriptionPlatform != null) {
    let guid = campConfigs.get()?.subscriptionsCfg[subsTypeIdV].purchaseGuids?[subscriptionPlatform].guid
    if ((subscriptionsV?[subsTypeIdV].guids[guid] ?? 0) <= 0)
      return false
  }
  if (platformShopCurrency != null) {
    let currencyId = platformGoodsV
      .findvalue(@(g) (g?.priceExt.price ?? 0) > 0)?.priceExt.currencyId
    if (platformShopCurrency != currencyId)
      return false
  }
  return true
}

function updatePopupToShow() {
  if (!isServerTimeValid.get() || !isOnlineSettingsAvailable.get()) {
    popupToShow.set(null)
    return
  }

  if (debugPopup.get() != null) {
    popupToShow.set(debugPopup.get())
    return
  }

  let time = getServerTime()
  let showed = get_local_custom_settings_blk()?[SAVE_ID]

  let countryCode = getCountryCode()
  let publisher = getCurCircuitOverride("publisher", "gaijin")
  local timeToUpdate = 0
  local popup = null
  foreach (p in infoPopupsCfg.get()) {
    let { id, timeRange, profileCreateTime, maxShowCount = 1, minTimeBetweenShowsSec = 0,
      locations = [], publishers = [], conditions = [] } = p

    if ((!is_pc || DBGLEVEL <= 0) && !doesLocTextExist(getInfoPopupPresentation(id).locId)) 
      continue
    if (locations.len() > 0 && !locations.contains(countryCode))
      continue
    if (publishers.len() > 0 && !publishers.contains(publisher))
      continue

    if (conditions.len()
        && null == conditions.findvalue(@(c)
          isFitConditions(c, subsTypeId.get(), subscriptions.get(), platformGoods.get())))
      continue

    let savedPopup = getSavedPopup(showed, id)
    let lastShowTime = savedPopup.lastTime
    let showCount = getSavedShowCount(savedPopup, timeRange)

    if (showCount >= maxShowCount)
      continue
    if (!isTimeInRange(profileCreateTime, firstLoginTime.get()))
      continue

    let nextShowTime = (lastShowTime > 0 && minTimeBetweenShowsSec > 0) ? lastShowTime + minTimeBetweenShowsSec : 0
    let isReadyToShow = isTimeInRange(timeRange, time) && (nextShowTime <= 0 || nextShowTime <= time)

    if (!popup && isReadyToShow)
      popup = p

    timeToUpdate = getNextTime(timeToUpdate, timeRange.start - time)
    timeToUpdate = getNextTime(timeToUpdate, nextShowTime - time)
    timeToUpdate = getNextTime(timeToUpdate, timeRange.end - time)
  }

  popupToShow.set(popup)
  if (timeToUpdate <= 0)
    clearExtTimer(updatePopupToShow)
  else
    resetExtTimeout(timeToUpdate, updatePopupToShow)
}
popupToShow.whiteListMutatorClosure(updatePopupToShow)

updatePopupToShow()
let deferedUpdate = @(_) deferOnce(updatePopupToShow)
foreach (w in [infoPopupsCfg, isServerTimeValid, isOnlineSettingsAvailable, curCampaign,
    firstLoginTime, subsTypeId, subscriptions, platformGoods])
  w.subscribe(deferedUpdate)

function markCurPopupSeen() {
  let { id = null, timeRange = null } = popupToShow.get()
  if (id == null)
    return

  if (debugPopup.get() != null) {
    debugPopup.set(null)
    deferOnce(updatePopupToShow)
    return
  }

  let blk = get_local_custom_settings_blk()
  let savedPopup = getSavedPopup(blk?[SAVE_ID], id)
  let prevCount = getSavedShowCount(savedPopup, timeRange)
  let saveIdBlk = blk.addBlock(SAVE_ID)

  if (saveIdBlk?[id] instanceof Integer)
    saveIdBlk[id] = null

  let savedBlk = saveIdBlk.addBlock(id)

  savedBlk["lastTime"] = getServerTime()
  savedBlk["count"] = prevCount + 1

  eventbus_send("saveProfile", {})
  updatePopupToShow()
}

register_command(function() {
  serverConfigs.get()?.infoPopups.map(@(p) p.id).each(console_print) 
}, "debug.info_popups.list")

register_command(function(infoPopupId) {
  let popup = serverConfigs.get()?.infoPopups.findvalue(@(p) p.id == infoPopupId)
  if (popup == null)
    return console_print("Unknown ID") 
  debugPopup.set(popup)
  updatePopupToShow()
}, "debug.info_popups.show")

register_command(function() {
  get_local_custom_settings_blk().removeBlock(SAVE_ID)
  eventbus_send("saveProfile", {})
  updatePopupToShow()
}, "debug.info_popups.reset")

return {
  popupToShow
  markCurPopupSeen
}