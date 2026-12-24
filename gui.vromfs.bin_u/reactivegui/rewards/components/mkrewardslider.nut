from "%globalsDarg/darg_library.nut" import *
from "%darg/helpers/bitmap.nut" import mkBitmapPictureLazy
from "%rGui/rewards/rewardStyles.nut" import getRewardPlateSize, rewardTicketDefaultSlots
from "%rGui/style/gradients.nut" import mkGradientCtorDoubleSideX, simpleVerGrad


const defColor = 0xFFFFFFFF
const secondaryColor = 0xFFC5C5C5
const pointSize = hdpx(11)
const timeToDelay = 5.0
const durationTime = 0.5
const periodTime = durationTime + timeToDelay

let mkSliderPoint = @(isActive) {
  rendObj = ROBJ_IMAGE
  size = const [pointSize, pointSize]
  image = Picture($"ui/gameuiskin#circle.svg:{pointSize}:{pointSize}:P")
  color = isActive ? defColor : secondaryColor
}

let mkRewardPlateBg = @(size) {
  size
  rendObj = ROBJ_BOX
  fillColor = 0xFFB9B9B9
  children = {
    size = FLEX
    halign = ALIGN_CENTER
    valign = ALIGN_CENTER
    rendObj = ROBJ_IMAGE
    image = simpleVerGrad
    padding = hdpx(3)
    color = 0xFFEEEEEE
    children = {
      size = FLEX
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#offer_item_slot_bg.avif")
    }
  }
}

function mkRewardSlider(rewards, rewardCtors, onClick, rStyle = {}) {
  let activeSlideIdx = Watched(0)

  let slidesCount = rewards.len()
  let size = getRewardPlateSize(rewardTicketDefaultSlots, rStyle)
  let containerMask = mkBitmapPictureLazy(size[0], 4, mkGradientCtorDoubleSideX(0, defColor, 0))

  let mkRewardPlateImage = @(r, rewardStyle) (rewardCtors?[r?.rType] ?? rewardCtors.unknown).image(r, rewardStyle)
  let mkRewardPlateTexts = @(r, rewardStyle) (rewardCtors?[r?.rType] ?? rewardCtors.unknown).texts(r, rewardStyle)

  let mkRewardPlate = @(r, rewardStyle) {
    transform = {}
    children = [
      mkRewardPlateBg(size)
      mkRewardPlateImage(r, rewardStyle)
      mkRewardPlateTexts(r, rewardStyle)
    ]
  }

  let row = rewards.map(@(rInfo) {
    size
    children = mkRewardPlate(rInfo, rStyle)
  })
  if (slidesCount > 1)
    row.append(clone row[0])

  function mkAnimations() {
    if (slidesCount < 2)
      return []

    let animations = []
    let trigger = {}
    for (local i = 0; i < slidesCount; i++) {
      let nextIdx = (i + 1) % slidesCount
      let fromPos = [-size[0] * i, 0]
      let toPos = [-size[0] * (i + 1), 0]
      let delay = i * periodTime

      animations.append({
        prop = AnimProp.translate
        from = fromPos
        to = toPos
        duration = durationTime
        delay
        easing = InQuad
        play = true
        trigger
        onFinish = @() activeSlideIdx.set(nextIdx)
      })
      animations.append({
        prop = AnimProp.translate
        from = toPos
        to = toPos
        duration = timeToDelay
        delay = delay + durationTime
        play = true
        trigger
        onFinish = nextIdx == 0 ? @() anim_start(trigger) : null
      })
    }
    return animations
  }

  return {
    size
    halign = ALIGN_LEFT
    rendObj = ROBJ_MASK
    image = containerMask()
    clipChildren = true
    behavior = Behaviors.Button
    onClick
    sound = { click = "click" }
    children = [
      {
        key = {}
        flow = FLOW_HORIZONTAL
        transform = {}
        animations = mkAnimations()
        children = row
      }
      @() {
        watch = activeSlideIdx
        size = FLEX
        valign = ALIGN_BOTTOM
        halign = ALIGN_CENTER
        flow = FLOW_HORIZONTAL
        gap = hdpx(8)
        padding = hdpx(5)
        children = rewards.map(@(_, idx) mkSliderPoint(activeSlideIdx.get() == idx))
      }
    ]
  }
}

return { mkRewardSlider }
