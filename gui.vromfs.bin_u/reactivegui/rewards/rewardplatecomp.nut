from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/rewardType.nut" import *
from "math" import round
from "%sqstd/string.nut" import utf8ToUpper
from "%appGlobals/config/battleModPresentation.nut" import getBattleModPresentation
from "%appGlobals/config/boostersPresentation.nut" import getBoosterIcon
import "%appGlobals/config/currencyGoodsPresentation.nut" as getCurrencyGoodsPresentation
from "%appGlobals/config/currencyPresentation.nut" import getCurrencyBigIcon
from "%appGlobals/config/decalsPresentation.nut" import getDecalPresentation
from "%appGlobals/config/goodsPresentation.nut" import getGoodsAsOfferIcon
from "%appGlobals/config/passPresentation.nut" import getPointsPresentation
from "%appGlobals/config/rewardStatsPresentation.nut" import getStatsImage
from "%appGlobals/config/skinPresentation.nut" import getSkinPresentation
from "%appGlobals/currenciesState.nut" import EVENT_KEY, PLATINUM, GOLD, WARBOND
import "%appGlobals/decorators/avatars.nut" as getAvatarImage
from "%appGlobals/decorators/nickFrames.nut" import frameNick
from "%appGlobals/pServer/profile.nut" import campMyUnits
from "%appGlobals/pServer/seasonCurrencies.nut" import mkCurrencyFullId
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
import "%appGlobals/pServer/servProfile.nut" as servProfile
from "%appGlobals/unitConst.nut" import AIR, TANK
from "%appGlobals/unitPresentation.nut" import getUnitName, getUnitClassFontIcon, getUnitPresentation
from "%appGlobals/unitTags.nut" import getUnitTagsCfg
from "%rGui/components/currencyComp.nut" import mkCurrencyImage
from "%rGui/components/discountTag.nut" import discountTag
from "%rGui/components/glare.nut" import withGlareEffect
from "%rGui/components/gradTexts.nut" import mkGradRankSmall
from "%rGui/decorators/decoratorState.nut" import allDecorators
from "%rGui/globals/fontUtils.nut" import getFontToFitWidth
from "%rGui/mpStatistics/medalsCtors.nut" import mkMedalImage
from "%rGui/rewards/battleModComp.nut" import mkBattleModEventUnitText, mkBattleModRewardUnitImage,
  mkBattleModCommonText, mkBattleModCommonImage
from "%rGui/rewards/components/lootboxView.nut" import mkLootboxImage
from "%rGui/rewards/components/mkRewardSlider.nut" import mkRewardSlider
from "%rGui/rewards/rewardPrizeView.nut" import openRewardPrizeView
from "%rGui/rewards/rewardStyles.nut" import REWARD_STYLE_TINY, REWARD_STYLE_SMALL, REWARD_STYLE_MEDIUM,
  getRewardPlateSize, progressBarHeight, rewardTicketDefaultSlots
from "%rGui/rewards/rewardViewInfo.nut" import NO_DROP_LIMIT, shopGoodsToRewardsViewInfo, sortRewardsViewInfo,
  getBlueprintMax, isBlueprintUpgradeStage, getBlueprintSpentStages, getBlueprintBarColor, isUnitViewInfo
from "%rGui/shop/discounts.nut" import calculateNewGoodsDiscount
from "%rGui/shop/goodsUtils.nut" import getBestUnitByGoods
from "%rGui/shop/goodsView/sharedParts.nut" import mkBgImg, mkFitCenterImg, offerPad
from "%rGui/shop/offerByGoodsState.nut" import activeOffersByGoods
from "%rGui/shop/shopCommon.nut" import SGT_UNIT, getGoodsType
from "%rGui/shop/shopState.nut" import allShopGoods
from "%rGui/style/backgrounds.nut" import bgShaded
from "%rGui/style/gradients.nut" import simpleVerGrad
from "%rGui/style/stdColors.nut" import blueprintBarColor
from "%rGui/textFormatByLang.nut" import decimalFormat, shortTextFromNum
from "%rGui/unit/components/unitPlateComp.nut" import mkUnitBg, mkUnitImage, mkPlateText, maxFlagSizeWithoutGrad
from "%rGui/unitCustom/unitDecals/unitDecalsComps.nut" import mkDecalIcon


let currenciesOnOfferBanner = [PLATINUM, EVENT_KEY, GOLD, WARBOND]
const glareWidth = sh(8)
const commonOfferCurrencyIconSize = hdpxi(160)
const smallOfferCurrencyIconSize = hdpxi(100)
let textPadding = [0, hdpx(5)]
const cornerIconMargin = hdpx(5)
const premiumIconAspect = 73.18 / 31.9
let fontLabelBig = fontSmall
const transparentBlackColor = 0x80000000
const rewardPlateBorderWidth = hdpx(3)

let iconBase = {
  hplace = ALIGN_CENTER
  vplace = ALIGN_CENTER
  rendObj = ROBJ_IMAGE
  keepAspect = true
}

let mkRewardBorder = {
  size = FLEX
  rendObj = ROBJ_BOX
  borderWidth = hdpx(6)
  borderColor = 0xFFFFFFFF
}

let mkRewardPlateBgImpl = @(size, bgImg, ovr = {}) {
  size
  rendObj = ROBJ_BOX
  fillColor = 0xFFB9B9B9
  children = {
    size = FLEX
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    rendObj = ROBJ_IMAGE
    image = simpleVerGrad
    padding = rewardPlateBorderWidth
    color = 0xFFEEEEEE
    children = {
      size = FLEX
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#{bgImg}")
    }
  }.__update(ovr)
}

let mkCommonLabelText = @(text, rStyle) {
  maxWidth = rStyle.boxSize
  rendObj = ROBJ_TEXT
  text
}.__update(getFontToFitWidth({ rendObj = ROBJ_TEXT, text }.__update(rStyle.textStyle),
  rStyle.boxSize - textPadding[1] * 2, [rStyle.textStyleSmall, rStyle.textStyle]))

