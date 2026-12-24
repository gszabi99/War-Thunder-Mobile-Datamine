from "%globalsDarg/darg_library.nut" import *
from "%rGui/bullets/bulletsConst.nut" import BULLETS_PRIM_SLOTS, BS_VISIBLE, BS_ONLY_EXTERNAL_SLOT
from "%rGui/bullets/calcBullets.nut" import calcBulletsStatus, mkUnitBulletsState
from "%rGui/bullets/savedBullets.nut" import applySavedBullets, setOrSwapUnitBullet, setUnitBullets
from "%rGui/unitMods/unitModsState.nut" import unit, unitName, isOwn, mods, unitMods, curBulletId, curModId,
  curBulletCategoryId, changeModTabWithUnseenTrigger, changeBulletTabWithUnseenTrigger


let { bulletsInfo, bulletsSecInfo, bulletsSpecInfo, bulletsStatus, bulletsStatusSec, bulletsStatusSpec,
  bulletStep, bulletSecStep, bulletSpecStep, bulletTotalSteps, bulletSecTotalSteps, bulletSpecTotalSteps,
  bulletLeftSteps, bulletSecLeftSteps, bulletSpecLeftSteps, hasExtraBullets, hasExtraBulletsSec, hasExtraBulletsSpec,
  maxBulletsCountForExtraAmmo, maxBulletsSecCountForExtraAmmo, maxBulletsSpecCountForExtraAmmo,
  chosenBullets, chosenBulletsSec, chosenBulletsSpec, isFakeSecondary, isFakeSpecial, secBulletsSlots, specBulletsSlots
} = mkUnitBulletsState(unitName,
  @(info) Computed(@() calcBulletsStatus(info.get(), unit.get()?.level ?? 0, unitMods.get(), mods.get())))

let isBulletSec = Computed(@() (curBulletCategoryId.get() ?? 0) >= BULLETS_PRIM_SLOTS)
let isBulletSpec = Computed(@() (curBulletCategoryId.get() ?? 0) >= BULLETS_PRIM_SLOTS + secBulletsSlots.get())

let visibleBulletsList = Computed(function() {
  let bInfo = isBulletSpec.get()
      ? bulletsSpecInfo.get()
    : isBulletSec.get()
      ? bulletsSecInfo.get()
    : bulletsInfo.get()
  if (bInfo == null)
    return []
  let { bulletSets, bulletsOrder, fromUnitTags } = bInfo
  let bStatus = isBulletSpec.get()
      ? bulletsStatusSpec.get()
    : isBulletSec.get()
      ? bulletsStatusSec.get()
    : bulletsStatus.get()
  let visibleList = bulletsOrder.filter(function(name) {
    let status = bStatus?[name] ?? 0
    return (status & BS_VISIBLE) != 0 && (curBulletCategoryId.get() != 0 || (status & BS_ONLY_EXTERNAL_SLOT) == 0)
  })
  return visibleList.map(function(name) {
    let tags = fromUnitTags?[name]
    return {
      name,
      bSet = bulletSets[name],
      fromUnitTags = tags,
      slot = curBulletCategoryId.get(),
      status = bStatus?[name] ?? 0
      reqLevel = mods.get()?[tags?.reqModification].reqLevel ?? tags?.reqLevel ?? 0
    }
  })
})

let curBullet = Computed(@() visibleBulletsList.get().findvalue(@(b) b.bSet.id == curBulletId.get()))

let choiceCount = Computed(@() chosenBullets.get().len())
let choiceSecCount = Computed(@() chosenBulletsSec.get().len())
let choiceSpecCount = Computed(@() chosenBulletsSpec.get().len())

curBulletCategoryId.subscribe(function(cId) {
  if (cId == null)
    return
  curModId.set(null)
  changeModTabWithUnseenTrigger(null)

  let bInfo = isBulletSpec.get()
      ? bulletsSpecInfo.get()
    : isBulletSec.get()
      ? bulletsSecInfo.get()
    : bulletsInfo.get()

  let bullets = isBulletSpec.get()
      ? chosenBulletsSpec.get()
    : isBulletSec.get()
      ? chosenBulletsSec.get()
    : chosenBullets.get()

  let bName = bullets?.findvalue(@(v) v.idx == cId).name
  let bullet = visibleBulletsList.get().findvalue(@(b) b.bSet.id == bInfo?.bulletSets[bName].id)
  curBulletId.set(bullet?.bSet.id)
})

let curBSetByCategory = Computed(function() {
  let bInfo = isBulletSpec.get()
      ? bulletsSpecInfo.get()
    : isBulletSec.get()
      ? bulletsSecInfo.get()
    : bulletsInfo.get()

  let bullets = isBulletSpec.get()
      ? chosenBulletsSpec.get()
    : isBulletSec.get()
      ? chosenBulletsSec.get()
    : chosenBullets.get()
  let bName = bullets?.findvalue(@(v) v.idx == curBulletCategoryId.get()).name
  return bInfo?.bulletSets[bName]
})

let isCurBulletEnabled = Computed(@() curBSetByCategory.get()?.id == curBulletId.get())

let applySavedBulletsForOwn = @(uName) isOwn.get() ? applySavedBullets(uName) : null

applySavedBulletsForOwn(unitName.get())
unitName.subscribe(applySavedBulletsForOwn)
isOwn.subscribe(@(_) applySavedBulletsForOwn(unitName.get()))

let setOrSwapCurUnitBullet = @(slotIdx, bName) !isOwn.get() ? null
  : setOrSwapUnitBullet(unitName.get(), chosenBullets.get(), chosenBulletsSec.get(), chosenBulletsSpec.get(),
      maxBulletsCountForExtraAmmo.get(), maxBulletsSecCountForExtraAmmo.get(), maxBulletsSpecCountForExtraAmmo.get(),
      hasExtraBullets.get(), hasExtraBulletsSec.get(), hasExtraBulletsSpec.get(),
      bulletsInfo.get(), bulletsSecInfo.get(), bulletsSpecInfo.get(), slotIdx, bName, secBulletsSlots.get())

let setCurUnitBullets = @(slotIdx, bName, bCount) !isOwn.get() ? null
  : setUnitBullets(unitName.get(), chosenBullets.get(), chosenBulletsSec.get(), chosenBulletsSpec.get(), slotIdx, bName, bCount)

let onBulletTabChange = @(id) changeBulletTabWithUnseenTrigger(id)

return {
  bulletsInfo
  bulletsSecInfo
  bulletsSpecInfo
  bulletsStatus
  bulletsStatusSec
  bulletsStatusSpec
  bulletTotalSteps
  bulletSecTotalSteps
  bulletSpecTotalSteps
  bulletStep
  bulletSecStep
  bulletSpecStep
  maxBulletsCountForExtraAmmo
  maxBulletsSecCountForExtraAmmo
  maxBulletsSpecCountForExtraAmmo
  hasExtraBullets
  hasExtraBulletsSec
  hasExtraBulletsSpec
  bulletLeftSteps
  bulletSecLeftSteps
  bulletSpecLeftSteps

  chosenBullets
  chosenBulletsSec
  chosenBulletsSpec

  choiceCount
  choiceSecCount
  choiceSpecCount

  visibleBulletsList
  curBullet

  curBSetByCategory
  isCurBulletEnabled

  isFakeSecondary
  isFakeSpecial
  secBulletsSlots
  specBulletsSlots

  setOrSwapCurUnitBullet
  setCurUnitBullets

  onBulletTabChange
}