from "%globalsDarg/darg_library.nut" import *
from "blkGetters" import get_modifications_blk
from "console" import register_command
from "vehicleModel" import getUnitFileName
from "%sqstd/datablock.nut" import blkOptFromPath, eachBlock


let detailsCache = persist("unitBlkDetailsCache", @() {})
const modEffectByStat = { mass = "changeMass" }

let sumEffect = @(effects, effectId) effects?.getAllByName(effectId).reduce(@(sum, v) sum + v, 0.0) ?? 0.0

function readUnitModEffects(modifications) {
  if (modifications == null)
    return const {}

  let defaultMods = get_modifications_blk()?.modifications
  let changes = {}
  eachBlock(modifications, function(mod, modId) {
    let defaults = defaultMods?[modId]
    let effects = mod?.effects ?? defaults?.effects
    let localDisableEffects = mod?.disableModEffects
    let disableEffects = localDisableEffects == null || localDisableEffects.isEmpty()
      ? defaults?.disableModEffects : localDisableEffects
    let isInverted = mod?.invertEnableLogic ?? defaults?.invertEnableLogic ?? false
    foreach (effectId in modEffectByStat) {
      let change = sumEffect(effects, effectId)
      let disableChange = sumEffect(disableEffects, effectId)
      if (change != 0 || disableChange != 0)
        getSubArray(changes, effectId).append({
          modId
          whenEnabled = isInverted ? disableChange : change
          whenDisabled = isInverted ? change : disableChange
        })
    }
  })
  return freeze(changes)
}

function loadUnitBlkDetails(unitName) {
  let unitBlk = blkOptFromPath(getUnitFileName(unitName))
  let { modifications = null, ForceFiniteFuel0 = false, ForceFiniteFuel1 = false, ForceFiniteFuel2 = false,
    hudBoosterFuelTimer = false
  } = unitBlk
  return {
    hasShipSmokeScreen = "ship_smoke_screen_system_mod" in modifications
    hasFuel = ForceFiniteFuel0 || ForceFiniteFuel1 || ForceFiniteFuel2
    hasBoosterFuelTimer = hudBoosterFuelTimer
    modEffects = readUnitModEffects(modifications)
  }
}

function getUnitBlkDetails(unitName) {
  if (unitName not in detailsCache)
    detailsCache[unitName] <- loadUnitBlkDetails(unitName)
  return detailsCache[unitName]
}

register_command(@(unitName) log($"Unit {unitName} blk details: ", getUnitBlkDetails(unitName)),
  "debug.get_unit_blk_details")

return {
  getUnitBlkDetails
  modEffectByStat
}