let mkCommonLabelTextMarquee = @(text, rStyle) {
  maxWidth = rStyle.boxSize - textPadding[1] * 2
  size = FLEX_H
  halign = ALIGN_RIGHT
  rendObj = ROBJ_TEXT
  behavior = Behaviors.Marquee
  speed = hdpx(30)
  delay = defMarqueeDelay
  text
}.__update(rStyle.textStyleSmall)

let mkRewardLabel = @(children, rStyle, needPadding = true) {
  size = [FLEX, rStyle.labelHeight]
  padding = needPadding ? textPadding : null
  margin = rewardPlateBorderWidth
  vplace = ALIGN_BOTTOM
  valign = ALIGN_CENTER
  halign = ALIGN_RIGHT
  clipChildren = true
  rendObj = ROBJ_SOLID
  color = transparentBlackColor
  flow = FLOW_HORIZONTAL
  children
}

let mkRewardTextLabel = @(text, rStyle) mkRewardLabel(mkCommonLabelText(text, rStyle), rStyle)

function mkRewardSearchPlate(rStyle) {
  let { markSmallSize, markSize } = rStyle
  return {
    size = markSize
    fillColor = transparentBlackColor
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    rendObj = ROBJ_VECTOR_CANVAS
    lineWidth = hdpx(1)
    commands = [
      [VECTOR_ELLIPSE, 50, 50, 50, 50],
    ]
    children = {
      size = markSmallSize
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#btn_search.svg:{markSmallSize}:{markSmallSize}:P")
      color = 0xFFFFFFFF
    }
  }
}

function mkProgressBarText(r, rStyle) {
  let { labelCurrencyNeedCompact } = rStyle
  let countText = "countRange" in r
      ? "".concat(shortTextFromNum(r.count), "-", shortTextFromNum(r.countRange))
    : labelCurrencyNeedCompact
      ? shortTextFromNum(r.count)
    : decimalFormat(r.count)
  return {
    size = [FLEX, progressBarHeight]
    children = {
      rendObj = ROBJ_TEXT
      text = countText
      hplace = ALIGN_RIGHT
      vplace = ALIGN_CENTER
    }.__update(shade, rStyle.textStyle)
  }
}

let mkProgressBarWithForecast = @(count, available, total, color = blueprintBarColor) {
  size = [FLEX, progressBarHeight]
  children = {
    size = FLEX
    rendObj = ROBJ_BOX
    fillColor = transparentBlackColor
    children = [
      {
        rendObj = ROBJ_BOX
        size = [
          pw(clamp(100 * ((count.tofloat() + available.tofloat()) / total), 0, 100)),
          progressBarHeight
        ]
        fillColor = 0xFF6EFF95
      }
      {
        rendObj = ROBJ_BOX
        size = [pw(clamp(100 * (available.tofloat() / total), 0, 100)), progressBarHeight]
        fillColor = color
      }
    ]
  }
}

let mkProgressBar = @(available, total, color = blueprintBarColor) {
  size = [FLEX, progressBarHeight]
  children = {
    size = FLEX
    rendObj = ROBJ_BOX
    fillColor = transparentBlackColor
    children = {
      rendObj = ROBJ_BOX
      size = [pw(clamp(100 * (available.tofloat() / total), 0, 100)), progressBarHeight]
      fillColor = color
    }
  }
}

let mkProgressLabel = @(available, total, rStyle) {
  size = [FLEX, rStyle.labelHeight]
  flow = FLOW_HORIZONTAL
  valign = ALIGN_BOTTOM
  children = {
    size = FLEX_H
    halign = ALIGN_RIGHT
    padding = const [0, hdpx(5), 0 , 0]
    children = {
      size = const [pw(100), SIZE_TO_CONTENT]
      rendObj = ROBJ_TEXT
      text = "/".concat(available, total)
      halign = ALIGN_CENTER
      vplace = ALIGN_CENTER
    }.__update(shade, rStyle.textStyle)
  }
}

let mkRewardPlateCountText = @(r, rStyle)
  mkRewardTextLabel(
    "countRange" in r
        ? "".concat(decimalFormat(r.count), "-", decimalFormat(r.countRange))
      : decimalFormat(r.count),
    rStyle)


let mkRewardFixedIcon = @(rStyle) {
  size = rStyle.markSize
  margin = cornerIconMargin
  rendObj = ROBJ_IMAGE
  keepAspect = KEEP_ASPECT_FIT
  imageValign = ALIGN_TOP
  image = Picture($"ui/gameuiskin#events_chest_icon.svg:{rStyle.markSize}:{rStyle.markSize}:P")
}

let mkRewardDisabledBkg = {
  size = FLEX
  rendObj = ROBJ_SOLID
  color = transparentBlackColor
}

function mkRewardReceivedMark(rStyle, ovr = {}) {
  let iconSize = 2 * (rStyle.boxSize * 0.3 + 0.5).tointeger()
  return {
    size = FLEX
    rendObj = ROBJ_SOLID
    color = transparentBlackColor
    children = {
      size = iconSize
      pos = const [hdpx(10), -hdpx(10)]
      rendObj = ROBJ_IMAGE
      hplace = ALIGN_CENTER
      vplace = ALIGN_CENTER
      image = Picture($"ui/gameuiskin#daily_mark_claimed.avif:{iconSize}:{iconSize}:P")
      keepAspect = true
      color = 0xFFFFFFFF
    }
  }.__update(ovr)
}

let mkReceivedCounter = @(received, total) {
  margin = const [hdpx(4), hdpx(8)]
  halign = ALIGN_LEFT
  valign = ALIGN_TOP
  rendObj = ROBJ_TEXT
  text = $"{received}/{total}"
}.__update(fontVeryTinyShaded)

