# Read settlement from Espago's `reversable` flag

Espago sends `reversable: true` with an executed charge until it settles it, and then leaves the field out. Shopik takes a missing flag as settlement and stores `settled_at`, which ships the order (see 0006). Espago allows a reversal only before settlement and a refund only after it: it answers a refund of an unsettled charge with `charge:not_refundable`. To notice the settlement, Shopik also keeps checking paid payments until they are settled.

## Considered Options

- **Simulate settlement with a one-hour timer.** We did this, and dropped it: Espago settles charges on its own schedule, so Shopik could offer a cancellation or a return that Espago would refuse.

## Consequences

- A BLIK charge never carries the flag, and Espago refuses to reverse it, so a BLIK payment is settled as soon as it's executed.
- Shopik stops checking a payment once it's settled, so it relies on being the only one that gives money back. Shopik never learns of a refund made in Espago's merchant panel.
