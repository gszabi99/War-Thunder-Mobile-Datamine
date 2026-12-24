from "dagor.workcycle" import deferOnce
from "eventbus" import eventbus_subscribe
from "unitCalculcation" import calculate_mod_or_weapon_effect
from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/currenciesState.nut" import WP
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/pServer/bqClient.nut" import sendNewbieBqEvent
from "%appGlobals/pServer/campaign.nut" import campConfigs
from "%appGlobals/pServer/pServerApi.nut" import enable_unit_mod
from "%appGlobals/pServer/pServerMath.nut" import roundPrice
from "%appGlobals/pServer/profile.nut" import campMyUnits, campUnitsCfg
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%rGui/bullets/bulletsConst.nut" import BULLETS_PRIM_SLOTS
from "%rGui/unit/hangarUnit.nut" import hangarUnit
from "%rGui/unitDetails/unitDetailsState.nut" import baseUnit, isUnitModAttached
from "%rGui/unitMods/unitModsConst.nut" import iconsCfg
from "%rGui/unitMods/unseenBullets.nut" import getUnseenUnitBulletsNonUpdatable, markShellsSeen
from "%rGui/unitMods/unseenMods.nut" import unseenCampUnitMods, markUnitModsSeen


require("%rGui/onlyAfterLogin.nut")


const MOD_NOT_AVAILABLE = -1
const WEAPONRY_EFFECT_RESULT_EVENT = "unitModsWeaponryEffectResult"
let slotModKey = @[pure, nodiscard](idx) $"unit_mods_slot_mod_{idx}"

let isUnitModsOpen = mkWatched(persist, "isUnitModsOpen", false)
let curModCategoryId = mkWatched(persist, "curModCategoryId", null)
let curModId = mkWatched(persist, "curModId", null)
let curBulletId = mkWatched(persist, "curBulletId", null)
let curBulletCategoryId = mkWatched(persist, "curBulletCategoryId", null)

let unit = Computed(@() !isUnitModsOpen.get() ? null
  : (baseUnit.get() ?? campMyUnits.get()?[hangarUnit.get()?.name] ?? campUnitsCfg.get()?[hangarUnit.get()?.name]))
let isOwn = Computed(@() unit.get()?.name in campMyUnits.get()
  && campMyUnits.get()[unit.get().name].isUpgraded == unit.get().isUpgraded)
let unitName = Computed(@() unit.get()?.name)
let unitMods = Computed(@() unit.get()?.mods)

let mkMods = @(u) Computed(function() {
  let preset = campConfigs.get()?.unitModPresets[u.get()?.modPreset] ?? {}
  let ovrReqLevels = campConfigs.get()?.modOvrReqLevels[u.get()?.name]
  return ovrReqLevels == null
    ? preset.map(@(mod, name) mod.__merge({ name }))
    : preset
        .map(@(mod, name) mod.__merge({ name, reqLevel = ovrReqLevels?[name] ?? mod.reqLevel }))
        .filter(@(mod) mod.reqLevel != MOD_NOT_AVAILABLE)
})

let mods = mkMods(unit)
let modsByCategory = Computed(function() {
  let result = {}
  foreach(modName, mod in mods.get()) {
    if (mod?.isHidden)
      continue
    if (mod.group not in result)
      result[mod.group] <- {}
    result[mod.group][modName] <- mod
  }
  return result
})

let modsSort = @[pure, nodiscard](a, b) a.reqLevel <=> b.reqLevel || a.name <=> b.name

let modsCategories = Computed(@() modsByCategory.get().keys().sort(@(a, b) a <=> b) ?? [])
let modsSorted = Computed(@() modsByCategory.get()?[curModCategoryId.get()]?.values().sort(modsSort) ?? [])
let curMod = Computed(@() mods.get()?[curModId.get()])
let isCurModPurchased = Computed(@() unitMods.get()?[curModId.get()] != null)
let isCurModEnabled = Computed(@() unitMods.get()?[curModId.get()] == true)
let isCurModLocked = Computed(@() !isCurModPurchased.get() && (curMod.get()?.reqLevel ?? 0) > (unit.get()?.level ?? 0))

let cachedEffects = Watched({})
let pendingWeaponryEffects = {}

let curWeaponryEffects = Computed(@() isUnitModAttached.get() ? cachedEffects.get()?[curMod.get()?.name] : null)

function resetWeaponryEffects() {
  pendingWeaponryEffects.clear()
  cachedEffects.set({})
}

function updateWeaponryEffects() {
  let uName = unitName.get()
  let modName = curMod.get()?.name
  if (!isUnitModAttached.get() || uName == null || modName == null || modName in cachedEffects.get()
      || pendingWeaponryEffects.findvalue(@(name) name == modName) != null)
    return

  let reqId = calculate_mod_or_weapon_effect(uName, modName, true, WEAPONRY_EFFECT_RESULT_EVENT)
  if (reqId != 0)
    pendingWeaponryEffects[reqId] <- modName
}

eventbus_subscribe(WEAPONRY_EFFECT_RESULT_EVENT, function onWeaponryEffectResult(res) {
  let modName = pendingWeaponryEffects.$rawdelete(res.reqId)
  let result = res?.result
  if (modName == null || result == null)
    return

  let effects = result?.arcade ?? const {}
  cachedEffects.mutate(@(cache) cache[modName] <- effects)
})

isLoggedIn.subscribe(@(_) resetWeaponryEffects())

