from "%globalsDarg/darg_library.nut" import *
from "camera_control" import FlightCameraType, getCameraViewType
from "console" import register_command
from "dagor.random" import rnd_int
from "eventbus" import eventbus_subscribe
from "hudAircraftStates" import use_mgun_as_cannon_by_trigger
from "mission" import get_mission_time
from "%globalScripts/sharedEnums.nut" import AirThrottleMode, AirParamsMain, AirParamsTertiary
from "%globalsDarg/interop.nut" import registerInteropFunc
from "%rGui/hudState.nut" import isUnitAlive, isUnitDelayed, playerUnitName
import "%rGui/interopGen.nut" as interopGen
from "%rGui/unitDetails/unitBlkDetails.nut" import getUnitBlkDetails


let { CANNON_1, MACHINE_GUNS_1, ROCKET, AAM, BOMBS, TORPEDO, CANNON_ADDITIONAL, FLARES } = AirParamsMain
let debugDebuff = mkWatched(persist, "debugDebuff", 0)
let { TURRET } = FlightCameraType

use_mgun_as_cannon_by_trigger(true)
const NUM_TURRETS_MAX = 10

let MainMask         = Watched(0)
let TertiaryMask     = Watched(0)
let Trt0             = Watched(0)
let TrtMode0         = Watched(0)
let Cannon0          = Watched({ count = 0, time = -1, endTime = -1 })
let MGun0            = Watched({ count = 0, time = -1, endTime = -1 }) 
let AddGun           = Watched({ count = 0, time = -1, endTime = -1 }) 

let BombsState       = Watched({ count = 0, time = -1, endTime = 1 }) 
let RocketsState     = Watched({ count = 0, time = -1, endTime = 1 }) 
let AamState         = Watched({ count = 0, time = -1, endTime = 1 }) 
let TorpedoesState   = Watched({ count = 0, time = -1, endTime = 1 }) 
let FlaresState      = Watched({ count = 0, time = -1, endTime = -1, mode = 0 }) 
let cannonsOverheat  = Watched(0)
let mgunsOverheat    = Watched(0)
let addgunsOverheat  = Watched(0)
let TurretsVisible = Watched(array(NUM_TURRETS_MAX, false))
let TurretsReloading = Watched(array(NUM_TURRETS_MAX, false))
let TurretsEmpty = Watched(array(NUM_TURRETS_MAX, false))
let activeCameraView = Watched(null)
let isActiveTurretCamera = Computed(@() activeCameraView.get() == TURRET)
let DmStateMask    = Watched(0)
let isTorpedoReady = Watched(false)

let airState = {
  TrtMode0
  Trt0
  IsTrtWep0 = Computed(@() TrtMode0.get() == AirThrottleMode.AIRCRAFT_WEP)
  MainMask
  TertiaryMask
  Cannon0
  MGun0
  AddGun
  hasCanon0  = Computed(@() (MainMask.get() & (1 << CANNON_1)) != 0)
  hasMGun0   = Computed(@() (MainMask.get() & (1 << MACHINE_GUNS_1)) != 0)
  hasAddGun  = Computed(@() (MainMask.get() & (1 << CANNON_ADDITIONAL)) != 0)
  isActiveTurretCamera
  cannonsOverheat
  mgunsOverheat
  addgunsOverheat

  TurretsVisible
  TurretsReloading
  TurretsEmpty

  BombsState
  RocketsState
  AamState
  TorpedoesState

  Fuel = 0
  FuelState = 0
  HasExternalFuel = false
  ExternalFuel = 0

  hasBombs = Computed(@() (MainMask.get() & (1 << BOMBS)) != 0)
  hasRockets = Computed(@() (MainMask.get() & (1 << ROCKET)) != 0)
  hasAam = Computed(@() (MainMask.get() & (1 << AAM)) != 0)
  hasTorpedos = Computed(@() (MainMask.get() & (1 << TORPEDO)) != 0)
  hasFlare = Computed(@() (MainMask.get() & (1 << FLARES)) != 0)

  DistanceToGround = 0
  Spd = 0
  IsSpdCritical = false

  TargetLockTime = 0
  DmStateMask
  isTorpedoReady

  HasBooster = false
  IsBoosterActive = false

  FlaresState
  IsPeriodicFlaresEnabled = false
}.map(@(v, k) v instanceof Watched ? v : mkWatched(persist, k, v))

interopGen({
  stateTable = airState
  prefix = "air"
  postfix = "Update"
})

let planeState = {
  IsOnGround = Watched(false)
  wheelBrake = Watched(false)
}

interopGen({
  stateTable = planeState
  prefix = "plane"
  postfix = "Update"
})

registerInteropFunc("updateCannonsArray", function(tb) {
  let { index, count, time, endTime } = tb
  if (index != 0)
    return
  let p = Cannon0.get()
  if (p.count != count || p.time != time || p.endTime != endTime)
    Cannon0.set(tb)
})

