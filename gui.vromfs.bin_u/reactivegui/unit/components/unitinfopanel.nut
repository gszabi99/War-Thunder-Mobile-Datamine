from "%globalsDarg/darg_library.nut" import *
from "math" import round, abs
from "%appGlobals/itemsState.nut" import itemsCfgByCampaignOrdered
from "%appGlobals/pServer/campaign.nut" import campConfigs
from "%appGlobals/pServer/profile.nut" import hasProfileUnits
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
import "%appGlobals/pServer/servProfile.nut" as servProfile
from "%appGlobals/pServer/slots.nut" import curCampaignSlots
from "%appGlobals/unitConst.nut" import TANK
from "%appGlobals/unitPresentation.nut" import getUnitName, getUnitClassFontIcon
from "%appGlobals/unitTags.nut" import getUnitTagsShop, getUnitTagsCfg
from "%rGui/attributes/attrState.nut" import attrPresets, hasSlotAttrPreset, slotAttrPreset
from "%rGui/components/currencyComp.nut" import mkCurrencyImage, mkCurrencyComp
from "%rGui/components/currencyStyles.nut" import CS_COMMON
from "%rGui/components/gradTexts.nut" import mkGradRank
import "%rGui/components/panelBg.nut" as panelBg
from "%rGui/components/scrollbar.nut" import makeVertScroll
from "%rGui/style/stdColors.nut" import premiumTextColor
from "%rGui/unit/components/unitInfoComps.nut" import mkUnitBonuses, mkUnitDailyLimit, mkBonusTiny, bonusTinySize
from "%rGui/unit/components/unitLevelComp.nut" import mkUnitLevelBlock, levelHolderSize
from "%rGui/unit/components/unitPlateComp.nut" import mkFlagImage
from "%rGui/unit/hangarUnit.nut" import hangarUnit
from "%rGui/unit/unitItemAccess.nut" import isItemAllowedForUnit
from "%rGui/unit/unitStats.nut" import mkUnitStatsCompShort, mkUnitStatsCompFull, armorProtectionPercentageColors,
  avgShellPenetrationMmByRank, addedFromSlot
from "%rGui/unit/unitUtils.nut" import getUnitAnyPrice
from "%rGui/unit/unitsDiscountState.nut" import unitDiscounts
from "%rGui/unitMods/unitModsState.nut" import mkMods
from "types" import Integer, Float, Array


const statsWidth = hdpx(495)
const textColor = 0xFFFFFFFF
const progressBgColor = 0xFF606060
const progressFgColor = 0xFFFFFFFF
const progressFgPositiveColor = 0xFF7BAFFF
const progressFgNegativeColor = 0xFFFF0202
const progressBorderW = hdpx(2)
const progressHt = hdpx(5) + 2 * progressBorderW
const statsGap = hdpx(5)
const statsInsideGap = hdpx(2)

const diffAnimDelay = 0.5
const diffAnimTime = 0.5

let scrollHandlerInfoPanel = ScrollHandler()

let mkText = @(override = {}) {
  color = textColor
  rendObj = ROBJ_TEXT
}.__update(fontVeryTinyAccented, override)

let mkTextArea = @(override = {}) {
  size = FLEX_H
  behavior = Behaviors.TextArea
  color = textColor
  rendObj = ROBJ_TEXTAREA
}.__update(fontVeryTinyAccented, override)

const inlineIconSize = hdpxi(40)
let mkInlineCurrencyIcon = @(currencyId) {
  size = const [ inlineIconSize, FLEX ]
  valign = ALIGN_CENTER
  children = mkCurrencyImage(currencyId, inlineIconSize, {pos = const [ -hdpx(15), ph(8) ]})
}

