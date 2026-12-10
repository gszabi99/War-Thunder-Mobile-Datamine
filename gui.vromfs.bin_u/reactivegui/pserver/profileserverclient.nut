from "%globalsDarg/darg_library.nut" import *
from "console" import register_command
from "dagor.random" import frnd
from "dagor.time" import get_time_msec
from "dagor.workcycle" import defer, deferOnce, setTimeout, resetTimeout
from "eventbus" import eventbus_subscribe, eventbus_send
from "json" import object_to_json_string
import "profile_server" as profile
from "%sqstd/globalState.nut" import hardPersistWatched
from "%appGlobals/clientState/initialState.nut" import isOfflineMenu
from "%appGlobals/gameIdentifiers.nut" import APP_ID
from "%appGlobals/loginState.nut" import isAuthorized
import "%appGlobals/userstats/serverTimeUpdate.nut" as serverTimeUpdate
from "offlineMenuProfile.nut" import offlineActions
from "types" import String, Table


let logPSC = log_with_prefix("[profileServerClient] ")
let startRelogin = @() eventbus_send("login.startRelogin", {})

const MAX_REQUESTS_HISTORY = 20
const PROGRESS_TIMEOUT_SEC = 90 
const RESULT_ID = "pserver.requestResult"
let debugDelay = hardPersistWatched("pserver.debugDelay", 0.0)
let lastRequests = hardPersistWatched("pserver.lastRequests", [])
let progressTimeouts = hardPersistWatched("pserver.inProgress", {}) 
let nextTimeout = keepref(Computed(@() progressTimeouts.get()
  .reduce(function(res, v) {
    local timeout = res
    foreach (timeoutV in v)
      timeout = min(timeout, timeoutV)
    return timeout
  }, 0)))

let sendProgress = @(id, value, isInProgress) eventbus_send($"profile_srv.progressChange", { id, value, isInProgress })
let get_time_sec = @() (get_time_msec() * 0.001).tointeger()

let noNeedLogerrOnErrors = [
  "Couldn't connect to server", "Timeout was reached",
  "RETRY_LIMIT_EXCEED", "OUT_OF_RETRIES", "NO_TOKEN",
  "unknownDeeplinkReward", "notAllowedDeeplinkReward",
  "USER_ALREADY_HAVE_CLAN", "FIELD_REQUIRED", "CLAN_IS_FULL",
  "CLAN_IS_DELETED", "VALIDATOR_SERVER_REJECT_VALUE", "KICK_INACTIVE_DAYS_NOT_REACHED",
  "UNKNOWN_USERID", "SEASON_LOCKED", "NOT_ENOUGH_CLAN_MEMBERS",
  "CLAN_WAR_BATTLES_LIMIT", "CLAN_WAR_SEASON_ENDED", "CLAN_WAR_BREAK_ENDED", "JOINED_CLAN_AFTER_SEASON_START",
  "NOT_IN_CLAN", "CLAN_NOT_IN_LEAGUE"
]
  .totable()

let noNeedLogerrOnErrorPart = [ "Connect Timeout" ]
  .totable()

const retryErrId = " RETRY"
const MAX_RETRIES = 2
local debugError = null

let retryActionsCounter = {}

function startProgress(id, value) {
  if (id == null)
    return
  progressTimeouts.mutate(@(v) getSubTable(v, id)[value] <- get_time_sec() + PROGRESS_TIMEOUT_SEC)
  sendProgress(id, value, true)
}

function stopProgress(id, value) {
  if (id not in progressTimeouts.get())
    return
  progressTimeouts.mutate(function(timeoutValues) {
    timeoutValues[id].$rawdelete(value)
    if (timeoutValues[id].len() == 0)
      timeoutValues.$rawdelete(id)
  })
  sendProgress(id, value, false)
}

function sendResult(resData, id, progressId, progressValue, method, projectId = null) {
  stopProgress(progressId, progressValue)
  eventbus_send("profile_srv.response", { data = resData, id, method, projectId })
}

function collectLastRequestResult(id, data) {
  local reqTime = 0
  lastRequests.mutate(function(v) {
    local req = v.findvalue(@(d) d.id == id)
    if (req == null) {
      req = { id, action = "unknown" }
      if (v.len() >= MAX_REQUESTS_HISTORY)
        v.remove(0)
      v.append(req)
    }
    if (data?.result)
      req.resultKeys <- data.result?.keys()  
    else
      req.error <- data?.error
    reqTime = req?.reqTime ?? 0
  })
  return reqTime
}

function collectLastRequest(id, action, params) {
  lastRequests.mutate(function(v) {
    if (v.len() >= MAX_REQUESTS_HISTORY)
      v.remove(0)
    v.append({ id, action, params, reqTime = get_time_msec() })
  })
}

let paramLogRemap = {
  ["array"] = @(v) $"array:{v.len()}",
  ["table"] = @(v) $"table:{v.len()}",
}

let getParamsLog = @(params) params == null ? "null"
  : object_to_json_string(params.map(@(v) paramLogRemap?[type(v)](v) ?? v))

local doRequest = null 

let needLogerrForError = @(errId) !(errId instanceof String)
  || (errId not in noNeedLogerrOnErrors
      && null == noNeedLogerrOnErrorPart.findvalue(@(p) errId.indexof(p) != null))

