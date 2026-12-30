from "%globalsDarg/darg_library.nut" import *
from "eventbus" import eventbus_send
from "%sqstd/globalState.nut" import hardPersistWatched
from "%appGlobals/clientState/clientState.nut" import battleSessionId, isInMenu, isInMpSession
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/openForeignMsgBox.nut" import openFMsgBox
from "%appGlobals/pServer/campaign.nut" import curCampaign, setCampaign
from "%appGlobals/pServer/pServerApi.nut" import registerHandler, set_clan_war_session_id, set_clan_war_break_session_id,
  localizePServerError
from "%appGlobals/queueState.nut" import curQueue, isInQueue
from "%appGlobals/squadState.nut" import isInSquad, isSquadLeader, squadLeaderState, squadId, squadMembers,
  isSquadNotEmpty
from "%rGui/clans/clanState.nut" import getClanErrorId
from "%rGui/clans/clanWarState.nut" import curClanWarId, curClanWarCfg, curClanWarSeason, clanWarCampaign,
  clanWarBattlesLeft, hasClanWarGroup, clanWarMembersError, isClanWarActive, isClanWarCampaignChoiceReady
from "%rGui/clans/currentClanState.nut" import currentClanId, NO_CLAN_ID, myClanJoinTime, hasConfirmedClan,
  isClanInfoUpToDate, isCurrentClanRefreshing
from "%rGui/components/msgBox.nut" import openMsgBox
from "%rGui/contacts/contact.nut" import allContacts, getContactNick
from "%rGui/gameModes/gameModeState.nut" import randomBattleMode
from "%rGui/queue/queueGameVersion.nut" import tryOpenQueueGameVersionWnd
import "%rGui/queue/queuePenaltyWnd.nut" as tryOpenQueuePenaltyWnd
from "%rGui/squad/squadManager.nut" import bindSquadROVar
from "%rGui/style/stdColors.nut" import nameColor
from "types" import String


const DECLARE_BATTLE_ID = "clanWar.declareBattle"

let queuedClanWarBattle = hardPersistWatched("clanWarBattle.queued", null)
let declareErrorId = hardPersistWatched("clanWarBattle.declareErrorId", null)

bindSquadROVar("clanWarBattle", queuedClanWarBattle)
bindSquadROVar("clanId", currentClanId)
bindSquadROVar("clanWarBattlesLeft", clanWarBattlesLeft)

let getMemberNames = @(members) ", ".join(members.keys()
  .map(@(uid) getContactNick(allContacts.get()?[uid.tostring()]))
  .sort()
  .map(@(nick) colorize(nameColor, nick)))

let clanWarTrainingError = Computed(@() !hasConfirmedClan.get() || !isClanInfoUpToDate.get()
  || isCurrentClanRefreshing.get() ? loc("msgbox/please_wait") : clanWarMembersError.get())

function getClanWarQueueError(battle) {
  let season = curClanWarSeason.get()
  if (battle.warId != curClanWarId.get() || season == null
      || battle.seasonIdx != season.idx || battle.isActive != season.isActive)
    return loc("matching/SERVER_ERROR_MODE_UNAVAILABLE")
  if (clanWarCampaign.get() == null)
    return loc(isClanWarCampaignChoiceReady.get() ? "clanWar/leaderNotSelectCampaign" : "clanWar/waitNextWar")
  let trainingError = season.isActive ? null : clanWarTrainingError.get()
  if (trainingError != null)
    return trainingError
  if (!isInSquad.get())
    return null
  let clanId = currentClanId.get()
  let members = squadMembers.get().filter(@(_, uid) uid != squadId.get())
  let clanMembers = members.filter(@(m) m?.clanId != null && m.clanId != NO_CLAN_ID) 
  let otherClanMembers = clanMembers.filter(@(m) m.clanId != clanId)
  if (otherClanMembers.len() > 0)
    return loc("clanWar/toBattle/squadOtherClan", { names = getMemberNames(otherClanMembers) })
  if (members.findindex(@(m) m?.clanId == null || m?.campaign != battle.campaign) != null) 
    return loc("squad/not_all_ready")
  let noBattlesMembers = clanMembers.filter(@(m) (m?.clanWarBattlesLeft ?? 0) <= 0)
  return noBattlesMembers.len() == 0 ? null
    : loc("clanWar/toBattle/squadNoBattlesLeft", { names = getMemberNames(noBattlesMembers) })
}

function queueClanWarBattle(battle) {
  let mode = randomBattleMode.get()
  if (mode == null) {
    openMsgBox({ text = loc("clanWar/toBattle/noMode") })
    return
  }
  let queueError = getClanWarQueueError(battle)
  if (queueError != null) {
    openMsgBox({ text = queueError })
    return
  }
  let { gameModeId } = mode
  let queueContext = { clanWarBattle = battle }
  if (tryOpenQueueGameVersionWnd(mode?.campaign, mode)
      || tryOpenQueuePenaltyWnd(mode?.campaign, mode, { id = "queueToGameMode", modeId = gameModeId, queueContext }))
    return
  eventbus_send("queueToGameMode", { modeId = gameModeId, queueContext })
}

let openCurPresetMsgBox = @(battle) openMsgBox({
  text = loc("clanWar/toBattle/curPreset")
  buttons = [
    { id = "cancel", isCancel = true }
    { text = loc("mainmenu/toBattle/short"), styleId = "BATTLE", isDefault = true,
      cb = @() queueClanWarBattle(battle)
    }
  ]
})

