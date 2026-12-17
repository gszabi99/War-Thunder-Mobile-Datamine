from "%globalScripts/logs.nut" import *
from "app" import get_game_version_str, get_base_game_version_str
from "console" import register_command
from "eventbus" import eventbus_subscribe
from "platform" import get_platform_string_id
from "sysinfo" import get_user_system_info
from "dagor.http" import httpRequest, HTTP_SUCCESS
from "auth_wt" import getPlayerTokenGlobal
from "%sqstd/globalState.nut" import hardPersistWatched
from "%sqstd/platform.nut" import is_android
from "%sqstd/frp.nut" import subscribeAndInit
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/curCircuitOverride.nut" import getCurCircuitOverride

let request_device_profile = require_optional("appEnv")?.request_device_profile

let isSent = hardPersistWatched("deviceProfile.isSent", false)
let debugUrl = hardPersistWatched("deviceProfile.debugUrl", null)
local request = null

let mkHeaders = @() { Authorization = $"Bearer {getPlayerTokenGlobal()}" }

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
  request_device_profile?(seed)
}

function requestProfile() {
  let url = debugUrl.get() ?? getCurCircuitOverride("deviceProfileUrl")
  if (!is_android || request_device_profile == null || url == null || isSent.get() || request != null)
    return
  let req = { url, seed = null }
  request = req
  httpRequest({
    method = "GET"
    url = $"{url}/seed"
    headers = mkHeaders()
    callback = @(res) onSeed(req, res)
  })
}

eventbus_subscribe("appEnv.onDeviceProfile", function(data) {
  let { chain = [], ms = -1, err = "", seed = null } = data
  log($"deviceProfile: {chain.len()} certificates in {ms} ms {err}")
  let req = request
  if (req == null || req.seed == null)
    return
  if (seed != req.seed) {
    if (seed != null)
      request_device_profile?(req.seed)
    return
  }
  request = null
  isSent.set(true)
  httpRequest({
    method = "POST"
    url = $"{req.url}/profile"
    headers = mkHeaders()
    json = data.__merge({
      platform = get_platform_string_id()
      gameVersion = get_game_version_str()
      apkVersion = get_base_game_version_str()
      systemId = get_user_system_info()?.uuid1 ?? ""
    })
    callback = @(res) log($"deviceProfile: sent: status = {res?.status}, http_code = {res?.http_code}")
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
