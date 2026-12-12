# Wallet model (test mode)

New transactions use 1 CY = PHP 1. Top-up choices: PHP 100, 200, 500, 1,000. Minimum withdrawal: 100 CY. CY amounts are rounded to two decimal places on the server.

Each new errand has a service fee of 10% of the agreed runner fee, rounded to centavos, with a minimum of 5 CY. The purchase budget is separate PHP funding and does not attract this percentage. Runner earnings are always the full agreed fee. Welcome discounts reduce platform revenue, never runner pay.

## Three balances

- `wallets.available`: spendable CY, including top-ups, released earnings and CY refunds.
- `wallets.withdrawable`: the earned subset of available CY. Top-ups cannot increase this. Spending uses non-earned funds first, then records the earned funds secured against each errand. Cancellation restores only that source, capped by the actual CY refund. Cash-out debits both balances under a wallet lock.
- `welcome_claims.remaining`: promo credits, separate from CY. They apply automatically only against the service fee, maximum 5 per errand. They never fund items, runner pay, or cash-out. Cancelling restores a discount as promo only, with its original expiry.

Balances in the old demo database are preserved exactly; historical transactions retain original peso amounts and existing errands retain their stored service fee. Old funds whose source cannot be established remain spendable and are not automatically labelled withdrawable earnings. Reconcile actual historical funding before a live launch; no real-money migration is implied.

## Welcome campaign

Only accounts registered after this migration are eligible. Award once after email, phone and ID verification. The current verification action is local simulation only. Each account, normalized phone and email can claim once. Rewards expire 30 days after award. The campaign permits 200 awards of 5 credits (1,000 credits maximum). A serial campaign-row lock enforces the cap; unique identity constraints and transactional wallet locks prevent duplicate claims and spending. Existing verified/demo accounts receive no retroactive grant. Expired or used slots do not reopen. No referral reward is enabled.

## Revenue examples

| Runner fee | Service fee | First-use promo | Net platform fee |
| --- | --- | --- | --- |
| 40 CY | 5 CY | 5 credits | 0 CY |
| 100 CY | 10 CY | 5 credits | 5 CY |
| 200 CY | 20 CY | 0 | 20 CY |

These are gross fees before provider fees, refunds, support, taxes and operating costs; profit is not guaranteed.

## Payment status

GCash/card top-ups, peso purchase transfers and GCash withdrawals remain simulated. Processing fees are PHP 0 in test mode, explicitly shown before confirmation. Live merchant collection and payout integrations are not connected. Before enabling them, add verified webhooks and provider reconciliation, reserve/release pending payouts, disclose the actual provider fees and final amounts, integrate trusted identity verification and reconcile historical balances. Never credit funds from a client success screen alone. Local verification simulation must not become a real eligibility proof. Configure `demo=false` outside local testing; simulation commands are guarded by `requireDemo()`.

## Validation

`php api/migrate.php` adds fields/tables idempotently without changing old balances. `php test/business_model_php_test.php` exercises conversion/fee boundaries, one-time verified rewards, phone normalization, campaign cap, expiry, promo cancellation isolation, full runner pay, earned-only withdrawals and minimums in a rolled-back transaction. Existing retry, proof/PIN, receipt and two-session HTTP suites remain in use.
