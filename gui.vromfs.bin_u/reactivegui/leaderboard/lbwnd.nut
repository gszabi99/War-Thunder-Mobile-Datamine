from "%globalsDarg/darg_library.nut" import *
from "%sqstd/math.nut" import round_by_value
from "%appGlobals/pServer/campaign.nut" import curCampaign
from "%appGlobals/timeToText.nut" import secondsToHoursLoc, parseUnixTimeCached
from "%appGlobals/userstats/serverTime.nut" import serverTime
from "%appGlobals/userstats/serverTimeDay.nut" import getDay
from "%appGlobals/activeControls.nut" import isGamepad
from "%rGui/components/buttonStyles.nut" import COMMON
from "%rGui/components/currencyStyles.nut" import gcSeparatorWithGap
from "%rGui/components/horizontalTabs.nut" import mkHorizontalTabsSelectedText
from "%rGui/components/paginator.nut" import mkPaginator
from "%rGui/components/playerPlaceIcon.nut" import mkPlaceIconSmall
from "%rGui/components/spinner.nut" import spinner, spinnerOpacityAnim
from "%rGui/components/textButton.nut" import mkCustomButton, mergeStyles
from "%rGui/components/timerBlock.nut" import mkTimerBlockByText, mkTimerBlock
from "%rGui/fightClub/fcChoiceTabs.nut" import tabH, fcChoiceTabs, separatorLine
from "%rGui/fightClub/fightClubState.nut" import displayedFcRatingLbMul, fightClubSeason, isCurFcPurchased, fcTimerEnd,
  fcTimerLabel
from "%rGui/leaderboard/lbCategory.nut" import RANK, NAME, PRIZE, FC_PRIZE
from "%rGui/leaderboard/lbCommonCells.nut" import defTxtColor, rankCellWidth, styleByCategory, mkLbTextCell, mkNameCell
from "%rGui/leaderboard/lbConfig.nut" import lbCfgOrdered
from "%rGui/leaderboard/lbDataType.nut" import FC_RATING, FC_TODAY_BONUS
import "%rGui/leaderboard/lbRewardsBlock.nut" as lbRewardsBlock
from "%rGui/leaderboard/lbRewardsState.nut" import hasCurLbRewards, curLbRewards, curLbTimeRange
from "%rGui/leaderboard/lbState.nut" import curLbId, curLbData, curLbSelfRow, curLbErrName, curLbCfg,
  isRefreshLbEnabled, lbPage, lbMyPage, lbPaginatorLastPage, isDbgFakePages, lbTotalPlaces, isLbRequestInProgress,
  minRatingBattles, bestBattlesCount, hasBestBattles, isLbBestBattlesOpened, isFcLb
from "%rGui/leaderboard/lbStyle.nut" import lbTableHeight, lbVGap, lbRowHeight, lbDotsRowHeight, lbPageRows,
  rowBgOddColor, rowBgEvenColor, prizeIconCtors, lbRewardsBlockWidth
from "%rGui/leaderboard/mkLbHeaderRow.nut" import mkLbHeaderRow, headerIconHeight, lbHeaderBg
from "%rGui/squad/squadChatBtn.nut" import squadChatBtn
from "%rGui/squad/squadChatState.nut" import isInSquadChat
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim
from "%rGui/style/stdColors.nut" import localPlayerColor, selectColor
from "%rGui/style/listConst.nut" import selLineSize
from "%rGui/tooltip.nut" import withTooltip, tooltipDetach
from "%rGui/unlocks/userstat.nut" import actualizeStats


const fcTableWidth = hdpx(1400)
const bgColor = 0x60000000
const warningBgColor = 0x805B1D1D
const statImageSize = hdpxi(60)
const todayBonusBorderWidth = hdpxi(4)
const todayBonusImgSize = evenPx(24)

let hasLbData = Computed(@(prev) curLbData.get() == null
  ? (prev == FRP_INITIAL ? false : prev)
  : curLbData.get().len() != 0)
let needPaginator = Computed(@() isDbgFakePages.get() || hasLbData.get())


