from "%globalsDarg/darg_library.nut" import *
from "matching.errors" import INVALID_USER_ID
from "math" import round
from "%sqstd/math.nut" import round_by_value
from "%appGlobals/timeToText.nut" import secondsToHoursLoc
from "%appGlobals/userstats/serverTime.nut" import serverTime
from "%rGui/components/paginator.nut" import mkPaginator
from "%rGui/components/timerBlock.nut" import mkTimerBlock
from "%rGui/contacts/contact.nut" import validateNickNames
from "%rGui/fightClub/fightClubState.nut" import fcTimerEnd, fcTimerLabel, isCurFcPurchased, curFc, curFcId
from "%rGui/fightClub/fcChoiceTabs.nut" import fcChoiceTabs, separatorLine
from "%rGui/leaderboard/lbCategory.nut" import NAME, FC_RATING_DIFF, FC_ACTION, FC_RATING_DIFF_TIME
from "%rGui/leaderboard/lbCommonCells.nut" import defTxtColor, styleByCategory, mkLbTextCell, mkNameCell
from "%rGui/leaderboard/lbStyle.nut" import lbRowHeight, rowBgOddColor, rowBgEvenColor, lbPageRowsNoDots,
  lbTableHeightNoDots
from "%rGui/leaderboard/mkLbHeaderRow.nut" import mkLbHeaderRow, lbHeaderBg
from "%rGui/mainMenu/gamercard.nut" import withGcChat
from "%rGui/tooltip.nut" import withTooltip, tooltipDetach
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim
from "%rGui/style/stdColors.nut" import commonTextColor, goodTextColor2, badTextColor2


const fcTableWidth = hdpx(1500)
const diffIconSize = evenPx(32)
const diffTextMinWidth = hdpx(80)
const diffTextGap = hdpx(5)
const headerGap = hdpx(16)
const rowPadding = [0, hdpx(60), 0, 0]
const starSize = hdpxi(24)

let categories = [ FC_RATING_DIFF, FC_ACTION, NAME, FC_RATING_DIFF_TIME ]

let actionLocId = {
  "initial"           : "fightClubHistory/initial",
  "prevSeason"        : "fightClubHistory/prevSeason",
  "newDay"            : "fightClubHistory/newDay",
  "kill"              : "fightClubHistory/kill",
  "kill.earlyLeave"   : "fightClubHistory/kill",
  "death"             : "fightClubHistory/death",
  "death.earlyLeave"  : "fightClubHistory/death",
}

let isHistoryAttached = Watched(false)
let curPage = Watched(0)
let lastPage = Computed(@() max(0, ((curFc.get()?.history.len() ?? 0) - 1) / lbPageRowsNoDots))
let curPageLogs = Computed(function() {
  if (!isHistoryAttached.get())
    return []
  let { history = [] } = curFc.get()
  let offset = history.len() - curPage.get() * lbPageRowsNoDots
  return history.slice(max(0, offset - lbPageRowsNoDots), max(0, offset))
      .reverse()
})
let hasLogs = Computed(@() curPageLogs.get().len() > 0)

curPageLogs.subscribe(function(v) {
  if (v.len() == 0)
    return
  let list = v.reduce(@(res, l) res.$rawset(l.userId, true), {})
  list.$rawdelete(INVALID_USER_ID)
  if (list.len() > 0)
    validateNickNames(list.reduce(@(res, _, id) res.append(id.tostring()), []))
})

curFcId.subscribe(@(_) curPage.set(0))
lastPage.subscribe(@(v) curPage.set(min(v, curPage.get())))

let styleByCategoryExt = {
  ...styleByCategory,
  [FC_ACTION] = { halign = ALIGN_LEFT },
  [FC_RATING_DIFF_TIME] = { halign = ALIGN_RIGHT },
}

let mkLbCell = @(category, rowData) mkLbTextCell(category, rowData, category.getText(rowData))

let withSign = @(v) v > 0 ? $"+{v}" : v.tostring()

function mkRatingDiffCell(category, rowData) {
  let { diff } = rowData
  let stateFlags = Watched(0)
  let key = $"value_{diff}"
  let onElemState = withTooltip(stateFlags, key,
    @() {
      flow = FLOW_VERTICAL
      valign = ALIGN_TOP
      content = withSign(round_by_value(diff, 0.001))
    })
  let onDetach = tooltipDetach(stateFlags)
  return {
    size = [flex(category.relWidth), SIZE_TO_CONTENT]
    key
    halign = ALIGN_CENTER
    vplace = ALIGN_CENTER

    behavior = Behaviors.Button
    xmbNode = {}
    onElemState
    onDetach

    flow = FLOW_HORIZONTAL
    gap = diffTextGap
    children = [
      {
        size = [diffTextMinWidth, SIZE_TO_CONTENT]
        halign = ALIGN_RIGHT
        children = {
          rendObj = ROBJ_TEXT
          color = defTxtColor
          text = withSign(round(diff))
          ...fontTinyShaded
        }
      }
      {
        size = diffIconSize
        rendObj = diff == 0 ? null : ROBJ_IMAGE
        image = Picture($"ui/gameuiskin#scroll_down.svg:{diffIconSize}")
        color = diff > 0 ? goodTextColor2 : badTextColor2
        keepAspect = true
        transform = diff > 0 ? { rotate = 180 } : null
      }
    ]

    ...styleByCategoryExt?[category]
  }
}

