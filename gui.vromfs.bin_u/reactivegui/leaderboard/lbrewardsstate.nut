from "%globalsDarg/darg_library.nut" import *
from "%sqstd/globalState.nut" import hardPersistWatched
from "%rGui/leaderboard/lbState.nut" import curLbCfg
from "%rGui/unlocks/unlocks.nut" import unlockTables
from "%rGui/unlocks/userstat.nut" import userstatRequest, userstatRegisterHandler, userstatDescList


let lbRewardsTypes = ["tillPlaces", "tillPercent"]
  .$reduce(@(res, v, idx) res.$rawset(v, idx), {})
let seasonRewards = hardPersistWatched("seasonRewards")

let updateSeasonRewards = @() userstatRequest("GetSeasonRewards")

userstatRegisterHandler("GetSeasonRewards", function(result) {
  if ("error" in result)
    log("GrantRewards result: ", result)
  else {
    log("GrantRewards result success")
    seasonRewards.set(result?.response)
  }
})

if (userstatDescList.get().len() > 0 && seasonRewards.get() == null)
  updateSeasonRewards()
userstatDescList.subscribe(function(v) {
  if (v.len() > 0)
    updateSeasonRewards()
})

let lbRewards = Computed(function() {
  let res = {}
  let rewardsBase = seasonRewards.get()?.current
    .map(@(v, idx) unlockTables.get()?[v.table] ? v : (seasonRewards.get()?.previous[idx]))
      ?? []
  foreach (rewardsBlock in rewardsBase) {
    let { index = 1, modes = [], category = "", rewards = [] } = rewardsBlock
    foreach (modeId in modes) {
      let resModeRewards = getSubArray(res, modeId)
      foreach (rewardCfg in rewards)
        foreach (rType, _ in lbRewardsTypes)
          foreach(place, r in rewardCfg?[rType] ?? {})
            resModeRewards.append({
              table = rewardsBlock.table
              season = index
              rType, modeId, category,
              progress = place.tointeger()
              rewards = r?.itemdefids ?? {}
            })
    }
  }
  foreach(modeRewards in res)
    modeRewards.sort(@(a, b) (lbRewardsTypes?[a.rType] ?? 1000) <=> (lbRewardsTypes?[b.rType] ?? 1000)
      || a.progress < 0 <=> b.progress < 0  
      || a.progress <=> b.progress)
  return res
})

let curLbRewards = Computed(function() {
  let { gameMode = null, lbTable = null } = curLbCfg.get()
  return lbRewards.get()?[gameMode].filter(@(v) v.table == lbTable) ?? []
})

let curLbTimeRange = Computed(function() {
  let { gameMode = null, lbTable = null } = curLbCfg.get()
  if (gameMode == null || lbTable == null)
    return null
  foreach(data in seasonRewards.get()?.current ?? [])
    if (lbTable == data?.table && null != data?.modes.findvalue(@(v) v == gameMode))
      return { start = data?.start, end = data?.end }
  return null
})

return {
  lbRewardsTypes
  lbRewards
  curLbRewards
  hasCurLbRewards = Computed(@() curLbRewards.get().len() > 0)
  curLbTimeRange
}