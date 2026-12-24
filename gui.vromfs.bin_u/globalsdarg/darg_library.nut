from "daRg" import *
from "dagor.localize" import loc
from "math" import max, min, clamp
from "%sqstd/underscore.nut" import getSubArray, getSubTable
import "%darg/darg_library.nut" as dargBaseLib
import "%globalScripts/logs.nut" as log
import "fontsStyle.nut" as fontsStyle
import "screenUnits.nut" as screenUnits


if (require_optional("json") != null) 
  require("%sqstd/globalState.nut").setUniqueNestKey("darg")
let { safeAreaW, safeAreaH } = require("%appGlobals/safeArea.nut")

let colorArr = @(color) [(color >> 16) & 0xFF, (color >> 8) & 0xFF, color & 0xFF, (color >> 24) & 0xFF]

let saBorders = {
  [0] = (sw((1.0 - safeAreaW) * 100) / 2).tointeger(),
  [1] = (sh((1.0 - safeAreaH) * 100) / 2).tointeger(),
  L = (sw((1.0 - safeAreaW) * 100) / 2).tointeger(),
  T = (sh((1.0 - safeAreaH) * 100) / 2).tointeger(),
  R = (sw((1.0 - safeAreaW) * 100) / 2).tointeger(),
  B = (sh((1.0 - safeAreaH) * 100) / 2).tointeger(),
}
let saSize = [sw(100), sh(100)].map(@(v, i) v.tointeger() - 2 * saBorders[i])
let saPos = [saBorders[0], saBorders[1]]
let saBordersRv = [saBorders[1], saBorders[0]]
let saPadding = [saBorders[1], saBorders[0], saBorders[1], saBorders[0]]
let saRatio = saSize[0].tofloat() / saSize[1]

let appearAnim = @(delay, duration) [
  { prop = AnimProp.opacity, from = 0, to = 0, duration = delay, play = true }
  { prop = AnimProp.opacity, from = 0, to = 1, delay, duration, easing = OutQuad, play = true }
]

const Layers = {
  Default = 0
  Upper = 1
  Tooltip = 2
  Inspector = 3
}

let XmbContainer = @(ovr = {}) {
  canFocus = false
  scrollSpeed = 2
  isViewport = true
  scrollToEdge = false
  screenSpaceNav = true
  wrap = false
}.__update(ovr)







let roundForUi = @(value, precision = 0.0001) value >= 0
  ? (value + 0.5 + precision).tointeger()
  : (value - 0.5 - precision).tointeger()

return {
  ...dargBaseLib
  ...log
  ...screenUnits
  ...fontsStyle
  ...require("daRg")
  ...require("frp")
  ...require("%sqstd/functools.nut")

  max
  min
  clamp
  roundForUi
  loc
  getSubArray
  getSubTable

  
  colorArr
  appearAnim
  Layers
  defMarqueeDelay = [5, 0.3]
  defMarqueeDelayVert = [5, 2]

  
  safeAreaW
  safeAreaH
  saSize
  saPos
  saBorders
  saBordersRv 
  saPadding
  saRatio
  isWidescreen = saRatio >= 1.92

  
  colon = loc("ui/colon")
  comma = loc("ui/comma")
  ndash = loc("ui/ndash")
  colorize = @(color, text) text == "" || color == null ? text : $"<color={color}>{text}</color>"
  nbsp = "\u00A0" 

  TOUCH_BACKGROUND = -10
  TOUCH_MINOR = -1

  XmbContainer
}