function mkUnitNameText(unitNameLoc, size, rStyle) {
  let textStyle = rStyle.textStyle
  let maxTextWidth = size[0] - 2 * textPadding[1] - rStyle.markSize
  local nameText = mkPlateText(unitNameLoc, textStyle)
  if (calc_comp_size(nameText)[0] > maxTextWidth)
    nameText = mkPlateText(unitNameLoc, fontVeryTiny)
      .__update({ behavior = Behaviors.Marquee, maxWidth = maxTextWidth, speed = hdpx(30), delay = defMarqueeDelay })
  return nameText
}

let mkTrashIcon = @(size) {
  rendObj = ROBJ_IMAGE
  size = size
  pos = const [ rewardPlateBorderWidth * 2, rewardPlateBorderWidth * 2 ]
  image = Picture($"ui/gameuiskin#btn_trash.svg:{size}:{size}:P")
  color = 0xFFFF231E
  keepAspect = true
}



function mkGoldOrWpIcon(size, iconShiftY, icon) {
  let w = round(size[1] * 1.1).tointeger()
  let h = round(w / 469.0 * 291).tointeger()
  return {
    size = [w, h]
    pos = [w * 0.12, iconShiftY + (h * -0.07)]
    image = Picture($"{icon}:{w}:{h}:P")
  }.__update(iconBase)
}

function mkCommonCurrencyIcon(curId, amount, pSize, iconShiftY, scale) {
  let size = round(pSize[1] * scale).tointeger()
  let fullId = mkCurrencyFullId(curId)
  let cfg = Computed(@() getCurrencyGoodsPresentation(fullId.get(), amount))
  return @() {
    watch = cfg
    size = size
    pos = [0, iconShiftY]
    image = Picture($"ui/gameuiskin#{cfg.get().img}:{size}:{size}:P")
    fallbackImage = cfg.get()?.fallbackImg ? Picture($"ui/gameuiskin#{cfg.get().fallbackImg}:{size}:{size}:P") : null
  }.__update(iconBase)
}

let defCurrencyImgCtor = @(id, amount, size, iconShiftY) mkCommonCurrencyIcon(id, amount, size, iconShiftY, 0.85)
let currencyImgCtors = {
  gold = @(id, _, size, iconShiftY) mkGoldOrWpIcon(size, iconShiftY, getCurrencyBigIcon(id)) 
  wp = @(id, _, size, iconShiftY) mkGoldOrWpIcon(size, iconShiftY, getCurrencyBigIcon(id)) 
  eventKey = @(id, amount, size, iconShiftY) mkCommonCurrencyIcon(id, amount, size, iconShiftY, 0.65)
  aprilintel = @(id, amount, size, iconShiftY) mkCommonCurrencyIcon(id, amount, size, iconShiftY, 1.1)
}

function mkRewardPlateCurrencyImage(r, rStyle) {
  let { iconShiftY } = rStyle
  let { id, count } = r
  let size = getRewardPlateSize(r.slots, rStyle)
  return {
    size
    clipChildren = true
    children = currencyImgCtors?[id](id, count, size, iconShiftY)
      ?? defCurrencyImgCtor(id, count, size, iconShiftY)
  }
}

let mkRewardCurrencyImage = @(id, amount, size) currencyImgCtors?[id](id, amount, size, 0)

function mkRewardPlateCurrencyTexts(r, rStyle) {
  let { labelCurrencyNeedCompact } = rStyle
  let countText = "countRange" in r
      ? "".concat(shortTextFromNum(r.count), "-", shortTextFromNum(r.countRange))
    : labelCurrencyNeedCompact
      ? shortTextFromNum(r.count)
    : decimalFormat(r.count)
  return mkRewardLabel(mkCommonLabelTextMarquee(countText, rStyle), rStyle)
}



function mkRewardPlatePremiumImage(r, rStyle) {
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let w = round(size[1] * 0.77).tointeger()
  let h = round(w / 286.0 * 197).tointeger()
  return {
    size
    children = iconBase.__merge({
      size = [w, h]
      pos = [ 0, iconShiftY ]
      image = Picture($"ui/gameuiskin#premium_active_big.avif:{w}:{h}:P")
    })
  }
}

function mkRewardPlatePremiumTexts(r, rStyle) {
  let days = r?.countRange && r.count != r?.countRange
    ? $"{r.count}-{r.countRange}"
    : $"{r.count}"
  return mkRewardTextLabel("".concat(days, loc("measureUnits/days")), rStyle)
}



let mkDecoratorIconAvatar = @(decoratorId, _rStyle, size) {
  size
  padding = rewardPlateBorderWidth
  children = {
    size = FLEX
    rendObj = ROBJ_IMAGE
    image = Picture($"{getAvatarImage(decoratorId)}:0:P")
  }
}

let decoratorFontIconBase = {
  size = FLEX_H
  hplace = ALIGN_CENTER
  vplace = ALIGN_CENTER
  halign = ALIGN_CENTER
  rendObj = ROBJ_TEXT
}

let mkDecoratorIconTitle = @(decoratorId, rStyle, size) decoratorFontIconBase.__merge(
  {
    pos = [0, rStyle.iconShiftY]
    valign = ALIGN_CENTER
    rendObj = ROBJ_TEXTAREA
    behavior = [Behaviors.TextArea, Behaviors.Marquee]
    delay = defMarqueeDelay
    text = loc($"title/{decoratorId}")
  },
  getFontToFitWidth({ rendObj = ROBJ_TEXT, text = loc($"title/{decoratorId}") }.__update(fontLabelBig),
    size[0] - textPadding[1] * 2, [rStyle.textStyleSmall, rStyle.textStyle, fontLabelBig]))

let mkDecoratorIconNickFrame = @(decoratorId, rStyle, size) decoratorFontIconBase.__merge({
  pos = [ 0, rStyle.iconShiftY ]
  text = frameNick("", decoratorId)
  font = rStyle.textStyle.font
  fontSize = round(size[0] / 2.75)
})

