# deCay player usability audit

20 December 2026 · Last Haul · FIELD OS · Single player

**Finding an item is straightforward. Knowing exactly when a click spends money is the biggest remaining problem.** The highest priority is Buy orders. A player looking for details can commit funds just by selecting an item name. Fix that and the shipping buttons before adding more ways to trade.

This was a task walkthrough using Godot 4.7.2, scripted tablet input, disposable profiles and a review of the transaction code. No player sessions were conducted. The examples below use in-game dollars. Each test started with its own profile, so balances differ between examples.

## Keep these behaviors

- [Shop](usability/browse.jpg) shows recognizable item images, quantities, prices and sale types together. Search works with Enter or the Search button. Back to results restored the same scroll position after inspecting a lot.
- The standard [Buy now](usability/listing.jpg) button includes the delivered total. Use that same explicit verb and total for other purchases.
- [Auction](usability/auction.jpg) now shows how much will be held. [Leading](usability/leading.jpg) explains why available cash fell by $360 when the maximum bid was $350. The difference was $10 shipping.

## Remaining problems in priority order

### High · Buy orders spend money on an item-name click

Search for Pressure Bandage in Buy orders. With values entered, the form shows [75, 2 and 50 without labels](usability/order_ready.jpg). Clicking **Pressure Bandage** immediately reduced available cash from $1,450 to $1,340. The [result](usability/order_done.jpg) shows $100 held. The other $10 was the fee, which disappeared from view when the price was entered. No success banner appeared.

