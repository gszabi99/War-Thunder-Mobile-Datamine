from "%globalsDarg/darg_library.nut" import *
from "dagor.time" import get_time_msec
from "dagor.workcycle" import clearTimer, deferOnce, resetTimeout
from "app" import get_game_version_str
from "eventbus" import eventbus_send, eventbus_subscribe
from "guiMission" import get_meta_mission_info_by_name
from "guiOptions" import get_gui_option, addUserOption
from "matching.errors" import SERVER_ERROR_INTERNAL, SERVER_ERROR_REQUEST_REJECTED, SERVER_ERROR_NOT_IN_QUEUE
from "%sqstd/underscore.nut" import isEqual
from "%appGlobals/clustersState.nut" import REACHABILITY_CHECK_TIMEOUT_SEC
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%appGlobals/gameModes/gameModes.nut" import allGameModes, gameModeQueueGroups
from "%appGlobals/loginState.nut" import isMatchingConnected
from "%rGui/matching/matchingApi.nut" import matchingRequest, matchingRegisterHandler, matching_subscribe
from "%appGlobals/openForeignMsgBox.nut" import openFMsgBox
from "%appGlobals/pServer/pServerApi.nut" import registerHandler
from "%appGlobals/pServer/pServerJwt.nut" import decodeJwtAndHandleErrors
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
import "%appGlobals/pServer/servProfile.nut" as servProfile
from "%appGlobals/permissions.nut" import can_send_hosts_reachability_to_matching
from "%appGlobals/profileStates.nut" import myUserId
import "%appGlobals/queueState.nut" as queueState
from "%appGlobals/squadState.nut" import isInSquad, squadMembers, isSquadLeader, squadLeaderCampaign, queueDataCheckTime
from "%appGlobals/teams.nut" import TEAM_ANY
from "%appGlobals/userstats/serverTime.nut" import serverTime
from "%rGui/clans/clanToken.nut" import clanToken, refreshClanToken
from "%rGui/clans/currentClanState.nut" import hasConfirmedClan
from "%rGui/queue/queueGameVersion.nut" import isActualVersionNonUpdatable
from "%rGui/battleData/queueData.nut" import queueData, queueClanToken, isQueueDataActual, actualizeQueueData, curUnitInfo
from "%rGui/battleData/userstatStats.nut" import isStatsActual, actualizeStats, allowSendOldStats, oldStatSendTime
from "%rGui/style/stdColors.nut" import userlogTextColor
from "optimalClusters.nut" import isHostsReachabilityValid, requestHostsReachability, getClustersAndHostsForQueue
import "showMatchingError.nut" as showMatchingError


let logQ = log_with_prefix("[QUEUE] ")
let { curQueue, isInQueue, curQueueState, queueStates, jwtUserstat,
  QS_REQUEST_STATS, QS_ACTUALIZE, QS_CHECK_GAME_VERSION, QS_CHECK_PENALTY, QS_ACTUALIZE_SQUAD, QS_CHECK_HOSTS,
    QS_ACTUALIZE_CLAN_TOKENS, QS_JOINING, QS_IN_QUEUE, QS_LEAVING
} = queueState


const CLAN_TOKEN_WAIT_SEC = 15
const CLAN_TOKEN_EXPIRED = "MATCH.CLAN_TOKEN_EXPIRED"
const CLAN_TOKEN_INVALID = "MATCH.CLAN_TOKEN_INVALID"

let isSquadActualizeSend = mkWatched(persist, "isSquadActualizeSend", false)
let USEROPT_ALLOW_JIP = addUserOption("USEROPT_ALLOW_JIP")
let lastQueueStatsJwt = mkWatched(persist, "lastQueueStatsJwt", null)

isInQueue.subscribe(@(_) isSquadActualizeSend.set(false))
curQueueState.subscribe(@(v) logQ($"Queue state changed to: {queueStates.findindex(@(s) s == v)}"))

let setQueueState = @(state) curQueue.mutate(@(q) q.state = state)
let destroyQueue = @() curQueue.set(null)

