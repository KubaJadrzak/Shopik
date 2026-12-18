# Read settlement from Espago's `reversable` flag

Espago sends `reversable: true` with an executed charge until it settles it, and then leaves the field out. Shopik takes a missing flag as settlement and stores `settled_at`, which decides whether an order can be cancelled (reversal) or returned (refund). Espago accepts only the matching one of the two: it answers a refund of an unsettled charge with `charge:not_refundable`. To notice the settlement, Shopik also keeps checking paid payments until they are settled.

## Considered Options

- **Simulate settlement with a one-hour timer.** We did this, and dropped it: the sandbox settles charges on its own schedule, in well under an hour, so Shopik offered to cancel orders whose charge Espago would no longer reverse.

## Consequences

- Between two checks Shopik can be out of date and offer the wrong one. Espago then refuses it, and the check that follows corrects `settled_at`.
- No end-to-end spec covers returns, because a fresh charge can't be refunded until Espago settles it. Minitest covers them with stubbed answers.
