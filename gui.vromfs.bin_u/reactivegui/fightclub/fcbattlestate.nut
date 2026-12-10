from "%globalsDarg/darg_library.nut" import *
from "%globalScripts/ecs.nut" import *
from "ecs.computed" import mkEcsComputedEidMap
from "dasevents" import EventFightClubRating
from "mission" import get_mplayer_by_userid
from "%appGlobals/profileStates.nut" import myUserId
from "%rGui/hudHints/mainHintLogState.nut" import addEvent
from "%rGui/hudState.nut" import playerUnitName


let fcStateByEid = mkEcsComputedEidMap({
  comps = [
    ["fc_id", TYPE_STRING],
    ["fc_playerId", TYPE_INT],
    ["fc_userId", TYPE_UINT64],
    ["fc_seasonIdx", TYPE_INT],
    ["fc_rank", TYPE_INT],
    ["fc_todayMul", TYPE_FLOAT],
    ["fc_units", TYPE_OBJECT],
    ["fc_rating", TYPE_FLOAT],
  ]
})

let fcState = Computed(function() {
  let userId = myUserId.get()
  return fcStateByEid.get().findvalue(@(v) v.fc_userId == userId)
})

let fcStateByUserId = Computed(function() {
  if (fcState.get() == null)
    return {}

  let res = {}
  let { fc_id, fc_seasonIdx, fc_rank } = fcState.get()
  foreach (fc in fcStateByEid.get())
    if (fc.fc_id == fc_id && fc.fc_seasonIdx == fc_seasonIdx && fc.fc_rank == fc_rank)
      res[fc.fc_userId] <- fc
  return res
})

let isIFitToFightClub = Computed(@() playerUnitName.get() in fcState.get()?.fc_units)

let addRatingHint = @(userId, action, diff) diff == 0 ? null
  : addEvent({
      id = $"rating_{userId}"
      hType = "fcRating"
      userId
      action
      diff
      name = get_mplayer_by_userid(userId)?.name ?? "???"
      ttl = action == "death" ? 10 : 5
      needInCutscene = true
    })

register_es("fc_rating_change_es",
  {
    [EventFightClubRating] = @(evt, _eid, _comp) addRatingHint(evt.userId, evt.action, evt.diff)
  },
  { comps_rq = [["server_player__userId", TYPE_UINT64]] })

return {
  fcState
  fcStateByUserId
  isIFitToFightClub
}