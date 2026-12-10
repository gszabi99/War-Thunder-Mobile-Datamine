from "%globalsDarg/darg_library.nut" import *
from "console" import register_command
from "eventbus" import eventbus_send
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%appGlobals/gameModes/gameModes.nut" import allGameModes
from "%appGlobals/gameModes/newbieGameModesConfig.nut" import newbieGameModesConfig, isNewbieMode, isNewbieModeSingle
from "%appGlobals/pServer/campaign.nut" import curCampaign, abTests
from "%appGlobals/pServer/pServerApi.nut" import registerHandler
from "%appGlobals/pServer/profile.nut" import battleUnitsMaxMRank
from "%appGlobals/squadState.nut" import isInSquad
import "%rGui/gameModes/newbieModeStats.nut" as newbieModeStats


function findFitGameMode(list, gameModes, stats, maxMRank, abTestsV) {
  foreach (cfg in list)
    if ("gmName" in cfg && cfg.isFit(stats, maxMRank, abTestsV)) {
      let gameMode = gameModes.findvalue(@(gm) gm?.name == cfg.gmName)
      if (gameMode != null)
        return { gameMode, cfg }
    }
  return null
}

let curABTestOnlineTutorialMode = Computed(function() {
  if ((abTests.get()?.tutorialTankOnline ?? "false") != "true")
    return null
  let { gameMode = null, cfg = null } = findFitGameMode(newbieGameModesConfig?[curCampaign.get()], allGameModes.get(),
    newbieModeStats.get(), battleUnitsMaxMRank.get(), abTests.get())
  return cfg?.abTest ? gameMode : null
})

let forceNewbieModeIdx = mkWatched(persist, "forceNewbieModeIdx", -1)

let curNewbieMode = Computed(function() {
  let gameModes = allGameModes.get()
  let forceIdx = forceNewbieModeIdx.get()
  let list = newbieGameModesConfig?[curCampaign.get()]
  return list == null ? null
    : forceIdx < 0 ? findFitGameMode(list, gameModes, newbieModeStats.get(), battleUnitsMaxMRank.get(), abTests.get())?.gameMode
    : list?[forceIdx].gmName == null ? null
    : gameModes.findvalue(@(gm) gm?.name == list[forceIdx].gmName)
})

let randomBattleModeCore = Computed(function() {
  if (allGameModes.get().len() == 0)
    return null

  local modes = allGameModes.get().filter(@(m) m?.displayType == "random_battle")
  if (modes.len() == 0) 
    modes = allGameModes.get()
  let campaign = curCampaign.get()
  let campaign2 = getCampaignPresentation(campaign).campaign
  return modes.findvalue(@(m) m?.campaign == campaign)
    ?? modes.findvalue(@(m) m?.campaign == campaign2)
    ?? modes.findvalue(@(_) true)
})

let randomBattleMode = Computed(function() {
  if (!isInSquad.get()) {
    if (curABTestOnlineTutorialMode.get() != null)
      return curABTestOnlineTutorialMode.get()
    if (curNewbieMode.get() != null)
      return curNewbieMode.get()
  }
  return randomBattleModeCore.get()
})

let benchmarkGameModes = Computed(@() allGameModes.get().filter(@(m) m?.displayType != "random_battle"
  && m.name.indexof("benchmark") != null))

let debugModes = Computed(@() allGameModes.get().filter(@(m, id) m?.displayType != "random_battle"
  && m?.displayType != "separate_event"
  && id not in benchmarkGameModes.get()))

let maxSquadSize = Computed(@() allGameModes.get().reduce(@(res, m) max(res, m?.maxSquadSize ?? m?.minSquadSize ?? 1), 1))

let maxSquadSizeByCampaign = Computed(@() allGameModes.get()
  .reduce(@(res, m) m?.displayType != "random_battle" ? res
      : res.$rawset(m?.campaign ?? "", max(res?[m?.campaign ?? ""] ?? 1, m?.maxSquadSize ?? m?.minSquadSize ?? 1)),
    {}))

register_command(
  @() log("curRandomBattleModeName = ", randomBattleMode.get()?.name)
  "debug.getCurRandomBattleModeName")
register_command(
  function(idx) {
    forceNewbieModeIdx.set(idx)
    log("curRandomBattleModeName = ", randomBattleMode.get()?.name)
  }
  "debug.forceNewbieModeIdx")

let separateEventModes = Computed(function() {
  let res = {}
  foreach(gm in allGameModes.get()) {
    let { displayType = "", eventId = null } = gm
    if (displayType != "separate_event" || eventId == null)
      continue
    if (eventId not in res)
      res[eventId] <- []
    res[eventId].append(gm)
  }
  return res
})

let ovrUnitsGameModes = Computed(@() allGameModes.get()
  .filter(@(m) (m?.only_override_units ?? false) || m?.mission_decl.customRules.customBots != null))

registerHandler("queueToGameMode",
  @(res, context) res?.error == null
    ? eventbus_send("queueToGameMode", { modeId = context.modeId, queueContext = context?.queueContext })
    : null)

return {
  allGameModes
  randomBattleMode
  randomBattleModeCore
  ovrUnitsGameModes
  shouldStartNewbieSingleOnline = Computed(@() curABTestOnlineTutorialMode.get() != null)
  isRandomBattleNewbie = Computed(@() isNewbieMode(randomBattleMode.get()?.name))
  isRandomBattleNewbieSingle = Computed(@() isNewbieModeSingle(randomBattleMode.get()?.name))
  debugModes
  benchmarkGameModes
  separateEventModes
  forceNewbieModeIdx
  maxSquadSize
  maxSquadSizeByCampaign
  isGameModesReceived = Computed(@() allGameModes.get().len() != 0)
}
