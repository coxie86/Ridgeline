# Ridgeline • Game design document

**3D v0.16.0 • Design baseline and proposed roadmap**

**Design goal.** Give the player a front to command. Squads should handle routine fighting, survival and reinforcement. The player chooses where to commit strength, where to economise and when to intervene.

This review reconstructs the brief from the project's early discussions, the HTML 0.40 prototype and the Godot source at commit 66b2c6f. I found no standalone initial design document. Earlier multiple-choice answers without their option text are left unresolved. Suggestions below are proposals.

## Creative direction

Ridgeline is a grounded near-future RTS for players who want to command large armies with occasional direct intervention. Infantry hold territory, engineers fortify it and a smaller vehicle force supports breakthroughs. A continuous main front and smaller skirmishes over industry should compete for the player’s attention.

**Design influences.** Red Alert 2 informs base building, Company of Heroes territorial combat, Dawn of War squad specialisation, Age of Empires II economic development and Supreme Commander strategic scale.

## A typical command

Hold the northern industrial district, concentrate armour in the centre, keep a defensive reserve and raid the southern fuel terminal. This is a target experience. The current game supports parts of that order through priorities and direct commands.

## How to use this document

The feature review and battle results describe v0.16.0. The roadmap and acceptance scenarios describe proposed work. Revisit these scenarios when a change affects autonomy, pacing or player workload.

## What the current game delivers

| Original goal | Current 3D behaviour | Assessment |
|---|---|---|
| Strategic control with little micromanagement | Live Strategy screen, objective priorities, auto construction, recruitment and deployment, optional research, manual overrides | Playable. The next question is how well the army responds when the situation changes. |
| Infantry first, limited armour | Infantry-only starts, separate powered vehicle depot, 13 recruitable types, no ongoing upkeep | Strong fit. Measure the late-game infantry and vehicle mix across maps. |
| Independent tactical decisions | Squads seek cover, suppress, throw grenades, evade, retreat, refit and use role-specific behaviours. Medics stabilise casualties and dispatch ambulances. | Substantial. Retreat relies heavily on thresholds. Local force balance needs a larger role. |
| Dynamic platoons | Recruits join compatible assault, armour, support or heavy weapons groups. Groups can form and consolidate. | Organisation works. Members still often make decisions individually. |
| Territory, industry and objectives | Captures, contested income and scoring, four industrial facilities per map, victory points or HQ destruction, live area percentages | Playable. Area ownership derives from nearest objectives. It cannot tell the player where the line is breaking. |
| Large fronts and minor skirmishes | Two 304 × 384 battlefields, three main lanes, two outer flanks and automatic rifle raids | Partial. Raids depend on spare rifle squads. A general reserve and reinforcement system is missing. |
| Readable near-future combat | Adjustable 3D camera, fog and exploration, identifiers, cover, destruction, vehicle damage, weapon effects | Established. Individual soldiers still share squad navigation and damage. |
| 1,000 population per side | Recruitment enforces a point cap including pending orders | Implemented as a rule. Sustained performance near the cap requires separate testing. |
| Three related factions with distinct technology | Both armies use the same roster, buildings and five upgrades | Open. First define shared unit roles and test one faction-specific difference at a time. |
| Survival against an alien horde | Present in HTML, absent in 3D | Port separately. Keep the horde out of regular faction selection. |
| Up to eight players with teams or alliances | Current simulation is built around two opposing sides | Open. Team identity, diplomacy, shared sight and victory logic need design before expanding player count. |

## Hands-off baseline

I ran one headless match per map and victory rule with normal armies, normal credits, default automation and no player orders. Each ran to victory or 600 simulated seconds. The player's automatic research defaults to off and the opponent's to on. These are diagnostic examples, not a side-balance study.

| Map and rule | Result | Peak population Blue / Red | Main and flank active together / active samples |
|---|---|---|---|
| Ashfall VP | Blue won in 2m 57s, 500 to 121 | 333 / 255 | 16 / 129 |
| Kestrel VP | Blue won in 6m 40s, 500 to 254 | 460 / 377 | 34 / 352 |
| Ashfall HQ | At 10m both HQs had 1,200 HP | 872 / 642 | 18 / 568 |
| Kestrel HQ | At 10m Blue had 1,200 HP and Red had 1,158 HP | 604 / 443 | 29 / 547 |