let paginator = mkPaginator(lbPage, lbPaginatorLastPage, lbMyPage, { key = needPaginator, animations = wndSwitchAnim })

let paginatorBlock = @() {
  watch = needPaginator
  size = const [FLEX, tabH]
  halign = ALIGN_RIGHT
  children = !needPaginator.get() ? null
    : paginator
}

function timerBlock() {
  let { start = null, end = null } = curLbTimeRange.get()
  if (start == null && end == null)
    return { watch = curLbTimeRange }

  let timeText = Computed(function() {
    local timeLeft = 0
    local isPending = false
    local isFinished = false
    if (start != null) {
      let startTime = parseUnixTimeCached(start)
      if (startTime > serverTime.get()) {
        isPending = true
        timeLeft = startTime - serverTime.get()
      }
    }
    if (end != null && !isPending) {
      let endTime = parseUnixTimeCached(end)
      if (endTime > serverTime.get())
        timeLeft = endTime - serverTime.get()
      else
        isFinished = true
    }
    return isFinished ? loc("lb/seasonFinished") : secondsToHoursLoc(timeLeft)
  })
  return {
    watch = curLbTimeRange
    children = @() {
      watch = timeText
      ...mkTimerBlockByText(timeText.get())
    }
  }
}

let fcTimerBlock = mkTimerBlock(fcTimerEnd, {}, {}, fcTimerLabel)

let lbTabs = {
  size = FLEX_H
  children = mkHorizontalTabsSelectedText(
    lbCfgOrdered.map(@(cfg) { id = cfg.id, locId = cfg.locId, image = cfg.icon }),
    curLbId,
    ALIGN_RIGHT,
    tabH)
}

let tabsPaginator = @() {
  watch = needPaginator
  size = [flex(2), FLEX]
  flow = FLOW_HORIZONTAL
  halign = ALIGN_RIGHT
  valign = ALIGN_CENTER
  children = !needPaginator.get() ? null
    : paginator
}

let mkLbCell = @(category, rowData) mkLbTextCell(category, rowData, category.getText(rowData))

function mkRankCell(category, rowData) {
  let value = category.getValue(rowData)
  if (value == null || value < 0 || value > 2)
    return mkLbCell(category, rowData)
  return {
    size = [rankCellWidth, FLEX]
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    children = mkPlaceIconSmall(value + 1)
  }
}

function mkPrizeCell(category, rowData) {
  let place = rowData?.idx ?? -1
  let rewardIdx = Computed(function() {
    if (place < 0)
      return -1
    return curLbRewards.get().findindex(@(r) r.progress == -1 ? true
      : r.rType == "tillPlaces" ? r.progress > place
      : r.rType == "tillPercent" && lbTotalPlaces.get() > 0 ? r.progress >= 100.0 * place / lbTotalPlaces.get()
      : false)
  })
  return @() {
    watch = rewardIdx
    size = [flex(category.relWidth), SIZE_TO_CONTENT]
    halign = ALIGN_CENTER
    vplace = ALIGN_CENTER
    children = prizeIconCtors?[rewardIdx.get()](null, headerIconHeight) ?? { size = headerIconHeight }
  }
}

function mkFcRatingCell(category, rowData) {
  let value = category.getValue(rowData) ?? 0.0

  let stateFlags = Watched(0)
  let key = $"{category.field}_{value}"
  let onElemState = withTooltip(stateFlags, key,
    @() {
      flow = FLOW_VERTICAL
      valign = ALIGN_TOP
      content = round_by_value(value * displayedFcRatingLbMul.get(), 0.001).tostring()
    })
  let onDetach = tooltipDetach(stateFlags)

  return @() {
    watch = displayedFcRatingLbMul
    key

    ...mkLbTextCell(category, rowData,
      category.dataType.getText(value * displayedFcRatingLbMul.get()))

    behavior = Behaviors.Button
    xmbNode = {}
    onElemState
    onDetach
  }
}

