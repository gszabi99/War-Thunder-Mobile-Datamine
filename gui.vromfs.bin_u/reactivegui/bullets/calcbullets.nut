from "%globalsDarg/darg_library.nut" import *
from "math" import ceil
from "%sqstd/datablock.nut" import eachBlock
from "%appGlobals/pServer/campaign.nut" import abTests
from "%rGui/bullets/bulletsConst.nut" import ammoReductionFactorsByIdx, ammoReductionFactorDef, BS_VISIBLE,
  BS_ONLY_EXTERNAL_SLOT, BS_UNLOCKED, BS_BR_PICKUP, BULLETS_PRIM_SLOTS, BULLETS_SEC_SLOTS, BULLETS_SPEC_SLOTS,
  ammoReductionSecFactorDef, ammoReductionSpecFactorDef
from "%rGui/bullets/savedBullets.nut" import loadSavedBullets, savedBullets
from "%rGui/weaponry/loadUnitBullets.nut" import loadUnitBulletsChoice


const BR_PICKUP_RESERVE = 999


let ammoReductionFactorDefExt = Computed(@() abTests.get()?.ammoReductionFactorDef.tofloat() ?? ammoReductionFactorDef)
let ammoReductionFactorsByIdxExt = Computed(@() ammoReductionFactorsByIdx
  .map(@(v, i) abTests.get()?[$"ammoReductionFactorsByIdx{i}"].tofloat() ?? v))

let calcBulletStep = @[pure, nodiscard](bInfo) max((bInfo?.catridge ?? 1) * (bInfo?.guns ?? 1), 1)
let calcLeftSteps = @[pure, nodiscard](bStep, bTotalSteps, bullets) bullets.reduce(@(res, bData) res - bData.count / bStep, bTotalSteps)
let calcBulletsStatus = @[pure, nodiscard](bInfo, level, mods, modsCfg) (bInfo?.bulletSets ?? {})
  .map(function(_, name) {
    let { reqModification = "", isHidden = false, reqLevel = 0, isExternalAmmo = false, BR_pickup = false } = bInfo?.fromUnitTags[name]
    let hasMod = reqModification == "" || (mods?[reqModification] ?? false)
    if (isHidden || (!hasMod && !modsCfg?[reqModification].isHidden)) 
      return 0

    return BS_VISIBLE
      | (isExternalAmmo ? BS_ONLY_EXTERNAL_SLOT : 0)
      | (BR_pickup ? BS_BR_PICKUP : 0)
      | ((hasMod || (reqModification == "" && reqLevel <= level))
          ? BS_UNLOCKED
          : 0)
  })

function calcMaxBullets(bTotalSteps, bInfo, bTotalCount, bSlots) {
  let bulletSlots = min(bSlots, bTotalSteps)
  return array(bulletSlots).map(@(_, idx) idx).reduce(function(res, slotIdx) {
    let remaining = bTotalCount - res.total

    local curCount = (bInfo?.catridge ?? 1) * bulletSlots
    let maxCountSteps = (bTotalCount / curCount).tointeger()
    curCount = curCount * maxCountSteps

    res.maxCounts[slotIdx] <- remaining >= curCount ? curCount : remaining
    res.total += curCount
    return res
  }, { maxCounts = {}, total = 0 }).maxCounts
}