function mkLogTimeCell(category, rowData) {
  let timeLeft = Computed(@() rowData.time <= 0 ? ""
    : secondsToHoursLoc(serverTime.get() - rowData.time))
  return @() {
    watch = timeLeft
    ...mkLbTextCell(category, rowData, timeLeft.get(), styleByCategoryExt)
  }
}

let cellCtorByCategory = {
  [NAME] = @(category, rowData) rowData.userId == INVALID_USER_ID ? mkLbTextCell(category, rowData, "")
    : mkNameCell(category, rowData, rowData.userId.tostring()),
  [FC_RATING_DIFF] = mkRatingDiffCell,
  [FC_RATING_DIFF_TIME] = mkLogTimeCell,
  [FC_ACTION] = @(category, rowData) {
    ...mkLbTextCell(category, rowData, rowData.action in actionLocId ? loc(actionLocId[rowData.action]) : "???",
      styleByCategoryExt)
    rendObj = ROBJ_TEXTAREA
    behavior = Behaviors.TextArea
  },
}

let noRatingsMsg = {
  size = FLEX
  rendObj = ROBJ_SOLID
  color = rowBgOddColor
  children = @() {
    watch = isCurFcPurchased
    size = const [hdpx(1100), SIZE_TO_CONTENT]
    rendObj = ROBJ_TEXTAREA
    behavior = Behaviors.TextArea
    vplace = ALIGN_CENTER
    hplace = ALIGN_CENTER
    halign = ALIGN_CENTER
    text = loc(isCurFcPurchased.get() ? "fightClub/ratingHistory/empty" : "fightClub/noMembershipYet")
    color = commonTextColor
  }.__update(fontSmall)
}

let headerRow = {
  ...lbHeaderBg
  padding = rowPadding
  children = mkLbHeaderRow(categories, styleByCategoryExt)
}

let historyRows = @() {
  watch = curPageLogs
  size = FLEX_H
  flow = FLOW_VERTICAL
  children = array(lbPageRowsNoDots).map(function(_, idx) {
    let row = curPageLogs.get()?[idx]
    return {
      size = const [FLEX, lbRowHeight]
      padding = rowPadding
      rendObj = ROBJ_SOLID
      color = (idx % 2) ? rowBgOddColor : rowBgEvenColor
      flow = FLOW_HORIZONTAL
      children = row == null ? null
        : categories.map(@(c) (cellCtorByCategory?[c] ?? mkLbCell)(c, row))
    }
  })
}

let tabContent = @() {
  watch = hasLogs
  size = [FLEX, lbTableHeightNoDots]
  flow = FLOW_VERTICAL
  children = !hasLogs.get() ? noRatingsMsg
    : [
        headerRow
        historyRows
      ]
}

let paginatorBlock = {
  size = [flex(2), FLEX]
  flow = FLOW_HORIZONTAL
  halign = ALIGN_RIGHT
  valign = ALIGN_CENTER
  children = mkPaginator(curPage, lastPage)
}

let wndContent = {
  size = [fcTableWidth, FLEX]
  hplace = ALIGN_CENTER
  flow = FLOW_VERTICAL
  children = [
    fcChoiceTabs(paginatorBlock)
    separatorLine
    tabContent
  ]
}

let headerText = @(text) {
  rendObj = ROBJ_TEXT
  text
  ...fontTinyAccentedShaded
}

let starIcon = {
  size = starSize
  rendObj = ROBJ_VECTOR_CANVAS
  commands = const [
    [VECTOR_INNER_LINE],
    [VECTOR_POLY, 50, 2, 62, 39, 100, 39, 69, 61, 81, 98,
      50, 75, 19, 98, 31, 61, 0, 39, 38, 39]
  ]
}

let fcHistoryHeader = withGcChat(@() {
  watch = curFc
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = headerGap
  children = [
    headerText(loc("lb/current_rating"))
    starIcon
    headerText(roundForUi((curFc.get()?.rating ?? 0)))
  ]
})

let fcHistoryScene = {
  key = {}
  size = FLEX
  padding = [0, saBordersRv[1]]
  onAttach = @() isHistoryAttached.set(true)
  onDetach = @() isHistoryAttached.set(false)

  children = [
    mkTimerBlock(fcTimerEnd, {}, {}, fcTimerLabel)
    wndContent
  ]

  animations = wndSwitchAnim
}

return {
  fcHistoryScene
  fcHistoryHeader
}