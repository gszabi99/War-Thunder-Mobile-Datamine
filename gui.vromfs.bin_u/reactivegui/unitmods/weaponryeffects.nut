from "string" import format
from "%globalsDarg/darg_library.nut" import *
from "%sqstd/math.nut" import round_by_value, PI, fabs
from "%sqstd/string.nut" import floatToStringRounded
from "%rGui/style/stdColors.nut" import textColor, badTextColor, goodTextColor


const KGF_TO_NEWTON = 9.807

const GOOD_COLOR = goodTextColor
const BAD_COLOR = badTextColor
const NEUTRAL_COLOR = textColor

let presetsList = {
  SPEED = {
    measureType = "kmh"
    validateValue = @(value) fabs(value) * 3.6 > 0.1 ? value * 3.6 : null
    presize = 0.1
  }
  CLIMB_SPEED = {
    measureType = "metersPerSecond_climbSpeed"
    validateValue = @(value) fabs(value) > 0.1 ? value : null
  }
  PERCENT_FLOAT = {
    measureType = "percent"
    validateValue = @(v) 100.0 * v
  }
}

let getMeasureText = @(mType, mSeparate)
  mType == "" ? "" : "".concat(mSeparate, loc($"measureUnits/{mType}"))

let getTextColor = @(shouldColorize, isInverted, val)
  !shouldColorize ? NEUTRAL_COLOR
    : ((val < 0) == isInverted) ? GOOD_COLOR
    : BAD_COLOR

let effectTypeTemplate = {
  measureType = ""
  measureSeparate = " "
  presize = 1
  shouldColorByValue = true
  isInverted = false

  validateValue = @(value) fabs(value) <= (this.presize * 0.5) ? 0 : value

  function valueToString(value) {
    let res = "".concat(
      floatToStringRounded(round_by_value(value, this.presize), this.presize),
      getMeasureText(this.measureType, this.measureSeparate)
    )

    return colorize(getTextColor(this.shouldColorByValue, this.isInverted, value), value > 0 ? $"+{res}" : res)
  }

  function getText(arcadeEffects) {
    let rawValue = arcadeEffects?[this.id]
    if (rawValue == null || rawValue == 0)
      return null

    let value = this.validateValue(rawValue)
    if (value == null || fabs(value) <= (this.presize * 0.5))
      return null

    let locId = $"modification/{this.id}_change"
    return format(loc(locId), this.valueToString(value))
  }
}

let initType = @(cfg) {
  ...effectTypeTemplate
  ...cfg
  ...presetsList?[cfg?.preset]
}

let effectTypes = [
  { id = "mass", measureType = "kg", isInverted = true, presize = 0.1
    validateValue = @(value) fabs(value) > 0.5 ? value : null
  }
  { id = "oswalds", measureType = "percent", presize = 0.001 }
  { id = "cdMinFusel", measureType = "percent", presize = 0.01, isInverted = true }
  { id = "cdMinTail", measureType = "percent", presize = 0.01, isInverted = true }
  { id = "cdMinWing", measureType = "percent", presize = 0.01, isInverted = true }

  { id = "ailThrSpd", preset = "SPEED" }
  { id = "ruddThrSpd", preset = "SPEED" }
  { id = "elevThrSpd", preset = "SPEED" }

  { id = "horsePowers", measureType = "hp", presize = 0.1 }
  { id = "thrust", measureType = "kgf", presize = 0.1
    validateValue = @(value) value / KGF_TO_NEWTON
  }
  { id = "cdParasite", isInverted = true, presize = 0.00001 }
  { id = "speed", preset = "SPEED" }
  { id = "climb", preset = "CLIMB_SPEED" }
  { id = "roll", measureType = "deg_per_sec", measureSeparate = "", presize = 0.1 }
  { id = "virage", measureType = "seconds", isInverted = true, presize = 0.1
    validateValue = @(value) fabs(value) < 20.0 ? value : null
  }
  { id = "blackoutG", measureType = "", presize = 0.01 }
  { id = "redoutG", measureType = "", presize = 0.01, isInverted = true }

  
  { id = "turnTurretSpeedK", preset = "PERCENT_FLOAT" }
  { id = "gunPitchSpeedK", preset = "PERCENT_FLOAT" }
  { id = "maxInclination", measureType = "deg", measureSeparate = "",
    validateValue = @(value) value * 180.0 / PI
  }
  { id = "maxDeltaAngleK", preset = "PERCENT_FLOAT", isInverted = true }
  { id = "maxDeltaAngleVerticalK", preset = "PERCENT_FLOAT", isInverted = true }
  { id = "maxBrakeForceK", preset = "PERCENT_FLOAT" }
  { id = "suspensionDampeningForceK", preset = "PERCENT_FLOAT" }
  { id = "timeToBrake", measureType = "seconds", isInverted = true, presize = 0.1 }
  { id = "distToBrake", measureType = "meters_alt", isInverted = true, presize = 0.1 }
  { id = "trackFricFrontalK", preset = "PERCENT_FLOAT" }
  { id = "accelTime", measureType = "seconds", isInverted = true, presize = 0.1 }
  { id = "partHpMult", preset = "PERCENT_FLOAT" }
  { id = "viewDist", preset = "PERCENT_FLOAT" }
  { id = "reloadTime", measureType = "seconds", isInverted = true, presize = 0.1 }
  { id = "healingTimeMultiplier", preset = "PERCENT_FLOAT" }
  { id = "repairSpeedMultiplier", preset = "PERCENT_FLOAT" }
  { id = "extinguisherReductionTime", measureType = "seconds", presize = 0.1, isInverted = true }

  
  { id = "waterMassVelTime", measureType = "seconds", isInverted = true, presize = 0.1 }
  { id = "mainSpeedYawK", preset = "PERCENT_FLOAT" }
  { id = "mainSpeedPitchK", preset = "PERCENT_FLOAT" }
  { id = "auxSpeedYawK", preset = "PERCENT_FLOAT" }
  { id = "auxSpeedPitchK", preset = "PERCENT_FLOAT" }
  { id = "aaSpeedYawK", preset = "PERCENT_FLOAT" }
  { id = "aaSpeedPitchK", preset = "PERCENT_FLOAT" }
  { id = "shipDistancePrecision",  measureType = "percent", validateValue = @(value) - 100.0 * value }
  { id = "turnRadius", preset = "PERCENT_FLOAT", isInverted = true }
  { id = "turnTime", preset = "PERCENT_FLOAT", isInverted = true }
  { id = "distToLiveTorpedo", measureType = "meters_alt" }
  { id = "maxSpeedInWaterTorpedo", measureType = "metersPerSecond_climbSpeed" }
  { id = "diveDepthTorpedo", measureType = "meters_alt", shouldColorByValue = false }
  { id = "reverseSpeed", preset = "SPEED" }
  { id = "timeToMaxSpeed", measureType = "seconds", isInverted = true, presize = 0.1 }
  { id = "timeToMaxReverseSpeed", measureType = "seconds", isInverted = true, presize = 0.1 }
].map(initType)

let startTab = "".join(array(4, nbsp))

function getWeaponryEffectsText(arcadeEffects) {
  if (arcadeEffects == null)
    return null

  let rows = []
  foreach (effectType in effectTypes) {
    let text = effectType.getText(arcadeEffects)
    if (text != null)
      rows.append(text)
  }
  if (rows.len() == 0)
    return null
  rows.insert(0, $"{loc("modifications/specs_change")}{loc("ui/colon")}")
  return $"\n{startTab}".join(rows)
}

return getWeaponryEffectsText