function mkUnitTitle(unit, override = {}, textOverride = {}, imgOverride = {}) {
  let { isUpgraded = false, isPremium = false } = unit
  let isElite = isUpgraded || isPremium
  let title = {
    rendObj = ROBJ_TEXT
    size = SIZE_TO_CONTENT
    maxWidth = isElite ? hdpx(290) : hdpx(400)
    text = getUnitClassFontIcon(unit) == ""
      ? getUnitName(unit)
      : "  ".concat(getUnitName(unit), getUnitClassFontIcon(unit))
    color = isElite ? premiumTextColor : textColor
    behavior = Behaviors.Marquee
    speed = hdpx(30)
    delay = defMarqueeDelay
  }.__update(fontSmallAccentedShaded, textOverride)
  return !isElite ? title.__update(override)
    : {
        valign = ALIGN_CENTER
        flow = FLOW_HORIZONTAL
        gap = hdpx(20)
        children = [
          {
            size = const [hdpx(90), hdpx(40)]
            rendObj = ROBJ_IMAGE
            keepAspect = KEEP_ASPECT_FIT
            vplace = ALIGN_BOTTOM
            image = Picture("ui/gameuiskin#icon_premium.svg")
          }.__update(imgOverride)
          title
        ]
      }.__update(override)
}

let diffProgress = @(width, posX, pivotX, color) {
  size = [width, FLEX]
  pos = [posX, FLEX]
  rendObj = ROBJ_SOLID
  color = 0
  transform = { pivot = [pivotX, 0] }
  animations = [
    { prop = AnimProp.scale, from = [1.0, 1.0], to = [0.0, 1.0],
      delay = diffAnimDelay, duration = diffAnimTime, easing = InOutQuad, play = true }
    { prop = AnimProp.color, from = color, to = color,
      duration = diffAnimDelay + diffAnimTime, play = true }
  ]
}

function setScrollStr(text){
  return{
    maxWidth = hdpx(350)
    text = text
    behavior = Behaviors.Marquee
    speed = hdpx(30)
    delay = defMarqueeDelay
  }
}

function mkStatRow(data, prevProgress) {
  let { header = null, value = null, progress = null,
    progressColor = null, uid = null, isMultiline = false, progressAttr = 0 } = data
  let progressAttrDiff = progress == null || progressAttr == 0 ? 0 : abs(progress - progressAttr)
  return {
    size = FLEX_H
    flow = FLOW_VERTICAL
    gap = statsInsideGap
    children = [
      {
        size = FLEX_H
        valign = ALIGN_BOTTOM
        children = [
          isMultiline ? mkTextArea({ text = header }) : mkText(setScrollStr(header))
          mkTextArea({ text = value, halign = ALIGN_RIGHT })
        ]
      }
      progress == null ? null
        : {
            key = $"{uid}{progress}"
            size = const [FLEX, progressHt]
            padding = progressBorderW
            rendObj = ROBJ_BOX
            fillColor = progressBgColor
            borderColor = 0xFF000000
            borderWidth = progressBorderW
            children = [
              {
                size = [pw(progress * 100), FLEX]
                rendObj = ROBJ_SOLID
                color = progressColor ?? progressFgColor
              },
              (prevProgress ?? progress) == progress ? null
                : prevProgress > progress
                  ? diffProgress(pw((prevProgress - progress) * 100), pw(progress * 100), 0.0, progressFgNegativeColor)
                : diffProgress(pw((progress - prevProgress) * 100), pw(prevProgress * 100), 1.0, progressFgPositiveColor),
              progressAttrDiff == 0 ? null
                : {
                    size = [pw(progressAttrDiff * 100), FLEX]
                    pos = [pw((progress - progressAttrDiff) * 100), FLEX]
                    rendObj = ROBJ_SOLID
                    color = addedFromSlot
                  }
            ]
          }
    ].filter(@(v) v != null)
  }
}

let unitStatsBlock = @(unitStats, prevStats) function() {
  let prev = (prevStats ?? {}).reduce(function(res, s) {
    res[s.uid] <- s.progress
    return res
  }, {})
  return {
    size = const [statsWidth, SIZE_TO_CONTENT]
    flow = FLOW_VERTICAL
    gap = statsGap
    children = unitStats.map(@(s) mkStatRow(s, prev?[s.uid]))
  }
}

