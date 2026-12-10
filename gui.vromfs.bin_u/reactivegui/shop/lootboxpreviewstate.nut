from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/rewardType.nut" import *
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%rGui/rewards/rewardViewInfo.nut" import isRewardEmpty


let previewLootboxParams = mkWatched(persist, "previewLootboxParams", null)
let previewLootboxId = Computed(@() previewLootboxParams.get()?.id)
let previewLootbox = Computed(@() serverConfigs.get()?.lootboxesCfg?[previewLootboxId.get()])
let eventWndLootboxId = mkWatched(persist, "eventWndLootboxId", null)
let eventWndLootbox = Computed(@() serverConfigs.get()?.lootboxesCfg?[eventWndLootboxId.get()])

function getStepsToNextFixed(lootbox, sConfigs, sProfile) {
  let { rewardsCfg = null } = sConfigs
  let { opened = 0, total = {} } = sProfile?.lootboxStats[lootbox?.name]
  local openingToNext = 0
  foreach (steps, fr in (lootbox?.fixedRewards ?? {})) {
    let id = fr.rewardId
    if (steps.tointeger() > opened
        && (steps.tointeger() < openingToNext || openingToNext == 0)
        && id in rewardsCfg
        && (rewardsCfg[id].findvalue(@(v) v.gType == G_LOOTBOX) != null || !isRewardEmpty(rewardsCfg[id], sProfile))
        && null == fr?.lockedBy.findvalue(@(l) (total?[l] ?? 0) > 0))
      openingToNext = steps.tointeger()
  }
  return [opened, openingToNext]
}

let isLootboxPreviewOpen = Computed(@() previewLootboxId.get() != null)
let isEventWndLootboxOpen = Computed(@() eventWndLootboxId.get() != null)

return {
  openLootboxPreview = @(id, bg = null) previewLootboxParams.set({ id, bg })
  closeLootboxPreview = @() previewLootboxParams.set(null)
  openEventWndLootbox = @(id) eventWndLootboxId.set(id)
  closeEventWndLootbox = @() eventWndLootboxId.set(null)
  previewLootboxId
  previewLootbox
  previewLootboxBg = Computed(@() previewLootboxParams.get()?.bg)
  eventWndLootbox

  getStepsToNextFixed
  isLootboxPreviewOpen
  isEventWndLootboxOpen
}
