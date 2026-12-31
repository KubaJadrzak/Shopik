# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Shopik is a Rails 8.1 demo shop. Its real purpose is a complete integration with the Espago payment gateway: Secure Web Page, iFrame, iFrame 3.0, Google Pay, Apple Pay (simulated tokens), saved cards with CIT payments, refunds and reversals. Stack: Ruby 4.0.10, Node 24, SQLite, Redis (for Sidekiq and Action Cable), Hotwire, Phlex, Sorbet.

Espago's API is called through the [`espago_client`](https://rubygems.org/gems/espago_client) gem. Its README documents requests, responses and models; a change Shopik needs from Espago's API usually belongs in the gem.

This is a hobby project that only runs locally and will never be deployed, so there is no production data. Breaking and destructive changes are fine: schema changes that break existing records, dropped columns or tables, renamed states, and changed public IDs or routes. Don't add backwards-compatibility shims, data backfills or deprecation paths.

## Commands

**Setup and running:**
- `bin/setup`: installs gems and JS packages, builds assets, then calls `bin/reset`, which **drops and reseeds the dev database**
- `bin/dev`: Foreman with Rails (port 3000), the esbuild watcher, the Sass watcher and Sidekiq. Redis must be running.
- `bin/reset`: drops, recreates, migrates and seeds the database

**Tests:**
- `bin/test`: full Minitest suite. SimpleCov writes line and branch coverage to `coverage/index.html`. Arguments pass through: `bin/test test/integration/orders_controller_test.rb:15` runs one test, by line number.
- `bin/playwright`: runs Playwright, which boots one test-env server per worker (see Testing). Arguments pass through: `bin/playwright --ui`, or `bin/playwright orders/purchase/iframe` to filter by path. Set the worker count with `E2E_WORKERS=2 bin/playwright`, not `--workers`.

**Code quality.** CI runs three parallel jobs on every push: `typecheck_and_lint` (RuboCop, Sorbet, `tsc`, ESLint), `tests` (Minitest, then Playwright) and `vulnerability_check` (the three scans below).
- `bundle exec rubocop`
- `bundle exec srb tc`
- `bin/types`: regenerates RBIs with Tapioca (annotations, gems, dsl). Run it after adding gems, changing models or associations, or changing a Phlex controller component's `actions`/`targets`/`controller_name`.
- `npx tsc -p tsconfig.json` and `npx eslint .`: TypeScript typecheck and lint
- `bundle exec brakeman`, `bundle exec bundler-audit check --update` and `yarn audit`: security scans. In CI, the `yarn audit` step fails only on high or critical advisories.

## Architecture

[GLOSSARY.md](GLOSSARY.md) defines the domain terms; use them in code and in the UI. The one exception is Customer, which is the `User` model, as Devise names it. [docs/adr/](docs/adr/) explains the decisions behind payment states, retries, settlement, shipping, deleted accounts and what Shopik covers.

### Domain
- There is no `Cart` model. The cart is `User has_and_belongs_to_many :cart_products` (class `Product`) through the `cart_products` join table, which has no model. Adding a product twice stores two rows: the quantity is the number of duplicate rows (`User#cart_quantities`). `CartsController`, `/cart` and `Views::Carts::Show` keep the cart name.
- Clicking Place Order on the cart page (`OrdersController#create`) calls `User#place_order`. It turns the cart into an `Order` with one `OrderItem` per unit, whose `price` is frozen at that moment, and clears the cart, all under a lock on the user, so that two clicks place one order. The payment and order pages show equal items as one line with their count. If the customer leaves without paying, the cart stays empty and the order stays payable.
- `User` has many `Card`s, shown to users as Saved Cards. Each is one Espago client and exists exactly as long as that client: `Processor::Card::Delete` removes the client first, and deleting an account does so for every card (`Users::RegistrationsController#destroy`). A client Espago no longer has counts as deleted.
  - A user has one card per `card_identifier` (a unique index on `cards(user_id, card_identifier)`). Espago gives a card a new client each time it is saved, so saving a saved card again moves its `Card` to the new client, and `DeleteEspagoClientJob` deletes the old one.
  - A card stays valid until the end of its expiry month (`Card#expired?`): expired cards stay in Saved Cards, marked Expired, but the payment page offers only `Card.unexpired` and `Integration::SavedCard` refuses an expired one.
