from "%globalsDarg/darg_library.nut" import *
from "%sqstd/underscore.nut" import isEqual
from "%rGui/contacts/contactsClient.nut" import contactsRequest, contactsRegisterHandler
from "%rGui/leaderboard/lbStateBase.nut" import curLbRequestData


let reqPoints = Watched({})
let requestDataPlayer = Watched({})
let isRequestInProgress = Watched({})

function requestPlayerForPlacePoints(place) {
  if (curLbRequestData.get() == null || isRequestInProgress.get()?[place])
    return
  let requestData = { ...curLbRequestData.get(), count = 1, start = place - 1 }
  requestDataPlayer.mutate(@(v) v[place] <- requestData)
  isRequestInProgress.mutate(@(v) v[place] <- true)
  contactsRequest("cln_get_leaderboard_json:playerInfo", { data = requestData }, requestData)
}

contactsRegisterHandler("cln_get_leaderboard_json:playerInfo", function(result, requestData) {
  let place = requestData.start + 1
  isRequestInProgress.mutate(@(v) v.$rawdelete(place))
  if (!(result?.success ?? true))
    return

  if (requestDataPlayer.get()?[place] != null && !isEqual(requestData, requestDataPlayer.get()?[place])) {
    requestPlayerForPlacePoints(place)
    return
  }
  reqPoints.mutate(@(v) v[place] <- {
    table = requestData.table
    gameMode = requestData.gameMode
    field = requestData.category
    rowData = result.findvalue(@(_, k) k != "endOfList")
  })
})

function getPlacePoints(points, place, lbCfg) {
  let { lbTable = null, gameMode = "", sortBy = null } = lbCfg
  let res = points?[place]
  return res != null && res.table == lbTable && res.gameMode == gameMode && res.field == sortBy?.field
    ? res
    : null
}

return {
  getPlacePoints
  reqPoints
  requestPlayerForPlacePoints
  isRequestInProgress
}