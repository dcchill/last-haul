# Last Haul co-op integration

The [survivor campaign update](../Replayability/README.md) uses profile v12 and matching squad content `lh-v12-20261221.1`. It adds per-player field records, owner-local rewards, silent rejoin and [aircraft hold custody](../Replayability/Service.md). The migration matrix below describes the earlier baseline.

## Migration matrix

Baseline e66554e6, Godot 4.7.2 ed1daf0bf, Windows Desktop, Forward+, Jolt with interpolation. Inputs are registered in Game. ItemDB, Profile, Sfx, Game and ScreenFx are local autoloads. Level Designer and Proton Scatter are editor plugins. Native scav simulation lives under native/src. There is no Steam binding in this checkout. Existing graphics, terrain, FIELD OS and Woodlands test edits predate this pass.

| Boundary | Current source | Owner and replica | Persistence | Regression / risk |
|---|---|---|---|---|
| Screen transitions | scripts/core/main.gd, game.gd, ui/hub.gd | Leader requests, host rolls conditions, clients stage same scene | Local preflight journal | test_loop, load failure and duplicate insertion |
| Bunker | world/bunker_hub.gd, build | Host property, local private services | Profile v10 | test_bunker_hub, storage disclosure |
| Motion and view | player/player.gd, dpm/dpm_intent.gd | Host DPM, one local listener and camera | Transient | test_dpm, camera theft, stale input |
| Survival | player/player_condition.gd, player_thermal.gd, helix | Each actor needs independent character state | Owner settles conditions | test_survival, global Profile mutation |
| Loot | inventory/loadout.gd, inv_grid.gd, item_stack.gd | Host grid and item claims, per-owner view | Nested loadout, transaction receipts needed | test_inventory, rollback duplication |
| Simulation | raid/raid.gd, ai, events, native/src | Host AI and director, relevant replicas | Transient | test_raid, dormant split areas |
| Vehicle and aircraft | vehicle, aircraft | Host rigid bodies, seat occupants | Garage and hangar | test_vehicle_world, test_aircraft_world, ownership |
| Exit | world/extraction_point.gd, core/profile.gd | Per-player result, local application | v10 solo MIA rule must stay intact | test_profile_migration, repeated credits |
| Presentation | ui/hud.gd, field_os, audio | Local pause controls and signal-limited reports | Local settings | test_field_os, privacy |

The solo screenshot harness on Intel Iris Xe reported 42 fps, 1,121 draws, 2,404,733 primitives, 30,597 nodes, 728 containers and 26 infected in the internal Perimeter view. This is one frame sample. Capture and logs are in .godot/coop-shot. The disposable v10 fixture in tests/coop is an in-flight solo save from test_loop. No player files are used. Existing navigation edge warnings and sandbox certificate-store errors occur before changes.

## Current scope

Experimental. Use disposable profiles. See [the 125 decisions](decisions.md) and [recorded process results](runs.json). The Steam release gate remains open. The development path connects a walkable bunker party, a ready barrier, a shared raid, survival, inventory, rescue, crew seats, independent extraction and reassembly. Guest prediction, faction behavior, economy recovery and rendering still have gaps.

In the bunker use Escape → Squad. Start Local test / Host in a debug process. Choose Local test / Join on another process with a different APPDATA. The host binds only 127.0.0.1 UDP 38473. The leader cycles the active map using the map button. Each survivor chooses Ready. The leader deploys when every participant is ready. Prepare loadouts before readying. Guests see host construction without storage contents and keep their own private inventory. Only the host currently deploys vehicles. Never point two processes at one save directory.

Hold F in reach to revive a casualty with a Field Trauma Kit. A rare EX-7 can be spent on self-revival. Host-owned garage vehicles support a Crew access toggle. The host simulates ground and air movement, seat occupancy, cargo and departure. Nearby copies interpolate. Ground and flight controls need prediction and real driving tests. In an eligible group exit the aboard owner keeps their vehicle. A found vehicle has a single driver claim. Guest garage deployment and complete recovery when the owner leaves remain open.