const armorIconSize = hdpxi(23)
let armorIconView = @(image) {
  size = const [armorIconSize, armorIconSize]
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#{image}.svg:{armorIconSize}:{armorIconSize}:P")
}
let iconsView = {
  size = FLEX_H
  rendObj = ROBJ_BOX
  flow = FLOW_HORIZONTAL
  halign = ALIGN_RIGHT
  children = [
    armorIconView("stats_icon_shield")
    armorIconView("stats_icon_arrow")
    armorIconView("stats_icon_shield_broken")
  ]
}

let mkArmorText = @(needLabels, id) {
    size = FLEX_H
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    halign = ALIGN_LEFT
    children = [
      mkText({ text = needLabels
        ? "".concat(loc($"stats/{id}"), loc("ui/comma"), loc("measureUnits/mm"))
        : loc($"stats/{id}") })
      iconsView
    ]
  }

function mkArmorRow(id, percentValsP3, avgShellPenetration, width) {
  if (percentValsP3 == null)
    return null
  let { x, y, z } = percentValsP3
  let percentsList = [ x, y, z ]
  let needLabels = avgShellPenetration != null

  let cfg = percentsList.map(@(v, idx) v == 0 ? null : {
    value = v
    barElem = {
      size = [ pw(v * 100), progressHt - 2 * progressBorderW ]
      rendObj = ROBJ_SOLID
      color = armorProtectionPercentageColors[idx]
    }
    labelElem = !needLabels ? null : mkText({
      text = avgShellPenetration?[idx]
      color = textColor
    })
  }).filter(@(v) v != null)

  if (needLabels) {
    let totalBars = cfg.len()
    let totalW = width - 2 * progressBorderW
    const minGap = hdpx(10)
    foreach (idx, v in cfg) {
      let barW = round(v.get() * totalW)
      let barX = cfg.reduce(@(sum, vv, i) (i < idx) ? (sum + vv.barW) : sum, 0)
      let labelW = calc_comp_size(v.labelElem)[0]
      let labelX = barX + (barW - labelW) / 2
      v.__update({ barW, barX, labelW, labelX })
    }
    foreach (idx in [ totalBars - 1, 0 ]) {
      let v = cfg?[idx]
      if (v == null)
        continue
      let { barW, labelW } = v
      if (labelW > barW)
        v.labelX = idx == 0 ? 0 : (totalW - labelW)
    }
    for (local idx = 1; idx < totalBars - 1; idx++) {
      let v = cfg[idx]
      let { labelW, labelX } = v
      let prev = cfg[idx - 1]
      let next = cfg[idx + 1]
      let minX = prev.labelX + prev.labelW + minGap
      let maxX = next.labelX - minGap - labelW
      if (minX <= maxX)
        v.labelX = clamp(labelX, minX, maxX)
    }
    foreach (v in cfg)
      v.labelElem.pos <- [ v.labelX, 0 ]
  }

  return {
    size = FLEX_H
    flow = FLOW_VERTICAL
    gap = statsInsideGap
    children = [
      mkArmorText(needLabels, id)
      !needLabels ? null : {
        size = FLEX_H
        padding = const [ 0, progressBorderW ]
        children = cfg.map(@(v) v.labelElem)
      }
      {
        size = FLEX_H
        padding = progressBorderW
        rendObj = ROBJ_BOX
        fillColor = progressBgColor
        borderColor = 0xFF000000
        borderWidth = progressBorderW
        flow = FLOW_HORIZONTAL
        children = cfg.map(@(v) v.barElem)
      }
    ]
  }
}

