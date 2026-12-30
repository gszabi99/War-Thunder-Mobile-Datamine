from "%globalsDarg/darg_library.nut" import *
from "%sqstd/frp.nut" import subscribeAndInit
from "%sqstd/string.nut" import utf8ToUpper
from "%sqstd/time.nut" import TIME_DAY_IN_SECONDS
from "%appGlobals/config/clanLeaguePresentation.nut" import leagues
from "%rGui/clans/clanQuestsState.nut" import clanQuestsCount, clanMembersQuestsDone, startClanMembersStatsRefresh,
  stopClanMembersStatsRefresh
from "%rGui/clans/clanState.nut" import clanSceneTabId
from "%rGui/clans/clanWarActivityState.nut" import activityLeague, curActivity, myActivity, isActivityLoading,
  isActivityLoadFailed, startClanWarActivityRefresh, stopClanWarActivityRefresh
from "%rGui/clans/clanWarBattle.nut" import startClanWarBattle, needWarCampaignSwitch, canPlayClanWarBattle,
  hasJoinedClanAfterWarStart
from "%rGui/clans/clanWarState.nut" import curClanWarCfg, curClanWarSeason, isClanWarActive, clanWarTimerEndTime, curClanWarInfo,
  isClanWarLoading, isWarInfoLoadFailed, canJoinClanWar, isClanWarCampaignChoiceReady, clanWarCampaign, activityCampaign,
  clanWarBattlesLimit, clanWarBattlesLeft, hasClanWarGroup
from "%rGui/clans/components/clanComps.nut" import separator, divider, clanScrollBarStyle, mkClanWarTextBlock,
  getLoadFailedText, mkClanWarTimer
from "%rGui/clans/components/clanLeagueImage.nut" import mkLeagueImage, noLeagueImage
from "%rGui/clans/components/clanMembersSection.nut" import mkMemberAvatar, mkMemberNameBlock, mkMemberPlace,
  mkHeaderActionsRow, mkSortedMembers, memberSortingCfg
from "%rGui/clans/currentClanState.nut" import currentClan
from "%rGui/components/buttonStyles.nut" import defButtonHeight, defButtonMinWidth
from "%rGui/components/infoButton.nut" import infoEllipseButton
from "%rGui/components/modalWindows.nut" import addModalWindowWithHeader, removeModalWindow
from "%rGui/components/playerPlaceIcon.nut" import playerPlaceIconSize
from "%rGui/components/scrollbar.nut" import makeVertScroll
from "%rGui/components/spinner.nut" import mkSpinner
from "%rGui/components/textButton.nut" import textButtonInactive, textButtonUnseenMargin
from "%rGui/components/unseenMark.nut" import mkPriorityUnseenMarkWatch
from "%rGui/contacts/contact.nut" import Contact, validateNickNames
from "%rGui/contacts/contactPublicInfo.nut" import mkPublicInfo, refreshPublicInfo
from "%rGui/gameModes/gameModeState.nut" import randomBattleMode
from "%rGui/mainMenu/toBattleButton.nut" import mkToBattleButtonNoAddons, mkToBattleButtonWithSquadManagement
from "%rGui/mpStatistics/viewProfile.nut" import viewProfile
from "%rGui/style/gamercardStyle.nut" import gamercardHeight
from "%rGui/style/stdColors.nut" import rowBgEvenColor, rowBgOddColor, userlogTextColor, textColor, badTextColor
from "%rGui/textFormatByLang.nut" import decimalFormat


const bgColor = 0x80000000
const blockGap = hdpx(20)
const statsColumnsGap = hdpx(120)
const statValueWidth = hdpx(200)
const trophyIconSize = evenPx(44)
const pointsValueWidth = hdpx(100)
const questsIconSize = evenPx(44)
const questsValueWidth = hdpx(80)
const rowRightPadding = hdpx(30)
const memberRowHeight = hdpx(90)
const columnGap = hdpx(10)

const CMS_POINTS = "points"
const CLAN_ACTIVITY_INFO_WND_UID = "clanActivityInfoWnd"
const CLAN_ACTIVITY_PAGE_UID = "clanActivityPage"

let sortingBy = mkWatched(persist, "sortingBy", CMS_POINTS)
let isSortAscending = mkWatched(persist, "isSortAscending", false)
let sortingCfg = { ...memberSortingCfg, values = [CMS_POINTS, ...memberSortingCfg.values] }
let maxMembers = Computed(@() currentClan.get()?.maxMembers ?? 0)
let curMembers = Computed(@() currentClan.get()?.users.len() ?? 0)
let isLeagueNeverSelected = Computed(@() curClanWarInfo.get()?.len() == 0)