I sampled once per simulated second. A sector was active if at least one unit there had a positive incoming-fire timer. The two outer strips beyond 108 units north or south of centre count as flanks. This estimates recent contact and does not measure engagement intensity. Population includes queued orders. Both sides produced vehicles in all four runs. No rendering or hardware performance was measured.

**Interpretation.** The two VP matches differed considerably in length. Both HQ matches had sustained contact yet little HQ damage by the cutoff. The next experiment should record how many squads cross the middle, survive past the enemy's first defensive position and reach firing range of the HQ. Compare that with a coordinated assault after an objective is secured, leaving the victory rules unchanged. Run mirrored trials with matching research settings before drawing balance conclusions.

## Coordinated fronts

**Proposed next milestone • v0.17.** Give players a clear view of where the army needs help and let platoons respond to changing conditions.

1. **Show pressure.** Keep sector ownership and add a separate view of friendly strength, spotted opposition, threatened sectors and available reserves. Never expose hidden opposition through the overlay.
2. **Give platoons a mission.** Start with hold, assault, reinforce and raid. Display the current mission and reason. Preserve player orders until cancelled or interrupted by an emergency retreat.
3. **Commit a reserve.** Send the nearest suitable platoon when a line becomes outmatched. Leave a minimum guard at adjacent objectives. Avoid repeated switching between two calls for help.
4. **Improve retreat decisions.** Weigh nearby combat-ready allies, known enemy firepower, health, morale, cover and objective priority. Permit withdrawal even at maximum priority.
5. **Measure outcomes.** Repeat the same scenarios on both maps. Record response time, abandoned objectives, successful recoveries, simultaneous flank and main-front fighting, and player interventions.

### Acceptance scenarios

- A threatened high-priority crossing receives help without emptying a safe neighbouring sector.
- A rifle raid on a peripheral facility draws a limited response. An entire assault group stays on its main task unless the player redirects it.
- A battered platoon withdraws, replenishes and resumes its assignment. Support weapons stop behind the replacement infantry.
- A direct order supersedes the automatic assignment. Returning to Auto gives a visible explanation of the new mission.
- With fog enabled, changes to undiscovered enemy positions do not alter the player's pressure display.
- A hands-off match can finish under both victory rules. A separate stress scenario measures frame times near 1,000 population per side on the intended hardware.

## Development roadmap

These version ranges express a proposed sequence. They can change as playtests reveal new priorities.

### 0.17–0.20 • Battlefield intelligence

Measure local strength, identify threatened sectors and dispatch reserves. Test how the AI exploits a breakthrough and handles a prolonged stalemate.

### 0.21–0.24 • Military organisation

Group platoons into companies. Coordinate infantry, armour and artillery around shared missions. Keep direct intervention available at every level.

### 0.25–0.29 • World and warfare

Expand terrain, weather and urban combat. Explore reconnaissance drones, electronic warfare and counter-battery radar once sight and targeting are reliable.

### 0.30 onward • Factions and modes

Build three factions around a shared set of roles with distinct equipment and technology. Keep the alien horde exclusive to survival. Plan team ownership, allied visibility and victory rules before expanding to eight players.

### Features to recover from the 2D prototype

The HTML version includes configurable victory targets, difficulty, weather, Horde Survival, Meridian City, Canopy Delta, Selene Station and Red Salt Flats. The current 3D setup offers Ashfall and Kestrel, army size, credits, victory condition, fog and exploration. The 500-point target is configured in the game data. Check procedural generation requirements against the original option text before choosing a generator.

### Evidence in the project

- [Squad decisions, capture, raids and platoons](https://github.com/coxie86/Ridgeline/blob/66b2c6f/game/battle.gd)
- [Production, upgrades and automatic spending](https://github.com/coxie86/Ridgeline/blob/66b2c6f/game/supply.gd)
- [Territory calculations and strategy UI](https://github.com/coxie86/Ridgeline/blob/66b2c6f/game/command.gd)
- [3D setup controls](https://github.com/coxie86/Ridgeline/blob/66b2c6f/game/setup.gd)
- [Comparison with the HTML prototype](https://github.com/coxie86/Ridgeline/blob/66b2c6f/game/Comparison.txt) covers the original 11 roles. Heavy infantry and rocket trucks bring the actual total to 13.
