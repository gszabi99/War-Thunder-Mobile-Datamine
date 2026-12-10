from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/config/campaignPresentation.nut" import campaignPresentations
from "%appGlobals/pServer/campaign.nut" import campaignsList
from "%rGui/components/horizontalTabs.nut" import mkHorizontalTabsSelectedText
from "%rGui/fightClub/fightClubState.nut" import activeFightClubs, curFcId, playerSelectedFcId
from "%rGui/style/listConst.nut" import selLineSize
from "%rGui/style/stdColors.nut" import selectColor


const tabH = hdpx(80)
let onFcTabClick = @(id) playerSelectedFcId.set(id)

let fcChoiceTabs = @(leftChild = null) function() {
  let fcByCamp = activeFightClubs.get().reduce(@(res, fc, id) res.$rawset(fc.campaign, id), {})
  let tabs = []
  foreach (c in campaignsList.get()) {
    if (c not in fcByCamp)
      continue
    let { unitsLocId = null, icon = null } = campaignPresentations?[c]
    let id = fcByCamp[c]
    tabs.append({ id, locId = unitsLocId, image = icon, setValue = onFcTabClick })
  }

  return {
    watch = [activeFightClubs, campaignsList]
    size = FLEX_H
    flow = FLOW_HORIZONTAL
    children = [
      leftChild
      mkHorizontalTabsSelectedText(tabs, curFcId, ALIGN_RIGHT, tabH)
    ]
  }
}

let separatorLine = {
  rendObj = ROBJ_SOLID
  color = selectColor
  size = [FLEX, selLineSize]
}

return {
  tabH
  fcChoiceTabs
  separatorLine
}