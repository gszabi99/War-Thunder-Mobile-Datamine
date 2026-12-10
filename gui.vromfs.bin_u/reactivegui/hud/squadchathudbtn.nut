from "%globalsDarg/darg_library.nut" import *
from "math" import round
from "%rGui/components/unseenMark.nut" import mkLowPriorityUnseenMark
from "%rGui/hud/hudTouchButtonStyle.nut" import btnBgStyle, borderColor, borderColorPushed,
  borderWidth
from "%rGui/hudTuning/cfg/cfgOptions.nut" import optSquadChatVisible
from "%rGui/hudTuning/hudTuningBattleState.nut" import curUnitHudTuningOptions
from "%rGui/squad/squadChatState.nut" import isInSquadChat, hasSquadChatUnseen
import "%rGui/squad/squadChatWnd.nut" as squadChatWnd


const chatImg = "ui/gameuiskin#chat.svg"

let btnSize = evenPx(85)
let defImageSize = evenPx(58)

let stateFlags = Watched(0)

function mkSquadChatHudBtn(scale, id) {
  
  let isShown = Computed(@() hasSquadChatUnseen.get()
    || (isInSquadChat.get() && optSquadChatVisible.getValue(curUnitHudTuningOptions.get(), id)))
  let bgSize = scaleEven(btnSize, scale)
  let imgSize = scaleEven(defImageSize, scale)
  let borderW = round(borderWidth * scale)
  
  let mark = mkLowPriorityUnseenMark(min(scale, 1.0))
  return @() !isShown.get() ? { watch = isShown }
    : {
        watch = isShown
        behavior = Behaviors.Button
        cameraControl = true
        size = bgSize
        valign = ALIGN_CENTER
        halign = ALIGN_CENTER
        sound = const { click = "click" }
        onClick = @(evt) squadChatWnd(evt.targetRect)
        onElemState = @(v) stateFlags.set(v)
        children = [
          @() {
            watch = [stateFlags, btnBgStyle]
            size = FLEX
            rendObj = ROBJ_BOX
            borderColor = (stateFlags.get() & S_ACTIVE) != 0 ? borderColorPushed : borderColor
            borderWidth = borderW
            fillColor = btnBgStyle.get().empty
          }
          {
            rendObj = ROBJ_IMAGE
            size = imgSize
            image = Picture($"{chatImg}:{imgSize}")
            keepAspect = true
          }
          @() {
            watch = hasSquadChatUnseen
            pos = const [pw(50), ph(-50)]
            hplace = ALIGN_CENTER
            vplace = ALIGN_CENTER
            children = hasSquadChatUnseen.get() ? mark : null
          }
        ]
      }
}

let squadChatHudBtnEditView = {
  size = btnSize
  valign = ALIGN_CENTER
  halign = ALIGN_CENTER
  children = [
    {
      size = FLEX
      rendObj = ROBJ_BOX
      borderColor
      borderWidth
    }
    {
      rendObj = ROBJ_IMAGE
      size = defImageSize
      image = Picture($"{chatImg}:{defImageSize}")
      keepAspect = KEEP_ASPECT_FIT
    }
  ]
}

return {
  mkSquadChatHudBtn
  squadChatHudBtnEditView
}
