from "%globalsDarg/darg_library.nut" import *
from "%sqstd/underscore.nut" import arrayByRows
from "%appGlobals/config/eventSeasonPresentation.nut" import getEventPresentation
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%appGlobals/rewardType.nut" import G_PRIZE_TICKET
from "%rGui/components/modalWindows.nut" import addModalWindowWithHeader
from "%rGui/components/msgBox.nut" import msgBoxText
from "%rGui/components/timerBlock.nut" import mkTimer
from "%rGui/rewards/rewardPlateComp.nut" import mkRewardPlate, mkRewardReceivedMark
from "%rGui/rewards/rewardStyles.nut" import REWARD_STYLE_SMALL, rewardTicketDefaultSlots
from "%rGui/rewards/rewardViewInfo.nut" import getUnlockRewardsViewInfo
from "%rGui/seasonScene/yearlyAchievementsState.nut" import yearProgressUnlock, seasonProgressUnlocks,
  yearSeasonIdx, yearTable
from "%rGui/style/gradients.nut" import simpleVerGrad, gradTranspDoubleSideX, gradDoubleTexOffset
from "%rGui/unlocks/unlocks.nut" import unlockProgress
from "%rGui/unlocks/userstat.nut" import userstatStatsTables


const cardsPerRow = 6
const cardGap = hdpx(14)
const cardWidth = hdpxi(276)
const cardHeight = hdpxi(139)
const cardTopHeight = hdpxi(7)
const cardBorder = hdpx(2)
const bannerSize = [hdpxi(184), hdpxi(84)]
const barHeight = hdpx(26)
const pointsIconSize = hdpxi(66)
const seasonProgressIconSize = hdpxi(22)
const progressColor = 0xFF5AA0E9
const cardColor = 0xD0393939
let ticketStyle = { ...REWARD_STYLE_SMALL, needShowPreview = false }

let mkLabel = @(text, style) {
  rendObj = ROBJ_TEXT
  text
  ...style
}

let pointsIcon = @() {
  size = pointsIconSize
  vplace = ALIGN_CENTER
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#yearly_achievements_progress_icon_star.avif:{pointsIconSize}:{pointsIconSize}:P")
  keepAspect = true
}

function mkProgressFill(current, required) {
  let ratio = clamp(current.tofloat() / max(1, required), 0.0, 1.0)
  return {
    size = FLEX
    rendObj = ROBJ_SOLID
    color = 0x70000000
    children = ratio <= 0 ? null : {
      size = [pw(ratio * 100), FLEX]
      rendObj = ROBJ_SOLID
      color = progressColor
      children = {
        size = FLEX
        rendObj = ROBJ_IMAGE
        image = simpleVerGrad
        color = 0x50FFFFFF
      }
    }
  }
}

function yearProgressBar() {
  let year = yearProgressUnlock.get()
  let current = unlockProgress.get()?[year?.id].current ?? 0
  let stages = year?.unlock.stages ?? []
  let required = max(1, stages?[stages.len() - 1].progress ?? 0)
  return {
    watch = [yearProgressUnlock, unlockProgress]
    size = const [FLEX, barHeight]
    children = [
      {
        size = FLEX
        padding = const [0, 0, 0, pointsIconSize / 2]
        children = [
          mkProgressFill(current, required)
          {
            size = FLEX
            halign = ALIGN_CENTER
            valign = ALIGN_CENTER
            children = mkLabel($"{current}/{required}", fontTinyAccentedShaded)
          }
        ]
      }
      pointsIcon
    ]
  }
}

