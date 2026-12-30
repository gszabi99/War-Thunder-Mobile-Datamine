from "%globalsDarg/darg_library.nut" import *
from "%sqstd/string.nut" import utf8ToUpper
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%appGlobals/config/clanLeaguePresentation.nut" import leagues, leaguesOrder
from "%appGlobals/config/clanPresentation.nut" import mkClanBadge
from "%appGlobals/pServer/campaign.nut" import campaignsList
from "%appGlobals/pServer/pServerApi.nut" import clanWarRequestInProgress, registerHandler
from "%rGui/clans/clanState.nut" import getClanDisplayName, openClanInfo
from "%rGui/clans/clanWarState.nut" import warClans, openedLeagueRewardsCampaign, receiveClanReward,
  curClanWarSeason, isClanWarActive, clanWarCampaign, selectClanWarCampaign, hasUnclaimedClanWarReward,
  myClanWarPlace, curClanWarLeagueNames, canJoinClanWar, isClanWarCampaignChoiceReady, warDisplayInfo,
  startClanWarRefresh, stopClanWarRefresh, isWarInfoLoadFailed, prevClanWarInfo, isClanWarLoading,
  clanWarCampaignChoiceEndTime, getClanWarLeagueName, prevClanWarCampaign, curClanWarInfo, clanWarResultsWaitEndTime
from "%rGui/clans/components/clanBadge.nut" import mkClanBadgePreview
from "%rGui/clans/components/clanComps.nut" import mkClanWarTextBlock, getLoadFailedText, mkClanWarTimer
from "%rGui/clans/components/clanLeagueImage.nut" import mkLeagueImage
from "%rGui/components/playerPlaceIcon.nut" import mkPlaceIcon
from "%rGui/components/modalWnd.nut" import modalWndHeader
from "%rGui/components/spinner.nut" import mkSpinner
from "%rGui/components/textButton.nut" import textButtonPrimary, textButtonInactive, iconButtonCommon,
  textButtonBattle, textButtonCommon, textButtonUnseenMargin
from "%rGui/components/unseenMark.nut" import priorityUnseenMark
from "%rGui/style/gradients.nut" import gradTranspDoubleSideX
from "%rGui/style/stdColors.nut" import selectColor, textColor


const bgColor = 0x80000000
const blockGap = hdpx(20)
const markSize = evenPx(40)
const clanAvatarSize = evenPx(88)
const pointsIconSize = evenPx(50)
const rowBgOddColor = Color(20, 20, 20, 20)
const rowBgEvenColor = Color(0, 0, 0, 0)
const clanPlaceIconSize = evenPx(70)
const campaignImageSize = hdpx(400)
const CAMPAIGN_SELECTED_ID = "on_clan_war_campaign_selected"

let isCampaignPickerOpen = Watched(false)
let selCampaign = Watched(null)

function openCampaignPicker() {
  selCampaign.set(clanWarCampaign.get())
  isCampaignPickerOpen.set(true)
}

function closeCampaignPicker() {
  selCampaign.set(null)
  isCampaignPickerOpen.set(false)
}

function confirmCampaign() {
  let campaign = selCampaign.get()
  if (campaign == null || clanWarRequestInProgress.get())
    return
  if (campaign == clanWarCampaign.get())
    closeCampaignPicker()
  else if (selectClanWarCampaign(campaign, CAMPAIGN_SELECTED_ID))
    isCampaignPickerOpen.set(true)
}

isClanWarCampaignChoiceReady.subscribe(@(isReady) isReady ? null : closeCampaignPicker())
registerHandler(CAMPAIGN_SELECTED_ID, @(_) closeCampaignPicker())

let clanWarTabTimerEndTime = Computed(@() isClanWarActive.get() ? curClanWarSeason.get()?.end
  : clanWarCampaignChoiceEndTime.get())
let mkClanWarTabTimer = @() mkClanWarTimer(clanWarTabTimerEndTime, isClanWarActive, "battlepass/endsin",
  "clanWar/campaignSelection/endsIn")

