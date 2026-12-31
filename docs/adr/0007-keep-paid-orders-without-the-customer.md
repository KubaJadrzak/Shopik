# Deleting an account keeps its paid orders

A shop has to keep its payment records for years, for tax and for card disputes. So deleting an account deletes its Saved Cards and its unpaid orders, but keeps every order that was paid for, with its payments and returns, even if the money was given back later. Those orders no longer belong to anyone: their `user_id` is empty. Their Espago History is deleted, because it holds the cardholder's name.

## Considered Options

- **Delete everything with the account.** We did this, and dropped it: after a deletion, nothing in Shopik showed what had been paid or given back.
