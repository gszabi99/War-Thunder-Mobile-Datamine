from "%globalsDarg/darg_library.nut" import *
from "%sqstd/string.nut" import utf8ToUpper, toIntegerSafe
from "%darg/helpers/bitmap.nut" import mkBitmapPicture
from "%appGlobals/config/clanPresentation.nut" import getGradeIcon
from "%appGlobals/timeToText.nut" import secondsToHoursOrSimpleString
from "%appGlobals/userstats/serverTime.nut" import serverTime
from "%rGui/style/gradients.nut" import mkGradientCtorDoubleSideX, gradTexSize
from "%rGui/style/stdColors.nut" import commonTextColor


let lineGradientHor = mkBitmapPicture(4, gradTexSize, mkGradientCtorDoubleSideX(0, 0x80777777, 0.25))

let separator = {
  size = const [FLEX, hdpx(2)]
  rendObj = ROBJ_IMAGE
  image = lineGradientHor
}

let divider = {
  size = const [FLEX, hdpxi(2)]
  rendObj = ROBJ_SOLID
  color = 0xFF9FA7AF
}

let clanScrollBarStyle = @[pure, nodiscard](hasScroll) !hasScroll ? {}
  : {
      pos = const [hdpx(10), 0]
      rendObj = ROBJ_SOLID
      color = 0xC0000000
    }

function mkButtonText(val, cfg = {}, toUpper = true) {
  let txt = loc(cfg?.valToString(val) ?? val ?? "")
  return toUpper ? utf8ToUpper(txt) : txt
}

let mkGradeIcon = @(grade, size) {
  size
  rendObj = ROBJ_IMAGE
  keepAspect = KEEP_ASPECT_FIT
  image = Picture($"{getGradeIcon(grade)}:{size}:P")
}

function [pure, nodiscard] maskToCampaigns(maskStr, campaignCfg) {
  let mask = toIntegerSafe(maskStr, 0, false)
  let res = []

  foreach (campaignName, data in campaignCfg) {
    let bit = data?.bit ?? 0
    if (bit != 0 && (mask & bit) == bit)
      res.append(campaignName)
  }

  return res
}

let mkSectionText = @(text, ovr = {}) {
  size = FLEX_H
  halign = ALIGN_CENTER
  rendObj = ROBJ_TEXT
  text = utf8ToUpper(text)
  color = commonTextColor
}.__update(fontTinyAccentedShaded, ovr)

let mkClanWarTextBlock = @(text, ovr = {}) {
  size = FLEX_H
  rendObj = ROBJ_TEXTAREA
  behavior = Behaviors.TextArea
  halign = ALIGN_CENTER
  text
  ...fontMediumShaded
  ...ovr
}

let getLoadFailedText = @() $"{loc("failed_to_load_data")} {loc("try_again_later")}"

let mkClanWarTimerLabel = @(text) {
  rendObj = ROBJ_TEXT
  text
  ...fontTiny
}

function mkClanWarTimer(endTimeW, isActiveW, activeLocId, breakLocId, mkText = mkClanWarTimerLabel) {
  let timerText = Computed(function() {
    let timeLeft = (endTimeW.get() ?? 0) - serverTime.get()
    return timeLeft <= 0 ? null
      : loc(isActiveW.get() ? activeLocId : breakLocId, { time = secondsToHoursOrSimpleString(timeLeft) })
  })
  return @() {
    ...mkText(timerText.get())
    watch = timerText
  }
}

return {
  separator
  divider
  clanScrollBarStyle
  mkButtonText
  mkSectionText
  mkGradeIcon
  maskToCampaigns
  mkClanWarTextBlock
  getLoadFailedText
  mkClanWarTimer
}