let decoratorIconContentCtors = {
  avatar    = mkDecoratorIconAvatar
  title     = mkDecoratorIconTitle
  nickFrame = mkDecoratorIconNickFrame
}

function mkRewardPlateDecoratorImage(r, rStyle) {
  let { id } = r
  let size = getRewardPlateSize(r.slots, rStyle)
  let decoratorType = Computed(@() (allDecorators.get()?[id].dType))
  let comp = { watch = decoratorType }
  return @() decoratorType.get() == null ? comp : comp.__update({
    size
    children = decoratorIconContentCtors?[decoratorType.get()](id, rStyle, size)
  })
}

function mkRewardPlateDecoratorTexts(r, rStyle) {
  let { id } = r
  let decoratorType = Computed(@() (allDecorators.get()?[id].dType))
  let comp = { watch = decoratorType }
  return @() decoratorType.get() == null ? comp
    : comp.__update(
        mkRewardLabel(mkCommonLabelTextMarquee(loc($"decorator/{allDecorators.get()?[id].dType}"), rStyle), rStyle))
}



function mkRewardPlateItemImage(r, rStyle) {
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let iconSize = round(size[1] * 0.55).tointeger()
  let hasLimitReached = Computed(function() {
    let { limit = 0 } = serverConfigs.get()?.allItems[r.id]
    return limit > 0 && limit <= (servProfile.get()?.items[r.id].count ?? 0)
  })
  let trashIconSize = (iconSize / 3).tointeger()
  let currencyImg = mkCurrencyImage(r.id, iconSize, { hplace = ALIGN_CENTER, pos = [ 0, iconShiftY ] })
  return @() {
    watch = hasLimitReached
    size
    clipChildren = true
    children = [
      currencyImg
      hasLimitReached.get() ? mkTrashIcon(trashIconSize) : null
    ]
  }
}



function mkRewardPlateLootboxImage(r, rStyle) {
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let iconSize = round(size[1] * 0.67).tointeger()
  return {
    size
    children = mkLootboxImage(r.id, iconSize).__update({ pos = [ 0, iconShiftY ] }).__merge(iconBase)
  }
}



function mkRewardPlateBoosterImage(r, rStyle) {
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let iconSize = round(size[1] * 0.67).tointeger()
  let hasLimitReached = Computed(function() {
    let { limit = 0 } = serverConfigs.get()?.allBoosters[r.id]
    return limit > 0 && limit <= (servProfile.get()?.boosters[r.id].battlesLeft ?? 0)
  })
  let trashIconSize = (iconSize / 3).tointeger()
  let boosterIcon = iconBase.__merge({
    size = [iconSize, iconSize]
    pos = [ 0, iconShiftY ]
    image = Picture($"{getBoosterIcon(r.id)}:{iconSize}:{iconSize}:P")
  })
  return @() {
    watch = hasLimitReached
    size
    children = [
      boosterIcon
      hasLimitReached.get() ? mkTrashIcon(trashIconSize) : null
    ]
  }
}



function mkRewardPlateUnitImageImpl(r, rStyle, isUpgraded) {
  let unit = Computed(@() serverConfigs.get()?.allUnits?[r.id].__merge({ isUpgraded }))
  let comp = { watch = unit }
  return @() unit.get() == null ? comp : comp.__update({
    size = getRewardPlateSize(r.slots, rStyle)
    children = [
      mkUnitBg(unit.get())
      mkUnitImage(unit.get())
    ]
  })
}



function mkRewardPlateStatImageImpl(r, rStyle, image) {
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let w = round(size[1] * 0.82).tointeger()
  let h = round(w / 286.0 * 197).tointeger()
  return {
    size
    children = iconBase.__merge({
      size = [w, h]
      pos = [ 0, iconShiftY ]
      image = Picture($"{image}:{w}:{h}:P")
    })
  }
}

let mkRewardPlateStatImage = @(r, rStyle) mkRewardPlateStatImageImpl(r, rStyle, getStatsImage(r.id, r?.subId))
let mkRewardPlateClanProgressImage = @(r, rStyle)
  mkRewardPlateStatImageImpl(r, rStyle, "ui/gameuiskin#quest_experience_icon.avif")



function mkRewardPlateSkinImage(r, rStyle) {
  let { id, subId = "" } = r
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let iconSize = size.map(@(v) (v * 0.55).tointeger())
  let iconBorderRadius = round(iconSize[0]*0.2).tointeger()
  let skinPresentation = getSkinPresentation(id, subId)

  return {
    size
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    children = {
      size = iconSize
      pos = [0, iconShiftY * 1.2]
      rendObj = ROBJ_BOX
      fillColor = 0xFFFFFFFF
      borderRadius = iconBorderRadius
      image = Picture($"ui/gameuiskin#{skinPresentation.image}:{iconSize[0]}:{iconSize[1]}:P")
    }
  }
}

let mkRewardPlateSkinTexts = @(r, rStyle)
  mkRewardLabel(mkCommonLabelTextMarquee(getUnitName(r.id), rStyle), rStyle)



function mkRewardPlateDecalImage(r, rStyle) {
  let { id } = r
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let { scale, preview } = getDecalPresentation(id)
  let iconSize = size.map(@(v) (v * scale).tointeger())
  let iconComp = preview == null ? mkDecalIcon(id, iconSize)
    : {
        size = iconSize
        rendObj = ROBJ_IMAGE
        image = Picture($"{preview}:{iconSize[0]}:{iconSize[1]}:P")
        keepAspect = true
      }
  return {
    size
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    children = iconComp.__update({ pos = [0, iconShiftY * 1.2] })
  }
}

let mkRewardPlateDecalTexts = @(rStyle)
  mkRewardLabel(mkCommonLabelTextMarquee(loc("reward/decal"), rStyle), rStyle)



let mkRewardPlateUnitImage = @(r, rStyle) mkRewardPlateUnitImageImpl(r, rStyle, false)
let mkRewardPlateUnitUpgradeImage = @(r, rStyle) mkRewardPlateUnitImageImpl(r, rStyle, true)

