from "%rGui/style/gamercardStyle.nut" import *
from "%globalsDarg/darg_library.nut" import *
from "dagor.workcycle" import deferOnce
from "%sqstd/string.nut" import utf8ToUpper
from "%appGlobals/clientState/clientState.nut" import isInBattle
from "%appGlobals/config/campaignPresentation.nut" import campaignPresentations, getCampaignPresentation
from "%appGlobals/pServer/campaign.nut" import campaignsList
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
import "%appGlobals/pServer/unreleasedUnits.nut" as unreleasedUnits
from "%appGlobals/permissions.nut" import can_view_player_uids
from "%appGlobals/timeToText.nut" import secondsToTimeAbbrString
from "%rGui/clans/clanPermissions.nut" import clanGrades
from "%rGui/clans/clanState.nut" import canManageMember
from "%rGui/clans/components/clanManageSection.nut" import mkManageSection
from "%rGui/clans/components/playerClanComps.nut" import mkPlayerClanRow
from "%rGui/clans/currentClanState.nut" import currentClan, myClanGrade
from "%rGui/components/buttonStyles.nut" import COMMON
from "%rGui/components/clipboard.nut" import copyToClipboard
from "%rGui/components/levelBlockPkg.nut" import mkLevelBg
import "%rGui/components/mkIconBtn.nut" as mkIconBtn
from "%rGui/components/modalWindows.nut" import addModalWindow, removeModalWindow
from "%rGui/components/modalWnd.nut" import modalWndBg
from "%rGui/components/spinner.nut" import mkSpinner
from "%rGui/components/starLevel.nut" import starLevelTiny
from "%rGui/components/textButton.nut" import textButtonCommon, mkCustomButton, mergeStyles
from "%rGui/components/scrollbar.nut" import makeHorizScroll
from "%rGui/components/scrollArrows.nut" import mkScrollArrow, scrollArrowImageVerySmall
from "%rGui/contacts/contact.nut" import validateNickNames, Contact
from "%rGui/contacts/contactActions.nut" import INVITE_TO_FRIENDS, CANCEL_INVITE, REVOKE_INVITE, INVITE_TO_SQUAD, REPORT
from "%rGui/contacts/contactInfoPkg.nut" import contactNameBlock, contactAvatar, contactLevelBlock
from "%rGui/contacts/contactPublicInfo.nut" import mkPublicInfo, refreshPublicInfo, mkIsPublicInfoWait
from "%rGui/contacts/contactsState.nut" import needFetchContactsInBattle
from "%rGui/contacts/mkContactActionBtn.nut" import mkExtContactActionBtn
from "%rGui/contacts/userstatPublicInfo.nut" import mkStatsInfo, mkIsStatsWait, refreshUserStats
from "%rGui/controls/tabs.nut" import mkTab
from "%rGui/controlsMenu/gpActBtn.nut" import btnBEscUp
from "%rGui/mpStatistics/botsInfoState.nut" import mkBotStats, mkBotInfo
from "%rGui/mpStatistics/medalsCtors.nut" import getMedalPresentationWithCtor
from "%rGui/mpStatistics/statRow.nut" import viewStats, mkRow, mkStatRow
from "%rGui/mpStatistics/viewProfile.nut" import selectedPlayerForInfo, SECTION_PROFILE_IDS
from "%rGui/report/reportPlayerState.nut" import mkTimeToNextReport
from "%rGui/style/backgrounds.nut" import bgShaded
from "%rGui/style/gradients.nut" import mkColoredGradientY
from "%rGui/style/stdAnimations.nut" import mkPressTransitionScale
from "%rGui/style/stdColors.nut" import selectColor
from "%rGui/tooltip.nut" import calcPosition


let defSections = [SECTION_PROFILE_IDS.PROFILE]

