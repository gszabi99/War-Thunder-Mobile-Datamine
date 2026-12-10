from "%globalsDarg/darg_library.nut" import *
from "math" import ceil
from "%sqstd/string.nut" import utf8ToUpper
from "%sqstd/platform.nut" import is_pc
from "%sqstd/timers.nut" import debounce
from "%appGlobals/pServer/pServerApi.nut" import clansLookupInProgress, clanInfoInProgress
from "%rGui/clans/clanState.nut" import searchClanName, closeClanSearch, openClanCreate, isClanSearchOpen,
  openClanFilters, openClanInfo, lookupClans, foundedClans, searchClanNameCleared,
  clansHasMore, foundedClansPage as curPage, lookupMoreClans
from "%rGui/clans/components/clanShortInfoRow.nut" import mkClanShortInfoRow
from "%rGui/clans/currentClanState.nut" import currentClanId, NO_CLAN_ID
from "%rGui/clans/lastClanRewardsBtn.nut" import lastClanRewardsBtn
from "%rGui/components/buttonStyles.nut" import defButtonHeight
from "%rGui/components/backButton.nut" import backButton
from "%rGui/components/gradientDefComps.nut" import headerGradientBg
from "%rGui/components/pannableArea.nut" import verticalPannableAreaCtor
from "%rGui/components/paginator.nut" import mkPaginatorNoLast, paginatorHeight
from "%rGui/components/textButton.nut" import textButtonPrimary
from "%rGui/components/textInput.nut" import floatingTextInput
from "%rGui/components/spinner.nut" import mkSpinner
from "%rGui/navState.nut" import registerScene
from "%rGui/style/backgrounds.nut" import bgShaded
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim, mkPressTransitionScale
from "%rGui/style/stdColors.nut" import hoverColor


const onChangeDelay = 0.8 
const wndPadding = hdpx(50)
const searchIconSize = hdpx(50)
const filterIconSize = hdpx(40)
const textInputHeight = hdpx(80)
const contentBorderColor = 0xFF030C13
const contentInsets = [0, hdpx(20), hdpx(20), hdpx(20)]
const rowBgOddColor = 0x60000000
const rowBgEvenColor = 0x60141414
const clanRowHeight = hdpx(90)
let clanListHeightMax = saSize[1] - wndPadding * 4 - paginatorHeight
let clanListHeightMin = clanListHeightMax - defButtonHeight
let clansInPage = max(1, ((clanListHeightMin - contentInsets[2]) / clanRowHeight).tointeger())

let lastPage = Computed(function() {
  let pages = ceil(foundedClans.get().len().tofloat() / clansInPage).tointeger()
  return max(0, pages - (clansHasMore.get() ? 2 : 1))
})
lastPage.subscribe(@(last) curPage.get() > last ? curPage.set(last) : null)

let needMoreClans = keepref(Computed(@() clansHasMore.get() && curPage.get() >= lastPage.get()
  && !clansLookupInProgress.get()))
needMoreClans.subscribe(@(v) v ? lookupMoreClans() : null)
let pageClans = Computed(function() {
  let start = clansInPage * curPage.get()
  return foundedClans.get().slice(start, start + clansInPage)
})

let lookupClansDebounced = debounce(lookupClans, onChangeDelay)
searchClanNameCleared.subscribe(@(_) is_pc ? lookupClansDebounced() : lookupClans())

let searchIcon = {
  size = searchIconSize
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#btn_search.svg:{searchIconSize}:P")
  color = 0xFFFFFFFF
}

function mkInputIcon(img, onClick) {
  let sf = Watched(0)

  return @() {
    watch = sf
    behavior = Behaviors.Button
    size = filterIconSize
    onClick
    onElemState = @(s) sf.set(s)
    rendObj = ROBJ_IMAGE
    image = Picture($"ui/gameuiskin#{img}.svg:{filterIconSize}:P")
    color = sf.get() & S_HOVER ? hoverColor : 0xFFFFFFFF
    ...mkPressTransitionScale(sf.get(), 0.9)
  }
}

let filterIcon = mkInputIcon("filter_icon", openClanFilters)
let refreshIcon = mkInputIcon("btn_trash_return", lookupClans)

let searchBlock = floatingTextInput(searchClanName, {
  ovr = {
    size = const [FLEX, textInputHeight]
    fillColor = contentBorderColor
  }
  placeholder = loc("input/serach_by_name")
  mkEditContent = @(_, inputComp) {
    size = FLEX
    valign = ALIGN_CENTER
    flow = FLOW_HORIZONTAL
    gap = hdpx(50)
    children = [
      searchIcon
      inputComp
      filterIcon
      refreshIcon
    ]
  }
})

let pannableAreaMax = verticalPannableAreaCtor(clanListHeightMax, [0, 0])
let pannableAreaMin = verticalPannableAreaCtor(clanListHeightMin, [0, 0])
let pannableAreaW = Computed(@() currentClanId.get() == NO_CLAN_ID ? pannableAreaMin
  : pannableAreaMax)

let mkClansTable = @() @() {
  watch = pannableAreaW
  size = FLEX
  children = pannableAreaW.get()(@() {
    watch = pageClans
    rendObj = ROBJ_BOX
    size = FLEX_H
    flow = FLOW_VERTICAL
    borderColor = contentBorderColor
    borderWidth = contentInsets
    padding = contentInsets
    children = pageClans.get().len() == 0 ? null
      : pageClans.get().map(@(clan, idx) {
          size = const [FLEX, clanRowHeight]
          rendObj = ROBJ_SOLID
          color = idx % 2 == 0 ? rowBgEvenColor : rowBgOddColor
          flow = FLOW_HORIZONTAL
          valign = ALIGN_CENTER
          behavior = Behaviors.Button
          onClick = @() openClanInfo(clan)
          children = mkClanShortInfoRow(clan)
        })
  })
}

let lookupInProgress = Computed(@() clansLookupInProgress.get() || clanInfoInProgress.get().len() > 0)

let header = headerGradientBg([
  backButton(closeClanSearch)
  {
    rendObj = ROBJ_TEXT
    text = loc("clans/search/desc")
    ...fontBigShaded
  }
])

function searchClanWnd() {
  let clansTable = mkClansTable()
  let searchSpinner = mkSpinner(hdpx(100), { hplace = ALIGN_CENTER, margin = const [hdpx(100), 0, 0, 0] })

  return {
    ...bgShaded
    key = {}
    size = FLEX
    flow = FLOW_VERTICAL
    padding = saBordersRv
    children = [
      header
      searchBlock
      @() {
        watch = [foundedClans, lookupInProgress]
        size = FLEX
        children = foundedClans.get().len() > 0 ? clansTable
          : lookupInProgress.get() ? searchSpinner
          : {
              rendObj = ROBJ_TEXT
              padding = wndPadding
              text = loc("contacts/searchNotFound")
              ...fontSmallShaded
            }
      }
      mkPaginatorNoLast(curPage, lastPage)
      @() {
        watch = currentClanId
        hplace = ALIGN_RIGHT
        flow = FLOW_HORIZONTAL
        gap = hdpx(40)
        children = [
          lastClanRewardsBtn
          currentClanId.get() != NO_CLAN_ID ? null 
            : textButtonPrimary(utf8ToUpper(loc("msgbox/btn_createNew")), openClanCreate)
        ]
      }
    ]
    animations = wndSwitchAnim
  }
}

registerScene("searchClanWnd", searchClanWnd, closeClanSearch, isClanSearchOpen)