function mkUnitTextsImpl(r, rStyle, isUpgraded) {
  let unit = Computed(@() serverConfigs.get()?.allUnits?[r.id].__merge({ isUpgraded }))
  let size = getRewardPlateSize(r.slots, rStyle)
  return function() {
    let res = { watch = unit }
    if (unit.get() == null)
      return res
    let unitNameLoc = getUnitName(unit.get())
    return res.__update({
      size
      padding = textPadding
      clipChildren = true
      children = [
        {
          size = FLEX_H
          pos = const [0, hdpx(3)]
          flow = FLOW_VERTICAL
          halign = ALIGN_RIGHT
          children = [
            mkUnitNameText(unitNameLoc, size, rStyle)
            mkPlateText(getUnitClassFontIcon(unit.get()), rStyle.textStyle)
          ]
        }
        {
          hplace = ALIGN_RIGHT
          vplace = ALIGN_BOTTOM
          children = mkGradRankSmall(unit.get().mRank)
        }
      ]
    })
  }
}

let mkRewardPlateUnitTexts = @(r, rStyle) mkUnitTextsImpl(r, rStyle, false)
let mkRewardPlateUnitUpgradeTexts = @(r, rStyle) mkUnitTextsImpl(r, rStyle, true)

function mkRewardFlagSize(rStyle) {
  let w = rStyle.markSize
  let h = round(w * (66.0 / 84)).tointeger()
  return [w, h]
}

function mkRewardPremiumMark(height) {
  let size = [round(height * premiumIconAspect).tointeger(), height]
  return {
    size
    vplace = ALIGN_BOTTOM
    margin = [0, 0, progressBarHeight + cornerIconMargin, cornerIconMargin]
    rendObj = ROBJ_IMAGE
    keepAspect = true
    image = Picture($"ui/gameuiskin#icon_premium.svg:{size[0]}:{size[1]}:P")
  }
}

function mkRewardUnitFlag(unit, rStyle, hasPremiumMark) {
  let operatorCountry = getUnitTagsCfg(unit.name)?.operatorCountry
  if (operatorCountry == "")
    return null
  let countryId = operatorCountry ?? unit.country
  if (countryId == null)
    return null

  let size = mkRewardFlagSize(rStyle)
  let sizeStr = $"{size[0]}:{size[1]}"
  let flagImg = size[0] > maxFlagSizeWithoutGrad
    ? Picture($"ui/gameuiskin#{countryId}.avif:{sizeStr}:P")
    : Picture($"ui/gameuiskin#{countryId}.svg:{sizeStr}:P")

  let flag = {
    size
    margin = cornerIconMargin
    rendObj = ROBJ_IMAGE
    image = flagImg
    fallbackImage = Picture($"ui/gameuiskin#menu_lang.svg:{sizeStr}:P")
    keepAspect = true
  }
  return !hasPremiumMark ? flag
    : {
        size = FLEX
        children = [
          flag
          mkRewardPremiumMark(size[1])
        ]
      }
}

function mkUnitFlagComp(id, rStyle, hasPremiumMark) {
  let unit = Computed(@() serverConfigs.get()?.allUnits[id])
  return @() {
    watch = [unit, hasPremiumMark]
    size = FLEX
    children = unit.get() == null ? null : mkRewardUnitFlag(unit.get(), rStyle, hasPremiumMark.get())
  }
}

function mkRewardFlag(r, rStyle) {
  if (r?.rType not in unitRewardTypes)
    return null
  let { id, rType } = r
  let hasPremiumMark = rType != G_BLUEPRINT ? Watched(false)
    : Computed(@() isBlueprintUpgradeStage(id, servProfile.get(), serverConfigs.get()))
  return mkUnitFlagComp(id, rStyle, hasPremiumMark)
}



function mkRewardPlateBlueprintImage(r, rStyle) {
  let { id } = r
  let size = getRewardPlateSize(r.slots, rStyle)
  let imageW = size[0]
  let imageH = size[1] - progressBarHeight
  let unitNameLoc = getUnitName(id)
  let image = getUnitPresentation(id).blueprintImage

  return {
    size = [imageW,imageH]
    rendObj = ROBJ_IMAGE
    fallbackImage = Picture($"ui/unitskin#blueprint_default.avif:{imageW}:{imageH}:P")
    image = Picture($"{image}:{imageW}:{imageH}:P")
    halign = ALIGN_RIGHT
    valign = ALIGN_TOP
    children = mkUnitNameText(unitNameLoc, size, rStyle).__update({ padding = textPadding })
  }
}

function mkBlueprintProgress(id, countInc = null) {
  let total = Computed(@() serverConfigs.get()?.allBlueprints[id].targetCount ?? 1)
  let collected = Computed(function() {
    let spentStages = getBlueprintSpentStages(id, servProfile.get(), serverConfigs.get())
    return (servProfile.get()?.blueprints[id] ?? 0) + spentStages * total.get() + (countInc?.get() ?? 0)
  })
  let isUpgradeStage = Computed(@() collected.get() >= total.get()
    && isBlueprintUpgradeStage(id, servProfile.get(), serverConfigs.get()))
  return { total, collected, isUpgradeStage }
}

