from "%globalsDarg/darg_library.nut" import *
from "dagor.workcycle" import deferOnce
from "%appGlobals/loginState.nut" import isAuthorized
from "%rGui/components/backButton.nut" import backButton
from "%rGui/components/gradientDefComps.nut" import headerGradientWithRightBlock, headerHeightInSafeArea, headerMargin
from "%rGui/components/pannableArea.nut" import verticalPannableAreaCtor
from "%rGui/components/scrollArrows.nut" import mkScrollArrow, scrollArrowImageSmall
from "%rGui/navState.nut" import registerScene
import "%rGui/options/mkChildrenOptions.nut" as mkChildrenOptions
import "%rGui/options/mkOption.nut" as mkOption
import "%rGui/options/mkOptionsTabs.nut" as mkOptionsTabs
from "%rGui/options/optionsStyle.nut" import contentOffset, minContentOffset, contentWidth, tabW
from "%rGui/squad/squadChatBtn.nut" import squadChatBtn
from "%rGui/style/backgrounds.nut" import bgShadedDark
from "%rGui/style/listConst.nut" import tabExtraWidth
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim


const backButtonHeight = hdpx(60)
const gapBackButton = hdpx(50)
const pageBlocksGap = hdpx(30)
let topAreaSize = saBorders[1] + backButtonHeight + gapBackButton
let gradientHeightBottom = saBorders[1]
let gradientHeightTop = min(topAreaSize, gradientHeightBottom)

let scrollHandler = ScrollHandler()

let mkVerticalPannableArea = verticalPannableAreaCtor(sh(100),
  [gradientHeightTop, gradientHeightBottom],
  [topAreaSize, gradientHeightBottom])

let mkTabsVerticalPannableArea = verticalPannableAreaCtor(
  sh(100) - topAreaSize + pageBlocksGap,
  [pageBlocksGap, gradientHeightBottom])

let scrollArrowsBlock = {
  size = [SIZE_TO_CONTENT, saSize[1] + saBorders[1]]
  hplace = ALIGN_CENTER
  pos = [0, -topAreaSize + saBorders[1] / 2]
  children = [
    mkScrollArrow(scrollHandler, MR_T, scrollArrowImageSmall)
    mkScrollArrow(scrollHandler, MR_B, scrollArrowImageSmall)
  ]
}

function mkOptionsScene(sceneId, tabs, isOpened = null, tabIdToOpen = null, headerComp = null,
    tabsPannableOvr = {}, bgShade = bgShadedDark, close = null) {
  isOpened = isOpened ?? mkWatched(persist, $"{sceneId}_isOpened", false)
  tabIdToOpen = tabIdToOpen ?? Watched(null)
  let findTabIdxById = @(pageId) pageId == null ? null
    : tabs.findindex(@(v) v?.id == pageId && (v?.isVisible.get() ?? true))
  let curTabIdx = mkWatched(persist, $"{sceneId}_curTabIdx", findTabIdxById(tabIdToOpen.get()) ?? 0)
  close = close ?? @() isOpened.set(false)
  let backBtn = backButton(close)
  isAuthorized.subscribe(@(_) close())

  let resetCurTabIdx = @() curTabIdx.set(tabs.findindex(@(t) t?.isVisible.get() ?? true))

  foreach(idx, tab in tabs) {
    let { isVisible = null } = tab
    if (isVisible == null)
      continue
    let tabIdx = idx
    isVisible.subscribe(@(v) v || tabIdx != curTabIdx.get() ? null : resetCurTabIdx())
    if (tabIdx == curTabIdx.get() && !isVisible.get())
      resetCurTabIdx()
  }

  let clearTabIdToOpen = @() tabIdToOpen.set(null)
  function setTabById(id) {
    if (id == null)
      return
    let idx = findTabIdxById(id)
    if (idx != null && (tabs[idx]?.isVisible.get() ?? true))
      curTabIdx.set(idx)
    deferOnce(clearTabIdToOpen)
  }
  tabIdToOpen.subscribe(setTabById)
  curTabIdx.subscribe(@(_) scrollHandler.scrollToY(0))

  function curOptionsContent() {
    let tab = tabs?[curTabIdx.get()]
    let { isFullWidth = false } = tab
    return (tab?.content ?? tab?.contentCtor)
      ? {
          watch = curTabIdx
          key = tab
          size = [isFullWidth ? FLEX : contentWidth, FLEX]
          margin = [0, 0, 0, isFullWidth ? minContentOffset : contentOffset]
          flow = FLOW_VERTICAL
          children = tab?.content ?? tab?.contentCtor()
          animations = wndSwitchAnim
        }
      : {
          watch = curTabIdx
          size = FLEX
          children = tab?.childrenTabs
            ? mkChildrenOptions(tab?.childrenTabs)
            : [
                mkVerticalPannableArea(
                  {
                    pos = [contentOffset, 0]
                    key = tab
                    size = [contentWidth, SIZE_TO_CONTENT]
                    flow = FLOW_VERTICAL
                    halign = ALIGN_CENTER
                    children = tab?.options.filter(@(v) v != null).map(mkOption)
                    animations = wndSwitchAnim
                  },
                  { size = [saSize[0] - tabW, sh(100)] },
                  { behavior = [ Behaviors.Pannable, Behaviors.ScrollEvent ], scrollHandler })
                scrollArrowsBlock
              ]
        }
  }

  let tabsList = mkTabsVerticalPannableArea(
    mkOptionsTabs(tabs, curTabIdx),
    { size = [tabW, sh(100) - topAreaSize] }.__merge(tabsPannableOvr),
    { behavior = [ Behaviors.Pannable, Behaviors.ScrollEvent ], scrollHandler }
  )

  let content = {
    key = {}
    size = FLEX
    padding = saBordersRv

    function onAttach() {
      if (curTabIdx.get() not in tabs || !(tabs[curTabIdx.get()]?.isVisible.get() ?? true))
        resetCurTabIdx()
    }

    children = [
      {
        size = FLEX
        padding = [headerHeightInSafeArea + headerMargin, 0, 0, 0]
        children = {
          size = [saSize[0] + tabExtraWidth, FLEX]
          pos = [-tabExtraWidth, 0]
          flow = FLOW_HORIZONTAL
          children = [
            tabsList
            curOptionsContent
          ]
        }
      }
      headerComp ?? headerGradientWithRightBlock(backBtn, squadChatBtn)
    ]
    animations = wndSwitchAnim
  }

  let optionsScene = bgShade == null ? content
    : bgShade.__merge(content)
  registerScene(sceneId, optionsScene, close, isOpened)

  return function(pageId = null) {
    setTabById(pageId)
    isOpened.set(true)
  }
}
return {
  mkOptionsScene
  mkVerticalPannableArea
  topAreaSize
  gradientHeightBottom
}