function mkFcTodayBonusCell(category, rowData) {
  let isReceived = Computed(function() {
    let updateTime = category.getValue(rowData) ?? 0
    let { start = 0, end = 0 } = fightClubSeason.get()
    if (updateTime < start)
      return false
    let updateDay = getDay(updateTime, start)
    let curTime = serverTime.get()
    if (curTime >= end)
      return getDay(end - 1, start) <= updateDay
    return getDay(curTime, start) <= updateDay
  })
  let color = rowData?.self ? localPlayerColor : defTxtColor
  return {
    size = [flex(category.relWidth), SIZE_TO_CONTENT]
    halign = ALIGN_CENTER
    vplace = ALIGN_CENTER
    children = @() {
      watch = isReceived
      size = headerIconHeight
      rendObj = ROBJ_BOX
      borderColor = color
      borderWidth = todayBonusBorderWidth
      borderRadius = todayBonusBorderWidth
      fillColor = 0
      valign = ALIGN_CENTER
      halign = ALIGN_CENTER
      children = !isReceived.get() ? null
        : {
            size = todayBonusImgSize
            rendObj = ROBJ_IMAGE
            image = Picture($"ui/gameuiskin#check.svg:{todayBonusImgSize}")
            keepAspect = true
            color
          }
    }
  }
}

let cellCtorByCategory = {
  [RANK] = mkRankCell,
  [NAME] = mkNameCell,
  [PRIZE] = mkPrizeCell,
  [FC_PRIZE] = mkPrizeCell,
}

let cellCtorByDataType = {
  [FC_RATING] = mkFcRatingCell,
  [FC_TODAY_BONUS] = mkFcTodayBonusCell,
}

let mkRow = @(categories, row) categories.map(
  @(c) (cellCtorByCategory?[c] ?? cellCtorByDataType?[c.dataType] ?? mkLbCell)(c, row))

let dots = {
  rendObj = ROBJ_TEXT
  color = defTxtColor
  halign = ALIGN_CENTER
  vplace = ALIGN_CENTER
  text = "..."
}.__update(fontTiny)

let mkDotsRow = @(categories) categories.map(@(c) {
    size = [flex(c.relWidth), SIZE_TO_CONTENT]
  }.__update(
    styleByCategory?[c] ?? {},
    c == RANK ? dots : {}
  ))

let flexGap = { size = FLEX }
let myRequirementsRow = @(emptyColor) function() {
  let res = {
    watch = [minRatingBattles, bestBattlesCount]
    size = [FLEX, lbRowHeight]
    rendObj = ROBJ_SOLID
    color = emptyColor
  }
  let count = minRatingBattles.get() - bestBattlesCount.get()
  if (count <= 0)
    return res
  return res.__update({
    color = warningBgColor
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    children = [
      flexGap
      {
        maxWidth = (saSize[0] - lbRewardsBlockWidth - lbVGap) - hdpx(150)
        rendObj = ROBJ_TEXTAREA
        behavior = Behaviors.TextArea
        text = loc("lb/needMoreBattlesForLeaderboad", { count, countText = colorize(0xFFFFFFFF, count) })
        color = defTxtColor
      }.__update(fontTiny)
      flexGap
      {
        rendObj = ROBJ_TEXTAREA
        behavior = Behaviors.TextArea
        text = "/".concat(colorize(0xFFFFFFFF, bestBattlesCount.get()), minRatingBattles.get())
        color = defTxtColor
      }.__update(fontTiny)
      flexGap
    ]
  })
}

let mkMyFcMembershipRow = @(emptyColor) function() {
  let res = {
    watch = isCurFcPurchased
    size = [FLEX, lbRowHeight]
    rendObj = ROBJ_SOLID
    color = emptyColor
  }
  if (isCurFcPurchased.get())
    return res
  return res.__update({
    color = warningBgColor
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    children = {
      size = FLEX_H
      rendObj = ROBJ_TEXTAREA
      behavior = Behaviors.TextArea
      text = loc("fightClub/needMembershipForLeaderboad")
      color = defTxtColor
      halign = ALIGN_CENTER
    }.__update(fontTiny)
  })
}

