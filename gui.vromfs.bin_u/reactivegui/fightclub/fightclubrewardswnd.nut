from "%globalsDarg/darg_library.nut" import *
from "math" import pow
from "dagor.localize" import doesLocTextExist
from "dagor.workcycle" import setInterval, clearTimer
from "%sqstd/string.nut" import utf8ToUpper
from "%sqstd/math.nut" import getRomanNumeral
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%appGlobals/pServer/pServerApi.nut" import buy_fight_club_membership, fightClubMembershipInProgress
from "%appGlobals/pServer/campaign.nut" import campProfile
import "%appGlobals/pServer/servProfile.nut" as servProfile
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%appGlobals/userstats/serverTime.nut" import serverTime
from "%appGlobals/userstats/serverTimeDay.nut" import getDay
from "%rGui/components/currencyComp.nut" import mkCurrencyComp
from "%rGui/components/gradTexts.nut" import mkGradRank
from "%rGui/components/modalWindows.nut" import addModalWindowWithHeader
from "%rGui/components/msgBox.nut" import msgBoxText
from "%rGui/components/spinner.nut" import mkSpinnerHideBlock, spinner
from "%rGui/components/timerBlock.nut" import mkTimerBlock
from "%rGui/components/textButton.nut" import textButtonPricePurchase
from "%rGui/fightClub/fcChoiceTabs.nut" import fcChoiceTabs, separatorLine
from "%rGui/fightClub/fightClubState.nut" import fcTimerEnd, fcTimerLabel, isCurFcPurchased, curFcSeasonIdx,
  allFightClubs, curFcId, curFcCfg, fightClubSeason, displayedFcRatingLbMul
from "%rGui/style/gradients.nut" import simpleVerGrad
from "%rGui/style/listConst.nut" import selLineSize
from "%rGui/style/stdColors.nut" import selectColor, userlogTextColor, highlightTextColor
from "%rGui/shop/msgBoxPurchase.nut" import openMsgBoxPurchase
from "%rGui/shop/bqPurchaseInfo.nut" import mkBqPurchaseInfo, PURCH_SRC_FIGHT_CLUB, PURCH_TYPE_FIGHT_CLUB_MEMBERSHIP
from "%rGui/leaderboard/lbStyle.nut" import prizeIconCtors, countRewardsGap
from "%rGui/leaderboard/lbRewardsState.nut" import lbRewards
from "%rGui/leaderboard/lbState.nut" import isReady, lbMyPlace, lbTotalPlaces, isRefreshLbEnabled, curLbCfg
from "%rGui/leaderboard/lbRequestPoints.nut" import reqPoints, requestPlayerForPlacePoints, isRequestInProgress, getPlacePoints
from "%rGui/rewards/rewardViewInfo.nut" import getRewardsViewInfo, sortRewardsViewInfo
from "%rGui/rewards/rewardStyles.nut" import REWARD_STYLE_VERY_TINY
from "%rGui/quests/rewardsComps.nut" import mkRewardsPreview


const commonColor = 0x80000000
const REFRESH_PERIOD = 60.0
const MAX_REWARDS_SLOTS_COUNT = 3
const prizeIconSize = evenPx(100)
const ratingBlockSize = hdpxi(44)
const textStyle = fontTinyAccentedShaded
const extraTextSpace = textStyle.fontSize * 0.25
const starSize = hdpxi(24)
const campIconSize = hdpxi(40)
const defaultSpace = hdpx(16)
const bigSpace = defaultSpace * 3
const textBlockPadding = [defaultSpace * 2, 0]

const baseRewardStyle = REWARD_STYLE_VERY_TINY
let lbRewardsGap = countRewardsGap(baseRewardStyle)
let rewardStyle = { ...baseRewardStyle, boxGap = lbRewardsGap }

let fcLbRewards = Computed(function() {
  let { lbTable = null, statMode = null } = allFightClubs.get()?[curFcId.get()]
  return lbRewards.get()?[statMode].filter(@(v) v.table == lbTable) ?? []
})
let rewardsLen = Computed(@() fcLbRewards.get().len())

let ratingIcon = {
  size = ratingBlockSize
  rendObj = ROBJ_IMAGE
  keepAspect = true
  image = Picture($"ui/gameuiskin#lb_rating_icon.svg:{ratingBlockSize}:P")
}

