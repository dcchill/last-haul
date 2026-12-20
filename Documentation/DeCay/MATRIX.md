# DeCay decision matrix

The supplied ledger contains 208 numbered rows. Its heading says 213. The brief says 212. Each row below uses its original round and local number. The six trailing bullets are tracked separately.

Implemented means a code path exists. Partial means coverage or evidence is limited. Open means the requested capability is missing. See the [test report](README.md) for evidence and qualifications.

## Round 1 — Identity and foundation (16)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R1.01 | Marketplace identity | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.02 | Origin of DeCay | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.03 | Marketplace ownership | Partial | One local authority models three operators |
| R1.04 | Market participants | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.05 | Player access | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.06 | Access location | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.07 | Relationship with traders | Partial | Trader prices and selected resale stock only |
| R1.08 | Currency | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.09 | Marketplace atmosphere | Partial | FIELD OS styling retained |
| R1.10 | Marketplace coverage | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.11 | Offline simulation | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.12 | Listing authenticity | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.13 | Item restrictions | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R1.14 | Market progression | Partial | Relay contract only |
| R1.15 | Multiplayer future | Open | No peer replication |
| R1.16 | Economic realism | Partial | One seed tested for 30 days |

## Round 2 — Economy and market simulation (41)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R2.01 | Simulation architecture | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.02 | Simulation frequency | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.03 | Simulation population | Partial | Temporary absences only |
| R2.04 | NPC finances | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.05 | NPC inventories | Partial | Stack records for all goods |
| R2.06 | Item creation | Partial | Scavenging and specialist sourcing only |
| R2.07 | Item consumption | Partial | Equipment quality is aggregated |
| R2.08 | Offline simulation | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.09 | Base item valuation | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.10 | Supply tracking | Partial | Condition evaluated per lot, supply pressure counts lots |
| R2.11 | Demand calculation | Partial | No explicit player progression curve |
| R2.12 | Price volatility | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.13 | Item rarity | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.14 | Condition-based pricing | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.15 | Equipment modifications | Partial | Total fitted value, no full build synergy premium |
| R2.16 | Price history | Partial | Index samples every six market hours |
| R2.17 | Price recovery | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.18 | Seasonal and weather demand | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.19 | Seller personalities | Partial | No negotiation dialogue |
| R2.20 | Seller specialization | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.21 | NPC purchasing behavior | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.22 | NPC listing behavior | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.23 | NPC competition | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.24 | NPC wealth progression | Partial | No hard ceiling on profits |
| R2.25 | Seller turnover | Partial | Temporary absence only |
| R2.26 | NPC purchasing from player | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.27 | NPC-to-NPC transactions | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.28 | Regional pricing | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.29 | Regional inventories | Partial | Cross-region trades use a distance penalty |
| R2.30 | Faction economic influence | Partial | No territorial ownership simulation |
| R2.31 | Trader integration | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.32 | World event influence | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.33 | Transportation disruptions | Partial | Delays and price pressure only |
| R2.34 | Regional arbitrage | Partial | Region selection and freight, no outbound transit simulation |
| R2.35 | Inflation control | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.36 | Player market influence | Partial | Item pressure includes purchases, limited scaling |
| R2.37 | Market manipulation | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R2.38 | Exploit prevention | Partial | Selected replay paths tested |
| R2.39 | Essential item accessibility | Partial | Ordinary traders remain available |
| R2.40 | Economic difficulty | Partial | Local coefficient only |
| R2.41 | Economy persistence | Implemented | [economy.gd](../../scripts/decay/economy.gd) |

## Round 3 — Buying, selling, auctions and orders (25)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R3.01 | Listing types | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.02 | Listing sources | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.03 | Listing duration | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.04 | Listing fees | Partial | Fee scales with asking price |
| R3.05 | Transaction fees | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.06 | Price selection | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.07 | Purchase process | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.08 | Buy orders | Partial | Bag matching, single region |
| R3.09 | Auctions | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.10 | Auction sniping | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.11 | Bartering | Partial | Up to four single loose units with optional dollars |
| R3.12 | Partial fulfillment | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.13 | Listing cancellation | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.14 | Listing editing | Partial | Excludes orders and committed auctions |
| R3.15 | Item inspection | Partial | Existing game preview and partial condition readout |
| R3.16 | Modified equipment | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.17 | Containers | Partial | Top-level contents enumerated |
| R3.18 | Listing limits | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.19 | Duplicate listings | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R3.20 | Purchase history | Partial | Last 500 receipts, partial refund detail |
| R3.21 | Watchlists | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R3.22 | Price alerts | Partial | Inbox alerts below a falling target |
| R3.23 | Bulk purchasing | Partial | Standard freight within one region |
| R3.24 | Gunsmith integration | Partial | One owned weapon per queue operation |
| R3.25 | In-raid sales | Partial | Forced commitment in flight test |

