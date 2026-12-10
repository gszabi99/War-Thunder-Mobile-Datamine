from "%globalScripts/gameTypeConsts.nut" import *
from "%globalsDarg/darg_library.nut" import *
from "dagor.localize" import doesLocTextExist
from "sound_wt" import startSound, stopSound
from "%sqstd/math.nut" import roundToDigits
from "%appGlobals/config/campaignPresentation.nut" import campaignPresentations, getCampaignPresentation
from "%appGlobals/itemsState.nut" import orderByItems
from "%rGui/components/currencyComp.nut" import mkCurrencyImage
from "%rGui/components/playerPlaceIcon.nut" import playerPlaceIconSize, mkPlaceIcon
import "%rGui/debriefing/mkAnimatedCountText.nut" as mkAnimatedCountText
import "%rGui/debriefing/mkPlayersByTeam.nut" as mkPlayersByTeam
from "%rGui/style/gradients.nut" import gradRadial
from "%rGui/style/stdColors.nut" import textColor, goodTextColor2, badTextColor2
from "%rGui/textFormatByLang.nut" import decimalFormat


const statIncreaseAnimTimeMsec = 500
const iconSize = hdpxi(35)
const rowHeight = hdpx(35)
let iconInlineSize = fontTiny.fontSize
const endHeaderLineAnim = 1.0
const offsetTime = 0.1

const KG_TO_TONS = 0.001

let activeCounters = Watched({})
let isCounterActive = keepref(Computed(@() activeCounters.get().len() > 0))

let placeGlowColor = [0x40bbbbbb, 0x40ffdb7b, 0x407be1ff, 0x40ffb67b]

function playerPlaceCtor(_uid, place, _printVal, startTime) {
  return {
    size = [FLEX, playerPlaceIconSize]
    halign = ALIGN_RIGHT
    children = {
      size = const [hdpx(20), FLEX] 
      valign = ALIGN_CENTER
      halign = ALIGN_CENTER
      children = [
        {
          size = playerPlaceIconSize
          rendObj = ROBJ_IMAGE
          image = gradRadial
          color = placeGlowColor?[place] ?? placeGlowColor[0]
          transform = { scale = 0.3 }
          animations = [
            {
              prop = AnimProp.scale, to = [2, 2],
              duration = 0.5, easing = CosineFull,  delay = startTime, play = true
            }
          ]
        }
        mkPlaceIcon(place).__update({
          transform = {}
          animations = [
            {
              prop = AnimProp.scale, from = [1.0, 1.0], to = [1.3, 1.3],
              duration = 0.5, easing = CosineFull, delay = startTime, play = true
            }
          ]
        })
      ]
    }
  }
}

isCounterActive.subscribe(@(v) v ? startSound("coin_counter") : stopSound("coin_counter"))

function setCounterActive(uid, isActive) {
  if (isActive != (uid in activeCounters.get()))
    activeCounters.mutate(function(v) {
      if (isActive)
        v[uid] <- true
      else
        v.$rawdelete(uid)
    })
}

let animCountBaseComp = {
  size = FLEX
  rendObj = ROBJ_TEXT
  halign = ALIGN_RIGHT
  color = textColor
}.__update(fontTinyAccented)

let mkAnimatedCount = @(uid, value, printVal, startTime, baseComp = animCountBaseComp)
  mkAnimatedCountText(uid, value, printVal, startTime, statIncreaseAnimTimeMsec, setCounterActive, baseComp)

let mkFcDiffCount = @(uid, value, printVal, startTime) mkAnimatedCount(uid, value, printVal, startTime,
  {
    ...animCountBaseComp,
    color = value > 0 ? goodTextColor2
      : value < 0 ? badTextColor2
      : textColor
  })

let labelLbCommon = colon.concat(loc("lb/bestBattles"), loc("lb/overall_rating"))
let labelLbShips = colon.concat(loc("lb/bestBattles"), loc(campaignPresentations.ships.unitsLocId))
let labelLbTanks = colon.concat(loc("lb/bestBattles"), loc(campaignPresentations.tanks.unitsLocId))
let labelLbAir = colon.concat(loc("lb/bestBattles"), loc(campaignPresentations.air.unitsLocId))
let toLbRating = @(v) (0.01 * v + 0.5).tointeger()
let damageZoneTons = @(v) roundToDigits(v * KG_TO_TONS, 3)