let trophyIcon = @() {
  size = trophyIconSize
  rendObj = ROBJ_IMAGE
  keepAspect = true
  image = Picture($"ui/gameuiskin#clan_point.avif:{trophyIconSize}:P")
}

let mkText = @(text, ovr = {}) {
  rendObj = ROBJ_TEXT
  text,
  ...fontTinyAccentedShaded
  ...ovr
}

let toClanBattleText = utf8ToUpper(loc("clanWar/toClanBattle"))
let toClanBattleInactiveButton = textButtonInactive(toClanBattleText, startClanWarBattle)
let toClanBattleSquadButton = mkToBattleButtonWithSquadManagement(startClanWarBattle, null, {}, toClanBattleText)
let toClanBattleSwitchButton = mkToBattleButtonNoAddons(startClanWarBattle, randomBattleMode, {}, toClanBattleText)
let toClanBattleButton = @() {
  watch = needWarCampaignSwitch
  children = needWarCampaignSwitch.get() ? toClanBattleSwitchButton : toClanBattleSquadButton
}
let clanBattleUnseenMark = mkPriorityUnseenMarkWatch(canPlayClanWarBattle,
  { hplace = ALIGN_RIGHT, vplace = ALIGN_TOP, margin = textButtonUnseenMargin })

function openClanActivityInfoWnd() {
  let cfg = curClanWarCfg.get()
  let season = curClanWarSeason.get()
  if (cfg == null || season == null)
    return

  let locParams = {
    days = (season.end - season.start + 1) / TIME_DAY_IN_SECONDS
    battles = cfg.battlesLimit
    winPoints = cfg.winPoints
    battlePoints = cfg.battlePoints
    minClanMembers = cfg.minClanMembers
    breakGoldPerPoint = cfg.breakGoldPerPoint
    activityPoints = 1
  }.reduce(function(params, value, key) {
      params[key] <- value
      params[$"{key}Colored"] <- colorize(userlogTextColor, value)
      return params
    }, {})

  addModalWindowWithHeader(CLAN_ACTIVITY_INFO_WND_UID,
    loc("clanWars"),
    {
      size = const [hdpx(1100), SIZE_TO_CONTENT]
      padding = const [hdpx(40), hdpx(80), hdpx(80), hdpx(80)]
      children = mkClanWarTextBlock(loc("clanWar/activityInfo", locParams),
        { halign = ALIGN_LEFT, ...fontSmallShaded })
    }
  )
}

curClanWarCfg.subscribe(@(cfg) cfg == null ? removeModalWindow(CLAN_ACTIVITY_INFO_WND_UID) : null)

let clanActivityInfoButton = @() {
  watch = curClanWarCfg
  vplace = ALIGN_CENTER
  children = curClanWarCfg.get() == null ? null
    : infoEllipseButton(openClanActivityInfoWnd, { vplace = ALIGN_CENTER })
}

function clanBattleBlock() {
  let isActive = isClanWarActive.get()
  let left = clanWarBattlesLeft.get()

  return {
    watch = [isClanWarActive, clanWarBattlesLeft, clanWarBattlesLimit, canPlayClanWarBattle, hasJoinedClanAfterWarStart]
    flow = FLOW_HORIZONTAL
    vplace = ALIGN_CENTER
    gap = hdpx(20)
    children = [
      {
        size = const [SIZE_TO_CONTENT, defButtonHeight]
        vplace = ALIGN_BOTTOM
        children = clanActivityInfoButton
      }
      {
        flow = FLOW_VERTICAL
        halign = ALIGN_CENTER
        gap = hdpx(10)
        children = [
          hasJoinedClanAfterWarStart.get() ? null
            : mkText(loc(isActive ? "clanWar/pointsBattlesLeft" : "clanWar/goldBattlesLeft",
                { left, total = clanWarBattlesLimit.get() }),
              {
                size = [defButtonMinWidth, SIZE_TO_CONTENT],
                rendObj = ROBJ_TEXTAREA,
                behavior = Behaviors.TextArea,
                halign = ALIGN_CENTER
              })
          {
            children = [
              canPlayClanWarBattle.get() ? toClanBattleButton
                : toClanBattleInactiveButton
              clanBattleUnseenMark
            ]
          }
        ]
      }
    ]
  }
}

let mkNoLeagueLeaderHeader = @(isChoiceReady) {
  size = FLEX_H
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = blockGap * 2
  behavior = Behaviors.Button
  onClick = @() clanSceneTabId.set("clanWar")
  children = [
    noLeagueImage()
    mkClanWarTextBlock(
      loc(isChoiceReady ? "clanWar/campaignSelection" : "clanWar/waitNextWar"),
      { halign = ALIGN_LEFT })
  ]
}

