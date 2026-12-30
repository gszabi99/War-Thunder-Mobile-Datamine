from "%globalsDarg/darg_library.nut" import *
from "%globalsDarg/screenMath.nut" import scaleArr
from "%rGui/leaderboard/lbStyle.nut" import lbHeaderRowHeight, lbTableBorderWidth
from "%rGui/style/gradients.nut" import gradTranspDoubleSideX, gradDoubleTexOffset
from "%rGui/style/stdColors.nut" import hoverColor
from "%rGui/style/stdAnimations.nut" import mkPressTransitionScale
from "%rGui/tooltip.nut" import withTooltip, tooltipDetach


let headerIconHeight = evenPx(36)
let headerIconSize = [(1.5 * headerIconHeight).tointeger(), headerIconHeight]

function headerIconButton(icon, iconScale, contentCtor, hasHint) {
  if (!hasHint && icon == null)
    return null

  let stateFlags = Watched(0)
  let key = {}
  let onElemState = withTooltip(stateFlags, key, contentCtor)
  let onDetach = tooltipDetach(stateFlags)
  let iconSize = scaleArr(headerIconSize, iconScale)
  let iconImage = icon == null ? null : Picture($"{icon}:{iconSize[0]}:{iconSize[1]}")
  let content = @() {
    watch = stateFlags
    size = headerIconSize

    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    children = [
      icon == null ? null
        : {
            size = iconSize
            rendObj = ROBJ_IMAGE
            image = iconImage
            color = stateFlags.get() & S_HOVER ? hoverColor : 0xFFFFFFFF
            keepAspect = true
          }
      !hasHint ? null
        : {
            rendObj = ROBJ_VECTOR_CANVAS
            size = hdpx(40)
            lineWidth = hdpx(2)
            fillColor = 0
            color = stateFlags.get() & S_HOVER ? hoverColor : 0xFFFFFFFF
            commands = const [[VECTOR_ELLIPSE, 50, 50, 50, 50]]
            halign = ALIGN_CENTER
            valign = ALIGN_CENTER
            children = {
              rendObj = ROBJ_TEXT
              text = "?"
              color = stateFlags.get() & S_HOVER ? hoverColor : 0xFFFFFFFF
              ...fontTinyAccented
            }
          }
    ]
    ...mkPressTransitionScale(stateFlags.get(), 0.9)
  }
  return {
    key
    behavior = Behaviors.Button
    xmbNode = {}
    onElemState
    onDetach
    children = content
  }
}

let mkLbHeaderRow = @(categories, styleByCategory = {}) categories.map(function(c) {
  let { locId, hintLocId, relWidth, icon, iconScale = 1 } = c
  let hintCtor = @() hintLocId != ""
    ? {
        flow = FLOW_HORIZONTAL
        content = "\n".concat(loc(locId), loc(hintLocId))
      }
    : {
        flow = FLOW_VERTICAL
        valign = ALIGN_TOP
        content = loc(locId)
      }
  return {
    size = [flex(relWidth), FLEX]
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    ...headerIconButton(icon, iconScale, hintCtor, hintLocId != "")
  }.__update(styleByCategory?[c] ?? {})
})

let lbHeaderBg = {
  size = [FLEX, lbHeaderRowHeight]
  padding = lbTableBorderWidth
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER

  rendObj = ROBJ_9RECT
  image = gradTranspDoubleSideX
  texOffs = [0, gradDoubleTexOffset]
  screenOffs = [0, hdpx(300)]
  color = 0xA6505780
}

return {
  mkLbHeaderRow
  headerIconHeight
  lbHeaderBg
}