from "%globalsDarg/darg_library.nut" import *
from "%sqstd/string.nut" import utf8ToUpper
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
import "%appGlobals/pServer/servProfile.nut" as servProfile
from "%rGui/battlePass/bpCardsStyle.nut" import bpCardStyle, bpCardPadding, bpCardGap, bpCardFooterHeight,
  bpCardHeight, bpCardMargin
from "%rGui/components/spinner.nut" import mkSpinnerHideBlock
from "%rGui/components/textButton.nut" import textButtonBattle
from "%rGui/rewards/rewardPlateComp.nut" import mkRewardPlate, mkRewardPlateVip, mkRewardReceivedMark
from "%rGui/rewards/rewardStyles.nut" import REWARD_STYLE_MEDIUM
from "%rGui/rewards/rewardViewInfo.nut" import isSingleViewInfoRewardEmpty, isUnitViewInfo
from "%rGui/style/gradients.nut" import mkColoredGradientY
from "%rGui/style/stdAnimations.nut" import mkPressTransitionScale


let rewardBoxSize = bpCardStyle.boxSize
let emptySlot = { size = array(2, rewardBoxSize) }
let lockedMarkIconSize = [hdpxi(25), hdpxi(32)]
const purchBtnHeight = hdpx(60)

let bgCard = mkColoredGradientY(0xFFC49E4B, 0xFFCB7119)

function [nodiscard] markAvailableReward(slot){
  const defaulScale = 1.25
  let widthScale = (defaulScale - 1) / slot
  return{
    key = {}
    size = FLEX
    hplace = ALIGN_CENTER
    vplace = ALIGN_CENTER
    rendObj = ROBJ_SOLID
    transform = {}
    animations = [
      { prop = AnimProp.opacity, from = 1, to = 0, duration = 1.5, play = true,
        loop = true, easing = OutCubic }
      { prop = AnimProp.scale, from = [1, 1] to = [ 1 + widthScale, defaulScale], duration = 1.5, play = true,
        loop = true,  easing = OutCubic }
    ]
  }
}

let paidMark = {
  size = const [FLEX, hdpx(12)]
  rendObj = ROBJ_SOLID
  color = 0xFFFFDE70
}

let vipMark = paidMark.__merge({ color = 0xFF8307C6 })

let lockedMark = {
  rendObj = ROBJ_IMAGE
  size = lockedMarkIconSize
  hplace = ALIGN_LEFT
  vplace = ALIGN_TOP
  image = Picture($"ui/gameuiskin#lock_icon.svg:{lockedMarkIconSize[0]}:{lockedMarkIconSize[1]}:P")
  margin = hdpx(10)
}

let lockedUnitMark = @() { ...lockedMark(), hplace = ALIGN_CENTER, vplace = ALIGN_CENTER }

let canReceiveMark = @(isBpRewardsInProgress) mkSpinnerHideBlock(isBpRewardsInProgress,
  textButtonBattle(
    utf8ToUpper(loc("btn/receive")),
    null,
    {
      ovr = { size = FLEX, minWidth = null, behavior = null }
      childOvr = fontVeryTiny
    }),
  { size = [FLEX, bpCardFooterHeight], valign = ALIGN_CENTER, halign = ALIGN_CENTER })

let freeMark = {
  size = [FLEX, bpCardFooterHeight]
  padding = [0, 0, 0.3 * bpCardFooterHeight, 0]
  rendObj = ROBJ_IMAGE
  image = Picture($"ui/gameuiskin#bp_progress_icon.svg:{rewardBoxSize}:{bpCardFooterHeight}:P")
  color = 0xAA000000
  halign = ALIGN_CENTER
  valign = ALIGN_CENTER
  children = {
    rendObj = ROBJ_TEXT
    text = utf8ToUpper(loc("shop/free"))
  }.__update(fontVeryTinyAccented)
}

function cardContent(stageInfo, stateFlags, isRewardsInProgress, addChild = null) {
  let { canReceive, viewInfo, isPaid, isReceived, isVip = false } = stageInfo
  let isEmptyReward = Computed(@() viewInfo != null && isSingleViewInfoRewardEmpty(viewInfo, servProfile.get()))
  let isUnitReward = Computed(@() isUnitViewInfo(viewInfo, serverConfigs.get()))
  let mkPlate = @(style) viewInfo == null ? emptySlot
    : isVip ? mkRewardPlateVip(viewInfo, style)
    : mkRewardPlate(viewInfo, style)
  let rewardPlateContent = mkPlate(bpCardStyle)
  let lockedPlateContent = !isReceived && !canReceive ? mkPlate({ ...bpCardStyle, needShowFlag = false }) : null
  let receivedMark = mkRewardReceivedMark(REWARD_STYLE_MEDIUM)
  let canReceiveMarkContent = canReceive ? canReceiveMark(isRewardsInProgress) : null
  return @() {
    watch = [stateFlags, isEmptyReward, isUnitReward]
    children = {
      flow = FLOW_VERTICAL
      gap = bpCardGap
      margin = bpCardPadding
      hplace = ALIGN_CENTER
      vplace = ALIGN_CENTER
      children = [
        {
          halign = ALIGN_CENTER
          valign = ALIGN_CENTER
          children = [
            canReceive ? markAvailableReward(viewInfo?.slots ?? 1) : null
            lockedPlateContent == null || isEmptyReward.get() ? rewardPlateContent : lockedPlateContent
            addChild
            isReceived || isEmptyReward.get() ? receivedMark
              : canReceive ? null
              : isUnitReward.get() ? lockedUnitMark
              : lockedMark
          ]
        }
        canReceive ? canReceiveMarkContent
          : isVip ? vipMark
          : isPaid ? paidMark
          : freeMark
        !isVip ? null : {
          hplace = ALIGN_CENTER
          rendObj = ROBJ_TEXT
          text = loc("battlePass/VIP/mark")
        }.__update(fontSmallShaded)
      ]
    }
    ...mkPressTransitionScale(stateFlags.get())
  }
}

let cardBorder = @(cardWidth, selStage, progress) @() {
  watch = selStage
  size = [cardWidth + 2 * bpCardMargin, bpCardHeight + 2 * bpCardMargin]
  vplace = ALIGN_CENTER
  hplace = ALIGN_CENTER
  rendObj = ROBJ_BOX
  fillColor = 0
  borderWidth = bpCardMargin
  borderColor = progress == selStage.get() ? 0xFFFFFFFF : 0
}

function hoverCard(stateFlags) {
  let hoverGlowImage = Picture("ui/gameuiskin#hovermenu_shop_button_glow.avif")
  return @() {
    watch = stateFlags
    size = FLEX
    rendObj = ROBJ_IMAGE
    image = stateFlags.get() & S_HOVER
      ? hoverGlowImage
      : null
  }
}

return {
  hoverCard
  cardBorder
  cardContent
  freeMark
  canReceiveMark
  lockedMark

  vipMark
  paidMark
  markAvailableReward
  bgCard
  rewardBoxSize
  emptySlot
  lockedMarkIconSize
  purchBtnHeight
}