
let mkPresentation = @(id, ovr = {}) {
  id
  descLocId = $"medal/{id}/desc"
  image = null
}.__update(ovr)

let medalsPresentation = {
  lb_wp_top_10                     = { ctorId = "lbTop10", image = "leaderboard_trophy_01.avif" }
  lb_tanks_top_10                  = { ctorId = "lbTop10", image = "leaderboard_trophy_01.avif", campaign = "tanks" }
  lb_ships_top_10                  = { ctorId = "lbTop10", image = "leaderboard_trophy_01.avif", campaign = "ships" }
  lb_air_top_10                    = { ctorId = "lbTop10", image = "leaderboard_trophy_01.avif", campaign = "air" }
  cbt_air_medal                    = { image = "leaderboard_trophy_06.avif", campaign = "air" }
  japan_air_early_access           = { image = "medal_air_early_access_japan.avif", campaign = "air" }
  china_tank_early_access          = { image = "medal_tank_early_access_china.avif", campaign = "tanks" }
  japan_tank_early_access          = { image = "medal_tank_early_access_japan.avif", campaign = "tanks" }
  uk_air_early_access              = { image = "medal_air_early_access_uk.avif", campaign = "air" }
  lb_tanks_fightclub_top_10        = { image = "lb_tanks_fightclub_top_10.avif", campaign = "tanks" }
  lb_tanks_fightclub_top_1_persent = { image = "lb_tanks_fightclub_top_1_persent.avif", campaign = "tanks" }
  lb_ships_fightclub_top_10        = { image = "lb_ships_fightclub_top_10.avif", campaign = "ships" }
  lb_ships_fightclub_top_1_persent = { image = "lb_ships_fightclub_top_1_persent.avif", campaign = "ships" }
  lb_air_fightclub_top_10          = { image = "lb_air_fightclub_top_10.avif", campaign = "air" }
  lb_air_fightclub_top_1_persent   = { image = "lb_air_fightclub_top_1_persent.avif", campaign = "air" }
}
  .map(@(p, id) mkPresentation(id, p))

function getMedalPresentation(name) {
  if (name not in medalsPresentation)
    medalsPresentation[name] <- mkPresentation(name)
  return medalsPresentation[name]
}

return {
  getMedalPresentation
}