registerInteropFunc("updateGunsOverheat", function(cannons_overheat, mguns_overheat, addguns_overheat) {
  if (cannonsOverheat.get() != cannons_overheat)
    cannonsOverheat.set(cannons_overheat)
  if (mgunsOverheat.get() != mguns_overheat)
    mgunsOverheat.set(mguns_overheat)
  if (addgunsOverheat.get() != addguns_overheat)
    addgunsOverheat.set(addguns_overheat)
})

registerInteropFunc("updateMachineGunsArray", function(tb) {
  let { index, count, time, endTime } = tb
  if (index != 0)
    return
  let p = MGun0.get()
  if (p.count != count || p.time != time || p.endTime != endTime)
    MGun0.set(tb)
})

registerInteropFunc("updateAdditionalCannons", function(tb) {
  let { count, time, endTime } = tb
  let guns = AddGun.get()
  if (guns.count != count || guns.time != time || guns.endTime != endTime)
    AddGun.set(AddGun.get().__merge(tb))
})

registerInteropFunc("updateBombs", @(tb) BombsState.set(tb))

registerInteropFunc("updateRockets", @(tb) RocketsState.set(tb))

registerInteropFunc("updateAam", function(tb) {
  let { count, seconds = -1 } = tb
  let p = AamState.get()
  let prevSeconds = p?.seconds ?? -1
  local { time, endTime } = p
  if ("endTime" in tb) {
    time = tb.time
    endTime = tb.endTime
  }
  else if (seconds < 0) {
    time = -1
    endTime = -1
  }
  else if (seconds != prevSeconds) {
    endTime = get_mission_time() + seconds + 1
    if (seconds > prevSeconds)
      time = seconds + 1
  }
  if (p.count != count || prevSeconds != seconds || p.time != time || p.endTime != endTime)
    AamState.set(p.__merge(tb, { time, endTime }))
})

registerInteropFunc("updateTorpedoes", @(tb) TorpedoesState.set(tb))

registerInteropFunc("updateEnginesThrottle", function(mode, trt, _state, index) {
  if (index != 0)
    return
  TrtMode0.set(mode)
  Trt0.set(trt)
})
registerInteropFunc("updateTurrets", function(_, _, _, isReloading, empty, visible, index) {
  if (TurretsReloading.get()[index] != isReloading)
    TurretsReloading.mutate(@(v) v[index] = isReloading)
  if (TurretsEmpty.get()[index] != empty)
    TurretsEmpty.mutate(@(v) v[index] = empty)
  if (TurretsVisible.get()[index] != visible)
    TurretsVisible.mutate(@(v) v[index] = visible)
})

registerInteropFunc("updateFlares", function(count, mode, _, time, endTime) {
  let curVal = FlaresState.get()
  if (curVal.count != count || curVal.mode != mode || curVal.time != time || curVal.endTime != endTime)
    FlaresState.set({ count, mode, time, endTime })
})

eventbus_subscribe("onSetCamera", @(v) activeCameraView.set(v.newType))

foreach(w in [isUnitAlive, isUnitDelayed, MainMask, playerUnitName])
  w.subscribe(@(_) activeCameraView.set(getCameraViewType()))

let logMask = @(mask, params, text) log($"{text} = ",
  ", ".join(
    params
      .filter(@(v) (mask & (1 << v)) != 0)
      .reduce(@(res, v, k) res.append({ v, k }), [])
      .sort(@(a, b) a.v <=> b.v)
      .map(@(v) v.k)))

register_command(@() logMask(MainMask.get(), AirParamsMain, "MainMask"), "debug.airWeaponMask")
register_command(@() logMask(TertiaryMask.get(), AirParamsTertiary, "TertiaryMask"), "debug.airTertiaryMask")

const maxDebugDebuff = 1023
register_command(@() debugDebuff.set(debugDebuff.get() == maxDebugDebuff ? 0 : maxDebugDebuff), "hud.debug.airDebuffsAll")
register_command(@() debugDebuff.set(rnd_int(0, maxDebugDebuff)), "hud.debug.airDebuffsRandom")
register_command(function(idx) {
  let bit = 1 << idx
  log(debugDebuff.get())
  debugDebuff.set((debugDebuff.get() & bit) ? (debugDebuff.get() & ~bit) : (debugDebuff.get() | bit))
  log(debugDebuff.get())
}, "hud.debug.airDebuffsToggle")

let export = planeState.__merge(airState).__merge({
  DmStateMask = Computed(@() DmStateMask.get() | debugDebuff.get())
  hasFuel = Computed(@() (TertiaryMask.get() & (1 << AirParamsTertiary.FUEL)) != 0
    || ((playerUnitName.get() ?? "") != "" && getUnitBlkDetails(playerUnitName.get()).hasFuel))
})

return export