let waitingForClanTokens = keepref(Computed(@() curQueueState.get() == QS_ACTUALIZE_CLAN_TOKENS))

function failClanTokenEnqueue(reason) {
  logerr($"[QUEUE] Clan token error: {reason}")
  showMatchingError({ error = SERVER_ERROR_INTERNAL })
  destroyQueue()
}

function tryEnqueue(waitTimedOut) {
  let queue = curQueue.get()
  if (queue?.state != QS_ACTUALIZE_CLAN_TOKENS)
    return

  let myUid = myUserId.get().tostring()
  let members = squadMembers.get()
  let players = {}
  foreach (uid, player in queue.params.players) {
    let isLocalPlayer = uid == myUid
    let member = isLocalPlayer ? null : members?[uid.tointeger()]
    if (!isLocalPlayer && member == null)
      continue

    let jwt = isLocalPlayer ? queueClanToken.get() : member?.clanToken
    let hasClanToken = type(jwt) == "string" && jwt != ""
    if (!hasClanToken && isLocalPlayer && hasConfirmedClan.get()) {
      if (waitTimedOut)
        failClanTokenEnqueue($"Clan token wait timed out for player {uid}")
      return
    }

    players[uid] <- hasClanToken ? { ...player, clanToken = jwt } : player
  }

  setQueueState(QS_JOINING)
  matchingRequest("match.enqueue", { ...queue.params, players }, { id = "onJoinQueue", params = queue.params, players })
}

let trySendEnqueueRequest = @() tryEnqueue(false)
let clanTokenWaitTimeout = @() tryEnqueue(true)
waitingForClanTokens.subscribe(@(active) active ? null : clearTimer(clanTokenWaitTimeout))
queueClanToken.subscribe(@(_) deferOnce(trySendEnqueueRequest))
hasConfirmedClan.subscribe(@(_) deferOnce(trySendEnqueueRequest))

let writeJwtData = @() curQueue.mutate(function(q) {
  let { payload = {}, jwt = "" } = queueData.get()
  let myParams = { profileJwt = jwt, statsJwt = jwtUserstat.get() ?? "" }

  q.state = QS_ACTUALIZE_SQUAD
  q.params = q.params.__merge({
    players = { [myUserId.get().tostring()] = myParams }
  })
  q.unitInfo <- queueData.get()?.unitInfo
  logQ($"Queue ", q.unitInfo, " params by token: ", payload)
})

function actualizeSquadQueueOnce() {
  if (isSquadActualizeSend.get())
    return
  isSquadActualizeSend.set(true)
  queueDataCheckTime.set(serverTime.get())
}

function isModeFitParams(m, queueParams) {
  let { mode = null, game_modes_list = null } = queueParams
  return (mode != null && m.name == mode) || (game_modes_list != null && game_modes_list.contains(m.gameModeId))
}

function getGameModeGroupsByParams(gameModeQueueGroupsV, queueParams) {
  let res = []
  foreach (group in gameModeQueueGroupsV)
    if (null != group.findvalue(@(m) isModeFitParams(m, queueParams)))
      res.extend(group)
  return res.sort(@(a, b) (a?.name ?? "") <=> (b?.name ?? ""))
}

function isModeInParams(modeName, allGms, queueParams) {
  let { mode = null, game_modes_list = null } = queueParams
  if (mode != null)
    return modeName == mode
  if (game_modes_list != null)
    return null != game_modes_list.findvalue(@(id) allGms?[id].name == modeName)
  return false
}

