from "%globalsDarg/darg_library.nut" import *
from "%sqstd/time.nut" import TIME_DAY_IN_SECONDS
from "%sqstd/underscore.nut" import prevIfEqual
from "dagor.workcycle" import deferOnce
from "%appGlobals/autoRefresh.nut" import mkAutoRefresh
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/config/clanLeaguePresentation.nut" import getLeagueLootboxBg, leaguesOrder
from "%appGlobals/openForeignMsgBox.nut" import openFMsgBox
from "%appGlobals/pServer/bqClient.nut" import sendErrorLocIdBqEvent
from "%appGlobals/pServer/profileSeasons.nut" import curSeasons, seasonTimeRange
from "%appGlobals/pServer/pServerApi.nut" import registerHandler, select_clan_war_campaign,
  clan_get_clan_war, clanWarRequestInProgress, receive_clan_war_reward, clanWarInfoRequestInProgress,
  callHandler, get_clan_war_reward_info, clanWarRewardInfoInProgress
import "%appGlobals/pServer/servProfile.nut" as servProfile
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%appGlobals/timeoutExt.nut" import resetExtTimeout, clearExtTimer
from "%appGlobals/userstats/serverTime.nut" import getServerTime, isServerTimeValid
from "%rGui/clans/clanPermissions.nut" import CLAN_JOIN_CLAN_WAR, clanGrades, hasClanPermission
from "%rGui/clans/clanState.nut" import handleClanError
from "%rGui/clans/currentClanState.nut" import currentClan, currentClanId, myClanGrade, NO_CLAN_ID, isReadyToConnect,
  forceRefreshCurrentClan


const LEAGUE_REWARD_SCENE_ID = "clanLeagueRewardsScene"
let openedLeagueRewardsCampaign = mkWatched(persist, "openedLeagueRewardsCampaign", null)
let isLeagueRewardsOpen = Computed(@() openedLeagueRewardsCampaign.get() != null)
let canJoinClanWar = Computed(@() hasClanPermission(CLAN_JOIN_CLAN_WAR, clanGrades.get(), myClanGrade.get()))

let clanWarInfo = mkWatched(persist, "clanWarInfo", {})

let leagueLootboxBg = Computed(@() getLeagueLootboxBg(openedLeagueRewardsCampaign.get()))

let curClanWarId = Computed(function() {
  let { allClanWars = {} } = serverConfigs.get()
  let seasons = curSeasons.get()
  local upcomingId = null
  local minUpcomingStart = null

  foreach (id, cfg in allClanWars) {
    let season = seasons?[cfg?.season]
    if (season == null || season.isFinished)
      continue

    if (season.isActive)
      return id

    if (minUpcomingStart == null || season.start < minUpcomingStart) {
      minUpcomingStart = season.start
      upcomingId = id
    }
  }

  return upcomingId
})

let curClanWarCfg = Computed(@() serverConfigs.get()?.allClanWars?[curClanWarId.get()])
let clanWarMembersError = Computed(function() {
  let minClanMembers = curClanWarCfg.get()?.minClanMembers
  let memberCount = currentClan.get()?.users.len()
  if (minClanMembers == null || memberCount == null)
    return loc("msgbox/please_wait")
  return memberCount >= minClanMembers ? null
    : loc("error/NOT_ENOUGH_CLAN_MEMBERS/withCount", { count = minClanMembers })
})

let curClanWarSeason = Computed(function() {
  let seasonId = curClanWarCfg.get()?.season
  return seasonId != null ? curSeasons.get()?[seasonId] : null
})

let isClanWarActive = Computed(@() curClanWarSeason.get()?.isActive ?? false)
let clanWarTimerEndTime = Computed(function() {
  let season = curClanWarSeason.get()
  return season == null ? null
    : season.isActive ? season.end
    : season.start
})

let clanWarCampaignChoiceEndTime = Computed(function() {
  let start = curClanWarSeason.get()?.start
  return start == null ? null : start - (curClanWarCfg.get()?.campaignChoiceCloseTime ?? 0)
})

let isClanWarCampaignChoiceReady = Watched(false)
let isPrevClanWarResultReady = Watched(false)
let clanWarResultsWaitEndTime = Watched(null)
let hasUnclaimedClanWarReward = Watched(false)

