from "%globalsDarg/darg_library.nut" import *
from "datetime" import date
from "string" import format
from "%appGlobals/config/medalsPresentation.nut" import getMedalPresentation
from "%rGui/style/stdAnimations.nut" import mkPressTransitionScale
from "%rGui/tooltip.nut" import withTooltip, tooltipDetach


const medalSize = hdpx(50)
const txtPosMul = 0.8

const defColor = 0xFFFFFFFF
let mkText = @(text, color = defColor) {
  rendObj = ROBJ_TEXT
  text
  color
  ...fontTiny
}

let mkImage = @(image, size) {
  size
  rendObj = ROBJ_IMAGE
  keepAspect = KEEP_ASPECT_FIT
  image = Picture($"ui/gameuiskin#{image}:{size}:P")
}

function defTooltipRowCtor(v) {
  let { year, month, day } = date(v.time)
  return format("%04d-%02d-%02d", year, month + 1, day) 
}

let tooltipRowCtors = {
  lbTop10 = @(v) $"{loc($"events/name/{v.details.replace(":", "_")}")} {defTooltipRowCtor(v)}"
}

function mkMedalCtor(presentation) {
  let { descLocId, image, ctorId = null } = presentation
  let baseDesc = mkText(loc(descLocId))
  let mkTooltipRow = tooltipRowCtors?[ctorId] ?? defTooltipRowCtor
  return function(medal, mSize = medalSize) {
    let stateFlags = Watched(0)
    let detachHandler = tooltipDetach(stateFlags)
    let tooltipHandler = withTooltip(stateFlags, medal, @() {
      flow = FLOW_HORIZONTAL
      content = {
        flow = FLOW_VERTICAL
        sound = { attach = "click" }
        gap = hdpx(10)
        halign = ALIGN_CENTER
        valign =  ALIGN_CENTER
        children = [baseDesc].extend(medal.list.map(@(v) mkText(mkTooltipRow(v))))
      }
    })
    let txtPos = [mSize * txtPosMul, mSize * txtPosMul]
    let imgComp = mkImage(image == null ? "image_in_progress.avif" : image, mSize)
    return @() {
      watch = stateFlags
      key = medal
      size = mSize
      behavior = Behaviors.Button
      onDetach = detachHandler
      onElemState = tooltipHandler
      children = medal.list.len() <= 1 ? imgComp
        : [
            imgComp
            {
              rendObj = ROBJ_TEXT
              text = medal.list.len()
              halign = ALIGN_CENTER
              pos = txtPos
              ...fontVeryTinyAccented
            }
          ]
      ...mkPressTransitionScale(stateFlags.get(), 0.9)
    }
  }
}

let presentations = {}
function getMedalPresentationWithCtor(name) {
  if (name not in presentations) {
    let p = getMedalPresentation(name)
    presentations[name] <- { ctor = mkMedalCtor(p) }
    if (p?.campaign != null)
      presentations[name].campaign <- p.campaign
  }
  return presentations[name]
}

function mkMedalImage(name, size) {
  let { image = "image_in_progress.avif" } = getMedalPresentation(name)
  return mkImage(image, size)
}

return {
  getMedalPresentationWithCtor
  mkMedalImage
}
