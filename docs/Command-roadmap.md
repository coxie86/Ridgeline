# Command intelligence · v0.65–0.69

The [design review](Design-review-v0.64.0.md) identified a gap between lane priorities and a coordinated response. These decisions govern the next five milestones.

| Approved direction | Default and player controls |
|---|---|
| Configurable autonomy | Each system can be configured separately. By default the army acts autonomously within player objectives. |
| Reconnaissance and uncertainty | Both sides estimate opposition from observations. Reconnaissance improves confidence and old sightings decay. |
| Mixed reserve control | Automatic management, a player-selected percentage and manually assigned platoons. Count committed platoons toward the target to avoid double allocation. |
| Regional doctrines | One army-wide doctrine with individual front overrides. Regions inherit the global policy until changed. |

## Milestones

1. **0.65 · Observe.** Sector intelligence and a read-only debug panel. Both sides use the same estimator. See [implementation](../game/intelligence.gd) and [checks](../game/intelligence_test.gd).
2. **0.66 · Explain.** Pressure, intelligence age and defence overlays. Distinguish confirmed and estimated forces. Check that moving a hidden enemy cannot affect the display.
3. **0.67 · Respond.** Optional automatic reinforcement and recruitment based on known capability gaps. Test the three-crossing scenario with and without a spare platoon. Preserve the last guard, account for inbound units and respect direct orders.
4. **0.68 · Organise.** Connect fronts, stage reserves and provide automatic, percentage and manual controls. Test ground, urban and cross-water routes.
5. **0.69 · Direct.** Global doctrine, regional overrides, explicit per-system autonomy settings and an explanation feed. Measure abandoned sectors, reinforcement delay and player interventions across both victory conditions.

## v0.65 validation

Before enabling automatic orders, inspect the same crossing with rifles, armour and air contacts. Check deployed MG versus moving MG, suppression, retreat, stale sightings, and a counterforce inbound from another sector. Ratings are initial tuning weights. Each unit belongs to one sector, so artillery covering multiple sectors, line of fire and route feasibility need further treatment before dispatch decisions.