function updateClanWarAvailability() {
  if (!isServerTimeValid.get())
    return

  let warId = curClanWarId.get()
  let warCfg = curClanWarCfg.get()
  let season = curClanWarSeason.get()
  if (warId == null || warCfg == null || season == null) {
    isClanWarCampaignChoiceReady.set(false)
    isPrevClanWarResultReady.set(false)
    clanWarResultsWaitEndTime.set(null)
    hasUnclaimedClanWarReward.set(false)
    clearExtTimer(updateClanWarAvailability)
    return
  }

  let { idx, start } = season
  let prevIdx = idx - 1
  let prevRange = seasonTimeRange(serverConfigs.get()?.seasons[warCfg.season], prevIdx)
  let resultsReadyTime = prevRange == null ? null : prevRange.end + (warCfg?.battleResultTimeout ?? 0) + 1
  let campaignChoiceTime = resultsReadyTime ?? (start - (warCfg?.firstBreakDays ?? 0) * TIME_DAY_IN_SECONDS)
  let campaignChoiceEndTime = clanWarCampaignChoiceEndTime.get()
  let entry = servProfile.get()?.clanWars[warId]?[prevIdx.tostring()]
  let isRewardClan = currentClanId.get() == NO_CLAN_ID ? ((entry?.clanId ?? NO_CLAN_ID) != NO_CLAN_ID)
    : (entry?.clanId == currentClanId.get())
  let hasReward = isRewardClan && !entry?.isRewardReceived
  let now = getServerTime()
  let isResultReady = resultsReadyTime != null && resultsReadyTime <= now
  isClanWarCampaignChoiceReady.set(campaignChoiceTime <= now && now < campaignChoiceEndTime)
  isPrevClanWarResultReady.set(isResultReady)
  clanWarResultsWaitEndTime.set(!season.isActive
    && prevRange != null
    && prevRange.end < now
    && !isResultReady
      ? resultsReadyTime
      : null)
  hasUnclaimedClanWarReward.set(hasReward && isResultReady)

  let nextUpdateTime = campaignChoiceTime > now ? campaignChoiceTime
    : campaignChoiceEndTime > now ? campaignChoiceEndTime
    : null
  if (nextUpdateTime != null)
    resetExtTimeout(nextUpdateTime - now, updateClanWarAvailability)
  else
    clearExtTimer(updateClanWarAvailability)
}
updateClanWarAvailability()
foreach (source in [curClanWarId, curClanWarCfg, curClanWarSeason, serverConfigs, servProfile,
      currentClanId, isServerTimeValid
    ])
  source.subscribe(@(_) deferOnce(updateClanWarAvailability))

let curClanWarInfo = Computed(@() clanWarInfo.get()?[curClanWarSeason.get()?.idx]?.data)
let prevClanWarInfo = Computed(@() clanWarInfo.get()?[(curClanWarSeason.get()?.idx ?? 0) - 1]?.data)

let clanWarCampaign = Computed(@() curClanWarInfo.get()?.findindex(@(v) v?.selected))
let prevClanWarCampaign = Computed(@() prevClanWarInfo.get()?.findindex(@(v) v?.selected))

let warClans = Computed(@(prev) prevIfEqual(prev,
  curClanWarSeason.get()?.isActive
    ? curClanWarInfo.get()?[clanWarCampaign.get()]?.clans ?? []
    : prevClanWarInfo.get()?[prevClanWarCampaign.get()]?.clans ?? []))

let activityCampaign = Computed(@() isClanWarActive.get() ? clanWarCampaign.get()
  : (clanWarCampaign.get() ?? prevClanWarCampaign.get()))
let hasClanWarGroup = Computed(@() warClans.get().len() > 0)

let clanWarBattlesLimit = Computed(@() curClanWarCfg.get()?.battlesLimit ?? 0)
let curClanWarEntry = Computed(@()
  servProfile.get()?.clanWars?[curClanWarId.get()]?[curClanWarSeason.get()?.idx.tostring()])
let clanWarBattlesLeft = Computed(function() {
  let season = curClanWarSeason.get()
  if (season == null)
    return 0
  let { battles = 0, breakBattles = 0, declaredBattles = {}, declaredBreakBattles = {}
  } = curClanWarEntry.get() ?? {}
  let used = season.isActive ? battles + declaredBattles.len()
    : breakBattles + declaredBreakBattles.len()
  return max(0, clanWarBattlesLimit.get() - used)
})

function getClanWarLeagueName(warInfo, campaign) {
  let leagueNo = warInfo?[campaign]?.leagueNo
  return leaguesOrder?[leagueNo]?.name
}

let curClanWarLeagueNames = Computed(function() {
  let warInfo = curClanWarInfo.get()
  return warInfo?.map(@(_, campaign) getClanWarLeagueName(warInfo, campaign))
})

let isShowingPrevWar = Computed(@() !isClanWarActive.get() && hasUnclaimedClanWarReward.get())

let warDisplayInfo = Computed(function() {
  let showPrevWar = isShowingPrevWar.get()
  let info = showPrevWar ? prevClanWarInfo.get() : curClanWarInfo.get()
  let campaign = showPrevWar ? prevClanWarCampaign.get() : clanWarCampaign.get()

  return {
    campaign
    league = getClanWarLeagueName(info, campaign)
  }
})

