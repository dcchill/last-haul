# DeCay implementation report

**Status — playable single-player implementation, incomplete production validation.** The [decision matrix](MATRIX.md) follows all 208 numbered entries actually present in the supplied ledger. The introductory counts of 212 and 213 do not reconcile with the eight round totals. Six additional bullets follow the matrix. The code preserves the existing deCay app ID.

## Getting started

See the [player usability audit](USABILITY.md) for current screenshots, remaining risks and suggested player tests.

1. Finish a personal computer in the bunker. Open deCay on FIELD OS and install the $350 relay. The PC acts as the terminal. The same app is available in the field under radio coverage.
2. In Shop, search by item, category or seller using Enter or Search. Narrow results by category, sale type, minimum grade or maximum price. Sort by price, remaining time or condition. Select a listing to rotate its model, compare, bid or buy. Back to results keeps your place. Select the heart to watch an item at its current price or enter a threshold in the listing. Watchlist also holds saved searches. In Buy orders, enter a search term, quantity, minimum grade and unit limit. An order locks the limit times quantity and costs $10.
3. In the bunker, open Sell, select a stash lot and choose Buy now, Auction or Barter. Auctions run for 5, 10 or 15 real minutes, with 10 selected initially. Sales and barter run for 6, 24 or 72 market hours. Barter accepts up to four comma-separated item IDs and an optional cash amount. Use My listings to cancel or edit an uncommitted offer. Check Deliveries for returns, purchases, garage transport and relay upgrades. Inbox keeps recent receipts.
4. The private relay assignment requires five sales, three delivered packages and level three. Redline sellers, biological materials and experimental goods use the restricted feed. Existing formula and adaptation locks still apply to purchases.
5. At the gunsmith, select one owned weapon and a design. Choose **Quote deCay** to review missing parts, freight, delivery time and your remaining balance. **Back to bench** cancels the quote for free. **Buy** charges the delivered total and schedules automatic assembly. Keep the weapon and required parts available and leave the parcels in **deCay > Deliveries** until assembly finishes.
6. In a raid, use the inventory context menu or Sell. Keep the lot intact. After a commitment, find clear sky and stand still with the tablet closed. The app reports phase and range. Navigation plots the aircraft while connected.

### Bidding

Set the most you want to pay. Place bid shows the amount deCay will hold, including shipping. It bids automatically up to your maximum. If another bidder takes the lead, your hold is released. If you win, you pay the closing price plus shipping and get the difference back. Collect the parcel in Deliveries once it arrives.

Each bid in the last 30 seconds adds 30 seconds. The countdown continues when FIELD OS is closed and while you are away. Before the first bid, you can edit the opening price and keep the deadline or restart the timer. Unsold lots return to Deliveries.

## Evidence

[Shop](usability/browse.jpg) · [Search results](usability/search.jpg) · [Listing](usability/listing.jpg) · [Auction](usability/auction.jpg) · [Leading bid](usability/leading.jpg) · [Filters](usability/filters.jpg) · [Sell](usability/sell.jpg) · [Start auction](usability/sell_auction.jpg)

Woodlands with a forced buyer commitment and accelerated transit, using game geometry, player rig and FIELD OS service. Both views used the same transaction. The external camera shows the third-person body. The map probe disables ordinary population and enables player invulnerability.

[Descent](field_0.jpg) · [Presentation](field_150.jpg) · [First-person winch](field_370.jpg) · [Clamp](field_430.jpg) · [Lift](field_540.jpg) · [Release](field_600.jpg) · [Departure](field_depart.jpg)

The isolated rig probe supplies a clearer view of contact under controlled lighting.

[Approach](approach.jpg) · [Raise](hand_160.jpg) · [First-person grip](hand_355.jpg) · [Catch](hand_415.jpg) · [Retraction](hand_465.jpg) · [Recovery](hand_595.jpg) · [Climb](depart.jpg)

## Architecture and files