HELIX and skills are submitted for simulation without the private biography or previous raid ledger. The host returns owner-only progress, vital signs, discovery evidence, direct kill counts and exit state. Live microphone tests, guest action feedback, effective signal in all underground areas and complete progression parity remain open.

The population caps in scripts/coop/balance.gd are proposed tuning values. Six survivors add at most 18 percent to the existing Everglades drifter roll, 12 percent in Woodlands and 9 percent in Whiteout. Solo, fixed health, loot and explicit count overrides stay unchanged. Local incidents decay over 60 seconds. Noise reduces the next roll interval by less than 18 percent. Overload defers new rolls. Existing cost, concurrent event and resource limits still apply. Redline audio uses the normal receiver with a host event ID. Native Redline hostility still has a global flag.

On the map, share the last surface annotation explicitly. In Intelligence, use Share document by radio on a document personally found this raid. The recipient gets a copy subject to storage capacity. Only the character who read an original earns its retrieval credit on extraction. Whiteout sends only the next assignment ID for placement. Survivor records are independent of party leadership.

Under Voice and radio choose an input device and enable push to talk or proximity voice activation. F9 is nearby speech, F10 is radio. Capture is off by default and stops on focus loss. Local microphone testing never sends packets. The radio has four selectable channels. The host decides recipients. Volume, channel, voice mode and mute preferences are in memory.

## Protocol and trust

The Coop autoload owns a MultiplayerPeer instance and polls it directly. Offline does not open a socket. Version 1 uses bounded UTF-8 JSON and an exact build token in session.gd. Bump the token when changing gameplay data or wire shapes. Stable identity during a raid is the slot bound to the external account, random reconnect secret and raid nonce. Loopback only proves possession of the session token. No account identity, saves or secret is published in metadata. Joining peers supply a validated preparation manifest. The host accepts neither raid position nor final damage reports from guests. Validation cannot establish legitimate ownership of an offline item, and a compromised host or profile is outside the trust model.

| Channel | Role | Limit |
|---|---|---|
| 0 | Reliable party, discrete requests, inventory images and outcomes | 49,152 bytes per message |
| 1 | Ordered lossy movement and squad snapshots | 1,200 bytes |
| 2 | Ordered lossy nearby actors | 1,200 bytes |
| 3 | Ordered lossy microphone frames | 1,200 bytes |

Host and guests send movement at a nominal 30 Hz over the existing physics step. DPM solves actual locomotion. The guest corrects toward current authority, with no history replay yet. Positions are centimetres, angles milliradians, history 60 ticks, full refresh every 30 ticks or on missing baseline. Remote extrapolation stops at 100 ms. Server input goes idle after 350 ms. AI presentation uses 100 m spatial cells and up to 36 nearby actors. Sustained late ticks reduce actor update frequency. These defaults are tunable in world.gd, relevance.gd, budget.gd, rescue.gd and voice.gd. Voice uses 40 ms mono frames at 8 kHz and logarithmic companding. Voice quality, obstruction and routing need live validation. Never enable a microphone in automated tests.

## Save and rollback

The existing solo schema stays at 10. Existing migration code retains its versioned backups. Journal schema 1 is additive and uses two rotating checksummed files beside the local profile. The old application cannot interpret the journal. Before downgrading, exit play and let this build recover any outstanding transaction. Back up the profile, both journal slots and any migration backups together. For the disposable fixture copy tests/coop/solo_v10.json to a unique test path before invoking Profile.load_save. It must apply exactly one ordinary MIA. Never substitute this fixture for a user profile.

