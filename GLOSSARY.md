# Shopik

Shopik is a demo shop that serves as a reference for integrating the Espago payment gateway. It ships nothing, but pretends to, so that its orders move the way a shop's do. These are the terms it uses for orders and for the money that pays for them.

## Language

### Orders

**Customer**:
A person with an account in Shopik, who places **Orders**, pays for them and can keep **Saved Cards**.
_Avoid_: User, client, buyer

**Order**:
The contents of a **Customer**'s cart at the moment they placed it, with prices frozen. It exists before anyone pays for it, and it stays **Payable** until a **Payment** succeeds or the **Customer** cancels it.
_Avoid_: Purchase, checkout

**Order Item**:
One unit of a product in an **Order**, at the price it had when the **Order** was placed. Two of the same product are two **Order Items**.
_Avoid_: Line item, quantity

**Payable**:
Describes an **Order** that still has to be paid: no **Payment** has succeeded, and nobody cancelled it. With a **Payment in Progress** it's still payable, but it accepts no new **Payment**.
_Avoid_: Retryable

**Unpaid**:
Describes an **Order** with no successful **Payment** and none in progress, whether nobody has tried to pay yet or every attempt failed.
_Avoid_: New, rejected, resigned

**Payment in Progress**:
Describes an **Order** with an unfinished **Payment**.
_Avoid_: Pending, awaiting

**Preparing for Shipment**:
Describes an **Order** whose **Payment** succeeded and which hasn't shipped yet, so it can still be cancelled.
_Avoid_: Paid

**Shipped**:
Describes an **Order** on its way to the **Customer**. It ships when its **Payment** is **Settled**, and from then on it can be neither cancelled nor returned until it's **Delivered**.
_Avoid_: Sent, dispatched

**Delivered**:
Describes an **Order** that reached the **Customer**, a day after it shipped. Its **Order Items** can be returned.
_Avoid_: Completed, finished

**Partially Returned**:
Describes a **Delivered** **Order** whose **Customer** got the money back for some of its **Order Items**.
_Avoid_: Partially refunded

**Returned**:
Describes an **Order** whose **Customer** got the money back for all of its **Order Items**.
_Avoid_: Refunded

**Cancelled**:
Describes an **Order** that its **Customer** called off before it shipped.
_Avoid_: Reversed, discarded

**Cancellation**:
A **Customer** calling off a whole **Order** before it ships, whether they paid for it or not. A successful **Payment** gets a **Reversal**, and an unfinished **Charge** gets a **Discard**.
_Avoid_: Reversal (of an order)

**Return**:
A **Customer** sending back some **Order Items** of a **Delivered** **Order**, which can have several **Returns**. Each causes one **Refund** straight away, and it's the **Refund** that succeeds or fails, not the **Return**.
_Avoid_: Refund (of an order)

### Payments

**Payment**:
Shopik's attempt to pay for an **Order**. An **Order** can have several, one for each attempt.
_Avoid_: Charge, transaction

**Payment Method**:
What the **Customer** pays with: a card, BLIK, Google Pay, Apple Pay or a **Saved Card**. On Espago's pages the **Customer** picks it there, so Shopik learns it from the **Charge**.
_Avoid_: CIT, channel, integration

**Integration**:
Where the **Customer** pays: on Espago's Secure Web Page, in iFrame 3.0, in the older iFrame, or on Shopik's own page with Google Pay, Apple Pay or a **Saved Card**.
_Avoid_: Payment method, channel

**Payment Means**:
What a **Payment** charges: a one-time card token, a wallet token or the **Espago Client** of a **Saved Card**.
_Avoid_: Payment method, card data

**Charge**:
Espago's own record of a **Payment**, identified by an ID that Espago assigns.
_Avoid_: Espago payment

**Direct Charge**:
A **Charge** that Shopik creates from a **Payment Means** it already holds. For the other **Integrations**, the Secure Web Page and iFrame 3.0, the **Customer** pays on Espago's page after the **Charge** exists.
_Avoid_: Server-side charge

**Waiting for Customer**:
Describes an unfinished **Payment** that only the **Customer** can finish. They may still be paying or may have left; if they never finish, Espago ends its **Charge**.
_Avoid_: Abandoned, being processed, resigned

**Unconfirmed**:
Describes a **Payment** or **Refund** whose request to Espago got no answer, so the money may or may not have moved. Until that is known, the **Order** can't be paid again, or its **Order Items** returned again.
_Avoid_: Uncertain, timeout, error

**Refused**:
Describes a **Payment** or **Refund** that Espago has no record of, so no money can have moved and the **Customer** can try again. A rejected one is different: there, Espago has a record, but it didn't go through.
_Avoid_: Rejected, client error

**Back Request**:
A message Espago sends on its own when a **Charge** changes. Shopik treats it as a signal to ask for the **Charge**'s current state, not as the state itself.
_Avoid_: Webhook, callback

**Discard**:
Ending an unfinished **Charge** at Espago so that nobody can pay it any more. A **Payment** that is **Waiting for Customer** has to have its **Charge** discarded before the **Customer** can start another.
_Avoid_: Resign, cancel

**Settled**:
Describes a **Payment** whose **Charge** Espago has closed for good, so it can't be undone any more and the money can only be given back as a new transfer. Espago decides when this happens. A **Payment** made with BLIK is **Settled** as soon as it succeeds.
_Avoid_: Finalized, delivered

**Reversal**:
Undoing a **Payment** that isn't **Settled** yet, always for its full amount.
_Avoid_: Cancellation (of a payment)

**Refund**:
Giving back the money for a **Return**, as a new transfer from a **Settled** **Payment**. A **Payment** can have several, up to its full amount.
_Avoid_: Return (of a payment)

### Cards

**Espago Client**:
Espago's record of a card that a **Customer** agreed to have stored.
_Avoid_: Customer, user

**Saved Card**:
A card that a **Customer** can pay with again, backed by one **Espago Client** and never kept without one. Saving the same card again gives it a new **Espago Client** instead of adding a second **Saved Card**.
_Avoid_: Saved payment method, stored card