function unitArmorBlock(unit, needLabels) {
  if (unit.unitType != TANK)
    return null
  let shopCfg = getUnitTagsShop(unit.name)
  let avgShellPenetration = needLabels
    ? avgShellPenetrationMmByRank?[unit.mRank - 1]
    : null
  return {
    size = const [statsWidth, SIZE_TO_CONTENT]
    margin = const [ statsGap, 0, 0, 0 ]
    gap = statsGap
    flow = FLOW_VERTICAL
    children = [ "armorThicknessFront", "armorThicknessSide" ]
      .map(@(id) mkArmorRow(id, shopCfg?[id], avgShellPenetration, statsWidth))
  }
}

function unitPriceBlock(unit) {
  let { isUpgraded = false, isPremium = false, campaign = null, name = null } = unit
  if (isUpgraded || isPremium)
    return null
  let price = Computed(@() getUnitAnyPrice(unit, unitDiscounts.get()))
  let priceLabel = mkText({ text = loc("unitsTree/purchasePrice"), size = FLEX_H })
  let priceCurrencyStyle = CS_COMMON.__merge({
    iconSize = bonusTinySize
    fontStyle = fontVeryTinyAccented
    iconGap = hdpx(6)
  })
  return @() price.get()?.price && name not in hasProfileUnits.get() && campaign in serverConfigs.get()?.unitTreeNodes
    ? {
        watch = [serverConfigs, hasProfileUnits, price]
        size = const [statsWidth, SIZE_TO_CONTENT]
        margin = const [statsGap, 0, 0, 0]
        flow = FLOW_HORIZONTAL
        children = [
          priceLabel
          mkCurrencyComp(price.get().price, price.get().currencyId, priceCurrencyStyle)
        ]
      }
    : { watch = [serverConfigs, hasProfileUnits, price] }
}

let mkConsumableRow = @(id, value) {
  size = FLEX_H
  valign = ALIGN_CENTER
  children = [
    mkText({ text = loc($"consumable/cost/{id}") })
    {
      size = SIZE_TO_CONTENT
      hplace = ALIGN_RIGHT
      valign = ALIGN_CENTER
      flow = FLOW_HORIZONTAL
      gap = hdpx(10)
      children = [
        mkInlineCurrencyIcon(id)
        mkText({ text = value })
      ]
    }
  ]
}

let unitConsumablesBlock = @(unit, itemsList) {
  size = const [statsWidth, SIZE_TO_CONTENT]
  margin = const [ statsGap, 0, 0, 0 ]
  gap = statsGap + statsInsideGap + progressHt
  flow = FLOW_VERTICAL
  children = itemsList
    .filter(@(cfg) (cfg?.itemsPerUse != 1) && isItemAllowedForUnit(cfg.name, unit.name))
    .map(@(itemCfg)
      mkConsumableRow(itemCfg.name, (itemCfg?.itemsPerUse ?? 0) > 0 ? itemCfg.itemsPerUse : unit.itemsPerUse))
}

let unitClassBlock = @(unit) {
  size = const [statsWidth, SIZE_TO_CONTENT]
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  children = [
    {
      size = FLEX_H
      children = {
        rendObj = ROBJ_TEXT
        text = loc("attrib_section/unit_type")
      }.__update(fontVeryTinyAccented)
    }
    {
      flow = FLOW_HORIZONTAL
      valign = ALIGN_CENTER
      gap = hdpx(6)
      children = [
        unit?.unitClass != null
          ? {
              rendObj = ROBJ_TEXT
              text = loc($"type/{unit.unitClass}")
            }.__update(fontVeryTinyAccented)
          : null
        {
          rendObj = ROBJ_TEXT
          text = getUnitClassFontIcon(unit)
          color = textColor
        }.__update(fontSmallAccentedShaded)
      ]
    }
  ]
}

