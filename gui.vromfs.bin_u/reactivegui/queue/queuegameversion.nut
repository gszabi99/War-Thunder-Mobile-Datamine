from "%globalsDarg/darg_library.nut" import *
from "app" import get_game_version_str
from "console" import register_command
from "%sqstd/globalState.nut" import hardPersistWatched
from "%sqstd/version_compare.nut" import check_version
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%appGlobals/gameModes/gameModes.nut" import gameModeQueueGroups, getGameModeQueueGroup
from "%rGui/components/msgBox.nut" import openMsgBox
from "%rGui/style/stdColors.nut" import userlogTextColor


let isDebugMode = hardPersistWatched("queueGameVersion.isDebugMode", false)

let isVersionActual = @(req, current, debugMode) debugMode
  != (req == null || req == "" || (current != null && check_version($">={req}", current)))
let isActualVersionNonUpdatable = @(req, current) isVersionActual(req, current, isDebugMode.get())
let mkIsActualVersion = @(req, current) Computed(@() isVersionActual(req, current, isDebugMode.get()))

function tryOpenQueueGameVersionWnd(rawCampaign, mGMode) {
  let modeList = getGameModeQueueGroup(mGMode, gameModeQueueGroups.get())
  foreach (mode in modeList) {
    let { reqGameVersion = null, penaltyId = "" } = mode?.mission_decl
    if (isActualVersionNonUpdatable(reqGameVersion, get_game_version_str()))
      continue

    openMsgBox({
      text = loc("multiplayer/queueIncorrectGameVersion/common", {
        name = colorize(userlogTextColor,
        penaltyId != ""
          ? loc($"penaltyId/{penaltyId}")
          : loc("penaltyId/campaign", { campaign = loc(getCampaignPresentation(rawCampaign).headerLocId) }))
      })
    })
    return true
  }

  return false
}

register_command(function() {
  isDebugMode.set(!isDebugMode.get())
  log($"isDebugMode: {isDebugMode.get()}")
}, "debug.queue_game_version")

return {
  tryOpenQueueGameVersionWnd
  isActualVersionNonUpdatable
  mkIsActualVersion
}
