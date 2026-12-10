from "%globalsDarg/darg_library.nut" import *
from "console" import register_command
from "%appGlobals/config/clanLeaguePresentation.nut" import leaguesOrder
from "%rGui/navState.nut" import setSceneBg
from "%rGui/components/gradientDefComps.nut" import headerGradientBg, headerMargin, doubleSideGradient
from "%rGui/components/backButton.nut" import backButton
from "%rGui/components/timerBlock.nut" import mkTimerBlock
from "%rGui/clans/components/clanLeagueImage.nut" import mkLeagueImage
from "%rGui/clans/clanWarState.nut" import openedLeagueRewardsCampaign, LEAGUE_REWARD_SCENE_ID, isLeagueRewardsOpen,
  curClanWarCfg, clanWarTimerEndTime, leagueLootboxBg, leagueRewardsTabId
from "%rGui/options/mkOptionsScene.nut" import mkOptionsScene, topAreaSize
from "%rGui/rewards/components/lootboxView.nut" import mkLootboxImage
from "%rGui/shop/lootboxPreviewState.nut" import openLootboxPreview


const mainBoxSize = hdpx(300)
const subBoxSize = hdpx(200)

let getPlaceTitle = @(minPlace, maxPlace)
  minPlace == maxPlace ? loc("clanLeagues/placeTrophy", { place = minPlace })
    : loc("clanLeagues/placesRangeTrophy", { minPlace, maxPlace })


function mkRewardBox(reward, idx) {
  let { id = "", count = 1 } = reward
  let boxSize = idx == 0 ? mainBoxSize : subBoxSize

  return {
    size = boxSize
    behavior = Behaviors.Button
    onClick = @() openLootboxPreview(id, leagueLootboxBg.get())
    children = [
      mkLootboxImage(id, boxSize)
      {
        rendObj = ROBJ_TEXT
        text = loc("ui/count", {count})
        hplace = ALIGN_RIGHT
        vplace = ALIGN_BOTTOM
        ...fontBigShaded
      }
    ]
  }
}

function mkPlaceRewardColumn(placeCfg) {
  let { minPlace, maxPlace, rewards = [] } = placeCfg

  return {
    size = FLEX
    flow = FLOW_VERTICAL
    halign = ALIGN_CENTER
    valign = ALIGN_TOP
    children = [
      {
        rendObj = ROBJ_TEXT
        text = getPlaceTitle(minPlace, maxPlace)
        ...fontMediumShaded
      }
      {
        flow = FLOW_VERTICAL
        halign = ALIGN_CENTER
        children = rewards.map(mkRewardBox)
      }
    ]
  }
}

let mkTabContent = @(idx, titleLocId) {
  size = FLEX
  flow = FLOW_VERTICAL
  gap = hdpx(20)
  padding = const [0, hdpx(20)]
  halign = ALIGN_CENTER
  children = [
    {
      ...doubleSideGradient
      hplace = ALIGN_CENTER
      children = {
        rendObj = ROBJ_TEXT
        text = loc(titleLocId)
        ...fontBigShaded
      }
    }
    @() {
      watch = curClanWarCfg
      size = FLEX
      maxWidth = hdpx(1200)
      flow = FLOW_HORIZONTAL
      halign = ALIGN_CENTER
      valign = ALIGN_CENTER
      gap = { size = FLEX }
      children = (clone (curClanWarCfg.get()?.rewards?[idx] ?? []))
        .reverse()
        .map(mkPlaceRewardColumn)
    }
  ]
}


let tabs = leaguesOrder.map(@(l, idx) {
  id = l.name
  tabContent = @() {
    watch = openedLeagueRewardsCampaign
    hplace = ALIGN_LEFT
    vplace = ALIGN_CENTER
    transform = { scale = 0.7 }
    children = openedLeagueRewardsCampaign.get() == null ? null
      : mkLeagueImage(l.name, openedLeagueRewardsCampaign.get())
  }
  isFullWidth = true
  contentCtor = @() mkTabContent(idx, l.titleLoc)
})

let closeClanLeagueRewards = @() openedLeagueRewardsCampaign.set(null)

let header = {
  size = FLEX_H
  padding = [0, 0, headerMargin, 0]
  flow = FLOW_VERTICAL
  children = [
    headerGradientBg([
      backButton(closeClanLeagueRewards)
      {
        rendObj = ROBJ_TEXT
        text = loc("clanLeagues/trophies")
      }.__update(fontBig)
    ])
    mkTimerBlock(clanWarTimerEndTime)
  ]
}

mkOptionsScene(
  LEAGUE_REWARD_SCENE_ID,
  tabs,
  isLeagueRewardsOpen,
  leagueRewardsTabId,
  header,
  { size = [hdpx(170), sh(100) - topAreaSize], pos = [0, hdpx(50)] },
  null,
  closeClanLeagueRewards)


setSceneBg(LEAGUE_REWARD_SCENE_ID, leagueLootboxBg.get())
leagueLootboxBg.subscribe(@(v) setSceneBg(LEAGUE_REWARD_SCENE_ID, v))

register_command(@() openedLeagueRewardsCampaign.set("tanks"), "debug.leagueRewardsTanks")
register_command(@() openedLeagueRewardsCampaign.set("ships"), "debug.leagueRewardsShips")
register_command(@() openedLeagueRewardsCampaign.set("air"), "debug.leagueRewardsAir")
