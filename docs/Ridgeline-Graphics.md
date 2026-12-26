# Ridgeline graphics goals

Art direction and production guide • Revision 1 • Godot 4.4 baseline • Game v0.68.0

Ridgeline should look like a real place caught in a near-future war. From the usual command height, the player should see where infantry can shelter, which way the armour is facing and where the line is starting to break. Zooming in should explain what the squads are doing.

## What takes priority

1. Read the battle. Preserve unit identity, allegiance, direction, deployment, damage and actionable threats at every playable zoom. The player commands a front and needs to see changes without selecting each squad.
2. Make the scene believable. Give objects consistent scale, weight, ground contact, lighting and wear. Use the visual quality of Company of Heroes as a reference for infantry, environmental storytelling and combat feedback. Develop original equipment, architecture and markings for Ridgeline.
3. Keep large battles responsive. Spend detail where the camera can resolve it. Preserve the simulation when presentation becomes cheaper.
4. Reward inspection. Close views should reveal crew roles, working mechanisms, equipment and local history. Small details earn their cost when they reinforce the first three goals.

## How to use this report

The established brief is grounded near-future warfare, semi-realistic to near-realistic detail, clear squad roles and large engagements. The suggested 2040–2060 period, colours, production budgets and test thresholds are proposals for a prototype. They remain open to revision after comparison on real hardware.

## Reference index

02   Camera, colour and tactical clarity

03   Infantry, equipment and animation

04   Armour, aircraft and ships

05   Terrain, settlements and architecture

06   Lighting, weather and combat effects

07   Asset production and licensing

08   Performance and graphics settings

09   Prototype, review tests and approval

---

# Camera, colour and clarity

Design each asset from the angle at which a commander will usually see it. For an isometric camera, the roof, shoulder line and top of a turret often carry more information than the front face.

## What each view must communicate

Close view — Show hands on equipment, moving suspension, wear around hatches, foot placement and changing posture. A deployed crew should appear to operate the weapon together.

Normal tactical view — Preserve the outline of each vehicle, specialist equipment, weapon bearing and the difference between moving, firing, pinned and retreating troops. This is the primary approval view for every model.

Wide tactical view — Keep groups distinct against roads, vegetation and rubble. Simplify small equipment into larger shapes. Retain muzzle direction, major hits, movement trails and the outline of useful cover.

Strategic view — Use unit symbols, sector ownership, relative strength, supply connections and objective priorities. Respect fog and last-known information. Keep colour meanings consistent between the map, minimap and battlefield.

## Proposed material palette

Slate armour #485459 • field olive #687254 • concrete #99978C • exposed earth #927056 • ash #504D4B • weathered steel #626B6D

Use these as starting swatches in daylight. Keep broad surfaces quieter than tactical markers. Restrict saturated colour to small identification panels, urgent effects and interface feedback. Test a bright roof, dark woodland and rain before accepting a palette.

## Allegiance and accessibility

Pair team colours with shapes, stripes or emblems on helmets, turret roofs, flags and building identification plates. Match current player and enemy colours. Reserve green arrows for movement, gold building cues for garrisoning and red crosshairs for hostile targets. Each cursor must remain distinct in greyscale.

Review a screenshot with labels hidden, then with the full interface. If a role disappears, change its outline or equipment placement first. Avoid compensating for indistinct models with permanent floating labels.

---

# Infantry and animation

An infantry squad should look coordinated while each soldier appears to choose a footing, maintain spacing and react to danger. A shared skeleton and modular kit should keep specialist variations affordable.

## Recognition guide

Rifle and heavy infantry — Give riflemen a clear shoulder weapon and light patrol load. Heavy infantry need broader plates, reinforced helmets and a heavier weapon profile. Pulse and Gauss upgrades should change the weapon shape even when idle.

MG and mortar crews — Show one crew-served gun or tube, folded equipment on the move and a recognisable base when deployed. A helper handles ammunition or a tripod. Keep SMGs visible on supporting troops. The minigun barrel cluster should spin up and coast down.

AT and sniper teams — Show the launcher slung during close anti-infantry fighting. Shoulder it for vehicle shots. A long barrel, low profile, optics and measured recoil should identify the sniper without relying on a bullet trail.

Medics, engineers and drone operators — Use a clear medical bag and treatment pose, tools and construction gear, or paired drone case and controller. Keep the carrier and operator visually distinct. Avoid tiny badges as the only clue.

