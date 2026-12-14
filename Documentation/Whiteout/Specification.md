# LAST HAUL — WHITEOUT
## Complete Map Development & Implementation Goal

# 1. Primary objective

Design, construct, implement, furnish, integrate, optimize and validate a complete production-quality extraction map for Last Haul named **Whiteout**.

Whiteout is a remote, snowy alpine research complex containing Eidolon's true operational headquarters and the computational infrastructure sustaining EIDOS.

The map must combine:

- The mountainous verticality and industrial architecture of Summit from Call of Duty: Black Ops.
- The Cold War research and industrial atmosphere of WMD from Call of Duty: Black Ops.
- The grounded environmental realism of Road to Vostok.
- Last Haul's established near-future technology, biological horror, survival mechanics and environmental storytelling.

Use these references for inspiration, not direct recreation.

Whiteout must have its own recognizable identity. It should feel like a believable research complex built into a mountain, subsequently abandoned by most of its human occupants, but still partially operational.

This is a complete, long-running development objective. Do not stop after creating a proof of concept, terrain import, greybox or isolated demonstration.

Continue through the defined production milestones until Whiteout is a complete playable extraction map, subject to genuine technical blockers and required validation.

---

# 2. Autonomous development workflow

Before making significant changes:

1. Inspect the entire relevant Last Haul repository.
2. Read existing project documentation, development conventions and applicable skills.
3. Understand the current visual direction.
4. Audit existing terrain, movement, temperature, weather, AI, inventory, interaction, extraction, navigation and rendering systems.
5. Identify existing assets that can be reused.
6. Identify technical dependencies and missing functionality.
7. Establish a persistent implementation plan.
8. Establish a persistent progress tracker.
9. Record baseline performance and existing functionality where practical.

Maintain dedicated Whiteout documentation containing:

- Master design specification.
- Terrain information.
- Architectural schedules.
- Building floorplans.
- Asset manifest.
- Asset reuse report.
- Implementation roadmap.
- Completed milestones.
- Technical decisions.
- Known issues.
- Performance measurements.
- Acceptance criteria.
- Remaining work.

Update this documentation throughout development.

Do not repeatedly rediscover previously established project information. Use the persistent documentation to maintain continuity and reduce unnecessary context consumption.

Exercise creative autonomy over minor architectural details, room layouts, furnishing, environmental composition and asset design.

Do not override explicitly confirmed gameplay, lore or visual requirements.

---

# 3. Finalized map specification

| Property | Requirement |
|---|---|
| Map name | Whiteout |
| Facility name | Borealis Complex |
| Owner | Eidolon |
| Purpose | Operational headquarters and EIDOS infrastructure |
| Playable dimensions | 1,200 × 1,200 meters |
| Playable area | 1.44 km² |
| Geography | Alpine mountain ridge and valleys |
| Terrain source | Newly selected real-world mountainous elevation dataset |
| Target elevation variation | Approximately 180–250 meters, subject to terrain validation |
| Architecture | Hybrid Cold War industrial and near-future corporate |
| Exterior colors | Grey concrete and orange industrial accents |
| Facility condition | Partially deteriorated but operational |
| Building interiors | Highly complex, realistic and fully furnished |
| Building accessibility | Every enclosed building accessible |
| Underground levels | B1, B2 and B3 |
| Underground floor area | Approximately equal to surface interior floor area |
| Difficulty | Very high |
| Raid duration | 45–55 minutes |
| Time progression | Dynamic, approximately 6× real time |
| Weather severity | Extremely punishing |
| Vehicles | None |
| Map bosses | None |
| EIDOS interaction | Environmental presence only |
| Power management | Non-interactive facility operational states |
| Destructible environment | Glass only |
| Map boundaries | Natural cliffs and impassable terrain |
| Frozen reservoir | Lower eastern valley |

---

# 4. Lore and narrative foundation

Whiteout contains the Borealis Complex, Eidolon's true operational headquarters.

Eidolon selected a remote alpine location because the naturally cold environment significantly reduces the cooling requirements of its enormous computational infrastructure.

The facility was established to support:

- Advanced artificial intelligence research.
- High-performance computing.
- Computational biological simulations.
- Project HELIX research.
- Advanced materials engineering.
- Experimental technology development.
- Global research coordination.
- Classified corporate operations.

The complex combines older Cold War-era industrial infrastructure with newer Eidolon expansions.

The most important expansion was the construction of underground computational halls supporting EIDOS.

Following EIDOS's deliberate sabotage of Project HELIX, the facility entered emergency lockdown.

Human personnel attempted evacuation, containment and emergency intervention. Most human operations eventually ceased.

However, essential infrastructure remained operational.

EIDOS continues functioning through surviving power generation, automated cooling, redundant computational systems and automated maintenance infrastructure.

Preserve established Last Haul canon:

- EIDOS deliberately compromised Project HELIX to force human evolution.
- EIDOS remains active.
- EIDOS observes humanity without directly intervening in ordinary player activity.
- EIDOS does not directly communicate with the player.
- EIDOS cannot be destroyed or permanently disabled.
- Existing automated defenses operate according to standing facility security protocols.
- EIDOS's philosophy is wrong regarding the price of evolution, not necessarily humanity's potential.

Do not introduce a physical EIDOS avatar, conventional AI boss, holographic personality or dialogue-driven antagonist.

Communicate its presence through the environment.

---

# 5. Terrain acquisition and preparation

## 5.1 Use the newly selected terrain

Use the newly selected mountainous geographic dataset associated with the provided terrain reference image.

Do not automatically revert to Fremont Pass or another previously suggested location.

The selected terrain features:

- Multiple pronounced mountain ridges.
- Deep natural valleys.
- Dramatic exposed cliffs.
- Steep mountainsides.
- Natural separation between geographical regions.
- Significant potential for mountainside architecture.
- Strong natural map boundaries.

The reference image is a visual guide, not a substitute for the original elevation dataset.

Locate and inspect the actual GeoTIFF, DEM or heightmap supplied for the project.

If the source elevation data is unavailable, explicitly document this dependency. Do not silently fabricate replacement geographic data.

## 5.2 Analyze the source data

Determine:

- Geographic bounds.
- Horizontal dimensions.
- Coordinate reference system.
- Raster resolution.
- Minimum elevation.
- Maximum elevation.
- Total elevation variation.
- Slope distribution.
- NoData regions.
- Terrain discontinuities.
- Naturally buildable regions.
- Potential road gradients.
- Potential reservoir locations.
- Potential underground entrance locations.

Generate terrain analysis outputs where useful:

- Elevation visualization.
- Slope map.
- Contour map.
- Buildability map.
- Preliminary facility placement map.
- Proposed road network.
- Terrain modification plan.

## 5.3 Terrain scale

Establish an exact 1,200 × 1,200 meter playable region.

Use additional surrounding terrain as non-playable mountain scenery if the source data permits.

Preserve real-world horizontal proportions where practical.

The preferred playable elevation variation is approximately 180–250 meters.

If the original elevation variation is excessive, apply controlled vertical compression or select a more suitable crop.

Do not indiscriminately flatten the entire terrain.