const defColor = 0xFFFFFFFF
let hlColor = selectColor
const grayColor = 0x80808080
const commonBgGradColor = 0x990C1113
let secondaryGradColor = selectColor
const wndWidth = hdpx(1100)
const mainBlockGap = hdpx(30)
let iconSize = [hdpx(40), hdpx(20)]
const contactInfoHeight = hdpx(130)
const clanIconSize = hdpxi(40)
const profileMedalSize = hdpx(65)
const medalOffset = hdpx(10)
const sectionBtnHeight = hdpx(80)
const sectionBtnGap = hdpx(10)
const lineWidth = hdpx(5)
let bgGradient = mkColoredGradientY(commonBgGradColor, secondaryGradColor)
let key = "playerInfo"
let close = @() selectedPlayerForInfo.set(null)

let mkText = @(text, color = defColor) {
  rendObj = ROBJ_TEXT
  text
  color
}.__update(fontTiny)

let textProps = {
    rendObj = ROBJ_TEXT
    color = selectColor
  }.__update(fontMediumShaded)

let mkTitle = @(title, ovr = {}) {
    rendObj = ROBJ_TEXT
    text = (title != null && title != "") ? loc($"title/{title}") : ""
  }.__update(ovr)

let starLevelOvr = { hplace = ALIGN_CENTER vplace = ALIGN_CENTER pos = const [0, ph(30)] }
let lvlBg = freeze(mkLevelBg())
let levelMark = @(level, starLevel) {
  size = levelHolderSize
  children = [
    lvlBg
    {
      rendObj = ROBJ_TEXT
      text = level
      vplace = ALIGN_CENTER
      hplace = ALIGN_CENTER
    }.__update(fontSmall)
    starLevelTiny(starLevel, starLevelOvr)
  ]
}

let mkContactInfo = @(contact, info) @() {
  watch = [contact, info]
  size = const [SIZE_TO_CONTENT, contactInfoHeight]
  flow = FLOW_HORIZONTAL
  gap = hdpx(15)
  children = [
    contactAvatar(info.get(), contactInfoHeight)
    {
      size = FLEX_V
      flow = FLOW_VERTICAL
      children = [
        contactNameBlock(contact.get(), info.get())
        contactLevelBlock(info.get())
      ]
    }
  ]
}

let mkContactInfoWithClan = @(userId, contact, info) {
  flow = FLOW_VERTICAL
  gap = hdpx(10)
  children = [
    mkContactInfo(contact, info)
    mkPlayerClanRow(userId, clanIconSize, fontTinyAccented, close)
  ]
}

function mkBotNameContent(player, info) {
  let nameText = textProps.__merge({
    text = player.name
  })
  return @() {
    watch = info
    flow = FLOW_HORIZONTAL
    gap = hdpx(15)
    size = const [SIZE_TO_CONTENT, contactInfoHeight]
    children = [
      contactAvatar(info.get(), contactInfoHeight)
      {
        size = FLEX_V
        flow = FLOW_VERTICAL
        children = [
          nameText
          mkTitle(info.get()?.decorators.title, fontTinyAccented)
          contactLevelBlock(info.get())
        ]
      }
    ]
  }
}

function mkPlayerUidInfo(player, contact) {
  let stateFlags = Watched(0)
  let botDebugText = mkText("".concat("Debug: ", loc("multiplayer/state/bot_ready")), grayColor)
  let iconBtn = mkIconBtn("ui/gameuiskin#icon_copy.svg", fontTiny.fontSize, stateFlags, grayColor)
  return function() {
    let res = { watch = can_view_player_uids }
    if (!can_view_player_uids.get())
      return res
    if (player?.isBot)
      return res.__update({
        children = botDebugText
      })
    let uidInfoText = $"{player?.userId} ({contact.get()?.realnick})"
    return {
      watch = [can_view_player_uids, contact, stateFlags]
      behavior = Behaviors.Button
      onClick = @(evt) copyToClipboard(evt, uidInfoText)
      onElemState = @(s) stateFlags.set(s)
      flow = FLOW_HORIZONTAL
      valign = ALIGN_CENTER
      gap = hdpx(10)
      children = [
        mkText($"Debug: UID {uidInfoText}", grayColor)
        iconBtn
      ]
      ...mkPressTransitionScale(stateFlags.get())
    }
  }
}

