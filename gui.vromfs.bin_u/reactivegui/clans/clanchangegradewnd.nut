from "%globalsDarg/darg_library.nut" import *
from "%sqstd/string.nut" import utf8ToUpper
from "%appGlobals/clanConsts.nut" import GRADE_FOUNDER, GRADE_LEADER
from "%appGlobals/config/clanPresentation.nut" import getGradeLocId, permissionRows
from "%appGlobals/pServer/pServerApi.nut" import clanChangeMemberInProgress
from "%rGui/clans/clanPermissions.nut" import clanGrades, hasClanPermission, sortClanGrades, getClanGradeActionTargets
from "%rGui/clans/clanState.nut" import assignableGrades, changeMemberGrade, memberGrade
from "%rGui/clans/components/clanComps.nut" import mkGradeIcon
from "%rGui/clans/currentClanState.nut" import currentClan, myClanGrade
from "%rGui/components/backButton.nut" import backButton
from "%rGui/components/gradientDefComps.nut" import headerGradientBg
from "%rGui/components/infoButton.nut" import infoTooltipButton
import "%rGui/components/listButton.nut" as listButton
from "%rGui/components/msgBox.nut" import openMsgBox, closeMsgBox
from "%rGui/components/textButton.nut" import textButtonPrimary, textButtonInactive
from "%rGui/contacts/contact.nut" import allContacts, getContactNick
from "%rGui/mpStatistics/viewProfile.nut" import selectedPlayerForInfo
from "%rGui/navState.nut" import registerScene
from "%rGui/style/backgrounds.nut" import bgShaded
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim
from "%rGui/style/stdColors.nut" import nameColor, rowBgEvenColor, rowBgOddColor
from "%rGui/tooltip.nut" import mkTooltipText


const sceneId = "clanChangeGradeWnd"
const leaderConfirmId = "confirmLeaderTransfer"
const columnGap = hdpx(5)
const tabHeight = hdpx(100)
const gradeIconSize = hdpxi(44)
const markSize = hdpxi(52)
const hintSize = hdpxi(44)
const contentGap = hdpx(20)

let assignBtnText = utf8ToUpper(loc("clans/manage/changeGrade/assign"))
let editedMember = Watched(null)
let selectedGrade = Watched(null)
let visibleGradeOrder = Computed(@() sortClanGrades(clanGrades.get()).filter(@(grade) grade != GRADE_FOUNDER))
let isChangeGradeWndOpen = Computed(@() editedMember.get() != null)
let editedGrade = Computed(@() editedMember.get() == null ? null : memberGrade(currentClan.get(), editedMember.get()))
let closeChangeGradeWnd = @() editedMember.set(null)
let gradeName = @(grade) loc(getGradeLocId(grade))

function openChangeGradeWnd(targetUserId: string) {
  let clan = currentClan.get()
  let grade = memberGrade(clan, targetUserId)
  if (grade == null)
    return
  selectedPlayerForInfo.set(null)
  selectedGrade.set(grade)
  editedMember.set(targetUserId)
}

function canAssignGrade(userId, grade, clan, grades, actorGrade, pending) {
  if (userId == null || grade == null || userId in pending)
    return false
  return grade != memberGrade(clan, userId) && assignableGrades(grades, actorGrade, clan, userId).contains(grade)
}

let isAssignEnabled = Computed(@() canAssignGrade(editedMember.get(), selectedGrade.get(), currentClan.get(),
  clanGrades.get(), myClanGrade.get(), clanChangeMemberInProgress.get()))

function submitGrade(userId, grade) {
  if (!canAssignGrade(userId, grade, currentClan.get(), clanGrades.get(), myClanGrade.get(),
      clanChangeMemberInProgress.get()))
    return
  changeMemberGrade(userId, grade, @() editedMember.get() == userId ? closeChangeGradeWnd() : null)
}

function onAssignGrade() {
  let userId = editedMember.get()
  if (userId in clanChangeMemberInProgress.get())
    return
  let grade = selectedGrade.get()
  if (!isAssignEnabled.get()) {
    openMsgBox({ text = loc("clans/manage/changeGrade/assignUnavailable") })
    return
  }
  if (grade != GRADE_LEADER) {
    submitGrade(userId, grade)
    return
  }
  openMsgBox({
    uid = leaderConfirmId
    text = loc("clans/manage/makeLeader")
    buttons = [
      { id = "cancel", isCancel = true }
      { id = "ok", styleId = "PRIMARY", cb = @() submitGrade(userId, grade) }
    ]
  })
}

let noAccess = { allowed = false }
function mkTargetAccess(targets, rowLocId) {
  let count = targets.len()
  return count == 0 ? noAccess
    : { allowed = true, hint = loc($"{rowLocId}/hint", { count, ranks = comma.join(targets.map(gradeName)) }) }
}

function getGradeAccess(row, grade, grades, targetsByAction) {
  let targets = targetsByAction?[row.id]
  if (targets != null)
    return mkTargetAccess(targets, row.locId)
  return { allowed = row.permissions.findindex(@(permission) !hasClanPermission(permission, grades, grade)) == null }
}

let mkGradeTab = @(grade) listButton(
  {
    size = const [FLEX, tabHeight]
    padding = const [0, hdpx(12)]
    flow = FLOW_HORIZONTAL
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    gap = hdpx(16)
    children = [
      mkGradeIcon(grade, gradeIconSize)
      {
        size = FLEX_H
        halign = ALIGN_CENTER
        rendObj = ROBJ_TEXT
        text = utf8ToUpper(gradeName(grade))
        ...fontTinyAccentedShaded
      }
    ]
  },
  Computed(@() selectedGrade.get() == grade),
  @() selectedGrade.set(grade))

