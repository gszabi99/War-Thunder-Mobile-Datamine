from "%globalScripts/logs.nut" import *
from "frp" import Watched, Computed
from "math" import min
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%appGlobals/timeoutExt.nut" import resetExtTimeout, clearExtTimer
from "%appGlobals/userstats/serverTime.nut" import getServerTime, isServerTimeValid


let seasonsCfg = Computed(@() serverConfigs.get()?.seasons ?? {})
let curSeasons = Watched({})

function seasonTimeRange(seasonCfg, seasonIdx) {
  let ranges = seasonCfg?.rangeList ?? const []
  let count = ranges.len()
  if (count == 0)
    return null

  let idx = seasonIdx - seasonCfg.idxOffset
  if (idx < 0)
    return null
  if (idx < count)
    return ranges[idx]

  let repeat = seasonCfg?.repeat ?? 0
  if (repeat <= 0)
    return null

  let shift = (idx - count + 1) * repeat
  let { start, end } = ranges.top()
  return { start = start + shift, end = end + shift }
}

let mkSeason = @(idx, isActive, start, end, unlocks, meta, isFinished = false)
  { idx, isActive, isFinished, start, end, unlocks, meta }

let mkRewardUnlocks = @(rewards) rewards.map(@(v) {
  campaignLevel = v.unlockCampaignLevel
  unitMRank = v.unlockUnitMRank
})

let getNextTime = @(curNextTime, newTime) newTime <= 0 ? curNextTime
  : curNextTime <= 0 ? newTime
  : min(curNextTime, newTime)

function updateSeasons() {
  let seasons = seasonsCfg.get()
  if (seasons.len() == 0 || !isServerTimeValid.get()) {
    curSeasons.set({})
    return
  }

  let cur = {}
  let time = getServerTime()
  foreach(id, s in seasons) {
    if ((s?.rangeList.len() ?? 0) == 0)
      continue

    let last = s.rangeList.top()
    let { meta = {} } = s
    if (time > last.end) {
      if (s.repeat <= 0) {
        cur[id] <- mkSeason(s.rangeList.len() - 1 + s.idxOffset,
          false,
          last.start,
          last.end,
          mkRewardUnlocks(s.rewards),
          meta,
          true)
        continue
      }
      let loops = (time - last.end) / s.repeat + 1
      let idx = s.rangeList.len() - 1 + loops + s.idxOffset
      let { start, end } = seasonTimeRange(s, idx)
      cur[id] <- mkSeason(idx,
        start <= time,
        start,
        end,
        mkRewardUnlocks(s.rewards),
        meta)
      continue
    }

    for(local i = s.rangeList.len() - 1; i >= 0; i--) {
      let range = s.rangeList[i]
      if (time > range.end) {
        let nextRange = s.rangeList[i + 1]
        cur[id] <- mkSeason(i + 1 + s.idxOffset,
          false,
          nextRange.start,
          nextRange.end,
          mkRewardUnlocks(s.rewards),
          meta)
        break
      }
      if (time >= range.start || i == 0) {
        cur[id] <- mkSeason(i + s.idxOffset,
          time >= range.start,
          range.start,
          range.end,
          mkRewardUnlocks(s.rewards),
          meta)
        break
      }
    }
  }

  curSeasons.set(cur)

  local nextTime = 0
  foreach (s in cur) {
    nextTime = getNextTime(nextTime, s.start - time)
    nextTime = getNextTime(nextTime, s.end - time + 1)
  }

  if (nextTime <= 0)
    clearExtTimer(updateSeasons)
  else
    resetExtTimeout(nextTime, updateSeasons)
}
updateSeasons()
seasonsCfg.subscribe(@(_) updateSeasons())
isServerTimeValid.subscribe(@(_) updateSeasons())

return {
  curSeasons
  seasonTimeRange
}