## Round 4 — Deliveries and logistics (30)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R4.01 | Standard delivery | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R4.02 | Delivery infrastructure | Partial | PC relay levels act as logistics upgrades |
| R4.03 | Regional shipping | Partial | Region surcharge and disruption delay |
| R4.04 | Delivery options | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R4.05 | Heavy cargo | Partial | Bulky surcharge and ETA only |
| R4.06 | Vehicle purchases | Partial | Garage adapter not exercised in a live bunker |
| R4.07 | Incoming purchases during raids | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R4.08 | In-raid collection aircraft | Implemented | [courier.gd](../../scripts/decay/courier.gd) |
| R4.09 | Drone asset | Partial | Procedural model needs art review |
| R4.10 | Drone navigation | Partial | Ray corridors and vertical fallback |
| R4.11 | Drone arrival | Partial | External approach relative to player |
| R4.12 | Drone rendezvous | Partial | Open column above player required |
| R4.13 | Player tracking | Implemented | [courier.gd](../../scripts/decay/courier.gd) |
| R4.14 | Packaging | Implemented | [courier.gd](../../scripts/decay/courier.gd) |
| R4.15 | Handoff | Partial | Procedural pose, finger contact not certified |
| R4.16 | Cargo attachment | Implemented | [courier.gd](../../scripts/decay/courier.gd) |
| R4.17 | Departure | Partial | 390 m corridor, no boundary proof |
| R4.18 | Drone destruction | Partial | Recovery callback tested in isolation |
| R4.19 | Collection interruption | Partial | Cancels on interruption without retry |
| R4.20 | AI awareness | Partial | Stimuli emitted, pursuit not observed |
| R4.21 | Weather integration | Partial | Wind and selected weather names only |
| R4.22 | Airspace restrictions | Partial | Redline alert only |
| R4.23 | Collection capacity | Partial | Hard limits in eligibility code |
| R4.24 | Multiple collections | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R4.25 | Collection cooldown | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R4.26 | Cargo ownership | Partial | Live transfer verified, interrupted raid uses MIA recovery |
| R4.27 | Insurance | Partial | Fee and loss refund, freight excluded |
| R4.28 | Delivery persistence | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R4.29 | Collection failure | Partial | No exhaustive fault injection |
| R4.30 | Collection notifications | Partial | Messages and range, limited failure detail |

## Round 5 — Reputation, simulated players and black markets (28)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R5.01 | Seller population | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R5.02 | Usernames | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R5.03 | Seller profiles | Partial | Recent feedback and seller search |
| R5.04 | Simulated progression | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R5.05 | Simulated raids | Partial | Regional table subsets |
| R5.06 | Simulated loot | Partial | Shared tables chosen by regional profile |
| R5.07 | Equipment builds | Partial | Gunsmith fits loose compatible parts opportunistically |
| R5.08 | Seller playstyles | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R5.09 | Activity patterns | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R5.10 | Listing diversity | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R5.11 | Seller descriptions | Partial | Small description pool |
| R5.12 | Simulated losses | Implemented | [economy.gd](../../scripts/decay/economy.gd) |
| R5.13 | Seller reputation | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R5.14 | Player reputation | Partial | Player reputation primarily counts sales |
| R5.15 | Reviews | Partial | Short outcome templates |
| R5.16 | Seller reliability | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R5.17 | Fraud | Partial | Automated detection at delivery |
| R5.18 | Buyer protection | Partial | Automatic refunds only |
| R5.19 | Trusted sellers | Partial | Score affects decisions, no verified badge |
| R5.20 | Seller following | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R5.21 | Black market access | Partial | Local contract and reputation |
| R5.22 | Restricted goods | Partial | Biological and experimental classes, no theft provenance |
| R5.23 | Black market identities | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R5.24 | Restricted transaction risks | Partial | Delivery failures and delays |
| R5.25 | Seller communication | Partial | Automated inbox only |
| R5.26 | Population turnover | Partial | Temporary absences only |
| R5.27 | Market presentation | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R5.28 | Co-op integration | Open | No peer sharing |

