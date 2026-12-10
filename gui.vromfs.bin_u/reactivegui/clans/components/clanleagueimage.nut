from "%globalsDarg/darg_library.nut" import *


const leagueImageSizeBg = [hdpxi(130), hdpxi(130)]
const leagueImageSizePlace = [hdpxi(70), hdpxi(54)]
const leagueImageSizeCampaign = [hdpxi(66), hdpxi(66)]

let mkImage = @(image, size = leagueImageSizeBg, ovr = {}) {
  size
  rendObj = ROBJ_IMAGE
  keepAspect = true
  image = Picture($"ui/gameuiskin#{image}:{size[0]}:{size[1]}:P")
  ...ovr
}

let mkLeagueImage = @(league, campaign, place = null) {
  ...mkImage($"league_badge_{league}_bg.avif")
  halign = ALIGN_CENTER
  children = [
    mkImage($"league_badge_{league}_{campaign}.avif", leagueImageSizeCampaign, { pos = [0, place ? hdpx(15) : hdpx(20)] })
    !place ? null
      : mkImage($"league_badge_{league}_place_bg.avif",
        leagueImageSizePlace,
        {
          vplace = ALIGN_BOTTOM
          valign = ALIGN_CENTER
          halign = ALIGN_CENTER
          children = {
            rendObj = ROBJ_TEXT
            pos = [hdpx(1), 0]
            text = place
            ...fontTinyShaded
          }
        })
  ]
}

let noLeagueImage = @() mkImage("clan_leagues_badges_bg_unknown.svg")

return {
  mkLeagueImage
  noLeagueImage
}
