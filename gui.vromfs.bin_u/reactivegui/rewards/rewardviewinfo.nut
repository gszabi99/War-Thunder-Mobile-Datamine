from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/rewardType.nut" import *
from "%appGlobals/config/battleModPresentation.nut" import getBattleModPresentation
from "%appGlobals/config/countryPresentation.nut" import sortCountries
from "%appGlobals/config/rewardStatsPresentation.nut" import hasStatsImage
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%rGui/style/stdColors.nut" import blueprintBarColor, upgradeBlueprintBarColor


const NO_DROP_LIMIT = 1000000

let rTypesPriority = {
  [G_STAT_SET]        = 10_000_000,
  [G_STAT_ADD]        = 9_000_000,
  [G_LOOTBOX]         = 8_000_000,
  [G_PRIZE_TICKET]    = 900_000,
  [G_UNIT_UPGRADE]    = 800_000,
  [G_UNIT]            = 700_000,
  [G_BLUEPRINT]       = 600_000,
  [G_DISCOUNT]        = 500_000,
  [G_SKIN]            = 400_000,
  [G_DECORATOR]       = 10_000,
  [G_BOOSTER]         = 5000,
  [G_CURRENCY]        = 1000,
  [G_PREMIUM]         = 900,
  [G_ITEM]            = 100,
}

foreach (i, t in rewardTypeByValue.keys().sort())
  if (t not in rTypesPriority)
    rTypesPriority[t] <- i

let customPriority = {
  [G_DECORATOR] = {
    avatar        = 10_010
    nickFrame     = 10_009
    title         = 10_008
  },
  [G_CURRENCY] = {
    gold          = 1010
    eventKey      = 1009
    warbond       = 1008
    wp            = 300
  },
  [G_ITEM] = {
    spare         = 400
  },
}

let slotsByType = {
  [G_UNIT_UPGRADE] = 2,
  [G_BATTLE_MOD] = 2,
  [G_UNIT] = 2,
  [G_BLUEPRINT] = 2,
  [G_PRIZE_TICKET] = 2,
  [G_DISCOUNT] = 2,
}

let slotsByDType = {
  title = 2
}

let dropLimitByType = [G_UNIT, G_UNIT_UPGRADE, G_DECORATOR, G_SKIN]
  .reduce(@(res, id) res.rawset(id, 1), {})

let ignoreSubIdRTypes = [G_CURRENCY, G_LOOTBOX, G_BLUEPRINT].reduce(@(res, t) res.$rawset(t, true), {})


let getDecoratorType = @(id) serverConfigs.get()?.allDecorators[id].dType


function unitsSort(a, b) {
  let { allUnits = null } = serverConfigs.get()
  let unitA = allUnits?[a.id]
  let unitB = allUnits?[b.id]
  if (unitA == null || unitB == null)
    return (unitA == null) <=> (unitB == null)
  return unitB.mRank <=> unitA.mRank
    || sortCountries(unitA.country, unitB.country)
}

let customSort = {
  [G_UNIT] = unitsSort,
  [G_UNIT_UPGRADE] = unitsSort,
  [G_BLUEPRINT] = unitsSort,
}

let getPriorirty = @(info)
  info.rType == "decorator" ? customPriority.decorator?[getDecoratorType(info.id)]
    : (customPriority?[info.rType]?[info.id] ?? rTypesPriority?[info.rType] ?? 0)

let sortRewardsViewInfo = @(a, b) getPriorirty(b) <=> getPriorirty(a)
  || (customSort?[a.rType](a, b) ?? 0)
  || b.count <=> a.count
  || a.id <=> b.id
  || (a?.subId ?? 0) <=> (b?.subId ?? 0)

let sortRewardsWithOrder = @(a, b) b.rewardOrder <=> a.rewardOrder
  || b.slots <=> a.slots
  || (a?.isLastReward ?? false) <=> (b?.isLastReward ?? false)
  || sortRewardsViewInfo(a, b)

let mkViewInfo = @(id, rType, count = 0, subId = "")
  { id, subId, rType, count, slots = slotsByType?[rType] ?? slotsByDType?[getDecoratorType(id)] ?? 1 }

let getRewardsViewInfo = @(rewards, multiply = 1)
  (rewards ?? []).map(@(g) mkViewInfo(g.id, g.gType, g.count * multiply, g.subId))

let filterHiddenViewInfo = @(viewInfo) viewInfo.filter(@(r) r.rType not in hiddenRewardTypes
  && (r.rType not in statRewardTypes || hasStatsImage(r.id, r.subId)))

let shopGoodsToRewardsViewInfo = @(data, multiply = 1)
  filterHiddenViewInfo(getRewardsViewInfo(data.rewards, multiply))