let actions = [
  {
    action = INVITE_TO_FRIENDS
    hotkeys = ["^J:RB"]
    icon = { name = "ui/gameuiskin#icon_contacts.svg" color = 0xFFFFFFFF }
    isInviteAction = true
  }
    
  {
    action = CANCEL_INVITE
    hotkeys = ["^J:RB"]
    icon = { name = "ui/gameuiskin#icon_contacts.svg" color = 0xFFEE5252 }
    isInviteAction = true
  }
  {
    action = INVITE_TO_SQUAD
    hotkeys = ["^J:RB"]
    icon = { name = "ui/gameuiskin#icon_party.svg" color = 0xFFFFFFFF }
    onlyForFriends = true
    isInviteAction = true
  }
  {
    action = REVOKE_INVITE
    hotkeys = ["^J:RB"]
    icon = { name = "ui/gameuiskin#icon_party.svg" color = 0xFFEE5252 }
    isInviteAction = true
  }
]

let mkTextReportBtn = @(text) {
  key = text
  valign = ALIGN_CENTER
  halign = ALIGN_CENTER
  children = {
    maxWidth = hdpx(150)
    rendObj = ROBJ_TEXTAREA
    behavior = Behaviors.TextArea
    halign = ALIGN_CENTER
    text
  }.__update(fontTinyAccentedShaded)
}

function mkReportButton(userId) {
  let isVisibleReport = REPORT.mkIsVisible(userId)
  let timeToNextReport = mkTimeToNextReport(userId)
  let readyReportBtn = textButtonCommon(utf8ToUpper(loc(REPORT.locId)),
    @() REPORT.action(userId),
    { hotkeys = ["^J:LB"] })
  let reportBtnStyle = mergeStyles(COMMON, {})

  return @() {
    watch = [isVisibleReport, timeToNextReport]
    hplace = ALIGN_RIGHT
    children = !isVisibleReport.get() ? null
      : timeToNextReport.get() <= 0
        ? readyReportBtn
      : mkCustomButton(
          mkTextReportBtn($"{utf8ToUpper(loc(REPORT.locId))} {secondsToTimeAbbrString(timeToNextReport.get())}"),
          @() null,
          reportBtnStyle)
  }
}

function mkButtons(userId, isInvitesAllowed) {
  let gap = { minWidth = hdpx(40) size = FLEX }
  return {
    size = FLEX_H
    flow = FLOW_HORIZONTAL
    gap
    children = [
      {
        hplace=ALIGN_LEFT
        children = actions
          .filter(@(v) isInvitesAllowed || !v.isInviteAction)
          .map(@(cfg) mkExtContactActionBtn(cfg, userId))
      }
      mkReportButton(userId)
    ]
  }
}

function mkTabsCampaignName() {
  let uniqueCamps = {}
  return {
    watch = selectedPlayerForInfo
    flow = FLOW_HORIZONTAL
    gap = hdpx(40)
    children = campaignsList.get()
      .filter(@(camp)
        campaignPresentations?[camp].campaign != null
          && !uniqueCamps?[campaignPresentations[camp].campaign]
          && (uniqueCamps[campaignPresentations[camp].campaign] <- true)
      )
      .map(@(camp) mkTab(
         { icon = campaignPresentations?[camp].icon, locId = campaignPresentations?[camp].unitsLocId },
         selectedPlayerForInfo.get()?.campaign == camp,
         @() selectedPlayerForInfo.get() == null ? null
           : selectedPlayerForInfo.mutate(@(v) v.campaign = camp)
      ))
  }
}

