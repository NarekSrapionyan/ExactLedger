# ExactLedger web: user guide

This guide explains how to use the ExactLedger web app for each role. The app shows the
marketplace ledger: settlements of captured trades, escrow holds, daily clearing batches with
payout instructions, financial reports and the audit history.

The same content is in the app under **Help**. It shows the guide for your role first.

## Before you start

- **Sign in** with the username and password you were given. A session lasts 30 minutes and
  cannot be extended. When it ends, the app returns you to the sign-in page and you sign in again.
  **Your account** shows how much time is left.
- **Money is calculated by the server.** Every amount is the exact value the backend posted, in
  minor units: cents for USD, whole yen for JPY, fils for KWD (3 decimals). The browser never
  adds, rounds or converts amounts.
- **Times are UTC.** Dates and times are shown in UTC, with a relative time such as "3 days ago"
  where it helps.
- **What you see depends on your role.** The sidebar shows only the pages your role may open. The
  server also checks every request. **Your account** lists what your role can and cannot do.
- **Refresh.** The refresh button at the top right of data pages shows when the page was last loaded
  (for example "21:18 UTC"). Choose it to reload.
- **Copy IDs.** Identifiers have a copy button next to them. Paste an ID into **Open settlement by
  ID** (Settlements) or **Open hold by ID** (Escrow) to go straight to that record.
- **Dark mode** is the moon button next to your name at the bottom of the sidebar (on a phone, at the
  top right) and in **Your account**. It is saved on this device.
- On a phone, the sidebar becomes a tab bar at the bottom. Less frequent pages are under **More**.

## Finance operator

Your home page is the **Overview**. Use the currency switch (USD, JPY, KWD) to pick a ledger. The
cards show backend totals: confirmed payouts, the amount reserved for payout, and whether the trial
balance is balanced. **Requires attention** lists the currency's clearing batches that are not confirmed
yet and how many of its escrow holds are due. The number next to **Escrow** in the sidebar counts
all due holds.

### Release escrow holds

1. Open **Escrow**. It opens on the **Due** tab: holds whose hold period has ended, oldest first.
   The other tabs show every hold, the held ones (due holds included), the released and the
   refunded ones, each with its count.
2. Release one hold with **Release** on its row, or open the hold (click its amount) and use
   **Release hold**. **Release due holds** releases every due hold at once.
3. A release is always in full. It moves the amount from the payee's escrow account to their
   payable account, so it can be paid in the next clearing batch.

The hold page shows the hold's lifecycle: held when the settlement posted, when the hold period
ends, and when it was released.

By default the backend also releases due holds automatically, every minute. Releasing by hand is
for deployments where that schedule is switched off, or when you don't want to wait.

### Run the daily clearing

1. By default the backend prepares each currency's batch every day at 00:05 UTC, after releasing
   due escrow holds. To prepare one yourself, open **Clearing & payouts** and choose **Prepare
   batch**, then pick the business date and the currency. The batch takes every posting not yet in
   a batch and reserves each eligible participant's available payable as a payout instruction.
2. Open the batch and choose **Export CSV**. The file is created once. Later
   downloads return the same file with the same SHA-256 checksum. Exporting does not mark anything
   as paid.
3. When the (simulated) bank statement arrives, choose **Confirm bank payment** and confirm.
   The payouts post, and the reservations become paid.

A currency's next batch can be prepared only after the previous one is confirmed. ExactLedger
never moves real money: confirmation is simulated.

From a batch, **Batch summary report** and **Journal lines of this batch** open the matching
reports, already filtered.

### Reports

Open **Reports** and pick a tab:

| Report | Shows |
|---|---|
| Trial balance | Total debits and credits per currency, for all time or a period. They are always equal. |
| Account balances | Current balance, reserved and available amount per account. Click an account to open it. |
| Account register | Each account's opening balance, debits, credits and closing balance for a period. |
| Journal register | Every journal line with its immutable reference. |
| Payee statements | One payee's allocations, refunds, escrow movements, reservations and payouts. Needs the payee's party ID. |
| Payout instructions | Instructions in clearing batches and their paid amounts. |
| Batch summary | Totals per clearing batch. |

Set the filters (currency, dates, party, batch), then use **Export CSV**. An export is stored
unchanged, so downloading it again returns exactly the same file.

A **ledger account** page shows the account's finalized debits and credits, its balance, what is
reserved for a payout batch and what is available for the next payout.

### Settlements and audit

**Settlements** lists every posted trade. Open one to see its distribution breakdown, escrow
holds, the configuration versions it used, and its journal and verification. **Full trace** shows
every calculation step. **Audit history** lists every recorded change, newest first.

## Auditor

You have read-only access to everything a finance operator sees, plus **Administration**
(participants, fee profiles, regional rules). You cannot release, prepare, export, confirm or edit.

To verify a settlement:

1. Open it from **Settlements**.
2. In **Journal reference & verification**, check that the result hash is **Verified**. The server
   replays the settlement from its stored input and configuration snapshot, and gets the same hash.