function getStatsRewardsViewInfo(unlockStage) {
  let res = []
  foreach(stat in unlockStage?.updStats ?? {})
    if (hasStatsImage(stat.name, stat.mode) && stat.value.tointeger() > 0)
      res.append({
        rType = G_STAT_ADD
        count = stat.value.tointeger()
        id = stat.name
        subId = stat.mode
        slots = 1
      })
  return res
}

function getUnlockRewardsViewInfo(unlockStage, servConfigs) {
  let res = getStatsRewardsViewInfo(unlockStage)
  foreach (id, count in unlockStage?.rewards ?? {}) {
    let reward = servConfigs?.userstatRewards[id]
    res.extend(getRewardsViewInfo(reward, count))
  }
  return res
}

let customJoin = {
  [G_UNIT] = {
    function unitUpgrade(resV, _) {
      resV.rType = G_UNIT_UPGRADE
      return true
    }
  },
  [G_UNIT_UPGRADE] = { unit = @(_, __) true },
  [G_SKIN] = { skin = @(a, b) a.subId == b.subId },
}

function joinSingleViewInfo(resV, joiningV, onJoin) {
  if (resV.id != joiningV.id)
    return false
  let customRes = customJoin?[resV.rType][joiningV.rType](resV, joiningV)
  if (customRes != null) {
    if (customRes)
      onJoin?(resV, joiningV)
    return customRes
  }

  if (resV.rType != joiningV.rType)
    return false
  resV.count += joiningV.count
  onJoin?(resV, joiningV)
  return true
}

function joinViewInfo(resViewInfo, joiningViewInfo, onJoin = null) {
  foreach(new in joiningViewInfo) {
    let found = resViewInfo.findvalue(@(v) joinSingleViewInfo(v, new, onJoin))
    if (found == null)
      resViewInfo.append(clone new)
  }
  return resViewInfo
}

let findIndexForJoin = @(viewInfoList, viewInfo)
  viewInfoList.findindex(@(v) joinSingleViewInfo(clone viewInfo, v, null))

function addTbl(res, id) {
  if (id not in res)
    res[id] <- {}
  return res[id]
}

function addArray(res, id) {
  if (id not in res)
    res[id] <- []
  return res[id]
}

function groupRewards(rewards) {
  let res = []
  let groupedRewards = {}
  foreach(r in rewards)
    if (r.dropLimit != NO_DROP_LIMIT || !!r?.isLastReward)
      res.append(r)
    else
      addArray(addTbl(groupedRewards, r.rType), r.id)
        .append(r)

  foreach(groupList in groupedRewards)
    foreach(group in groupList) {
      if (group.len() == 1) {
        res.append(group[0])
        continue
      }

      group.sort(@(a, b) a.count <=> b.count)
      res.append({
        dropLimit = NO_DROP_LIMIT
        dropLimitRaw = NO_DROP_LIMIT
        id = group[0].id
        subId = group[0].subId
        source = group[0].source 
        rewardCfg = group[0].rewardCfg 
        rType = group[0].rType
        slots = group[0].slots
        count = group[0].count
        countRange = group[group.len() - 1].count
        chance = group[0].chance
        rewardOrder = group.findvalue(@(r) (r?.rewardOrder ?? 0) != 0)?.rewardOrder ?? 0
        agregatedRewards = group.map(@(r) {
          count = r.count
          id = r.rewardId
        })
      })
    }

  return res
}

function getLootboxCommonRewardsViewInfo(lootbox, lockedBy = []) {
  let { name = "", lastReward = "", rewardsOrder = {} } = lootbox
  let rewards = lootbox.rewards.map(function(chance, id) {
    let rewardCfg = serverConfigs.get()?.rewardsCfg[id]
    let content = getRewardsViewInfo(rewardCfg)?[0]
    return {
      id
      source = name
      rewardOrder = rewardsOrder?[id] ?? 0
      rewardCfg
      chance
      content
      dropLimit = lootbox?.dropLimit[id] ?? dropLimitByType?[content?.rType] ?? NO_DROP_LIMIT
      dropLimitRaw = lootbox?.dropLimit[id]
      lockedBy
    }
  })
    .filter(@(v) v != null)
    .values()

  if (lastReward != "") {
    let rewardCfg = serverConfigs.get()?.rewardsCfg[lastReward]
    rewards.append({
      id = lastReward
      source = name
      rewardOrder = rewardsOrder?[lastReward] ?? 0
      rewardCfg
      chance = 0
      content = getRewardsViewInfo(rewardCfg)?[0]
      dropLimit = NO_DROP_LIMIT
      isLastReward = true
    })
  }

  return rewards
    .filter(@(r) r.content != null)
    .sort(@(a, b) b.rewardOrder <=> a.rewardOrder
      || b.content.slots <=> a.content.slots
      || a.dropLimit <=> b.dropLimit
      || (a?.isLastReward ?? false) <=> (b?.isLastReward ?? false)
      || a.chance <=> b.chance
      || sortRewardsViewInfo(a.content, b.content))
    .map(@(v) v.content.__update({
        chance = v.chance
        rewardId = v.id
        source = v.source
        rewardCfg = v.rewardCfg
        dropLimit = v.dropLimit
        rewardOrder = v?.rewardOrder ?? 0
        dropLimitRaw = v?.dropLimitRaw ?? NO_DROP_LIMIT
        isLastReward = v?.isLastReward ?? false
      }))
}