let starIcon = {
  size = starSize
  rendObj = ROBJ_VECTOR_CANVAS
  commands = const [
    [VECTOR_INNER_LINE],
    [VECTOR_POLY, 50, 2, 62, 39, 100, 39, 69, 61, 81, 98,
      50, 75, 19, 98, 31, 61, 0, 39, 38, 39]
  ]
}

let campaignImage = @() {
  watch = curFcCfg
  size = campIconSize
  rendObj = ROBJ_IMAGE
  image = Picture($"{getCampaignPresentation(curFcCfg.get()?.campaign).icon}:{campIconSize}:P")
  keepAspect = true
}

function mkRewardBlock(rewards, sConfigs) {
  let rewardsViewInfo = []
  foreach (id, count in rewards)
    rewardsViewInfo.extend(getRewardsViewInfo(sConfigs?.userstatRewards[id], count))
  return {
    size = FLEX_H
    flow = FLOW_VERTICAL
    halign = ALIGN_CENTER
    gap = lbRewardsGap
    children = mkRewardsPreview(rewardsViewInfo.sort(sortRewardsViewInfo), false, MAX_REWARDS_SLOTS_COUNT, rewardStyle)
  }
}

let mkText = @(text) {
  rendObj = ROBJ_TEXT
  text
  ...textStyle
}

function mkRatingValue(category, value, mul) {
  let notAvailableText = category.dataType.getNotAvailableText(value)
  return notAvailableText != null ? mkText(notAvailableText)
    : [
        ratingIcon
        mkText(category.dataType.getText(value * mul))
      ]
}

function mkRewardRatingToReach(idx) {
  let place = Computed(function() {
    let rewards = fcLbRewards.get()
    let totalPlaces = lbTotalPlaces.get()
    let { rType = null, progress = -1 } = rewards?[idx]
    let place = progress == -1 || (progress >= 100 && rType == "tillPercent") ? 0
      : rType == "tillPlaces" ? progress
      : rType == "tillPercent" && totalPlaces > 0
        ? max(1, totalPlaces * progress.tointeger() / 100)
      : 0
    return place
  })
  let placeToRequest = Computed(@() lbTotalPlaces.get() > -1 && place.get() > 0 ? place.get() : null)
  let tryRequestPoints = @(v) v == null ? null : requestPlayerForPlacePoints(v)
  let tryRequestPointsNoArg = @() tryRequestPoints(placeToRequest.get())

  return function() {
    let category = curLbCfg.get()?.sortBy
    let pointsData = curLbCfg.get() == null ? null : getPlacePoints(reqPoints.get(), place.get(), curLbCfg.get())
    let isWaitingData = lbTotalPlaces.get() < 0 || isRequestInProgress.get()?[place.get()]
    return {
      watch = [place, reqPoints, isRequestInProgress, curLbCfg, displayedFcRatingLbMul, lbTotalPlaces]
      key = tryRequestPoints
      size = [SIZE_TO_CONTENT, ratingBlockSize]
      flow = FLOW_HORIZONTAL
      valign = ALIGN_BOTTOM
      halign = ALIGN_CENTER
      gap = defaultSpace
      function onAttach() {
        placeToRequest.subscribe(tryRequestPoints)
        tryRequestPointsNoArg()
        setInterval(REFRESH_PERIOD, tryRequestPointsNoArg)
      }
      onDetach = @() clearTimer(tryRequestPointsNoArg)
      children = place.get() == 0 || category == null ? null
        : isWaitingData ? spinner
        : pointsData == null ? null
        : mkRatingValue(category, category.getValue(pointsData.rowData), displayedFcRatingLbMul.get())
    }
  }
}

let enableRefreshLbCb = @(v) v ? isRefreshLbEnabled.set(true) : null

