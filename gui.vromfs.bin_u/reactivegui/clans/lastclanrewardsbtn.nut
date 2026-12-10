from "%globalsDarg/darg_library.nut" import *
from "%sqstd/string.nut" import utf8ToUpper
from "%appGlobals/config/clanLeaguePresentation.nut" import leagues
from "%rGui/clans/clanQuestsState.nut" import clanProgress, hasClanProgressReward, startClanProgressRefresh,
  stopClanProgressRefresh
from "%rGui/clans/clanWarState.nut" import hasLastClanWarReward, lastClanWarReward, receiveClanReward,
  isLastClanWarRewardLoading, startLastClanWarRewardRefresh, stopLastClanWarRewardRefresh
from "%rGui/clans/components/clanComps.nut" import mkClanWarTextBlock, getLoadFailedText
from "%rGui/clans/components/clanLeagueImage.nut" import mkLeagueImage
from "%rGui/clans/components/clanProgressBlock.nut" import mkClanProgressBar
from "%rGui/clans/currentClanState.nut" import NO_CLAN_ID, currentClanId
from "%rGui/components/modalWindows.nut" import addModalWindowWithHeader, removeModalWindow
from "%rGui/components/spinner.nut" import mkSpinner
from "%rGui/components/textButton.nut" import textButtonCommon, textButtonBattle, textButtonUnseenMargin
from "%rGui/components/unseenMark.nut" import mkPriorityUnseenMarkWatch


const WND_UID = "lastClanRewardsWnd"
const loadFailedTextSize = [hdpx(400), SIZE_TO_CONTENT]
let needShowLastClanRewardsBtn = Computed(@() currentClanId.get() == NO_CLAN_ID
  && ((clanProgress.get()?.hasReward ?? false) || hasLastClanWarReward.get()))
let hasLastClanRewardsUnseen = Computed(@() hasClanProgressReward.get() || hasLastClanWarReward.get())
let hasLastClanProgress = Computed(@() (clanProgress.get()?.clanId ?? NO_CLAN_ID) != NO_CLAN_ID)
let hasLastClanRewardsContent = keepref(Computed(@() hasLastClanWarReward.get() || hasLastClanProgress.get()))

function lastClanWarRewardContent() {
  let reward = lastClanWarReward.get()
  let leagueLocId = leagues?[reward?.league].locId
  return {
    watch = [hasLastClanWarReward, lastClanWarReward, isLastClanWarRewardLoading]
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    gap = hdpx(40)
    children = !hasLastClanWarReward.get() ? null
      : [
          isLastClanWarRewardLoading.get() ? mkSpinner(hdpx(100))
            : reward?.league != null ? mkLeagueImage(reward.league, reward.campaign, reward.place)
            : mkClanWarTextBlock(getLoadFailedText(), { size = loadFailedTextSize })
          leagueLocId == null ? null : { rendObj = ROBJ_TEXT, text = loc(leagueLocId), ...fontMediumShaded }
          textButtonBattle(utf8ToUpper(loc("shop/vip/get_rewards")), receiveClanReward)
        ]
  }
}

function openLastClanRewardsWnd() {
  let progressBar = mkClanProgressBar(false)
  addModalWindowWithHeader(WND_UID,
    loc("clan/lastClanRewards"),
    {
      key = startLastClanWarRewardRefresh
      onAttach = @() startLastClanWarRewardRefresh(WND_UID)
      onDetach = @() stopLastClanWarRewardRefresh(WND_UID)
      padding = hdpx(40)
      flow = FLOW_VERTICAL
      halign = ALIGN_CENTER
      gap = hdpx(40)
      children = [
        lastClanWarRewardContent
        @() {
          watch = hasLastClanProgress
          children = hasLastClanProgress.get() ? progressBar : null
        }
      ]
    })
}

currentClanId.subscribe(@(id) id == NO_CLAN_ID ? null : removeModalWindow(WND_UID))
hasLastClanRewardsContent.subscribe(@(has) has ? null : removeModalWindow(WND_UID))

let unseenMark = mkPriorityUnseenMarkWatch(hasLastClanRewardsUnseen,
  { hplace = ALIGN_RIGHT, vplace = ALIGN_TOP, margin = textButtonUnseenMargin })

let lastClanRewardsBtn = @() {
  watch = needShowLastClanRewardsBtn
  onAttach = startClanProgressRefresh
  onDetach = stopClanProgressRefresh
  children = !needShowLastClanRewardsBtn.get() ? null
    : [
        textButtonCommon(utf8ToUpper(loc("clan/lastClanRewards")), openLastClanRewardsWnd)
        unseenMark
      ]
}

return { lastClanRewardsBtn }