function mkNoCampaignHeader(isNeverSelected, canJoin, isChoiceReady) {
  if (canJoin && (isNeverSelected || isChoiceReady))
    return mkNoLeagueLeaderHeader(isChoiceReady)
  return mkClanWarTextBlock(
    loc(isChoiceReady ? "clanWar/leaderNotSelectCampaign" : "clanWar/waitNextWar"),
    { halign = ALIGN_LEFT })
}

function leagueHeader() {
  let league = activityLeague.get()
  let campaign = activityCampaign.get()
  let isActive = isClanWarActive.get()
  let leagueEntry = leagues?[league]

  return {
    watch = [activityLeague, activityCampaign, clanWarCampaign, isClanWarActive, curClanWarSeason, isClanWarLoading,
      isWarInfoLoadFailed, isLeagueNeverSelected, canJoinClanWar, isClanWarCampaignChoiceReady]
    size = FLEX_H
    flow = FLOW_HORIZONTAL
    valign = ALIGN_TOP
    gap = blockGap * 2
    children = isClanWarLoading.get() ? mkSpinner(hdpx(100))
      : isWarInfoLoadFailed.get() ? mkClanWarTextBlock(getLoadFailedText())
      : curClanWarSeason.get() == null ? [mkClanWarTextBlock(loc("clanWar/waitNextWar")), clanActivityInfoButton]
      : leagueEntry == null || campaign == null ? [
          mkNoCampaignHeader(isLeagueNeverSelected.get(), canJoinClanWar.get(), isClanWarCampaignChoiceReady.get())
          clanActivityInfoButton
          clanWarCampaign.get() == null ? toClanBattleInactiveButton : null
        ]
      : [
          mkLeagueImage(league, campaign)
          {
            size = FLEX_H
            flow = FLOW_VERTICAL
            children = [
              {
                size = FLEX_H
                rendObj = ROBJ_TEXT
                behavior = Behaviors.Marquee
                delay = defMarqueeDelay
                text = loc(isActive ? leagueEntry.locId : leagueEntry.trainingLocId)
                ...fontMediumShaded
              }
              mkClanWarTimer(clanWarTimerEndTime, isClanWarActive, "clanWar/warEndsIn", "clanWar/nextWarIn")
            ]
          }
          clanBattleBlock
        ]
  }
}

let mkStatRow = @(locId, value, hasIcon = false) {
  size = FLEX_H
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(10)
  children = [
    mkText($"{loc(locId)}{loc("ui/colon")}", { size = FLEX_H, rendObj = ROBJ_TEXTAREA, behavior = Behaviors.TextArea })
    hasIcon ? trophyIcon : null
    mkText(value, { minWidth = statValueWidth, halign = hasIcon ? ALIGN_LEFT : ALIGN_RIGHT })
  ]
}

let mkStatsColumn = @(children) {
  size = FLEX_H
  flow = FLOW_VERTICAL
  gap = hdpx(5)
  children
}

function statsBlock() {
  let { clanPoints = 0, clanWins = 0, clanBattles = 0 } = curActivity.get()
  let { points = 0, dayPoints = 0, wins = 0, battles = 0 } = myActivity.get()

  return {
    watch = [curActivity, myActivity, isActivityLoading, isActivityLoadFailed]
    size = FLEX_H
    flow = FLOW_HORIZONTAL
    halign = ALIGN_CENTER
    gap = statsColumnsGap
    children = isActivityLoading.get() ? mkSpinner(hdpx(60))
      : isActivityLoadFailed.get() ? mkClanWarTextBlock(getLoadFailedText())
      : [
          mkStatsColumn([
            mkStatRow("clanWar/clanActivity", decimalFormat(clanPoints), true)
            mkStatRow("clanWar/myActivity", decimalFormat(points), true)
            mkStatRow("clanWar/myActivityToday", decimalFormat(dayPoints), true)
          ])
          mkStatsColumn([
            mkStatRow("clanWar/clanWins", $"{clanWins}/{clanBattles}")
            mkStatRow("clanWar/myWins", $"{wins}/{battles}")
          ])
        ]
  }
}

let headerSection = {
  size = FLEX_H
  flow = FLOW_VERTICAL
  rendObj = ROBJ_SOLID
  color = bgColor
  padding = blockGap
  gap = blockGap
  children = [
    leagueHeader
    separator
    statsBlock
  ]
}

let mkPointsCell = @(points) {
  size = const [trophyIconSize + hdpx(10) + pointsValueWidth, FLEX]
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(10)
  children = points == null ? null
    : [
        trophyIcon
        mkText(decimalFormat(points),
          {
            size = const [pointsValueWidth, SIZE_TO_CONTENT],
            halign = ALIGN_RIGHT,
            color = points == 0 ? badTextColor
              : textColor
          })
      ]
}

