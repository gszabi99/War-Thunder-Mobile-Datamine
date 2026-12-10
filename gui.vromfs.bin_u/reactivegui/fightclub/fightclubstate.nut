from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/permissions.nut" import has_leaderboard
from "%appGlobals/pServer/profileSeasons.nut" import curSeasons
from "%appGlobals/pServer/campaign.nut" import campProfile, curCampaign
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%appGlobals/userstats/serverTime.nut" import getServerTime
import "%rGui/event/shouldShowEventMechanics.nut" as shouldShowEventMechanics
import "%rGui/leaderboard/lbCategory.nut" as lbCategory

let { RANK, NAME, FC_PRIZE } = lbCategory

let playerSelectedFcId = mkWatched(persist, "playerSelectedFcId", null)

let allFightClubs = Computed(@() serverConfigs.get()?.allFightClubs ?? {})
let activeFightClubs = Computed(@() !shouldShowEventMechanics.get() || !has_leaderboard.get() ? {}
  : allFightClubs.get().filter(@(fc) curSeasons.get()?[fc.season].isActive))
let profileFightClubs = Computed(@() campProfile.get()?.fightClubs ?? {})

let curFcId = Computed(function() {
  if (playerSelectedFcId.get() in activeFightClubs.get())
    return playerSelectedFcId.get()

  let activeFCId = activeFightClubs.get().findindex(@(fc) fc.campaign == curCampaign.get())
  if (activeFCId != null)
    return activeFCId

  let curTime = getServerTime()
  local diffTime = curTime
  local closestFCId = null
  foreach (fcId, fc in allFightClubs.get()) {
    let fcDiffTime = (curSeasons.get()?[fc.season].start ?? 0) - curTime
    if (fc.campaign == curCampaign.get() && fcDiffTime >= 0 && fcDiffTime <= diffTime) {
      closestFCId = fcId
      diffTime = fcDiffTime
    }
  }
  return closestFCId
})

let fightClubSeasonId = Computed(@() allFightClubs.get()?[curFcId.get()].season)
let fightClubSeason = Computed(@() curSeasons.get()?[fightClubSeasonId.get()])
let curFc = Computed(@() profileFightClubs.get()?[curFcId.get()])

let activeFcSeasonIdxs = Computed(@() activeFightClubs.get()
  .map(@(fcCfg) (curSeasons.get()?[fcCfg.season].idx ?? 0) - fcCfg.ranksSeasonOffset))

let curFcSeasonIdx = Computed(@() activeFcSeasonIdxs.get()?[curFcId.get()] ?? 0)

let hasPurchasedActiveFc = Computed(function() {
  foreach (fcId, fc in profileFightClubs.get())
    if (fcId in activeFcSeasonIdxs.get() && fc.purchasedSeasonIdx >= 0
        && activeFcSeasonIdxs.get()[fcId] == fc.purchasedSeasonIdx)
      return true
  return false
})

let getFcLbId = @(fcId) $"fc_{fcId}"

let allFcLbCfg = Computed(@() allFightClubs.get().reduce(
  function(res, fc, id) {
    let sortBy = lbCategory?[fc.statBest]
    if (sortBy == null)
      return res
    let lbId = getFcLbId(id)
    return res.$rawset(lbId, {
      id = lbId
      gameMode = fc.statMode
      lbTable = fc.lbTable
      categories = [ RANK, NAME, sortBy, lbCategory?[fc.statCurrent], FC_PRIZE, lbCategory?[fc.statLastTime] ]
        .filter(@(v) v != null)
      sortBy
      icon = "ui/gameuiskin#score_icon.svg"
      locId = "lb/overall_rating"
    })
  },
  {}))

let curFcCfg = Computed(@() allFightClubs.get()?[curFcId.get()])

return {
  FIGHT_CLUB_EVENT_ID = "fight_club"

  allFightClubs
  activeFightClubs
  hasActiveFc = Computed(@() activeFightClubs.get().len() > 0)
  hasPurchasedActiveFc

  curFc
  curFcId
  playerSelectedFcId
  curFcSeasonIdx
  curFcCfg

  getFcLbId
  allFcLbCfg
  displayedFcRatingLbMul = Computed(@() 1.0 / (curFcCfg.get()?.statSendMul || 1)) 

  fightClubSeason
  fcSeasonEnd = Computed(@() fightClubSeason.get()?.end)
  isCurFcPurchased = Computed(@() (curFc.get()?.purchasedSeasonIdx ?? -1) == curFcSeasonIdx.get())
}