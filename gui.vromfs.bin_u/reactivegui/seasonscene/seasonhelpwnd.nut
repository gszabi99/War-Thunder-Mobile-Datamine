from "%globalsDarg/darg_library.nut" import *
from "%rGui/components/backButton.nut" import backButton
from "%rGui/components/gradientDefComps.nut" import headerGradientBg
from "%rGui/navState.nut" import registerScene, setSceneBg
from "%rGui/seasonScene/seasonSceneState.nut" import openedSeasonHelpWndId, closeSeasonHelpWnd
import "%rGui/seasonScene/seasonSceneContentCfg.nut" as sceneContentCfg
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim


const sceneId = "seasonHelpWnd"

let isSeasonHelpWndOpened = Computed(@() sceneContentCfg?[openedSeasonHelpWndId.get()].helpContent != null)

let header = headerGradientBg([
  backButton(closeSeasonHelpWnd)
  {
    rendObj = ROBJ_TEXT
    text = loc("HowToPlay")
    ...fontBig
  }
])

let sceneWnd = @() {
  watch = openedSeasonHelpWndId
  key = sceneId
  size = FLEX
  padding = saBordersRv
  flow = FLOW_VERTICAL
  onDetach = closeSeasonHelpWnd
  children = [
    header
    sceneContentCfg?[openedSeasonHelpWndId.get()].helpContent
  ]
  animations = wndSwitchAnim
}

function updateSceneBg() {
  let bg = sceneContentCfg?[openedSeasonHelpWndId.get()].helpBg.get()
  setSceneBg(sceneId, bg?.bg, bg?.bgColor, bg?.dimColor)
}
openedSeasonHelpWndId.subscribe(@(_) updateSceneBg())

sceneContentCfg.each(function(cfg, id) {
  let { isHelpAvailable = null, helpBg = null } = cfg
  if (isHelpAvailable)
    isHelpAvailable.subscribe(function(v) {
      if (!v && openedSeasonHelpWndId.get() == id)
        openedSeasonHelpWndId.set(null)
    })
  if (helpBg)
    helpBg.subscribe(@(_) openedSeasonHelpWndId.get() == id ? updateSceneBg() : null)
})

registerScene(sceneId, sceneWnd, closeSeasonHelpWnd, isSeasonHelpWndOpened)
updateSceneBg()
