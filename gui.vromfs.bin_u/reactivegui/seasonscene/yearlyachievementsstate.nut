from "%globalsDarg/darg_library.nut" import *
from "%sqstd/underscore.nut" import prevIfEqual
from "%rGui/unlocks/unlocks.nut" import allUnlocksDesc, unlockTablesSeasons
from "%rGui/unlocks/userstat.nut" import userstatStatsTables


let yearProgressUnlock = Computed(function(prev) {
  let unlocks = allUnlocksDesc.get()
  let id = unlocks.findindex(@(u) u?.meta.yearly_achievements && u?.meta.event_progress && u?.meta.achievement_season == "year")
  return prevIfEqual(prev, id == null ? null : { id, unlock = unlocks[id] })
})

let seasonProgressUnlocks = Computed(function(prev) {
  let res = {}
  foreach (id, unlock in allUnlocksDesc.get()) {
    let { yearly_achievements = false, event_progress = false, achievement_season = null } = unlock?.meta
    if (!yearly_achievements || !event_progress || achievement_season == null || achievement_season == "year")
      continue
    res[achievement_season.tointeger()] <- { id, unlock }
  }
  return prevIfEqual(prev, res)
})

let yearTable = Computed(@() yearProgressUnlock.get()?.unlock.activity.table)

let hasYearlyAchievements = Computed(@() unlockTablesSeasons.get()?[yearTable.get()] != null)

let yearSeasonIdx = Computed(@() userstatStatsTables.get()?.stats[yearTable.get()]["$index"] ?? 0)

return {
  hasYearlyAchievements
  yearProgressUnlock
  seasonProgressUnlocks
  yearSeasonIdx
  yearTable
}