## Movement and combat

Build a shared library for idle scanning, walking, running, braking, kneeling, crawling, going prone, reloading, throwing, treating, deploying, packing and falling. Blend between states. Let simulation movement drive speed and align the stride to actual distance travelled.

Vary footfall phase and idle motion by soldier. Limit turn speed at the formation edges so a change of heading never whips rear soldiers around a pivot. Test tight corners, slopes and reversing orders. Keep boots above the terrain without floating on crater rims.

Drive firing poses from individual shot events. Stagger multi-soldier fire while preserving actual cadence and damage. A muzzle flash, sound, recoil and trail should agree on the firing soldier. A crew packing up must stop firing its heavy weapon.

## Review shot

Follow a rifle squad crossing a road under fire. It should spread, seek cover or go prone, fire in staggered bursts, then retreat. Watch the same action from above and at minimum zoom distance. Check that casualties and garrison entry remove active field models correctly.

---

# Armour, aircraft and ships

Give every vehicle a recognisable function before adding small surface details. Weight should be visible in acceleration, turning radius, braking, recoil and the way a vehicle interacts with its surroundings.

## Ground vehicles

Heavy tank — A wide tracked hull, deep turret, prominent mantlet and engine deck establish mass. Keep the light tank visibly smaller with a lower-volume turret. Give the IFV a taller compartment, rear ramp and troop hatches. A mobile artillery vehicle needs a tracked carrier body, rear gun mount and conspicuously long barrel.

Separate hull heading, turret yaw, barrel elevation, recoil and secondary mount. The turret stays seated while the barrel elevates. Use a conventional cannon and MG before railgun research. The upgraded heavy tank gains a railgun and pulse secondary. Both mounts must track and fire independently.

Add track movement, transient soil compression, dust and wheel contact appropriate to the ground. Scale effects by speed and surface. Vehicles crossing minor debris should ride over it without sudden body jumps. Match wrecks to the original chassis.

## Aircraft

Give attack helicopters a narrow armoured nose and weapon pylons. Show all six carried missiles and empty positions after launch. Give transports a broad cabin, accessible doors and two side guns with visible operators when occupied. Match aircraft banking to acceleration and braking.

At operating speed, blend individual rotor blades into a translucent swept disc with a readable hub and direction. Check both rotors at 30 and 60 FPS for apparent backwards rotation. Show landing clearance, roof unloading and the transition to airfield servicing. Jets need clear wing silhouettes, visible payload release and short flare trails.

## Naval forces

Distinguish the gunboat by a compact hull and one dual-purpose gun, the cruiser by long gun mounts, the destroyer by sensors and AA equipment, and the transport by a broad loading deck and ramp. Preserve deck features in overhead views.

Match bow waves to forward speed. Draw widening foam and broken propeller wash along the actual curved route. Fade the trail over several seconds, including after stopping. Keep the hull on the waterline and the loading ramp aligned to the shoreline.

---

# Terrain and architecture

Build maps around a believable history of settlement, industry and damage. A road should have somewhere to go. A defensive position should make sense from ground level as well as from above.

## Map identities

Ashfall Crater • 500 × 500 m — Retain the supplied town reference. Use a roughly 170–200 m rim diameter and 25–30 m depth as visual targets. Break the rim into exposed strata, fallen slabs and traversable cuts. Grade destruction outward through collapsed lots, damaged roofs and surviving streets. Preserve the western rail corridor and northern recreation ground.

Riverbend • 2 × 2 km — Contrast the winding river and wooded heights with a dense urban core, central green space, suburban blocks, industry, rail sidings and quarry. Follow the supplied aerial layout. Use consistent plot boundaries and service alleys. Give usable rooftops clear landing space, parapets and stair access.

Meridian • 8 × 8 km — Give each coast a recognisable profile. Separate beach landings, rocky shores, deep berths and port approaches. Use shallows, wave breaks and quay height to explain where ships can load. Keep the open sea readable at strategic scale.

Kestrel Valley — Use this as a daylight reference scene. Establish consistent grass, road width, tree groups and shadow density before varying them on more complex maps.

## Structures and usable terrain

Keep a scale sheet for a person, doorway, vehicle lane, tank, tree, house and hangar. Match collision, usable space and selection bounds to visible geometry. Walk a squad and drive a heavy tank through each base layout. Keep entrances and vehicle exits clear.

