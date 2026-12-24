from "%globalsDarg/darg_library.nut" import *
from "eventbus" import eventbus_send
from "%appGlobals/pServer/bqClient.nut" import sendNewbieBqEvent
from "%rGui/gameModes/gameModeState.nut" import randomBattleMode, isGameModesReceived, shouldStartNewbieSingleOnline
from "%rGui/gameModes/newbieOfflineMissions.nut" import newbieOfflineMissions, isNextBattleNewbieOffline,
  newbieLocalMP, startCurNewbieMission


return @(id, text = loc("tutorial/pressToBattleButton")) {
  id
  text
  onSkip = @() null
  objects = [{
    keys = "toBattleButton"
    function onClick() {
      if (isNextBattleNewbieOffline.get() && !shouldStartNewbieSingleOnline.get()) {
        sendNewbieBqEvent("pressToBattleFromUITutor",
          { status = "offline_battle",
            params = ", ".join(newbieOfflineMissions.get()
              ?? newbieLocalMP.get()?.mission_decl.missions_list.keys() ?? [])
          })
        startCurNewbieMission()
      }
      else {
        sendNewbieBqEvent("pressToBattleFromUITutor", {
          status = "online_battle",
          params = randomBattleMode.get()?.name ?? ""
        })
        if (isGameModesReceived.get())
          eventbus_send("queueToGameMode", { modeId = randomBattleMode.get()?.gameModeId })
      }
    }
    hotkeys = ["^J:X | Enter"]
    needArrow = true
  }]
}
