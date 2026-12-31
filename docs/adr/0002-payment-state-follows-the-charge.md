# A payment's state changes only on what Espago says about its charge

A payment's state is the state of its charge at Espago. A failed status check, refund or reversal says nothing about the charge, so it goes into the Espago History and leaves the state alone. A back request is only a signal: Shopik logs it and then asks Espago for the charge's current state, so a late, repeated or out-of-order back request can't write an old state.

The one exception is `refunded`, which Espago sets after any refund, even a partial one. Shopik keeps such a payment `executed`, because the payment did take its money: what was given back belongs to the order's returns and their refunds.

While Espago has no charge to report on, the payment has one of Shopik's own states: `new`, `unconfirmed` (the request got no answer, so there may be a charge) or `refused` (there is no charge).

## Considered Options

- **Store the outcome of the last call as the state.** We did this, and dropped it: a status check that got a 404 turned a paid payment into `client_error`, and the customer could pay again.
- **Copy the state from the back request's body.** Saves a call to Espago, but makes the result depend on the order in which back requests arrive.

## Consequences

- A state Shopik doesn't recognise counts as unfinished, so it never allows a second payment.
- Two checks of one payment can overlap, so the older answer can arrive last. That's why a payment that succeeded ignores everything but a reversal, and a reversed one ignores everything.
- An unconfirmed direct charge is looked up by its `external_id`, which is the payment's `public_id`. Espago ignores `external_id` for Secure Web Page and iFrame 3.0, so an unanswered request there makes the payment `refused` straight away. That is safe, because the customer never received the page address or token they would need to pay.