function mkRewardPlateBlueprintTexts(r, rStyle, options = {}) {
  let { id } = r
  let { progress = null, hasForecast = true } = options
  let { needShowFlag = true } = rStyle
  let { total, collected, isUpgradeStage } = progress ?? mkBlueprintProgress(id)
  let available = Computed(@() isUpgradeStage.get() ? collected.get() - total.get() : collected.get())
  let unitRank = Computed(@() serverConfigs.get()?.allUnits?[id]?.mRank)
  let isCompleted = Computed(@() id in servProfile.get()?.units
    && getBlueprintMax(id, servProfile.get(), serverConfigs.get()) == 0
    && available.get() >= total.get())
  let barColor = Computed(@() getBlueprintBarColor(isUpgradeStage.get()))
  let isAllReceived = ("dropLimit" in r && "received" in r)
    ? r.dropLimit != NO_DROP_LIMIT && r.dropLimit <= r.received
    : false
  let progressText = mkProgressBarText(r, rStyle)
  let flag = needShowFlag ? mkUnitFlagComp(id, rStyle, isUpgradeStage) : null

  return {
    size = FLEX
    children = [
      @() {
        watch = [available, total, isCompleted, barColor]
        size = FLEX
        valign = ALIGN_BOTTOM
        flow = FLOW_VERTICAL
        children = isCompleted.get()
          ? [
              mkProgressLabel(total.get(), total.get(), rStyle)
              mkProgressBar(total.get(), total.get(), barColor.get())
            ]
          : [
              mkProgressLabel(available.get(), total.get(), rStyle)
              isAllReceived || !hasForecast
                ? mkProgressBar(available.get(), total.get(), barColor.get())
                : mkProgressBarWithForecast(r.count, available.get(), total.get(), barColor.get())
          ]
      }
      @() {
        watch = unitRank
        size = FLEX
        valign = ALIGN_BOTTOM
        halign = ALIGN_RIGHT
        flow = FLOW_VERTICAL
        padding = const [0, hdpx(5)]
        children = [
          unitRank.get()
            ? mkGradRankSmall(unitRank.get()).__update({ fontSize = rStyle.textStyle.fontSize, pos = const [0, hdpx(5)] })
            : null
          progressText
        ]
      }
      flag
    ]
  }
}



function mkRewardPlatePrizeTicketImage(r, rStyle, rewardCtors) {
  let { prizeTicketsCfg = {} } = serverConfigs.get()
  let { needShowPreview = true } = rStyle
  let { id } = r

  if (!id || id not in prizeTicketsCfg)
    return null

  let rewards = []
  foreach(variant in (prizeTicketsCfg?[id].variants ?? [])) {
    let reward = variant.top()
    rewards.append({ slots = rewardTicketDefaultSlots, rType = reward.gType }.__merge(reward))
  }

  return {
    ...mkRewardSlider(rewards, rewardCtors, @() openRewardPrizeView(rewards, rewardCtors), rStyle),
    behavior = !needShowPreview ? null : Behaviors.Button
  }
}



function mkRewardPlateBpPointsImage(r, rStyle) {
  let { iconShiftY } = rStyle
  let { count } = r
  let size = getRewardPlateSize(r.slots, rStyle)
  return {
    size
    clipChildren = true
    children = {
      size
      pos = [0, iconShiftY]
      image = Picture($"{getPointsPresentation(count).img}:{size[0]}:{size[1]}:P")
      fallbackImage = Picture($"ui/gameuiskin#placeholder.svg:{size[0]}:{size[1]}:P")
    }.__update(iconBase)
  }
}


let unitOfferImageOvrByType = {
  [AIR] = {
    size = const [pw(90), ph(90)]
    imageHalign = ALIGN_LEFT
    vplace = ALIGN_CENTER
  }
}

let mkOfferCurrencyIcon = @(currencyId, amount, iconSize) {
  margin = offerPad
  hplace = ALIGN_RIGHT
  vplace = ALIGN_CENTER
  children = mkRewardCurrencyImage(currencyId, amount, [iconSize, iconSize])
  keepAspect = true
}

let mkDiscountOfferWrap = @(content, size) bgShaded.__merge({
  size
  children = withGlareEffect(
    { size = FLEX, children = content },
    size[0],
    null,
    { glareWidth }
  ).__update({ size = FLEX })
})

let mkDiscountOfferTag = @(discount) discountTag(discount, {
  hplace = ALIGN_LEFT
  vplace = ALIGN_TOP
  pos = const [0, 0]
  size = const [hdpx(93), hdpx(46)]
}, { pos = null }.__update(fontTinyAccented))

let mkDiscountOfferRank = @(unit) {
  padding = hdpx(5)
  hplace = ALIGN_RIGHT
  vplace = ALIGN_BOTTOM
  children = mkGradRankSmall(unit.mRank)
}

let mkDiscountOfferText = @(title, rStyle) {
  size = FLEX_H
  margin = hdpx(5)
  rendObj = ROBJ_TEXTAREA
  behavior = [Behaviors.TextArea, Behaviors.Marquee]
  halign = ALIGN_LEFT
  vplace = ALIGN_BOTTOM
  maxWidth = hdpx(200)
  delay = defMarqueeDelay
  threshold = hdpx(2)
  speed = hdpx(30)
  text = utf8ToUpper(title)
}.__update(getFontToFitWidth({
      rendObj = ROBJ_TEXTAREA
      maxWidth = hdpx(200)
      text = utf8ToUpper(title)
    }.__update(rStyle.textStyle),
  rStyle.boxSize - textPadding[1] * 2, [rStyle.textStyleSmall, rStyle.textStyle]))

function mkReceivedUnit(unit, rStyle) {
  let isReceived = Computed(@() !unit?.isUpgraded ? unit.name in campMyUnits.get()
    : (campMyUnits.get()?[unit.name].isUpgraded ?? false))
  let receivedMark = mkRewardReceivedMark(rStyle)

  return @() {
    watch = isReceived
    size = FLEX
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    children = isReceived.get() ? receivedMark : null
  }
}