function getLootboxFixedRewardsViewInfo(lootbox) {
  let fixedRewards = []
  let added = {}
  foreach (fr in lootbox.fixedRewards) {
    let id = fr.rewardId
    if (id in added)
      continue
    added[id] <- true

    let lockedBy = fr?.lockedBy ?? []
    let rewardCfg = serverConfigs.get()?.rewardsCfg[id]
    let content = getRewardsViewInfo(rewardCfg)?[0]
    if (content != null)
      fixedRewards.append(content.__update({
        rewardId = id
        rewardCfg
        isFixed = true
        source = lootbox?.name ?? ""
        chance = 0
        dropLimit = 1
        dropLimitRaw = lootbox?.dropLimit[id] ?? 1
        lockedBy
        rewardOrder = lootbox?.rewardsOrder[id] ?? 0
        parentSource = lootbox?.name ?? ""
      }))
  }
  return fixedRewards
}

function getLootboxRewardsViewInfo(lootbox, needToGroup = false) {
  let fixedRewards = getLootboxFixedRewardsViewInfo(lootbox)
  let commonRewards = getLootboxCommonRewardsViewInfo(lootbox)
    .filter(@(cR) fixedRewards.findindex(@(fR) fR?.rewardId && cR?.rewardId && fR.rewardId == cR.rewardId) == null)
  return fixedRewards.extend((needToGroup ? groupRewards(commonRewards) : commonRewards).sort(sortRewardsWithOrder))
}

let getAllLootboxRewardsViewInfo = @(lootbox)
  getLootboxFixedRewardsViewInfo(lootbox).extend(
    groupRewards(getLootboxCommonRewardsViewInfo(lootbox)).sort(sortRewardsWithOrder))


let getLootboxOpenRewardViewInfo = @(lootbox, servConfigs, multiply = 1)
  getRewardsViewInfo(servConfigs?.rewardsCfg[lootbox?.openReward] ?? [], multiply)

let receivedGoodsToViewInfo = @(rGoods)
  mkViewInfo(rGoods?.id ?? "", rGoods?.gType ?? "", rGoods.count ?? 0, rGoods?.subId ?? "")

function [pure, nodiscard] getBlueprintMax(id, profile, configs) {
  let target = configs?.allBlueprints[id].targetCount ?? 0
  if (!(configs?.allBlueprints[id].hasUpgrade ?? false))
    return id in profile?.units ? 0 : target
  if (profile?.units[id].isUpgraded ?? false)
    return 0
  return id in profile?.units ? target : 2 * target
}

let isBlueprintUpgradeStage = @[pure, nodiscard](id, profile, configs)
  id in profile?.units && (configs?.allBlueprints[id].hasUpgrade ?? false)

function [pure, nodiscard] getBlueprintSpentStages(id, profile, configs) {
  let unit = profile?.units[id]
  if (unit == null)
    return 0
  return ((configs?.allBlueprints[id].hasUpgrade ?? false) && (unit?.isUpgraded ?? false)) ? 2 : 1
}

let getBlueprintBarColor = @[pure, nodiscard](isUpgradeStage)
  isUpgradeStage ? upgradeBlueprintBarColor : blueprintBarColor

let isUnitImageReward = @[pure, nodiscard](rType, id) rType in unitRewardTypes
  || (rType == G_BATTLE_MOD && getBattleModPresentation(id).viewType == "eventUnit")

function [pure, nodiscard] isUnitViewInfo(r, configs) {
  let rType = r?.rType
  if (rType == G_PRIZE_TICKET)
    return null != configs?.prizeTicketsCfg[r.id].variants
      .findvalue(@(v) isUnitImageReward(v.top()?.gType, v.top()?.id))
  return isUnitImageReward(rType, r?.id)
}

function [pure, nodiscard] isBlueprintViewInfo(r, configs) {
  let rType = r?.rType
  if (rType == G_PRIZE_TICKET)
    return null != configs?.prizeTicketsCfg[r.id].variants.findvalue(@(v) v.top()?.gType == G_BLUEPRINT)
  return rType == G_BLUEPRINT
}