function mkRewardBlock() {
  let yearRewardTicketId = Computed(function() {
    let stages = yearProgressUnlock.get()?.unlock.stages ?? []
    let rewards = getUnlockRewardsViewInfo(stages?[stages.len() - 1], serverConfigs.get())
    return rewards.findvalue(@(r) r.rType == G_PRIZE_TICKET)?.id
  })
  let yearRewardTicket = Computed(@() serverConfigs.get()?.prizeTicketsCfg[yearRewardTicketId.get()])
  return {
    size = SIZE_TO_CONTENT
    rendObj = ROBJ_SOLID
    color = 0x70000000
    flow = FLOW_VERTICAL
    halign = ALIGN_CENTER
    gap = hdpx(8)
    padding = hdpx(12)
    children = [
      @() mkLabel($"{loc("mainmenu/yearlyAchievements/reward")}{colon}", fontSmallShaded)
      function() {
        let id = yearRewardTicketId.get()
        let ticket = yearRewardTicket.get()
        return {
          watch = [yearRewardTicketId, yearRewardTicket]
          children = ticket == null ? null
            : mkRewardPlate({
                rType = G_PRIZE_TICKET
                id
                slots = rewardTicketDefaultSlots
              }, ticketStyle)
        }
      }
    ]
  }
}

function yearProgressTimer() {
  let yearProgressTimerEnd = Computed(@() userstatStatsTables.get()?.stats[yearTable.get()]["$endsAt"] ?? 0)
  return {
    size = SIZE_TO_CONTENT
    children = mkTimer(yearProgressTimerEnd, const { size = SIZE_TO_CONTENT }, fontTinyAccentedShaded)
  }
}

function mkYearProgress() {
  return {
    size = const [FLEX, hdpx(180)]
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    children = [
      {
        size = FLEX
        flow = FLOW_VERTICAL
        valign = ALIGN_CENTER
        gap = hdpx(8)
        children = [
          function() {
            let lastIdx = yearProgressUnlock.get()?.unlock.activity.end_index ?? 0
            let yearIdx = max(1, yearSeasonIdx.get())
            let count = max(0, lastIdx - yearIdx + 1)
            return {
              watch = [yearProgressUnlock, yearSeasonIdx]
              flow = FLOW_HORIZONTAL
              valign = ALIGN_CENTER
              margin = const [0, 0, 0, pointsIconSize + hdpx(8)]
              gap = hdpx(14)
              children = count > 1
                ? mkLabel(loc("mainmenu/yearlyAchievements/progressResetSeasons", { count }), fontTinyAccentedShaded)
                : [
                    mkLabel(loc("mainmenu/yearlyAchievements/progressReset"), fontTinyAccentedShaded)
                    yearProgressTimer
                  ]
            }
          }
          yearProgressBar
        ]
      }
      mkRewardBlock
    ]
  }
}

let mkUnknownSeason = @(timer) {
  size = FLEX
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#yearly_achievements_season_locked.svg:{cardWidth}:{cardHeight}")
  children = timer == null ? null
    : {
        hplace = ALIGN_CENTER
        vplace = ALIGN_BOTTOM
        margin = const [0, 0, hdpx(7), 0]
        children = timer
      }
}

function mkSeasonProgress(season) {
  let { id, stages, required } = season
  if (stages.len() == 0)
    return null
  let receivedMark = mkRewardReceivedMark(const { boxSize = seasonProgressIconSize })
  receivedMark.children.pos = const [0, 0]
  let stageIcon = Picture($"ui/gameuiskin#yearly_achievements_progress_icon.avif:{seasonProgressIconSize}:{seasonProgressIconSize}:P")
  return function() {
    let current = unlockProgress.get()?[id].current ?? 0
    return {
      watch = unlockProgress
      size = const [FLEX, seasonProgressIconSize]
      children = [
        mkProgressFill(current, required)
        ...stages.map(@(points) {
          size = [pw(100.0 * points / required), FLEX]
          halign = ALIGN_RIGHT
          valign = ALIGN_CENTER
          children = {
            size = seasonProgressIconSize
            rendObj = ROBJ_IMAGE
            image = stageIcon
            children = current >= points ? receivedMark : null
          }
        })
      ]
    }
  }
}

