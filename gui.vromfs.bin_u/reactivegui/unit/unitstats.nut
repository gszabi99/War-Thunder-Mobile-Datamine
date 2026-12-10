from "%globalsDarg/darg_library.nut" import *
from "string" import format
from "%sqstd/math.nut" import round, round_by_value, lerpClamped, abs
from "%appGlobals/unitConst.nut" import TANK, SHIP, SUBMARINE, AIR
from "%appGlobals/unitPresentation.nut" import getUnitName
from "%appGlobals/unitTags.nut" import getUnitType, getUnitTagsShop
from "%rGui/attributes/attrValues.nut" import applyAttrLevels
from "%rGui/measureUnits.nut" import getSpeedText
from "%rGui/unitDetails/unitBlkDetails.nut" import getUnitBlkDetails, modEffectByStat
from "%rGui/weaponry/loadUnitBullets.nut" import loadUnitWeaponSlots, loadUnitTorpedoSeriesDuration
from "%rGui/weaponry/weaponsVisual.nut" import getWeaponShortNameWithCount, getWeaponTypeName
from "types" import Integer, Float


const aircraftMark = "▭"
const cannonMark = "⋖"

const goodPenetrationColor = 0xFF64B140
const normalPenetrationColor = 0xFFFFD966
const badPenetrationColor = 0xFFE06666
const addedFromSlot = 0xFF65BC82

let armorProtectionPercentageColors = [
  goodPenetrationColor,
  normalPenetrationColor,
  badPenetrationColor
]

let avgShellPenetrationMmByRank = [
  [ 91, 75, 0 ],
  [ 91, 75, 0 ],
  [ 148, 114, 0 ],
]

let valueRangeShip = {
  shipCrewRating = [0.0, 10.0]
  maxSpeed = [4, 23] 
  surfaceSpeed = [4, 23] 
  periscopeSpeed = [4, 23] 
  turningTime = [10, 60]
  asmCaptureDuration = [2.2, 10]
  mainCannonDps = [0, 5000]
  auxCannonDps = [0, 5000]
  aaaDps = [0, 5000]
  rocketsDps = [0, 23000]
  torpedoDps = [0, 10000]
  mineDps = [0, 5000]
  bombDps = [0, 5000]
  allCannonsDps = [0, 10000]
}

let valueRangeTank = {
  mainWeaponCaliber = [13, 183]
  armorPower = [30, 1200]
  reloadTime = [0, 45]
  gunnerTurretRotationSpeed = [2, 120]
  maxSpeedForward = [0, 31] 
  maxSpeedBackward = [0, 31] 
  powerToWeightRatio = [0, 50]
}

let valueRangeAir = {
  maxSpeed = [66, 706] 
}

let valueRange = {
  [SHIP] = valueRangeShip,
  [SUBMARINE] = valueRangeShip,
  [TANK] = valueRangeTank,
  [AIR] = valueRangeAir,
}

let allCannons = {
  mainCannon = true
  auxCannon = true
}

let roundCaliber = @(caliber) caliber > 15 ? caliber.tointeger() : caliber 
let dpsText = @(dps) $"{(dps + 0.5).tointeger()}{loc("measureUnits/damagePerSecond")}"

function mkGetProgress(unitType, id) {
  let range = valueRange?[unitType][id]
  return range == null ? null
    : @(v) lerpClamped(range[0], range[1], 0.0, 1.0, v)
}

function mkGetProgressInv(unitType, id) {
  let range = valueRange?[unitType][id]
  return range == null ? null
    : @(v) v == 0 ? 0.0 : (1.0 - lerpClamped(range[0], range[1], 0.0, 1.0, v))
}

function getArmorPenetrationColor(unit, v) {
  let avgShellPenetration = avgShellPenetrationMmByRank?[unit.mRank - 1] ?? []
  let idxPenetration = avgShellPenetration.findindex(@(p) v > p)
    ?? (armorProtectionPercentageColors.len() - 1)
  return armorProtectionPercentageColors[idxPenetration]
}