let getValIfPositive = @(val, convertFunc = @(v) v) (val ?? 0) > 0 ? convertFunc(val) : null
let isFFA = @(debrData) !!((debrData?.gameType ?? 0) & (GT_FFA_DEATHMATCH | GT_FFA))
let isBattleRoyale = @(debrData) !!((debrData?.gameType ?? 0) & GT_FFA)
let isRace = @(debrData) !!((debrData?.gameType ?? 0) & GT_RACE)
let getPlayerPlaceLabel = @(debrData) loc(isFFA(debrData) ? "multiplayer/place" : "debriefing/PlayerPlace")
let isFcBattle = @(debrData) (debrData?.fightClubResult.id ?? "") != ""
let hasUserstatMode = @(debrData, mode) !isFcBattle(debrData) && (debrData?.userstatModes.contains(mode) ?? false)

let getFcRatingDiff = @(debrData) !isFcBattle(debrData) ? null
  : roundForUi(
      (debrData?.fightClubResult.log ?? []).reduce(@(res, l) res + (l?.diff ?? 0.0), 0.0)
        * (debrData?.fightClub.todayMul ?? 1.0)
    ).tointeger()

let rowTotalScore =
  { locId = "debriefing/totalscore", getVal = @(debrData, _) (100 * (debrData?.reward.dmgScoreBonus ?? 0)).tointeger() }
let rowLifeTime =
  { locId = "multiplayer/lifetime", getVal = @(debrData, player) isBattleRoyale(debrData) ? (player?.missionAliveTime ?? 0) : null }
let rowPlace =
  { getLoc = getPlayerPlaceLabel, getVal = @(_, player) player?.place, valueCtor = playerPlaceCtor }

let rowLbShips = { getLoc = @(_) labelLbShips, getVal = @(debrData, _) hasUserstatMode(debrData, "ships")
  ? getValIfPositive(debrData?.userstat.toAdd.ships_rating, toLbRating)
  : null }
let rowLbTanks = { getLoc = @(_) labelLbTanks, getVal = @(debrData, _) hasUserstatMode(debrData, "tanks")
  ? getValIfPositive(debrData?.userstat.toAdd.tanks_rating, toLbRating)
  : null }
let rowLbAir = { getLoc = @(_) labelLbAir, getVal = @(debrData, _) hasUserstatMode(debrData, "air")
  ? getValIfPositive(debrData?.userstat.toAdd.air_rating, toLbRating)
  : null }
let rowLbCommon = { getLoc = @(_) labelLbCommon, getVal = @(debrData, _) hasUserstatMode(debrData, "battle_common")
  ? getValIfPositive(debrData?.userstat.toAdd.wp_rating, toLbRating)
  : null }
let rowFcDiff = { locId = "lb/fightClubRating", getVal = @(debrData, _) getFcRatingDiff(debrData),
  printVal = @(v) v > 0 ? $"+{decimalFormat(v)}" : decimalFormat(v),
  valueCtor = mkFcDiffCount }

let statsByCamp = {
  ships = [
    { locId = "debriefing/damageDealt", getVal = @(debrData, _) debrData?.reward.damage.tointeger() ?? 0 }
    { locId = "debriefing/NavalKills", getVal = @(_, player) player?.navalKills ?? 0 }
    rowLifeTime
    rowFcDiff
    rowLbShips
    rowLbCommon
    rowPlace
  ],
  tanks = [
    rowTotalScore
    { locId = "debriefing/GroundKills", getVal = @(_, player) player?.groundKills ?? 0 }
    { locId = "debriefing/AirKills", getVal = @(_, player) getValIfPositive(player?.kills) }
    { locId = "debriefing/Captures", getVal = @(debrData, player) isFFA(debrData) ? null : (player?.captures ?? 0) }
    rowLifeTime
    rowFcDiff
    rowLbTanks
    rowLbCommon
    rowPlace
  ],
  air = [
    rowTotalScore
    { locId = "debriefing/AirKills", getVal = @(_, player) player?.kills ?? 0 }
    { locId = "debriefing/GroundKills", getVal = @(_, player) getValIfPositive(player?.groundKills) }
    { locId = "debriefing/Damage", getVal = @(_, player) getValIfPositive(player?.damageZone), printVal = damageZoneTons }
    rowLifeTime
    rowFcDiff
    rowLbAir
    rowLbCommon
    rowPlace
  ],
}

