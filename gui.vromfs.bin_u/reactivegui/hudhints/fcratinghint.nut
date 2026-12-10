from "%globalsDarg/darg_library.nut" import *
from "math" import round
from "%rGui/fightClub/fcBattleState.nut" import fcState
from "%rGui/hudHints/hintCtors.nut" import registerHintCreator, mkGradientBlock, defBgColor
from "%rGui/style/stdColors.nut" import goodTextColor2, badTextColor2
from "%rGui/style/teamColors.nut" import teamRedLightColor


const HINT_TYPE = "fcRating"
let fcIconSize = hdpxi(65)

let fcIcon = {
  size = fcIconSize
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#fight_club_colored.svg:{fcIconSize}")
}

registerHintCreator(HINT_TYPE, function(data, _) {
  let { diff = 0.0, name = "???" } = data
  let diffFinal = Computed(@() round((fcState.get()?.fc_todayMul ?? 1.0) * diff).tointeger())
  let content = {
    key = HINT_TYPE
    size = const [FLEX, hdpx(50)]
    flow = FLOW_HORIZONTAL
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    gap = hdpx(20)
    children = [
      @() {
        watch = diffFinal
        rendObj = ROBJ_TEXT
        text = diffFinal.get() > 0 ? $"+{diffFinal.get()}" : diffFinal.get()
        color = diffFinal.get() == 0 ? 0xFFFFFFFF
          : diffFinal.get() > 0 ? goodTextColor2
          : badTextColor2
      }.__update(fontSmallShaded)
      fcIcon
      {
        halign = ALIGN_CENTER
        rendObj = ROBJ_TEXT
        text = name
        color = teamRedLightColor
      }.__update(fontSmallShaded)
    ]
    transform = {}
    animations = [
      { prop = AnimProp.opacity, from = 0.0, to = 1.0, duration = 0.3, easing = OutQuad, play = true }
      { prop = AnimProp.scale, from = [1.0, 1.0], to = [1.2, 1.2], duration = 0.7,
        easing = DoubleBlink, play = true }
      { prop = AnimProp.opacity, from = 1.0, to = 0.0, duration = 0.3, easing = OutQuad, playFadeOut = true }
    ]
    sound = { attach = "streak" }
  }
  return mkGradientBlock(defBgColor, content, hdpx(800), hdpx(2))
})
