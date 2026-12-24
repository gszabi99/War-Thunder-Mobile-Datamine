from "%globalScripts/logs.nut" import *
from "app" import get_game_version_str, get_base_game_version_str
from "console" import register_command
from "eventbus" import eventbus_subscribe
from "platform" import get_platform_string_id
from "sysinfo" import get_user_system_info
from "dagor.http" import httpRequest, HTTP_SUCCESS
from "auth_wt" import getPlayerTokenGlobal
from "%sqstd/globalState.nut" import hardPersistWatched
from "%sqstd/platform.nut" import is_android, is_ios
from "%sqstd/frp.nut" import subscribeAndInit
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/curCircuitOverride.nut" import getCurCircuitOverride
from "%appGlobals/profileStates.nut" import myUserId

let { request_device_profile = null, request_device_profile_for = null, device_profile_sent = null, device_profile_reset = null } = require_optional("appEnv")

const REQUEST_TIMEOUT_MS = 20000

let isSent = hardPersistWatched("deviceProfile.isSent", false)
let debugUrl = hardPersistWatched("deviceProfile.debugUrl", null)
local request = null

let isPlatformOn = (is_android && request_device_profile != null) || (is_ios && request_device_profile_for != null)
let mkHeaders = @() { Authorization = $"Bearer {getPlayerTokenGlobal()}" }

function requestNative(req) {
  if (request_device_profile_for != null)
    request_device_profile_for(req.seed, req.uid)
  else
    request_device_profile?(req.seed)
}

function onSeed(req, res) {
  if (req != request)
    return
  let { status = -1, http_code = -1, body = null } = res
  let seed = status == HTTP_SUCCESS && http_code == 200 ? (body?.as_string().strip() ?? "") : ""
  if (seed == "") {
    log($"deviceProfile: no seed: status = {status}, http_code = {http_code}")
    request = null
    return
  }
  req.seed = seed
  requestNative(req)
}

function requestProfile() {
  let url = debugUrl.get() ?? getCurCircuitOverride("deviceProfileUrl")
  let userId = myUserId.get()
  if (!isPlatformOn || url == null || isSent.get() || request != null || userId <= 0)
    return
  let req = { url, seed = null, uid = userId.tostring() }
  request = req
  httpRequest({
    method = "GET"
    url = $"{url}/seed"
    headers = mkHeaders()
    timeout_ms = REQUEST_TIMEOUT_MS
    callback = @(res) onSeed(req, res)
  })
}

eventbus_subscribe("appEnv.onDeviceProfile", function(data) {
  let { ms = -1, err = "", seed = null } = data
  log($"deviceProfile: made in {ms} ms: {", ".join(data.keys().sort())} {err}")
  let req = request
  if (req == null || req.seed == null)
    return
  if (seed != req.seed) {
    if (seed != null)
      requestNative(req)
    return
  }
  request = null
  isSent.set(true)
  httpRequest({
    method = "POST"
    url = $"{req.url}/profile"
    headers = mkHeaders()
    timeout_ms = REQUEST_TIMEOUT_MS
    json = data.__merge({
      platform = get_platform_string_id()
      gameVersion = get_game_version_str()
      apkVersion = get_base_game_version_str()
      systemId = get_user_system_info()?.uuid1 ?? ""
    })
    callback = function(res) {
      let { status = -1, http_code = -1 } = res
      log($"deviceProfile: sent: status = {status}, http_code = {http_code}")
      if (status != HTTP_SUCCESS)
        return
      if (http_code >= 200 && http_code < 300)
        device_profile_sent?(req.seed, req.uid)
      else if (http_code == 409)
        device_profile_reset?(req.uid)
    }
  })
})

subscribeAndInit(function(v) {
  if (v)
    requestProfile()
  else {
    request = null
    isSent.set(false)
  }
}, isLoggedIn)

function requestAgain(url) {
  debugUrl.set(url)
  request = null
  isSent.set(false)
  requestProfile()
}

register_command(@() requestAgain(null), "debug.device_profile")
register_command(@(url) requestAgain(url), "debug.device_profile_url")