function header() {
  let { league = null, campaign = null } = warDisplayInfo.get()
  let hasWarInfo = league != null && campaign != null
  let leagueEntry = leagues?[league]
  let hasReward = hasUnclaimedClanWarReward.get()
  let { isActive = false } = curClanWarSeason.get()

  return {
    watch = [canJoinClanWar, curClanWarSeason, myClanWarPlace, warDisplayInfo,
      hasUnclaimedClanWarReward, isClanWarCampaignChoiceReady]
    size = FLEX_H
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    gap = blockGap * 2
    padding = blockGap
    children = !hasWarInfo && !hasReward ? null
      : [
          hasWarInfo ? mkLeagueImage(league, campaign, myClanWarPlace.get()) : null
          {
            size = FLEX_H
            flow = FLOW_VERTICAL
            children = [
              {
                size = FLEX_H
                rendObj = ROBJ_TEXT
                behavior = Behaviors.Marquee
                delay = defMarqueeDelay
                text = leagueEntry == null ? null
                  : loc(!isActive && !hasReward ? leagueEntry.trainingLocId : leagueEntry.locId)
              }.__update(fontMediumShaded)
              mkClanWarTabTimer()
            ]
          }
          !hasReward
            ? {
              flow = FLOW_HORIZONTAL
              gap = blockGap
              children = [
                canJoinClanWar.get() && isClanWarCampaignChoiceReady.get()
                  ? iconButtonCommon("ui/gameuiskin#decor_change_icon.svg", openCampaignPicker,
                    {
                      ovr = { size = hdpxi(110), padding = 0, minWidth = 0 }
                      iconOvr = { size = hdpxi(80), transform = { rotate = 90 } }
                    })
                  : null
                textButtonPrimary(utf8ToUpper(isActive ? loc("mainmenu/rewardsList") : loc("clanWar/nextWarRewards")),
                  @() openedLeagueRewardsCampaign.set(campaign)
                  isActive ? null : { childOvr = fontTinyShaded })
              ]
            }
            : {
              children = [
                textButtonBattle(utf8ToUpper(loc("shop/vip/get_rewards")), @() receiveClanReward())
                {
                  hplace = ALIGN_RIGHT
                  vplace = ALIGN_TOP
                  margin = textButtonUnseenMargin
                  children = priorityUnseenMark
                }
              ]
            }
      ]
  }
}

let markCell = {
  size = clanPlaceIconSize
  halign = ALIGN_CENTER
  valign = ALIGN_CENTER
  children = {
    rendObj = ROBJ_SOLID
    size = [markSize - hdpx(10), hdpx(6)]
    color = 0xFF808080
  }
}

let mkDownArrow = @(override = {}) {
  size = [markSize, markSize]
  rendObj = ROBJ_IMAGE
  color = 0xFFFF3333
  image = Picture($"ui/gameuiskin#roulette_pointer.svg:{markSize}:{markSize}:P")
  keepAspect = true
}.__merge(override)

let mkDownMark = @() markCell.__merge({ children = mkDownArrow() })
let mkUpMark = @() markCell.__merge({ children = mkDownArrow({ flipY = true, color = 0xFF29EA3C }) })

let devider = {
  size = const [FLEX, hdpx(4)]
  margin = [0, 0, blockGap, 0]
  hplace = ALIGN_CENTER
  rendObj = ROBJ_IMAGE
  image = gradTranspDoubleSideX
  color = 0xFF808080
}

let lbLeagueName = Computed(@() isClanWarActive.get() ? getClanWarLeagueName(curClanWarInfo.get(), clanWarCampaign.get())
  : getClanWarLeagueName(prevClanWarInfo.get(), prevClanWarCampaign.get()))

let mkClanRow = @(clan, idx, clans) @() {
  watch = lbLeagueName
  size = FLEX_H
  rendObj = ROBJ_BOX
  behavior = Behaviors.Button
  onClick = @() openClanInfo({ _id = clan.clanId })
  fillColor = (idx % 2) ? rowBgOddColor : rowBgEvenColor
  flow = FLOW_HORIZONTAL
  gap = blockGap
  padding = const[0, blockGap, 0, 0]
  valign = ALIGN_CENTER
  children = [
    idx == 0 && lbLeagueName.get() != leaguesOrder[leaguesOrder.len() - 1].name ? mkUpMark()
      : idx == clans.len() - 1 && lbLeagueName.get() != leaguesOrder[0].name ? mkDownMark()
      : markCell
    mkPlaceIcon(idx + 1, clanPlaceIconSize)
    mkClanBadgePreview(Watched(mkClanBadge(clan?.textFields)), clanAvatarSize)
    {
      size = FLEX
      rendObj = ROBJ_TEXT
      valign = ALIGN_CENTER
      text = getClanDisplayName(clan?.textFields.name ?? "")
      ...fontTinyAccentedShaded
    }
    {
      size = [hdpx(140), FLEX]
      flow = FLOW_HORIZONTAL
      valign = ALIGN_CENTER
      children = [
        {
          size = pointsIconSize
          rendObj = ROBJ_IMAGE
          keepAspect = true
          image = Picture($"ui/gameuiskin#clan_point.avif:{pointsIconSize}:{pointsIconSize}:P")
        },
        {
          size = FLEX
          rendObj = ROBJ_TEXT
          valign = ALIGN_CENTER
          halign = ALIGN_RIGHT
          text = clan.points
          ...fontTinyAccentedShaded
        }
      ]
    }
  ]
}

let clanList = @() {
  watch = warClans
  size = FLEX_H
  flow = FLOW_VERTICAL
  children = [
    devider
  ].extend(warClans.get().map(mkClanRow))
}

clanWarCampaign.subscribe(function(c) {
  if (c != null && !isCampaignPickerOpen.get())
    selCampaign.set(null)
})

let campaignSelectionFrame = {
  size = FLEX
  rendObj = ROBJ_FRAME
  borderWidth = hdpx(4)
  color = selectColor
}

