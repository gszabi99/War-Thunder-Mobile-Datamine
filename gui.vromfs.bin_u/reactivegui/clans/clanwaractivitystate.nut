from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/autoRefresh.nut" import mkAutoRefresh
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/profileStates.nut" import myUserId
from "%appGlobals/pServer/pServerApi.nut" import registerHandler, clan_get_clan_war_activity, clanWarActivityInProgress
from "%rGui/clans/clanWarState.nut" import curClanWarSeason, isClanWarActive, curClanWarInfo,
  clanWarCampaign, activityCampaign, curClanWarEntry, getClanWarLeagueName,
  isClanWarLoading, isWarInfoLoadFailed, startClanWarRefresh, stopClanWarRefresh
from "%rGui/clans/currentClanState.nut" import currentClanId, NO_CLAN_ID, isReadyToConnect


const ACTIVITY_LIFETIME_MS = 60000
const CLAN_WAR_COMMON_CAMPAIGN = "battle_common"

let clanWarActivity = mkWatched(persist, "clanWarActivity", {})

let activitySeasonIdx = Computed(@() curClanWarSeason.get()?.idx)
let activityLeague = Computed(@() getClanWarLeagueName(curClanWarInfo.get(), activityCampaign.get()))

let curActivity = Computed(@() clanWarActivity.get()?[activitySeasonIdx.get()]?[isClanWarActive.get()])
let myActivity = Computed(@() curActivity.get()?.members.findvalue(@(m) m?.userId == myUserId.get()))

let isActivityReqActive = Computed(@() clanWarActivityInProgress.get().len() > 0)
let hasActivityToShow = Computed(@() activitySeasonIdx.get() != null && currentClanId.get() != NO_CLAN_ID
  && clanWarCampaign.get() != null)

function requestActivity() {
  let clanId = currentClanId.get()
  let seasonId = activitySeasonIdx.get()
  let isActive = isClanWarActive.get()
  clan_get_clan_war_activity(clanId, seasonId, isActive ? clanWarCampaign.get() : CLAN_WAR_COMMON_CAMPAIGN,
    { id = "clan_get_clan_war_activity", clanId, seasonId, isActive })
}

let activityRefresh = mkAutoRefresh("clanWarActivity", hasActivityToShow, isActivityReqActive,
  isReadyToConnect, ACTIVITY_LIFETIME_MS, requestActivity)
let canRetryActivity = activityRefresh.canRetry
let invalidateActivity = activityRefresh.invalidate

let isActivityLoading = Computed(@() isClanWarLoading.get()
  || (hasActivityToShow.get() && curActivity.get() == null && canRetryActivity.get()))
let isActivityLoadFailed = Computed(@() curActivity.get() == null
  && (isWarInfoLoadFailed.get() || (hasActivityToShow.get() && !canRetryActivity.get())))

registerHandler("clan_get_clan_war_activity", function(res, ctx) {
  if (ctx.clanId != currentClanId.get())
    return
  if (res?.error != null) {
    activityRefresh.setError()
    return
  }
  let { seasonId, isActive } = ctx
  clanWarActivity.mutate(@(v) getSubTable(v, seasonId)[isActive] <- res)
})

function resetActivity() {
  clanWarActivity.set({})
  activityRefresh.reset()
}

currentClanId.subscribe(@(_) resetActivity())
isLoggedIn.subscribe(@(_) resetActivity())
activitySeasonIdx.subscribe(@(_) invalidateActivity())
isClanWarActive.subscribe(@(_) invalidateActivity())
curClanWarEntry.subscribe(@(_) invalidateActivity())

function startClanWarActivityRefresh(viewerId) {
  activityRefresh.startRefresh(viewerId)
  startClanWarRefresh(viewerId)
}

function stopClanWarActivityRefresh(viewerId) {
  activityRefresh.stopRefresh(viewerId)
  stopClanWarRefresh(viewerId)
}

return {
  activityLeague
  curActivity
  myActivity
  isActivityLoading
  isActivityLoadFailed
  startClanWarActivityRefresh
  stopClanWarActivityRefresh
}