function calcChosenBullets(bInfo, stepSize, bulletsStatus, maxBullets,
  hasExtra, bTotalSteps, sBullets, sBulletLimit, ammoReductionFactor, ammoReductionFactorsBySlot, bSlots, addIndex = 0
) {
  let res = []
  if (bInfo == null)
    return res
  let { fromUnitTags, bulletsOrder, bulletSetAvailiable } = bInfo
  let defBulletSlots = min(bSlots, bTotalSteps)
  let differentBulletSlots = bulletSetAvailiable.len()
  let allBulletSlots = max(defBulletSlots, differentBulletSlots)
  local leftSteps = max(bTotalSteps, differentBulletSlots)
  local bulletIdx = 0
  let used = {}
  if (sBullets != null)
    eachBlock(sBullets, function(blk) {
      bulletIdx += 1
      if (sBulletLimit(bulletIdx))
        return
      let { name = null, count = 0 } = blk
      if (name == null)
        return
      let { maxCount = leftSteps } = fromUnitTags?[name]
      let status = bulletsStatus?[name] ?? 0
      if (res.len() >= allBulletSlots
          || (status & BS_UNLOCKED) == 0
          || (name in used && differentBulletSlots == 0)
          || (res.len() + addIndex == 0 && (status & (BS_ONLY_EXTERNAL_SLOT | BS_BR_PICKUP)) != 0))
        return
      let steps = bTotalSteps == 1 ? 1 
        : min(ceil(count.tofloat() / stepSize), leftSteps, maxCount)
      leftSteps -= steps
      let countBullets = steps * stepSize
      let maxBulletsCount = maxBullets?[res.len()] ?? 0
      let bulletsCount = !hasExtra ? countBullets
        : count == 0 ? count
        : maxBulletsCount
      res.append({ name, idx = res.len() + addIndex,
        count = differentBulletSlots == 0 ? bulletsCount : (bulletsCount / differentBulletSlots) })
      used[name] <- true
    })

  if (res.len() < defBulletSlots)
    foreach (bName in bulletsOrder) {
      if (bName in used)
        continue
      let status = bulletsStatus?[bName] ?? 0
      if ((status & BS_UNLOCKED) == 0
          || (res.len() + addIndex == 0 && (status & (BS_ONLY_EXTERNAL_SLOT | BS_BR_PICKUP)) != 0))
        continue
      res.append({ name = bName, count = -1, idx = res.len() + addIndex })
      if (res.len() >= defBulletSlots)
        break
    }

  if (res.len() < differentBulletSlots)
    for (local i = res.len(); i < differentBulletSlots; i++)
      foreach (bName in bulletsOrder) {
        let status = bulletsStatus?[bName] ?? 0
        if ((status & BS_UNLOCKED) != 0
            && (res.len() + addIndex != 0 || (status & (BS_ONLY_EXTERNAL_SLOT | BS_BR_PICKUP)) == 0)) {
          res.append({ name = bName, count = -1, idx = res.len() + addIndex })
          break
        }
      }

  local notInitedCount = res.reduce(@(accum, bData) bData.count < 0 ? accum + 1 : accum, 0)
  if (notInitedCount > 0) {
    let bulletSlotsCount = res.len()
    foreach (bData in res)
      if (bData.count < 0) {
        bData.count = 0
        if (leftSteps > 0) {
          let maxSteps = min(leftSteps, fromUnitTags?[bData.name].maxCount ?? leftSteps)
          let steps = hasExtra ? maxSteps
            : (bulletSlotsCount == 1 && leftSteps > 1) ? min(ceil(bTotalSteps * ammoReductionFactor), maxSteps)
            : (bulletSlotsCount > 1) ? min(ceil(bTotalSteps * (ammoReductionFactorsBySlot?[bData.idx] ?? 1)), maxSteps)
            : maxSteps
          let defCount = differentBulletSlots == 0 ? steps * stepSize : (steps * stepSize / differentBulletSlots)
          bData.count = hasExtra ? min(defCount, (maxBullets?[bData.idx] ?? 0)) : defCount
          leftSteps -= steps
          notInitedCount--
        }
      }
  }

  return res
}

function calcSlotChosenBullets(bInfo, bulletsStatus, sBullets, sBulletLimit,
  ammoReductionFactor, ammoReductionFactorsBySlot, bSlots, addIndex = 0
) {
  let stepSize = calcBulletStep(bInfo)
  let totalCount = (bInfo?.total ?? 1).tofloat()
  let totalSteps = ceil(totalCount / stepSize).tointeger()
  let hasExtra = stepSize * totalSteps > totalCount
  let maxBullets = hasExtra ? calcMaxBullets(totalSteps, bInfo, totalCount, bSlots) : {}
  return calcChosenBullets(bInfo, stepSize, bulletsStatus, maxBullets, hasExtra, totalSteps,
    sBullets, sBulletLimit, ammoReductionFactor, ammoReductionFactorsBySlot, bSlots, addIndex)
}

function getPrimaryBullets(unitName, level, mods) {
  if (unitName == null)
    return []
  let bInfo = loadUnitBulletsChoice(unitName)?.commonWeapons?.primary
  if (bInfo == null)
    return []

  let status = calcBulletsStatus(bInfo, level, mods, {})
  let chosen = calcSlotChosenBullets(bInfo, status, loadSavedBullets(unitName),
    @(idx) idx > BULLETS_PRIM_SLOTS, ammoReductionFactorDefExt.get(), ammoReductionFactorsByIdxExt.get(),
    BULLETS_PRIM_SLOTS)

  return chosen.map(@(b) b.name)
}

let isBrPickupBullet = @(status, bullet) ((status?[bullet.name] ?? 0) & BS_BR_PICKUP) != 0
let bulletFormat = @(b, c, tg) { name = b.name, count = ceil(b.count / c).tointeger(), triggerGroup = tg }