function tryWriteMembersData() {
  let playersUpd = {}
  let campaign = squadLeaderCampaign.get()
  let modeList = getGameModeGroupsByParams(gameModeQueueGroups.get(), curQueue.get()?.params)

  foreach (uid, m in squadMembers.get()) {
    if (uid == myUserId.get())
      continue
    let { queueToken = "", statsToken = "", units = {}, gameVersion = null } = m
    if (queueToken == "") {
      logQ($"Squad member {uid} has invalid queue token. wait for validation.")
      actualizeSquadQueueOnce()
      return
    }
    let { payload = null } = decodeJwtAndHandleErrors(queueToken)
    if (payload == null) {
      logQ($"Squad member {uid} has invalid queue token. wait for validation.")
      actualizeSquadQueueOnce()
      return
    }
    let { crafts_info = null, penaltyEndTimeList = null } = payload
    let isSlots = (serverConfigs.get()?.campaignCfg[campaign].totalSlots ?? 0) > 0
    local unitInfo = units?[campaign]
    let tokenUnitInfo = isSlots ? crafts_info?.map(@(u) u.name) : [crafts_info?[0].name]

    if (!isEqual(unitInfo, tokenUnitInfo)) {
      logQ($"Squad member {uid} token unit ", tokenUnitInfo, " not same with unit ", unitInfo, ". wait for validation.")
      actualizeSquadQueueOnce()
      return
    }

    local needCheckByCampaign = false
    foreach (mode in modeList) {
      let { penaltyId = "", reqGameVersion = null } = mode?.mission_decl
      if (!isActualVersionNonUpdatable(reqGameVersion, gameVersion)) {
        openFMsgBox({ text = loc("multiplayer/queueIncorrectGameVersionSquad") })
        curQueue.set(null)
        return
      }

      if (penaltyId == "")
        needCheckByCampaign = true
      else if ((penaltyEndTimeList?[penaltyId] ?? 0) > serverTime.get()) {
        openFMsgBox({ text = loc("multiplayer/queuePenaltySquad") })
        curQueue.set(null)
        return
      }
    }
    if ((modeList.len() == 0 || needCheckByCampaign) && ((penaltyEndTimeList?[campaign] ?? 0) > serverTime.get())) {
      openFMsgBox({ text = loc("multiplayer/queuePenaltySquad") })
      curQueue.set(null)
      return
    }
    playersUpd[uid.tostring()] <- { profileJwt = queueToken, statsJwt = statsToken }
  }

  curQueue.mutate(function(q) {
    q.params.players = q.params.players.__merge(playersUpd)
    q.state = QS_CHECK_HOSTS
    logQ($"Add {playersUpd.len()} squad members to queue state")
  })
}

function addClustersInfoAndContinue() {
  if (curQueueState.get() != QS_CHECK_HOSTS)
    return
  let { clusters, denied_hosts } = getClustersAndHostsForQueue(squadMembers.get())
  let hasDeniedHosts = denied_hosts.len() != 0
  curQueue.mutate(function(q) {
    q.params = q.params.__merge(can_send_hosts_reachability_to_matching.get() && hasDeniedHosts
      ? { clusters, denied_hosts }
      : { clusters })
    q.state = QS_ACTUALIZE_CLAN_TOKENS
    logQ($"Set clusters {",".join(clusters)}")
    if (hasDeniedHosts)
      logQ($"Set denied_hosts {",".join(denied_hosts)}")
  })
}

eventbus_subscribe("hosts_reachability_validated", @(_) addClustersInfoAndContinue())

registerHandler("onActiveQueueActualizeData",
  function(res) {
    if (("error" in res) && curQueueState.get() == QS_ACTUALIZE)
      curQueue.set(null)
  })

