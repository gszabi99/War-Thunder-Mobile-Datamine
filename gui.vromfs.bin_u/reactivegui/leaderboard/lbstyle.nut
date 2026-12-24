from "%globalsDarg/darg_library.nut" import *
from "%rGui/battlePass/passPkg.nut" import bottomPanelH
from "%rGui/rewards/rewardStyles.nut" import REWARD_STYLE_TINY
from "%rGui/style/gamercardStyle.nut" import gamercardHeight


const participationBgSizeMul = 1.4
const campaignIconSizeMul = 0.3
let lbHeaderHeight = gamercardHeight
const lbVGap = hdpx(10)
const lbTableBorderWidth = hdpxi(4)
let lbHeaderRowHeight = evenPx(60)
let lbRowHeight = evenPx(60)
let lbDotsRowHeight = lbRowHeight / 2
let lbTableHeightBase = saSize[1] - lbHeaderHeight - 2 * lbVGap - bottomPanelH
let lbPageRows = (lbTableHeightBase - lbHeaderRowHeight - lbTableBorderWidth - lbDotsRowHeight).tointeger() / lbRowHeight -1
let lbTableHeight = lbHeaderRowHeight + lbTableBorderWidth + lbDotsRowHeight + (lbPageRows + 1) * lbRowHeight
let lbPageRowsNoDots = (lbTableHeightBase - lbHeaderRowHeight - lbTableBorderWidth).tointeger() / lbRowHeight
let lbTableHeightNoDots = lbHeaderRowHeight + lbTableBorderWidth + lbPageRowsNoDots * lbRowHeight

let defRewardStyle = REWARD_STYLE_TINY
let lbRewardsPerRow = isWidescreen ? 6 : 5
let lbRewardRowHeightBase = (lbDotsRowHeight + 11 * lbRowHeight) / (isWidescreen ? 5 : 6)

let countRewardsGap = @(rStyle) lbTableBorderWidth >= rStyle.boxGap ? rStyle.boxGap
  : clamp((lbRewardRowHeightBase - rStyle.boxSize) / 2, lbTableBorderWidth, rStyle.boxGap)

let lbRewardsGap = countRewardsGap(defRewardStyle)
let lbRewardRowPadding = lbRewardsGap
let lbRewardsBlockWidth = defRewardStyle.boxSize * lbRewardsPerRow + lbRewardsGap * (lbRewardsPerRow - 1)
  + 2 * lbTableBorderWidth + 2 * lbRewardRowPadding

let mkBaseImgCtor = @(image) @(_, size) {
  size
  rendObj = ROBJ_IMAGE
  keepAspect = true
  image = Picture($"ui/gameuiskin#{image}:{size}:P")
}

let prizeIconCtors = [
  mkBaseImgCtor("leaderboard_trophy_01.avif")
  mkBaseImgCtor("leaderboard_trophy_02.avif")
  mkBaseImgCtor("leaderboard_trophy_03.avif")
  mkBaseImgCtor("leaderboard_trophy_04.avif")
  mkBaseImgCtor("leaderboard_trophy_05.avif")
  function(campaign, size) {
    if (campaign == null)
      return mkBaseImgCtor("leaderboard_trophy_06.avif")(campaign, size)
    let bgSize = (size * participationBgSizeMul).tointeger()
    let campIconSize = (bgSize * campaignIconSizeMul).tointeger()
    return {
      size
      valign = ALIGN_CENTER
      halign = ALIGN_CENTER
      children = [
        mkBaseImgCtor("participation_bg.avif")(campaign, bgSize)
        mkBaseImgCtor($"league_badge_silver_{campaign}.avif")(campaign, campIconSize)
      ]
    }
  }
]

const rowBgOddColor = 0x60000000
const rowBgEvenColor = 0x60141414
const rowBgMyOddColor = 0x600A2630
const rowBgMyEvenColor = 0x60104051

return {
  rowBgOddColor
  rowBgEvenColor
  rowBgMyOddColor
  rowBgMyEvenColor
  getRowBgColor = @(isOdd, isMy)
    isOdd ? (isMy ? rowBgMyOddColor  : rowBgOddColor)
          : (isMy ? rowBgMyEvenColor : rowBgEvenColor)

  lbHeaderHeight
  lbVGap
  lbTableHeight
  lbHeaderRowHeight
  lbRowHeight
  lbDotsRowHeight
  lbTableBorderWidth
  lbPageRows
  lbPageRowsNoDots
  lbTableHeightNoDots

  rewardStyle = { ...defRewardStyle, boxGap = lbRewardsGap }
  lbRewardsBlockWidth
  lbRewardRowPadding
  lbRewardsGap
  prizeIconCtors

  countRewardsGap
}