function mkStat(id, cfg, unitType) {
  return {
    id
    secondaryId = null
    isAvailable = @(s) id in s
    isAfterWeapons = false
    getHeader = @(_, __) loc($"stats/{id}")
    getValue = @(s) s?[id]
    getProgress = mkGetProgress(unitType, id)
    getProgressColor = @(_, __) null
    getListTitle = @() null
    hasSeveralValueRows = false
    getRowListHeader = @(v) v
    getRowListValue = @(_) null
    valueToText = @(v, _) v?.tostring()
    valueToTextAttr = @(v, _) v?.tostring()
  }.__update(cfg)
}

let statsShip = {
  shipCrewAll = {
    isAvailable = @(s) "shipCrewMax" in s
    getValue = @(s) s?.shipCrewRating ?? 0.0
    valueToText = @(_, s) "shipCrewMin" not in s ? round(s.shipCrewMax).tostring()
      : $"{round(s.shipCrewMin)}-{round(s.shipCrewMax)}"
    getProgress = mkGetProgress(SHIP, "shipCrewRating")
  }

  shipCrewMax = {
    getValue = @(s) s?.shipCrewRating ?? 0.0
    valueToText = @(_, s) round(s.shipCrewMax).tostring()
    getProgress = mkGetProgress(SHIP, "shipCrewRating")
  }

  shipCrewMin = {
    valueToText = @(_, s) round(s.shipCrewMin).tostring()
    getProgress = null
  }

  maxSpeed = { valueToText = @(v, _) getSpeedText(v) }
  surfaceSpeed = { valueToText = @(v, _) getSpeedText(v) }
  periscopeSpeed = { valueToText = @(v, _) getSpeedText(v) }
  turningTime = {
    getProgress = mkGetProgressInv(SHIP, "turningTime")
    valueToText = @(v, _) "".concat(round_by_value(v, 0.1), loc("measureUnits/seconds"))
  }
  asmCaptureDuration = {
    getProgress = mkGetProgressInv(SHIP, "asmCaptureDuration")
    valueToText = @(v, _) "".concat(round_by_value(v, 0.1), loc("measureUnits/seconds"))
  }
  allCannons = {
    isAvailable = @(s) s?.weapons.findvalue(@(w) w?.wtype in allCannons) != null
    getValue = @(s) (s?.weapons ?? []).reduce(function(res, w) {
        let { wtype = "", shotFreq = 0, damage = 0, gunsCount = 1 } = w
        if (wtype in allCannons)
          res += damage * shotFreq * gunsCount
        return res
      }, 0.0)
    valueToText = @(v, _) dpsText(v)
    getProgress = mkGetProgress(SHIP, "allCannonsDps")
  }
  special = {
    isAfterWeapons = true
    isAvailable = @(_) true
    function getHeader(s, _) {
      let list = []
      let { weapons = [], supportPlane = "", ecmType = "" } = s
      if (weapons.findvalue(@(w) w?.wtype == "aaa"))
        list.append(loc("stats/aaa/short"))
      if (weapons.findvalue(@(w) w?.wtype == "mine"))
        list.append(loc("stats/mine"))
      if (weapons.findvalue(@(w) w?.wtype == "bomb"))
        list.append(loc("stats/bomb"))
      if (weapons.findvalue(@(w) w?.wtype == "rockets" && w?.antiSubRocket))
        list.append(loc("stats/asm/short"))
      if (ecmType != "")
        list.append(loc($"stats/{ecmType}/short"))
      if (weapons.findvalue(@(w) w?.isCiws))
        list.append(loc("stats/ciws/short"))
      if (supportPlane != "")
        list.append(" ".concat(aircraftMark, getUnitName(supportPlane)))
      return ", ".join(list)
    }
    getValue = @(_) null
    valueToText = @(__, _) ""
  }
  supportPlane = {
    isAfterWeapons = true
    getHeader = @(s, _) " ".concat(aircraftMark, getUnitName(s.supportPlane))
    valueToText = @(_, s) $"x{s?.supportPlaneCount ?? 1}"
  }

  ecmDuration = {
    isAfterWeapons = true
    getHeader = @(s, _) loc($"stats/{s?.ecmType ?? ""}")
    valueToText = @(v, _) "".concat(round_by_value(v, 0.1), loc("measureUnits/seconds"))
  }

  ciwsDuration = {
    isAfterWeapons = true
    getHeader = @(s, _) loc("stats/ciws", { caliber = roundCaliber(s?.ciwsCaliber ?? 0) })
    valueToText = @(v, _) "".concat(round_by_value(v, 0.1), loc("measureUnits/seconds"))
  }
}.map(@(cfg, id) mkStat(id, cfg, SHIP))

