from "%globalsDarg/darg_library.nut" import *
from "app" import get_game_version_str
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%rGui/gameModes/gameModeState.nut" import randomBattleMode
from "%rGui/gameModes/offlineBattlesState.nut" import isOfflineBattlesActive
from "%rGui/mainMenu/penaltyState.nut" import hasPenaltyStatus
from "%rGui/queue/queueGameVersion.nut" import mkIsActualVersion


let battleBtnCampaign = Computed(@() randomBattleMode.get()?.campaign)

let mkIcon = @(img, size) {
  size
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#{img}.svg:{size}:P")
  keepAspect = true
}

let penaltyTimerIcon = @(rawCampaign, penaltyId) function() {
  let res = { watch = [hasPenaltyStatus, battleBtnCampaign] }
  let byMissionPenaltyId = penaltyId != ""
  let campaign = rawCampaign ?? battleBtnCampaign.get()
  if (!byMissionPenaltyId && campaign == null)
    return res

  let actPenaltyId = byMissionPenaltyId ? penaltyId : getCampaignPresentation(campaign).campaign
  let hasPenalty = hasPenaltyStatus.get()?[actPenaltyId] ?? false
  return !hasPenalty ? res : { ...res, ...mkIcon("timer_icon", hdpxi(40)) }
}

function oldGameVersionIcon(rawReqGameVersion) {
  let isActualVersion = mkIsActualVersion(rawReqGameVersion, get_game_version_str())
  return @() isActualVersion.get() ? { watch = isActualVersion }
    : { watch = isActualVersion, ...mkIcon("icon_repeatable", hdpxi(40))}
}

let blockersIndicator = @(rawReqGameVersion, rawCampaign = null, penaltyId = "") @() {
  watch = isOfflineBattlesActive
  flow = FLOW_HORIZONTAL
  vplace = ALIGN_TOP
  hplace = ALIGN_RIGHT
  valign = ALIGN_CENTER
  halign = ALIGN_CENTER
  margin = const [hdpx(8), hdpx(16)]
  gap = hdpx(4)
  children = isOfflineBattlesActive.get() ? null
    : [
        oldGameVersionIcon(rawReqGameVersion)
        penaltyTimerIcon(rawCampaign, penaltyId)
      ]
}

return {
  blockersIndicator
}