function unitMRankBlock(unit) {
  let { mRank = null, name = "", country = "" } = unit
  if (!mRank || mRank <= 0)
    return null
  let countryId = getUnitTagsCfg(name)?.operatorCountry ?? country

  return {
    size = const [statsWidth, SIZE_TO_CONTENT]
    flow = FLOW_HORIZONTAL
    valign = ALIGN_CENTER
    children = [
      {
        size = FLEX_H
        flow = FLOW_HORIZONTAL
        valign = ALIGN_CENTER
        gap = hdpx(10)
        children = [
          countryId ? mkFlagImage(countryId, hdpxi(30)) : null
          {
            rendObj = ROBJ_TEXT
            text = loc("attrib_section/mRank")
          }.__update(fontVeryTinyAccented)
        ]
      }
      mkGradRank(mRank)
    ]
  }
}

let unitRewardsBlock = @(unit, title) {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  size = const [ statsWidth, hdpx(40) ]
  children = [
    {
      margin = const [ 0, hdpx(10), 0, 0 ]
      rendObj = ROBJ_TEXT
      text = title
      size = FLEX_H
      behavior = Behaviors.Marquee
      delay = defMarqueeDelay
      speed = hdpx(50)
    }.__update(fontVeryTinyAccented)
    mkUnitBonuses(unit, {}, mkBonusTiny)
  ]
}

let unitRewardsDailyBlock = @(unit, title) unit?.dailyGoldLimit == 0 ? null : {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  size = const [ statsWidth, hdpx(40) ]
  children =  [
    {
      margin = const [ 0, hdpx(10), 0, 0 ]
      rendObj = ROBJ_TEXT
      text =  title
      size = FLEX_H
      behavior = Behaviors.Marquee
      delay = defMarqueeDelay
      speed = hdpx(50)
    }.__update(fontVeryTinyAccented)
    mkUnitDailyLimit(unit, Computed(@() servProfile.get()?.unitsGold[unit.name]), {})
  ]
}

let unitHeaderBlock = @(unit, unitTitleCtor) @(){
  hplace = ALIGN_RIGHT
  minWidth = statsWidth
  padding = hdpx(10)
  children = [
    {
      margin =[hdpx(5), 0, 0, levelHolderSize]
      pos = const [0, -hdpx(20)]
      children = unitTitleCtor(unit)
    }
    mkUnitLevelBlock(unit)
  ]
}

local lastUnitStats = null

let mkAttrLevels = @(unit) Computed(@() hasSlotAttrPreset.get()
    ? curCampaignSlots.get()?.slots.findvalue(@(slot) slot.name == unit.get()?.name)?.attrLevels ?? {}
  : !unit.get()?.isPremium && !unit.get()?.isUpgraded
    ? unit.get()?.attrLevels ?? {}
  : (attrPresets.get()?[unit.get()?.attrPreset] ?? {}).reduce(function(res, v) {
      res[v.id] <- v.attrList.reduce(function(acc, a) {
        acc[a.id] <- a.levelCost.len()
        return acc
      }, {})
      return res
    }, {}))

let mkAttrPreset = @(unit) Computed(@() hasSlotAttrPreset.get()
  ? attrPresets.get()?[slotAttrPreset.get()]
  : attrPresets.get()?[unit.get()?.attrPreset])

let isNumeric = @(v) v instanceof Integer || v instanceof Float
let notNumericToZero = @(v) isNumeric(v) ? v : 0

function calcPadding(c) {
  let { padding = 0 } = c
  return isNumeric(padding) ? padding * 2
    : padding instanceof Array ? notNumericToZero(padding?[1]) + notNumericToZero(padding?[3] ?? padding?[1])
    : 0
}

