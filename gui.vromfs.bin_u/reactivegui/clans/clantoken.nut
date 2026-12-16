from "%globalsDarg/darg_library.nut" import *
from "dagor.workcycle" import deferOnce, resetTimeout
from "%sqstd/globalState.nut" import hardPersistWatched
from "%appGlobals/clanConsts.nut" import DEFAULT_TOKEN_LIFE_SEC
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/timeoutExt.nut" import resetExtTimeout, clearExtTimer
from "%appGlobals/pServer/pServerApi.nut" import clan_get_user_token, registerHandler
from "%appGlobals/pServer/pServerJwt.nut" import decodeJwtAndHandleErrors
from "%appGlobals/userstats/serverTime.nut" import getServerTime, isServerTimeValid
from "%rGui/clans/currentClanState.nut" import currentClanId, hasConfirmedClan, NO_CLAN_ID


const RETRY_GET_TOKEN = 60

let sourcesToRefreshToken = {}
let delayTokenByErrorClanId = Watched(NO_CLAN_ID)
let clanToken = hardPersistWatched("clan.token", null)
let isClanTokenFresh = Watched(false)

let isClanTokenForCurrent = Computed(@() isClanTokenFresh.get()
  && clanToken.get()?.payload.clanId == currentClanId.get())
let isDelayTokenByErrorForCurrent = Computed(@() delayTokenByErrorClanId.get() == currentClanId.get())
let needRefreshClanToken = Computed(@() !isClanTokenForCurrent.get())

let removeTokenErrorDelay = @() delayTokenByErrorClanId.set(NO_CLAN_ID)

function refreshClanToken() {
  clanToken.set(null)
  removeTokenErrorDelay()
}

function addTokenErrorDelay(clanId) {
  delayTokenByErrorClanId.set(clanId)
  resetTimeout(RETRY_GET_TOKEN, removeTokenErrorDelay)
}

registerHandler("onGetClanToken", function(res, context) {
  let { clanId } = context
  if (clanId != currentClanId.get())
    return
  if ("error" in res) {
    addTokenErrorDelay(clanId)
    return
  }
  let jwtRes = decodeJwtAndHandleErrors(res)
  if ("error" not in jwtRes) {
    removeTokenErrorDelay()
    clanToken.set(jwtRes)
  }
  else
    addTokenErrorDelay(clanId)
})

function updateClanTokenRequest() {
  if (sourcesToRefreshToken.len() == 0 || !hasConfirmedClan.get() || isDelayTokenByErrorForCurrent.get()) {
    clearExtTimer(updateClanTokenRequest)
    return
  }

  let clanId = currentClanId.get()
  let payload = clanToken.get()?.payload
  if (payload?.clanId == clanId) {
    let now = getServerTime()
    let iat = payload?.iat ?? 0
    let exp = payload?.exp ?? 0
    let refreshAt = sourcesToRefreshToken.reduce(function(earliest, source) {
      let expiresAt = min(iat + source.maxTokenAgeSec, exp)
      let margin = min(source.refreshMarginSec, max(0, expiresAt - iat) / 2)
      return min(earliest, expiresAt - margin)
    }, exp)
    if (now <= 0 || now >= exp || refreshAt >= exp) {
      clearExtTimer(updateClanTokenRequest)
      return
    }
    if (refreshAt > now) {
      resetExtTimeout(refreshAt - now, updateClanTokenRequest)
      return
    }
  }

  clearExtTimer(updateClanTokenRequest)
  clan_get_user_token(clanId, { id = "onGetClanToken", clanId })
}
foreach (source in [clanToken, currentClanId, hasConfirmedClan,
    isDelayTokenByErrorForCurrent, isServerTimeValid])
  source.subscribe(@(_) deferOnce(updateClanTokenRequest))

function updateClanTokenValidity() {
  let token = clanToken.get()
  if (token == null || !isServerTimeValid.get()) {
    isClanTokenFresh.set(false)
    clearExtTimer(updateClanTokenValidity)
    return
  }

  let payload = token?.payload
  let now = getServerTime()
  let timeToExpire = (payload?.exp ?? 0) - now
  let timeToRefresh = (payload?.iat ?? 0) + DEFAULT_TOKEN_LIFE_SEC - now
  isClanTokenFresh.set(timeToExpire > 0 && timeToRefresh > 0)
  if (timeToExpire <= 0) {
    clearExtTimer(updateClanTokenValidity)
    clanToken.set(null)
    return
  }

  let timeToCheck = timeToRefresh > 0 ? min(timeToRefresh, timeToExpire) : timeToExpire
  resetExtTimeout(timeToCheck, updateClanTokenValidity)
}
updateClanTokenValidity()
clanToken.subscribe(@(_) updateClanTokenValidity())
isServerTimeValid.subscribe(@(_) updateClanTokenValidity())

isLoggedIn.subscribe(@(v) v ? null : clanToken.set(null))

function mkFreshClanToken(maxTokenAgeSec) {
  let freshToken = Watched(null)

  function updateFreshToken() {
    let token = clanToken.get()
    let payload = token?.payload
    let now = getServerTime()
    let expiresAt = min((payload?.iat ?? 0) + maxTokenAgeSec, payload?.exp ?? 0)
    if (now <= 0 || now >= expiresAt || payload?.clanId != currentClanId.get()) {
      freshToken.set(null)
      clearExtTimer(updateFreshToken)
      return
    }

    freshToken.set(token)
    resetExtTimeout(expiresAt - now, updateFreshToken)
  }

  updateFreshToken()
  foreach (source in [clanToken, currentClanId])
    source.subscribe(@(_) updateFreshToken())
  return freshToken
}

function subscribeClanTokenNeed(sourceId, needToken, maxTokenAgeSec = DEFAULT_TOKEN_LIFE_SEC, refreshMarginSec = 0) {
  let source = { maxTokenAgeSec, refreshMarginSec }
  function setNeed(active) {
    if (sourcesToRefreshToken?[sourceId] == (active ? source : null))
      return

    if (active)
      sourcesToRefreshToken[sourceId] <- source
    else
      sourcesToRefreshToken.$rawdelete(sourceId)

    deferOnce(updateClanTokenRequest)
  }
  setNeed(needToken.get())
  needToken.subscribe(setNeed)
}

return {
  clanToken
  refreshClanToken

  isClanTokenForCurrent
  isDelayTokenByErrorForCurrent
  needRefreshClanToken

  addTokenErrorDelay

  mkFreshClanToken
  subscribeClanTokenNeed
}