Make the HQ recognisable by command aerials and roof markings. Give the power plant transformers and service pipes, the depot large maintenance bays, and the airfield an unobstructed runway. Site resource compounds off roads with access tracks, yards, gates and logical storage. Use tanks for fuel, pallets for materiel and utility equipment for power.

Show garrisoned troops entering the structure. Add team markings, firing positions and context-sensitive sandbags. Remove them on evacuation or capture as appropriate. Distinguish decorative rubble from real cover, blocked routes and destructible barricades. Keep visual and playable terrain aligned after destruction.

---

# Light, weather and combat

Lighting should explain shape and distance. Effects should explain cause and consequence. A player watching a crowded engagement needs to distinguish a shot, an interception and a damaging impact.

## Daylight and weather

Begin with neutral daylight and one coherent sun direction across units, terrain and buildings. Ground vehicles and soldiers with contact shadows. Preserve readable shadow detail under overhangs and near dark crater walls. Keep silhouettes legible at dawn, dusk and night.

Rain should darken absorbent surfaces, raise reflections on wet roads and suppress dust. Keep puddles in depressions. Use low drifting haze and restrained ash over impact zones. Give trees, smoke and flags a common wind direction. Weather changes must respect gameplay visibility and fog rules.

## A visual language for weapons

Small arms — Use brief flashes at the correct barrel tip, local light on nearby surfaces, visible recoil and small material-specific impacts. Preserve the sniper's fine trail for roughly a second. Avoid creating a dynamic light for every distant bullet.

Heavy weapons — Separate the sharp muzzle impulse from the expanding gas cloud. Give tank and railgun rounds a short-lived air trail. Mortars and artillery should leave the barrel at the expected elevation. Rockets should show powered flight and a broken smoke trail.

Energy weapons — Use short pulse bursts and a restrained glow. Make a charged Gauss shot visibly build before release. Use a narrow, fast railgun trace. A shield interception lights a local blue patch of an otherwise invisible dome at the point of contact. Suppress the normal penetrating-hit effect when fully blocked.

Impacts — Start with a short flash and displaced material, then falling debris, expanding smoke and a persistent surface mark. Concrete fragments, soil, sparks and water spray should identify the surface. A large barrage must leave room to see surviving units.

## Damage and persistence

Progress from dents and soot to engine smoke, fire, occasional ammunition cook-off and a wreck. Show infantry injury through posture and equipment loss. Keep medical indicators contextual. Fade remains and low-value debris first under load. Preserve gameplay-relevant cover and hazards for their full lifetime.

Offer reduced flashes, smoke density and camera shake. Always retain the warning radius, impact location and other cues necessary to make decisions.

---

# Asset production and rights

Start with an original reference asset and a repeatable export process. A successful asset should survive a clean import into the shipping game, an upgrade, a damage event and a change of camera distance.

## Recommended workflow

1. Brief — Record the role, real-world dimensions, intended silhouette, animation states and required attachment points. Collect top, side and three-quarter references. Label reference-only material separately.
2. Block out — In Blender, use metres, applied scale and a consistent ground origin. Export an early glTF binary (.glb) and compare it with an existing rifleman, doorway and road. Check Godot orientation, pivot placement and footprint before detailing.
3. Detail — Model large shapes, articulation and silhouette changes. Bake smaller seams, rivets and creases into normal maps. Use shared materials and texture atlases to limit separate draws. Reserve unique textures for surfaces the player can inspect.
4. Surface — Use physically based materials with base colour, normals and roughness. Pack occlusion, roughness and metalness where supported. Treat colour as sRGB and data maps as linear. Test normal direction and mipmaps. Place wear near handles, tracks, exhausts and crew access.
5. Animate — Name mount points consistently, including turret, barrel, muzzle, doors, seats and exhausts. Keep gameplay anchors stable across detail levels. Export the shared skeleton and reusable clips. Test transitions and interrupted actions in Godot.
6. Deliver — Keep editable sources, a game-ready model, textures, lower-detail versions, simple collision, preview images and a licence record. Reimport on a clean Windows or Linux installation and inspect for missing files.

## Tools and public distribution

Begin with Blender, Godot, Poly Haven and ambientCG. Material Maker is an optional procedural texturing tool. Evaluate third-party animation libraries, terrain generators and AI-assisted models against the prototype before purchasing subscriptions.