let mkQuestsCell = @(userId) @() {
  watch = [clanMembersQuestsDone, clanQuestsCount]
  size = FLEX_V
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(10)
  children = clanMembersQuestsDone.get() == null || clanQuestsCount.get() == 0 ? null
    : [
        {
          size = questsIconSize
          rendObj = ROBJ_IMAGE
          keepAspect = true
          image = Picture($"ui/gameuiskin#quests.svg:{questsIconSize}:P")
        }
        mkText($"{clanMembersQuestsDone.get()?[userId] ?? 0}/{clanQuestsCount.get()}",
          { size = const [questsValueWidth, SIZE_TO_CONTENT] })
      ]
}

function mkMemberRow(member, idx, place, hasPoints) {
  let { userId, points } = member
  let uid = userId.tostring()
  let info = mkPublicInfo(uid)

  return {
    key = uid
    size = const [FLEX, memberRowHeight]
    rendObj = ROBJ_SOLID
    color = idx % 2 == 0 ? rowBgEvenColor : rowBgOddColor
    flow = FLOW_HORIZONTAL
    gap = columnGap
    padding = const [0, rowRightPadding, 0, columnGap]
    valign = ALIGN_CENTER
    behavior = Behaviors.Button
    onAttach = @() refreshPublicInfo(uid)
    onClick = @() viewProfile(uid)
    children = [
      place == null
        ? { size = playerPlaceIconSize }
        : mkMemberPlace(place)
      mkMemberAvatar(info)
      mkMemberNameBlock(Contact(uid), info, userId)
      mkQuestsCell(userId)
      hasPoints ? mkPointsCell(points) : null
    ]
  }
}

let mkMembersList = @(sortedMembers, sortBy, isAscending) function() {
  let list = sortedMembers.get()
  let count = list.len()
  let isByPoints = sortBy.get() == CMS_POINTS
  let isAsc = isAscending.get()
  let hasPoints = !isActivityLoading.get() && !isActivityLoadFailed.get()

  return {
    watch = [sortedMembers, sortBy, isAscending, isActivityLoading, isActivityLoadFailed]
    size = FLEX_H
    flow = FLOW_VERTICAL
    children = list.map(@(m, idx) mkMemberRow(m, idx,
      !isByPoints || !hasPoints ? null
        : isAsc ? count - idx
        : idx + 1,
      hasPoints))
  }
}

function membersSection() {
  let members = Computed(function() {
    let res = {}
    let season = curClanWarSeason.get()
    let { isActive = false, start = 0 } = season
    let hasGroup = hasClanWarGroup.get()
    let activity = curActivity.get()
    foreach (m in activity?.members ?? [])
      res[m.userId] <- { userId = m.userId, gradeStr = null, points = m?.points ?? 0 }
    foreach (user in currentClan.get()?.users ?? []) {
      let canParticipate = activity != null && season != null
        && (!isActive || (hasGroup && (user?.joinedTimestamp ?? 0) <= start))
      res[user.userId] <- { userId = user.userId, gradeStr = user?.gradeStr,
        points = canParticipate ? (res?[user.userId].points ?? 0) : null }
    }
    return res.values()
  })

  let sortedMembers = mkSortedMembers(members, sortingBy, isSortAscending, CMS_POINTS)
  let onMembersChanged = @(list) list.len() > 0 ? validateNickNames(list.map(@(m) m.userId)) : null

  return {
    key = onMembersChanged
    size = FLEX_H
    flow = FLOW_VERTICAL
    onAttach = @() subscribeAndInit(onMembersChanged, members)
    onDetach = @() members.unsubscribe(onMembersChanged)
    children = [
      mkHeaderActionsRow(maxMembers, curMembers, sortingBy, isSortAscending, sortingCfg)
      divider
      mkMembersList(sortedMembers, sortingBy, isSortAscending)
    ]
  }
}

return {
  size = FLEX
  function onAttach() {
    startClanWarActivityRefresh(CLAN_ACTIVITY_PAGE_UID)
    startClanMembersStatsRefresh(CLAN_ACTIVITY_PAGE_UID)
  }
  function onDetach() {
    stopClanWarActivityRefresh(CLAN_ACTIVITY_PAGE_UID)
    stopClanMembersStatsRefresh(CLAN_ACTIVITY_PAGE_UID)
  }
  children = makeVertScroll({
    size = FLEX_H
    flow = FLOW_VERTICAL
    gap = blockGap
    children = [
      headerSection
      membersSection
    ]
  },
  {
    size = [FLEX, saSize[1] - (gamercardHeight + saBorders[1])]
    isBarOutside = true
    barStyleCtor = clanScrollBarStyle
  })
}
