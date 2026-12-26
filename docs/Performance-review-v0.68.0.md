# Ridgeline performance review · v0.68.0 · c223796

Keep the current population limits until movement, targeting and infantry display costs fall. Start with the existing Riverbend optimisations. Even after a trial of those changes, Kestrel at 2,000 population per side spent 65 ms simulating 50 ms of game time before drawing anything. Lower graphics settings alone cannot resolve that slowdown.

## Army size and camera position

Mean milliseconds per simulation step and per update of the 3D scene. The last column is the 95th percentile of the combined time across both camera positions. One in twenty samples took roughly this long or longer.

| Map | Population per side | Simulation | Scene near HQ | Scene at centre | Combined p95 |
|---|---:|---:|---:|---:|---:|
| Kestrel Valley | 500 | 19.8 | 32.2 | 30.0 | 84.5 |
| | 1,000 | 55.1 | 63.5 | 48.8 | 165.3 |
| | 2,000 | 208.9 | 127.0 | 103.5 | 456.0 |
| Riverbend | 500 | 12.4 | 22.3 | 4.6 | 41.2 |
| | 1,000 | 26.5 | 42.6 | 9.2 | 78.1 |
| | 2,000 | 69.3 | 94.7 | 20.0 | 199.1 |
| Meridian | 500 | 21.2 | 33.1 | 26.8 | 64.2 |
| | 1,000 | 69.7 | 65.8 | 50.7 | 159.4 |
| | 2,000 | 228.3 | 132.3 | 97.2 | 440.2 |

The game attempts 20 simulation steps per second (game/valley.gd around line 1583). Multiple steps can run before one scene update. The combined column measures a controlled workload and cannot be converted directly into gameplay FPS. A slow simulation can trigger extra catch-up work, making player input feel sluggish.

## Recommended implementation order

### 1. Limit local searches and off-camera animation on every map

In game/battle.gd around lines 1346–1405, nearby searches can scan the entire army outside Riverbend. A separate instrumented Kestrel run at 1,000 per side spent 35 ms thinking and 23 ms resolving movement per 68 ms step. Use the existing spatial grid for all large armies. Keep exact distance checks, stable tie breaking and a full scan fallback for long-range queries. Test movement across cell boundaries, deaths, boarding and disembarking.

In game/motion.gd around line 251, extend Riverbend's off-camera infantry shortcut. Preserve gameplay positions, visibility, selection and projectile origins. Refresh poses as units return to view and check rooftops and camera jumps.

A temporary copy with both map restrictions removed gave these mean times in milliseconds. These are paired changes and their individual contributions were not isolated.

| Map and population per side | Simulation before → trial | Scene near HQ | Scene at centre |
|---|---:|---:|---:|
| Kestrel 1,000 | 55.1 → 25.6 | 63.5 → 68.3 | 48.8 → 11.8 |
| Kestrel 2,000 | 208.9 → 65.0 | 127.0 → 129.6 | 103.5 → 25.3 |
| Meridian 1,000 | 69.7 → 29.3 | 65.8 → 64.3 | 50.7 → 9.3 |

### 2. Reduce the cost of visible soldiers

Kestrel at the same near-HQ camera position, 900 × 530, Godot Compatibility renderer with Mesa software rendering. These are renderer counters. GPU frame times on player hardware remain unknown.

| Rifle squads per side | Scene nodes | Draw calls | Primitives |
|---|---:|---:|---:|
| 0 | 1,969 | 539 | 638,592 |
| 50 | 17,069 | 7,540 | 3,205,592 |
| 100 | 32,169 | 14,540 | 5,772,592 |

Review game/valley.gd around lines 741–780 and game/motion.gd. Full actors are created even for hidden units. Initial scene synchronisation alone took about two seconds at 2,000 per side in these mass-spawn tests. Pool detailed actors and allocate them as they become visible. Keep full animation for nearby and selected squads. At medium distance update limbs less frequently and combine rigid equipment meshes. At long distance batch simplified soldiers by spatial sector using Godot MultiMesh and reduce shadows. Preserve faction colours, weapon silhouettes, deployment states and staggered fire. Check shadow passes separately before deciding how far to reduce them.

### 3. Avoid repeated urban firing checks

A short instrumented engagement with 80 mixed squads or vehicles per side placed 28–100 m apart cost 168 ms per Riverbend step. The blocked-shot function accounted for 88.5 ms (53%). Kestrel took 91.7 ms with 11.8 ms in that function. Timings include nested calls. The quieter Riverbend results above do not predict city firefights.

Review game/battle.gd around line 992 and game/city.gd lines 206–226. Filter by weapon compatibility, range and priority before tracing through city blocks. Retain viable targets and stagger broad searches across squads. Respond immediately to manual targeting and new threats. Recheck actual visibility before firing. A diagnostic cache of exact directional city queries cleared every three steps saw 85,797 repeated queries out of 237,881 (36%). Test a short-lived static geometry cache separately. Invalidate on destruction and keep smoke, fog and rooftop checks current. The repeat rate is not a measured speedup.

### 4. Verify sustained play before increasing limits

* Repeat each scenario at least three times on the same hardware. Compare the native Linux and Faugus builds on the target machine. Record simulation time, scene updates, GPU frame time, draw calls, memory and frame-time spikes separately.
* Run 30-minute matches with production, sound, weather, casualties, strategic view, naval loading and active combat. Include Ashfall and compare a concentrated front with multiple skirmishes. Track frame times early and late to detect accumulation. Profile the HUD and effects before cutting detail.
* Start at 1,000 then 2,000 per side. Trial 3,000 only after sustained 20 Hz simulation at normal speed. Proposed initial targets are p95 simulation below 25 ms and scene updates below 10 ms, with actual frame time checked separately against 33.3 ms for 30 FPS. These are engineering targets, not verified limits.
* Compare identical seeded orders before and after each change. Check target choices, friendly collisions, shots through walls, fog leaks, reinforcement queues, ferry routes and objective completion. Keep unit decisions independent of camera position.

## Test scope

Godot 4.4.1 on a Linux cloud CPU with a two-core quota. Main table uses headless runs with normal frame processing disabled. Spawn 50, 100 or 200 rifle squads per side on a 5 m grid near each HQ, ten squads per row. Disable audio and automatic recruitment, construction and research. Time the initial scene separately, then run 85 fixed 0.05 s steps, each followed by scene synchronisation. Discard five warm-up steps and measure 40 near friendly HQ followed by 40 at map centre. Camera order and elapsed simulation time are coupled. Separate mixed combat tests used 30 measured steps after five warm-ups, with rifles, MG, heavy infantry, AT, light and heavy tanks, medics and engineers. Instrumentation adds overhead and some tests shared CPU time. These short synthetic runs identify priorities. They do not establish maximum playable population, sustained AI cost, memory growth or GPU performance on the player's machine.