let statsTank = {
  mainWeaponCaliber = {
    getHeader = @(_, __) " ".concat(cannonMark, loc("stats/mainWeaponCaliber"))
    valueToText = @(v, _) "".concat(v, loc("measureUnits/mm"))
  }
  armorPowerFull = {
    isAvailable = @(s) "armorPower" in s
    getHeader = @(_, __) " ".concat(
      cannonMark,
      loc("stats/armorPower/full", {
        distance = "".concat("100", loc("measureUnits/meters_alt"))
      }))
    getValue = @(s) s["armorPower"]
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/mm"))
    getProgress = mkGetProgress(TANK, "armorPower")
    getProgressColor = getArmorPenetrationColor
  }
  maxSpeedForward = { valueToText = @(v, _) getSpeedText(v) }
  maxSpeedBackward = { valueToText = @(v, _) getSpeedText(v) }
  powerToWeightRatio = {
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/hp_per_ton"))
  }
  mass = {
    valueToText = @(v, _) format("%.1f %s", round_by_value(v / 1000.0, 0.1), loc("measureUnits/ton"))
  }
  crew = {
    valueToText = @(v, _) v.tostring()
  }
}.map(@(cfg, id) mkStat(id, cfg, TANK))

let statsAir = {
  pylonCount = {
    valueToText = @(v, _) v.tostring()
    isAfterWeapons = true
  }
  crew = {
    getHeader = @(__, _) loc("attrib_section/plane_crew")
    valueToText = @(_, s) (s?.gunnersCount ?? 0) != 0
      ? loc("stats/air_crew", { pilots = s?.pilotsCount ?? 0, gunners = s?.gunnersCount ?? 0 })
      : loc("stats/air_crew_pilots", { pilots = s?.pilotsCount ?? 0 })
    isAvailable = @(s) (s?.pilotsCount ?? 0) + (s?.gunnersCount ?? 0) > 0
  }
  massPerSec = {
    valueToText = @(v, _) "".concat(round_by_value(v, 0.1), loc("measureUnits/kgPerSec"))
    isAfterWeapons = true
  }
  maxSpeed = {
    valueToText = @(v, _) getSpeedText(v)
  }
  rocketfuel = {
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/minutes"))
  }
  maxSpeedAlt = {
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/meters_alt"))
  }
  maxAltitude = {
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/meters_alt"))
  }
  turnTime = {
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/seconds"))
  }
  climbSpeed = {
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/metersPerSecond_climbSpeed"))
  }
  wingLoading = {
    valueToText = @(v, _) "".concat(round(v), loc("measureUnits/kg_per_sq_meters_wing_loading"))
  }
}.map(@(cfg, id) mkStat(id, cfg, AIR))

let statsCfgShip = {
  full = [
    statsShip.shipCrewMax
    statsShip.shipCrewMin
    statsShip.surfaceSpeed
    statsShip.periscopeSpeed
    statsShip.maxSpeed
    statsShip.turningTime
    statsShip.asmCaptureDuration
    statsShip.supportPlane
    statsShip.ecmDuration
    statsShip.ciwsDuration
  ]
  short = [
    statsShip.shipCrewAll
    statsShip.maxSpeed
    statsShip.allCannons
    statsShip.special
  ]
}

let statsCfgTank = {
  full = [
    statsTank.mainWeaponCaliber
    statsTank.armorPowerFull
    statsTank.maxSpeedForward
    statsTank.maxSpeedBackward
    statsTank.powerToWeightRatio
    statsTank.mass
    statsTank.crew
  ]
  short = [
    statsTank.maxSpeedForward
  ]
}

let statsCfgAir = {
  full = [
    statsAir.pylonCount
    statsAir.crew
    statsAir.maxSpeed
    statsAir.rocketfuel
    statsAir.maxSpeedAlt
    statsAir.maxAltitude
    statsAir.turnTime
    statsAir.climbSpeed
    statsAir.wingLoading
  ]
  short = [
    statsAir.massPerSec
    statsAir.pylonCount
    statsAir.crew
    statsAir.maxSpeed
    statsAir.rocketfuel
    statsAir.turnTime
    statsAir.climbSpeed
  ]
}

