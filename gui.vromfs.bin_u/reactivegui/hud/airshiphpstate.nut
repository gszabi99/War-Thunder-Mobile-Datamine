from "%globalsDarg/darg_library.nut" import *
import "%sqstd/ecs.nut" as ecs
from "%rGui/missionState.nut" import localTeam


let airships = Watched({})

function removeAirship(eid) {
  if (eid in airships.get())
    airships.mutate(@(v) v.$rawdelete(eid))
}

function onAirshipChanged(_evt, eid, comp) {
  let { airship_hud__isTarget, airship_hud__army, airship_hud__hp } = comp
  if (!airship_hud__isTarget || airship_hud__army == 0) {
    removeAirship(eid)
    return
  }
  let prev = airships.get()?[eid]
  if (prev?.hp == airship_hud__hp && prev?.team == airship_hud__army)
    return
  if (prev != null && airship_hud__hp < prev.hp)
    anim_start(airship_hud__army == localTeam.get() ? "localTeamAirportDamaged" : "enemyTeamAirportDamaged")
  airships.mutate(@(v) v[eid] <- { eid, team = airship_hud__army, hp = airship_hud__hp })
}

ecs.register_es("airship_hud_target_ui_es",
  {
    [["onInit", "onChange"]] = onAirshipChanged
    onDestroy = @(_evt, eid, _comp) removeAirship(eid)
  },
  {
    comps_track = [
      ["airship_hud__isTarget", ecs.TYPE_BOOL],
      ["airship_hud__army", ecs.TYPE_INT],
      ["airship_hud__hp", ecs.TYPE_FLOAT],
    ]
  })

let mkAirshipsByTeam = @(isLocal) Computed(function() {
  let team = localTeam.get()
  let list = airships.get().values().filter(@(a) isLocal == (a.team == team))
  list.sort(@(a, b) a.eid <=> b.eid)
  return list.map(@(a) { zoneIntegrity = a.hp, image = "objective_zeppelin" })
})

return {
  localTeamAirships = mkAirshipsByTeam(true)
  enemyTeamAirships = mkAirshipsByTeam(false)
}