Record creator, source URL, asset ID, download date, licence, modifications, attribution and redistribution terms. Verify each item. A licence allowing a packaged game may restrict public source redistribution. Keep restricted originals out of public Git history. Use original or verified redistributable assets for the public repository.

Maintain a separate source library if large working files impede updates. Ship only assets the game needs. No paid tools or account access are assumed.

---

# Performance and graphics settings

Treat the following numbers as starting budgets for an experiment. Triangle count measures geometry. It cannot predict animation cost, material changes, transparency, shadow passes or total frame time by itself.

## Proposed triangles per visible asset

| Asset | Close | Medium | Distant |
| --- | --- | --- | --- |
| Individual soldier | 4,000 | 1,200 | 250 |
| Heavy tank | 15,000 | 4,000 | 700 |
| Light vehicle | 8,000 | 2,500 | 400 |
| Helicopter | 18,000 | 5,000 | 800 |
| Typical building | 12,000 | 3,000 | 300 |
| Tree | 2,000 | 500 | Billboard |

## Why this matters

The v0.68.0 Kestrel test recorded 539 draw calls without troops and 14,540 with 100 rifle squads per side near HQ. The latter scene had 32,169 nodes. These are software-renderer counters. Performance on the player's Radeon R9 M370X remains unverified.

At 2,000 population per side, the headless Kestrel simulation averaged 209 ms per step. A temporary optimisation trial reduced this to 65 ms. The target at 20 Hz is 50 ms per step. CPU work and drawing both need attention as battle size grows.

## How to spend the budget

Choose detail levels by projected screen size with separate thresholds for entering and leaving each level to prevent flicker. Pool detailed models, batch repeated objects by sector and update distant poses less frequently. Skip hidden animation while preserving simulation, targeting, fog and projectile origins.

Low — Simple shadows and distant models, limited lights and debris. Preserve essential combat cues. Test first on older hardware.

Medium — Default candidate with shared PBR textures, moderate shadows and simplified distant animation. High adds longer shadow range, denser vegetation and nearby effects. Ultra adds inspection detail only after profiling.

Keep any adaptive quality feature optional. Reduce cosmetic particles, distant shadows and secondary lights before sacrificing unit identity. Never change combat outcomes or information available to the player with a graphics setting.

---

# Prototype and approval tests

Build one small playable scene before replacing the full roster. It should answer two questions. Can a player read the fight more quickly? Can the game afford the new assets when the same encounter is repeated across a front?

## First scene

Place one heavy tank, a rifle squad and a garrisonable military building beside an asphalt road with a muddy verge, vegetation, partial cover and debris. Include a slope and a shaded doorway. Use the current models to record a baseline from fixed close, normal and wide camera positions.

Repeat with the new assets under identical conditions. Have soldiers cross the road, take cover, fire and enter the building. Drive the tank up the slope, engage two targets independently, intercept a shot with its shield and progress to a damaged state. Repeat at dusk and in rain.

## Proposed approval checks

1. Recognition — In a five-second tactical screenshot test, ask players to identify allegiance, unit class, threatened direction and available cover. Aim for at least 90% correct across ten varied scenes. Record recurring mistakes.
2. Motion — Inspect slow playback for foot sliding, terrain clipping, turret lift, muzzle offsets, flickering shadows and abrupt detail changes. Check that returning the camera to a fight restores the correct poses immediately.
3. Correctness — Replay identical seeded orders at Low and High. Check hit results, fog, garrison state, cover, targeting and deployment. Reject any camera-dependent gameplay differences.
4. Scale — Repeat three times at 500, 1,000 and 2,000 population per side. Include Kestrel concentrations, Riverbend street fighting and Meridian landings. Run a 60-minute stress match before raising limits.
5. Evidence — Record build, hardware, resolution, preset, weather, camera, population and driver. Save paired images, frame-time traces and Dev Mode logs. Press F8 at visible faults. Use an external GPU profiler where available.

## Decision and record

Aim for sustained 30 FPS and 20 simulation steps per second at normal speed on declared target hardware. Compare 95th-percentile frame time against 33.3 ms. These targets await validation. Record the decision, exceptions, reviewer and next test with each asset revision.

Project references • Ridgeline-Design.md • Performance-review-v0.68.0.md • game/README.txt
