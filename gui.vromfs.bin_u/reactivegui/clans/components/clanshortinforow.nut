from "%globalsDarg/darg_library.nut" import *
from "%appGlobals/clanConsts.nut" import PRIVACY_OPEN
from "%appGlobals/config/campaignPresentation.nut" import getCampaignPresentation
from "%appGlobals/config/clanPresentation.nut" import mkClanBadge
from "%appGlobals/pServer/servConfigs.nut" import serverConfigs
from "%rGui/clans/clanState.nut" import getClanDisplayName
from "%rGui/clans/components/clanBadge.nut" import mkClanBadgeImage
from "%rGui/clans/components/clanComps.nut" import maskToCampaigns
from "%rGui/unitCustom/unitCustomComps.nut" import mkIcon


const clanAvatarSize = hdpx(80)
const campaignIconSize = hdpx(50)
const campaignsGap = hdpx(10)
const maxCampaignsCount = 3
const lockColumnWidth = hdpx(60)
const campaignsColumnWidth = campaignIconSize * maxCampaignsCount + campaignsGap * (maxCampaignsCount - 1)
const usersColumnWidth = hdpx(120)
const defMaxUsersCount = 30

let mkRowImage = @(iconName, size) {
  size
  rendObj = ROBJ_IMAGE
  image = Picture($"{iconName}:{size}:P")
}

let clanCampaigns = @(campaignsMask) @() {
  watch = serverConfigs
  size = const [campaignsColumnWidth, FLEX]
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  halign = ALIGN_RIGHT
  gap = campaignsGap
  children = maskToCampaigns(campaignsMask, serverConfigs.get()?.campaignCfg ?? {})
    .map(@(c) mkRowImage(getCampaignPresentation(c).clanIcon, campaignIconSize))
}

let mkClanShortInfoRow = @(clan) {
  size = FLEX_H
  flow = FLOW_HORIZONTAL
  gap = hdpx(20)
  padding = const[0, hdpx(20), 0, 0]
  children = [
    mkClanBadgeImage(mkClanBadge(clan?.textFields), clanAvatarSize)
    {
      size = FLEX
      rendObj = ROBJ_TEXT
      valign = ALIGN_CENTER
      text = getClanDisplayName(clan?.textFields.name ?? "")
      ...fontSmallShaded
    }
    {
      size = const [lockColumnWidth, FLEX]
      valign = ALIGN_CENTER
      halign = ALIGN_CENTER
      children = clan?.privacyType && clan.privacyType != PRIVACY_OPEN ? mkIcon("ui/gameuiskin#lock_icon.svg")
        : null
    }
    clanCampaigns(clan?.textFields.campaigns)
    {
      size = const [usersColumnWidth, FLEX]
      rendObj = ROBJ_TEXT
      halign = ALIGN_CENTER
      valign = ALIGN_CENTER
      text = $"{clan?.usersCount ?? 0}/{clan?.maxUsersCount ?? defMaxUsersCount}"
      ...fontTinyAccentedShaded
    }
  ]
}

return { mkClanShortInfoRow }
