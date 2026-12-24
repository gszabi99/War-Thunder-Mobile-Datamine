from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/permissions.nut" import has_leaderboard
from "%appGlobals/pServer/profileSeasons.nut" import curSeasons, seasonTimeRange
from "%appGlobals/pServer/campaign.nut" import campProfile, curCampaign
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%appGlobals/timeToText.nut" import parseUnixTimeCached
from "%appGlobals/userstats/serverTime.nut" import getServerTime, serverTime
import "%rGui/event/shouldShowEventMechanics.nut" as shouldShowEventMechanics
import "%rGui/leaderboard/lbCategory.nut" as lbCategory
from "%rGui/unlocks/userstat.nut" import userstatInfoTables

let { RANK, NAME, FC_PRIZE } = lbCategory

let playerSelectedFcId = mkWatched(persist, "playerSelectedFcId", null)

let allFightClubs = Computed(@() serverConfigs.get()?.allFightClubs ?? {})

let endedFcSeasons = Computed(@() allFightClubs.get().reduce(function(res, fc, id) {
  let { isActive = true, isFinished = false, idx = 0 } = curSeasons.get()?[fc.season]
  let endedIdx = isFinished ? idx : idx - 1
  let range = isActive ? null : seasonTimeRange(serverConfigs.get()?.seasons[fc.season], endedIdx)
  let { start = null, end = null } = userstatInfoTables.get()?.tables[fc.lbTable].interval
  return range == null || start == null || end == null || (parseUnixTimeCached(start) ?? 0) >= range.end ? res
    : res.$rawset(id, { ...range, idx = endedIdx, isActive = false, lbEnd = parseUnixTimeCached(end) ?? 0 })
}, {}))

let finishingFcSeasons = Computed(@() endedFcSeasons.get().filter(@(s) s.lbEnd > serverTime.get()))

let activeFightClubs = Computed(@() !shouldShowEventMechanics.get() || !has_leaderboard.get() ? {}
  : allFightClubs.get().filter(function(fc, id) {
      let { isActive = false, isFinished = true, idx = 0 } = curSeasons.get()?[fc.season]
      return isActive || id in finishingFcSeasons.get()
        || (!isFinished && seasonTimeRange(serverConfigs.get()?.seasons[fc.season], idx - 1) != null)
    }))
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
let fightClubSeason = Computed(@() finishingFcSeasons.get()?[curFcId.get()]
  ?? curSeasons.get()?[fightClubSeasonId.get()])
let curFc = Computed(@() profileFightClubs.get()?[curFcId.get()])

let activeFcSeasonIdxs = Computed(@() activeFightClubs.get().map(function(fcCfg, id) {
  let { idx = 0 } = finishingFcSeasons.get()?[id] ?? curSeasons.get()?[fcCfg.season]
  return idx - fcCfg.ranksSeasonOffset
}))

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
  fcTimerEnd = Computed(function() {
    let { isActive = false, start = 0, end = 0, lbEnd = null } = fightClubSeason.get()
    return lbEnd ?? (isActive ? end : start)
  })
  fcTimerLabel = Computed(function() {
    let { isActive = false, lbEnd = null } = fightClubSeason.get()
    return lbEnd != null ? loc("fc/timeToResults") : isActive ? null : loc("fc/timeToSeasonStart")
  })
  isCurFcPurchased = Computed(@() (curFc.get()?.purchasedSeasonIdx ?? -1) == curFcSeasonIdx.get())
}