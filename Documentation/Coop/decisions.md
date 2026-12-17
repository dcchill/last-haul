# Co-op decision coverage

Paths are relative to scripts and omit .gd unless stated. Local means the named automated scenario passed on loopback. Partial identifies a connected implementation with remaining behaviors or verification. External requires native or account testing. Open means no completed co-op implementation. Case IDs refer to [the acceptance plan](README.md#acceptance-plan). A case reference alone does not indicate a pass.

| ID | Decision | Status | Source | Evidence or required check |
|---|---|---|---|---|
| R1-01 | Maximum squad size - 6 players. | Local | coop/session, coop/party_panel | peer / checks |
| R1-02 | Lobby hosting - Player-hosted through Steam. | External | coop/steam, coop/transport | S1 |
| R1-03 | Matchmaking - Friends-only and private lobbies. | External | coop/steam, coop/transport | S1 |
| R1-04 | Progression - Shared between solo and co-op. | Partial | coop/journal, core/profile, coop/session | checks / peer / P1 |
| R1-05 | Bunker access - Visit the host's bunker. | Partial | world/bunker_hub, build/build_piece | capture / B1 |
| R1-06 | Joining active raids - Reconnections only. | Partial | coop/session, coop/world, coop/journal, ui/main_menu | peer --rejoin / peer --restart / C1 |
| R1-07 | Friendly fire - Completely disabled. | Partial | player/player_condition | peer --raid / M1 |
| R1-08 | Downed state - Crawling and communication. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R1-09 | Revival requirements - Medical supplies required. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R1-10 | Incapacitated teammate transport - Dragging and carrying. | Partial | coop/world, coop/evacuation, player/player_body | M1 |
| R1-11 | Self-revival - Rare medical equipment. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R1-12 | Permanent death - Choose either spectating or returning to the bunker/leaving. | Partial | coop/world | M1 |
| R1-13 | Spectator camera - First-person teammates only. | Partial | coop/world | M1 |
| R1-14 | Extraction - Individual and squad extraction. | Partial | world/extraction_point, coop/world, coop/session | peer --raid / E1 |
| R1-15 | Enemy difficulty scaling - Population and behavior adjustments. | Partial | ai/scav/scav_director, ai/drifters/director, raid/raid | A1 |
| R1-16 | Host disconnection - End raid with recovery safeguards. | Partial | coop/journal, core/profile, coop/session | checks / peer / P1 |
| R1-17 | Voice communication - Proximity and squad radio. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R1-18 | Teammate identification - Contextual identification and FIELD OS. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R1-19 | Quest progression - Individual objectives with shared credit where appropriate. | Partial | coop/intel, world/record, world/whiteout/archive, field_os/pages, coop/world | checks / F1 |
| R1-20 | Pause behavior - Solo can pause; co-op cannot. | Partial | ui/hud, ui/dev_console | B1 |
| R2-01 | Downed state trigger - All lethal damage. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-02 | Base bleed-out duration - 120 seconds. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-03 | Bleed-out modifiers - Injuries, bleeding, temperature and repeated downs. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-04 | Revival duration - Varies by medical equipment and injuries. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-05 | Revival equipment - Dedicated revival kits and compatible advanced medical supplies. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-06 | Post-revival health - Critical health with existing injuries retained. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-07 | Medical treatment of teammates - Full existing medical system. | Partial | player/player_condition, ui/inventory_panel, player/player_body, coop/world | checks / M1 |
| R2-08 | Interrupted revival - Partial progress retained briefly. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-09 | Repeated incapacitation - Increasing penalties without a fixed revival limit. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-10 | Enemy behavior toward downed players - Always ignore downed players. | Partial | raid/raid, ai/scav/scav_director | A1 |
| R2-11 | Downed player equipment access - Radio and self-revival equipment only. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-12 | Solo incapacitation - Only when eligible for self-revival. | Partial | coop/rescue, player/player_condition, player/player | checks / M1 |
| R2-13 | Dragging teammates - Two-handed drag. | Partial | coop/world, coop/evacuation, player/player_body | M1 |
| R2-14 | Carrying teammates - Shoulder carry with weapons unavailable. | Partial | coop/world, coop/evacuation, player/player_body | M1 |
| R2-15 | Casualty movement penalties - Based on combined equipment weight. | Partial | coop/world, coop/evacuation, player/player_body | M1 |
| R2-16 | Casualties inside vehicles - Load into available passenger or casualty positions. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R2-17 | Extracting casualties - Successful extraction with persistent injuries. | Partial | world/extraction_point, coop/world, coop/session | peer --raid / E1 |
| R2-18 | Trading equipment in raids - Dropping only. | Partial | coop/items, coop/escrow, ui/inventory_panel | I1 |
| R2-19 | Looting deceased teammates - Full inventory access. | Partial | coop/items, world/loose_item | I1 |
| R2-20 | Teammate collision - Soft collision with anti-blocking safeguards. | Partial | coop/world, player/player, player/player_body | peer --raid / B1 |
| R2-21 | Shared container access - Concurrent access with authoritative item locking. | Partial | coop/world, inventory/loadout | I1 |
| R2-22 | Bunker interaction permissions - Owner-configurable permissions. | Partial | world/bunker_hub, build/build_piece | capture / B1 |
| R2-23 | Bunker stash security - Private stashes with explicit sharing. | Partial | world/bunker_hub, build/build_piece | capture / B1 |
| R2-24 | Raid deployment readiness - All participating players must ready up. | Local | coop/session, coop/party_panel | peer / checks |
| R2-25 | Squad leadership - Host leads with transferable party leadership. | Local | coop/session, coop/party_panel | peer / checks |
| R2-26 | Raid spawn positions - Squad spawns together with formation spacing. | Partial | coop/world, player/player, player/player_body | peer --raid / B1 |
| R2-27 | Quest objective credit - Shared when logically applicable; individual otherwise. | Partial | coop/intel, world/record, world/whiteout/archive, field_os/pages, coop/world | checks / F1 |
| R2-28 | Discovered intelligence - Shareable documents and map intelligence. | Partial | coop/intel, world/record, world/whiteout/archive, field_os/pages, coop/world | checks / F1 |
| R2-29 | Loot ownership - Physical shared world with first successful acquisition. | Partial | coop/world, inventory/loadout | I1 |
| R2-30 | Post-raid party behavior - Return to host's bunker while retaining individual results. | Partial | world/extraction_point, coop/world, coop/session | peer --raid / E1 |
| R2-31 | Networking authority - Host-authoritative gameplay and world state. | Partial | coop/session, coop/world, coop/manifest | peer / checks / N1 |
| R2-32 | Local player movement - Client prediction with host reconciliation. | Partial | coop/world, player/player, player/player_body | peer --raid / B1 |
| R2-33 | Remote player movement - Interpolated snapshots with limited extrapolation. | Partial | coop/world, player/player, player/player_body | peer --raid / B1 |
| R2-34 | Combat validation - Host validates damage with bounded lag compensation. | Partial | coop/session, coop/world, coop/manifest | peer / checks / N1 |
| R2-35 | Initial simulation tick target - 30 Hz, profile and optimize. | Partial | coop/session, coop/world, coop/manifest | peer / checks / N1 |
| R2-36 | Network relevance - Spatial interest management with squad exceptions. | Partial | coop/relevance, raid/raid | peer --raid / A1 |
| R2-37 | Enemy simulation - Host-only authoritative AI with replicated results. | Partial | coop/relevance, raid/raid | peer --raid / A1 |
| R2-38 | Physics and vehicles - Host-authoritative with prediction where necessary. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R2-39 | Voice transmission - Compressed voice packets with proximity filtering and radio channels. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R2-40 | Save architecture - Individual saves with transaction-based raid settlement. | Partial | coop/journal, core/profile, coop/session | checks / peer / P1 |
| R2-41 | Disconnected player character - Remains in raid and vulnerable during reconnect window. | Partial | coop/session, coop/world | C1 |
| R2-42 | Reconnection duration - Until raid ends or character permanently dies. | Partial | coop/session, coop/world | C1 |
| R2-43 | Unexpected host disconnect - Restore pre-raid state for unresolved players; preserve committed extractions. | Partial | coop/journal, core/profile, coop/session | checks / peer / P1 |
| R2-44 | Voluntary mid-raid abandonment - Normal raid-loss penalties. | Partial | coop/journal, core/profile, coop/session | checks / peer / P1 |
| R2-45 | Multiplayer validation - Host-side checks, transaction IDs, duplicate prevention and consistency validation. | Partial | coop/session, coop/world, coop/manifest | peer / checks / N1 |
| R3-01 | Proximity voice range - Distance-based with obstruction and configurable range. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-02 | Voice activation - Push-to-talk default with optional voice activation. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-03 | Radio availability - Integrated squad radio equipment. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-04 | Radio audio - Dynamic band-limited audio, interference and subtle static. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-05 | Radio signal degradation - Distance, terrain and facility interference. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-06 | Radio channels - Squad channel with configurable subchannels. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-07 | Enemy reaction to player voice - Host-authoritative noise events from proximity speech; no speech recording required. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-08 | Nonverbal communication - Ping system only. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-09 | Voice accessibility - Independent volume, mute, device selection and microphone testing. | Partial | coop/voice, coop/party_panel, coop/world | checks / capture / V1 |
| R3-10 | Downed distress signal - Manual radio call and contextual squad assistance indicator. | Partial | coop/world, coop/voice, field_os/signal_volume | V1 |
| R3-11 | Squad threat assessment - Evaluate individual players and collective squad activity. | Partial | ai/scav/scav_director, ai/drifters/director, raid/raid | A1 |
| R3-12 | Scav target selection - Dynamic threat, visibility, vulnerability and personality assessment. | Partial | ai/scav/scav_director, ai/drifters/director, raid/raid | A1 |
| R3-13 | Scav coordination - Existing squad AI adapts to multiple players. | Partial | ai/scav/scav_director, ai/drifters/director, raid/raid | A1 |
| R3-14 | Drifter horde targeting - Dynamic splitting and merging based on disturbances. | Partial | ai/scav/scav_director, ai/drifters/director, raid/raid | A1 |
| R3-15 | Downed player targeting - All hostile AI ignores incapacitated players. | Partial | raid/raid, ai/scav/scav_director | A1 |
| R3-16 | [Superseded](../Lore/JCC_INTEGRATION.md#implementation-sequence) · Redline is hostile to outsiders. Observations affect threat response. | Legacy assessment | raid/raid, events/director | A1 |
| R3-17 | Redline provocation · Escalate alerts according to witnessed involvement. Baseline hostility applies to each outsider. | Open | - | A1 |
| R3-18 | Eidolon security authorization - Individual credentials and sector awareness. | Open | - | A1 |
| R3-19 | Overseer targeting - Continuously reassess visible threats while maintaining existing behavior. | Partial | ai/overseer_senses, ai/overseer, raid/raid | A1 |
| R3-20 | Enemy population scaling - Bounded map-specific scaling with diminishing returns. | Partial | coop/balance, ai/drifters/director | A1 |
| R3-21 | Boss health scaling - Preserve fixed health and improve multi-target behavior. | Partial | ai/overseer_senses, ai/overseer, raid/raid | A1 |
| R3-22 | Separated squad simulation - Treat separated players as independent active regions of the same world. | Partial | ai/scav/scav_director, ai/drifters/director, raid/raid | A1 |
| R3-23 | Vehicle ownership - Individual persistent ownership with temporary guest access. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-24 | Driving permissions - Owner-configurable access and existing key mechanics. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-25 | Vehicle extraction - Owner retains or acquires vehicle according to defined ownership rules. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-26 | Vehicle passenger gameplay - Existing passenger interactions, shooting and tablet restrictions. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-27 | Vehicle inventory - Shared physical cargo with permission controls and item locking. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-28 | Vehicle damage and maintenance - Preserve existing systems with cooperative repair interactions. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-29 | Aircraft authority - Host-authoritative flight with pilot prediction and reconciliation. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-30 | Swapping vehicle seats - Allowed when physically appropriate. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-31 | Vehicle recovery of casualties - Load and unload incapacitated occupants using physical interactions. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-32 | Unoccupied vehicle simulation - Relevance-based physics and persistent vehicle state. | Partial | coop/fleet, coop/evacuation, coop/storage, coop/world, player/player, vehicle/vehicle | checks / peer --seats / T1 |
| R3-33 | Event scheduling - Single authoritative host event director. | Partial | coop/relevance, raid/raid | peer --raid / A1 |
| R3-34 | Event activity scaling - Respond to local and collective disturbances with bounded frequency. | Partial | events/director, coop/balance | A1 |
| R3-35 | Redline aircraft events - Shared physical aircraft and synchronized event consequences. | Open | - | A1 |
| R3-36 | Eidolon bot deployments - React to individual facility intrusions and collective security state. | Open | - | A1 |
| R3-37 | Event visibility - Events only occur near players. | Partial | events/director, events/operations | A1 |
| R3-38 | Radio event announcements - Faction-specific warnings and contextual transmissions. | Partial | events/director, coop/world, field_os/radio | A1 |
| R3-39 | Concurrent events - Multiple events with map-wide performance and frequency budgets. | Partial | events/director, coop/balance | A1 |
| R3-40 | Teammate map positions - Update live when supported by GPS and communications. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-41 | Lost signal handling - Last known position with timestamp and uncertainty. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-42 | Squad waypoints - Personal and shared markers with author identification. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-43 | Shared navigation routes - Manually distribute routes through FIELD OS. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-44 | Teammate health information - Status indicators with detailed information only when examined or reported. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-45 | Teammate identification - Contextual labels and compatible equipment identification. | Partial | coop/world, ui/map_screen | F1 |
| R3-46 | Intelligence sharing - Explicitly share documents and eligible map discoveries. | Partial | coop/intel, world/record, world/whiteout/archive, field_os/pages, coop/world | checks / F1 |
| R3-47 | Extraction information - Display known individual eligibility and squad extraction status. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-48 | Squad notifications - Prioritized contextual messages using existing FIELD OS design language. | Partial | ui/map_screen, field_os/pages, coop/world | F1 |
| R3-49 | Network update frequencies - Adaptive rates by entity type, distance and relevance. | Partial | coop/relevance, raid/raid | peer --raid / A1 |
| R3-50 | Snapshot transmission - Delta compression, quantization and periodic full snapshots. | Partial | coop/transport, coop/session, coop/world | peer / N1 / S1 |
| R3-51 | Reliable delivery - Reliable transactions and events; unreliable sequenced motion snapshots. | Partial | coop/transport, coop/session, coop/world | peer / N1 / S1 |
| R3-52 | Network congestion handling - Prioritize critical gameplay and reduce low-priority updates. | Partial | coop/transport, coop/world, coop/budget | peer --impair / N1 |
| R3-53 | Host simulation budget - Adaptive centralized scheduling with bounded AI degradation. | Partial | coop/budget, coop/world, tests/coop/impairment | N1 |
| R3-54 | Host performance feedback - Warn about sustained simulation overload and connectivity problems. | Partial | coop/budget, coop/world, tests/coop/impairment | N1 |
| R3-55 | Latency testing - Test 0–200 ms latency and higher-stress scenarios. | Partial | coop/budget, coop/world, tests/coop/impairment | N1 |
| R3-56 | Packet loss testing - Test controlled loss, jitter, interruptions and recovery. | Partial | coop/budget, coop/world, tests/coop/impairment | N1 |
| R3-57 | Multiplayer player-count testing - Validate every player count from one through six. | Local | tests/coop/run.py, tests/test_loop | peer / solo |
| R3-58 | Save consistency testing - Automated concurrent transfer, crash, extraction and duplication tests. | Partial | coop/escrow, coop/outbox, coop/journal | I1 / P1 |
| R3-59 | Transport abstraction - Shared gameplay networking with Steam transport and local development transport. | Partial | coop/transport, coop/session, coop/world | peer / N1 / S1 |
| R3-60 | Version compatibility - Require matching compatible protocol and content versions with clear errors. | Partial | coop/transport, coop/session, coop/world | peer / N1 / S1 |
