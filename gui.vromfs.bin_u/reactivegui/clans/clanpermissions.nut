from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/clanConsts.nut" import GRADE_FOUNDER, GRADE_LEADER
from "%appGlobals/pServer/clanServConfigs.nut" import clanServerConfigs


const CLAN_JOIN_LIST = "clan.join_list"
const CLAN_COMPLETE_REQUEST = "clan.complete_request"
const CLAN_GET_LOGS = "clan.get_logs"
const CLAN_EDIT = "clan.change_text_field"
const CLAN_CHANGE_PRIVACY = "clan.change_privacy"
const CLAN_CHANGE_GRADE = "clan.change_grade"
const CLAN_KICK_MEMBER = "clan.kick_user"
const CLAN_JOIN_CLAN_WAR = "clan.join_clan_war"

let clanGrades = keepref(Computed(@() clanServerConfigs.get()?.grades ?? {}))

function [pure, nodiscard] hasClanPermission(permission, gradesCfg, myGrade, targetGrade = null) {
  let myGradeCfg = gradesCfg?[myGrade]
  if (!(myGradeCfg?.permissions ?? []).contains(permission))
    return false
  if (targetGrade == null)
    return true
  let targetOrder = gradesCfg?[targetGrade].order
  return targetOrder != null && (myGradeCfg?.order ?? -1) > targetOrder
}

let sortClanGrades = @[pure, nodiscard](gradesCfg) gradesCfg.keys().sort(function(a, b) {
  let byOrder = (gradesCfg[b]?.order ?? -1) <=> (gradesCfg[a]?.order ?? -1)
  return byOrder != 0 ? byOrder : a <=> b
})

function [pure, nodiscard] assignableClanGrades(gradesCfg, myGrade) {
  if (!hasClanPermission(CLAN_CHANGE_GRADE, gradesCfg, myGrade))
    return []
  let myOrder = gradesCfg?[myGrade].order ?? -1
  return sortClanGrades(gradesCfg).filter(function(grade) {
    if (grade == GRADE_FOUNDER)
      return false
    let cfg = gradesCfg[grade]
    let order = cfg?.order ?? -1
    return (order >= 0 && order < myOrder && !cfg?.unique)
      || (myGrade == GRADE_LEADER && grade == GRADE_LEADER)
  })
}

function getClanGradeActionTargets(gradesCfg, myGrade, targetGrades) {
  let assignable = assignableClanGrades(gradesCfg, myGrade)
  let highestGrade = assignable?[0]
  let highestOrder = highestGrade == null ? null : (gradesCfg?[highestGrade].order ?? -1)
  let lowestOrder = gradesCfg?[assignable?[assignable.len() - 1]].order ?? -1
  let promote = []
  let demote = []
  let kick = []
  foreach (target in targetGrades) {
    if (hasClanPermission(CLAN_KICK_MEMBER, gradesCfg, myGrade, target))
      kick.append(target)
    if (!hasClanPermission(CLAN_CHANGE_GRADE, gradesCfg, myGrade, target))
      continue
    let order = gradesCfg[target].order
    if (highestOrder != null && order < highestOrder)
      promote.append(target)
    if (lowestOrder >= 0 && order > lowestOrder)
      demote.append(target)
  }
  return { promote, demote, kick }
}

let canKickClanGrade = @[pure, nodiscard](gradesCfg, myGrade, targetGrade, canKickFounder)
  targetGrade != null && (canKickFounder || targetGrade != GRADE_FOUNDER)
    && hasClanPermission(CLAN_KICK_MEMBER, gradesCfg, myGrade, targetGrade)

return {
  CLAN_JOIN_LIST
  CLAN_COMPLETE_REQUEST
  CLAN_GET_LOGS
  CLAN_EDIT
  CLAN_CHANGE_PRIVACY
  CLAN_CHANGE_GRADE
  CLAN_KICK_MEMBER
  CLAN_JOIN_CLAN_WAR

  clanGrades
  hasClanPermission
  sortClanGrades
  assignableClanGrades
  getClanGradeActionTargets
  canKickClanGrade
}