let desiredRewardsTabId = keepref(Computed(@() isLeagueRewardsOpen.get() ? warDisplayInfo.get().league : null))

let leagueRewardsTabId = Watched(desiredRewardsTabId.get())
desiredRewardsTabId.subscribe(@(v) leagueRewardsTabId.set(v))

let myClanWarPlace = Computed(function() {
  if (!isShowingPrevWar.get())
    return null
  let idx = warClans.get().findindex(@(c) c.clanId == currentClanId.get())

  return idx == null ? null : idx + 1
})

local warInfoRequestClanId = NO_CLAN_ID
let isTargetWarInfoMissing = Computed(@() isShowingPrevWar.get()
  ? prevClanWarInfo.get() == null
  : curClanWarInfo.get() == null)

let seasonsToFetch = Computed(function() {
  let curSeason = curClanWarSeason.get()
  let clanId = currentClanId.get()
  let seasonId = curSeason?.idx
  if (clanId == NO_CLAN_ID || seasonId == null)
    return []

  let res = [seasonId]
  if (!curSeason.isActive) {
    let prevId = seasonId - 1
    let cachedPrev = clanWarInfo.get()?[prevId]
    if (prevId > 0 && !(cachedPrev?.isFinal ?? false))
      res.append(prevId)
  }
  return res
})

let hasSeasonsToFetch = Computed(@() seasonsToFetch.get().len() > 0)
let isWarInfoReqActive = Computed(@() clanWarInfoRequestInProgress.get().len() > 0)

let warInfoRefresh = mkAutoRefresh("clanWarInfo", {
  hasDataToFetch = hasSeasonsToFetch
  isRequestActive = isWarInfoReqActive
  isRefreshAllowed = isReadyToConnect
  action = clan_get_clan_war
  function getRequests() {
    let clanId = currentClanId.get()
    warInfoRequestClanId = clanId
    let curSeasonIdx = curClanWarSeason.get()?.idx
    let isPrevResultReady = isPrevClanWarResultReady.get()
    return seasonsToFetch.get().map(@(seasonId) {
      args = [clanId, seasonId]
      context = { clanId, seasonId, isFinal = seasonId != curSeasonIdx && isPrevResultReady }
    })
  }
  isActual = @(ctx) ctx.clanId == currentClanId.get()
  function onResult(res, ctx) {
    let { seasonId, isFinal = false } = ctx
    clanWarInfo.mutate(@(v) v[seasonId] <- { data = res, isFinal })
  }
})
let canRetryWarInfo = warInfoRefresh.canRetry
let invalidateWarInfo = warInfoRefresh.invalidate

let isWarInfoLoadFailed = Computed(@() hasSeasonsToFetch.get()
  && isTargetWarInfoMissing.get() && !canRetryWarInfo.get())

let isClanWarLoading = Computed(@() clanWarRequestInProgress.get()
  || (hasSeasonsToFetch.get() && isTargetWarInfoMissing.get() && canRetryWarInfo.get()))

isWarInfoReqActive.subscribe(function(isActive) {
  if (!isActive
      && warInfoRequestClanId != NO_CLAN_ID
      && warInfoRequestClanId == currentClanId.get()
      && isTargetWarInfoMissing.get()
      && canRetryWarInfo.get())
    warInfoRefresh.setError()
})

function resetWarInfo() {
  clanWarInfo.set({})
  warInfoRefresh.reset()
}

currentClanId.subscribe(@(_) resetWarInfo())
isLoggedIn.subscribe(@(_) resetWarInfo())

curClanWarSeason.subscribe(@(_) invalidateWarInfo())
isClanWarCampaignChoiceReady.subscribe(@(isReady) isReady ? invalidateWarInfo() : null)

function selectClanWarCampaign(campaign, onSuccess = null) {
  if (!canJoinClanWar.get()
      || clanWarRequestInProgress.get()
      || !isClanWarCampaignChoiceReady.get())
    return false
  let warId = curClanWarId.get()
  let seasonId = curClanWarSeason.get()?.idx
  let clanId = currentClanId.get()
  if (warId == null || seasonId == null || clanId == NO_CLAN_ID || campaign == null)
    return false

  let membersError = clanWarMembersError.get()
  if (membersError != null) {
    openFMsgBox({ text = membersError })
    return false
  }

  select_clan_war_campaign(warId, seasonId, campaign,
    { id = "select_clan_war_campaign", seasonId, clanId, warId, onSuccess })
  return true
}