function onWeaponryEffectsChanged(_) {
  resetWeaponryEffects()
  deferOnce(updateWeaponryEffects)
}
unitName.subscribe(onWeaponryEffectsChanged)
unitMods.subscribe(onWeaponryEffectsChanged)
curMod.subscribe(@(_) deferOnce(updateWeaponryEffects))

function setUnitModAttached(isAttached) {
  isUnitModAttached.set(isAttached)
  if (isAttached)
    deferOnce(updateWeaponryEffects)
}

let iconCfg = Computed(@() iconsCfg?[unit.get()?.unitType] ?? iconsCfg.tank)

let unseenModsByCategory = Computed(function() {
  let res = {}
  let unseen = unseenCampUnitMods.get()?[unitName.get()]
  if (unseen == null || !isUnitModsOpen.get())
    return res
  foreach (cat, modsInCat in modsByCategory.get())
    foreach (mod in modsInCat)
      if (mod.name in unseen)
        getSubTable(res, cat)[mod.name] <- true
  return res
})

let mkUnitModCostCfg = @(unitW) Computed(function() {
  let { costWp = 0, modCostPart = 0.0, campaign = "", rank = 0, modCostPreset = "" } = unitW.get()
  local fullModsCost = 0
  local costWeights = serverConfigs.get()?.unitModWpCostWeights[modCostPreset] ?? []
  if (modCostPart > 0) {
    let cost = costWp > 0 ? costWp : (serverConfigs.get()?.unitsAvgCostWp[campaign][rank] ?? 0)
    fullModsCost = modCostPart.tofloat() * cost
  }
  return { fullModsCost, costWeights }
})

let curUnitModCostCfg = mkUnitModCostCfg(unit)

function getModCost(mod, unitModsCostCfg) {
  let { fullModsCost, costWeights } = unitModsCostCfg
  let costWpWeight = mod?.costWpWeight  
    ?? costWeights?[(mod?.reqLevel ?? 0) - 1]
    ?? 0.0
  return {
    price = roundPrice(costWpWeight * fullModsCost)
    currencyId = WP
  }
}

function hasEnoughCurrencies(mod, unitModsCostCfg, allBalance) {
  let { price, currencyId } = getModCost(mod, unitModsCostCfg)
  return price <= (allBalance?[currencyId] ?? 0)
}

let mkCurUnitModCostComp = @(mod) Computed(@() getModCost(mod, curUnitModCostCfg.get()))

let enableCurUnitMod = @() enable_unit_mod(unitName.get(), curModId.get(), true)
let disableCurUnitMod = @() enable_unit_mod(unitName.get(), curModId.get(), false)

function changeModTabWithUnseenTrigger(id) {
  if (unitName.get() != null && curModCategoryId.get() in unseenModsByCategory.get())
    markUnitModsSeen(unitName.get(), unseenModsByCategory.get()?[curModCategoryId.get()].keys())
  curModCategoryId.set(id)
}

function changeBulletTabWithUnseenTrigger(id) {
  let prevId = curBulletCategoryId.get()
  if (id == null || (id < BULLETS_PRIM_SLOTS) != (prevId < BULLETS_PRIM_SLOTS)) {
    let uName = unitName.get()
    let { primary, secondary } = getUnseenUnitBulletsNonUpdatable(uName)
    let unseenBullets = prevId < BULLETS_PRIM_SLOTS ? primary : secondary
    if (unseenBullets.len() > 0)
      markShellsSeen(uName, unseenBullets.keys())
  }
  curBulletCategoryId.set(id)
}

let onModTabChange = @(id) changeModTabWithUnseenTrigger(id)

function openUnitModsWnd() {
  isUnitModsOpen.set(true)
}

function closeUnitModsWnd() {
  changeModTabWithUnseenTrigger(null)
  changeBulletTabWithUnseenTrigger(null)
  isUnitModsOpen.set(false)
}

curModCategoryId.subscribe(function(v) {
  if (v == null)
    return
  curBulletId.set(null)
  changeBulletTabWithUnseenTrigger(null)
  let sortedMods = modsSorted.get()
  let ownedMods = unitMods.get()
  let selectedMod = sortedMods.findvalue(@(m) ownedMods?[m.name] == true)
    ?? sortedMods.findvalue(@(m) ownedMods?[m.name] == false)
    ?? (isOwn.get() ? null : sortedMods.findvalue(@(m) m?.isDefault == true))
  curModId.set(selectedMod?.name)
})

isUnitModsOpen.subscribe(@(v) sendNewbieBqEvent(v ? "openUnitModificationsWnd" : "closeUnitModificationsWnd"))

return {
  openUnitModsWnd
  closeUnitModsWnd
  isUnitModsOpen
  isUnitModAttached
  setUnitModAttached
  slotModKey

  curModCategoryId
  curMod
  curModId
  curBulletCategoryId
  curBulletId
  isCurModPurchased
  isCurModEnabled
  isCurModLocked
  curWeaponryEffects

  mods
  modsSort
  modsSorted
  mkMods
  modsCategories
  modsByCategory
  unit
  unitName
  unitMods
  isOwn
  curUnitModCostCfg

  enableCurUnitMod
  disableCurUnitMod

  mkUnitModCostCfg
  getModCost
  mkCurUnitModCostComp

  changeBulletTabWithUnseenTrigger
  changeModTabWithUnseenTrigger
  unseenModsByCategory
  onModTabChange
  hasEnoughCurrencies

  iconCfg
}
