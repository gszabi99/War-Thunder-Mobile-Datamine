from "dagor.debug" import logerr
from "dagor.time" import get_time_msec
from "dagor.workcycle" import resetTimeout
from "frp" import Watched, Computed
from "%sqstd/globalState.nut" import hardPersistWatched
from "%appGlobals/clientState/clientState.nut" import isInBattle


const ERROR_RETRY_MS = 60000

let needRefreshById = {}

function mkIsTimePassed(timeW, durationMs) {
  let res = Watched(true)
  function update() {
    let t = timeW.get()
    let left = t <= 0 ? 0 : t + durationMs - get_time_msec()
    res.set(left <= 0)
    if (left > 0)
      resetTimeout(0.001 * left, update)
  }
  update()
  timeW.subscribe(@(_) update())
  return res
}

function mkAutoRefresh(id, hasDataToFetch, isRequestActive, isRefreshAllowed, lifetimeMs, request) {
  if (id in needRefreshById)
    logerr($"Duplicate mkAutoRefresh id {id}")

  let refreshTime = Watched(0)
  let errorTime = hardPersistWatched($"autoRefresh.{id}.errorTime", 0)
  errorTime.setImmediate(true)

  let isOutdated = mkIsTimePassed(refreshTime, lifetimeMs)
  let canRetry = mkIsTimePassed(errorTime, ERROR_RETRY_MS)
  let viewers = Watched({})
  let invalidate = @() refreshTime.set(0)

  let needRefresh = Computed(@() isOutdated.get()
    && viewers.get().len() > 0
    && hasDataToFetch.get()
    && isRefreshAllowed.get()
    && !isInBattle.get()
    && !isRequestActive.get()
    && canRetry.get())

  function refresh() {
    refreshTime.set(get_time_msec())
    request()
  }
  needRefresh.subscribe(@(v) v ? refresh() : null)
  needRefreshById[id] <- needRefresh

  return {
    canRetry
    invalidate
    function setError() {
      errorTime.set(get_time_msec())
      invalidate()
    }
    function reset() {
      errorTime.set(0)
      invalidate()
    }
    function startRefresh(viewerId) {
      if (viewerId in viewers.get())
        return
      invalidate()
      viewers.mutate(@(v) v[viewerId] <- true)
    }
    function stopRefresh(viewerId) {
      if (viewerId in viewers.get())
        viewers.mutate(@(v) v.$rawdelete(viewerId))
    }
  }
}

return { mkAutoRefresh }
