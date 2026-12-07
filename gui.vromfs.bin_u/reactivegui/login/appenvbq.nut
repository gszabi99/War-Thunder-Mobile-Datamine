from "%globalsDarg/darg_library.nut" import *
from "app" import get_game_version_str, get_base_game_version_str
from "eventbus" import eventbus_subscribe
from "platform" import get_platform_string_id
from "%sqstd/globalState.nut" import hardPersistWatched
from "%sqstd/underscore.nut" import isEqual
from "%appGlobals/clientState/clientState.nut" import isInBattle
from "%appGlobals/loginState.nut" import isLoggedIn
from "%appGlobals/pServer/bqClient.nut" import sendCustomBqEvent


let { request_app_env = @() null } = require_optional("appEnv")

let appEnv = hardPersistWatched("appEnv.last", null)

let sendToBq = @() appEnv.get() == null ? null
  : sendCustomBqEvent("app_env", {
      ...appEnv.get()
      platform = get_platform_string_id()
      gameVersion = get_game_version_str()
      apkVersion = get_base_game_version_str()
    })

eventbus_subscribe("appEnv.onCollected", function(data) {
  if (isEqual(data, appEnv.get()))
    return
  appEnv.set(data)
  if (isLoggedIn.get())
    sendToBq()
})

if (isLoggedIn.get())
  request_app_env()

isLoggedIn.subscribe(function(v) {
  if (!v)
    return
  request_app_env()
  sendToBq()
})

isInBattle.subscribe(@(_) request_app_env())

return {
  appEnv
}