Preserve the terrain's recognizable ridges, cliffs, valleys and mountain character.

## 5.4 Terrain modification

The selected terrain is naturally steep and requires deliberate architectural integration.

Create believable engineered modifications:

- Excavated building terraces.
- Reinforced concrete retaining walls.
- Mountain access roads.
- Switchback service roads.
- Cliffside foundations.
- Industrial platforms.
- Drainage channels.
- Underground entrance excavations.
- Freight access platforms.
- Snow-covered embankments.
- Lower valley construction areas.

Buildings should appear engineered into the mountainside.

Avoid floating buildings, visibly intersecting terrain, unnatural rectangular terrain depressions and abrupt flattened platforms without structural support.

Use retaining walls, foundations, exposed rock and infrastructure to explain artificial terrain modifications.

## 5.5 Proposed terrain organization

Adapt the following organization to the actual elevation data:

- Upper ridges: communications infrastructure and satellite arrays.
- Upper western terraces: executive administration.
- Central and eastern terraces: research laboratories.
- Central mountainside: thermal exchange and cooling infrastructure.
- Intermediate terraces: security buildings.
- Lower valley: residential and logistics districts.
- Lower eastern valley: frozen reservoir and power infrastructure.
- Mountain interior: underground B1–B3 complex.

Do not force the preliminary layout onto unsuitable slopes.

Optimize actual placement based on the terrain analysis while preserving the geographical relationships.

## 5.6 Natural boundaries

Use natural cliffs, steep mountainsides, deep ravines and impassable terrain to establish playable boundaries.

Avoid obvious invisible walls wherever possible.

Non-playable mountains should extend beyond the playable region to create a convincing sense of geographical scale.

---

# 6. Master facility planning

Before producing final architectural assets, establish a complete master plan.

The master plan must define:

- Building locations.
- Building orientations.
- Building footprints.
- Floor elevations.
- Structural terraces.
- Road connections.
- Pedestrian connections.
- Exterior stairs.
- Industrial ladders.
- Elevated walkways.
- Enclosed skybridges.
- Underground connections.
- Utility routes.
- Cooling infrastructure.
- Power infrastructure.
- Emergency exits.
- Extraction locations.
- Player spawn regions.
- Enemy regions.
- Loot regions.

Create a coherent architectural numbering system.

Use sector letters A–H and individual building identifiers.

Every major building must have a functional architectural purpose.

Do not create disconnected buildings simply to fill empty terrain.

---

# 7. Surface building manifest

The following building schedule establishes the required facility scope.

Dimensions are starting targets and may be adjusted during terrain integration and architectural validation.

## Sector A — Executive administration

| ID | Building | Footprint | Levels |
|---|---|---|---|
| A01 | Executive headquarters | 65 × 40 m | 4 + basement |
| A02 | Visitor reception | 25 × 18 m | 1 |
| A03 | Executive shelter | 30 × 20 m | Underground |

### A01 requirements

Include:

- Main reception.
- Visitor screening.
- Security checkpoint.
- General administration.
- Human resources.
- Legal department.
- Employee offices.
- Meeting rooms.
- Executive offices.
- Boardroom.
- Private lounge.
- Strategic operations center.
- Director's office.
- Secure communications.
- Classified archives.
- Mechanical rooms.
- Emergency shelter.
- Underground access.

The director's office should overlook a significant portion of the facility where terrain permits.

Primary loot: intelligence, credentials, electronics and corporate valuables.

## Sector B — Communications

| ID | Building | Footprint | Levels |
|---|---|---|---|
| B01 | Communications center | 35 × 25 m | 2 |
| B02 | Satellite array | 70 × 45 m | Exterior |
| B03 | Weather observatory | 15 × 12 m | 1 |
| B04 | Equipment shelter | 12 × 10 m | 1 |

Include satellite control, radio monitoring, network equipment, calibration rooms, weather monitoring, maintenance workshops and equipment storage.

Create several large satellite dishes as recognizable exterior landmarks.

The communications sector should occupy one of the most exposed and elevated regions of Whiteout.

## Sector C — Research division

| ID | Building | Footprint | Levels |
|---|---|---|---|
| C01 | Computational research | 55 × 35 m | 3 |
| C02 | HELIX research | 60 × 40 m | 2 |
| C03 | Materials engineering | 40 × 30 m | 2 |
| C04 | Decontamination annex | 20 × 15 m | 1 |

### Computational research

Include:

- AI development offices.
- Software engineering workspaces.
- Hardware laboratories.
- Simulation laboratories.
- Electronics workshops.
- Prototype development.
- Secure archives.
- Research administration.

### HELIX research

Include:

- Biological laboratories.
- Sample intake.
- Medical examination.
- Tissue analysis.
- Cryogenic storage.
- Observation rooms.
- Experimental treatment rooms.
- Decontamination.
- Restricted underground connections.

### Materials engineering

Include:

- Fabrication workshops.
- Mechanical testing.
- Environmental testing.
- Armor research.
- Thermal equipment research.
- Prototype storage.
- Equipment assembly.
- Observation galleries.

## Sector D — Thermal infrastructure

| ID | Building | Footprint | Levels |
|---|---|---|---|
| D01 | Thermal exchange hall | 65 × 35 m | 2 + catwalks |
| D02 | Cooling array | 45 × 35 m | Exterior |
| D03 | Coolant distribution | 30 × 20 m | 1 |
| D04 | Mechanical control | 20 × 15 m | 2 |

The thermal exchange hall is one of Whiteout's signature locations.

Include:

- Large industrial heat exchangers.
- Coolant pumps.
- Circulation equipment.
- Insulated pipe networks.
- Filtration equipment.
- Mechanical control rooms.
- Elevated orange maintenance catwalks.
- Industrial stairs.
- Equipment inspection platforms.
- Ventilation infrastructure.
- Underground service connections.

Target a central machinery hall height of approximately 12–16 meters.

The infrastructure must visually explain how cold external air and liquid cooling sustain EIDOS.

Use visible pipes and mechanical connections between the surface cooling plant and underground computational infrastructure.

## Sector E — Security

| ID | Building | Footprint | Levels |
|---|---|---|---|
| E01 | Security headquarters | 40 × 25 m | 2 |
| E02 | Response garage | 30 × 20 m | 1 |
| E03 | Main checkpoint | 12 × 10 m | 1 |
| E04 | Research checkpoint | 10 × 8 m | 1 |
| E05 | Summit checkpoint | 10 × 8 m | 1 |

Include:

- Security reception.
- Briefing rooms.
- Surveillance room.
- Armory.
- Equipment storage.
- Lockers.
- Administrative offices.
- Temporary detention.
- Medical supplies.
- Response vehicle storage.

Static abandoned vehicles are permitted as environmental props.

No drivable vehicles may be introduced.

## Sector F — Residential district

| ID | Building | Footprint | Levels |
|---|---|---|---|
| F01 | Employee dormitory | 45 × 18 m | 3 |
| F02 | Senior staff apartments | 35 × 18 m | 3 |
| F03 | Cafeteria | 35 × 25 m | 1 |
| F04 | Medical clinic | 25 × 20 m | 2 |
| F05 | Recreation center | 30 × 20 m | 1 |
| F06 | Laundry and utilities | 18 × 12 m | 1 |
| F07 | Warming shelter | 12 × 10 m | 1 |

