from "%globalsDarg/darg_library.nut" import *
from "%rGui/rewards/rewardStyles.nut" import REWARD_STYLE_TINY, REWARD_STYLE_VERY_TINY,
  REWARD_BOX_SIZE_TINY, REWARD_BOX_SIZE_VERY_TINY


const progressHeight = hdpx(30)
const progressBorderBase = 3
const narrowProgressWidthBase = 120
const smallProgressWidthOffset = 6
const smallProgressWidthBase = REWARD_BOX_SIZE_TINY * 3 / 2 - smallProgressWidthOffset
const progressBorder = hdpx(progressBorderBase)
const narrowProgressWidth = hdpx(narrowProgressWidthBase)
let smallProgressWidth = REWARD_STYLE_TINY.boxSize * 3 / 2 - hdpx(smallProgressWidthOffset)

let rewardSizes = {
  smallRight = {
    fullSize = [REWARD_STYLE_TINY.boxSize + smallProgressWidth - progressBorder, REWARD_STYLE_TINY.boxSize]
    baseWidth = REWARD_BOX_SIZE_TINY + smallProgressWidthBase - progressBorderBase
    progressWidth = smallProgressWidth
    cardStyle = { ...REWARD_STYLE_TINY, needShowPreview = false }
  }

  tinyRight = {
    fullSize = [REWARD_STYLE_VERY_TINY.boxSize + smallProgressWidth - progressBorder, REWARD_STYLE_VERY_TINY.boxSize]
    baseWidth = REWARD_BOX_SIZE_VERY_TINY + smallProgressWidthBase - progressBorderBase
    progressWidth = smallProgressWidth
    cardStyle = { ...REWARD_STYLE_VERY_TINY, needShowPreview = false }
  }

  tinyRightNarrow = {
    fullSize = [REWARD_STYLE_VERY_TINY.boxSize + narrowProgressWidth - progressBorder, REWARD_STYLE_VERY_TINY.boxSize]
    baseWidth = REWARD_BOX_SIZE_VERY_TINY + narrowProgressWidthBase - progressBorderBase
    progressWidth = narrowProgressWidth
    cardStyle = { ...REWARD_STYLE_VERY_TINY, needShowPreview = false }
  }
}

const defRewardProgress = "smallRight"
let defSize = rewardSizes[defRewardProgress].fullSize

let getRewardSize = @(id) rewardSizes?[id].fullSize ?? defSize
let getRewardBaseWidth = @(id) (rewardSizes?[id] ?? rewardSizes[defRewardProgress]).baseWidth

return {
  progressHeight
  progressBorder

  defRewardProgress
  rewardSizes
  getRewardSize
  getRewardBaseWidth
}