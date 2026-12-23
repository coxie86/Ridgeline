# Ridgeline design review · v0.64.0

Reviewed against the [v0.16 design baseline](Ridgeline-Design.md) at game revision [70f28c7](https://github.com/coxie86/Ridgeline/tree/70f28c7/game). The milestone numbers in that document were proposals. Later player decisions take precedence.

**Verdict.** Ridgeline now gives the player a capable fighting force. The largest gap is deciding how much of it to commit. The design's example order combines holding industry, massing armour, keeping a reserve and raiding fuel. Each action can happen separately. Keeping all four going still depends on the player noticing gaps and redistributing forces.

## Progress against the brief

| Goal | Current evidence | Remaining work |
|---|---|---|
| Strategic control with occasional intervention | Live strategy view, priorities, automatic construction, training, research and deployment. Engineers can resume plans and players can override orders. | Show why the army chose an objective, how many units it needs and what it is leaving exposed. |
| Infantry first with supporting vehicles | Infantry starts, powered production, population-scaled limits, 16 core unit types and three Meridian ships. No upkeep. | Measure deployed population by role in late matches. The roster alone cannot establish that infantry remain decisive. |
| Tactical independence | Cover, suppression, prone behaviour, morale, evacuation from danger, role-specific engagement ranges and support positioning. | Retreat still depends heavily on health and morale thresholds. Nearby allies, likely incoming fire and safe fallback positions need a joint assessment. |
| Dynamic organisation | Role-based platoons form and consolidate. Members can be ordered together. | Give each platoon a shared assignment, fallback and replacement plan before adding companies. |
| Territory and industrial skirmishes | Contested scoring, resource facilities, three resources, sector tint, ownership bar and live statistics. | Ownership measures area around control points. A large area may have no defenders. Show pressure separately. |
| Economy and reserves | Training spends as it progresses, ghost sites await funds, manual packages include armour, infantry, AT and support. | A purchased package adds troops. The missing reserve behaviour redistributes existing troops while protecting other positions. |
| World and warfare | Ashfall, Kestrel, Riverbend and Meridian. Weather, time of day, urban garrisons, rooftops, aircraft, naval transport, strikes and team technology. | Validate coordination across water and dense urban terrain. The proposed drones, electronic warfare and counter-battery radar remain optional. |
| Scale and readability | Population options from 500 to 2,000 per side, contextual orders, minimap, range feedback and graphics settings. | Sustained frame times at 1,000 per side on target hardware remain unverified. A selectable cap does not demonstrate performance. |
| Factions and modes | Two sides share equipment. Victory Points and HQ destruction are playable. | Three distinct factions, separate alien survival, difficulty, configurable VP target, teams and alliances up to eight players remain open. The 3D setup still uses 500 VP. |

**Deliberate changes since the baseline.** Keep automatic research on by default, order expiry for ordinary commands, on-site medic rescue with manpower recovery, and both heavy tank weapons changing together with Railgun research. Retire the old ambulance description. Treat Riverbend as fulfilling the urban gameplay goal while tracking the original jungle, lunar and wasteland settings separately.

## Evidence from this review

### How many squads answer a call?

In a Kestrel simulation with empty starting armies, I put one automatic rifle squad at each crossing, marked the north contested and gave Blue ownership of the south. I inspected each squad's movement goal after one 0.05-second decision. There were no enemies in this isolated test.

| North priority | North squad | Centre squad | South squad |
|---|---|---|---|
| Normal | North | Centre | South |
| Critical | North | Centre | South |
| Absolute | North | North | North |

Critical stayed within the lane. Absolute reassigned even the sole southern guard. This demonstrates the priority rule, not the outcome of a firefight. [Objective selection](../game/battle.gd#L849) and [recruitment by lane](../game/supply.gd#L283) explain why a priority alone cannot request a bounded response.

### Two hands-off openings

I ran one 90-second Victory Points opening per map in headless Godot 4.4.1. Normal armies, standard resources, 1,000 population, default automation on both sides, no player orders. Each simulation ran at 20 steps per game second.

| Map | VP Blue / Red | Peak population Blue / Red | Seconds with contact | Main and flank together | Sniper shots | Grenades |
|---|---:|---:|---:|---:|---:|---:|
| Ashfall | 106 / 72 | 162 / 170 | 58 | 52 | 7 | 0 |
| Kestrel | 0 / 0 | 162 / 162 | 67 | 26 | 34 | 0 |

Scores are rounded. Population includes pending recruitment. Once each second, I counted recent incoming fire inside and outside the original 108 m north/south boundary. The maps have changed since v0.16, so this is a rough geographical comparison. Neither opening reached vehicle combat. No conclusions about win rates, late-game composition or hardware performance follow from these samples.

Kestrel had frequent contact without scoring. The next test should record time to first capture, time pinned, distance from objectives and attacker weapon type. Check whether sniper fire is preventing movement before changing its damage. The zero grenade counts warrant a separate close-range encounter test.

## Original acceptance scenarios

| Scenario | Assessment | Next pass condition |
|---|---|---|
| Help a threatened crossing without stripping its neighbour | Gap demonstrated in the priority test | Dispatch a suitable reserve and retain the last guard. With no spare force, show the shortage. |
| Contain a raid with limited forces | Partial. Automatic raids exist. | A local defender responds and the main assault retains its mission. |
| Withdraw, replenish and resume with support behind infantry | Partial at squad level | Track a platoon through a relief handoff and verify that support stays behind the replacement line. |
| Manual override and visible return to Auto | Partial. Ordinary orders expire by design. | Show the resumed mission and reason. Preserve explicit holds and emergency retreat. |
| Hidden enemies do not change the pressure display | Pending the display | Move an unseen force and compare the overlay before and after detection. |
| Hands-off victory under both rules and sustained performance | Partial. The release's automated VP match completed. The [HQ test](../game/mode_test.gd) stages a breakthrough against an empty army. | Run opposed HQ matches on all four maps and measure rendered frame times separately near cap. |

## Recommended next milestone

1. **Show pressure first.** For each sector display ready defenders, spotted threats, incoming support and uncommitted reserves. Label stale information. Log proposed dispatches before enabling automatic transfers.
2. **Test one reinforcement rule.** Repeat the crossing scenario with a spare platoon, then without one. Keep a guard, respect direct orders, and do not switch missions repeatedly. Show a short reason such as “Reinforcing North · southern guard retained”.
3. **Coordinate relief and breakthroughs.** Have infantry secure an approach, armour exploit it and support weapons reposition behind them. Compare matched VP and HQ runs with the same automation settings. Measure abandoned objectives, response times, HQ damage and manual interventions.
4. **Expand after the command loop works.** Trial a single faction difference, then build out the three factions. Keep survival separate. Design team identity and shared sight before increasing player count.

Additional implementation references include the [setup options](../game/setup.gd#L96), [strategy overlay](../game/command.gd#L832), [platoon formation](../game/battle.gd#L1467), [naval dispatch](../game/navy.gd#L164) and [graphics checks](../game/performance_test.gd).
