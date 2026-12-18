# Simulate settlement instead of reading it from Espago

A payment counts as settled one hour after its `executed_at`, which decides whether an order can be cancelled (reversal) or returned (refund). Nothing Espago sends tells us this reliably: its `reversable` flag is documented as true until the charge is settled, but on the sandbox it came back only for direct Apple Pay charges, and was missing from card charges a few minutes old. Settlement is worked out from a timestamp and kept apart from the payment's state, so a later status check can't undo it.

## Considered Options

- **Read `reversable` from Espago.** Dropped because card charges don't carry it.
- **An hourly job that moved payments to a `finalized` state.** We did this, and dropped it: the next status check put the payment back to `executed`, and the timer restarted on every change to the payment.
