from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/currenciesState.nut" import WARBOND, NYBOND, APRILBOND
import "%appGlobals/pServer/servProfile.nut" as servProfile
from "%appGlobals/rewardType.nut" import G_UNIT, G_STAT_ADD
from "%appGlobals/pServer/bqClient.nut" import sendUnitBqEventOnce, BQ_DETAILS_QUEST_REWARD
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%rGui/components/buttonStyles.nut" import COMMON
from "%rGui/components/glare.nut" import mkGlare
from "%rGui/components/spinner.nut" import spinner
from "%rGui/components/textButton.nut" import mkCustomButton, mergeStyles
from "%rGui/components/unseenMark.nut" import priorityUnseenMark
from "%rGui/quests/questsState.nut" import openRewardsList
from "%rGui/rewards/rewardPlateComp.nut" import REWARD_STYLE_SMALL, mkRewardPlate, mkRewardReceivedMark
from "%rGui/rewards/rewardStyles.nut" import getRewardPlateSize
from "%rGui/rewards/rewardViewInfo.nut" import isSingleViewInfoRewardEmpty, getUnlockRewardsViewInfo,
  sortRewardsViewInfo, isUnitViewInfo, isBlueprintViewInfo
from "%rGui/shop/goodsPreview/goodsPreviewPkg.nut" import opacityAnims, aTimeInfoItem
from "%rGui/unit/components/unitPlateComp.nut" import mkIcon
from "%rGui/unitDetails/unitDetailsState.nut" import openUnitDetailsWnd


let rStyleDefault = REWARD_STYLE_SMALL
let rStyleNoPreview = { ...rStyleDefault, needShowPreview = false }
let questItemsGap = rStyleDefault.boxGap
let rewardsBtnSize = rStyleDefault.boxSize
let progressBarRewardSize = rewardsBtnSize
const statusIconSize = hdpxi(30)
const bgColor = 0x80000000
const REWARD_INTERVAL = 0.1
const REWARDS_PREVIEW_SLOTS = 3

const aTimeStatsRotate = 1.0
let statsAnimation = {
  prop = AnimProp.rotate, from = 0, to = 10,
  duration = aTimeStatsRotate, trigger = "eventProgressStats", easing = Shake6
}

let rewardsListIcon = @(pointsSize) {
  size = pointsSize
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#circle.svg:{pointsSize}:{pointsSize}:P")
}

let buttonDots = @(pointsSize, pointsGap) {
  flow = FLOW_HORIZONTAL
  gap = pointsGap
  hplace = ALIGN_CENTER
  vplace = ALIGN_CENTER
  children = array(3, rewardsListIcon(pointsSize))
}

let mkRewardsListBtn = @(rewards, startIdx, style, isQuestFinished = false) {
  key = {}
  animations = opacityAnims(aTimeInfoItem, REWARD_INTERVAL * (startIdx + 1))
  children = [
    mkCustomButton(buttonDots(style.pointsSize, style.pointsGap), @() openRewardsList(rewards, isQuestFinished),
      mergeStyles(COMMON, { ovr = { size = [style.boxSize, style.boxSize], minWidth = style.boxSize } }))
    isQuestFinished ? mkRewardReceivedMark(style) : null
  ]
}

let mkLockedIcon = @(ovr = {}) mkIcon("ui/gameuiskin#lock_icon.svg", [statusIconSize, statusIconSize], ovr)

let mkLockedReward = @(lockOvr) {
  size = FLEX
  children = [
    {
      size = FLEX
      rendObj = ROBJ_SOLID
      color = bgColor
    }
    mkLockedIcon(lockOvr)
  ]
}

let lockedReward = mkLockedReward({ hplace = ALIGN_RIGHT, margin = hdpx(7) })
let lockedUnitReward = mkLockedReward({ hplace = ALIGN_CENTER, vplace = ALIGN_CENTER })
let lockedBlueprintReward = mkLockedReward({ hplace = ALIGN_CENTER, vplace = ALIGN_CENTER, pos = [0, -hdpx(12)] })

let mkLockedRewardByType = @(r) @() {
  watch = serverConfigs
  size = FLEX
  children = isBlueprintViewInfo(r, serverConfigs.get()) ? lockedBlueprintReward
    : isUnitViewInfo(r, serverConfigs.get()) ? lockedUnitReward
    : lockedReward
}

let currencyProgressBarRewardCtor = @(r, isUnlocked = false, canClaimReward = false) [
  mkRewardPlate(r, canClaimReward ? rStyleNoPreview : rStyleDefault)
  !isUnlocked ? mkLockedRewardByType(r)
    : !canClaimReward ? mkRewardReceivedMark(REWARD_STYLE_SMALL)
    : mkGlare(rewardsBtnSize, { repeatDelay = 2.5, duration = 0.6 })
]

