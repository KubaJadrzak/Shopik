# Discard the old charge before starting a new payment

A charge that waits for its customer can still be paid on Espago's page, so an order with an unfinished payment accepts a new one only after Espago confirms that it discarded the old charge. This makes paying twice for one order impossible, so Shopik has no code that detects and refunds double payments.

## Considered Options

- **Mark the payment resigned in Shopik after an hour.** We did this, and dropped it: Espago never heard about it, so the old charge could still be paid after the new one, and the customer had to wait an hour to retry.
- **Allow the new payment and refund a double one.** Takes the customer's money twice, if only for a while.

## Consequences

- Espago discards only charges in state `new`, `dcc_decision` or `tds_redirected`. In any other unfinished state, the order can't be paid again until Espago ends the charge.
- Checking for an unfinished payment and creating the new one happen under a lock on the order. Otherwise two requests at the same moment could both pass the check.
