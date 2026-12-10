from "%globalsDarg/darg_library.nut" import *
from "%sqstd/string.nut" import utf8ToUpper
from "%rGui/clans/clanCfg.nut" import gradesSettingscfg
from "%rGui/clans/clanChangeGradeWnd.nut" import openChangeGradeWnd
from "%rGui/clans/clanPermissions.nut" import clanGrades
from "%rGui/clans/clanState.nut" import canKickMember, canChangeMemberGrade, kickMember, isFounderKickable
from "%rGui/clans/components/clanPropertyBtn.nut" import mkClanChangeBtn, propertyBtnDefHeight
from "%rGui/clans/currentClanState.nut" import currentClan, myClanGrade
from "%rGui/components/msgBox.nut" import openMsgBox
from "%rGui/components/textButton.nut" import textButtonCommon
from "%rGui/mpStatistics/viewProfile.nut" import selectedPlayerForInfo


const btnWidth = hdpx(500)
let btnSize = [btnWidth, propertyBtnDefHeight]

let onKickMember = @(userId) openMsgBox({
  text = loc("clans/manage/kickConfirm")
  buttons = [
    { id = "cancel", isCancel = true }
    {
      id = "ok"
      styleId = "PRIMARY"
      isDefault = true
      function cb() {
        kickMember(userId)
        selectedPlayerForInfo.set(null)
      }
    }
  ]
})

function mkManageSection(targetUserId) {
  let canKickUser = Computed(@() canKickMember(clanGrades.get(), myClanGrade.get(), currentClan.get(), targetUserId,
    isFounderKickable.get()))
  let canChangeGrade = Computed(@() canChangeMemberGrade(clanGrades.get(), myClanGrade.get(), currentClan.get(), targetUserId))
  let kickBtn = textButtonCommon(utf8ToUpper(loc("clans/manage/kick")), @() onKickMember(targetUserId), { ovr = { size = btnSize } })
  let changeGradeBtn = mkClanChangeBtn(utf8ToUpper(loc(gradesSettingscfg.locTitle)), @() openChangeGradeWnd(targetUserId), btnSize)

  return @() {
    watch = [canKickUser, canChangeGrade]
    size = FLEX_H
    flow = FLOW_VERTICAL
    halign = ALIGN_CENTER
    gap = hdpx(30)
    children = [
      canKickUser.get()
        ? kickBtn
        : null
      canChangeGrade.get() ? changeGradeBtn : null
    ]
  }
}

return { mkManageSection }