function mkMedals(info, selCampaign) {
  let scrollHandler = ScrollHandler()
  let noMedalText = mkText(loc("mainmenu/noMedal"))
  let medalTitle = mkText(loc("mainmenu/btnMedal"), hlColor).__update(fontTinyAccented)
  let scrollArrow = mkScrollArrow(scrollHandler, MR_R, scrollArrowImageVerySmall, {pos = const [mainBlockGap, 0]})
  return function() {
    let children = []

    let curr = info.get()?.campaigns?[selCampaign] ?? {}
    foreach(v in curr?.starLevelHistory ?? [])
      children.append(levelMark(v.level, v.starLevel + 1))
    if ((curr?.starLevel ?? 0) > 0)
      children.append(levelMark(curr.level - curr.starLevel, curr.starLevel - 1))

    let campaignExt = getCampaignPresentation(selCampaign).campaign
    foreach(medal in info.get()?.medals ?? {}) {
      let { campaign = campaignExt, ctor } = getMedalPresentationWithCtor(medal.name)
      if (campaign == campaignExt)
        children.append(ctor(medal, profileMedalSize))
    }
    return {
      watch = info
      size = FLEX
      halign = ALIGN_RIGHT
      flow = FLOW_VERTICAL
      gap = hdpx(10)
      children = [
        medalTitle
        children.len() == 0 ? noMedalText
          : {
            size = FLEX
            pos = const [medalOffset, 0]
            children = [
              makeHorizScroll({
                size = FLEX_V
                minWidth = pw(100)
                valign = ALIGN_CENTER
                halign = ALIGN_RIGHT
                padding = const [0, medalOffset]
                flow = FLOW_HORIZONTAL
                gap = mainBlockGap
                children = children
              }, { size = FLEX, scrollHandler, scrollbarWidth = 0 })
              scrollArrow
            ]
          }
      ]
    }
  }
}

let mkSectionBtn = @(id, onClick, isSelected) {
  size = const [FLEX, sectionBtnHeight]
  behavior = Behaviors.Button
  onClick
  sound = { click = "choose" }
  children = [
    {
      size = FLEX
      rendObj = ROBJ_SOLID
      color = commonBgGradColor
    }
    @() {
      watch = isSelected
      size = FLEX
      rendObj = ROBJ_IMAGE
      image = bgGradient
      opacity = isSelected.get() ? 1 : 0
      transitions = const [{ prop = AnimProp.opacity, duration = 0.3, easing = InOutQuad }]
    }
    {
      size = FLEX
      margin = const [0, sectionBtnGap / 2]
      valign = ALIGN_CENTER
      halign = ALIGN_CENTER
      children = {
        rendObj = ROBJ_TEXTAREA
        behavior = [Behaviors.TextArea, Behaviors.Marquee]
        delay = defMarqueeDelay
        text = utf8ToUpper(loc($"mainmenu/profileInfo/{id}"))
      }.__update(fontTinyAccented)
    }
  ]
}

let mkSectionTabs = @(sections, curSectionId = Watched(null), onSectionChange = @(_) null) {
  size = FLEX_H
  flow = FLOW_HORIZONTAL
  gap = sectionBtnGap
  rendObj = ROBJ_BOX
  borderColor = secondaryGradColor
  borderWidth = const [0, 0, lineWidth, 0]
  padding = const [0, 0, lineWidth, 0]
  children = sections.map(@(id) mkSectionBtn(id, @() onSectionChange(id), Computed(@() curSectionId.get() == id)))
}

function mkScoreSection(player, scoreStats) {
  if (scoreStats.len() == 0)
    return null
  return {
    size = FLEX_H
    flow = FLOW_VERTICAL
    gap = hdpx(5)
    children = [mkText(loc("mainmenu/profileInfo/score"), hlColor).__update(fontTinyAccented)]
      .extend(scoreStats.map(@(c) mkRow(loc(c.titleId), c.getText(player))))
  }
}