function unitInfoPanel(ovr = {}, headerCtor = mkUnitTitle, unit = hangarUnit, bg = panelBg) {
  let attrPreset = mkAttrPreset(unit)
  let attrLevels = mkAttrLevels(unit)
  let availableMods = mkMods(unit)
  let headerSpacer = { size = const [0, hdpx(15)] }
  return function() {
    if (unit.get() == null)
      return { watch = unit }

    let prevStats = lastUnitStats
    let unitStats = mkUnitStatsCompShort(unit.get(), attrLevels.get(), attrPreset.get(), availableMods.get())
    lastUnitStats = unitStats

    let children = {
      flow = FLOW_VERTICAL
      halign = ALIGN_RIGHT
      children = [
        unitHeaderBlock(unit.get(), headerCtor)
        headerSpacer
        unitClassBlock(unit.get())
        unitMRankBlock(unit.get())
        unitRewardsBlock(unit.get(), loc("attrib_section/battleRewards"))
        unit.get()?.isUpgraded || unit.get()?.isPremium || !unit.get()?.isUpgradeable
          ? null
          : unitRewardsBlock(unit.get().__merge(campConfigs.get()?.gameProfile.upgradeUnitBonus ?? {}
            const { isUpgraded = true }), loc("attrib_section/upgradeBattleRewards"))
        unit.get()?.isUpgraded || unit.get()?.isPremium
          ? unitRewardsDailyBlock(unit.get(), loc("attrib_section/battleRewardsDaylyLimit"))
          : null
        unitStatsBlock(unitStats, prevStats)
        unitArmorBlock(unit.get(), false)
        unitPriceBlock(unit.get())
      ]
    }

    let res = bg.__merge(
      {
        watch = [unit, attrLevels, attrPreset, availableMods]
        children = children
      },
      ovr)

    let maxHeight = ovr?.maxHeight ?? bg?.maxHeight
    if (isNumeric(maxHeight)) {
      let height = calc_comp_size(res.__merge(const { maxHeight = null }))[1]
      if (height > maxHeight) {
        let { onClick = null, behavior = null } = ovr
        res.children = makeVertScroll(
          children.__merge((onClick != null && behavior != null)
            ? { onClick, behavior }
            : {}),
          {
            size = [SIZE_TO_CONTENT, maxHeight - calcPadding(res)],
            isBarOutside = true
          })
        res.stopMouse <- true
      }
    }

    return res
  }
}

function unitInfoPanelFull(unit = hangarUnit, ovr = {}) {
  let attrPreset = mkAttrPreset(unit)
  let attrLevels = mkAttrLevels(unit)
  let availableMods = mkMods(unit)
  return function() {
    if (unit.get() == null)
      return { watch = unit }

    let prevStats = lastUnitStats
    let unitStats = mkUnitStatsCompFull(unit.get(), attrLevels.get(), attrPreset.get(), availableMods.get())
    lastUnitStats = unitStats

    return {
      watch = [ unit, itemsCfgByCampaignOrdered, attrPreset, attrLevels, campConfigs, availableMods ]
      size = FLEX_V
      children = unit.get() == null ? null
        : makeVertScroll(
            {
              flow = FLOW_VERTICAL
              children = [
                unitClassBlock(unit.get())
                unitMRankBlock(unit.get())
                unitRewardsBlock(unit.get(), loc("attrib_section/battleRewards"))
                unit.get()?.isUpgraded || unit.get()?.isPremium || !unit.get()?.isUpgradeable
                  ? null
                  : unitRewardsBlock(unit.get().__merge(campConfigs.get()?.gameProfile.upgradeUnitBonus ?? {}
                    const { isUpgraded = true }), loc("attrib_section/upgradeBattleRewards"))
                unit.get()?.isUpgraded || unit.get()?.isPremium
                  ? unitRewardsDailyBlock(unit.get(), loc("attrib_section/battleRewardsDaylyLimit"))
                  : null
                unitStatsBlock(unitStats, prevStats)
                unitArmorBlock(unit.get(), false)
                unitConsumablesBlock(unit.get(), itemsCfgByCampaignOrdered.get()?[unit.get()?.campaign] ?? [])
              ]
            },
            const { size = FLEX_V, isBarOutside = true })
    }.__update(ovr)
  }
}

return {
  unitInfoPanel
  unitInfoPanelFull
  mkUnitTitle
  statsWidth
  scrollHandlerInfoPanel
}