function mkDiscountOfferUnit(goods, discount, rStyle) {
  let unit = getBestUnitByGoods(goods, serverConfigs.get())
  let { currencies = {}, offerClass = null } = goods
  let p = getUnitPresentation(unit)
  let bgImg = offerClass == "seasonal" ? "ui/gameuiskin#offer_bg_green.avif"
    : unit?.unitType == TANK || unit?.unitType == AIR ? "ui/gameuiskin#offer_bg_yellow.avif"
    : "ui/gameuiskin#offer_bg_blue.avif"
  let currencyId = currenciesOnOfferBanner.findvalue(@(v) v in currencies)
  let customImage = getGoodsAsOfferIcon(goods.id)
  let image = customImage != null ? mkFitCenterImg(customImage, { keepAspect = KEEP_ASPECT_FILL })
    : mkFitCenterImg(unit?.isUpgraded ? p.upgradedImage : p.image,
        (unitOfferImageOvrByType?[unit?.unitType] ?? {}).__merge({ fallbackImage = Picture(p.image) }))
  let imageOffset = customImage != null || currencyId == null || unit?.unitType == TANK ? 0
    : hdpx(20)
  let size = getRewardPlateSize(2, rStyle)
  return mkDiscountOfferWrap(unit == null ? null
    : [
        mkBgImg(bgImg)
        currencyId == null ? null : mkOfferCurrencyIcon(currencyId, currencies[currencyId],
          commonOfferCurrencyIconSize > rStyle.boxSize ? smallOfferCurrencyIconSize : commonOfferCurrencyIconSize)
        imageOffset == 0 ? image : image.__update({ margin = [0, imageOffset, 0, 0] })
        mkDiscountOfferText(loc("discountUpgrade"), rStyle)
        mkDiscountOfferRank(unit)
        mkDiscountOfferTag(discount)
        mkReceivedUnit(unit, rStyle)
      ], size)
}

let discountOfferCtors = {
  [SGT_UNIT] = mkDiscountOfferUnit
}

function mkRewardPlateDiscount(previewReward, discount, rewardCtors, rewardStyle) {
  let mkPlateImage = @(r, rStyle) (rewardCtors?[r?.rType] ?? rewardCtors.unknown).image(r, rStyle)
  let mkPlateTexts = @(r, rStyle) (rewardCtors?[r?.rType] ?? rewardCtors.unknown).texts(r, rStyle)

  let size = getRewardPlateSize(previewReward?.slots ?? 1, rewardStyle)

  let mkPlate = @(r, rDiscount, rStyle, rSize) {
    transform = {}
    children = [
      mkRewardPlateBgImpl(rSize, "offer_item_slot_bg.avif")
      mkPlateImage(r, rStyle)
      mkPlateTexts(r, rStyle)
      mkDiscountOfferTag(rDiscount)
    ]
  }

  return mkPlate(previewReward, discount, rewardStyle, size)
}

let mkRewardPlateDiscountImage = @(reward, rStyle, rewardCtors) function() {
  let goodsId = serverConfigs.get()?.personalDiscounts.findindex(@(list) list.findindex(@(v) v.id == reward.id) != null)
  let offer = activeOffersByGoods.get()?[goodsId] ?? allShopGoods.get()?[goodsId].__merge(const { offerClass = "seasonal" }) 
  if (offer == null)
    return { watch = [serverConfigs, allShopGoods, activeOffersByGoods] }

  let needShowAsOffer = !!offer.meta?.showAsOffer

  let previewReward = shopGoodsToRewardsViewInfo(offer).sort(sortRewardsViewInfo)?[0]
  let personalFinalPrice = serverConfigs.get()?.personalDiscounts?[goodsId].findvalue(@(v) v.id == reward.id).price ?? 0
  let newDiscount = calculateNewGoodsDiscount(offer.price.price, offer.discountInPercent, personalFinalPrice)

  return {
    watch = [serverConfigs, allShopGoods, activeOffersByGoods]
    size = FLEX
    children = !previewReward ? null
      : !needShowAsOffer || getGoodsType(offer) not in discountOfferCtors
        ? mkRewardPlateDiscount(previewReward, newDiscount, rewardCtors, rStyle)
      : discountOfferCtors[getGoodsType(offer)](offer, newDiscount, rStyle)
  }
}



function mkRewardPlateUnknownImage(r, rStyle) {
  let { iconShiftY } = rStyle
  let size = getRewardPlateSize(r.slots, rStyle)
  let iconSize = round(size[1] * 0.6).tointeger()
  return {
    size
    children = iconBase.__merge({
      size = [iconSize, iconSize]
      pos = [ 0, iconShiftY ]
      image = Picture($"ui/gameuiskin#placeholder.svg:{iconSize}:{iconSize}:P")
    })
  }
}



let mkRewardPlateBg = @(r, rStyle, ovr = {})
  mkRewardPlateBgImpl(getRewardPlateSize(r.slots, rStyle), "offer_item_slot_bg.avif", ovr)

let mkRewardPlateBgVip = @(r, rStyle)
  mkRewardPlateBgImpl(getRewardPlateSize(r.slots, rStyle), "offer_item_slot_bg_vip.avif")

let battleModeViewCtors = {
  eventUnit = {
    image = mkBattleModRewardUnitImage
    texts = mkBattleModEventUnitText
  }
  common = {
    image = mkBattleModCommonImage
    texts = mkBattleModCommonText
  }
}

