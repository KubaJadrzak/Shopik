# An order ships when Espago settles its payment

Shopik ships nothing, but pretends to, so that its orders move the way a shop's do: Preparing for Shipment, Shipped, then Delivered. An order ships when Shopik sees that Espago settled its payment, and it's delivered a day later. Before it ships, the customer can cancel the whole order, which reverses the payment. Once it's delivered, they can return items, which refunds them. Espago allows a reversal only before settlement and a refund only after it, so tying shipping to settlement keeps Shopik from offering anything Espago would refuse. The stages are worked out from `settled_at` and the clock, not stored.

## Considered Options

- **One Cancel Order action that reverses or refunds, whichever Espago accepts.** Simpler, but a shop's customers cancel what hasn't shipped and return what has, and Shopik should look like a shop.
- **Ship on Shopik's own timer.** If the timer ran out after Espago settled, Shopik would offer a cancellation that Espago refuses. If it ran out first, Shopik would stop offering one that Espago still accepts.

## Consequences

- Espago settles once a night in production and every hour in the sandbox, so an order paid during the day ships that night.
- Once Shopik offers BLIK (see 0005), an order paid with it will ship at once, because a BLIK payment is settled from the start (see 0004). Its customer will never be able to cancel it, but can return items once it's delivered.
- Shopik can notice a settlement late, so before a cancellation it asks Espago for the charge. If the charge is settled, the order has shipped and can't be cancelled.
- Between shipping and delivery, the customer can neither cancel nor return.
- A return doesn't pretend to travel: Shopik refunds it as soon as the customer asks. The refund is the part worth showing, and seeing one already takes a day. When to refund is each shop's own policy.
- A return needs a delivered order, so it can come at the earliest about a day after payment. No end-to-end spec covers returns: Minitest covers them with edited cassettes.
