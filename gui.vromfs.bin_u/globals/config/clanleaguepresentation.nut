
let leaguesOrder = [
  {
    name = "bronze"
    locId = "clanLeagues/bronze"
    trainingLocId = "clanLeagues/bronzeTraining"
    titleLoc = "clanLeagues/bronzeTrophies"
  }
  {
    name = "silver"
    locId = "clanLeagues/silver"
    trainingLocId = "clanLeagues/silverTraining"
    titleLoc = "clanLeagues/silverTrophies"
  }
  {
    name = "gold"
    locId = "clanLeagues/gold"
    trainingLocId = "clanLeagues/goldTraining"
    titleLoc = "clanLeagues/goldTrophies"
  }
  {
    name = "platinum"
    locId = "clanLeagues/platinum"
    trainingLocId = "clanLeagues/platinumTraining"
    titleLoc = "clanLeagues/platinumTrophies"
  }
]

let leagues = leaguesOrder.reduce(function(acc, v) {
  acc[v.name] <- v
  return acc
}, {})

let lootboxBgByCampaign = {
  air = "ui/images/air_beta_access_bg.avif"
  ships = "ui/images/ship_blueprint_bg.avif"
  tanks = "ui/images/blueprint_folder_bg_tanks.avif"
}

let defBg = lootboxBgByCampaign.tanks
let getLeagueLootboxBg = @(camp) lootboxBgByCampaign?[camp] ?? defBg

return {
  leagues
  leaguesOrder
  getLeagueLootboxBg
}