let statsCfg = {
  [SHIP] = statsCfgShip,
  [TANK] = statsCfgTank,
  [AIR] = statsCfgAir
}

let mkDamageText = @(dmg, shotFreq, reloadTime = 0) reloadTime > 0 ? $"{round(dmg)}► {reloadTime}▩"
  : shotFreq <= 0 ? $"{round(dmg)}►"
  : $"{round(dmg)}► {round_by_value(1.0 / shotFreq, shotFreq > 1 ? 0.01 : 0.1)}▩"

let mkTorpedoDamageText = @(dmg, shotFreq, torpedoSeriesDuration = 0) shotFreq <= 0
  ? $"{round(dmg)}►"
  : $"{round(dmg)}► {round_by_value((1.0 / shotFreq) + torpedoSeriesDuration , shotFreq > 1 ? 0.01
    : 0.1)}▩"

let mkGunStat = @(id) mkStat(id, {
  isAvailable = @(_) true
  getHeader = @(s, _) loc($"stats/{id}", { caliber = roundCaliber(s?.caliber ?? 0) })
  getValue = @(s) (s?.damage ?? 0) * (s?.shotFreq ?? 0) * (s?.gunsCount ?? 1)
  valueToText = @(_, s) mkDamageText((s?.damage ?? 0) * (s?.gunsCount ?? 1), s?.shotFreq ?? 0)
  getProgress = mkGetProgress(SHIP, $"{id}Dps")
}, SHIP)

let mkWeapStat = @(id, override = {}) mkStat(id, {
  isAvailable = @(_) true
  getHeader = @(s, _) loc($"stats/{id}", { caliber = roundCaliber(s?.caliber ?? 0) })
  getValue = @(s) (s?.damage ?? 0) * (s?.shotFreq ?? 0)
  valueToText = @(_, s) mkDamageText(s?.damage ?? 0, s?.shotFreq ?? 0)
  getProgress = mkGetProgress(SHIP, $"{id}Dps")
}.__update(override), SHIP)

let calcSalvoRocketDamage = @(s) (s?.damage ?? 0) * (
  (s?.reloadTime ?? 0) > 0 ? ((s?.rocketsSalvo ?? 1) / s.reloadTime) : ((s?.gunsCount ?? 1) * (s?.shotFreq ?? 0))
)

function valueWithDiff(modifiedValue, value, text, roundBy = 1) {
  let roundedValue = round_by_value(value, roundBy)
  let roundedModified = round_by_value(modifiedValue, roundBy)
  let diff = round_by_value(roundedValue - roundedModified, roundBy)
  let sign = diff > 0 ? "-" : "+"
  return diff == 0 ? " ".concat(roundedValue, text)
    : " ".concat(roundedValue, colorize(addedFromSlot, $"{sign} {abs(diff)}"), text)
}

let weaponsCfgShip = {
  full = [
    mkGunStat("mainCannon")
    mkGunStat("auxCannon")
    mkGunStat("aaa")
    mkWeapStat("rockets", {
      getValue = @(s) s?.damage ?? 0,
      valueToText = @(_, s) mkDamageText(s?.damage ?? 0, s?.shotFreq ?? 0, s?.reloadTime ?? 0)
      getHeader = @(s, _) loc($"stats/{s?.antiSubRocket ? "asm" : "rockets"}", { caliber = roundCaliber(s?.caliber ?? 0) })
    })
    mkWeapStat("torpedo", {
      valueToText = @(_, s) mkTorpedoDamageText(s?.damage ?? 0, s?.shotFreq ?? 0, s?.torpedoSeriesDuration ?? 0)
    })
    mkWeapStat("mine")
    mkWeapStat("bomb")
  ]
  short = [
    mkWeapStat("rockets", {
      valueToText = @(_, s) dpsText(calcSalvoRocketDamage(s))
      getHeader = @(s, _) loc($"stats/{s?.antiSubRocket ? "asm" : "rockets"}", { caliber = roundCaliber(s?.caliber ?? 0) })
    })
    mkWeapStat("torpedo", { valueToText = @(_, s) dpsText((s?.damage ?? 0) * (s?.shotFreq ?? 0)) })
  ]
}