3. Open **Full trace** to check each step's base, rate, exact fraction and rounding mode.
4. Under **Applied configuration versions**, open the fee profile or regional rule version that
   was used.

In **Audit history**, each event shows who did it (actor), what it changed (target, linked where a
page exists) and its correlation ID. Share the correlation ID with support to trace one request.

## Configuration administrator

Your home page lists shortcuts and the **Drafts awaiting publication**.

### Register a participant

1. Open **Administration** → **Participants** and choose **Register participant**.
2. Enter the legal name and payout eligibility. The backend creates a payable and an escrow
   account in every currency.
3. Copy the **Party ID** and give it to the integrator, who sends it with trades.

A participant's page shows their status, accounts and links to their statement, account balances
and payout instructions. Registering a participant does not create a sign-in.

### Fee profiles and regional rules

A **fee profile** holds the commission, processor fee (percentage, fixed fee, floor and cap),
rounding and escrow terms for one client, corporate code and currency. A **regional rule** holds
the percentage deductions for trades in one region.

1. Choose **New fee profile** (or **New regional rule**) and fill in the terms and effective dates.
2. Add **worked examples**: a gross amount and the results you expect. They are checks, not inputs.
3. **Save draft**, then **Validate**. The backend computes each example and shows whether it
   matches.
4. **Publish**. A published version never changes. To change terms, open the version and choose
   **New version**.

Trades use the version that was effective when they occurred. **Version history** on a version's
page lists every version with the same stable ID.

Add new region codes and deduction types under **Regions & deduction types**.

## Integrator

Your home page links to **New settlement** and lists your client's recent settlements.

### Submit a trade

1. Choose **New settlement**.
2. Enter the **Trade ID**: your order number, or **generate one**. A trade ID can be settled only
   once per client.
3. Enter when the customer paid (**Use now** fills in the current time), the currency and the
   gross amount with the currency's exact decimals and no thousands separators.
4. Enter the corporate code, region code (`DEMO-NONE` when no regional deduction applies) and the
   **stable profile ID** your administrator gave you.
5. Add the beneficiaries. Each has a line ID, a party ID and a share: **Remainder (seller)**,
   **Weighted pool share** or **Affiliate (% of gross)**.
6. Choose **Submit settlement**. The backend calculates the fees, deductions, escrow and payables
   and opens the settlement.

The form remembers the fee profile, region and currency of your last trade, and shows **Prefilled
from your last trade** when it uses them.

### Refund a trade

Open the settlement and choose **Request full refund**. Enter a reason (required, shown to
auditors) and confirm. A refund is always for the full gross. It is possible only while the
settlement is not in a clearing batch and none of its escrow holds has been released; otherwise the
dialog explains why it is blocked.

## Payee (seller or affiliate)

Your **Overview** shows, per currency, what is available for payout, what is held in escrow and
what is reserved in an exported clearing batch, with your latest allocation.

- **Settlements** lists the trades you received a share of. A settlement shows only your own
  lines: your allocation, the escrow hold and the payable amount. Platform and other payees'
  shares are hidden.
- **Escrow** lists your holds and when each one is released.
- **Statements** shows your statement for a period, which you can export as CSV.

## Scheduler

The scheduler is the identity of the automatic jobs. By default the backend releases due escrow
holds every minute and prepares the daily clearing batch at 00:05 UTC, recording these as the
scheduler in the audit history. When the automatic schedule is switched off, sign in as `scheduler` to
prepare and export batches, and to release due holds with **Release due escrow** on **Clearing &
payouts**. The scheduler cannot open the Escrow page or the reports.

## Glossary

| Term | Meaning |
|---|---|
| Settlement | The posted result of one trade: its gross amount split into balanced journal lines. It never changes; a refund adds a reversal. |
| Allocation | One line of a settlement: an amount for a beneficiary or a platform account. |
| Escrow hold | Part of a payee's share kept back for the profile's hold days, then released in full to their payable account. |
| Payable | Money owed to a participant and available for the next payout batch. |
| Clearing batch | The daily cut for one currency: unbatched postings plus payout instructions for available payables. |
| Payout instruction | One payment to one participant in a batch, reserved until the bank statement confirms it. |
| Trial balance | Total debits and credits per currency. They are always equal. |
| Replay | Re-running a settlement from its stored input and configuration. The same result hash proves the calculation. |
| Half-even rounding | Rounds a half to the nearest even digit (0.125 → 0.12, 0.135 → 0.14), so rounding does not drift in one direction. |
| Idempotency key | A unique key sent with a trade, refund or export. Repeating the request with the same key returns the original result instead of posting twice. |

## When something goes wrong

- **An error message with a correlation ID.** Copy the ID and give it to support. It identifies
  your request in the server logs and the audit history.
- **"This page is not available for your role".** Your role cannot open that page. **Your
  account** lists your permissions.
- **Signed out unexpectedly.** The 30-minute session ended. Sign in again; nothing was lost,
  because every change is saved by the server when you submit it.
- **A refund or release is blocked.** The dialog explains the rule that blocks it, for example a
  settlement already in a clearing batch.