eventbus_subscribe(RESULT_ID, function checkAndLogError(msg) {
  local result = clone msg
  let actionFull  = result?.$rawdelete("$action")
  let context = result?.$rawdelete("$context")
  if (actionFull == null) {
    logerr($"PServer request result process: No '$action' in result")
    return
  }
  if (context == null) {
    logerr($"PServer request result process: Empty '$context' in result")
    return
  }

  let { id, params, progressId, progressValue, action, projectId = null, userid = null } = context

  local err = debugError ?? result?.error
  debugError = null
  if (err == null && !(result?.response.success ?? true))
    err = result?.response.error ?? "unknown error"
  let reqTime = collectLastRequestResult(id, result)

  if (err == null) {
    logPSC($"request {id}: {action} completed without error")

    let { timeMs = 0 } = result?.result
    if (reqTime > 0 && timeMs > 0)
      serverTimeUpdate(timeMs, reqTime)
    retryActionsCounter.$rawdelete(action)

    sendResult(result, id, progressId, progressValue, action, projectId)
    return
  }

  local errId = err
  local logErr = err
  if (err instanceof Table && "message" in err) {
    errId = err.message
    logErr = " ".concat(err.message, "code" in err ? $"(code: {err.code})" : "")
  }
  else if (!(err instanceof String)) {
    let dumpStr = object_to_json_string(result)
    logErr = " ".concat("(full answer dump)", dumpStr)
  }

  if (errId instanceof String && errId.endswith(retryErrId)) {
    let count = retryActionsCounter?[action] ?? 0
    if (count < MAX_RETRIES) {
      retryActionsCounter[action] <- count + 1
      doRequest(action, params, id, progressId, progressValue, projectId, userid)
      return
    }
  }

  retryActionsCounter.$rawdelete(action)
  if (needLogerrForError(errId))
    logerr($"[profileServerClient] {action} returned error: {logErr} /*params = {getParamsLog(params)}*/")
  sendResult({ error = err }, id, progressId, progressValue, action, projectId)

  if (errId == "NO_TOKEN")
    deferOnce(startRelogin)
})

function doRequestOnline(action, params, id, progressId, progressValue, projectId, userid) {
  if (!isAuthorized.get()) {
    logPSC($"Skip action {action}, no token")
    sendResult({ error = "Not authorized" }, id, progressId, progressValue, action)
    return
  }

  collectLastRequest(id, action, params)

  let actionEx = $"das.{action}"
  let reqData = {
    method = actionEx
    id = id
    jsonrpc = "2.0"
  }
  if (params != null)
    reqData.params <- params

  let headers = projectId ? { projectId }.__update(userid != null ? { userid } : {}) : { appid = APP_ID }
  let requestData = {
    headers
    add_token = true
    action = actionEx
    data = reqData
  }

  logPSC($"Sending request {id}, method: {action}, params: {getParamsLog(params)}")
  let ctx = { id, params, progressId, progressValue, action, projectId }
  if (userid != null)
    ctx.userid <- userid
  profile.requestEventBus(requestData, RESULT_ID, ctx)
}

function doRequestOffline(action, params, id, progressId, progressValue, projectId, userid) {
  logPSC($"Offline request {id}, method: {action}, params: {getParamsLog(params)}")
  defer(function() {
    let actionHandler = offlineActions?[action]
    eventbus_send(RESULT_ID,
      {
        ["$action"] = $"das.{action}",
        ["$context"] = { id, params, progressId, progressValue, action, projectId }.__update(userid != null ? { userid } : {}),
        error = actionHandler == null ? "Method does not supported offline" : null,
        result = actionHandler?(params),
      })
  })
}

doRequest = isOfflineMenu ? doRequestOffline : doRequestOnline

function requestImpl(msg) {
  let { id, data } = msg
  let { progressId = null, progressValue = null } = data
  startProgress(progressId, progressValue)
  doRequest(data.method, data?.params, id, progressId, progressValue, data?.projectId, data?.userid)
}

local request = requestImpl
function updateDebugDelay() {
  request = (debugDelay.get() <= 0) ? requestImpl
    : function(msg) {
        startProgress(msg.data?.progressId, msg.data?.progressValue)
        setTimeout(max(0.2, frnd()) * debugDelay.get(), @() requestImpl(msg))
      }
}
updateDebugDelay()
debugDelay.subscribe(@(_) updateDebugDelay())

function debugLastRequests() {
  log("lastRequests: ")
  debugTableData(lastRequests.get(), { recursionLevel = 7 })
}

function debugProgressTimeouts() {
  log("progressTimeouts: ")
  debugTableData(progressTimeouts.get(), { recursionLevel = 1 })
}

function checkTimeouts() {
  let time = get_time_sec()
  let finished = []
  foreach (id, timeoutValues in progressTimeouts.get())
    foreach (value, timeout in timeoutValues)
      if (timeout <= time)
        finished.append({ id, value })
  if (finished.len() == 0)
    return
  progressTimeouts.mutate(function(timeoutValues) {
    foreach (v in finished) {
      timeoutValues[v.id].$rawdelete(v.value)
      if (timeoutValues[v.id].len() == 0)
        timeoutValues.$rawdelete(v.id)
    }
  })
  finished.each(@(v) sendProgress(v.id, v.value, false))
}
checkTimeouts()
let startNextTimer = @(t) t <= 0 ? null : resetTimeout(t - get_time_sec(), checkTimeouts)
startNextTimer(nextTimeout.get())
nextTimeout.subscribe(startNextTimer)

eventbus_subscribe("profile_srv.request", @(msg) request(msg))
eventbus_subscribe("profile_srv.debugLastRequests", debugLastRequests)


register_command(@(delay) debugDelay.set(delay), "pserver.delay_requests")
register_command(debugLastRequests, "pserver.debug_last_requests")
register_command(debugProgressTimeouts, "pserver.debug_progress_timeouts")
register_command(function(errId) { debugError = errId }, "pserver.debug_next_request_error")