function mkProfileSectionContent(player, info, globalStats, campaign, isInvitesAllowed) {
  let { userId = 0, isBot = false } = player
  let isWaitInfo = mkIsPublicInfoWait(userId)
  let publicStats = isBot ? mkBotStats(player) : mkStatsInfo(userId)
  let isWaitStats = mkIsStatsWait(userId)
  let waitSpinner = mkSpinner()
  let premiumIconOvr = {
    size = iconSize
    rendObj = ROBJ_IMAGE
    keepAspect = KEEP_ASPECT_FIT
    image = Picture($"ui/gameuiskin#icon_premium.svg:{iconSize[0]}:{iconSize[1]}:P")
    vplace = ALIGN_CENTER
  }

  return [
    mkTabsCampaignName
    {
      size = FLEX_H
      flow = FLOW_HORIZONTAL
      gap = mainBlockGap
      children = [
        function() {
          let my = info.get()?.campaigns[campaign].units
          let gStats = globalStats.get()?[campaign]
          if (isWaitInfo.get())
            return { watch = [isWaitInfo, globalStats, info], children = waitSpinner }
          if (!my || !gStats)
            return { watch = [isWaitInfo, globalStats, info] }
          let { maxLevel = 0, research = 0, blueprint = 0, premium = 0,
            collectible = 0, seasonPrem = 0, other = 0, all = 0
          } = my

          return {
            watch = [isWaitInfo, globalStats, info]
            size = FLEX_H
            valign = ALIGN_CENTER
            flow = FLOW_VERTICAL
            gap = hdpx(5)
            children = [
              mkText(loc("lobby/vehicles"), hlColor).__update(fontTinyAccented)
              mkRow(loc("stats/maxLevel"), $"{maxLevel}/{all}")
              mkRow(loc("stats/research"), $"{research}/{gStats.research}")
              mkRow(loc("stats/blueprint"), $"{blueprint}/{gStats.blueprint}")
              mkRow(loc("stats/premium"), $"{premium}/{gStats.prem}", premiumIconOvr)
              seasonPrem == 0 ? null : mkRow(loc("stats/seasonPremium"), $"{seasonPrem}", premiumIconOvr)
              collectible == 0 ? null : mkRow(loc("stats/rare"), $"{collectible}")
              other == 0 ? null : mkRow(loc("stats/other"), $"{other}")
            ]
          }
        }
        function() {
          let res = { watch = [isWaitStats, publicStats], size = FLEX_H }
          if (publicStats.get()?.isBlockedDueToPrivate) {
            return {
              ...res
              rendObj = ROBJ_TEXTAREA
              behavior = Behaviors.TextArea
              text = loc("msg/hiddenPlayerStats")
              color = grayColor
              halign = ALIGN_RIGHT
              ...fontTiny
            }
          }
          let stats = publicStats.get()?.stats["global"][campaign]
          if (isWaitStats.get())
            return res.$rawset("children", waitSpinner)
          if (!stats)
            return res
          return {
            ...res
            valign = ALIGN_CENTER
            flow = FLOW_VERTICAL
            gap = hdpx(5)
            children = [mkText(loc("flightmenu/btnStats"), hlColor).__update(fontTinyAccented)]
              .extend(viewStats.map(@(conf) mkStatRow(stats, conf, campaign)))
          }
        }
      ]
    }
    mkButtons(userId, isInvitesAllowed)
  ]
}