registerHandler("select_clan_war_campaign", function(res, ctx) {
  if (ctx.clanId != currentClanId.get() || ctx.warId != curClanWarId.get())
    return

  let err = res?.error.message ?? res?.error
  let minClanMembers = curClanWarCfg.get()?.minClanMembers
  if (err == "NOT_ENOUGH_CLAN_MEMBERS" && minClanMembers != null) {
    openFMsgBox({ text = loc("error/NOT_ENOUGH_CLAN_MEMBERS/withCount", { count = minClanMembers }) })
    sendErrorLocIdBqEvent("error/NOT_ENOUGH_CLAN_MEMBERS")
    forceRefreshCurrentClan()
    return
  }
  if (handleClanError(res))
    return

  let { seasonId } = ctx
  if (seasonId in clanWarInfo.get())
    clanWarInfo.mutate(@(v) v.$rawdelete(seasonId))

  invalidateWarInfo()
  if (ctx?.onSuccess != null && seasonId == curClanWarSeason.get()?.idx)
    callHandler(ctx.onSuccess, res)
})

function receiveClanReward() {
  if (clanWarRequestInProgress.get() || !hasUnclaimedClanWarReward.get())
    return
  let season = curClanWarSeason.get()
  let seasonIdx = (season?.idx ?? 0) - 1
  if (seasonIdx < 0)
    return
  receive_clan_war_reward(curClanWarId.get(), seasonIdx)
}

let lastClanWarRewardInfo = mkWatched(persist, "lastClanWarRewardInfo", null)
let hasLastClanWarReward = Computed(@() hasUnclaimedClanWarReward.get() && currentClanId.get() == NO_CLAN_ID)
let lastClanWarSeasonIdx = Computed(@() (curClanWarSeason.get()?.idx ?? 0) - 1)
let lastClanWarReward = Computed(function() {
  let info = lastClanWarRewardInfo.get()
  if (info?.warId != curClanWarId.get() || info?.seasonIdx != lastClanWarSeasonIdx.get())
    return null
  let { campaign, leagueNo, place } = info
  return { campaign, league = leaguesOrder?[leagueNo].name, place }
})

let isLastClanWarRewardReqActive = Computed(@() clanWarRewardInfoInProgress.get() != null)
let lastClanWarRewardRefresh = mkAutoRefresh("lastClanWarReward", {
  hasDataToFetch = Computed(@() hasLastClanWarReward.get() && lastClanWarReward.get() == null)
  isRequestActive = isLastClanWarRewardReqActive
  isRefreshAllowed = isReadyToConnect
  action = get_clan_war_reward_info
  function getRequests() {
    let warId = curClanWarId.get()
    let seasonIdx = lastClanWarSeasonIdx.get()
    return [{ args = [warId, seasonIdx], context = { warId, seasonIdx } }]
  }
  function onResult(res, ctx) {
    let { campaign = null, leagueNo = -1, place = null } = res
    lastClanWarRewardInfo.set({ warId = ctx.warId, seasonIdx = ctx.seasonIdx, campaign, leagueNo, place })
  }
})
let canRetryLastClanWarReward = lastClanWarRewardRefresh.canRetry
let isLastClanWarRewardLoading = Computed(@() hasLastClanWarReward.get() && lastClanWarReward.get() == null
  && canRetryLastClanWarReward.get())

isLastClanWarRewardReqActive.subscribe(function(isActive) {
  if (!isActive && isLastClanWarRewardLoading.get())
    lastClanWarRewardRefresh.setError()
})

isLoggedIn.subscribe(function(_) {
  lastClanWarRewardInfo.set(null)
  lastClanWarRewardRefresh.reset()
})

return {
  LEAGUE_REWARD_SCENE_ID
  curClanWarId
  curClanWarCfg
  curClanWarSeason
  isClanWarActive
  clanWarTimerEndTime
  curClanWarInfo
  clanWarCampaignChoiceEndTime

  openedLeagueRewardsCampaign
  curClanWarLeagueNames
  prevClanWarInfo
  warClans
  clanWarCampaign
  prevClanWarCampaign
  activityCampaign
  hasClanWarGroup
  clanWarMembersError
  clanWarBattlesLimit
  curClanWarEntry
  clanWarBattlesLeft
  warDisplayInfo
  getClanWarLeagueName
  canJoinClanWar
  selectClanWarCampaign
  startClanWarRefresh = warInfoRefresh.startRefresh
  stopClanWarRefresh = warInfoRefresh.stopRefresh
  isWarInfoLoadFailed
  isClanWarLoading

  leagueLootboxBg
  isLeagueRewardsOpen
  leagueRewardsTabId

  hasUnclaimedClanWarReward
  receiveClanReward
  hasLastClanWarReward
  lastClanWarReward
  isLastClanWarRewardLoading
  startLastClanWarRewardRefresh = lastClanWarRewardRefresh.startRefresh
  stopLastClanWarRewardRefresh = lastClanWarRewardRefresh.stopRefresh
  myClanWarPlace
  isClanWarCampaignChoiceReady
  isPrevClanWarResultReady
  clanWarResultsWaitEndTime
}