let needWarCampaignSwitch = Computed(@() curCampaign.get() != clanWarCampaign.get()
  && isSquadLeader.get())

let hasJoinedClanAfterWarStart = Computed(function() {
  let season = curClanWarSeason.get()
  return (season?.isActive ?? false) && (myClanJoinTime.get() ?? 0) > season.start
})

let canPlayClanWarBattle = Computed(@() currentClanId.get() != NO_CLAN_ID
  && clanWarCampaign.get() != null
  && clanWarBattlesLeft.get() > 0
  && (isClanWarActive.get() ? hasClanWarGroup.get() : clanWarTrainingError.get() == null)
  && randomBattleMode.get() != null
  && !hasJoinedClanAfterWarStart.get())

function startClanWarBattle() {
  let warId = curClanWarId.get()
  let season = curClanWarSeason.get()
  let campaign = clanWarCampaign.get()

  if (warId == null || season == null)
    return
  if (campaign == null) {
    openMsgBox({
      text = loc(isClanWarCampaignChoiceReady.get() ? "clanWar/leaderNotSelectCampaign" : "clanWar/waitNextWar")
    })
    return
  }
  let trainingError = season.isActive ? null : clanWarTrainingError.get()
  if (trainingError != null) {
    openMsgBox({ text = trainingError })
    return
  }
  if (isInQueue.get()) {
    openMsgBox({ text = loc("clanWar/toBattle/inQueue") })
    return
  }
  if (isInSquad.get() && !isSquadLeader.get()) {
    openMsgBox({ text = loc("squad/only_leader_can_queue") })
    return
  }
  if (isClanWarActive.get() && !hasClanWarGroup.get()) {
    openMsgBox({ text = loc("clanWar/toBattle/noGroup", { count = curClanWarCfg.get()?.minClanMembers ?? 0 }) })
    return
  }
  if (clanWarBattlesLeft.get() <= 0) {
    openMsgBox({ text = loc("error/CLAN_WAR_BATTLES_LIMIT") })
    return
  }

  if (hasJoinedClanAfterWarStart.get()) {
    openMsgBox({ text = loc("error/JOINED_CLAN_AFTER_SEASON_START") })
    return
  }

  let battle = { warId, seasonIdx = season.idx, isActive = season.isActive, campaign }
  if (curCampaign.get() == campaign) {
    let queueError = getClanWarQueueError(battle)
    if (queueError != null)
      openMsgBox({ text = queueError })
    else
      openCurPresetMsgBox(battle)
    return
  }

  openMsgBox({
    text = loc("clanWar/toBattle/switchCampaign", {
      curCampaign = colorize(nameColor, loc(getCampaignPresentation(curCampaign.get()).headerLocId))
      campaign = colorize(nameColor, loc(getCampaignPresentation(campaign).headerLocId))
    })
    buttons = [
      { id = "cancel", isCancel = true }
      { id = "continue", styleId = "PRIMARY", isDefault = true,
        function cb() {
          setCampaign(campaign)
          if (!isSquadNotEmpty.get())
            openCurPresetMsgBox(battle)
        }
      }
    ]
  })
}

curQueue.subscribe(@(queue) queue == null ? null
  : queuedClanWarBattle.set(queue?.queueContext.clanWarBattle))

function declareClanWarBattle(battle, sessionId, context = null) {
  let { warId, seasonIdx, isActive, campaign } = battle
  if (isActive)
    set_clan_war_session_id(warId, seasonIdx, campaign, sessionId, context)
  else
    set_clan_war_break_session_id(warId, seasonIdx, sessionId, context)
}

battleSessionId.subscribe(function(sessionId) {
  let battle = queuedClanWarBattle.get()
  if (sessionId == -1 || battle == null || battle?.sessionId != null)
    return
  queuedClanWarBattle.set({ ...battle, sessionId })
  declareClanWarBattle(battle, sessionId, { id = DECLARE_BATTLE_ID })
})

let squadClanWarSessionId = keepref(Computed(function() {
  let leader = squadLeaderState.get()
  let sessionId = isSquadLeader.get() || leader?.clanId != currentClanId.get() ? null
    : leader?.clanWarBattle.sessionId
  return isInMpSession.get() && sessionId == battleSessionId.get() ? sessionId : null
}))

squadClanWarSessionId.subscribe(@(sessionId) sessionId == null ? null
  : declareClanWarBattle(squadLeaderState.get().clanWarBattle, sessionId))

registerHandler(DECLARE_BATTLE_ID, function(res, _) {
  let errId = getClanErrorId(res?.error)
  if (errId instanceof String && errId == errId.toupper())
    declareErrorId.set(errId)
})

let needShowDeclareError = keepref(Computed(@() declareErrorId.get() != null && isInMenu.get()))
needShowDeclareError.subscribe(function(v) {
  if (!v)
    return
  openFMsgBox({ text = localizePServerError(declareErrorId.get()).text })
  declareErrorId.set(null)
})

isLoggedIn.subscribe(function(isLogged) {
  if (isLogged)
    return
  queuedClanWarBattle.set(null)
  declareErrorId.set(null)
})
currentClanId.subscribe(@(_) queuedClanWarBattle.set(null))

return {
  startClanWarBattle,
  needWarCampaignSwitch,
  canPlayClanWarBattle,
  hasJoinedClanAfterWarStart,
  getClanWarQueueError
}