let isEmptyByRType = {
  [G_DECORATOR] = @(value, _, profile, __) value in profile?.decorators,
  [G_UNIT] = @(value, _, profile, __) value in profile?.units,
  [G_UNIT_UPGRADE] = @(value, _, profile, __) profile?.units[value].isUpgraded,
  [G_SKIN] = @(unitName, skinName, profile, _) skinName in profile?.skins[unitName],
  [G_BLUEPRINT] = @(value, _, profile, configs)
    (profile?.blueprints?[value] ?? 0) >= getBlueprintMax(value, profile, configs),
  [G_DECAL] = @(id, _, profile, _) id in profile?.decals,
}

function isRewardEmpty(reward, profile) {
  local res = true
  foreach(r in reward)
    if (!(isEmptyByRType?[r.gType](r.id, r.subId, profile, serverConfigs.get()) ?? false)) {
      res = false
      break
    }
  return res
}

let isSingleRewardEmpty = @(r, profile, configs)
  isEmptyByRType?[r.gType](r.id, r.subId, profile, configs) ?? false

function isSingleViewInfoRewardEmpty(reward, profile) {
  let { id, rType, subId = "" } = reward
  return isEmptyByRType?[rType](id, subId, profile, serverConfigs.get()) ?? false
}

function isViewInfoRewardEmpty(reward, profile) {
  foreach(r in reward)
    if (!isSingleViewInfoRewardEmpty(r, profile))
      return false
  return true
}

function canReceiveFixedReward(lootbox, id, reward, profile) {
  let { name, fixedRewards } = lootbox
  let { opened = 0, total = {} } = profile?.lootboxStats[name]
  let rollToReceive = fixedRewards
    .findindex(@(fr, idxStr) fr.rewardId == id
      && idxStr.tointeger() > opened
      && null == fr?.lockedBy.findvalue(@(l) (total?[l] ?? 0) > 0))
  return !isRewardEmpty(reward, profile) && rollToReceive != null
}

function fillRewardsCounts(rewards, profile, configs) {
  let hasRewards = {}
  let hideLastReward = {}
  let { lootboxStats = null } = profile
  let res = rewards.map(function(r) {
    let { isJackpot = false } = r
    if (r?.isLastReward) {
      if (!isJackpot) {
        hideLastReward[false] <- false
        return r
      }

      let { opened = 0 } = lootboxStats?[r?.parentSource]
      let { fixedRewards = {} } = configs?.lootboxesCfg[r?.parentSource]
      hideLastReward[true] <- null == fixedRewards.findindex(@(_, c) c.tointeger() > opened)
      return r
    }

    if (isRewardEmpty(r.rewardCfg, profile))
      return r.__merge({ received = 1, dropLimit = 1 })

    if (r?.isFixed) {
      let { opened = 0 } = lootboxStats?[r?.source]
      let { fixedRewards = {} } = configs?.lootboxesCfg[r?.source]
      local received = 0
      local dropLimit = 0
      foreach(countStr, fr in fixedRewards)
        if (fr.rewardId == r.id) {
          dropLimit++
          if (countStr.tointeger() <= opened)
            received++
        }
      if (received < dropLimit)
        hasRewards[isJackpot] <- true
      return r.__merge({ received, dropLimit })
    }

    if (r.dropLimitRaw == NO_DROP_LIMIT) {
      hasRewards[isJackpot] <- true
      return r
    }

    let received = lootboxStats?[r?.source].total[r.rewardId] ?? 0
    if (received < r.dropLimit)
      hasRewards[isJackpot] <- true
    return r.__merge({ received })
  })

  return hideLastReward.len() == 0 ? res
    : res.filter(@(r) !r?.isLastReward || (!hideLastReward?[r?.isJackpot] && !hasRewards?[r?.isJackpot]))
}

return {
  NO_DROP_LIMIT
  ignoreSubIdRTypes
  isEmptyByRType
  getBlueprintMax
  isBlueprintUpgradeStage
  getBlueprintSpentStages
  getBlueprintBarColor
  isUnitViewInfo
  isBlueprintViewInfo

  getRewardsViewInfo
  shopGoodsToRewardsViewInfo
  getStatsRewardsViewInfo
  getUnlockRewardsViewInfo
  sortRewardsViewInfo
  joinViewInfo
  findIndexForJoin
  getLootboxRewardsViewInfo
  getAllLootboxRewardsViewInfo
  getLootboxOpenRewardViewInfo
  receivedGoodsToViewInfo
  isRewardEmpty
  isSingleRewardEmpty
  isViewInfoRewardEmpty
  isSingleViewInfoRewardEmpty
  canReceiveFixedReward
  fillRewardsCounts
  mkViewInfo
  filterHiddenViewInfo

  sortRewardsWithOrder
}