function mkOpenedSeason(season) {
  let { image, color, imageOffset } = getEventPresentation($"season_{season.idx}")
  return {
    size = FLEX
    flow = FLOW_VERTICAL
    halign = ALIGN_CENTER
    children = [
      {
        size = FLEX
        halign = ALIGN_CENTER
        valign = ALIGN_CENTER
        children = [
          {
            size = const [FLEX, ph(65)]
            rendObj = ROBJ_9RECT
            image = gradTranspDoubleSideX
            texOffs = [0, gradDoubleTexOffset]
            screenOffs = const [0, hdpx(50)]
            color
          }
          {
            size = bannerSize
            rendObj = ROBJ_IMAGE
            image = Picture($"{image}:{bannerSize[0]}:{bannerSize[1]}:P")
            fallbackImage = Picture("ui/gameuiskin#placeholder.svg")
            keepAspect = true
            pos = imageOffset.map(@(offset, i) offset * bannerSize[i])
          }
        ]
      }
      mkLabel(loc("events/seasonNumber", { number = season.idx }), fontTinyAccentedShaded)
      mkSeasonProgress(season)
    ]
  }
}

let mkSeasonCard = @(season, timer) {
  key = season.idx
  size = const [cardWidth, cardHeight]
  children = !season.isOpened ? mkUnknownSeason(timer) : {
    size = const [FLEX, cardHeight - cardTopHeight]
    vplace = ALIGN_BOTTOM
    rendObj = ROBJ_BOX
    fillColor = cardColor
    borderColor = 0xFF929292
    borderWidth = cardBorder
    padding = cardBorder
    clipChildren = true
    children = mkOpenedSeason(season)
  }
}

function nextSeasonTimer() {
  let nextSeasonStart = Computed(@() userstatStatsTables.get()?.inactiveTables[yearTable.get()]["$startsAt"]
    ?? userstatStatsTables.get()?.stats[yearTable.get()]["$endsAt"] ?? 0)
  return {
    size = SIZE_TO_CONTENT
    children = mkTimer(nextSeasonStart, const { size = SIZE_TO_CONTENT }, fontTinyAccentedShaded)
  }
}

function mkSeasonGrid() {
  let yearIdx = yearSeasonIdx.get()
  let unlocks = seasonProgressUnlocks.get()
  let firstSeasonIdx = yearProgressUnlock.get()?.unlock.meta.first_season_idx
  let cards = []
  if (firstSeasonIdx != null) {
    foreach (seasonIdx, season in unlocks) {
      let stages = (season.unlock.stages ?? []).map(@(stage) stage.progress)
      cards.append({
        idx = firstSeasonIdx.tointeger() + seasonIdx - 1
        isOpened = seasonIdx <= yearIdx
        stages
        required = max(1, stages?[stages.len() - 1] ?? 0)
        id = season.id
      })
    }
    cards.sort(@(a, b) a.idx <=> b.idx)
  }
  let nextIdx = cards.findvalue(@(s) !s.isOpened)?.idx
  return {
    watch = [seasonProgressUnlocks, yearProgressUnlock, yearSeasonIdx]
    size = FLEX_H
    flow = FLOW_VERTICAL
    gap = hdpx(60)
    children = arrayByRows(cards, cardsPerRow).map(@(row) {
      size = const [FLEX, cardHeight]
      flow = FLOW_HORIZONTAL
      halign = ALIGN_CENTER
      gap = cardGap
      children = row.map(@(s) mkSeasonCard(s, nextIdx == s.idx ? nextSeasonTimer : null))
    })
  }
}

let yearlyAchievementsWnd = {
  size = FLEX
  padding = [hdpx(20), saBorders[0], saBorders[1], saBorders[0]]
  flow = FLOW_VERTICAL
  gap = hdpx(28)
  children = [
    mkYearProgress()
    mkSeasonGrid
  ]
}

let openYearlyAchievementsInfo = @() addModalWindowWithHeader("yearlyAchievementsInfo",
  loc("mainmenu/yearlyAchievements"),
  {
    size = const [hdpx(1100), SIZE_TO_CONTENT]
    padding = hdpx(40)
    children = msgBoxText(loc("mainmenu/yearlyAchievements/info"),
      { size = FLEX_H })
  })

return {
  yearlyAchievementsWnd
  openYearlyAchievementsInfo
}