let markBase = {
  size = markSize
  rendObj = ROBJ_VECTOR_CANVAS
  lineWidth = hdpx(7)
  fillColor = 0
}

let allowedMark = { ...markBase, color = 0xFF70CC7F, commands = const [[VECTOR_LINE, 8, 48, 40, 77, 92, 22]] }
let deniedMark = {
  ...markBase
  color = 0xFFFF5E5E
  commands = const [[VECTOR_LINE, 16, 16, 84, 84], [VECTOR_LINE, 16, 84, 84, 16]]
}

function mkAccessCell(grade, access) {
  let { allowed, hint = null } = access
  let mark = allowed ? allowedMark : deniedMark
  let hintButton = hint == null ? null : infoTooltipButton(@() mkTooltipText(hint), {}, {
    size = hintSize
    hplace = ALIGN_CENTER
    pos = const [hdpx(57), 0]
  })
  return @() {
    key = grade
    watch = selectedGrade
    size = FLEX
    behavior = Behaviors.Button
    onClick = @() selectedGrade.set(grade)
    sound = const { click = "click" }
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    rendObj = ROBJ_SOLID
    color = grade == selectedGrade.get() ? rowBgEvenColor : 0
    children = [mark, hintButton]
  }
}

let mkPermissionRow = @(row, idx) {
  key = row.id
  size = FLEX
  flow = FLOW_HORIZONTAL
  gap = columnGap
  rendObj = ROBJ_SOLID
  color = idx % 2 == 0 ? rowBgEvenColor : rowBgOddColor
  children = [
    {
      size = FLEX
      halign = ALIGN_CENTER
      valign = ALIGN_CENTER
      padding = const [0, hdpx(8)]
      children = {
        size = FLEX_H
        halign = ALIGN_CENTER
        rendObj = ROBJ_TEXTAREA
        behavior = Behaviors.TextArea
        text = loc(row.locId)
        ...fontTinyAccentedShaded
      }
    }
  ]
}

let gradeTabs = @() {
  watch = visibleGradeOrder
  size = FLEX_H
  flow = FLOW_HORIZONTAL
  gap = columnGap
  children = [const { size = FLEX_H }, ...visibleGradeOrder.get().map(mkGradeTab)]
}

function permissionTable() {
  let visibleGrades = visibleGradeOrder.get()
  let grades = clanGrades.get()
  let rows = permissionRows.map(mkPermissionRow)
  foreach (grade in visibleGrades) {
    let targetsByAction = getClanGradeActionTargets(grades, grade, visibleGrades)
    foreach (idx, row in rows) {
      let access = getGradeAccess(permissionRows[idx], grade, grades, targetsByAction)
      row.children.append(mkAccessCell(grade, access))
    }
  }
  return {
    watch = [visibleGradeOrder, clanGrades]
    size = FLEX
    flow = FLOW_VERTICAL
    children = rows
  }
}

function playerTitle() {
  let grade = editedGrade.get()
  let userId = editedMember.get()
  let contact = allContacts.get()?[userId]
  let nick = contact == null ? userId : getContactNick(contact)
  let coloredNick = colorize(nameColor, nick ?? "")
  return {
    watch = [editedGrade, editedMember, allContacts]
    size = FLEX_H
    rendObj = ROBJ_TEXTAREA
    behavior = Behaviors.TextArea
    halign = ALIGN_CENTER
    text = grade == null ? "" : loc("clans/manage/changeGrade/playerRank", {
      nick = coloredNick
      rank = colorize(nameColor, gradeName(grade))
    })
    ...fontSmallShaded
  }
}

let assignBtnOvr = { ovr = { hplace = ALIGN_RIGHT, size = const [hdpx(355), hdpx(100)], minWidth = 0 } }

let content = {
  size = FLEX
  maxWidth = hdpx(1800)
  hplace = ALIGN_CENTER
  flow = FLOW_VERTICAL
  gap = contentGap
  children = [
    playerTitle
    {
      size = FLEX
      flow = FLOW_VERTICAL
      children = [gradeTabs, permissionTable]
    }
    @() {
      watch = isAssignEnabled
      size = FLEX_H
      children = isAssignEnabled.get() ? textButtonPrimary(assignBtnText, onAssignGrade, assignBtnOvr)
        : textButtonInactive(assignBtnText, onAssignGrade, assignBtnOvr)
    }
  ]
}

let header = headerGradientBg([
  backButton(closeChangeGradeWnd)
  {
    rendObj = ROBJ_TEXT
    text = loc("clans/manage/changeGrade/title")
    ...fontMediumShaded
  }
])

let clanChangeGradeWnd = {
  ...bgShaded
  key = sceneId
  size = FLEX
  padding = saBordersRv
  flow = FLOW_VERTICAL
  onDetach = @() closeMsgBox(leaderConfirmId)
  children = [header, content]
  animations = wndSwitchAnim
}

currentClan.subscribe(@(clan) clan == null ? closeChangeGradeWnd() : null)

registerScene(sceneId, clanChangeGradeWnd, closeChangeGradeWnd, isChangeGradeWndOpen)

return { openChangeGradeWnd }