let weaponsCfgTank = {
  full = [
    mkStat("armorPower", {
      getHeader = @(_, __) " ".concat(cannonMark, loc("stats/armorPower"))
      valueToText = @(v, _) "".concat(round(v), loc("measureUnits/mm"))
      valueToTextWithDiff = @(modifiedValue, value) valueWithDiff(modifiedValue, value, loc("measureUnits/mm"))
      isAvailable = @(_) true
    }, TANK)
    mkStat("reloadTime", {
      valueToText = @(v, _) "".concat(round_by_value(v, 0.01), loc("measureUnits/seconds"))
      valueToTextWithDiff = @(modifiedValue, value) valueWithDiff(modifiedValue, value, loc("measureUnits/seconds"), 0.01)
      getProgress = mkGetProgressInv(TANK, "reloadTime")
      isAvailable = @(_) true
    }, TANK)
    mkStat("gunnerTurretRotationSpeed", {
      valueToText = @(v, _) "".concat(round(v), loc("measureUnits/deg_per_sec"))
      valueToTextWithDiff = @(modifiedValue, value) valueWithDiff(modifiedValue, value, loc("measureUnits/deg_per_sec"))
      isAvailable = @(_) true
    }, TANK)
  ]
  short = [
    mkStat("armorPower", {
      getHeader = @(_, __) " ".concat(cannonMark, loc("stats/armorPower"))
      valueToText = @(v, _) "".concat(round(v), loc("measureUnits/mm"))
      isAvailable = @(_) true
    }, TANK)
  ]
}

function findWeapon(weaponSlots, wId, isFullName = true) {
  if (isFullName)
    foreach (weaponSlot in weaponSlots)
      foreach (preset in weaponSlot?.wPresets ?? {})
        foreach (weap in preset?.weapons ?? [])
          if (weap.weaponId == wId)
            return weap
  foreach (weaponSlot in weaponSlots)
    foreach (weap in weaponSlot?.wPresets.default_common.weapons ?? {})
      if (weap.weaponId == wId)
        return weap
  return null
}

function getTotalWeaponAmountByCaliberAndType(weaponSlots, caliber, weaponType) {
  local total = 0
  foreach (weaponSlot in weaponSlots)
    foreach (weap in weaponSlot?.wPresets.default_common.weapons ?? {})
      if (weap.bulletSets.len() > 0 && weap.bulletSets[weap.bulletSets.keys()[0]].caliber == caliber && weap.trigger == weaponType)
        total += weap.guns
  return total
}

function getAirGunName(s, u, isFullName = true) {
  let weapon = findWeapon(loadUnitWeaponSlots(u.name), s.wId, isFullName)
  if (weapon == null || weapon.bulletSets.len() == 0)
    return ""
  let bSet = weapon.bulletSets[weapon.bulletSets.keys()[0]]
  let totalWeapByCaliberAndType = getTotalWeaponAmountByCaliberAndType(loadUnitWeaponSlots(u.name), bSet.caliber, s.type)
  const withAnyCount = true
  return isFullName ? getWeaponShortNameWithCount(weapon, bSet, withAnyCount, "weapons/counter/right/short")
    : $"{format(loc("caliber/mm"), bSet.caliber)} {format(loc("weapons/counter/right/short"), totalWeapByCaliberAndType)}"
}

let mkAirMainWeapon = @(id) mkStat(id, {
  id = "mainWeapon"
  secondaryId = id
  getHeader = @(s, u) getAirGunName(s, u, false)
  hasSeveralValueRows = true
  getRowListValue = @(v) v
  getRowListHeader = @(_) loc("weapons_types/enum/frontal")
  isAvailable = @(_) true
}, AIR)

let mkAirTurretWeapon = @(id) mkStat(id, {
  id = "turretWeapon"
  secondaryId = id
  getHeader = @(s, u) getAirGunName(s, u, false)
  hasSeveralValueRows = true
  getRowListValue = @(v) v
  getRowListHeader = @(_) loc("weapons_types/enum/turrets")
  isAvailable = @(_) true
}, AIR)