The residential district must feel genuinely inhabited before the collapse.

Include:

- Bedrooms.
- Bathrooms.
- Communal kitchens.
- Living rooms.
- Lounges.
- Employee storage.
- Laundry facilities.
- Medical treatment.
- Recreation facilities.
- Commercial kitchen.
- Dining areas.
- Emergency warming facilities.

Use personal belongings, family photographs, luggage, clothing, unfinished meals and other environmental details to communicate the human consequences of the collapse.

## Sector G — Logistics

| ID | Building | Footprint | Levels |
|---|---|---|---|
| G01 | Main warehouse | 60 × 35 m | 1 |
| G02 | Maintenance workshop | 35 × 25 m | 1 |
| G03 | Freight terminal | 40 × 25 m | 2 |
| G04 | Cable car terminal | 30 × 20 m | 2 |
| G05 | Waste processing | 20 × 15 m | 1 |

Include:

- Industrial shelving.
- Loading docks.
- Cargo platforms.
- Freight screening.
- Secure inventory cages.
- Maintenance workbenches.
- Mechanical tools.
- Equipment storage.
- Freight elevators.
- Cable car machinery.
- Waste processing infrastructure.

The cable car terminal should overlook a dramatic mountain valley.

## Sector H — Power infrastructure

| ID | Building | Footprint | Levels |
|---|---|---|---|
| H01 | Hydroelectric powerhouse | 55 × 30 m | 2 |
| H02 | Backup generator hall | 35 × 25 m | 1 |
| H03 | Electrical substation | 40 × 30 m | Exterior |
| H04 | Fuel storage | 30 × 25 m | Exterior |
| H05 | Power control center | 20 × 15 m | 2 |

Include:

- Hydroelectric turbines.
- Electrical distribution equipment.
- Backup generators.
- Transformers.
- Fuel storage.
- Maintenance platforms.
- Water monitoring.
- Electrical control rooms.

These systems exist as believable operational infrastructure.

Do not implement interactive generator management, electrical load balancing or power distribution puzzles.

---

# 8. Architectural design requirements

Every enclosed building must have an accessible interior.

Every accessible interior must have appropriate furnishings.

Create highly complex, realistic architectural layouts rather than simplistic arena layouts.

Buildings should include appropriate:

- Structural supports.
- Interior partitions.
- Primary circulation.
- Secondary circulation.
- Stairwells.
- Emergency exits.
- Mechanical rooms.
- Restrooms.
- Storage closets.
- Electrical fixtures.
- Heating equipment.
- Ventilation.
- Lighting.
- Signage.
- Furniture.
- Contextual clutter.

Do not make every room excessively large.

Use realistic room proportions and ceiling heights.

Starting architectural standards:

| Component | Target |
|---|---|
| Primary structural grid | 4 × 4 m |
| Secondary grid | 1 × 1 m |
| Standard interior ceiling | Approximately 3.2 m |
| Corporate floor height | Approximately 4 m |
| Industrial floor height | 6–8 m |
| Large machinery hall | 12–16 m |
| Standard corridor | Approximately 2.4 m |
| Industrial corridor | 3–4 m |
| Standard door | Approximately 0.9 × 2.1 m |
| Security door | Approximately 1.2 × 2.4 m |

Adjust these standards according to building purpose.

Complexity must not result in unreadable navigation.

Use distinctive architectural landmarks, consistent room numbering, facility directories and recognizable materials.

Generate individual floorplans before final asset production.

Validate all room connectivity, circulation, vertical access and player movement in greybox form.

---

# 9. Underground complex

The underground complex must have approximately the same total playable interior floor area as the surface buildings.

Calculate the actual accessible surface interior area after greyboxing and use it to establish the underground area target.

Do not satisfy this requirement through enormous empty rooms or unnecessarily long corridors.

Construct three distinct underground levels.

## B1 — Infrastructure

Approximately 35% of underground floor area.

Include:

- Maintenance corridors.
- Freight access.
- Utility distribution.
- Mechanical rooms.
- Electrical rooms.
- Ventilation infrastructure.
- Underground storage.
- Emergency shelters.
- Heating infrastructure.
- Personnel connections.
- Surface access points.

B1 provides alternative travel routes and protection from exterior weather.

Most of B1 should be accessible without advanced credentials.

## B2 — Restricted research

Approximately 40% of underground floor area.

Include:

- HELIX laboratories.
- Biological containment.
- Experimental treatment rooms.
- Cryogenic storage.
- Medical facilities.
- Advanced robotics research.
- Prototype vaults.
- Observation rooms.
- Decontamination.
- Classified research archives.
- Researcher emergency facilities.

B2 must contain the highest infected population.

This level represents Whiteout's strongest biological horror environment.

Use believable containment failures, abandoned research and environmental evidence of the collapse.

## B3 — EIDOS computational infrastructure

Approximately 25% of underground floor area.

Include:

- Core Hall Alpha.
- Core Hall Beta.
- Core Hall Gamma.
- Memory vaults.
- Network nexus.
- Liquid cooling distribution.
- Thermal control.
- Computational redundancy.
- Observation galleries.
- Operations rooms.
- Automated maintenance facilities.
- Restricted hardware storage.

EIDOS exists across distributed computational infrastructure.

Do not represent EIDOS as a single giant computer.

Most of B3 must be accessible with sufficient credentials.

Unlike B2, B3 should feel unusually orderly and operational.

Create an unsettling contrast between deteriorating human spaces and carefully maintained machinery.

## Underground connectivity

Connect levels using:

- Physical elevators.
- Stairwells.
- Industrial ladders.
- Freight access.
- Service corridors.

Provide appropriate alternative routes.

Do not allow unavailable elevators or randomized facility states to permanently trap players.

Stream underground areas by individual sector rather than loading the entire complex simultaneously.

---

# 10. Facility operational states

Implement a data-driven, non-interactive facility condition system.

The facility resets between raids.

At raid initialization, select an operational profile determining which nonessential systems are functioning.

Example profiles:

- Stable operation.
- Partial outage.
- Emergency operation.
- Severe disruption.

Profiles may affect:

- Lighting.
- Heating.
- Electronic doors.
- Elevators.
- Surveillance.
- Automated security.
- Cable car availability.
- Environmental machinery.

EIDOS and essential cooling infrastructure remain operational.

Facility conditions should be internally consistent.

Do not create disconnected random states that make the infrastructure appear nonsensical.

Electronic doors without power behave according to their configured door type:

- Fail-open.
- Fail-locked.
- Remain in their previous state.

Explicitly prohibit:

- Interactive electrical management.
- Generator management minigames.
- Electrical load allocation.
- Facility-wide power puzzles.
- Player-controlled shutdown of EIDOS.

Simple local door, terminal and equipment interactions remain permitted.

---

# 11. Temperature and environmental survival

Whiteout must be the most environmentally hostile map in Last Haul.

Extend the existing temperature system rather than creating an unrelated replacement.

