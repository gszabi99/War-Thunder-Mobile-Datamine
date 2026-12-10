from "%globalsDarg/darg_library.nut" import *
from "dagor.workcycle" import defer
from "%rGui/chat/chatPkg.nut" import mkChatTextInput, mkChatLog, msgListGap
from "%rGui/components/animGrowLines.nut" import mkAnimGrowLinesFromRectToWnd, growLineWidth
from "%rGui/style/stdColors.nut" import selectColor
from "%rGui/components/modalWindows.nut" import addModalWindow, removeModalWindow
from "%rGui/squad/squadChatState.nut" import squadChatId


const WND_UID = "squad_chat_wnd"

let wndSize = [hdpx(1150), hdpx(800)]
const wndMargin = hdpx(40)

let openParams = mkWatched(persist, "openParams", null)
let wndAABB = Watched(null)

let close = @() openParams.set(null)
openParams.subscribe(@(_) wndAABB.set(null))
squadChatId.subscribe(@(v) v == null ? close() : null)

let wndKey = {}
let frame = {
  size = FLEX
  rendObj = ROBJ_FRAME
  borderWidth = growLineWidth
  color = selectColor
}

let mkWindow = @(hasFrame) {
  key = wndKey
  size = wndSize
  onAttach = @() defer(@() wndAABB.set(gui_scene.getCompAABBbyKey(wndKey)))
  children = [
    @() {
      watch = squadChatId
      size = FLEX
      padding = [0, msgListGap, msgListGap, msgListGap]
      stopMouse = true
      rendObj = ROBJ_SOLID
      color = 0x80202020
      flow = FLOW_VERTICAL
      children = [
        mkChatLog(squadChatId.get(), wndSize[0] - 2 * msgListGap, loc("squad/chat"))
        mkChatTextInput(squadChatId.get(), close)
      ]
    }
    hasFrame ? frame : null
  ]
}

function calcWndPlacement(rect) {
  let { r, l, t, b } = rect
  let w = wndSize[0]
  let h = wndSize[1]
  let minX = saBorders[0]
  let maxX = sw(100) - saBorders[0]
  let minY = saBorders[1]
  let maxY = sh(100) - saBorders[1]
  let x = clamp((l + r) / 2 - w / 2, minX, maxX - w)
  let y = clamp((t + b) / 2 - h / 2, minY, maxY - h)

  if (t - wndMargin - h >= minY)
    return { pos = [x, t - wndMargin - h], isLinked = true }
  if (b + wndMargin + h <= maxY)
    return { pos = [x, b + wndMargin], isLinked = true }
  if (r + wndMargin + w <= maxX)
    return { pos = [r + wndMargin, y], isLinked = true }
  if (l - wndMargin - w >= minX)
    return { pos = [l - wndMargin - w, y], isLinked = true }
  return { pos = [(minX + maxX - w) / 2, (minY + maxY - h) / 2], isLinked = false }
}

function content() {
  if (openParams.get() == null)
    return { watch = openParams }

  let { rect } = openParams.get()
  let { pos, isLinked } = calcWndPlacement(rect)

  return {
    watch = openParams
    size = FLEX
    children = isLinked
      ? mkAnimGrowLinesFromRectToWnd(rect, wndAABB, pos, mkWindow(false))
      : { pos, children = mkWindow(true) }
  }
}

let openImpl = @() addModalWindow({
  key = WND_UID
  size = FLEX
  children = content
  onClick = close
})

if (openParams.get() != null)
  openImpl()
openParams.subscribe(@(v) v != null ? openImpl() : removeModalWindow(WND_UID))


return @(rect) openParams.set({ rect })