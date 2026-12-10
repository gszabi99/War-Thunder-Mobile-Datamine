from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/decorators/nickFrames.nut" import frameNick
from "%appGlobals/profileStates.nut" import myUserName, myUserRealName
from "%appGlobals/user/nickTools.nut" import getPlayerName
from "%rGui/clans/components/playerClanComps.nut" import mkPlayerClanIcon
from "%rGui/contacts/contact.nut" import Contact
from "%rGui/contacts/contactInfoPkg.nut" import contactNameBlock, contactAvatar
from "%rGui/contacts/contactPublicInfo.nut" import mkPublicInfo, refreshPublicInfo
from "%rGui/leaderboard/lbCategory.nut" import RANK, NAME
from "%rGui/leaderboard/lbStyle.nut" import lbRowHeight, lbHeaderRowHeight
from "%rGui/mpStatistics/viewProfile.nut" import viewProfile
from "%rGui/style/stdColors.nut" import localPlayerColor


const defTxtColor = 0xFFD8D8D8

let nameWidth = calc_str_box("WWWWWWWWWWWWWWWWWW", isWidescreen ? fontTinyShaded : fontVeryTinyShaded)[0]
const nameGap = hdpx(10)
const premIconSize = hdpx(50)
let nameCellWidth = lbRowHeight + nameGap + nameWidth + premIconSize
let rankCellWidth = lbHeaderRowHeight * (isWidescreen ? 2.5 : 2.0)

let styleByCategory = {
  [RANK] = { size = [rankCellWidth, SIZE_TO_CONTENT] },
  [NAME] = { size = [nameCellWidth, SIZE_TO_CONTENT], halign = ALIGN_LEFT },
}

let mkLbTextCell = @(category, rowData, text, styleByCategoryExt = styleByCategory) {
  size = [flex(category.relWidth), SIZE_TO_CONTENT]
  rendObj = ROBJ_TEXT
  color = rowData?.self ? localPlayerColor : defTxtColor
  halign = ALIGN_CENTER
  vplace = ALIGN_CENTER
  text
  ...fontTinyShaded,
  ...styleByCategoryExt?[category]
}

function mkNameCell(category, rowData, userIdStr = null) {
  let userId = userIdStr ?? rowData._id.tostring()
  let info = mkPublicInfo(userId)
  let realnickFromRow = category.getText(rowData)
  local realnick = Watched(realnickFromRow)
  if (realnickFromRow == "") {
    let contact = Contact(userId)
    realnick = Computed(@() contact.get().realnick)
  }

  let clanIcon = mkPlayerClanIcon(userId)
  return function() {
    let { nickFrame = null } = info.get()?.decorators
    let visualName = frameNick(getPlayerName(realnick.get(), myUserRealName.get(), myUserName.get()), nickFrame)
    let nameFont = isWidescreen || calc_str_box(visualName, fontTiny)[0] <= nameWidth
      ? fontTinyShaded
      : fontVeryTinyShaded
    let nameStyle = (rowData?.self ? {color = localPlayerColor} : {}).__merge(nameFont)
    return {
      watch = [info, myUserRealName, myUserName, realnick]
      key = userId
      size = [nameCellWidth, lbRowHeight]
      onAttach = @() refreshPublicInfo(userId)
      flow = FLOW_HORIZONTAL
      gap = nameGap
      valign = ALIGN_CENTER
      behavior = Behaviors.Button
      onClick = @() viewProfile(userId, { isInvitesAllowed = false })
      children = [
        contactAvatar(info.get(), lbRowHeight - hdpx(2))
        contactNameBlock({ realnick = realnick.get() }, info.get(), [], { nameStyle, titleStyle = fontVeryTinyShaded }, clanIcon)
      ]
    }
  }
}

return {
  defTxtColor
  rankCellWidth
  styleByCategory

  mkLbTextCell
  mkNameCell
}