function mkProgressBarReward(slots, children, onClick) {
  let stateFlags = Watched(0)
  let picSaturateTransitions = [{ prop = AnimProp.picSaturate, duration = 0.07, easing = Linear }]
  let clickSound = { click = onClick != null ? "click" : null }
  return @() {
    watch = stateFlags
    size = [progressBarRewardSize * slots + questItemsGap * (slots - 1), progressBarRewardSize]
    clipChildren = true
    behavior = Behaviors.Button
    onClick
    clickableInfo = loc("btn/receive")
    onElemState = @(sf) stateFlags.set(sf)
    picSaturate = onClick != null && (stateFlags.get() & S_ACTIVE) ? 2.0 : 1.0
    transitions = picSaturateTransitions
    sound = clickSound
    children
  }
}

let rewardProgressBarCtor = @(r, isUnlocked, onClick, canReceiveReward, isRewardInProgress) {
  children = [
    mkProgressBarReward(r?.slots ?? 1, currencyProgressBarRewardCtor(r, isUnlocked, canReceiveReward), onClick)
    {
      hplace = ALIGN_RIGHT
      margin = hdpx(7)
      children = !isRewardInProgress && canReceiveReward ? priorityUnseenMark : null
    }
    {
      size = FLEX
      halign = ALIGN_RIGHT
      children = isRewardInProgress && canReceiveReward ? spinner : null
    }
  ]
}

function onUnitRewardClick(name) {
  sendUnitBqEventOnce(BQ_DETAILS_QUEST_REWARD, name)
  openUnitDetailsWnd({name})
}

function mkQuestRewardPlate(r, startIdx, rewards, isQuestFinished = false, rStyle = rStyleDefault) {
  let plateSize = getRewardPlateSize(r.slots, rStyle)
  let receivedMark = mkRewardReceivedMark(rStyle)
  return {
    behavior = Behaviors.Button
    onClick = @() r.rType == G_UNIT ? onUnitRewardClick(r.id) : openRewardsList(rewards, isQuestFinished)
    children = [
      mkRewardPlate(r, rStyle, {
        key = {}
        animations = opacityAnims(aTimeInfoItem, REWARD_INTERVAL * (startIdx + 1))
          .append(r.rType == G_STAT_ADD && !isQuestFinished ? statsAnimation : null)
      })
      @() {
        watch = servProfile
        size = plateSize
        children = isQuestFinished || isSingleViewInfoRewardEmpty(r, servProfile.get())
            ? receivedMark
          : null
      }
    ]
  }
}

function mkRewardPlateWithAnim(r, appearTime, isQuestFinished = Watched(false), handleClick = null, rStyle = rStyleDefault) {
  let plateSize = getRewardPlateSize(r.slots, rStyle)
  let receivedMark = mkRewardReceivedMark(rStyle)
  return {
    behavior = Behaviors.Button
    function onClick() {
      if (handleClick?())
        return
      if (r.rType == G_UNIT)
        onUnitRewardClick(r.id)
    }
    children = [
      mkRewardPlate(r, rStyle, {
        key = {}
        animations = opacityAnims(aTimeInfoItem, appearTime)
      })
      @() {
        watch = [servProfile, isQuestFinished]
        size = plateSize
        children = isQuestFinished.get() || isSingleViewInfoRewardEmpty(r, servProfile.get())
          ? receivedMark
          : null
      }
    ]
  }
}

let getRewardsPreviewInfo = @(item, sConfigs)
  getUnlockRewardsViewInfo(item?.stages[0], sConfigs).sort(sortRewardsViewInfo)
let getEventCurrencyReward = @[pure, nodiscard](rewardsPreviewInfo)
  rewardsPreviewInfo.findvalue(@(r) r.id == WARBOND || r.id == NYBOND || r.id == APRILBOND)

let mkRewardsPreviewFull = @(rewards, isQuestFinished, rStyle = rStyleDefault) rewards.map(@(r, idx) mkQuestRewardPlate(r, idx, rewards, isQuestFinished, rStyle))

function mkRewardsPreview(rewards, isQuestFinished, maxSlotsCount = REWARDS_PREVIEW_SLOTS, style = rStyleDefault) {
  local rewardsSize = 0
  local res = []
  foreach (idx, r in rewards) {
    rewardsSize += r.slots
    if (rewardsSize > maxSlotsCount || (rewardsSize == maxSlotsCount && rewards.len() > idx + 1))
      return res.append(mkRewardsListBtn(rewards, idx, style, isQuestFinished))
    res.append(mkQuestRewardPlate(r, idx, rewards, isQuestFinished, style))
  }
  return res
}

return {
  mkRewardsPreview
  mkRewardPlateWithAnim
  rewardProgressBarCtor
  mkRewardsPreviewFull
  getRewardsPreviewInfo
  getEventCurrencyReward

  questItemsGap
  rewardsBtnSize
  progressBarRewardSize
  REWARDS_PREVIEW_SLOTS

  mkLockedIcon
  statusIconSize
  statsAnimation
}