let statsByCampSingle = {
  ships = [
    { locId = "debriefing/NavalKills", getVal = @(_, player) getValIfPositive(player?.kills) }
  ],
  tanks = [
    { locId = "debriefing/GroundKills", getVal = @(_, player) getValIfPositive(player?.kills) }
  ],
  air = [
    { locId = "debriefing/AirKills", getVal = @(_, player) getValIfPositive(player?.kills) }
  ],
}

let mkText = @(text) {
  size = const [hdpx(620), SIZE_TO_CONTENT]
  rendObj = ROBJ_TEXT
  color = textColor
  text
}.__update(fontTinyAccented)

let mkInlineIcon = @(children) {
  size = iconInlineSize
  halign = ALIGN_CENTER
  valign = ALIGN_CENTER
  children
}

let mkStat = @(uid, text, value, startTime, printVal, valueCtor) {
  size = [FLEX, valueCtor ? SIZE_TO_CONTENT : rowHeight]
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  children = [
    {
      rendObj = ROBJ_TEXT
      text
      color = textColor
      hplace = ALIGN_LEFT
    }.__update(fontTinyAccented),
    {size = FLEX},
    (valueCtor ?? mkAnimatedCount)(uid, value, printVal, startTime)
  ]
}

function mkItemsUsedRows(itemsUsed, delay) {
  let items = []
  foreach (id, data in itemsUsed)
    items.append(data.__merge({ id, order = orderByItems?[id] ?? orderByItems.len() }))
  items.sort(@(a, b) a.order <=> b.order)
  return items.map(function(item, i) {
    let startTime = delay + (offsetTime * i)
    let { id, count = 0 } = item
    local locId = $"debriefing/spent/{id}"
    if (!doesLocTextExist(locId))
      locId = "debriefing/spent/default"
    return {
      size = const [FLEX, rowHeight]
      flow = FLOW_HORIZONTAL
      valign = ALIGN_CENTER
      children = [
        mkText(loc(locId))
        {
          flow = FLOW_HORIZONTAL
          valign = ALIGN_CENTER
          gap = hdpx(20)
          children = [
            mkInlineIcon(mkCurrencyImage(id, iconSize))
            mkAnimatedCount($"count_{id}", count, null, startTime, animCountBaseComp.__merge({
              size = const [hdpx(70), SIZE_TO_CONTENT]
              halign = ALIGN_LEFT
            }))
          ]
        }
      ]
    }
  })
}

function getPlayerPlace(debrData, userId) {
  let userIdStr = userId.tostring()
  foreach (team in mkPlayersByTeam(debrData))
    foreach (idx, p in team)
      if (p.userId == userIdStr)
        return idx + 1
  return null
}

function mkDebriefingStats(debrData, startAnimTime) {
  let { isSingleMission = false, players = {}, userId = -1, campaign = "", itemsUsed = {} } = debrData
  let statsRace = [
    rowTotalScore
    rowPlace
  ]
  let stats = campaign.len() == 0 ? []
    : (!isSingleMission && isRace(debrData)) ? statsRace
    : (isSingleMission ? statsByCampSingle : statsByCamp)?[getCampaignPresentation(campaign).campaign] ?? []
  local player = players?[userId.tostring()]

  if (!isSingleMission && player != null) {
    let place = getPlayerPlace(debrData, userId)
    if (place != null)
      player = player.__merge({ place })
  }

  local idx = 0
  let statsContent = stats.map(function(s, uid) {
    let val = s.getVal(debrData, player)
    return val == null
      ? null
      : mkStat(uid, s?.getLoc(debrData) ?? loc(s.locId), val, startAnimTime + (offsetTime * idx++), s?.printVal, s?.valueCtor)
  }).filter(@(v) v != null)

  let usedItems = mkItemsUsedRows(itemsUsed, startAnimTime + (statsContent.len() * offsetTime))

  return statsContent.len() + usedItems.len() == 0
    ? {
        debriefingStats = null
        usedItems = null
        statsAnimEndTime = 0
      }
    : {
        debriefingStats = {
          size = const [hdpx(700), SIZE_TO_CONTENT]
          flow = FLOW_VERTICAL
          children = statsContent
        }
        usedItems = {
          size = const [hdpx(750), SIZE_TO_CONTENT]
          flow = FLOW_VERTICAL
          children = usedItems
        }
        statsAnimEndTime = endHeaderLineAnim + offsetTime * statsContent.len()
      }
}

return {
  mkDebriefingStats
}