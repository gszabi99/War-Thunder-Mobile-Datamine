from "%globalsDarg/darg_library.nut" import *
from "%rGui/components/screenHintsLib.nut" import mkScreenHints

const bgImage = "ui/images/help/help_event_talespin.avif"
let bgSize = [3282, 1041]

let mkSizeByParent = @(size) [pw(100.0 * size[0] / bgSize[0]), ph(100.0 * size[1] / bgSize[1])]
let mkLines = @(lines) lines.map(@(v, i) 100.0 * v / bgSize[i % 2])

const hintBgColor = 0xCC052737

let mkTextarea = @(text, maxWidth, ovr = {}) {
  maxWidth
  rendObj = ROBJ_TEXTAREA
  behavior = Behaviors.TextArea
  color = 0xFFFFFFFF
  text
}.__update(fontTiny, ovr)

let mkHints = @() [
  {
    content = mkTextarea(loc("help/event/tailspin/airship"), hdpx(450))
    pos = mkSizeByParent([2270, 520])
    bgColor = hintBgColor
    blockOvr = { vplace = ALIGN_BOTTOM }
    lines = mkLines([2160, 534, 2160, 418, 2270, 418])
  }
  {
    content = mkTextarea(loc("help/event/tailspin/tiebreaker"), hdpx(450))
    pos = mkSizeByParent([2270, 577])
    bgColor = hintBgColor
  }
  {
    content = mkTextarea(loc("help/event/tailspin/costs"), hdpx(600))
    pos = mkSizeByParent([1752, 20])
    bgColor = hintBgColor
  }
  {
    content = mkTextarea(loc("help/event/tailspin/weapons"), hdpx(500))
    pos = mkSizeByParent([208, 517])
    bgColor = hintBgColor
    blockOvr = { vplace = ALIGN_CENTER }
  }
]

let makeScreen = @() {
  size = const [sw(100), sh(100)]
  rendObj = ROBJ_SOLID
  color = 0xFF000000
  children = {
    size = [sw(100), sw(100) / bgSize[0] * bgSize[1]]
    pos = const [0, -sh(1.5)]
    rendObj = ROBJ_IMAGE
    vplace = ALIGN_CENTER
    hplace = ALIGN_CENTER
    image = Picture(bgImage)
    children = mkScreenHints(mkHints())
  }
}

return makeScreen