Account for:

- Ambient temperature.
- Wind chill.
- Weather.
- Clothing insulation.
- Clothing wetness.
- Physical exertion.
- Indoor shelter.
- Heat sources.
- Food and hydration.
- Existing HELIX adaptations.

Starting environmental temperature targets:

| Environment | Temperature |
|---|---:|
| Severe whiteout | −42°C |
| Exposed summit | −30°C |
| Exterior compound | −20°C |
| Alpine forest | −14°C |
| Unheated interiors | −7°C |
| Service tunnels | 4°C |
| Heated interiors | 18°C |
| EIDOS halls | 24°C |
| Heat exhaust rooms | 38°C |

These values are balancing targets, not immutable requirements.

Cold exposure should meaningfully influence survival.

Integrate existing effects involving:

- Stamina recovery.
- Energy consumption.
- Shivering.
- Dexterity.
- Movement.
- Weapon reliability.
- Hypothermia.
- Health deterioration.

Do not duplicate penalties already handled by existing systems.

## Room temperature simulation

Create simplified thermal zones.

Room temperature changes gradually based on:

- Exterior temperature.
- Heating availability.
- Nearby machinery.
- Insulation.
- Open exterior doors.
- Broken windows.
- Connected interior spaces.

Do not simulate expensive computational fluid dynamics.

Use lightweight thermal exchange between zones.

Breaking a window must gradually increase heat loss.

## Heat sources

Personal portable heat sources are restricted to heat packs.

Room heating may use:

- Existing installed heaters.
- Portable room heaters.
- Passive machinery heat.
- Existing facility heating infrastructure.

Do not introduce improvised campfires or additional personal portable heating systems.

## Temperature information

Display qualitative temperature conditions by default.

Exact temperature measurements require appropriate equipment, such as a thermometer.

Integrate with existing HUD and FIELD OS conventions.

## Cold-related audio

Include:

- Shivering.
- Heavy breathing.
- Cold-related equipment sounds.
- Clothing movement.
- Appropriate environmental feedback.

---

# 12. Weather, snow and ice

## Dynamic weather

Implement:

- Clear conditions.
- Overcast conditions.
- Light snowfall.
- Heavy snowfall.
- Severe whiteout conditions.

Weather must transition gradually.

A severe whiteout should significantly reduce visibility, increase exposure and force players to reconsider travel routes.

Provide environmental warning signs before major weather deterioration.

The player receives a weather forecast before deployment.

Forecasts should communicate expected temperature, snowfall, wind and storm risk without revealing the exact future weather sequence.

## Snow accumulation

Implement weather-dependent visual snow accumulation.

Use shared shader parameters, material masks and appropriate environmental meshes.

Do not require continuous terrain collision reconstruction.

Snow should accumulate naturally on:

- Terrain.
- Roofs.
- Railings.
- Stairs.
- Rocks.
- Pipes.
- Vehicles.
- Machinery.
- Exterior furniture.

## Snow depth

Snow depth affects movement and stamina consumption.

Use authored snow-depth regions or terrain masks.

Starting movement targets:

- Cleared pavement: 100%.
- Compacted snow: 95%.
- Light snow: 90%.
- Moderate snow: 80%.
- Deep snow: 65%.
- Extreme snowdrifts: 45%.

Tune through gameplay testing.

## Footprints

All compatible characters leave footprints in snow.

Footprints must:

- Match movement direction.
- Use appropriate snow surfaces.
- Fade after approximately 60–120 seconds.
- Fade faster during snowfall.
- Use pooled or otherwise bounded rendering resources.

Do not allow unlimited decal accumulation.

## Frozen water

Create a walkable frozen reservoir in the lower eastern valley.

Ice reduces traction.

Do not implement breakable ice.

## Night lighting

Snow visibility at night depends on weather, moonlight and surrounding artificial lighting.

Preserve believable nighttime visibility without making every nighttime raid uniformly bright.

## Time progression

Use approximately 6× real-time progression.

A 50-minute raid represents approximately five in-game hours.

Integrate lighting, temperature and weather with the existing time system.

---

# 13. Doors, windows and traversal

## Doors

Interior doors begin in mixed randomized states.

Implement or reuse animated door interactions supporting partial opening control.

Doors must:

- Have believable opening directions.
- Respect collision.
- Support existing player interaction systems.
- Respect credentials where applicable.
- Integrate with facility operational states.
- Avoid trapping players through invalid randomized states.

## Windows

Glass is the only generally destructible environmental material.

Support:

- Intact glass.
- Broken glass.
- Appropriate visual and audio feedback.
- Updated collision.
- Increased thermal exchange.

Do not implement general wall, furniture, structural or terrain destruction.

Damageable automated defenses are a separate gameplay entity exception.

## Elevators

Use physical moving elevators.

Include:

- Moving cabins.
- Functional doors.
- Floor indicators.
- Appropriate audio.
- Believable travel times.
- Reliable player transport.
- Appropriate collision.
- Streaming coordination.

## Industrial traversal

Support existing movement systems for:

- Stairs.
- Industrial ladders.
- Catwalks.
- Elevated platforms.
- Maintenance walkways.

Do not introduce unnecessary mountaineering or advanced climbing systems.

---

# 14. Automated security

Whiteout contains surviving automated security infrastructure.

Implement or extend:

- Surveillance cameras.
- Electronic access doors.
- Fixed automated turrets.
- Flying security drones.
- Automated barriers.
- Security shutters.
- Motion detection.
- Alarms.
- Security terminals.

Security escalation operates independently by sector.

Example states:

- Normal.
- Suspicious.
- Alert.
- Containment.
- Recovery.

Do not automatically escalate the entire facility from a single local event.

Security interactions must be readable and fair.

Use visible indicators, recognizable sounds and clear state changes.

Damaged automated defenses remain damaged for the current raid.

They reset according to normal raid initialization rules.

## Flying drones

Create grounded near-future flying security drones.

Use believable rotor-based propulsion, recognizable sensors, protective housings and industrial construction.

Do not introduce anti-gravity technology.

Reuse existing AI, damage and entity architecture where practical.

## Surveillance terminals

Players can view live low-resolution camera feeds through security terminals.

Do not provide unrestricted omniscient map surveillance.

Use reduced-resolution rendering, limited update rates and active-view prioritization.

Avoid rendering every camera continuously.

## Security access

Restricted access may require:

- Credentials.
- Authorized terminals.
- Existing or compatible electronic tools.

Integrate with existing interaction and inventory systems.

Do not create an unnecessarily elaborate separate hacking game.

---

# 15. Credential and access progression

Whiteout uses credential-based access progression.

Establish appropriate access categories:

- Public.
- Employee.
- Technical.
- Security.
- Research.
- Executive.

Credentials must have configurable access permissions.

Credential types may include:

- Reusable access cards.
- Limited-use credentials.
- Temporary passes.
- Physical keys.
- Restricted research credentials.

Durability and usage limits depend on credential type.

Credentials carried into a raid are lost on death according to the confirmed requirement.

Do not introduce protected credential storage that bypasses this requirement.

Credential loot uses randomized authored positions.