## Round 6 — Factions, world events and progression (20)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R6.01 | Initial access | Partial | Existing completed PC plus paid relay |
| R6.02 | Infrastructure progression | Partial | Shared relay tier |
| R6.03 | Marketplace quests | Partial | Private relay contract only |
| R6.04 | JCC influence | Partial | Surplus events only |
| R6.05 | Redline influence | Partial | Blockade and seller role |
| R6.06 | Eidolon technology | Partial | Research table events |
| R6.07 | Faction reputation | Open | No faction standing gate |
| R6.08 | Regional conflicts | Partial | Category and logistics shocks |
| R6.09 | Horde activity | Partial | Route delays, no full collection airspace coupling |
| R6.10 | HELIX blooms | Partial | Regional event and quarantine mapping |
| R6.11 | Severe weather | Partial | Cold and storm event rules |
| R6.12 | Market news | Partial | Event labels only |
| R6.13 | Network outages | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R6.14 | Rare seller events | Partial | Special supply periods only |
| R6.15 | Collector economy | Partial | Collector demand profile |
| R6.16 | Quest procurement | Partial | Existing trade locks, no exhaustive quest audit |
| R6.17 | Economic progression | Partial | Local relay contract only |
| R6.18 | Merchant playstyle | Partial | Long-term profitability not playtested |
| R6.19 | Faction endings | Open | No ending integration |
| R6.20 | Market recovery | Partial | Bounded mean reversion |

## Round 7 — FIELD OS interface and quality of life (20)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R7.01 | Interface platform | Partial | PC unlock and FIELD OS app |
| R7.02 | Visual identity | Partial | Inherits terminal styling |
| R7.03 | Navigation | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R7.04 | Categories | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R7.05 | Search | Partial | Names, IDs, finish, seller and class |
| R7.06 | Filters | Partial | Host list rather than compatibility filter |
| R7.07 | Sorting | Partial | Price, quality and time left |
| R7.08 | Item thumbnails | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R7.09 | Item preview | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R7.10 | Equipment compatibility | Partial | Owned hosts only |
| R7.11 | Inventory integration | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R7.12 | Price guidance | Partial | Historical index plus current estimate |
| R7.13 | Listing comparison | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R7.14 | Saved searches | Partial | Text and core filter values |
| R7.15 | Notifications | Partial | Inbox and existing alert service |
| R7.16 | Network indicators | Partial | Online state only |
| R7.17 | Drone tracking | Implemented | [app.gd](../../scripts/decay/app.gd) |
| R7.18 | Transaction confirmation | Partial | Direct buttons quote totals, no universal confirmation |
| R7.19 | Accessibility | Partial | Inherited tablet theme only |
| R7.20 | Handholding | Implemented | [app.gd](../../scripts/decay/app.gd) |

## Round 8 — Technical architecture and persistence (28)

| ID | Decision | Status | Code or limit |
|---|---|---|---|
| R8.01 | Engine integration | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.02 | Economy architecture | Partial | Local authority with co-op guard |
| R8.03 | Performance strategy | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.04 | NPC representation | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.05 | Simulation scheduling | Partial | One catch-up step per frame |
| R8.06 | Data definitions | Partial | ItemDB plus script constants |
| R8.07 | Item identity | Partial | Market IDs for lots and workbench targets, not every nested object |
| R8.08 | Transaction integrity | Partial | Profile checkpoint and selected rollback paths |
| R8.09 | Escrow | Partial | Offers, parcels and pickup records |
| R8.10 | Listing indexing | Partial | Dictionary lookup and bounded scans |
| R8.11 | Market history | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.12 | Randomness | Partial | Economic state seeded, physical rolls separate |
| R8.13 | Save integration | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.14 | Offline progression | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.15 | Crash recovery | Partial | Raid interruption resolves MIA, not resumable flight |
| R8.16 | Drone implementation | Implemented | [courier.gd](../../scripts/decay/courier.gd) |
| R8.17 | Animation integration | Implemented | [courier.gd](../../scripts/decay/courier.gd) |
| R8.18 | AI integration | Partial | Damage and hearing hooks, custom route checks |
| R8.19 | Co-op authority | Partial | Authority gate only |
| R8.20 | Co-op ownership | Open | No per-peer ledger |
| R8.21 | Synchronization | Open | No network replication |
| R8.22 | Exploit protection | Partial | Selected stale quotes and replays tested |
| R8.23 | Debug tools | Partial | Test runner and receipt logs, no live inspector |
| R8.24 | Simulation testing | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.25 | Balancing tools | Partial | Script parameters only |
| R8.26 | Asset creation | Implemented | [market.gd](../../scripts/decay/market.gd) |
| R8.27 | Existing systems | Partial | Targeted regression coverage |
| R8.28 | Validation | Partial | Selected suites and Woodlands probe only |

## Additional requirements

| Topic | Evidence |
|---|---|
| Independent survivors | Seeded hour-by-hour simulation and 240 profiles |
| Physical collection | Woodlands first-person and observer captures |
| Custody, delivery and recovery | Departure, damage, MIA, death and extraction probes. Fault coverage remains partial |
| Ambient aircraft | Rare event director flyover path, unverified in play |
| Provisional targets | Draw test, one timed approach, six-second pose and offline cap. Full raid frequency remains unverified |
| Precedence | Carried lots use the courier exception. Purchases still arrive at the bunker |