- Deleting an account keeps the orders that were paid for (`Order.paid_for`), with an empty `user_id` and without their Espago History, and deletes the other orders (`User#keep_only_paid_orders`, ADR 0007). `Processor::BackRequest::Receive` ignores the charges of an order without a user, so nothing is logged for it again.
- `Payment` belongs to an `Order` and optionally to a `Card`. The payment page is `/payments/new?order_number=order_…`.
- `Return` belongs to an `Order` and joins the `OrderItem`s it gives back through `return_items` (`ReturnItem`, whose association to its return is `order_return`, since `return` is a keyword). Its `amount` is the sum of their prices, and it is refunded from the order's executed payment on its own. Its `refund_state` starts as `new` and becomes Espago's `executed`, `rejected` or `failed`, or Shopik's own `unconfirmed` (no answer) or `refused` (Espago processed nothing). An item counts as returned once the refund of a return with it succeeded, and can be returned again when each of those refunds failed (`OrderItem#returnable?`).
- `Payment` has many `Request`s and `Response`s (both `EspagoHistoryRecord`s): a read-only log of its traffic with Espago, shown as "Espago History" on the payment page. The payment's own columns stay the source of truth for its current state.
  - A `Request` is one call Shopik sent: an `action` enum with Shopik's own names (`create_charge`, `start_iframe3`, `register_web_page`, `check_charge`, `find_charge`, `discard_charge`, `refund_charge`, `reverse_charge`, `find_refund`), `http_method`, `path` and the JSON `raw_body` as sent, so it holds one-time card tokens, wallet tokens and client IDs. Don't mask them in Shopik: that belongs in `espago_client`, which doesn't do it yet.
  - A `Response` is Espago's answer: `http_status`, `http_error` and `raw_body` as received. `Response#body` parses `raw_body` into an `EspagoClient::Model::Charge`, and `Response#state` is `http_error` or the charge's state. A `Response` without a `Request` is a back request.
- Public IDs are UUIDs with a type prefix (`order_`, `pay_`, `card_`, `ret_`), stored in the `public_id` column, returned by `to_param` and used in routes (`param: :public_id`). Their models inherit from `PublicIdRecord` and supply the prefix. Espago's charge IDs (`payments.espago_charge_id`) also start with `pay_`, but they are a different thing.
- Everything is priced in PLN, the database default of `payments.currency`. `number_to_currency` shows zł and `l` shows a time, both in the format set in `config/locales/en.yml`.

### States
- A payment's `state` is a plain string: the state of its charge at Espago, or one of Shopik's own while there is no charge to report on.
  - Shopik's own states are `new` (Espago uses it too), `unconfirmed` (a direct charge request got no answer) and `refused` (Espago has no charge for the payment).
  - `Payment.outcome_of(state)` sorts a state into `:success`, `:failure` or `:unfinished`, from `SUCCESSFUL_STATES` and `FAILED_STATES`, which builds on the gem's `DECLINED_STATES`. A state Shopik doesn't know counts as unfinished, so it never allows a second payment. Use `successful?`, `failed?`, `unfinished?` and the `unfinished` scope rather than literal state lists.
  - Only an answer that carries a charge changes the state. A failed check, refund or reversal shows up only in the Espago History.