| Failure boundary | Current policy |
|---|---|
| No prepared record | Leave v10 image untouched |
| Prepared without a final image | In-memory checkpoints stay private. Try the same host for a pending guest before offline recovery. Restore on confirmed host loss |
| Committed before publication | Republish the complete post-raid image. Do not run rewards again |
| Published before acknowledgement | Replaying the image is idempotent |
| Acknowledged | Ignore repeat settlement. Preserve subsequent bunker changes |
| Invalid checksum or live owner PID | Refuse the load and inspect a copy of the files before restoration |
| Guest intentionally abandons while connected | Apply MIA loss |
| Voluntary abandonment before the host receives the request | Write an abandoning record with the normal MIA image first. The host result can supersede it before recovery |
| Disconnected guest dies | Cache the outcome on the host. On a retry with the original nonce, secret and identity, send the result without granting control. Retain at most 48 recent outcomes in the checksummed .outcomes file |
| Source has already settled | Include its transferred items in the receiver's ordinary extraction |
| Receiver extracts before source settles | Commit personal items. Hold dependent items outside accessible grids in flags.coop_reserve_v1. The transaction key combines raid, receiver and parcel ordinal |
| Source publishes and acknowledges its outcome | Release against that specific raid and source. Replace the receiver's image with both the grant and the removal of the pending claim. Retry full-grid deliveries on bunker entry |
| Session closes with no source proof | Cancel the unproved portion. This prevents duplication on rollback. Losing a valid acknowledgement here can forfeit a legitimate item |
| Receiver crashes after saving a pending claim | Independent parcels can retry in the bunker. Unproved parcels stay inaccessible. Cross-restart recovery of missing proofs remains open |

Profile writers publish a nonempty .playing directory with a unique process token. Stale takeover checks process liveness, then renames the exact token. A prepared guest journal includes a private ticket bound to the original slot, nonce and build. A new process must own the save before it can retry. Use Continue to reconnect. The local transport retries on the original loopback port. Steam also checks account, lobby and original owner. Keep both journal files private. A live player reattaches to the existing host pawn. A completed outcome takes precedence over a new spawn. If the host is unavailable, the recovery window permits returning to the pre-raid image. A guest that chooses offline restoration relinquishes reconnection. On missing or incompatible integration the normal offline load path recovers the journal. A corrupted journal blocks loading. Keep original files and backups if recovery fails.

Raid ownership comes from host objects. Splits inherit their source and cross-source merges are refused. Reloads track each unit. Attachments follow their own origin. Extraction separates mixed bags recursively. Consumed supplies have no durable item grant. Sales use the ordinary bunker inventory, which excludes pending transfers. Guest commands reference host handles and revisions. Drop, split, equip, unequip and use are available through context menus. Hold F to open a container, cargo or a casualty. Use the context menu, Ctrl-click or Take All to transfer. The host revalidates reach and revisions. A dead player leaves one searchable body with overflow on the ground. Guest free rearrangement, modification, crafting, NPC reclamation and derived-value paths still need coverage.

Press 5 while down for a distress call. Radio messages respect the selected band, signal volumes and range. HELIX and skills are submitted for simulation without the private biography or previous raid ledger. The host returns owner-only progress, synchronized vital signs and exit state. Live microphone tests, guest action feedback, effective signal in all underground areas and complete progression parity remain open.

## Steam export gate