let fightClubRewardsWnd = {
  size = FLEX
  padding = [0, saBorders[0]]
  flow = FLOW_VERTICAL
  children = [
    {
      size = FLEX_H
      children = [
        mkTimerBlock(fcTimerEnd, {}, {}, fcTimerLabel)
        fcChoiceTabs()
      ]
    }
    separatorLine
    {
      size = FLEX
      flow = FLOW_VERTICAL
      function onAttach() {
        enableRefreshLbCb(isCurFcPurchased.get())
        isCurFcPurchased.subscribe(enableRefreshLbCb)
      }
      function onDetach() {
        isRefreshLbEnabled.set(false)
        isCurFcPurchased.unsubscribe(enableRefreshLbCb)
      }
      children = [
        @() {
          watch = rewardsLen
          size = FLEX
          gap = selLineSize
          flow = FLOW_HORIZONTAL
          children = array(rewardsLen.get()).map(function(_, i) {
            let revIdx = rewardsLen.get() - i - 1
            let isReached = Computed(@() isReady(fcLbRewards.get()[revIdx], lbMyPlace.get(), lbTotalPlaces.get()) ?? -1)
            return {
              size = FLEX
              children = [
                @() {
                  watch = isReached
                  size = FLEX
                  rendObj = ROBJ_IMAGE
                  image = simpleVerGrad
                  color = isReached.get() ? selectColor : commonColor
                }
                {
                  size = FLEX
                  padding = defaultSpace
                  gap = bigSpace
                  flow = FLOW_VERTICAL
                  halign = ALIGN_CENTER
                  children = [
                    {
                      size = FLEX_H
                      gap = defaultSpace - extraTextSpace
                      flow = FLOW_VERTICAL
                      halign = ALIGN_CENTER
                      children = [
                        @() {
                          watch = curFcCfg
                          size = prizeIconSize
                          ...prizeIconCtors?[revIdx](curFcCfg.get()?.campaign, prizeIconSize)
                        }
                        function() {
                          let { rType, progress } = fcLbRewards.get()[revIdx]
                          return {
                            watch = fcLbRewards
                            size = FLEX_H
                            halign = ALIGN_CENTER
                            ...mkText(progress == -1 || (progress >= 100 && rType == "tillPercent")
                              ? loc("lb/condition/any")
                              : loc("lb/condition/topN/short", { value = rType == "tillPercent" ? $"{progress}%" : progress }))
                          }
                        }
                      ]
                    }
                    {
                      flow = FLOW_VERTICAL
                      halign = ALIGN_CENTER
                      gap = defaultSpace
                      children = [
                        @() {
                          watch = isCurFcPurchased
                          children = isCurFcPurchased.get() ? mkRewardRatingToReach(revIdx) : null
                        }
                        @() {
                          watch = [serverConfigs, fcLbRewards]
                          children = mkRewardBlock(fcLbRewards.get()[revIdx].rewards, serverConfigs.get())
                        }
                      ]
                    }
                  ]
                }
              ]
            }
          })
        }
        {
          size = FLEX_H
          flow = FLOW_HORIZONTAL
          valign = ALIGN_BOTTOM
          padding = textBlockPadding
          children = [
            {
              size = FLEX_H
              flow = FLOW_VERTICAL
              gap = bigSpace
              hplace = ALIGN_LEFT
              children = [
                function() {
                  let { ranks = [] } = allFightClubs.get()?[curFcId.get()]
                  if (ranks?[curFcSeasonIdx.get()] == null)
                    return { watch = [allFightClubs, curFcId, curFcSeasonIdx] }

                  return {
                    watch = [allFightClubs, curFcId, curFcSeasonIdx]
                    flow = FLOW_HORIZONTAL
                    valign = ALIGN_CENTER
                    gap = defaultSpace
                    children = [
                      mkText(loc("fc/battlesByVehicleRank"))
                      mkGradRank(ranks[curFcSeasonIdx.get()])
                      campaignImage
                    ]
                  }
                }
                function() {
                  let { rating = null, ratingBest = null } = campProfile.get()?.fightClubs[curFcId.get()]
                  if (rating == null || ratingBest == null)
                    return { watch = [curFcId, campProfile] }

                  return {
                    watch = [curFcId, campProfile, isCurFcPurchased]
                    flow = FLOW_VERTICAL
                    children = [
                      !isCurFcPurchased.get() ? null
                        : {
                            flow = FLOW_HORIZONTAL
                            valign = ALIGN_CENTER
                            gap = defaultSpace
                            children = [
                              mkText(loc("lb/current_rating"))
                              starIcon
                              mkText(roundForUi(rating))
                            ]
                          }
                      {
                        flow = FLOW_HORIZONTAL
                        valign = ALIGN_BOTTOM
                        gap = defaultSpace
                        children = [
                          mkText(loc("lb/max_rating"))
                          ratingIcon
                          mkText(roundForUi(ratingBest))
                        ]
                      }
                    ].filter(@(v) v != null)
                  }
                }
              ]
            }
            function() {
              let { membershipFee = null, ranks = [] } = allFightClubs.get()?[curFcId.get()]
              let { price = null, currencyId = null } = membershipFee
              if (price == null || ranks?[curFcSeasonIdx.get()] == null || isCurFcPurchased.get()
                  || !fightClubSeason.get()?.isActive)
                return { watch = [allFightClubs, curFcId, curFcSeasonIdx, isCurFcPurchased, fightClubSeason] }

              return {
                watch = [allFightClubs, curFcId, curFcSeasonIdx, isCurFcPurchased, fightClubSeason]
                size = FLEX_H
                halign = ALIGN_RIGHT
                children = mkSpinnerHideBlock(fightClubMembershipInProgress,
                  textButtonPricePurchase(utf8ToUpper(loc("fc/club/join")),
                    {
                      flow = FLOW_HORIZONTAL
                      valign = ALIGN_CENTER
                      gap = defaultSpace
                      children = [
                        mkCurrencyComp(price, currencyId)
                        campaignImage
                      ]
                    },
                    function() {
                      let fcId = curFcId.get()
                      let fcSeasonIdx = curFcSeasonIdx.get()
                      let mRank = ranks[fcSeasonIdx]
                      let { campaign = null } = curFcCfg.get()
                      let { allUnits = {} } = serverConfigs.get()
                      let hasUnitOfRank = null != servProfile.get()?.units.findindex(
                        @(_, name) allUnits?[name].campaign == campaign && allUnits?[name].mRank == mRank)
                      let question = loc("shop/needMoneyQuestion",
                        { item = colorize(userlogTextColor, loc("fightClub/membership")) })
                      openMsgBoxPurchase({
                        text = hasUnitOfRank ? question
                          : msgBoxText("\n\n".concat(loc("fc/msg/noUnitsOfRank", { rank = "<rank/>" }), question),
                              {
                                size = FLEX_H
                                embed = {
                                  rank = {
                                    size = [calc_str_box(getRomanNumeral(mRank), fontWtMedium)[0],
                                      get_font_metrics(fontWtMedium.font, fontWtMedium.fontSize).ascent]
                                    children = mkGradRank(mRank)
                                  }
                                }
                              }),
                        price = { price, currencyId }
                        purchase = @() buy_fight_club_membership(fcId, fcSeasonIdx, currencyId, price)
                        bqInfo = mkBqPurchaseInfo(PURCH_SRC_FIGHT_CLUB, PURCH_TYPE_FIGHT_CLUB_MEMBERSHIP,
                          $"{fcId}_{fcSeasonIdx}")
                      })
                    }))
              }
            }
          ]
        }
      ]
    }
  ]
}