function calcBulletsToSpawn(unitBullets) {
  let { prim, sec, spec } = unitBullets
  let primTg = prim.info?.triggerGroup ?? "primary"
  let primCatridge = prim.info?.catridge ?? 1
  let status = prim.status
  let res = prim.chosen.map(function(b) {
    let formatB = bulletFormat(b, primCatridge, primTg)
    if (isBrPickupBullet(status, b))
      formatB.count = BR_PICKUP_RESERVE
    return formatB
  })
  if (sec.isFake && spec.isFake)
    return res

  if (!sec.isFake) {
    let secTg = sec.info?.triggerGroup ?? "secondary"
    let { catridge = 1, bulletsOrder = [""], total = 0 } = sec.info
    let secBulletsToSpawn = sec.chosen.len() > 0
      ? sec.chosen.map(@(b) bulletFormat(b, catridge, secTg))
      : [bulletFormat({ name = bulletsOrder[0], count = total }, catridge, secTg)]
    res.extend(secBulletsToSpawn)
  }

  if (!spec.isFake) {
    let specTg = spec.info?.triggerGroup ?? "special"
    let specCatridge = spec.info?.catridge ?? 1
    let specBulletsOrder = spec.info?.bulletsOrder ?? [""]
    let specTotal = spec.info?.total ?? 0
    let specBulletsToSpawn = spec.chosen.len() > 0
      ? spec.chosen.map(@(b) bulletFormat(b, specCatridge, specTg))
      : [bulletFormat({ name = specBulletsOrder[0], count = specTotal }, specCatridge, specTg)]
    res.extend(specBulletsToSpawn)
  }

  return res
}