let queueSteps = {
  [QS_REQUEST_STATS] = function() {
    if (isStatsActual.get() || allowSendOldStats.get())
      setQueueState(QS_ACTUALIZE)
    else {
      actualizeStats()
      resetTimeout(oldStatSendTime, @() curQueueState.get() != QS_REQUEST_STATS ? null : setQueueState(QS_ACTUALIZE))
    }
  },

  [QS_ACTUALIZE] = function() {
    if (isQueueDataActual.get())
      setQueueState(QS_CHECK_GAME_VERSION)
    else
      actualizeQueueData("onActiveQueueActualizeData")
  },

  [QS_CHECK_GAME_VERSION] = function() {
    let modeList = getGameModeGroupsByParams(gameModeQueueGroups.get(), curQueue.get()?.params)
    let gameVersion = get_game_version_str()
    foreach (mode in modeList) {
      let { penaltyId = "", reqGameVersion = null } = mode?.mission_decl
      if (!isActualVersionNonUpdatable(reqGameVersion, gameVersion)) {
        curQueue.set(null)
        openFMsgBox({
          text = loc("multiplayer/queueIncorrectGameVersion/common", {
            name = colorize(userlogTextColor,
            penaltyId != ""
              ? loc($"penaltyId/{penaltyId}")
              : loc("penaltyId/campaign", { campaign = loc(getCampaignPresentation(mode?.campaign).headerLocId) }))
          })
        })
        return
      }
    }

    setQueueState(QS_CHECK_PENALTY)
  },

  [QS_CHECK_PENALTY] = function() {
    let modeList = getGameModeGroupsByParams(gameModeQueueGroups.get(), curQueue.get()?.params)
    foreach (mode in modeList) {
      let { penaltyId = "" } = mode?.mission_decl
      let byMissionPenaltyId = penaltyId != ""
      if (!byMissionPenaltyId && mode?.campaign == null)
        continue

      let mName = mode?.mission_decl.missions_list.findindex(@(_) true) ?? mode?.name ?? ""
      if (get_meta_mission_info_by_name(mName)?.gt_ffa)
        continue

      let { campaign, headerLocId } = getCampaignPresentation(mode?.campaign)
      let actPenaltyId = byMissionPenaltyId ? penaltyId : campaign
      if ((servProfile.get()?.penalties[actPenaltyId].penaltyEndTime ?? 0) <= serverTime.get())
        continue

      curQueue.set(null)
      openFMsgBox({
        text = loc("multiplayer/queuePenalty/common",
          { name = byMissionPenaltyId
              ? loc($"penaltyId/{penaltyId}")
              : loc("penaltyId/campaign", { campaign = loc(headerLocId) })})
      })
      return
    }

    writeJwtData()
  },

  [QS_ACTUALIZE_SQUAD] = function() {
    if (!isInSquad.get())
      setQueueState(QS_CHECK_HOSTS)
    else
      tryWriteMembersData()
  },

  [QS_CHECK_HOSTS] = function() {
    if (isHostsReachabilityValid())
      addClustersInfoAndContinue()
    else {
      requestHostsReachability() 
      resetTimeout(REACHABILITY_CHECK_TIMEOUT_SEC + 1, addClustersInfoAndContinue) 
      logQ("Requested hosts reachability")
    }
  },

  [QS_ACTUALIZE_CLAN_TOKENS] = function() {
    trySendEnqueueRequest()
    if (curQueue.get()?.state == QS_ACTUALIZE_CLAN_TOKENS)
      resetTimeout(CLAN_TOKEN_WAIT_SEC, clanTokenWaitTimeout)
  },

  [QS_IN_QUEUE] = function() {
    lastQueueStatsJwt.set(jwtUserstat.get()) 
    curQueue.mutate(@(q) q.activateTime <- get_time_msec())
  },

  [QS_LEAVING] = @() matchingRequest("match.leave_queue", {}, "onLeaveQueue"),
}

matchingRegisterHandler("onJoinQueue", function(response, context) {
  let queue = curQueue.get()
  if (queue?.state != QS_JOINING || !isEqual(queue.params, context.params))
    return

  let errorId = response?.error_id
  if (errorId == CLAN_TOKEN_EXPIRED || errorId == CLAN_TOKEN_INVALID) {
    let myUid = myUserId.get()
    let sentToken = context.players?[myUid.tostring()].clanToken
    let cachedToken = clanToken.get()?.jwt
    if (errorId == CLAN_TOKEN_EXPIRED && sentToken != null && context.players.len() == 1
        && !(queue?.clanTokenRetried ?? false)) {
      curQueue.mutate(function(q) {
        q.state = QS_ACTUALIZE_CLAN_TOKENS
        q.clanTokenRetried <- true
      })
      if (cachedToken == null || cachedToken == sentToken)
        refreshClanToken()
      return
    }

    if (errorId == CLAN_TOKEN_INVALID && sentToken != null && cachedToken == sentToken)
      clanToken.set(null)
    failClanTokenEnqueue($"match.enqueue returned {errorId}")
    return
  }

  if (showMatchingError(response))
    curQueue.set(null)
  else
    setQueueState(QS_IN_QUEUE)
})