function lbTableFull(categories, lbData, selfRow, hasRewards, isFcLbV) {
  let selfIdx = selfRow?.idx ?? -1
  let startIdx = lbData?[0].idx ?? -1
  let endIdx = lbData.reduce(@(res, row) max(res, row.idx), startIdx)

  let rows = lbData.map(@(row) mkRow(categories, row))
  let dotsRow = mkDotsRow(categories)
  local myRowIdx = selfIdx - max(startIdx, 0)
  local needRequirementsRow = false
  if (rows.len() < lbPageRows)
    rows.resize(lbPageRows, null)
  if (selfIdx >= 0) {
    if (selfIdx < startIdx || startIdx < 0) {
      myRowIdx = 0
      rows.insert(0, mkRow(categories, selfRow))
      if (selfIdx + 1 < startIdx || startIdx < 0)
        rows.insert(1, dotsRow)
    }
    else if (selfIdx > endIdx) {
      if (selfIdx - 1 > endIdx)
        rows.append(dotsRow)
      myRowIdx = rows.len()
      rows.append(mkRow(categories, selfRow))
    }
  }
  else if (hasRewards) {
    rows.append(dotsRow)
    needRequirementsRow = true
  }

  let rowsChildren = rows.map(@(children, idx) {
    size = [FLEX, children == dotsRow ? lbDotsRowHeight : lbRowHeight]
    rendObj = ROBJ_BOX
    fillColor = (idx % 2) ? rowBgOddColor : rowBgEvenColor
    flow = FLOW_HORIZONTAL
    borderColor = selectColor
    borderWidth = [0, 0, 0, myRowIdx == idx ? hdpx(4) : 0]
    children
  })

  if (needRequirementsRow) {
    let rowBgColor = (rowsChildren.len() % 2) ? rowBgOddColor : rowBgEvenColor
    rowsChildren.append(isFcLbV ? mkMyFcMembershipRow(rowBgColor) : myRequirementsRow(rowBgColor))
  }

  if (rowsChildren.len() < lbPageRows + 2)
    rowsChildren.append({
      size = FLEX
      rendObj = ROBJ_SOLID
      color = (rowsChildren.len() % 2) ? rowBgOddColor : rowBgEvenColor
    })

  return {
    key = categories
    size = [FLEX, lbTableHeight]
    vplace = ALIGN_TOP
    flow = FLOW_VERTICAL
    children = [
       {
         ...lbHeaderBg
         children = mkLbHeaderRow(categories, styleByCategory)
       }
       {
         size = FLEX
         flow = FLOW_VERTICAL
         children = rowsChildren
       }
    ]
    animations = wndSwitchAnim
  }
}

let waitLeaderBoard = {
  key = {}
  size = FLEX
  rendObj = ROBJ_SOLID
  color = bgColor
  vplace = ALIGN_CENTER
  hplace = ALIGN_CENTER
  halign = ALIGN_CENTER
  flow  = FLOW_VERTICAL
  gap = hdpx(50)
  children = [
    {
      size = const [hdpx(1200), SIZE_TO_CONTENT]
      rendObj = ROBJ_TEXTAREA
      behavior = Behaviors.TextArea
      halign = ALIGN_CENTER
      text = loc("wait/leaderboard")
      color = defTxtColor
    }.__update(fontSmall)
    spinner
  ]
  animations = [spinnerOpacityAnim]
}

let lbErrorMsg = @(text) {
  size = FLEX
  rendObj = ROBJ_SOLID
  color = bgColor
  children = {
    key = text
    size = const [hdpx(1100), SIZE_TO_CONTENT]
    rendObj = ROBJ_TEXTAREA
    behavior = Behaviors.TextArea
    vplace = ALIGN_CENTER
    hplace = ALIGN_CENTER
    halign = ALIGN_CENTER
    text
    color = defTxtColor
    animations = [spinnerOpacityAnim]
  }.__update(fontSmall)
}

