# Shopik

Shopik is a demo shop that serves as a reference for integrating the Espago payment gateway. These are the terms it uses for orders and for the money that pays for them.

## Language

### Orders

**Order**:
The contents of a customer's cart at the moment they placed it, with prices frozen. It exists before anyone pays for it, and it stays payable until a **Payment** succeeds.
_Avoid_: Purchase, checkout

**Unpaid**:
Describes an **Order** with no successful **Payment** and none in progress, whether nobody has tried to pay yet or every attempt failed.
_Avoid_: New, rejected, resigned

**Payment in Progress**:
Describes an **Order** with an unfinished **Payment**.
_Avoid_: Pending, awaiting

**Paid**:
Describes an **Order** whose **Payment** succeeded and whose money hasn't been given back.
_Avoid_: Preparing for shipment, delivered

**Cancellation**:
A customer calling off a **Paid** **Order** before its **Payment** is **Settled**. It causes a **Reversal**, and the order ends up Cancelled.
_Avoid_: Reversal (of an order)

**Return**:
A customer sending back a **Paid** **Order** after its **Payment** is **Settled**. It causes a **Refund**, and the order ends up Returned.
_Avoid_: Refund (of an order)

### Payments

**Payment**:
Shopik's attempt to pay for an **Order**. An **Order** can have several, one for each attempt.
_Avoid_: Charge, transaction

**Charge**:
Espago's own record of a **Payment**, identified by an ID that Espago assigns.
_Avoid_: Espago payment

**Unconfirmed**:
Describes a **Payment** whose request to Espago got no answer, so a **Charge** may or may not exist. The **Order** can't be paid again until that is known.
_Avoid_: Uncertain, timeout, error

**Refused**:
Describes a **Payment** for which Espago has no **Charge**, so no money can have been taken and the **Order** can be paid again. A rejected payment is different: there, Espago has a **Charge** that didn't go through.
_Avoid_: Rejected, client error

**Back Request**:
A message Espago sends on its own when a **Charge** changes. Shopik treats it as a signal to ask for the **Charge**'s current state, not as the state itself.
_Avoid_: Webhook, callback

**Discard**:
Ending an unfinished **Charge** at Espago so that nobody can pay it any more. A customer who abandoned a **Payment** has to have its charge discarded before they can start another.
_Avoid_: Resign, cancel

**Settled**:
Describes a **Payment** whose **Charge** Espago has closed for good, so it can't be undone any more and the money can only be given back as a new transfer. Espago decides when this happens.
_Avoid_: Finalized, delivered

**Reversal**:
Undoing a **Payment** that isn't **Settled** yet, always for its full amount.
_Avoid_: Cancellation (of a payment)

**Refund**:
Giving back the money of a **Settled** **Payment**, always in full.
_Avoid_: Return (of a payment)

### Cards

**Espago Client**:
Espago's record of a card that a customer agreed to have stored.
_Avoid_: Customer, user

**Saved Card**:
A customer's view of one **Espago Client**, which they can pay with again. It exists exactly as long as that **Espago Client** does.
_Avoid_: Saved payment method, stored card