function mkUnitBulletsState(unitName, mkBulletsStatus) {
  let bulletsInfo = Computed(@() unitName.get() == null ? null
    : loadUnitBulletsChoice(unitName.get())?.commonWeapons.primary) 
  let bulletsSecInfo = Computed(@() unitName.get() == null ? null
    : loadUnitBulletsChoice(unitName.get())?.commonWeapons.secondary)
  let bulletsSpecInfo = Computed(@() unitName.get() == null ? null
    : loadUnitBulletsChoice(unitName.get())?.commonWeapons.special)

  let bulletStep = Computed(@() calcBulletStep(bulletsInfo.get()))
  let bulletSecStep = Computed(@() calcBulletStep(bulletsSecInfo.get()))
  let bulletSpecStep = Computed(@() calcBulletStep(bulletsSpecInfo.get()))

  let bulletTotalCount = Computed(@() (bulletsInfo.get()?.total ?? 1).tofloat())
  let bulletSecTotalCount = Computed(@() (bulletsSecInfo.get()?.total ?? 1).tofloat())
  let bulletSpecTotalCount = Computed(@() (bulletsSpecInfo.get()?.total ?? 1).tofloat())

  let bulletTotalSteps = Computed(@() ceil(bulletTotalCount.get() / bulletStep.get()).tointeger())
  let bulletSecTotalSteps = Computed(@() ceil(bulletSecTotalCount.get() / bulletSecStep.get()).tointeger())
  let bulletSpecTotalSteps = Computed(@() ceil(bulletSpecTotalCount.get() / bulletSpecStep.get()).tointeger())

  let hasExtraBullets = Computed(@() bulletStep.get() * bulletTotalSteps.get() > bulletTotalCount.get())
  let hasExtraBulletsSec = Computed(@() bulletSecStep.get() * bulletSecTotalSteps.get() > bulletSecTotalCount.get())
  let hasExtraBulletsSpec = Computed(@() bulletSpecStep.get() * bulletSpecTotalSteps.get() > bulletSpecTotalCount.get())

  
  let isFakeSecondary = Computed(@() bulletsSecInfo.get() == null
    || (bulletSecTotalSteps.get() <= 1 && bulletsSecInfo.get().bulletSets.len() <= 1))
  let isFakeSpecial = Computed(@() bulletsSpecInfo.get() == null
    || (bulletSpecTotalSteps.get() <= 1 && bulletsSpecInfo.get().bulletSets.len() <= 1))
  let hasOnlyOneSideGroup = Computed(@() isFakeSecondary.get() != isFakeSpecial.get())
  
  let secBulletsSlots = Computed(@() !isFakeSecondary.get() && hasOnlyOneSideGroup.get() ? BULLETS_PRIM_SLOTS : BULLETS_SEC_SLOTS)
  let specBulletsSlots = Computed(@() !isFakeSpecial.get() && hasOnlyOneSideGroup.get() ? BULLETS_PRIM_SLOTS : BULLETS_SPEC_SLOTS)

  let bulletsStatus = mkBulletsStatus(bulletsInfo)
  let bulletsStatusSec = mkBulletsStatus(bulletsSecInfo)
  let bulletsStatusSpec = mkBulletsStatus(bulletsSpecInfo)

  let maxBulletsCountForExtraAmmo = Computed(@() !hasExtraBullets.get() ? {}
    : calcMaxBullets(bulletTotalSteps.get(), bulletsInfo.get(), bulletTotalCount.get(), BULLETS_PRIM_SLOTS))
  let maxBulletsSecCountForExtraAmmo = Computed(@() !hasExtraBulletsSec.get() ? {}
    : calcMaxBullets(bulletSecTotalSteps.get(), bulletsSecInfo.get(), bulletSecTotalCount.get(), secBulletsSlots.get()))
  let maxBulletsSpecCountForExtraAmmo = Computed(@() !hasExtraBulletsSpec.get() ? {}
    : calcMaxBullets(bulletSpecTotalSteps.get(), bulletsSpecInfo.get(), bulletSpecTotalCount.get(), specBulletsSlots.get()))

  let chosenBullets = Computed(@() calcChosenBullets(bulletsInfo.get(), bulletStep.get(),
    bulletsStatus.get(), maxBulletsCountForExtraAmmo.get(), hasExtraBullets.get(), bulletTotalSteps.get(),
    savedBullets.get(),
    @(idx) idx > BULLETS_PRIM_SLOTS,
    ammoReductionFactorDefExt.get(),
    ammoReductionFactorsByIdxExt.get(),
    BULLETS_PRIM_SLOTS))
  let primaryCount = Computed(@() chosenBullets.get().len())

  let chosenBulletsSec = Computed(@()
    calcChosenBullets(bulletsSecInfo.get(), bulletSecStep.get(),
      bulletsStatusSec.get(), maxBulletsSecCountForExtraAmmo.get(), hasExtraBulletsSec.get(), bulletSecTotalSteps.get(),
      savedBullets.get(),
      @(idx) idx <= BULLETS_PRIM_SLOTS,
      ammoReductionSecFactorDef,
      ammoReductionFactorsByIdxExt.get(),
      secBulletsSlots.get(),
      BULLETS_PRIM_SLOTS
    ).map(@(s) s.$rawset("visIdx", s.idx - BULLETS_PRIM_SLOTS + primaryCount.get())))
  let secondaryCount = Computed(@() chosenBulletsSec.get().len())

  let chosenBulletsSpec = Computed(@()
    calcChosenBullets(bulletsSpecInfo.get(), bulletSpecStep.get(),
      bulletsStatusSpec.get(), maxBulletsSpecCountForExtraAmmo.get(), hasExtraBulletsSpec.get(), bulletSpecTotalSteps.get(),
      savedBullets.get(),
      @(idx) idx <= BULLETS_PRIM_SLOTS + secondaryCount.get(),
      ammoReductionSpecFactorDef,
      ammoReductionFactorsByIdxExt.get(),
      specBulletsSlots.get(),
      BULLETS_PRIM_SLOTS + secBulletsSlots.get()
    ).map(@(s) s.$rawset("visIdx", (s.idx - (BULLETS_PRIM_SLOTS + secBulletsSlots.get())) + primaryCount.get() + secondaryCount.get())))

  let bulletLeftSteps = Computed(@() calcLeftSteps(bulletStep.get(), bulletTotalSteps.get(), chosenBullets.get()))
  let bulletSecLeftSteps = Computed(@() calcLeftSteps(bulletSecStep.get(), bulletSecTotalSteps.get(), chosenBulletsSec.get()))
  let bulletSpecLeftSteps = Computed(@() calcLeftSteps(bulletSpecStep.get(), bulletSpecTotalSteps.get(), chosenBulletsSpec.get()))

  return {
    bulletsInfo
    bulletsSecInfo
    bulletsSpecInfo
    bulletsStatus
    bulletsStatusSec
    bulletsStatusSpec
    bulletStep
    bulletSecStep
    bulletSpecStep
    bulletTotalSteps
    bulletSecTotalSteps
    bulletSpecTotalSteps
    bulletLeftSteps
    bulletSecLeftSteps
    bulletSpecLeftSteps
    hasExtraBullets
    hasExtraBulletsSec
    hasExtraBulletsSpec
    maxBulletsCountForExtraAmmo
    maxBulletsSecCountForExtraAmmo
    maxBulletsSpecCountForExtraAmmo
    chosenBullets
    chosenBulletsSec
    chosenBulletsSpec
    isFakeSecondary
    isFakeSpecial
    secBulletsSlots
    specBulletsSlots
  }
}

return {
  calcBulletStep
  calcBulletsStatus
  calcBulletsToSpawn
  isBrPickupBullet
  mkUnitBulletsState

  getPrimaryBullets
}