let simpleRewardPlateCtors = {
  unknown = {
    image = mkRewardPlateUnknownImage
    texts = mkRewardPlateCountText
  },
  [G_CURRENCY] = {
    image = mkRewardPlateCurrencyImage
    texts = mkRewardPlateCurrencyTexts
  },
  [G_PREMIUM] = {
    image = mkRewardPlatePremiumImage
    texts = mkRewardPlatePremiumTexts
  },
  [G_DECORATOR] = {
    image = mkRewardPlateDecoratorImage
    texts = mkRewardPlateDecoratorTexts
  },
  [G_ITEM] = {
    image = mkRewardPlateItemImage
    texts = mkRewardPlateCountText
  },
  [G_LOOTBOX] = {
    image = mkRewardPlateLootboxImage
    texts = mkRewardPlateCountText
  },
  [G_UNIT_UPGRADE] = {
    image = mkRewardPlateUnitUpgradeImage
    texts = mkRewardPlateUnitUpgradeTexts
  },
  [G_UNIT] = {
    image = mkRewardPlateUnitImage
    texts = mkRewardPlateUnitTexts
  },
  [G_STAT_SET] = {
    image = mkRewardPlateStatImage
    texts = mkRewardPlateCountText
  },
  [G_STAT_ADD] = {
    image = mkRewardPlateStatImage
    texts = mkRewardPlateCountText
  },
  [G_CLAN_PROGRESS] = {
    image = mkRewardPlateClanProgressImage
    texts = mkRewardPlateCountText
  },
  [G_BOOSTER] = {
    image = mkRewardPlateBoosterImage
    texts = mkRewardPlateCountText
  },
  [G_SKIN] = {
    image = mkRewardPlateSkinImage
    texts = mkRewardPlateSkinTexts
  },
  [G_DECAL] = {
    image = mkRewardPlateDecalImage
    texts = @(_, rStyle) mkRewardPlateDecalTexts(rStyle)
  },
  [G_BATTLE_MOD] = {
    image = function(r, rStyle) {
      let battleMod = getBattleModPresentation(r.id)
      return battleMod?.viewType in battleModeViewCtors
        ? battleModeViewCtors[battleMod.viewType].image(battleMod, rStyle, r.slots)
        : mkRewardPlateUnknownImage(r, rStyle)
    }
    texts = function(r, rStyle) {
      let battleMod = getBattleModPresentation(r.id)
      return battleMod?.viewType in battleModeViewCtors
        ? battleModeViewCtors[battleMod.viewType].texts(battleMod, rStyle, r.slots)
        : mkRewardPlateCountText(r, rStyle)
    }
  },
  [G_BLUEPRINT] = {
    image = mkRewardPlateBlueprintImage
    texts = mkRewardPlateBlueprintTexts
  },
  [G_BP_POINTS] = {
    image = mkRewardPlateBpPointsImage
    texts = mkRewardPlateCountText
  },
  [G_MEDAL] = {
    image = function(r, rStyle) {
      let size = getRewardPlateSize(r.slots, rStyle)[0]
      return {
        size = FLEX
        children = {
          pos = [0, rStyle.iconShiftY]
          ...iconBase
          ...mkMedalImage(r.id, round(size * 0.6).tointeger())
        }
      }
    }
    texts = @(_, rStyle) mkRewardLabel(mkCommonLabelTextMarquee(loc("reward/medal"), rStyle), rStyle)
  }
}

let complexRewardPlateCtors = {
  [G_PRIZE_TICKET] = {
    image = @(r, rStyle) mkRewardPlatePrizeTicketImage(r, rStyle, simpleRewardPlateCtors)
    texts = @(_, _) null
  },
  [G_DISCOUNT] = {
    image = @(r, rStyle) mkRewardPlateDiscountImage(r, rStyle, simpleRewardPlateCtors)
    texts = @(_, _) null
  },
}

let rewardPlateCtors = {}.__merge(simpleRewardPlateCtors, complexRewardPlateCtors)

let mkRewardPlateImage = @(r, rStyle) (rewardPlateCtors?[r?.rType] ?? rewardPlateCtors.unknown).image(r, rStyle)
let mkRewardPlateTexts = @(r, rStyle) (rewardPlateCtors?[r?.rType] ?? rewardPlateCtors.unknown).texts(r, rStyle)

let mkRewardPlate = @(r, rStyle, ovr = {}) {
  transform = {}
  children = [
    mkRewardPlateBg(r, rStyle)
    mkRewardPlateImage(r, rStyle)
    mkRewardPlateTexts(r, rStyle)
  ]
}.__update(ovr)

let mkRewardPlateVip = @(r, rStyle, ovr = {}) {
  transform = {}
  children = [
    mkRewardPlateBgVip(r, rStyle)
    mkRewardPlateImage(r, rStyle)
    mkRewardPlateTexts(r, rStyle)
  ]
}.__update(ovr)

function mkRewardPlateWithCorner(r, rStyle, cornerIcon, overlay = null) {
  if (cornerIcon == null && overlay == null)
    return mkRewardPlate(r, rStyle)
  return {
    children = [
      mkRewardPlate(r, cornerIcon == null ? rStyle : { ...rStyle, needShowFlag = false })
      overlay
      cornerIcon
    ]
  }
}

function mkRewardLocked(rStyle, r = null) {
  let { markSize } = rStyle
  let lockImage = Picture($"ui/gameuiskin#lock_icon.svg:{markSize}:{markSize}:P")
  return function() {
    let isCentered = isUnitViewInfo(r, serverConfigs.get())
    return {
      watch = serverConfigs
      size = FLEX
      rendObj = ROBJ_SOLID
      color = 0x60000000
      children = {
        size = markSize
        margin = hdpx(8)
        hplace = isCentered ? ALIGN_CENTER : ALIGN_LEFT
        vplace = isCentered ? ALIGN_CENTER : ALIGN_TOP
        rendObj = ROBJ_IMAGE
        keepAspect = KEEP_ASPECT_FIT
        image = lockImage
      }
    }
  }
}

return {
  REWARD_STYLE_TINY
  REWARD_STYLE_SMALL
  REWARD_STYLE_MEDIUM

  mkRewardDisabledBkg
  mkRewardSearchPlate
  getRewardPlateSize
  mkRewardBorder
  mkRewardPlate
  mkRewardPlateVip
  mkRewardPlateWithCorner
  mkRewardPlateBg
  mkRewardPlateImage
  mkRewardPlateUnknownImage
  mkRewardCurrencyImage
  mkRewardPlateTexts
  mkRewardPlateBlueprintTexts
  mkBlueprintProgress
  mkRewardReceivedMark
  mkRewardFixedIcon
  mkReceivedCounter
  mkRewardLocked
  mkProgressLabel
  mkProgressBar
  mkRewardTextLabel
  mkRewardUnitFlag
  mkRewardFlag

  decoratorIconContentCtors
}