let mkAirSecondaryWeapon = @(id) mkStat(id, {
  id = "secondaryWeapon"
  posOffset = 1 
  secondaryId = id
  getHeader = @(_, __) getWeaponTypeName(id)
  hasSeveralValueRows = true
  getRowListHeader = @(_) loc("weapons_types/enum/secondary")
  getRowListValue = @(v) v
  isAvailable = @(_) true
}, AIR)

const fullGunWeaponId = "fullGunWeapon"
let mkAirFullGunWeapon = @(id) mkStat(id, {
  id = fullGunWeaponId
  secondaryId = id
  getHeader = @(s, u) $"{getAirGunName(s, u)}: {s.ammoCount}, {round_by_value(s.shotFreq, 0.1)}"
  getListTitle = @() loc("weapons_types/enum/weapons")
  isAvailable = @(_) true
}, AIR)

let weaponsCfgAir = {
  full = [
    mkAirFullGunWeapon("cannon")
    mkAirFullGunWeapon("machine gun")
    mkAirFullGunWeapon("gunner")
    mkAirSecondaryWeapon("bombs")
    mkAirSecondaryWeapon("rockets")
    mkAirSecondaryWeapon("torpedoes")
    mkAirSecondaryWeapon("additional gun")
  ]
  short = [
    mkAirMainWeapon("cannon")
    mkAirMainWeapon("machine gun")
    mkAirTurretWeapon("gunner")
    mkAirSecondaryWeapon("bombs")
    mkAirSecondaryWeapon("rockets")
    mkAirSecondaryWeapon("torpedoes")
    mkAirSecondaryWeapon("additional gun")
  ]
}

let weaponsCfg = {
  [SHIP] = weaponsCfgShip,
  [SUBMARINE] = weaponsCfgShip,
  [TANK] = weaponsCfgTank,
  [AIR] = weaponsCfgAir
}

let mkTitleId = @(id) $"{id}:title"
let isMultiline = @(uid) uid == mkTitleId(fullGunWeaponId)

function mkTitle(uid, header, value = "") {
  if (header == null || header == "")
    return null
  return {
    uid
    header
    value
    progress = null
    progressColor = null
    isMultiline = isMultiline(uid)
  }
}

function mkUnitStat(unit, stat, shopCfg, uid, statsWithAttr = {}) {
  if (!stat.isAvailable(shopCfg))
    return null
  let header = stat.getHeader(shopCfg, unit)
  if (header == "")
    return null
  local modifiedValue = stat.getValue(shopCfg)
  local valueWithAttr = stat.getValue(statsWithAttr)
  return {
    uid 
    header
    value = valueWithAttr == null || !stat?.valueToTextWithDiff || valueWithAttr == modifiedValue
      ? stat.valueToText(modifiedValue, shopCfg)
      : stat.valueToTextWithDiff(modifiedValue, valueWithAttr)
    valueAttr = stat.valueToTextAttr(modifiedValue, valueWithAttr)
    progress = stat.getProgress?(modifiedValue)
    progressAttr = valueWithAttr == null ? null : stat.getProgress?(valueWithAttr)
    progressColor = stat.getProgressColor(unit, modifiedValue)
    isMultiline = fullGunWeaponId == stat?.id
  }
}

function mutateUnitStats(unitStats, weaponsIdx, unitStat) {
  if (weaponsIdx != null)
    unitStats.insert(weaponsIdx, unitStat)
  else
    unitStats.append(unitStat)
}

let sortedUnitTypesByWeapDmg = [TANK, AIR].reduce(@(res, t) res.$rawset(t, true), {})
let isWeaponById = @(stat, weaponKey) weaponKey.contains(stat?.secondaryId, 0) || weaponKey.contains(stat.id, 0)

let getWeapByTypeFromSlots = @(slots) slots
  .reduce(function(res, slot) {
      foreach(preset in slot.wPresets)
        foreach(weapon in preset.weapons) {
          let { trigger, weaponId, guns, totalBullets, shotFreq } = weapon
          if (trigger not in res)
            res[trigger] <- []
          let idx = res[trigger].findindex(@(w) w.wId == weaponId)
          if (idx != null) {
            let cfg = res[trigger][idx]
            cfg.gunsCount += guns
            cfg.ammoCount += totalBullets
          }
          else
            res[trigger].append({
              type = trigger
              wId = weaponId
              ammoCount = totalBullets
              gunsCount = guns
              shotFreq
            })
        }
      return res
    },
    {})


