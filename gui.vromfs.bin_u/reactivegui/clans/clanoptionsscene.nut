from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/permissions.nut" import allow_clans_chat
from "%appGlobals/config/clanPresentation.nut" import mkClanBadge
from "%appGlobals/clientState/clientState.nut" import isInBattle
from "%appGlobals/pServer/campaign.nut" import curCampaign
from "%appGlobals/pServer/profile.nut" import curUnitName
from "%rGui/clans/clanChatState.nut" import hasClanChatUnseen
from "%rGui/clans/clanPermissions.nut" import CLAN_JOIN_LIST, clanGrades, hasClanPermission
from "%rGui/clans/clanQuestsState.nut" import hasClanQuestsUnseen, clanQuestsEndsAt
from "%rGui/clans/clanState.nut" import getClanDisplayName, isClanInfoOpen, closeClanInfo, viewedClan, clanSceneTabId
from "%rGui/clans/clanSubmissionsState.nut" import hasClanSubmissions, hasUnseenClanSubmissions
from "%rGui/clans/clanWarBattle.nut" import canPlayClanWarBattle
from "%rGui/clans/clanWarState.nut" import hasUnclaimedClanWarReward
from "%rGui/clans/components/clanBadge.nut" import mkClanBadgePreview
from "%rGui/clans/currentClanState.nut" import currentClan, myClanGrade
import "%rGui/clans/pages/clanActivityPage.nut" as clanActivityPage
import "%rGui/clans/pages/clanChatPage.nut" as clanChatPage
import "%rGui/clans/pages/clanQuestsPage.nut" as mkClanQuestsPage
import "%rGui/clans/pages/clanSquadsPage.nut" as clanSquadsPage
import "%rGui/clans/pages/clanSubmissionsPage.nut" as clanSubmissionsPage
import "%rGui/clans/pages/clanWarPage.nut" as clanWarPage
import "%rGui/clans/pages/myClanPage.nut" as myClanPage
from "%rGui/components/backButton.nut" import backButton
from "%rGui/components/gradientDefComps.nut" import headerGradientBg
from "%rGui/components/timerBlock.nut" import mkTimer
from "%rGui/options/mkOptionsScene.nut" import mkOptionsScene
from "%rGui/style/stdColors.nut" import textColor
from "%rGui/unit/hangarUnit.nut" import setHangarUnit
from "%rGui/unlocks/userstat.nut" import registerUnlocksSceneToUpdate
from "%rGui/unseenPriority.nut" import UNSEEN_HIGH, UNSEEN_LOW


const SCENE_ID = "clanOptionsScene"
const badgeSize = hdpx(80)
let isOpened = mkWatched(persist, $"{SCENE_ID}_isOpened", false)

let clanQuestsTabContent = {
  size = FLEX_H
  vplace = ALIGN_CENTER
  flow = FLOW_VERTICAL
  children = [
    @() {
      size = FLEX_H
      halign = ALIGN_RIGHT
      rendObj = ROBJ_TEXTAREA
      behavior = Behaviors.TextArea
      text = loc("clan/quests")
      ...fontTinyAccented
    }
    mkTimer(clanQuestsEndsAt, { hplace = ALIGN_RIGHT })
  ]
}

let tabs = [
  {
    id = "myClan"
    locId = "clan/myClan"
    image = "ui/gameuiskin#icon_clan_main.svg"
    imageSizeMul = 1.3
    imageTabOffset = [ -0.1, 0 ]
    isFullWidth = true
    content = myClanPage
  }
  {
    id = "clanQuests"
    image = "ui/gameuiskin#icon_clan_tasks.svg"
    isFullWidth = true
    contentCtor = mkClanQuestsPage
    tabContent = clanQuestsTabContent
    unseen = hasClanQuestsUnseen
  }
  {
    id = "clanActivity"
    locId = "clan/activity"
    image = "ui/gameuiskin#icon_clan_activity.svg"
    isFullWidth = true
    content = clanActivityPage
    unseen = canPlayClanWarBattle
  }
  {
    id = "clanWar"
    locId = "clan/league"
    image = "ui/gameuiskin#icon_clan_league.svg"
    isFullWidth = true
    content = clanWarPage
    unseen = hasUnclaimedClanWarReward
  }
  {
    id = "clanChat"
    locId = "clan/chat"
    image = "ui/gameuiskin#icon_clan_chat.svg"
    isFullWidth = true
    content = clanChatPage
    unseen = hasClanChatUnseen
    isVisible = allow_clans_chat
  }
  {
    id = "clanSquads"
    locId = "clan/squads"
    image = "ui/gameuiskin#icon_clan_squad.svg"
    isFullWidth = true
    content = clanSquadsPage
  }
  {
    id = "clanSubmissions"
    locId = "clan/submissions"
    image = "ui/gameuiskin#icon_clan_submissions.svg"
    isFullWidth = true
    content = clanSubmissionsPage
    isVisible = Computed(@() hasClanSubmissions.get()
      && hasClanPermission(CLAN_JOIN_LIST, clanGrades.get(), myClanGrade.get()))
    unseen = Computed(@() hasUnseenClanSubmissions.get() ? UNSEEN_HIGH : UNSEEN_LOW)
  }
  {
    id = "clanLog"
    locId = "clan/log"
    image = "ui/gameuiskin#icon_clan_chat.svg"
    isFullWidth = true
    content = clanChatPage
    isVisible = Computed(@() !allow_clans_chat.get())
  }
]

let closeClanScene = @() isOpened.set(false)

let header = headerGradientBg([
  backButton(closeClanScene)
  {
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    margin = [0, 0, 0, hdpx(20)]
    gap = hdpx(20)
    children = [
      mkClanBadgePreview(Computed(@() mkClanBadge(currentClan.get()?.textFields)), badgeSize)
      @() {
        watch = currentClan
        rendObj = ROBJ_TEXT
        text = getClanDisplayName(currentClan.get()?.textFields.name ?? "")
        color = textColor
      }.__update(fontBig)
    ]
  }
])

let clanOptionsScene = mkOptionsScene(SCENE_ID, tabs, isOpened, clanSceneTabId, header)
registerUnlocksSceneToUpdate(SCENE_ID)

curCampaign.subscribe(@(_) isOpened.get() && curUnitName.get() != null ? setHangarUnit(curUnitName.get()) : null)

currentClan.subscribe(function(v) {
  if (v == null)
    return closeClanScene()
  if (isClanInfoOpen.get() && viewedClan.get()?.clanId == v?.clanId && !isInBattle.get()) {
    closeClanInfo()
    clanOptionsScene()
  }
})

return { clanOptionsScene }
