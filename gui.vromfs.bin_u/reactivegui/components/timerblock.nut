from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/timeToText.nut" import secondsToHoursLoc, secondsToHoursOrSimpleString
from "%appGlobals/userstats/serverTime.nut" import serverTime
from "%rGui/style/gradients.nut" import simpleHorGrad


const iconTimerSize = hdpxi(30)

let timerIcon = {
  rendObj = ROBJ_IMAGE
  size = iconTimerSize
  image = Picture($"ui/gameuiskin#timer_icon.svg:{iconTimerSize}:P")
  keepAspect = true
}

function mkTimer(endsAtTimeW, ovr = {}, childOvr = {}, shouldSwitchToSimpleString = false) {
  let timeText = Computed(function() {
    let timeLeft = (endsAtTimeW.get() ?? 0) - serverTime.get()
    return timeLeft <= 0 ? ""
      : shouldSwitchToSimpleString ? secondsToHoursOrSimpleString(timeLeft)
      : secondsToHoursLoc(timeLeft)
  })

  return @() {
    watch = timeText
    size = FLEX_H
    halign = ALIGN_RIGHT
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    gap = hdpx(10)
    children = timeText.get() == "" ? null
      : [
          timerIcon
          {
            rendObj = ROBJ_TEXT
            text = timeText.get()
          }.__update(fontTinyAccented, childOvr)
        ]
  }.__update(ovr)
}

let mkTimerBlockByText = @(text, childOvr = {}) {
  pos = [-(saBorders[0]), 0]
  children = text == "" ? null
    : {
        rendObj = ROBJ_IMAGE
        image = simpleHorGrad
        color = 0x80000000
        flipX = true
        padding = [hdpx(5), saBorders[0], hdpx(5), saBorders[0]]
        flow = FLOW_HORIZONTAL
        valign = ALIGN_CENTER
        gap = hdpx(10)
        children = [
          timerIcon
          {
            rendObj = ROBJ_TEXT
            text
          }.__update(fontTinyAccented)
        ]
        ...childOvr
      }
}

function mkTimerBlock(endsAtTimeW, ovr = {}, childOvr = {}) {
  let timeText = Computed(function() {
    let timeLeft = (endsAtTimeW.get() ?? 0) - serverTime.get()
    return timeLeft > 0 ? secondsToHoursLoc(timeLeft) : ""
  })

  return @() {
    watch = timeText
    ...mkTimerBlockByText(timeText.get(), childOvr)
    ...ovr
  }
}

return {
  mkTimer
  mkTimerBlock
  mkTimerBlockByText
}