| Area | Files and responsibilities |
|---|---|
| Registration and durability | [project.godot](../../project.godot) registers DeCay. [Profile](../../scripts/core/profile.gd) saves an optional version 1 economy, takes market-only raid checkpoints and reconciles abandoned escrow. [ItemStack](../../scripts/inventory/item_stack.gd) serializes market provenance. The [manifest](../../scripts/coop/manifest.gd) accepts the bounded ID as metadata. |
| Economics | [Economy](../../scripts/decay/economy.gd) owns population generation, abstract raids, lots, pressure and history. [Market](../../scripts/decay/market.gd) owns simulation scheduling, transaction checks, matching, escrow, delivery, workbench jobs and flight dispatch. [Trading](../../scripts/core/trading.gd) links local prices and transfers selected sold goods to funded merchants. |
| Interface | [App](../../scripts/decay/app.gd), [storefront](../../scripts/decay/storefront.gd), [listing cards](../../scripts/decay/listing.gd), [pages](../../scripts/field_os/pages.gd), [inventory panel](../../scripts/ui/inventory_panel.gd), [inventory screen](../../scripts/ui/inventory_screen.gd), [map](../../scripts/ui/map_screen.gd) and [FIELD OS reference](../FieldOS/README.md). The injected market provider remains available in the bunker. |
| Workbench | [Order](../../scripts/gunsmith/order.gd) and [panel](../../scripts/gunsmith/panel.gd) extend the existing local gunsmith implementation. Keep that directory with the change. It was already untracked in this checkout. |
| Aircraft and animation | [Courier](../../scripts/decay/courier.gd), [player body](../../scripts/player/player_body.gd) and [player weapons](../../scripts/player/player_weapons.gd). Original runtime MeshKit geometry for a four-motor aircraft, winch, cable, sliding jaws, transport case and fittings. Uses project materials, hard-case construction and latch audio. Synthesized spatial rotor loop. No external asset downloads. |
| Probes | [Economy](../../tests/decay.gd), [flight](../../tests/decay_flight.gd) and [tablet](../../tests/decay_review.gd) each have a matching scene in tests. Captures are in this directory. |

### Population and tuning

The economy starts after relay installation. The seeded simulation retains 240 handles across 12 roles. Each hour a rotating group of 24 is evaluated for attendance, absence, trading and scavenging. Loot uses weighted ItemDB tables chosen for Woodlands, Badlands or Everglades. Risk, equipment, skill and disruptions influence recovery. Survivors lose resources and cash, consume inventory, receive bounded scavenging income and sell actual lots out of their bags. Gunsmiths can fit compatible parts. Mechanics can recover used vehicles. Some sellers disappear temporarily.

Reference value includes the serialized assembly. Grade, rarity, recent purchases, available lots, seller margins and regional class pressure affect quotes. Class targets stay between 0.65 and 1.95, with faster recovery for medicine and ammunition. Product pressure decays each hour. The last 120 six-hour samples supply the displayed index. This is a reference index, not a tape of realized sale prices. The NPC listing ceiling is 320. Item, map, role and event tuning lives in economy.gd.

Market time advances one hour per 300 real seconds. Offline progress uses up to 72 real hours, with full, half and one-sixth rates over successive bands. Up to 198 catch-up steps are scheduled from one absence, one per frame. The ordinary simulation is timer-polled. The clock is local and trusted.

Auctions store absolute deadlines in Unix seconds. The market checks for closures every half second while active and rejects bids at or after the deadline. Simulated buyers consider an auction every 30 seconds, including during catch-up. Older hour-based auctions retain the bid and hold and convert to the earlier of their original deadline and 15 minutes after the last market tick. New parcels use elapsed-minute delivery deadlines. Parcels already in transit keep their scheduled market-hour arrival. Other listing durations, stock request deadlines and vehicle transport use market hours.

Relay levels cost $350, $700 and $1,050. Each opens a region, three base slots and six shipment slots. Sales unlock additional listing slots. Posting costs 2% with a $1 minimum, sales cost 8–6% and air pickup costs $5 plus 22%. The air eligibility limit is 5 kg and 3 × 3 grid cells with no containers. These values, demand matching, delivery costs, price alerts and the probability model are in market.gd. Flight dimensions and timings are in courier.gd.

### Ownership and failure handling

