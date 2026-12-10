require ecs
require Unit
require dm
require WTDamageModel
require %game.events
require %game.unit.unit_events


def get_airship_rel_hp(unit : Unit const?) : float
  if unit == null || unit.visual == null || length(unit.visual.metaParts) == 0
    return 0.
  return rel_hp_fixed_to_float(unit.visual.metaParts[0].hp)

[es(tag=server, on_appear, track=airship_hud__isTarget)]
def airship_hud_target_init_es(evt : Event;
                               unit__ref : UnitRef;
                               airship_hud__isTarget : bool;
                               var airship_hud__army : int&;
                               var airship_hud__hp : float&)
  if !airship_hud__isTarget
    return
  let unit = unit__ref.unit
  airship_hud__army = unit.army
  airship_hud__hp = get_airship_rel_hp(unit)

[es(tag=server, on_event=CmdUpdateRelativeUnitHealth)]
def airship_hud_target_update_hp_es(evt : Event;
                                    unit__ref : UnitRef;
                                    airship_hud__isTarget : bool;
                                    var airship_hud__hp : float&)
  if airship_hud__isTarget
    airship_hud__hp = get_airship_rel_hp(unit__ref.unit)

[es(tag=server)]
def airship_hud_target_dead_es(evt : EventUnitBecameDead;
                               airship_hud__isTarget : bool;
                               var airship_hud__hp : float&)
  if airship_hud__isTarget
    airship_hud__hp = 0.
