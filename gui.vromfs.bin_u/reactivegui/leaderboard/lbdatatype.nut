from "%globalsDarg/darg_library.nut" import *
from "%rGui/leaderboard/lbConst.nut" import *

function makeType(params, id) {
  let {
    getNotAvailableText = @(value) value == null || value < 0 ? loc("leaderboards/notAvailable") : null,
    getTextImpl = @(value) value.tostring()
  } = params
  let getText = params?.getText ?? @(value) this.getNotAvailableText(value) ?? this.getTextImpl(value)
  return params.__merge({
    id
    getNotAvailableText
    getTextImpl
    getText
  })
}

let resultLocIds = {
  [RESULT_DESERTER] = "debriefing/deserter",
  [RESULT_IN_PROGRESS] = "debriefing/inProgress",
  [RESULT_LOSE] = "debriefing/defeat",
  [RESULT_WIN] = "debriefing/victory",
}
let defResulLocId = resultLocIds[RESULT_LOSE]

let roundForUiStr = @(v) roundForUi(v).tostring()

let types = {
  NUM               = { getTextImpl = @(v) v.tointeger().tostring() }
  PLACE             = { getTextImpl = @(v) (v + 1).tostring() }
  RATING            = { getTextImpl = @(v) roundForUiStr(0.01 * v) }
  WIN_TEXT          = { getTextImpl = @(v) loc(resultLocIds?[v] ?? defResulLocId) }
  TEXT              = {}

  NICKNAME = {
    getNotAvailableText = @(value) value != null ? null : ""
  }

  FC_RATING         = {
    getTextImpl = roundForUiStr,
    getNotAvailableText = @(value) value == null || value < 0 ? loc("leaderboards/forming") : null
  }
  FC_TODAY_BONUS    = { getTextImpl = @(_) "-" } 
}.map(makeType)

return types
