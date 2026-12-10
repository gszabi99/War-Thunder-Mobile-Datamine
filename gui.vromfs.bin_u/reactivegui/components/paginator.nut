from "%globalsDarg/darg_library.nut" import *
from "%rGui/components/circleBtn.nut" import mkCircleBtn, circleBtnStyles
from "%rGui/style/stdColors.nut" import localPlayerColor, hoverColor, textColor
from "%rGui/style/stdAnimations.nut" import mkPressTransitionScale


const defPageColor = 0xFFC0C0C0
const paginatorHeight = evenPx(60)
const curPageGap = hdpx(20)
const pageListGap = hdpx(5)
const pageSlotWidth = hdpx(60)

let mkPageListWidth = @(slots) slots * pageSlotWidth + (slots - 1) * pageListGap
let minPageListWidth = mkPageListWidth(7) 
let minPageListWidthNoLast = mkPageListWidth(5) 

let transitions = [{ prop = AnimProp.scale, duration = 0.2, easing = InOutQuad }]

let pageText = @(text, color) {
  rendObj = ROBJ_TEXT
  text
  color,
  ...fontSmall
}

let underline = @(color) {
  size = const [FLEX, hdpx(5)]
  rendObj = ROBJ_SOLID
  color
}

let pageContainer = @(children, ovr) {
  size = [SIZE_TO_CONTENT, paginatorHeight]
  minWidth = pageSlotWidth
  padding = [0, hdpx(10)]
  valign = ALIGN_CENTER
  halign = ALIGN_CENTER
  children = {
    flow = FLOW_VERTICAL
    children
  }
  transform = {}
  transitions,
  ...ovr
}

let dots = pageContainer([
    pageText("...", defPageColor)
    underline(0)
  ],
  { key = {}, padding = 0 })

let mkCurPage = @(page) pageContainer(
  [
    pageText(page, textColor)
    underline(textColor)
  ],
  { key = page })

function mkPage(page, onClick, color) {
  let stateFlags = Watched(0)
  return @() pageContainer(
    [
      pageText(page, stateFlags.get() & S_HOVER ? hoverColor : color)
      underline(stateFlags.get() & S_HOVER ? hoverColor : 0)
    ],
    {
      watch = stateFlags
      key = page

      behavior = Behaviors.Button
      sound = { click  = "click" }
      onElemState = @(sf) stateFlags.set(sf)
      onClick,
      ...mkPressTransitionScale(stateFlags.get(), 0.8)
    })
}

function mkArrowBtn(needRotate = false, height = paginatorHeight) {
  let style = freeze({ ...circleBtnStyles.COMMON, size = height })
  let inactiveStyle = freeze({ ...circleBtnStyles.INACTIVE, size = height })

  let contentSize = height * 0.5
  let arrowComp = {
    pos = [(needRotate ? -1 : 1) * contentSize * 0.1, 0],
    transform = { rotate = needRotate ? 0 : 180 }
    size = [contentSize * 0.5, contentSize]
    rendObj = ROBJ_VECTOR_CANVAS
    lineWidth = hdpxi(1)
    fillColor = 0xFFFFFFFF
    commands = [[VECTOR_POLY, 0, 50, 100, 100, 100, 0]]
  }

  return @(onClick, isEnabled) isEnabled
    ? mkCircleBtn(arrowComp, onClick, style)
    : mkCircleBtn(arrowComp, @() null, inactiveStyle)
}

let prevBtn = mkArrowBtn(true)
let nextBtn = mkArrowBtn()

let mkPaginatorRow = @(watch, children, ovr, height = paginatorHeight) {
  watch
  size = [SIZE_TO_CONTENT, height]
  valign = ALIGN_CENTER
  hplace = ALIGN_CENTER
  gap = pageListGap
  flow = FLOW_HORIZONTAL
  children,
  ...ovr
}

function mkPageListRow(watch, curPage, last, pages, listWidth, ovr) {
  let cur = curPage.get()
  return mkPaginatorRow(watch,
    [
      prevBtn(@() curPage.set(cur - 1), cur > 0)
      mkPaginatorRow(null, pages, { minWidth = listWidth, halign = ALIGN_CENTER })
      nextBtn(@() curPage.set(cur + 1), cur < last)
    ],
    ovr)
}


let mkPaginator = @(curPage, lastPage, myPage = Watched(-1), ovr = {}) function() {
  let watch = [curPage, lastPage, myPage]
  if (lastPage.get() >= 0 && lastPage.get() < 1)
    return { watch, ...ovr }

  let cur = curPage.get()
  let my = myPage.get()
  let last = lastPage.get() >= 0 ? lastPage.get() : max(cur, 1) + 1
  let isMyPageListed = my <= last

  let pages = []
  for (local i = 0; i <= last; i++) {
    let page = i
    let onClick = @() curPage.set(page)
    if (i == cur)
      pages.append(mkCurPage(i + 1))
    else if ((cur - 1 <= i && i <= cur + 1)       
        || (i == my)                         
        || (i == 0)                          
        || i == last)                        
      pages.append(mkPage(i + 1, onClick, my == i ? localPlayerColor : defPageColor))
    else {
      pages.append(dots)
      if (isMyPageListed && i < my && (my < cur || i > cur))
        i = my - 1
      else if (i < cur)
        i = cur - 2
      else
        i = last - 1
    }
  }

  return mkPageListRow(watch, curPage, last, pages, minPageListWidth, ovr)
}

let mkPaginatorNoLast = @(curPage, lastPage, ovr = {}) function() {
  let watch = [curPage, lastPage]
  let last = lastPage.get()
  if (last < 1)
    return { watch, ...ovr }

  let cur = curPage.get()
  let from = max(cur - 1, 0)
  let to = min(cur + 1, last)
  let pages = []
  if (from > 0)
    pages.append(mkPage(1, @() curPage.set(0), defPageColor))
  if (from > 1)
    pages.append(dots)
  for (local i = from; i <= to; i++) {
    let page = i
    pages.append(i == cur ? mkCurPage(i + 1) : mkPage(i + 1, @() curPage.set(page), defPageColor))
  }

  return mkPageListRow(watch, curPage, last, pages, minPageListWidthNoLast, ovr)
}

let mkDefaultIndicator = @(pageIdx) {
  minWidth = paginatorHeight
  halign = ALIGN_CENTER
  children = pageText(pageIdx + 1, textColor)
}

let mkPaginatorCurPage = @(curPage, lastPage, ovr = {}, height = paginatorHeight, indicatorCtor = mkDefaultIndicator,
  onClickCtor = null)
function() {
  let watch = [curPage, lastPage]
  if (lastPage.get() >= 0 && lastPage.get() < 1)
    return { watch, ...ovr }

  let cur = curPage.get()
  let last = lastPage.get() >= 0 ? lastPage.get() : max(cur, 1) + 1

  let clickCtor = onClickCtor != null ? onClickCtor : @(val) curPage.set(val)

  return mkPaginatorRow(watch,
    [
      mkArrowBtn(true, height)(@() clickCtor(cur - 1), cur != null && cur > 0)
      indicatorCtor(cur)
      mkArrowBtn(false, height)(@() clickCtor(cur + 1), cur != null && cur < last)
    ],
    { gap = curPageGap, ...ovr },
    height)
}

return {
  paginatorHeight
  curPageGap
  mkPaginator
  mkPaginatorNoLast
  mkPaginatorCurPage
}