matchingRegisterHandler("onLeaveQueue", function(response) {
  if (!isInQueue.get())
    return
  let errorId = response?.error
  if (errorId == SERVER_ERROR_REQUEST_REJECTED)
    eventbus_send("setWaitForQueueRoom", true)
  else if (errorId != SERVER_ERROR_NOT_IN_QUEUE)
    showMatchingError(response)
  destroyQueue()
})

let doStepAction = @() queueSteps?[curQueueState.get()]()
let doStepActionDelayed = @() deferOnce(doStepAction)
doStepActionDelayed()

curQueueState.subscribe(@(_) doStepActionDelayed())

let leaveQueue = @() isInQueue.get() ? setQueueState(QS_LEAVING) : null

isQueueDataActual.subscribe(function(v) {
  if (!v)
    return
  if (curQueueState.get() == QS_ACTUALIZE)
    setQueueState(QS_CHECK_GAME_VERSION)
  else if (curQueueState.get() == QS_CHECK_PENALTY)
    writeJwtData()
})
isStatsActual.subscribe(function(v) {
  if (!v)
    return
  if (curQueueState.get() == QS_REQUEST_STATS)
    setQueueState(QS_ACTUALIZE)
})
allowSendOldStats.subscribe(function(v) {
  if (!v)
    return
  if (curQueueState.get() == QS_REQUEST_STATS)
    setQueueState(QS_ACTUALIZE)
})

curUnitInfo.subscribe(function(_) {  
  if (!isInQueue.get())
    return
  logQ("Leave queue by curUnitInfo change")
  leaveQueue()
})

squadMembers.subscribe(function(v) {
  if (!isInQueue.get() || !isSquadLeader.get())
    return

  foreach(uid, m in squadMembers.get())
    if (uid != myUserId.get() && !m?.ready) {
      logQ("Leave queue because member become not ready")
      leaveQueue()
      return
    }

  if (curQueue.get()?.state == QS_ACTUALIZE_CLAN_TOKENS) {
    deferOnce(trySendEnqueueRequest)
    return
  }

  if (curQueueState.get() != QS_ACTUALIZE_SQUAD)
    return
  if (v.len() <= 1) 
    leaveQueue()
  else
    tryWriteMembersData()
})

function joinQueue(params, queueContext = null) {
  if (isInQueue.get()) {
    logerr("Try to join new queue while in queue")
    return
  }
  let paramsExt = {
    team = TEAM_ANY
    jip = get_gui_option(USEROPT_ALLOW_JIP) ?? true
  }.__update(params)
  logQ("Request join queue: ", paramsExt)
  curQueue.set({ state = QS_REQUEST_STATS, params = paramsExt, queueContext })
}

matching_subscribe("match.notify_queue_join", function(params) {
  logQ("match.notify_queue_join ", params)
  if (!isInQueue.get()) {
    curQueue.set({ state = QS_IN_QUEUE, params })
    return
  }
  let { mode = "" } = params
  if (!isModeInParams(mode, allGameModes.get(), curQueue.get().params))
    return
  curQueue.mutate(@(v) v.__update({ state = QS_IN_QUEUE }))
})

matching_subscribe("match.notify_queue_leave", function(params) {
  logQ("match.notify_queue_leave ", params)
  if (!isInQueue.get() || curQueue.get() == null)
    return
  let cluster = params?.cluster
  if (cluster == null) { 
    destroyQueue()
    return
  }
  let { mode = "" } = params
  if (!isModeInParams(mode, allGameModes.get(), curQueue.get().params))
    return
  destroyQueue()
})

eventbus_subscribe("leaveQueue", @(_) leaveQueue())

isMatchingConnected.subscribe(@(_) destroyQueue())

return queueState.__merge({
  joinQueue
  leaveQueue
  destroyQueue
  lastQueueStatsJwt
})