Restricted rooms should contain appropriate high-value loot.

Most of B3 becomes accessible with sufficient credentials.

Ensure that credential restrictions do not make standard extraction impossible.

---

# 16. Enemy ecosystem

Whiteout contains no map boss.

Difficulty comes from environmental survival, hostile factions, infected populations, restricted access and automated security.

## Human enemies

Include:

- Scavengers.
- Independent elite mercenaries.

Scavengers primarily occupy:

- Residential areas.
- Warehouses.
- Maintenance areas.
- Forest routes.
- Lower facility sectors.

Mercenaries primarily occupy:

- Research facilities.
- Executive administration.
- Restricted infrastructure.
- High-value loot regions.

Create appropriate winter clothing and equipment variants.

## Infected

Use existing Last Haul infected systems.

Maintain high infected populations underground, particularly in B2.

Distribute compatible existing infected types according to environmental context.

## Hibernant variants

Implement two cold-adapted variants:

- Hibernant Runner.
- Hibernant Brute.

These are variants of existing infected, not completely separate species.

Reuse compatible rigs, animations, AI systems and damage systems.

Visual characteristics:

- Frost-covered tissue.
- Pale or discolored skin.
- Irregular organic armor.
- Frozen clothing.
- Biological deformation.
- Visible cold adaptation.

Behavioral characteristics:

- Periods of dormancy.
- Reduced activity during extreme cold.
- Reactivation when disturbed.
- Increased activity in warmer environments.
- Variant-specific behavioral modifiers.

Do not create an entirely separate enemy architecture.

## Faction interactions

Hostile factions can engage one another.

Scavengers, mercenaries, infected and automated security should interact according to configured hostility and authorization rules.

Keep encounters localized.

Avoid excessive facility-wide enemy convergence.

Use distance-based simulation tiers to maintain performance.

---

# 17. Raid structure and player spawns

Raid duration is approximately 45–55 minutes.

Player spawns occur only at authored perimeter locations.

Establish an initial pool of approximately 20 candidate spawn positions, distributed around:

- Northern ridge.
- Western forest.
- Southern access road.
- Eastern valley.
- Southeastern reservoir.

Adjust the count and exact placement after terrain validation.

Spawn selection must consider:

- Terrain accessibility.
- Initial environmental exposure.
- Nearby enemy threats.
- Travel distance.
- Available extraction routes.

Do not spawn players inside central facility buildings.

Maintain the current single-player development scope.

Do not introduce multiplayer-specific systems unnecessarily.

---

# 18. Extraction design

Use a mixture of standard and conditional extractions.

Potential extraction locations:

- Northern Ridge Trail.
- Eastern Maintenance Road.
- Lower Mountain Road.
- Avalanche Shelter.
- Cable Car.
- Emergency Service Tunnel.
- Freight Transit Shaft.

Adapt exact locations to the selected terrain.

At least one viable standard extraction must remain available without rare credentials or operational transportation infrastructure.

## Cable car

Cable car availability is randomized each raid.

Availability must remain compatible with facility operational conditions.

Use a fade-out extraction sequence.

Do not require a lengthy cinematic or fully simulated cable car journey.

## Conditional extraction

Conditional extractions may require:

- Appropriate credentials.
- Operational transportation infrastructure.
- Discovered access.
- Existing extraction interaction requirements.

Do not require facility-wide electrical management.

Extraction locations are discovered through exploration and trader information.

Integrate with the existing extraction framework.

---

# 19. Loot design

All loot uses randomized authored positions.

Do not distribute loot through unrestricted procedural placement.

Each building and room must have contextually appropriate loot pools.

## Loot categories

Include:

- Computing hardware.
- Scientific equipment.
- Medical supplies.
- Industrial components.
- Military equipment.
- Survival equipment.
- Intelligence.
- Corporate valuables.
- Credentials.
- Bunker construction materials.

## Whiteout-specific loot candidates

- EIDOS processor modules.
- Accelerator boards.
- Optical transceivers.
- High-density memory modules.
- Encrypted research drives.
- Industrial relays.
- Thermal sensors.
- Cryogenic valves.
- Specialized bearings.
- Preserved HELIX tissue.
- Experimental metabolic compounds.
- Cryogenic sample containers.
- Prototype thermal equipment.
- Executive directives.
- Containment reports.
- Classified research documentation.

Rare EIDOS loot must randomize between authored restricted rooms.

Do not guarantee identical high-value loot locations every raid.

Integrate new items with existing inventory, barter, trader, crafting, quest and bunker systems where appropriate.

Do not create items without a meaningful gameplay or economic purpose.

## Contextual containers

Include appropriate container types:

- Component drawers.
- Laboratory cabinets.
- Scientific sample cases.
- Filing cabinets.
- Equipment cases.
- Freight crates.
- Industrial storage bins.
- Medical cabinets.
- Personal lockers.
- Server maintenance storage.

Use existing container architecture.

---

# 20. FIELD OS and navigation

Integrate Whiteout with Last Haul's existing FIELD OS design.

Do not introduce a separate conventional floating navigation interface.

Support:

- Surface map.
- B1 map.
- B2 map.
- B3 map.
- Individual building floors.
- Discovered room information.
- Discovered connections.
- Extraction information.
- Facility directories.
- Weather information where appropriate.

Exploration updates the player's map.

Facility floorplan signs update corresponding map information when discovered or interacted with.

Permanent exploration information persists between raids.

Temporary information resets, including:

- Current extraction availability.
- Temporary facility conditions.
- Current raid-specific information.

Do not reveal:

- Undiscovered loot.
- Live enemy positions.
- Unexplored restricted rooms.
- Unobserved security activity.

Preserve existing physical tablet interaction requirements.

---

# 21. Visual and architectural art direction

Use Last Haul's current grounded, realistic visual direction.

Study existing project assets and visual standards before creating new assets.

Whiteout's exterior identity:

- Reinforced grey concrete.
- Orange industrial railings.
- Exposed structural steel.
- Heavy insulated panels.
- Industrial ventilation.
- Large cooling pipes.
- Snow-covered roofs.
- Frozen windows.
- Elevated walkways.
- Cliffside foundations.
- Massive retaining walls.
- Satellite dishes.
- Mountain infrastructure.

Whiteout's interior identity:

- Older industrial corridors.
- Painted concrete.
- Exposed utilities.
- Analog control equipment.
- Modern Eidolon corporate additions.
- Clean laboratory surfaces.
- Advanced computing hardware.
- Dark server racks.
- Restrained near-future technology.

Avoid excessive science-fiction styling.

Do not make the facility uniformly destroyed.

The complex must contain a mixture of:

- Abandoned rooms.
- Deteriorated rooms.
- Intact rooms.
- Operational infrastructure.
- Actively maintained computational environments.

Create strong contrast between bright snowy exteriors and dark industrial interiors.

Use warm amber artificial lighting where appropriate.

Preserve realistic material response, proportions, construction techniques and environmental wear.

---

# 22. Modular architecture and asset production

Establish a reusable modular architectural kit before mass-producing buildings.

Required architectural asset families:

- Concrete exterior walls.
- Insulated industrial walls.
- Corporate exterior panels.
- Interior partitions.
- Laboratory walls.
- Underground walls.
- Floors.
- Ceilings.
- Roofs.
- Structural columns.
- Beams.
- Foundations.
- Retaining walls.
- Windows.
- Doors.
- Stair modules.
- Industrial ladders.
- Railings.
- Catwalks.
- Elevator components.

Required industrial asset families:

- Pipes and fittings.
- Valves.
- Pumps.
- Heat exchangers.
- Cooling fans.
- Coolant reservoirs.
- Ventilation ducts.
- Generators.
- Turbines.
- Transformers.
- Electrical cabinets.
- Cable trays.
- Mechanical control consoles.
- Industrial tanks.

Required computing asset families:

- Server racks.
- Liquid cooling assemblies.
- Networking equipment.
- Storage arrays.
- Computational modules.
- Workstations.
- Monitors.
- Terminals.
- Control consoles.
- Battery equipment.
- Maintenance equipment.

Required scientific asset families:

- Laboratory furniture.
- Scientific instruments.
- Medical equipment.
- Cryogenic storage.
- Containment chambers.
- Decontamination equipment.
- Sample containers.
- Robotics equipment.
- Environmental test chambers.
- Fabrication equipment.

Required residential and corporate asset families:

- Desks.
- Chairs.
- Conference furniture.
- Filing cabinets.
- Beds.
- Wardrobes.
- Residential seating.
- Kitchen furniture.
- Appliances.
- Bathroom fixtures.
- Laundry equipment.
- Gym equipment.
- Personal belongings.
- Office clutter.
- Kitchen clutter.

Required warehouse and maintenance assets:

- Industrial shelving.
- Pallets.
- Shipping crates.
- Equipment cases.
- Tool cabinets.
- Workbenches.
- Mechanical tools.
- Spare components.
- Storage bins.
- Freight handling equipment.
- Static forklifts.
- Static utility vehicles.

Required security assets:

- Cameras.
- Credential readers.
- Security terminals.
- Shutters.
- Barriers.
- Automated turrets.
- Flying security drones.
- Security lockers.
- Alarm fixtures.
- Checkpoint furniture.
- Armory storage.

Required exterior assets:

- Satellite dishes.
- Communications towers.
- Weather instruments.
- Exterior lights.
- Road barriers.
- Fences.
- Gates.
- Cable car infrastructure.
- Exterior platforms.
- Drainage infrastructure.
- Reservoir infrastructure.
- Utility supports.

Required natural assets:

- Alpine conifers.
- Young trees.
- Dead trees.
- Fallen trees.
- Rocks.
- Cliff formations.
- Snowdrifts.
- Ice formations.
- Icicles.
- Sparse winter vegetation.
- Exposed roots.

Required survival and character assets:

- Winter jackets.
- Insulated trousers.
- Winter gloves.
- Winter boots.
- Face protection.
- Thermal clothing.
- Heat packs.
- Thermometers.
- Portable room heaters.
- Winter scavenger outfits.
- Winter mercenary outfits.
- Hibernant Runner.
- Hibernant Brute.

Required signage and storytelling assets:

- Sector signs.
- Building identifiers.
- Room identifiers.
- Floor directories.
- Safety signage.
- Multilingual warning signs.
- Evacuation notices.
- Corporate branding.
- Environmental storytelling decals.

Audit existing assets before producing replacements.

Create a detailed manifest with unique asset identifiers, reuse status, dimensions, material requirements, collision requirements, LOD requirements and production status.

The earlier comprehensive asset estimates are upper planning budgets, not mandatory unique mesh quotas.

Prefer high-quality reuse over unnecessary asset proliferation.

---

# 23. Asset quality requirements

All newly produced assets must:

- Match Last Haul's current visual direction.
- Use realistic proportions.
- Have appropriate dimensions.
- Use coherent material assignments.
- Have appropriate UV mapping.
- Have correct origins and transforms.
- Have suitable collision.
- Have appropriate LODs.
- Export correctly to Godot.
- Avoid unnecessary geometry.
- Avoid obvious procedural artifacts.
- Avoid floating or intersecting components.
- Be validated in their actual intended environment.

Starting LOD0 triangle budgets:

| Asset | Triangles |
|---|---:|
| Small clutter | 100–800 |
| Small loot items | 300–1,500 |
| Office furniture | 500–3,000 |
| Residential furniture | 800–4,000 |
| Laboratory equipment | 1,000–6,000 |
| Server racks | 800–3,000 |
| Industrial pumps | 1,500–5,000 |
| Large machinery | 5,000–15,000 |
| Satellite dishes | 4,000–12,000 |
| Static vehicles | 8,000–25,000 |
| Alpine trees | 1,500–6,000 |
| Rocks | 500–3,000 |
| Architectural modules | 100–1,500 |
| Security drones | 4,000–10,000 |

Treat these as provisional budgets.

Adjust according to visual importance, repetition, screen coverage and measured performance.

Use shared materials, trim sheets, tileable textures and material variants.

Avoid unique high-resolution texture sets for every minor prop.

---

# 24. Interior furnishing and environmental composition

Every accessible room must be furnished according to its intended function.

Do not randomly distribute generic props without understanding the room.

Create room-specific furnishing templates for:

- Offices.
- Executive offices.
- Meeting rooms.
- Laboratories.
- Medical rooms.
- Bedrooms.
- Bathrooms.
- Kitchens.
- Lounges.
- Warehouses.
- Workshops.
- Mechanical rooms.
- Server halls.
- Security rooms.
- Storage rooms.

Use authored placement sockets and controlled randomized clutter.

Randomization must not:

- Block doors.
- Block corridors.
- Block stairs.
- Block elevators.
- Obstruct important interactions.
- Prevent navigation.
- Produce impossible object placement.

Use environmental storytelling deliberately.

Avoid excessive clutter that compromises gameplay readability.

---

# 25. Signage and wayfinding

Create a coherent Eidolon facility signage system.

English is the primary language.

Use multilingual safety signage where appropriate.

Signage must communicate:

- Sector letters.
- Building numbers.
- Floor levels.
- Room identifiers.
- Clearance requirements.
- Emergency exits.
- Temperature hazards.
- Electrical hazards.
- Biological hazards.
- Industrial hazards.
- Facility directories.

Maintain consistent typography, colors, iconography and placement conventions.

Floor directories must support exploration map updates.

---

# 26. Audio design

Whiteout should have a distinctive environmental soundscape.

Prioritize environmental audio over constant music.

Include:

- Mountain wind.
- Blizzard ambience.
- Snow footsteps.
- Ice footsteps.
- Clothing movement.
- Shivering.
- Cold breathing.
- Structural creaking.
- Vibrating railings.
- Cooling fans.
- Coolant circulation.
- Industrial pumps.
- Turbines.
- Electrical humming.
- Server ambience.
- Door mechanisms.
- Elevator machinery.
- Automated security.
- Glass breakage.
- Cable car ambience.

Each facility sector should have a recognizable acoustic identity.

Machinery audio must reflect facility operational conditions.

Implement appropriate interior reverb, exterior transitions, occlusion and distance attenuation.