| Phase | Custody and settlement |
|---|---|
| Bunker listing | Remove the exact stash stack into a serialized offer. Uncommitted expiry or cancellation returns it to Deliveries. |
| Auction or order | Debit the maximum commitment. Refund outbid bidders and unfilled orders. Winning bids settle at the clearing price. |
| Delivery | Incoming items are parcels until bunker collection. Release seller proceeds on arrival. Detected misrepresentation or eligible shipment loss refunds the goods value. Freight is retained. |
| Carried listing | One attempt per raid. Keep the live object in its carried grid. Consumption, disappearance or incompatible changes invalidate the offer. |
| Commitment | Debit an eligible buyer and checkpoint escrow. No seller proceeds. Choose an unobstructed external corridor and descend over a clear player position. |
| Handoff | Lower the weapon and target both wrists. Raise the case, deploy the winch and close the jaws. At 4.35 seconds recheck ownership and remove the stack once. Reparent the case to the hook. Restore normal stance by six seconds. |
| Departure | Climb and fly to the external route endpoint. On successful exit transfer the payload to the buyer and release net proceeds once. |
| Interruption | Before latch, refund the buyer and leave any surviving item where it is. After latch, a failed drone can drop the same payload through the raid loose-item service. Raid termination refunds unfinished escrow. Unrecovered cargo is lost with the raid. Reloading an interrupted raid follows Last Haul's existing MIA policy. |

## Verification

Godot 4.7.2 on Windows, Forward+ for captures. Use a disposable profile. The probes select separate saves.

```powershell
godot --headless --path . res://tests/decay.tscn
godot --headless --fixed-fps 60 --path . res://tests/decay_flight.tscn
godot --path . res://tests/decay_review.tscn
$env:DECAY_MAP = "woodlands"
godot --path . res://tests/decay_flight.tscn
Remove-Item Env:DECAY_MAP
$env:LH_SUITES = "profile,inventory,build,field_os,player_body,third_person,trading,ui_overhaul"
godot --headless --path . res://tests/test_runner.tscn
```

| Probe | Result |
|---|---|
| Seed 421, 720 market hours | 220 initial lots, 148 final lots, 6,062 trades. Five-day checkpoints ranged from 126 to 160 active lots. No negative NPC cash. Cash plus auction escrow reconciled after creation and sinks. Save and reload reached hour 721. |
| Performance | About 53 ms to seed and 3.13 seconds for 720 headless steps, about 4.3 ms per step on this machine. Excludes disk writes, UI and rendering. No comparative GPU or frame-time certification. |
| Transactions | Unlock, stale quote, split and bulk purchase, returns, duplicate claim, auction extension and outbid refund, barter escrow, partial order, garage capacity gate and delivery, workbench quote and auto-assembly, MIA, death and extraction refunds passed. |
| Sale model | 546 of 10,000 neutral draws and 627 of 10,000 full-signal draws using four ordinary item types and the seeded buyer pool. These draws exclude time spent disconnected and failed rendezvous. They do not measure a live-raid completion rate. |
| Flight | Isolated rendered and headless transfers passed. Damage before and after latch refunded the buyer. A test double verified the recovery callback received the original object. Full Woodlands route reached the descent corridor at 58.4 simulation seconds, then descended, latched, departed and paid $78 on a $100 sale. |
| Storefront | The rendered bunker tablet showed eight of 64 offers in two rows. Checks covered search with Enter and Search, watchlist, price and ending-time sorting, filters, scroll restoration, bid holds, live countdown, posting, editing and automatic close. One warm rebuild took 37.4 ms, excluding the next draw. |
| Regression | Eight selected suites produced 8,575 checks with zero failures. Godot reported object and resource leaks on exit. The bunker capture also logged shader instance buffer exhaustion and texture cleanup warnings. No shared rendering settings were changed. |

## Outstanding work

- Co-op transactions are gated during pending owner journals. Peer-specific marketplace commands, replicated listings, drone state and shared host simulation are outstanding. Provenance IDs confer no authority.
- Faction standing and ending consequences lack a live integration. Regional events approximate several conflicts and HELIX conditions. The private relay assignment is local. Restricted inventory rules do not model theft provenance.
- Flight checks sample clearance along rays. The 390 m external corridor is relative to the player and does not guarantee a map boundary crossing. Full airspace routing, retry behavior, active combat, ambient flight frequency, sound response and outdoor clearance across other maps remain unverified.
- Fine hand contact, rotor sound, mechanical audio, prop wear and presentation under different lighting still need production review. The test rig uses authored procedural motion without a measured reference capture.
- More testing is needed for long-term progression shortages, repeated economic shocks, malicious clock changes, disk faults, old or malformed records, high-volume trading and UI accessibility. The tests use a fixed economy seed and selected scenarios. No full-project or Steam acceptance run was performed.
