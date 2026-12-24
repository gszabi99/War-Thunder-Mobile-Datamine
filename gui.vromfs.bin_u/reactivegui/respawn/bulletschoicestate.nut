from "%globalsDarg/darg_library.nut" import *
from "console" import register_command
from "%rGui/bullets/bulletsConst.nut" import BULLETS_LOW_AMOUNT, BULLETS_LOW_PERCENT
from "%rGui/bullets/calcBullets.nut" import calcBulletsStatus, calcBulletsToSpawn, isBrPickupBullet,
  mkUnitBulletsState
from "%rGui/bullets/savedBullets.nut" import setUnitBullets, setOrSwapUnitBullet, resetSavedBullets,
  applySavedBullets
from "%rGui/respawn/respawnState.nut" import selSlot, cancelRespawn

let calcBulletsStatusSlot = @(info, slot) slot == null ? {}
  : calcBulletsStatus(info, slot.level, slot.mods, slot.modPresetCfg)

let unitName = Computed(@() selSlot.get()?.name)

let hasChangedCurSlotBullets = Watched(false)
selSlot.subscribe(@(_) hasChangedCurSlotBullets.set(false))

applySavedBullets(unitName.get())
unitName.subscribe(applySavedBullets)

let { bulletsInfo, bulletsSecInfo, bulletsSpecInfo, bulletsStatus, bulletsStatusSec, bulletsStatusSpec,
  bulletStep, bulletSecStep, bulletSpecStep, bulletTotalSteps, bulletSecTotalSteps, bulletSpecTotalSteps,
  bulletLeftSteps, bulletSecLeftSteps, bulletSpecLeftSteps, hasExtraBullets, hasExtraBulletsSec, hasExtraBulletsSpec,
  maxBulletsCountForExtraAmmo, maxBulletsSecCountForExtraAmmo, maxBulletsSpecCountForExtraAmmo,
  chosenBullets, chosenBulletsSec, chosenBulletsSpec, isFakeSecondary, isFakeSpecial, secBulletsSlots, specBulletsSlots
} = mkUnitBulletsState(unitName, @(info) Computed(@() calcBulletsStatusSlot(info.get(), selSlot.get())))

let bulletsToSpawn = Computed(@() calcBulletsToSpawn({
  prim = { info = bulletsInfo.get(), status = bulletsStatus.get(), chosen = chosenBullets.get() }
  sec = { info = bulletsSecInfo.get(), chosen = chosenBulletsSec.get(), isFake = isFakeSecondary.get() }
  spec = { info = bulletsSpecInfo.get(), chosen = chosenBulletsSpec.get(), isFake = isFakeSpecial.get() }
}))

let brPickupPrimIdx = Computed(@() chosenBullets.get().findindex(@(bullet) isBrPickupBullet(bulletsStatus.get(), bullet)) ?? -1)
let chosenBulletsAmount = Computed(@() chosenBullets.get()
  .reduce(@(acc, bullet) isBrPickupBullet(bulletsStatus.get(), bullet) ? acc : acc + bullet.count, 0))
let chosenBulletsSecAmount = Computed(@() chosenBulletsSec.get().len() > 0
  ? chosenBulletsSec.get().reduce(@(acc, bullet) isBrPickupBullet(bulletsStatusSec.get(), bullet) ? acc : acc + bullet.count, 0)
  : -1)
let chosenBulletsSpecAmount = Computed(@() chosenBulletsSpec.get().len() > 0
  ? chosenBulletsSpec.get().reduce(@(acc, bullet) isBrPickupBullet(bulletsStatusSpec.get(), bullet) ? acc : acc + bullet.count, 0)
  : -1)
let hasZeroBullets = Computed(@() chosenBulletsAmount.get() == 0 || chosenBulletsSecAmount.get() == 0 || chosenBulletsSpecAmount.get() == 0)
let hasLowBullets = Computed(@() chosenBulletsAmount.get() < BULLETS_LOW_AMOUNT
  || chosenBulletsAmount.get() < bulletsInfo.get().total * BULLETS_LOW_PERCENT / 100)
let hasZeroMainBullets = Computed(@() hasExtraBullets.get()
  && bulletsToSpawn.get().len() > 0
  && bulletsToSpawn.get()[0].count == 0)

function setCurUnitBullets(slotIdx, bName, bCount) {
  if (!setUnitBullets(unitName.get(), chosenBullets.get(), chosenBulletsSec.get(), chosenBulletsSpec.get(), slotIdx, bName, bCount))
    return
  hasChangedCurSlotBullets.set(true)
  cancelRespawn() 
}

function setOrSwapCurUnitBullet(slotIdx, bName) {
  if (!setOrSwapUnitBullet(unitName.get(), chosenBullets.get(), chosenBulletsSec.get(), chosenBulletsSpec.get(),
      maxBulletsCountForExtraAmmo.get(), maxBulletsSecCountForExtraAmmo.get(), maxBulletsSpecCountForExtraAmmo.get(),
      hasExtraBullets.get(), hasExtraBulletsSec.get(), hasExtraBulletsSpec.get(),
      bulletsInfo.get(), bulletsSecInfo.get(), bulletsSpecInfo.get(), slotIdx, bName,
      secBulletsSlots.get()))
    return
  hasChangedCurSlotBullets.set(true)
  cancelRespawn() 
}

register_command(@() resetSavedBullets(unitName.get()), "debug.respawn.reset_saved_bullets")

return {
  bulletsInfo
  bulletsSecInfo
  bulletsSpecInfo
  bulletsStatus
  bulletsStatusSec
  bulletsStatusSpec
  chosenBullets
  brPickupPrimIdx
  chosenBulletsSec
  chosenBulletsSpec
  bulletsToSpawn
  bulletStep
  bulletSecStep
  bulletSpecStep
  bulletTotalSteps
  bulletSecTotalSteps
  bulletSpecTotalSteps
  bulletLeftSteps
  bulletSecLeftSteps
  bulletSpecLeftSteps
  hasLowBullets
  hasZeroBullets
  hasChangedCurSlotBullets
  hasExtraBullets
  hasExtraBulletsSec
  hasExtraBulletsSpec
  hasZeroMainBullets
  maxBulletsCountForExtraAmmo
  maxBulletsSecCountForExtraAmmo
  maxBulletsSpecCountForExtraAmmo
  isFakeSecondary
  isFakeSpecial
  secBulletsSlots
  specBulletsSlots

  setCurUnitBullets
  setOrSwapCurUnitBullet
}