Candidate dependency pin for the Windows x86-64 validation branch is Godot 4.7.2, GodotSteam 4.24 with the corresponding corrected MultiplayerPeer build, Steamworks SDK 1.65. Treat this combination as unverified until the exact binary set loads and passes S1. Use the [GodotSteam GDExtension package](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/) with ordinary Godot export templates and the maintained [MultiplayerPeer upstream](https://codeberg.org/godotsteam/multiplayerpeer). Do not mix module and extension distributions. Check the [maintainer's peer identity fix](https://steamcommunity.com/groups/godotsteam/announcements) before selecting binaries. Record the exact release hashes and retain the supplied licenses and notices. Use only authorized Steamworks redistributables including the matching Windows steam_api64.dll. No SDK files, accounts or keys are included here.

The owner must provision a private Steam branch and app entitlement for at least two separate test accounts. Supply the developer's App ID in project setting last_haul/steam/app_id for the export. Debug builds can instead read LH_STEAM_TEST_APP. Leave both unset for offline development. The adapter expects Steam, SteamMultiplayerPeer, authenticated peer mapping, private [lobbies](https://partner.steamgames.com/doc/features/multiplayer/matchmaking), [sockets and relay](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay). Confirm API signatures in the installed binding, including callback names, App ID initialization, virtual port 0, identity mapping, packet channels and cleanup. A relay path and acceptable network performance are not guaranteed.

## Reproduce

Run from the repository root in PowerShell. All multiplayer processes have separate directories in .godot. The runner checks script errors as well as exit codes.

```powershell
$env:APPDATA = (New-Item -ItemType Directory -Force .godot/coop-review).FullName
$env:LOCALAPPDATA = $env:APPDATA
$engine = ".\Godot_v4.7.2-stable_win64_console.exe"
$env:LH_SUITES = "profile,profile_migration,inventory,loop"
$env:LH_RAID_LOAD_TIMEOUT_MS = "240000"
& $engine --headless --path . res://tests/test_runner.tscn
& $engine --headless --path . res://tests/coop/checks.tscn
python tests/coop/run.py
python tests/coop/run.py 2 --raid
python tests/coop/run.py 6 --light
python tests/coop/run.py 2 --raid --impair
python tests/coop/run.py 2 --raid --rejoin
python tests/coop/run.py 2 --raid --trade
python tests/coop/run.py 2 --raid --offline-death
python tests/coop/run.py 2 --raid --seats
python tests/coop/run.py 2 --restart
python tests/coop/run.py 2 --raid --restart
New-Item -ItemType Directory -Force .godot/coop-shot
& $engine --path . --position -4000,-4000 res://tests/coop/capture.tscn
& $engine --path . --position -4000,-4000 res://tests/coop/poses.tscn
```

## Evidence and limits

The focused solo suite passed 2,657 baseline checks, 2,783 after initial integration and 2,729 after the profile locking change, all with zero failures. Counts varied in the live checkout. Godot warned of one leaked object on the last run. The full baseline suite was interrupted after a Brute charge assertion and the default raid-load timeout. A subsequent broad DPM and survival run was also interrupted to free resources. The 107 dedicated assertions include a legacy save copy, malformed manifests, profile contention, recovery before and after commit, duplicate receipt handling, mixed-source transfers, abandonment, solo death and revival, a two-rescuer race, treatment consent and costs, document credit, contested storage, seats, population caps and synthetic voice codec checks.

The vehicle, vehicle_world, aircraft and aircraft_world suites passed 5,572 assertions twice. The first run logged callbacks on detached Proton Scatter nodes. The second run, after guarding scene teardown, had no script errors. The sandbox certificate warning and navigation bake warnings remained.

The restart harness ran first with scripted scene loading and then in two complete Everglades scenes. It exited the deployed guest, opened its isolated profile in a different process and verified the same host pawn and one extraction after reload. Host replication work was 0.388 / 0.981 / 1.480 ms at p50 / p95 / p99 over the most recent 900 samples. This measures neither an abrupt process kill nor Steam.

Additional two-process Everglades runs passed. A forced disconnect reattached the original living pawn. In a separate run the guest bled out offline and received one loss on reconnection while the host extracted. An initial send error while ENet was closing prompted a connection state check. The rerun was clean apart from existing certificate and navigation messages. A transfer run sent two requests for one stack, then invoked both pickups in order on the authority. Both saves reloaded with all four bandages on the host, zero on the guest and exactly one transfer delivery. Pickup and exit placement were scripted. These are short headless tests.

The separate-process party suite passed counts 2–6. These sessions exercise the real transport, deployment barriers and local journals with test-driven loading and outcomes. Two full headless Everglades scenes also passed a short raid with a camera and spawn check, guest movement, a direct friendly hit, scripted positioning at the highway, an actual extraction countdown and local save reload. One full host with five lightweight input and snapshot clients passed the six-player variant. No six-renderer performance claim follows from this test.

Impairment was applied after ENet delivery to transient packets only. Each direction added half the requested nominal RTT and ±21 ms jitter. One-second windows cycled 0, 50, 100, 150, 200 and 350 ms across 0, 1, 3 and 5 percent loss. The inbound quota was 14,500 JSON characters/s with a subsequent 800 ms outage. All 24 windows ran before extraction. Peak buffered traffic was eight packets per endpoint. The host reported 0.553 / 0.899 / 1.909 ms replication work and 33.331 / 33.865 / 44.345 ms tick spacing at p50 / p95 / p99. The guest warned of a navigation sync timeout. This does not measure raw network loss, retransmission, total simulation work or a soak.

### Captures and map coverage

The [solo reference](captures/before.png) uses the internal Perimeter view. The Godot [bunker panel](captures/squad.png) reported 6,890 draws on the [hosting view](captures/hosting.png) and 6,903 on [audio](captures/voice.png). The render logged shader instance-buffer exhaustion. The Back control was checked visually. These captures predate the conditional crew access control. No new third-party character models or textures. The paired studies use the existing survivor rig and worn gear in the Godot studio.

| Study | Approach | Nearest view |
|---|---|---|
| Drag | [Approach](captures/pose1-2.png) | [Detail](captures/pose1-1.png) |
| Shoulder carry | [Approach](captures/pose2-2.png) | [Detail](captures/pose2-1.png) |
| Treatment | [Approach](captures/pose3-2.png) | [Detail](captures/pose3-1.png) |
| Searchable body | [Approach](captures/body-2.png) | [Detail](captures/body-1.png) |

The revised standing pose closes the leg gaps. Contact varies with separation and stance. Backpack clipping during carry, slopes, hand contact, movement and camera transitions still need gameplay review.

| Map | Current evidence |
|---|---|
| Everglades | Two full headless peers, short movement and settlement scenarios. Six peers with lightweight clients. Scripted placement for exit and some interactions |
| Whiteout | Personal dispatch eligibility checks. Facility and multi-party playthrough pending |
| Woodlands | Solo transport loading. No authored extraction. Co-op completion unverified |
| Perimeter, Terminal, Eidolon | Existing frozen availability preserved. No full co-op playthrough |

## Acceptance plan

| Case | Procedure and remaining evidence |
|---|---|
| S1 | Export to two entitled Steam accounts. Check overlay invitation, private membership, incompatible builds, seventh peer denial, owner departure, relay diagnostics, reconnect, extraction and profile reload |
| B1 | Walk both bunkers, compare geometry, confirm private stash, attempt unauthorized edits, change leader, cancel a load, compare solo and shared pause |
| C1 | Interrupt the guest while alive, downed, carrying, seated and after settlement. Confirm token binding and one pawn. Restart each machine separately |
| M1 | Exercise lethal sources, collateral effects, self treatment, denial of inventory, two-hand and shoulder transport through doors, bleed-out, spectator switch and wipe |
| E1 | Split exits, timer, casualty and conditional exits on each supported map. Check committed results remain unchanged |
| P1 | Stop at each journal boundary. Replay receipts, corrupt each slot and simulate lost host before guest acknowledgement |
| I1 | Race one item, partial stacks, corpse, nested packs, reload, vehicle cargo and derived assets across crash boundaries. Verify quantities and value |
| A1 | Spread and regroup on every region. Check scavs, horde continuity, boss health, faction targeting, credentials and shared events |
| T1 | Race ground and aircraft seats, test driver permissions, owner disconnect, passenger controls, cargo, repair, casualty loading and extraction |
| V1 | On consenting test machines check mic selection, mute, focus loss, channel isolation, obstruction, distance, radio interference and proximity-only AI stimuli |
| F1 | Compare live and stale positions through denied volumes. Check waypoint authors, known exits, document permissions and individual quest grants |
| N1 | Exercise bad identities, stale requests, loss, long breaks and constrained bandwidth. Collect six-client 30–60 minute and longer soak traces, memory, scheduler, bytes and correction data |
