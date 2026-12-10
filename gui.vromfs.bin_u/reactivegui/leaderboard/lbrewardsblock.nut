from "%globalsDarg/darg_library.nut" import *
from "math" import round
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%rGui/components/infoButton.nut" import infoTooltipButton
from "%rGui/components/spinner.nut" import spinner
from "%rGui/leaderboard/lbRewardsState.nut" import curLbRewards
from "%rGui/leaderboard/lbState.nut" import lbTotalPlaces, curLbData, mkIsReady, curLbCfg
from "%rGui/leaderboard/lbRequestPoints.nut" import reqPoints, requestPlayerForPlacePoints, isRequestInProgress, getPlacePoints
from "%rGui/leaderboard/lbStyle.nut" import lbRewardsBlockWidth, lbTableHeight, lbHeaderRowHeight, prizeIcons,
  rewardStyle, lbRewardRowPadding, lbRewardsGap, rowBgOddColor, rowBgEvenColor
from "%rGui/leaderboard/mkLbHeaderRow.nut" import lbHeaderBg
from "%rGui/quests/rewardsComps.nut" import mkRewardsPreview
from "%rGui/rewards/rewardViewInfo.nut" import getRewardsViewInfo, sortRewardsViewInfo
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim, mkPressTransitionScale
from "%rGui/style/stdColors.nut" import localPlayerColor
from "%rGui/tooltip.nut" import withTooltip, tooltipDetach


let { boxSize } = rewardStyle

const prizeTextSlots = 2
const defTxtColor = 0xFFD8D8D8
let prizeIconSize = evenPx(60)
const MAX_REWARDS_SLOTS_COUNT = 3
let prizeTooltipSize = [hdpx(400), SIZE_TO_CONTENT]

let mkPlaceTooltipContent = @(rewardInfo) function() {
  local res = ""
  local place = 0
  let { rType, progress } = rewardInfo
  if (rType == "tillPlaces") {
    place = progress
    res = loc("lb/rewards/rPlace", { place = progress })
  }
  if (rType == "tillPercent" && lbTotalPlaces.get() > 0) {
    place = round(lbTotalPlaces.get() * (progress / 100.0)).tointeger()
    res = "\n".concat(loc("lb/rewards/place/desc"),
      loc("lb/rewards/rPlace", { place }))
  }
  return {
    watch = [isRequestInProgress, lbTotalPlaces]
    size = prizeTooltipSize
    onAttach = @() requestPlayerForPlacePoints(place)
    flow = FLOW_VERTICAL
    children = [
      {
        size = prizeTooltipSize
        rendObj = ROBJ_TEXTAREA
        behavior = Behaviors.TextArea
        text = res
      }.__update(fontTinyAccented)
      isRequestInProgress.get()?[place] ? spinner :
        function() {
          let category = curLbCfg.get()?.sortBy
          local pointsData = curLbCfg.get() == null ? null : getPlacePoints(reqPoints.get(), place, curLbCfg.get())
          if (pointsData != null && category != null)
            pointsData = category.dataType.getText(category.getValue(pointsData.rowData)) ?? 0
          return {
            watch = [reqPoints, curLbCfg]
            size = prizeTooltipSize
            rendObj = ROBJ_TEXTAREA
            behavior = Behaviors.TextArea
            text = pointsData == null ? null : loc("lb/rewards/rPoints", { points = pointsData })
          }.__update(fontTinyAccented)
        }
    ]
  }
}

function mkPrizeInfo(rType, progress, idx, isReady) {
  let stateFlags = Watched(0)
  let key = {}
  let imgBase = {
    size = prizeIconSize
    rendObj = ROBJ_IMAGE
    keepAspect = true
    image = idx not in prizeIcons ? null
      : Picture($"ui/gameuiskin#{prizeIcons[idx]}:{prizeIconSize}:{prizeIconSize}:P")
  }
  let isPrizeForAny = progress == -1 || (progress >= 100 && rType == "tillPercent")
  return {
    size = [prizeTextSlots * boxSize, SIZE_TO_CONTENT]
    valign = ALIGN_CENTER
    halign = ALIGN_CENTER
    flow = FLOW_VERTICAL
    children = [
      isPrizeForAny ? imgBase
        : @() imgBase.__merge({
            key
            watch = stateFlags
            behavior = Behaviors.Button
            onElemState = withTooltip(stateFlags, key,
              @() (curLbData.get()?.len() ?? 0) == 0 ? null
                : {
                  content = mkPlaceTooltipContent({rType, progress}),
                  halign = ALIGN_LEFT,
                  flow = FLOW_HORIZONTAL
                })
            onDetach = tooltipDetach(stateFlags)
            ...mkPressTransitionScale(stateFlags.get(), 0.9)
          })
      @() {
        watch = isReady
        size = FLEX_H
        rendObj = ROBJ_TEXT
        behavior = Behaviors.Marquee
        speed = hdpx(30)
        delay = defMarqueeDelay
        halign = ALIGN_CENTER
        text = isPrizeForAny ? loc("lb/condition/any")
          : loc("lb/condition/topN", { value = rType == "tillPercent" ? $"{progress}%" : progress })
        color = isReady.get() ? localPlayerColor : defTxtColor
      }.__update(fontTiny)
    ]
  }
}

function mkRewardRow(rewardInfo, idx) {
  let { rType, progress, rewards } = rewardInfo
  local rewardsViewInfo = []
  foreach (id, count in rewards) {
    let reward = serverConfigs.get()?.userstatRewards[id]
    rewardsViewInfo.extend(getRewardsViewInfo(reward, count))
  }
  rewardsViewInfo = rewardsViewInfo.filter(@(r) r.rType != "medal")
  rewardsViewInfo.sort(sortRewardsViewInfo)

  let isReady = mkIsReady(rewardInfo)

  return {
    size = FLEX
    maxHeight = boxSize + lbRewardRowPadding * 2
    padding = lbRewardRowPadding
    rendObj = ROBJ_SOLID
    color = (idx % 2) ? rowBgOddColor : rowBgEvenColor
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    children = [
      mkPrizeInfo(rType, progress, idx, isReady)
      {
        size = FLEX_H
        flow = FLOW_HORIZONTAL
        halign = ALIGN_RIGHT
        gap = lbRewardsGap
        children = mkRewardsPreview(rewardsViewInfo, false, MAX_REWARDS_SLOTS_COUNT, rewardStyle)
      }
    ]
  }
}

return {
  size = [lbRewardsBlockWidth, lbTableHeight]
  key = {}
  vplace = ALIGN_TOP
  flow = FLOW_VERTICAL
  children = [
    {
      ...lbHeaderBg
      size = [FLEX, lbHeaderRowHeight]
      halign = ALIGN_CENTER
      flow = FLOW_HORIZONTAL
      gap = hdpx(10)
      children = [
        {
          rendObj = ROBJ_TEXT
          text = loc("lb/seasonRewards")
          color = 0xFFD8D8D8
        }.__update(fontTiny)
        infoTooltipButton(@() loc("lb/seasonRewards/desc"), { halign = ALIGN_LEFT })
      ]
    }
    @() {
      watch = curLbRewards
      size = FLEX
      flow = FLOW_VERTICAL
      children = curLbRewards.get().map(mkRewardRow)
    }
  ]
  animations = wndSwitchAnim
}
