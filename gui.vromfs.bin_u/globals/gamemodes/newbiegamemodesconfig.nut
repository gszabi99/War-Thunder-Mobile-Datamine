from "%appGlobals/config/campaignPresentation.nut" import campaignPresentations


let newbieGameModesConfig = {
  tanks = [
    {
      gmName = "tank_new_players_battle_single"
      startAsLocalMP = true
      isFit = @(s, _, __) s.anyBattles < 1 || (s.anyBattles < 2 && (s.anyKills < 3 || !s.hasPkg))
      isSingle = true
      abTest = true
      offlineMissions = ["abandoned_factory_single_Conq3_restricted"]
      abTestOfflineMissions = @(abTests) abTests?.tankWeakBotsOfflineMission == "true"
        ? ["abandoned_factory_single_Conq3_restricted_weak_bots"] : null
    }
    {
      gmName = "tank_new_players_battle_coop"
      isFit = @(s, mRank, abTests) abTests?.tankCoopHalfBots != "true"
        && mRank <= 2
        && (s.anyBattles < 3 || (s.anyBattles < 5 && s.kills < 5))
    }
    {
      gmName = "tank_new_players_battle_coop_half_bots"
      isFit = @(s, mRank, abTests) abTests?.tankCoopHalfBots == "true"
        && mRank <= 2
        && (s.anyBattles < 3 || (s.anyBattles < 5 && s.kills < 5))
    }
  ]
  ships = [
    {
      gmName = "ship_new_players_battle_single"
      isFit = @(s, _, __) s.anyBattles < 1 || (s.anyBattles < 2 && (s.anyKills < 2 || !s.hasPkg))
      isSingle = true
      offlineMissions = [
        "pacific_island_small_single_NTdm"
      ]
      abTestOfflineMissions = @(abTests) abTests?.ftueCampaign == "ships"
        ? ["pacific_island_small_single_NTdm_v2"] : null
    }
    {
      gmName = "ship_new_players_battle_coop"
      isFit = @(s, mRank, __) mRank <= 1
        && (s.anyBattles < 3 || (s.anyBattles < 5 && s.kills < 3))
    }
  ]
  air = [
    {
      gmName = "plane_new_players_battle_single"
      isFit = @(s, _, __) s.anyBattles < 1
      isSingle = true
      offlineMissions = [
        "air_zhengzhou_single_GSn"
      ]
    }
    {
      gmName = "plane_new_players_battle_coop"
      isFit = @(s, mRank, __) mRank <= 2
        && (s.anyBattles < 3 || (s.anyBattles < 6 && s.kills < 10))
    }
  ]
}

foreach (c, p in campaignPresentations)
  if ((c not in newbieGameModesConfig) && (p.campaign in newbieGameModesConfig))
    newbieGameModesConfig[c] <- newbieGameModesConfig[p.campaign]

let newbieModes = {}
foreach(c in newbieGameModesConfig)
  foreach(m in c)
    newbieModes[m.gmName] <- m

function prepareStatsForNewbieConfig(stats) {
  let res = { kills = 0, offlineKills = 0, battles = 0, offlineBattles = 0, hasPkg = false }.__update(stats)
  res.anyBattles <- res.battles + res.offlineBattles
  res.anyKills <- res.kills + res.offlineKills
  return res
}

return {
  newbieGameModesConfig
  prepareStatsForNewbieConfig
  isNewbieMode = @(gmName) gmName in newbieModes
  isNewbieModeSingle = @(gmName) newbieModes?[gmName].isSingle ?? false
}