function mkPlayerInfo(player, globalStats, campaign, isInvitesAllowed, sections = null, scoreStats = null) {
  let { userId = 0, isBot = false } = player
  sections = sections ?? defSections
  if (!isBot) {
    refreshPublicInfo(userId)
    refreshUserStats(userId)
  }
  let contact = Contact(userId)
  if (!isBot)
    validateNickNames([userId])
  let info = isBot ? mkBotInfo(player) : mkPublicInfo(userId)
  let curSectionId = Watched(sections[0])

  let sectionContentById = {
    [SECTION_PROFILE_IDS.PROFILE] = @() mkProfileSectionContent(player, info, globalStats, campaign, isInvitesAllowed),
    [SECTION_PROFILE_IDS.SCORE] = @() mkScoreSection(player, scoreStats ?? []),
    [SECTION_PROFILE_IDS.MANAGE] = @() mkManageSection(userId)
  }

  let mkSectionLayer = @(content, isCurrent) {
    opacity = isCurrent ? 1 : 0
    size = FLEX_H
    flow = FLOW_VERTICAL
    valign = ALIGN_TOP
    gap = hdpx(30)
    children = content
  }

  let refSectionId = sections[0]
  let sectionBody = @() {
    watch = curSectionId
    size = FLEX_H
    children = [
      mkSectionLayer(sectionContentById?[refSectionId](), curSectionId.get() == refSectionId)
      curSectionId.get() == refSectionId ? null
        : const { size = FLEX, stopMouse = true }
      curSectionId.get() == refSectionId ? null
        : mkSectionLayer(sectionContentById?[curSectionId.get()](), true)
    ]
  }

  return modalWndBg.__merge({
    size = FLEX_H
    flow = FLOW_VERTICAL
    valign = ALIGN_TOP
    stopMouse = true
    children = [
      sections.len() > 1 ? mkSectionTabs(sections, curSectionId, @(id) curSectionId.set(id)) : null
      {
        size = FLEX_H
        hplace = ALIGN_CENTER
        flow = FLOW_VERTICAL
        valign = ALIGN_TOP
        padding = mainBlockGap
        gap = mainBlockGap
        children = [
          {
            size = FLEX_H
            flow = FLOW_HORIZONTAL
            gap = mainBlockGap
            children = [
              isBot ? mkBotNameContent(player, info)
                : mkContactInfoWithClan(userId, contact, info)
              mkMedals(info, campaign)
            ]
          }
          mkPlayerUidInfo(player, contact)
          sectionBody
        ]
      }
    ]
  })
}

function addManageSection(sections, player) {
  let { userId = null, isBot = false } = player
  if (isBot || userId == null || isInBattle.get()
      || !canManageMember(clanGrades.get(), myClanGrade.get(), currentClan.get(), userId.tointeger()))
    return sections
  return [...(sections ?? defSections), SECTION_PROFILE_IDS.MANAGE]
}

selectedPlayerForInfo.subscribe(function(v) {
  removeModalWindow(key)
  if (v == null)
    return

  let { player, isInvitesAllowed = true, sections = null, scoreStats = null } = v
  let aabb = gui_scene.getCompAABBbyKey(player.userId)
  if (aabb == null) {
    deferOnce(close)
    return
  }

  let position = calcPosition(aabb, FLOW_HORIZONTAL, hdpx(20), ALIGN_CENTER, ALIGN_CENTER)
  position.pos[1] = sh(47)
  let selCampaign = v.campaign
  let globalStats = Computed(function() {
    let { allUnits = {}, unitResearchExp = {}, allBlueprints = {} } = serverConfigs.get()
    let all = {}
    foreach (camp in campaignsList.get()) {
      all[camp] <- { prem = 0, research = 0, blueprint = 0 }
    }
    foreach (name, unit in allUnits) {
      let { campaign = "", isHidden = false, isPremium = false, isCollectible = false } = unit
      if (name in unreleasedUnits.get())
        continue
      if (campaign not in all)
        all[campaign] <- { prem = 0, research = 0, blueprint = 0 }

      if (name in unitResearchExp)
        all[campaign].research++
      else if (name in allBlueprints)
        all[campaign].blueprint++
      else if (isPremium && !isHidden && !isCollectible)
        all[campaign].prem++
    }
    return all
  })

  addModalWindow(bgShaded.__merge({
    key
    animations = appearAnim(0, 0.2)
    onClick = close
    hotkeys = [[btnBEscUp, { action = close }]]
    sound = { click  = "click" }
    size = const [sw(100), sh(100)]
    onAttach = @() needFetchContactsInBattle.set(true)
    onDetach = @() needFetchContactsInBattle.set(false)
    children = position.__merge({
      size = 0
      children = {
        size = const [wndWidth, SIZE_TO_CONTENT]
        transform = {}
        safeAreaMargin = saBordersRv
        behavior = Behaviors.BoundToArea
        children = mkPlayerInfo(player, globalStats, selCampaign, isInvitesAllowed,
          addManageSection(sections, player), scoreStats)
      }
    })
  }))
})

return {
  mkPlayerInfo
  levelHolderSize
  levelMark

  defColor
  hlColor
  iconSize
  mkText
}