function mkInfoText() {
  let todayMul = Computed(function() {
    let { start = null } = fightClubSeason.get()
    if (start == null)
      return 0
    let day = max(0, getDay(serverTime.get(), start))
    return pow(curFcCfg.get()?.dailyRatingMul ?? 1, day)
  })
  let addText = Computed(function() {
    let addKey = $"msg/fightClubInfo/additional/{curFcCfg.get()?.campaign}"
    return doesLocTextExist(addKey) ? loc(addKey) : ""
  })
  return function() {
    let { increaseOnlyBeforeRating = 0, dailyRatingMul = 1, seasonRatingMul = 0 } = curFcCfg.get()
    let bonus = roundForUi((dailyRatingMul - 1) * 100)
    return {
      watch = [curFcCfg, todayMul]
      size = FLEX_H
      padding = bigSpace
      children = msgBoxText(
        "\n\n".join(
          [
            loc("msg/fightClubInfo",
              {
                increaseOnlyBeforeRating = colorize(userlogTextColor, roundForUi(increaseOnlyBeforeRating * todayMul.get()))
                dailyRatingBonusAdd = colorize(userlogTextColor, $"+{bonus}%")
                dailyRatingBonusMul = colorize(userlogTextColor, $"{bonus}%")
              }),
            seasonRatingMul <= 0 ? ""
              : loc("msg/fightClubInfo/seasonRating",
                  { seasonRatingMul = colorize(userlogTextColor, $"{roundForUi(seasonRatingMul * 100)}%") }),
            loc("lb/seasonRewards/desc"),
            addText.get() == "" ? "" : colorize(highlightTextColor, addText.get())
          ],
          true)
        { size = FLEX_H })
    }
  }
}

let openFcInfo = @() addModalWindowWithHeader("fcInfo", loc("fightClub"),
  {
    size = const [hdpx(1500), SIZE_TO_CONTENT]
    children = mkInfoText()
  })

return {
  fightClubRewardsWnd
  openFcInfo
}