function mkCampaignImage(c) {
  let image = Picture($"{getCampaignPresentation(c).img}:{campaignImageSize}:{campaignImageSize}:P")
  return function() {
    let leagueName = curClanWarLeagueNames.get()?[c] ?? leaguesOrder[0].name
    return {
      watch = [curClanWarLeagueNames, selCampaign]
      size = campaignImageSize
      rendObj = ROBJ_IMAGE
      image
      children = [
        mkLeagueImage(leagueName, c)
        selCampaign.get() == c ? campaignSelectionFrame : null
      ]
    }
  }
}

let chooseCampaign = @() {
  size = FLEX_H
  flow = FLOW_VERTICAL
  gap = blockGap
  halign = ALIGN_CENTER
  padding = const [0, 0, blockGap, 0]
  children = [
    @() modalWndHeader(loc("clanWar/campaignSelection"))
    @() {
      size = FLEX_H
      rendObj = ROBJ_TEXTAREA
      behavior = Behaviors.TextArea
      halign = ALIGN_CENTER
      text = loc("clanWar/campaignSelection/desc")
      ...fontTinyAccentedShaded
    }
    mkClanWarTabTimer()
    devider
    @() {
      watch = campaignsList
      flow = FLOW_HORIZONTAL
      gap = blockGap
      children = campaignsList.get().map(@(c) {
        flow = FLOW_VERTICAL
        behavior = Behaviors.Button
        gap = blockGap
        halign = ALIGN_CENTER
        onClick = @() clanWarRequestInProgress.get() ? null : selCampaign.set(c)
        children = [
          mkCampaignImage(c)
          @() {
            watch = selCampaign
            rendObj = ROBJ_TEXT
            text = loc(getCampaignPresentation(c).headerLocId)
            color = selCampaign.get() == c ? selectColor : textColor
            ...fontTinyAccentedShaded
          }
        ]
      })
    }
    function campaignButtons() {
      let isSubmitting = clanWarRequestInProgress.get()
      let cancelText = utf8ToUpper(loc("Cancel"))
      let confirmText = utf8ToUpper(loc("msgbox/btn_confirm"))
      return {
        watch = [selCampaign, clanWarCampaign, clanWarRequestInProgress]
        flow = FLOW_HORIZONTAL
        gap = hdpx(20)
        children = [
          clanWarCampaign.get() == null ? null
            : isSubmitting ? textButtonInactive(cancelText, @() null)
            : textButtonCommon(cancelText, @() clanWarRequestInProgress.get() ? null : closeCampaignPicker())
          isSubmitting || selCampaign.get() == null ? textButtonInactive(confirmText, @() null)
            : textButtonPrimary(confirmText, confirmCampaign)
        ]
      }
    }
  ]
}

let mkTextBlock = @(text) {
  size = FLEX_H
  padding = const [blockGap, 0]
  children = mkClanWarTextBlock(text)
}

let clanWarResultsWait = mkClanWarTimer(clanWarResultsWaitEndTime, isClanWarActive,
  "clanWar/waitResults", "clanWar/waitResults", mkTextBlock)

let clanWarProgress = {
  size = FLEX_H
  flow = FLOW_VERTICAL
  children = [
    header
    clanList
  ]
}

let showProgress = Computed(@() (hasUnclaimedClanWarReward.get() && (isClanWarActive.get() || prevClanWarInfo.get() != null))
  || (clanWarCampaign.get() != null && !isCampaignPickerOpen.get()
    && (isClanWarActive.get() || isClanWarCampaignChoiceReady.get())))

let pageKey = {}

return function content() {
  let isChoiceReady = isClanWarCampaignChoiceReady.get()
  let hasProgress = showProgress.get()
  let keepPickerOpen = isCampaignPickerOpen.get() && clanWarRequestInProgress.get() && isChoiceReady
    && canJoinClanWar.get() && !hasProgress
  let spinner = {
    size = [FLEX, sh(50)]
    valign = ALIGN_CENTER
    halign = ALIGN_CENTER
    children = mkSpinner(hdpx(100))
  }

  return {
    key = pageKey
    watch = [isClanWarLoading, canJoinClanWar, showProgress, isClanWarCampaignChoiceReady,
      isWarInfoLoadFailed, isCampaignPickerOpen, clanWarRequestInProgress, clanWarCampaign, clanWarResultsWaitEndTime]
    size = FLEX_H
    rendObj = ROBJ_SOLID
    color = bgColor
    onAttach = @() startClanWarRefresh("clanWarPage")
    function onDetach() {
      stopClanWarRefresh("clanWarPage")
      closeCampaignPicker()
    }
    children = clanWarResultsWaitEndTime.get() != null ? clanWarResultsWait
      : keepPickerOpen ? chooseCampaign
      : isClanWarLoading.get() ? spinner
      : isWarInfoLoadFailed.get() ? mkTextBlock(getLoadFailedText())
      : hasProgress ? clanWarProgress
      : !isChoiceReady ? mkTextBlock(loc(clanWarCampaign.get() == null ? "clanWar/waitNextWar" : "clanWar/startsSoon"))
      : canJoinClanWar.get() ? chooseCampaign
      : mkTextBlock(loc("clanWar/leaderNotSelectCampaign"))
  }
}