function getWeaponList(unit, stat, weapByType, shopCfg) {
  if (unit.unitType == TANK)
    return [weapByType?[shopCfg?.mainWeaponType ?? "mainCannon"]]

  return stat.getListTitle()
    ? (weapByType?.filter(@(_, k) isWeaponById(stat, k)) ?? [])
    : [weapByType?[stat.id]]
}

let getWeaponStat = @(unit, stat, wCfg, list, weapListIdx, i)
  mkUnitStat(unit, stat, wCfg, $"{stat.id}{list.len() == 1 ? i : $"{weapListIdx}{i}"}", wCfg?.baseWCfg ?? {})

function addMultiRowStatTitle(unitStats, unit, stat, weapStatsList, weapByType, weaponsIdx) {
  let headers = {}

  foreach (aggregateStat in weapStatsList.filter(@(v) v.id == stat.id)) {
    let list = weapByType?.filter(@(_, k) isWeaponById(aggregateStat, k)) ?? []
    if (list.filter(@(v) v != null).len() == 0)
      continue

    foreach (weap in list)
      foreach (wCfg in weap) {
        if (!aggregateStat.isAvailable(wCfg))
          return weaponsIdx

        let header = aggregateStat.getHeader(wCfg, unit)
        if (header != null)
          headers[header] <- true
      }
  }

  if (headers.len() == 0)
    return weaponsIdx

  let title = " ".join(headers.keys())
  let { posOffset = null } = stat
  let pos = weaponsIdx == null ? null
    : posOffset != null ? weaponsIdx + posOffset
    : weaponsIdx++

  mutateUnitStats(unitStats, pos, mkTitle(stat.id, stat.getRowListHeader(title), stat.getRowListValue(title)))

  return weaponsIdx
}

function appendWeaponStats(unitStats, unit, stat, list, weaponsIdx, existingListStats) {
  let listTitle = stat.getListTitle()
  if (listTitle && !existingListStats?[stat.id]) {
    existingListStats[stat.id] <- true
    mutateUnitStats(unitStats, weaponsIdx != null ? weaponsIdx++ : null,
      mkTitle(mkTitleId(stat.id), listTitle))
  }

  foreach (weapListIdx, weap in list) {
    if (!sortedUnitTypesByWeapDmg?[unit.unitType])
      weap.sort(@(a, b) b.damage <=> a.damage)

    foreach (i, wCfg in weap)
      mutateUnitStats(unitStats, weaponsIdx != null ? weaponsIdx++ : null,
        getWeaponStat(unit, stat, wCfg, list, weapListIdx, i))
  }

  return weaponsIdx
}

function getUnitStats(unit, shopCfg, statsWithAttr, statsList, weapStatsList) {
  if (shopCfg == null || statsWithAttr == null)
    return []

  let unitStats = statsList.map(@(stat) mkUnitStat(unit, stat, shopCfg, stat.id, statsWithAttr))

  let weaponSlots = loadUnitWeaponSlots(unit.name)
  let torpedoSeriesDuration = loadUnitTorpedoSeriesDuration(unit.name)
  let weapByType = weaponSlots.len() == 0
    ? (shopCfg?.weapons ?? {}).reduce(function(res, wCfg, wId) {
        let wtype = wCfg?.wtype ?? wCfg?.type ?? "null"
        res[wtype] <- (res?[wtype] ?? []).append(wCfg.__update({ wId, baseWCfg = shopCfg?.baseStats.weapons[wId] }))
        return res
      }, {})
    : getWeapByTypeFromSlots(weaponSlots)

  if (torpedoSeriesDuration > 0)
    foreach (wCfg in weapByType?["torpedo"] ?? [])
      wCfg.torpedoSeriesDuration <- torpedoSeriesDuration

  local weaponsIdx = statsList.findindex(@(stat) stat.isAfterWeapons)
  let existingListStats = {}
  let existingRowLists = {}

  foreach (stat in weapStatsList) {
    if (stat.hasSeveralValueRows && !existingRowLists?[stat.id]) {
      existingRowLists[stat.id] <- true
      weaponsIdx = addMultiRowStatTitle(unitStats, unit, stat, weapStatsList, weapByType, weaponsIdx)
      continue
    }

    let list = getWeaponList(unit, stat, weapByType, shopCfg)
    if (list.filter(@(v) v != null).len() == 0)
      continue

    weaponsIdx = appendWeaponStats(unitStats, unit, stat, list, weaponsIdx, existingListStats)
  }

  return unitStats.filter(@(v) v != null)
}