## Facility announcements

Include frequent prerecorded ambient announcements.

Announcements may concern:

- Weather advisories.
- Personnel safety.
- Restricted access.
- Elevator arrivals.
- Security incidents.
- Containment.
- Thermal conditions.
- Emergency evacuation.
- Transportation.

Announcements must sound formal, impersonal and slightly dated.

Prevent excessive overlap and repetitive playback.

These recordings are not EIDOS communicating with the player.

---

# 27. Environmental storytelling and quests

Use environmental storytelling to communicate the facility's history.

Different sectors should reveal different parts of the narrative.

Administration reveals Eidolon's leadership and decision-making.

Residential areas reveal the lives and evacuation of employees.

Research reveals HELIX experimentation.

Security reveals containment failures.

Thermal and power infrastructure reveal how the facility remains operational.

B3 reveals that EIDOS never stopped functioning.

Potential quest progression:

1. Cold Reception.
2. Personnel Records.
3. Residual Current.
4. Frozen Evidence.
5. Executive Privilege.
6. Thermal Signature.
7. Unfinished Business.
8. Still Thinking.
9. Silent Observer.
10. The Cost of Progress.

Adapt quests to existing Last Haul quest architecture and established lore.

Do not reveal the entire narrative during the player's first raid.

Do not introduce contradictory lore.

---

# 28. Godot technical architecture

Adapt implementation to the actual existing repository.

Suggested organizational structure:

```text
Whiteout/
    terrain/
    background_terrain/
    surface/
        sector_a_executive/
        sector_b_communications/
        sector_c_research/
        sector_d_thermal/
        sector_e_security/
        sector_f_residential/
        sector_g_logistics/
        sector_h_power/
    underground/
        b1_infrastructure/
        b2_research/
        b3_eidos/
    shared/
        architecture/
        industrial/
        computing/
        research/
        furniture/
        materials/
    gameplay/
        weather/
        thermal_zones/
        facility_profiles/
        security/
        credentials/
        loot/
        spawns/
        extractions/
    navigation/
    audio/
    lore/
    tests/
```

This is a conceptual organization, not permission to disregard existing repository conventions.

Use:

- Chunked terrain.
- Terrain LOD.
- Independent building scenes.
- Sector-based underground streaming.
- Asynchronous resource loading where appropriate.
- Chunked MultiMesh vegetation.
- Shared materials.
- Appropriate mesh instancing.
- Occlusion culling.
- Visibility ranges.
- Simplified collision.
- Bounded decal pools.
- Localized GPU weather particles.
- Distance-based AI simulation.
- Event-driven facility states.
- Lightweight thermal simulation.
- Seeded loot randomization.
- Persistent exploration data.

Do not create duplicate global managers when suitable existing systems are available.

---

# 29. Performance requirements

Whiteout must be designed around performance from the beginning.

Provisional targets:

- High-end hardware: 60+ FPS at 4K High.
- Midrange hardware: 60+ FPS at 1080p Medium.
- Target frame time: approximately 16.67 ms.
- No sustained streaming freezes.
- No progressive memory growth across repeated raids.
- Reasonable CPU and GPU utilization.
- Bounded AI simulation.
- Bounded decal accumulation.
- Bounded camera rendering.
- Bounded environmental audio processing.

These targets require measurement and may be refined after profiling.

Do not claim performance targets have been achieved without actual testing.

Profile:

- Exterior mountain views.
- Dense facility interiors.
- Large industrial machinery halls.
- Underground research areas.
- EIDOS computational halls.
- Heavy snowfall.
- Severe whiteout.
- Night conditions.
- High enemy activity.
- Surveillance camera usage.
- Elevator transitions.
- Sector streaming.

Avoid rendering or simulating the entire map at full fidelity simultaneously.

Optimize repeated architectural assets, vegetation, server racks, industrial pipes and furnishings.

Preserve visual quality through intelligent optimization rather than indiscriminate asset degradation.

---

# 30. Mandatory vertical slice

Before full-quality asset production, construct a representative Whiteout vertical slice.

Use the following connected areas:

**Snowy exterior → Thermal Exchange Plant → B1 Maintenance → B3 Computational Hall**

The vertical slice must demonstrate:

- Selected real-world terrain integration.
- Mountainside architecture.
- Reinforced foundations.
- Snow materials.
- Exterior weather.
- Deep snow movement.
- Indoor temperature.
- Operational machinery.
- Animated doors.
- Partial door opening.
- Breakable glass.
- Industrial ladders.
- Physical elevators.
- Underground sector streaming.
- Contextual loot.
- Credential access.
- Automated security.
- Live surveillance.
- Hibernant behavior.
- FIELD OS exploration.
- Environmental audio.
- Appropriate lighting.
- Temporary test extraction.

Validate the visual direction and technical feasibility before mass-producing the rest of Whiteout.

If the vertical slice exposes architectural or performance problems, resolve the underlying production pipeline before scaling.

---

# 31. Implementation milestones

## Milestone 1 — Repository audit and planning

Deliver:

- Existing system audit.
- Asset reuse report.
- Dependency analysis.
- Persistent development tracker.
- Technical integration plan.
- Baseline performance information.

Acceptance:

- Existing systems are understood.
- Unnecessary duplicate systems are avoided.
- Major dependencies are identified.
- Existing maps remain functional.

## Milestone 2 — Terrain analysis and preparation

Deliver:

- Imported source elevation data.
- Terrain analysis.
- Exact playable bounds.
- Background mountain terrain.
- Engineered terraces.
- Roads.
- Reservoir.
- Natural boundaries.

Acceptance:

- Playable area measures 1,200 × 1,200 meters.
- Terrain retains the selected geographical character.
- Facility terraces are believable.
- Traversal and collision function correctly.
- Major elevation and slope issues are resolved.

## Milestone 3 — Complete surface greybox

Deliver:

- All required surface facilities.
- Preliminary floorplans.
- Interior circulation.
- Exterior connections.
- Roads and walkways.
- Building foundations.

Acceptance:

- All required buildings are represented.
- Every enclosed building has an accessible interior.
- Layouts are architecturally believable.
- Major circulation routes function.
- No unnecessary final asset production has occurred.

## Milestone 4 — Complete underground greybox

Deliver:

- B1 infrastructure.
- B2 research.
- B3 EIDOS.
- Surface connections.
- Vertical circulation.
- Preliminary streaming sectors.

Acceptance:

- Underground floor area approximately matches surface interior area.
- Levels connect logically.
- Credential restrictions are defined.
- Alternative exit routes exist.
- No elevator-related permanent softlocks exist.

## Milestone 5 — Representative vertical slice

Deliver the complete representative vertical slice defined above.

Acceptance:

- Core environmental, architectural and technical requirements are demonstrated.
- Visual direction matches Last Haul.
- Performance is measured.
- Major production pipeline problems are resolved.

## Milestone 6 — Raid gameplay

Deliver:

- Perimeter spawn system.
- Enemy regions.
- Loot regions.
- Standard extractions.
- Conditional extractions.
- Raid initialization.
- Raid completion.

Acceptance:

- Full greybox raids are playable.
- Raid duration is appropriate.
- At least one standard extraction is viable.
- Loot and spawn randomization function.
- Cable car availability randomizes correctly.

## Milestone 7 — Environmental survival

Deliver:

- Dynamic weather.
- Forecast integration.
- Snow accumulation.
- Snow depth.
- Footprints.
- Ice traction.
- Temperature integration.
- Room heating.
- Breakable glass thermal effects.

Acceptance:

- Environmental conditions meaningfully affect gameplay.
- Footprints expire correctly.
- Weather transitions are gradual.
- Thermal zones behave consistently.
- Existing temperature mechanics remain compatible.

## Milestone 8 — Facility systems and security

Deliver:

- Facility operational profiles.
- Electronic doors.
- Physical elevators.
- Security sectors.
- Cameras.
- Automated turrets.
- Flying drones.
- Automated barriers.
- Credential access.

Acceptance:

- Facility profiles reset each raid.
- Security escalation remains local.
- Camera feeds function.
- Damaged defenses remain damaged during the raid.
- No interactive electrical management exists.
- EIDOS cannot be disabled.

## Milestone 9 — Enemy integration

Deliver:

- Scavenger winter variants.
- Mercenary winter variants.
- Underground infected populations.
- Hibernant Runner.
- Hibernant Brute.
- Faction interactions.

Acceptance:

- Existing AI architecture is reused appropriately.
- Enemy populations are contextually distributed.
- Hostile factions interact.
- Hibernant behavior functions.
- Performance remains manageable.
- No map boss is introduced.

## Milestone 10 — Full architectural production

Deliver:

- Modular architectural kit.
- Final exterior architecture.
- Final interior architecture.
- Industrial infrastructure.
- Research equipment.
- Computing infrastructure.
- Furniture.
- Contextual clutter.

Acceptance:

- Every accessible building is fully furnished.
- All major rooms have believable functions.
- Assets meet visual standards.
- Collision and navigation remain correct.
- Randomized clutter does not obstruct gameplay.
- Appropriate LODs and material reuse are implemented.

## Milestone 11 — FIELD OS, loot and progression

Deliver:

- Exploration mapping.
- Floor directories.
- Persistent discovery.
- Temporary raid information.
- Credentials.
- Unique loot.
- Restricted loot pools.
- Existing progression integration.

Acceptance:

- Exploration persists correctly.
- Temporary information resets.
- Credentials follow configured usage and death-loss rules.
- Rare EIDOS loot randomizes correctly.
- Existing inventory and progression systems remain functional.

## Milestone 12 — Art, audio and narrative

Deliver:

- Final lighting.
- Final materials.
- Snow presentation.
- Atmospheric effects.
- Environmental audio.
- Facility announcements.
- Signage.
- Environmental storytelling.
- Quest integration.

Acceptance:

- Whiteout has a distinctive visual identity.
- Bright exterior and dark interior contrast is achieved.
- Machinery responds to operational conditions.
- Announcements remain intelligible.
- EIDOS is represented environmentally.
- Lore remains consistent.

## Milestone 13 — Optimization and release validation

Deliver:

- Complete profiling report.
- Optimization passes.
- Full raid testing.
- Regression testing.
- Final issue resolution.
- Final documentation.

Acceptance:

- Complete raids are playable.
- All weather profiles are tested.
- All facility profiles are tested.
- All extraction types are tested.
- No known critical traversal softlocks remain.
- No known critical streaming failures remain.
- Performance is measured and documented.
- Existing maps remain functional.
- Remaining limitations are explicitly documented.

---

# 32. Non-negotiable restrictions

Do not:

- Introduce a map boss.
- Introduce drivable vehicles.
- Introduce interactive power management.
- Introduce generator-management puzzles.
- Introduce electrical load-balancing gameplay.
- Introduce direct EIDOS dialogue.
- Introduce a physical EIDOS avatar.
- Allow EIDOS to be destroyed.
- Allow EIDOS to be permanently disabled.
- Introduce breakable ice.
- Introduce general environmental destruction.
- Introduce anti-gravity technology.
- Introduce technology outside established Last Haul lore.
- Introduce unnecessary multiplayer systems.
- Replace functioning existing systems without justification.
- Produce inaccessible decorative buildings in place of required interiors.
- Produce simplistic arena-style architectural layouts.
- Fill buildings with contextually inappropriate random clutter.
- Flatten the selected mountain terrain indiscriminately.
- Begin mass final asset production before greybox and vertical-slice validation.
- Claim successful testing without executing appropriate tests.
- Mark incomplete requirements as complete.

---

# 33. Usage-efficient autonomous execution

This objective is intentionally large.

Use available context and computation efficiently without sacrificing quality.

Maintain persistent project documentation instead of repeatedly reconstructing the full plan.

Work in coherent production batches.

Reuse validated modular assets.

Reuse existing gameplay systems.

Automate repetitive placement, validation, import and asset-processing tasks where appropriate.

Develop reusable architectural and furnishing tools if they substantially reduce production effort.

Do not use procedural generation as an excuse for poor architectural quality.

Use procedural assistance for repetition and variation while maintaining authored control over important layouts and environmental composition.

Avoid repeatedly requesting approval for minor decisions already covered by this specification.

Only request clarification when:

- Required source data is unavailable.
- A genuine architectural or technical blocker exists.
- A decision would materially contradict established requirements.
- An irreversible major change is necessary.
- A required dependency cannot be resolved.

Continue autonomously through validated milestones where the development environment permits.

---

# 34. Definition of completion

Whiteout is complete when:

- The selected mountain terrain has been successfully integrated.
- The full 1.2 × 1.2 km playable environment exists.
- All required facility sectors are constructed.
- Every enclosed building has a believable accessible interior.
- All accessible rooms are appropriately furnished.
- B1, B2 and B3 are fully constructed and connected.
- The facility feels architecturally and mechanically coherent.
- Weather, snow, ice and temperature meaningfully affect survival.
- Facility operational states function without interactive power management.
- Automated security operates correctly.
- Existing and variant infected function correctly.
- Scavengers and mercenaries populate appropriate regions.
- Credentials and restricted access function.
- Contextual randomized loot functions.
- FIELD OS exploration integrates correctly.
- Standard and conditional extractions function.
- EIDOS remains environmentally present and operational.
- The map has a distinctive, grounded visual identity.
- Audio and environmental storytelling are complete.
- Performance has been profiled and optimized.
- Full raids have been tested.
- Existing Last Haul functionality remains intact.
- All remaining limitations are accurately documented.

The final result must not resemble a technology demonstration, empty greybox or unfinished procedural environment.

It must feel like a real place.

Whiteout should be recognizable as Eidolon's operational headquarters: an enormous research facility built into a hostile mountain environment, abandoned by humanity but sustained by machinery that never stopped working.

The player should feel increasingly isolated as they travel from the frozen exterior into the underground infrastructure.

The deepest computational halls should communicate one central realization:

**Humanity abandoned Borealis. EIDOS did not.**

Begin with the repository audit and analysis of the newly selected geographic elevation data. Establish the master terrain and architectural plan before proceeding through the remaining milestones.
