from "%globalsDarg/darg_library.nut" import *
from "console" import register_command, command
from "dagor.random" import rnd_float
from "dagor.workcycle" import setInterval, clearTimer, defer
from "eventbus" import eventbus_send
from "guiMission" import MISSION_CAPTURING_ZONE
from "hitCamera" import HIT_CAMERA_START, HIT_CAMERA_FINISH, DM_HIT_RESULT_NONE, DM_HIT_RESULT_KILL
from "hudMessages" import HUD_MSG_STREAK_EX
from "mission" import get_mission_time
from "%sqstd/rand.nut" import chooseRandom
from "%appGlobals/profileStates.nut" import myUserId
from "%rGui/hudHints/mainHintLogState.nut" import addEvent


const DEFAULT_FREQUENCY = 10

let frequency = mkWatched(persist, "frequency", DEFAULT_FREQUENCY)
let isActive = mkWatched(persist, "isActive", false)

let samplesHintMission = [
  "hints/tutorial_tank_hello"
  "hints/ten_minutes_left"
  "hints/killall"
]
let samplesHintObjective = [
  "avg_Conq_objective"
  "avg_Capt_objective_01"
  "t2_stop_breakthrough"
]
let samplesHintCommon = [
  "hint:have_art_support:show"
  "hint:repair_module:show"
  "hint:shoot_when_tank_stop:show"
]

let approximateIntervalSec = @(t) 1.0 / DEFAULT_FREQUENCY / t

let testsCfg = {
  hintsMission = {
    possibility = approximateIntervalSec(2.5)
    show = @() eventbus_send("hint:missionHint:set", { locId = chooseRandom(samplesHintMission), time = 3.0 })
  }
  hintsMissionBottom = {
    possibility = approximateIntervalSec(5.0)
    show = @() eventbus_send("hint:missionHint:set",
      { locId = chooseRandom(samplesHintMission), time = 3.0, hintType = "bottom" })
  }
  hintsObjective = {
    possibility = approximateIntervalSec(2.0)
    show = @() eventbus_send("HudMessage", { id = 0, type = 0, show = true, text = loc(chooseRandom(samplesHintObjective)) })
  }
  hintsCommon = {
    possibility = approximateIntervalSec(2.5)
    show = @() eventbus_send(chooseRandom(samplesHintCommon), {})
  }
  hintWarning = {
    possibility = approximateIntervalSec(2.5)
    show = @() eventbus_send("onShowReturnToMapMessage", chooseRandom([
      { showMessage = true, endTime = get_mission_time() }
      { showMessage = false }
    ]))
    hide = @() eventbus_send("onShowReturnToMapMessage", { showMessage = false })
  }
  hintObstacle = {
    possibility = approximateIntervalSec(3.0)
    show = @() command("hud.debug.obstacleNearHint")
  }
  hintCapturingZone = {
    possibility = approximateIntervalSec(5.0)
    show = @() eventbus_send("zoneCapturingEvent", {
      text = loc("NET_YOU_CAPTURING_LA")
      eventId = MISSION_CAPTURING_ZONE
      isMyTeam = true
      isHeroAction = true
      zoneName = "A"
      captureProgress = 0.7
    })
  }
  hintsKillStreak = {
    possibility = approximateIntervalSec(5.0)
    show = @() command("hud.debug.killStreakHint")
  }
  hudTimers = {
    possibility = approximateIntervalSec(4.5)
    show = @() command("hud.debug.randomTimer")
  }
  killLogMsgs = {
    possibility = approximateIntervalSec(5.0)
    show = @() command("hud.debug.killMessage")
  }
  hitCam = {
    possibility = approximateIntervalSec(5.0)
    show = @() eventbus_send("on_hit_camera_event", chooseRandom([
      { mode = HIT_CAMERA_START, result = DM_HIT_RESULT_KILL, info = {} }
      { mode = HIT_CAMERA_FINISH, result = DM_HIT_RESULT_NONE, info = {} }
    ]))
    hide = @() eventbus_send("on_hit_camera_event", { mode = HIT_CAMERA_FINISH, result = DM_HIT_RESULT_NONE, info = {} })
  }
  hintStreak = {
    possibility = approximateIntervalSec(5.0)
    show = @() eventbus_send("HudMessage", {
      type = HUD_MSG_STREAK_EX
      unlockId = "first_blood"
      stage = 1
      wp = 100
      exp = 200
    })
  }
  fcRating = {
    possibility = approximateIntervalSec(0.5)
    function show() {
      let isKill = rnd_float(0, 2) > 1
      let isEarly = rnd_float(0, 2) > 1
      return addEvent({
        id = $"rating_{myUserId.get()}"
        hType = "fcRating"
        userId = myUserId.get()
        name = "EnemyName"
        diff = rnd_float(0, isKill ? 100 : -100)
        action = "".concat(isKill ? "kill" : "death", isEarly ? ".earlyLeave" : "")
        ttl = 5
        needInCutscene = true
      })
    }
  }
}

function act() {
  foreach (test in testsCfg) {
    let { show, possibility } = test
    let rnd = rnd_float(0.0, 1.0)
    if (possibility >= rnd)
      show()
  }
}

function spamStart() {
  clearTimer(act)
  setInterval(1.0 / frequency.get(), act)
  defer(act)
}

function spamStop() {
  clearTimer(act)
  foreach (test in testsCfg)
    if (test?.hide != null)
      defer(test.hide)
}

isActive.subscribe(@(v) v ? spamStart() : spamStop())
if (isActive.get())
  spamStart()

frequency.subscribe(function(_) {
  if (isActive.get()) {
    spamStop()
    spamStart()
  }
})

let toggleSpam = @() isActive.set(!isActive.get())
let setSpeedMul = @(speedMul = 1.0) frequency.set(DEFAULT_FREQUENCY * speedMul)

register_command(toggleSpam, "hud.debug.spam")
register_command(setSpeedMul, "hud.debug.spam.set_speed_mul")