function applyModEffects(shopCfg, unit, modsPreset, statsList) {
  if (shopCfg == null || statsList.findvalue(@(s) s.id in modEffectByStat && s.isAvailable(shopCfg)) == null)
    return shopCfg

  let { name, mods = null, isPremium = false, isUpgraded = false } = unit
  let { modEffects } = getUnitBlkDetails(name)
  let usePresetMods = mods == null && (isPremium || isUpgraded)
  let changes = {}
  foreach (stat, effectId in modEffectByStat) {
    let baseValue = shopCfg?[stat]
    let effects = modEffects?[effectId]
    if (baseValue == null || effects == null)
      continue
    let change = effects.reduce(function(sum, effect) {
      let { modId, whenEnabled, whenDisabled } = effect
      let isEnabled = modId in modsPreset && (usePresetMods || mods?[modId] == true)
      return sum + (isEnabled ? whenEnabled : whenDisabled)
    }, 0.0)
    if (change != 0)
      changes[stat] <- baseValue + change
  }
  return changes.len() == 0 ? shopCfg : { ...shopCfg, ...changes }
}

function mkUnitStats(unit, attrLevels, attrPreset, cfgKey, modsPreset) {
  let { unitType, name, mods = null } = unit
  let statsList = statsCfg?[unitType][cfgKey] ?? const []
  let shopWithMods = applyModEffects(getUnitTagsShop(name), unit, modsPreset, statsList)
  let stats = applyAttrLevels(unitType, shopWithMods, attrLevels, attrPreset, mods, name)
  return getUnitStats(unit,
    stats,
    stats?.baseStats ?? shopWithMods,
    statsList,
    weaponsCfg?[unitType][cfgKey] ?? [])
}

let mkUnitStatsCompFull = @(unit, attrLevels, attrPreset, mods)
  mkUnitStats(unit, attrLevels, attrPreset, "full", mods)
let mkUnitStatsCompShort = @(unit, attrLevels, attrPreset, mods)
  mkUnitStats(unit, attrLevels, attrPreset, "short", mods)

function appendStatValue(res, stat, shopCfg) {
  if (!stat.isAvailable(shopCfg))
    return null
  let value = stat.getValue(shopCfg)
  if (!(value instanceof Integer) && !(value instanceof Float))
    return null
  res[stat.id] <- (res?[stat.id] ?? []).append(value)
  return value
}

let mkRange = @(values) [
  values.reduce(@(a, b) min(a, b))
  values.reduce(@(a, b) max(a, b))
]

function gatherUnitStatsLimits(unitsList) {
  let values = {}
  foreach (unitName in unitsList) {
    let unitType = getUnitType(unitName)
    let shopCfg = getUnitTagsShop(unitName)
    statsCfg?[unitType].full.each(@(stat) appendStatValue(values, stat, shopCfg))

    let weapByType = (shopCfg?.weapons ?? {}).reduce(function(res, wCfg) {
      let wtype = wCfg?.wtype ?? wCfg?.type ?? "null"
      res[wtype] <- (res?[wtype] ?? []).append(wCfg)
      return res
    }, {})
    local allCannonsDps = 0.0
    foreach (stat in (weaponsCfg?[unitType].full ?? []))
      weapByType?[stat.id].each(function(wCfg) {
        let v = appendStatValue(values, stat, wCfg)
        if (v != null && stat.id in allCannons)
          allCannonsDps += v
      })
    values.allCannons <- (values?.allCannons ?? []).append(allCannonsDps)
  }

  return values.map(mkRange)
}

return {
  mkUnitStatsCompFull
  mkUnitStatsCompShort
  gatherUnitStatsLimits
  armorProtectionPercentageColors
  avgShellPenetrationMmByRank
  addedFromSlot
}