let lbRewardsWarning = {
  size = [lbRewardsBlockWidth, SIZE_TO_CONTENT]
  margin = hdpx(10)
  rendObj = ROBJ_TEXTAREA
  behavior = Behaviors.TextArea
  halign = ALIGN_LEFT
  text = loc("lb/warning/rewards")
  color = defTxtColor
}.__update(fontTiny)

function lbNoDataMsg() {
  let textsList = [loc(!isFcLb.get() || isCurFcPurchased.get() ? "leaderboard/noLbData" : "fightClub/noLbData.needMembership")]
  let count = minRatingBattles.get() - bestBattlesCount.get()
  if (count > 0)
    textsList.append(loc("lb/needMoreBattlesForLeaderboad", { count, countText = colorize(0xFFFFFFFF, count) }))
  return lbErrorMsg("\n\n".join(textsList))
    .__update({ watch = [minRatingBattles, bestBattlesCount, isFcLb, isCurFcPurchased] })
}

let lbRightHeader = @() {
  watch = [hasBestBattles, isGamepad, isInSquadChat]
  size = FLEX_V
  flow = FLOW_HORIZONTAL
  gap = gcSeparatorWithGap
  valign = ALIGN_CENTER
  children = [
    isInSquadChat.get() ? squadChatBtn : null
    !hasBestBattles.get() ? null
      : isGamepad.get() ? {
          hotkeys = [[
            "^J:LT",
            loc("lb/bestBattles"),
            @() isLbBestBattlesOpened.set(true)
          ]]
        }
      : mkCustomButton(
          {
            size = statImageSize
            rendObj = ROBJ_IMAGE
            image = Picture($"ui/gameuiskin#menu_stats.svg:{statImageSize}:P")
            keepAspect = true
          },
          @() isLbBestBattlesOpened.set(true),
          mergeStyles(COMMON,
          {
            ovr = { minWidth = hdpx(80), size = const [hdpx(95), hdpx(72)] }
            hotkeys = ["^J:X | Enter"]
          }))
  ]
}

let content = @() {
  watch = [curLbCfg, curLbData, curLbSelfRow, isLbRequestInProgress, curLbErrName, hasCurLbRewards, isFcLb]
  size = [isFcLb.get() ? fcTableWidth : FLEX, FLEX]
  flow = FLOW_VERTICAL
  children = [
    isFcLb.get() ? fcChoiceTabs(tabsPaginator) : lbTabs
    separatorLine
    curLbCfg.get() != null && (curLbData.get()?.len() ?? 0) > 0
        ? lbTableFull(curLbCfg.get().categories, curLbData.get(), curLbSelfRow.get(), hasCurLbRewards.get(), isFcLb.get())
      : isLbRequestInProgress.get() ? waitLeaderBoard
      : curLbErrName.get() == null ? lbNoDataMsg
      : lbErrorMsg(loc($"error/{curLbErrName.get()}"))
  ]
}

let lbScene = {
  key = {}
  size = FLEX
  padding = [0, saBordersRv[1]]

  function onAttach() {
    lbPage.set(0)
    isRefreshLbEnabled.set(true)
    actualizeStats()
    if (curLbId.get() == null)
      curLbId.set(lbCfgOrdered.findvalue(@(c) c?.campaign == curCampaign.get())?.id
        ?? lbCfgOrdered.findvalue(@(_) true)?.id)
  }
  onDetach = @() isRefreshLbEnabled.set(false)

  children = [
    @() {
      watch = isFcLb
      children = isFcLb.get() ? fcTimerBlock : timerBlock
    }
    @() {
      watch = [hasCurLbRewards, isFcLb]
      size = FLEX
      flow = FLOW_HORIZONTAL
      gap = lbVGap
      children = [
        {
          size = FLEX
          halign = ALIGN_CENTER
          children = content
        }
        !hasCurLbRewards.get() || isFcLb.get() ? null
          : {
              pos = [0, selLineSize]
              flow = FLOW_VERTICAL
              children = [
                paginatorBlock
                hasCurLbRewards.get() ? lbRewardsBlock : lbRewardsWarning
              ]
            }
      ]
    }
  ]

  animations = wndSwitchAnim
}

return {
  lbScene
  lbRightHeader
}