- An order has no state column. `Order#state` works it out from its payments, `orders.cancelled_at` and the clock: `'Unpaid'`, `'Payment in Progress'`, `'Preparing for Shipment'`, `'Shipped'`, `'Delivered'`, `'Partially Returned'`, `'Returned'` or `'Cancelled'`. A paid order ships when Espago settles its payment (`Order#shipped_at` is the payment's `settled_at`, ADR 0006) and is delivered `Order::DELIVERY_TIME`, a day, later. `Order#payable?` says that it still has to be paid, `Order#accepts_payment?` that a new payment can start now. It can be cancelled until it ships, and its items can be returned from delivery until `Order::RETURN_PERIOD`, 14 days, later. A payment whose charge is `refunded` at Espago counts as `executed` (ADR 0002), because the returns record what was given back. Such a charge carries its refund's transaction, so the payment keeps the `transaction_id` it has.
- `payments.settled_at` is when Shopik first saw an executed charge without Espago's `reversable: true`, which means Espago has settled it. It decides between `reversable?` (a cancellation) and `refundable?` (a return), and Espago refuses the other one.

### Payment flow (synchronous, inside the request)
1. `PaymentsController#create` reads its params into a `PaymentForm` and picks the Integration with `Integration.from_param`. Each Integration is a class in `app/services/integration/`: `SecureWebPage`, `Iframe3`, `Iframe`, `GooglePay`, `ApplePay` and `SavedCard`, whose param is the card's `card_…` public ID. `Integration.of(payment)` finds a payment's own from its `integration` enum. A class knows:
   - its `name` and the `label` that the pages show
   - its `payment_method`, stored in the payment's `payment_method` enum: none for `SecureWebPage` and `Iframe3`, where the customer picks it on Espago's page. For those, `UpdatePayment` reads it from Espago's raw answer, because `EspagoClient::Model::Charge` doesn't have it, and only once there is a transaction: until the customer pays, Espago answers `cc`.
   - whether it `saves_cards?`, the only case in which `cof: storing` is kept: Secure Web Page, iFrame and iFrame 3.0
   - whether it is a `direct_charge?`. The direct charges subclass `Integration::DirectCharge` and supply their Espago `channel`: `elavon_cc` for `Iframe` and `SavedCard`, `elavon_google_pay` and `elavon_apple_pay` for the wallets. The other two subclass `Integration::EspagoPage`.
   - its `payment_means(order, form)`, what Espago charges, which Shopik doesn't store on the payment: the one-time Espago card token (`form.card_token`) for `Iframe`, the client ID of the user's card for `SavedCard`, a wallet token for `GooglePay` and `ApplePay`, and nothing for the other two
   - its `saved_card(order, form)`: the card that the customer picked, for `SavedCard` only, which the payment belongs to from the start
   - its `charge_request(payment, payment_means)` and the `action` that names the request in the Espago History
   - the `next_page(payment, charge)` where the customer goes once the charge exists: the redirect URL that Espago answered with, or Shopik's own iframe3 page for `Iframe3`

   `GooglePay` and `ApplePay` get a Base64-encoded encrypted wallet token from the gem's `EspagoClient::Sandbox::GooglePayToken` or `ApplePayToken`, before the payment is created. These call Espago's sandbox payload generator (`start.espago.com/api/{apple,google}_pay_token`), so the tokens work only against Espago's sandbox. Their required `scenario:` is one of the generator's presets. Shopik uses `:elavon_success` for Apple Pay, which executes, and `:elavon_pan_only` for Google Pay, which goes through 3-D Secure. `GooglePayToken` takes `Shopik.espago_env`, because the token must carry the account's `app_id` or Espago rejects the charge. A `WalletTokenError` becomes a payment error. Shopik never sends Espago decrypted wallet data or card numbers.

   The controller then creates a `Payment` in state `new` through `Order#start_payment`, which locks the order and starts nothing unless every earlier payment failed, and passes it with its Payment Means to `Processor::Charge::Create`.
2. `Create` sends the integration's `charge_request`: the gem's `Charge::Create` for direct charges, which sends the Payment Means as `card`, `client`, `google_pay` or `apple_pay` and the payment's `public_id` as `external_id`; `Init` for iFrame 3.0; `RegisterSecureWebPage` for Secure Web Page.
3. `Processor::Charge::RequestSender.new(payment).process(request, action:)` sends it with `#call` and logs it: it saves a `Request` before the call and a `Response` after it, then returns the gem's response with the request's own response type, such as `EspagoClient::Response::Charge` or `Response::Refund`. The request goes out with `Shopik.espago_env`, the `EspagoClient::Env` built in [config/initializers/espago_client.rb](config/initializers/espago_client.rb) from `ESPAGO_BASE_URL` and the `espago:` credentials. The gem never raises for what happens on the wire: the `EspagoClient::Response` is exactly one of `request_succeeded?` (2xx, `body` is an `EspagoClient::Model::Charge`, which may still be rejected), `request_failed?` (4xx, Espago processed nothing, details in `api_errors`) or `request_uncertain?` (timeout, 5xx and so on, named by `http_error`).
4. `Processor::Charge::UpdatePayment` takes a response that carries a charge, locks the payment and writes its state, `settled_at` and Espago fields. It ignores an answer that arrives after a newer one: a payment that succeeded can only become `reversed`, and a reversed one stays that way. When a `cof: storing` payment becomes `executed`, and only then, `Processor::Card::Save` saves its card, or moves the user's card with the same `card_identifier` to the new client. A card that can't be saved never undoes the payment: the error is reported, `DeleteEspagoClientJob` deletes the new client, and the customer is told (`Payment#card_not_saved?`). Without a charge, `Create` makes an unanswered direct charge `unconfirmed` and anything else `refused`. That goes through `Processor::Charge::Base#save_state_without_charge`, which changes nothing when a back request or a job has found the charge in the meantime.
5. `PaymentsController#create` redirects to the integration's `next_page`. Without one, `PaymentsController#finish_payment` checks the payment and redirects to the order's page with a flash message that depends on the payment's state. `/payments/:public_id/finish` does the same: every page of Espago sends the customer back there, and so does the iframe3 page, whether its window reports a result, is closed or can't open.

`Create` and the other services for a payment's charge inherit from `Processor::Charge::Base`, whose `send_request` sends the request through `RequestSender` and hands the response to `UpdatePayment`. The services for a return's refund inherit from `Processor::Refund::Base`. Send every charge request through `RequestSender`, so that it is logged:
- `Reverse` in `app/services/processor/charge/`. It returns nil without calling Espago when the payment has no `espago_charge_id`, and asks for the charge once more unless Espago's answer shows it reversed.
- `Processor::Refund::Create`, behind Return Items (`ReturnsController`, `/orders/:public_id/returns/new`). `Order#start_return` locks the order and creates a `Return` of the chosen items that can still be returned, and the service sends `Charge::Refund` with the return's `amount` and its `public_id` as `external_id`, logged under `refund_charge`. `Processor::Refund::Base#save_refund` writes the answer's `last_refund` onto the return, and an answer without one makes the refund `unconfirmed` or `refused`, unless the job has found it in the meantime.
- `Processor::Cancellation::Create`, behind Cancel Order (`POST /orders/:public_id/cancellation`, `CancellationsController`), which takes an order that `Order#cancellable?` allows. It discards the charges of unfinished payments, then reverses a paid order's payment or cancels an unpaid order with `Order#cancel`. That sets `orders.cancelled_at` under the same lock as `Order#start_payment`, so that an order is never both cancelled and paid for. Before reversing it checks the charge, because Espago may have settled it, which ships the order. It returns `:cancelled`, or why the order isn't: `:shipped`, `:in_progress`, `:rejected` or `:uncertain`.
- `Check`, which asks Espago for the payment's charge. An unfinished direct charge without an `espago_charge_id` is looked up by `external_id`, and is refused when Espago still has no charge for it five minutes after the payment was created. Espago ignores `external_id` for Secure Web Page and iFrame 3.0, so those are refused after the same time without a lookup.
- `Discard`, which ends an unfinished payment's charge. `OrdersController#retry_payment` calls it before the customer can pay again, a cancellation before it cancels an unpaid order, and `Users::RegistrationsController#destroy` before it deletes an account, which stays if a charge can't be discarded. Only then does that action refuse while any order is Preparing for Shipment or Shipped, or has an unfinished refund (`Order#awaiting_delivery_or_refund?`), because discarding can reveal that a payment went through. Espago discards only charges in state `new`, `dcc_decision` or `tds_redirected`.
- `Delete` for clients in `app/services/processor/client/`, which isn't logged and raises `ClientNotDeleted` unless Espago deleted the client or no longer has it. `Processor::Card::Delete` deletes a Saved Card with it, and keeps the card when it raises.

Espago webhooks arrive at `POST /back_request`. `BackRequestsController` checks HTTP Basic auth and builds an `EspagoClient::BackRequest` from `request.raw_post`, answering 400 when the body isn't a charge. It answers 503 when Espago didn't answer Shopik's check, so that Espago sends the back request again, and 200 otherwise. `Processor::BackRequest::Receive` finds the payment by the charge's `description`, logs the body as a `Response` without a `Request` and runs `Check`. It never writes the state from the back request itself, which can arrive late, twice or out of order.

### Jobs
Jobs run on Sidekiq through ActiveJob, and a job started inside a transaction is enqueued only once it commits (`ApplicationJob`). `DeleteEspagoClientJob` deletes a client that a card has moved away from or that no card could be saved for, and Sidekiq retries it until `Processor::Client::Delete` stops raising. `CheckPaymentsAndRefundsJob` every five minutes checks the payments in `Payment.should_be_checked`: the unfinished ones, and the paid ones that Espago hasn't settled yet (sidekiq-scheduler, [config/sidekiq.yml](config/sidekiq.yml)). It also looks up every unfinished refund with `Processor::Refund::Check`, which asks Espago for it by its `external_id` (`Refund::GetByExternalId`, logged as `find_refund`) and marks it refused when Espago still has none five minutes after its return was created.

The order page also has that order's payments from the same scope checked, and the two account pages the signed-in user's unfinished ones. Neither waits for Espago: `Processor::Charge::CheckPayments#process_later` hands the payments to `CheckPaymentsJob`, and the open page refreshes itself when one changes. `CheckPayments` skips payments whose last check Espago answered less than ten seconds ago. Anything that must know the current state calls `Check` directly instead, such as `PaymentsController#finish_payment` when a customer comes back from paying. This is how state stays correct, because Shopik only runs locally, where Espago's back requests cannot reach it.

### Real-time updates
Models call `broadcasts_refreshes`, and child records `touch` their parents so the parent's page refreshes too. Turbo's broadcast jobs run on Sidekiq, and development Action Cable runs on Redis, so a refresh sent from Sidekiq's process reaches browsers connected to Rails. In the test environment jobs use the `:test` adapter, so Playwright's servers enqueue nothing into Redis.

### Frontend: Phlex + phlex-stimulus
There are no ERB views apart from the Devise mailer templates. Actions call `render Views::Orders::Show.new(order:)`. A controller whose pages need a signed-in customer inherits from `AuthenticatedController`, where `current_user` is never nil for Sorbet.
- **Views:** `app/views/**` is the `Views::` namespace. Every view subclasses `Views::Base`, which wraps the page in `Components::Layout`. The Devise pages do so through `Views::Devise::Base`, which takes the user as `resource`. The two account pages, for orders and for Saved Cards, share the sidebar of `Views::Users::Base`.
- **Components:** `app/components/**` is the `Components::` namespace and subclasses `Components::Base`, or `DetailsCard` for a card with a grid of details, `TableCard` for one with a table and `WalletModal` for the payment sheet of a wallet. `Components::Table` draws the head of every table. Autoloading for both namespaces is set up in [config/initializers/phlex.rb](config/initializers/phlex.rb).
- **Stimulus controllers come in pairs.** To add one called `foo`, you need both:
  - A TypeScript controller in `app/javascript/controllers/foo_controller.ts`. It extends `TypedController<Element, { targets }>()`, calls `application.register('foo', ...)` itself, and must be imported in `app/javascript/controllers/index.ts`.
  - A Ruby component in `app/components/foo_controller.rb`. It subclasses `Components::Controller` and declares `self.controller_name = 'foo'`, `actions :bar` and `targets :baz`.

  The Ruby side generates helpers that views use instead of raw `data-` strings: `FooController.bar_action`, `FooController.bar_on('change')`, `FooController.baz_target_anchor` and `FooController.value_key(:name)`. Keep action and target names in sync between the two files, then run `bin/types` so Sorbet knows the generated helpers.
- **Styling:** Bootstrap 5 through Sass in [app/assets/stylesheets/application.bootstrap.scss](app/assets/stylesheets/application.bootstrap.scss). `yarn build` and `yarn build:css` output to `app/assets/builds/`.

### Forms
`PaymentForm` and `ReturnForm` in `app/forms/` are Shale mappers that hold what the payment and return forms send. They inherit from `ApplicationForm`, which sets up building and validation. A controller builds one with `from_hash(params)`, which keeps only the declared attributes, and checks `valid?` before using it. Single IDs in a URL stay plain `params`, and the account forms belong to Devise.

### Errors
Controllers and Integrations raise a domain error, such as `raise PaymentError` or `find_by(…) || raise(OrderError)`, whose class in `app/errors/` holds the message the customer sees unless the call gives another. `ApplicationController` rescues their base class, `ApplicationError`, and redirects to the account page with a flash alert.

## Conventions

- **Sorbet:** every file in `app/` and every test is `# typed: strict`. RuboCop checks this, and forbids `sig` and `T.must`.
  - Write signatures as RBS comments (`--enable-experimental-rbs-comments`): `#: (String) -> void` on the line above a method, and `#: Type` after an assignment to type an ivar. Don't use `sig {}`: mark abstract methods with a `# @abstract` comment and their implementations with `# @override`, above the `#:` signature. An abstract method's body must be a bare super call: `def url = super`.
  - Put `# @requires_ancestor: Kernel` above a module that calls methods of the class it is included in, naming that class or module.
  - To narrow a nilable value, write `x = foo #: as !nil`, not `T.must`.
  - RBIs Tapioca cannot generate are written by hand in `sorbet/rbi/model/`, `sorbet/rbi/controllers/` and `sorbet/rbi/shims/`.
  - [sorbet/tapioca/compilers/phlex_controller.rb](sorbet/tapioca/compilers/phlex_controller.rb) patches the phlex-stimulus Tapioca compiler so it skips abstract components.
- **RuboCop is not Rails Omakase.** [.rubocop.yml](.rubocop.yml) sets `EnabledByDefault: true` and then turns individual cops off. Style it enforces:
  - single quotes
  - trailing commas in multiline literals and arguments
  - table-aligned hash values
  - `-> {}` lambdas
  - classes in `app/` of at most 100 lines: split a bigger one into a namespace with nested classes
- **TypeScript:** strict mode. ESLint style: no semicolons, single quotes, 2-space indent, trailing commas.

## Testing

- **Minitest only.** `test/integration/` holds controller tests, `test/models/` model tests and `test/job/` job tests. There are no system tests. Phlex output is checked with `assert_select`.
- **Factories:** FactoryBot through factory_bot-sorbet. Call `f.user(:create, email: 'a@example.com')` rather than `create(:user)`.
- **Espago HTTP:** WebMock blocks real requests. Wrap calls in `VCR.use_cassette('<test name>')`; the cassette file in `test/cassettes/` is named after the test. Check outgoing request bodies with `assert_requested`; amounts go out as strings with two decimals (`'10.00'`). A WebMock `stub_request` works inside a cassette, for a call it didn't record or for a transport error (`to_raise(Net::ReadTimeout)`). Recording a new cassette needs real Espago sandbox credentials. The Google Pay and Apple Pay cassettes also record the call to Espago's payload generator.
- **Playwright E2E** (`e2e/playwright/e2e/`):
  - Specs drive the app through the cypress-on-rails middleware at `/__e2e__/command`, which exists only in the test environment, for example `app('clean')`, `appFactories([['create', 'user']])` and `appEval('Order.last.public_id')`. The app commands live in `e2e/playwright/app_commands/`.
  - Specs call the real Espago sandbox (no VCR), so they need `.env.test` and valid credentials.
  - They run in parallel: 4 workers by default (`E2E_WORKERS`), 2 retries, `fullyParallel`. Each worker has its own Rails server, started by `webServer` in `e2e/playwright.config.ts`: worker N uses port `3001 + N`, the database `storage/e2e-N.sqlite3` and a matching `APP_HOST_URL`, so Espago redirects back to the right server. `app('clean')` and `User.first` therefore only touch that worker's data, and nothing reaches the Minitest database.
  - Specs import `test` and `expect` from `e2e/playwright/support/test.ts`, not from `@playwright/test`: its fixture points `baseURL` at the worker's server. Port numbers live in `e2e/playwright/support/servers.ts`.
  - Shared steps (`login`, `placeOrder`, `confirm3DSecure` and others) are in `e2e/playwright/support/command.ts`. They are the one place where tests share code: most of them click through Espago's own pages, so a change there needs one fix. A step that only one spec file needs is written out in its tests.

## Configuration

- **Environment** (dotenv, in `.env` and `.env.test`): `APP_HOST_URL`, `ESPAGO_BASE_URL`, and optionally `REDIS_URL`. `ESPAGO_BASE_URL` decides between Espago's sandbox and live for the requests and, through `Shopik.espago_live?`, for the scripts of the iFrame and iFrame 3.0.
- **Rails credentials** (`bin/rails credentials:edit`), keys under `espago:`:
  - `app_id` and `password`: API Basic Auth
  - `login_basic_auth` and `password_basic_auth`: webhook auth
  - `public_key`: Espago public key, rendered into the payment pages (`Shopik.espago_public_key`)
- **CI:** needs the `RAILS_MASTER_KEY` secret, matching `config/master.key`. After re-keying the credentials, update it with `gh secret set RAILS_MASTER_KEY < config/master.key`.