**Recommended change.** Let the item name select the product. Keep *Minimum grade (%)*, *Quantity* and *Maximum per item ($)* visible. Show “2 × $50 · $100 held · $10 fee” above **Place order · $110 now**. A player should be able to browse matches and back out without changing the wallet. [Order form](../../scripts/decay/app.gd#L137) · [Debit and validation](../../scripts/decay/market.gd#L415)

### High · Express and Insured look like options and complete a purchase immediately

On the [Sling Bag listing](usability/listing.jpg), clicking **Express** spent $328 and returned to results without a success banner. [Inbox](usability/inbox.jpg) showed a $328 charge beside “Ordered Sling Bag • $309”. The $19 difference was shipping. A player comparing delivery methods could purchase accidentally and then struggle to reconcile the charge.

**Recommended change.** Let players select Standard, Express or Insured, then use one **Buy · $328 delivered** button. Show the item, freight, delivery estimate and insurance coverage before payment. Afterward show “Sling Bag ordered · $328 paid · View Deliveries”. Match that total in both receipt and message. [Buttons](../../scripts/decay/app.gd#L324) · [Settlement](../../scripts/decay/market.gd#L126)

### High · Barter requires internal item IDs

The [Barter form](usability/barter.jpg) expects `med_bandage`. The player knows this item as Pressure Bandage. Typing its display name or adding spaces after a comma can fail validation. The other party must also provide separate loose units.

**Recommended change.** Offer a searchable item picker using inventory names and icons. Show exactly what each side gives, including cash and shipping. Explain how to split a stack when required. A player should be able to request two bandages without knowing any IDs. [Input](../../scripts/decay/app.gd#L224) · [Matching rules](../../scripts/decay/market.gd#L801)

### Medium · Closing Filters changes the results

After purchasing the bag, a $100 maximum returned [eight listings](usability/filtered.jpg). Clicking Filters to reclaim screen space restored [63 listings](usability/unfiltered.jpg). Reopening it returned to eight. The maximum also excludes freight, so the $96 gauze with $9 shipping exceeds a $100 budget.

**Recommended change.** Keep applied limits active until Reset. Show a compact “Item price ≤ $100” control when collapsed. Label whether freight counts. Closing and reopening the controls should preserve the same results with unchanged stock. [Matching](../../scripts/decay/storefront.gd#L151) · [Filter controls](../../scripts/decay/storefront.gd#L269)

### Medium · The app points players to the wrong recovery step

With a completed PC and an installed relay, a forced outage produced [Locked / Bunker PC](usability/home_offline.jpg) on Home. The [offline page](usability/outage.jpg) repeated the build instructions. A player could reasonably conclude the equipment was missing. The [Underground tab](usability/locked.jpg) lists requirements without linking to the relay upgrade. The gunsmith also sends players to “Depot”, while the visible tab says “Deliveries”.

**Recommended change.** Give a single reason and next action for missing equipment, an outage or a weak signal. Link Underground to the upgrade in Deliveries, show current level and use “Deliveries” throughout. [Home](../../scripts/field_os/pages.gd#L150) · [Access checks](../../scripts/decay/market.gd#L22) · [Gunsmith message](../../scripts/decay/market.gd#L691)

### Medium · A player watching the courier can prevent pickup

**Code review.** The tablet displays the approaching aircraft's range. Handoff requires the tablet to be closed. Opening it again before the latch can cancel collection. The arrival notification says to stand still outdoors and omits the tablet requirement. The single attempt is spent at listing time.

**Recommended change.** Show “Keep the item intact. Go outside, close FIELD OS and stand still.” Repeat it during approach, then give a brief cue outside the tablet. Explain that “No bid” ends this raid's attempt. Verify with a first-time player using a forced buyer. [Status strip](../../scripts/decay/app.gd#L158) · [Dispatch](../../scripts/decay/market.gd#L592) · [Handoff](../../scripts/decay/courier.gd#L219)

### Medium · Small text and mouse dependence limit access

At [1024 × 600](usability/small_browse.jpg), four cards fit across but grade, freight and seller information are difficult to read. The [selling controls](usability/small_sell_auction.jpg) fit. Cards, hearts and shared buttons disable keyboard focus. Enter submits search, but keyboard users lack a continuous path through inspection and purchase.

**Recommended change.** Test a larger three-column view, visible keyboard focus, and Back from inspection. Check that the maximum hold and shipping remain legible at the smallest window size. [Cards](../../scripts/decay/listing.gd) · [Shared buttons](../../scripts/field_os/ui.gd#L73)

## Changes verified during this audit

| Task | Earlier behavior | Current behavior |
|---|---|---|
| Judge auction time | [36h left](usability/before_auction.jpg) could mean three hours of real time. | Player and simulated auctions start at 5, 10 or 15 real minutes. Cards and details count down in minutes and seconds. Bids in the final 30 seconds add 30 seconds. |
| Publish at a chosen price | Changing duration in [Sell](usability/before_sell.jpg) replaced a typed $123 with the $420 estimate. | The [auction form](usability/sell_auction.jpg) kept $123 through mode and duration changes and showed the $3 listing fee. The posted lot matched. |
| Edit or collect | All listings used hour-based controls. | [My listings](usability/edit_auction.jpg) can keep or restart the timer before the first bid. An unsold test lot returned to Deliveries exactly once. Fixed-price sales and barter kept their hour options. |

## Verification and limits

[Reproduction commands](README.md#verification) · [Economy probe](../../tests/decay.gd) · [Tablet probe](../../tests/decay_review.gd) · [Flight probe](../../tests/decay_flight.gd)

- Tested the rendered bunker tablet at 1280 × 720 and 1024 × 600 with Forward+ on an RTX 4090. The timer advanced during input. The close test shortened an active deadline to one second. The headless tests advanced timestamps for longer waits, late bids, refunds, legacy saves and offline settlement.
- 648 scripts compiled. Eight selected suites ran 8,575 checks with zero failures. The isolated courier transfer and interruption checks passed. No new field playthrough, co-op, controller, screen-reader or participant testing was conducted.
- One warm Shop rebuild measured 37.3 ms before and 37.4 ms after, excluding the next draw. The revised full bunker frame reported 7,149 draw calls and 761,575 primitives. There is no matched baseline for those counters or GPU frame-time comparison. Both rendered runs logged shader instance buffer errors and texture cleanup warnings. The selected suites also reported resources still in use at exit.
- Seed 421 finished 720 simulated hours with 148 active lots and 6,062 trades, compared with 201 lots and 5,861 trades before. Cash and escrow reconciled. Check stock availability across multiple seeds before drawing a balance conclusion.
