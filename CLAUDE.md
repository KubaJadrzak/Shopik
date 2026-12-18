# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Shopik is a Rails 8.1 demo shop. Its real purpose is a complete integration with the Espago payment gateway: Secure Web Page, iFrame, iFrame 3.0, Google Pay, Apple Pay (simulated tokens), saved cards with CIT payments, refunds and reversals. Stack: Ruby 4.0.10, Node 24, SQLite, Redis (for Sidekiq), Hotwire, Phlex, Sorbet.

Espago's API is called through the [`espago_client`](https://rubygems.org/gems/espago_client) gem. Its README documents requests, responses and models; a change Shopik needs from Espago's API usually belongs in the gem.

This is a hobby project with no production data. Breaking and destructive changes are fine: schema changes that break existing records, dropped columns or tables, renamed states, and changed public IDs or routes. Don't add backwards-compatibility shims, data backfills or deprecation paths.

## Commands

**Setup and running:**
- `bin/setup`: installs gems and JS packages, builds assets, then calls `bin/reset`, which **drops and reseeds the dev database**
- `bin/dev`: Foreman with Rails (port 3000), the esbuild watcher, the Sass watcher and Sidekiq. Redis must be running.
- `bin/reset`: drops, recreates, migrates and seeds the database

**Tests:**
- `bin/test`: full Minitest suite. SimpleCov writes line and branch coverage to `coverage/index.html`.
- `bin/rails test test/integration/orders_controller_test.rb:14`: one test, by line number
- `bin/playwright`: runs Playwright, which boots one test-env server per worker (see Testing). Arguments pass through: `bin/playwright --ui`, or `bin/playwright orders/purchase/iframe` to filter by path. Set the worker count with `E2E_WORKERS=2 bin/playwright`, not `--workers`.

**Code quality.** CI runs three parallel jobs: `typecheck_and_lint` (RuboCop, Sorbet), `tests` (Minitest, then Playwright) and `vulnerability_check` (the three scans below).
- `bundle exec rubocop`
- `bundle exec srb tc`
- `bin/types`: regenerates RBIs with Tapioca (annotations, gems, dsl). Run it after adding gems, changing models or associations, or changing a Phlex controller component's `actions`/`targets`/`controller_name`.
- `npx tsc -p tsconfig.json` and `npx eslint .`: TypeScript typecheck and lint (not run in CI)
- `bundle exec brakeman`, `bundle exec bundler-audit check --update` and `yarn audit`: security scans. In CI, the `yarn audit` step fails only on high or critical advisories.

## Architecture

### Domain
- There is no `Cart` model. The cart is `User has_and_belongs_to_many :cart_products` (class `Product`) through the `cart_products` join table, which has no model. Adding a product twice stores two rows: the quantity is the number of duplicate rows (`User#cart_quantities`). `CartsController`, `/cart` and `Views::Carts::Show` keep the cart name.
- Clicking Place Order on the cart page (`OrdersController#create`) turns the cart into an `Order` with `OrderItem`s, whose `price` is frozen at that moment, and clears the cart. The payment page then shows these items. If the user abandons payment, the cart stays empty.
- `User` has many `Card`s, shown to users as Saved Cards. These are Espago clients in state `CIT Verified`.
- `Payment` belongs to an `Order` and optionally to a `Card`. The payment page is `/payments/new?order_number=order_…`.
- `Payment` has many `Request`s and `Response`s: a read-only log of its traffic with Espago, shown as "Espago History" on the payment page. The payment's own columns stay the source of truth for its current state.
  - A `Request` is one call Shopik sent: an `action` enum with Shopik's own names (`create_charge`, `start_iframe3`, `register_web_page`, `check_charge`, `refund_charge`, `reverse_charge`), `http_method`, `path` and the JSON `raw_body` as sent.
  - A `Response` is Espago's answer: `http_status`, `http_error` and `raw_body` as received. `Response#body` parses `raw_body` into an `EspagoClient::Model::Charge`, and `Response#state` is `http_error` or the charge's state. A `Response` without a `Request` is a back request.
- Public IDs are UUIDs with a type prefix (`order_`, `pay_`, `card_`), stored in each model's `public_id` column, returned by `to_param` and used in routes (`param: :public_id`). Code dispatches on the prefix:
  - `Processor::BackRequest::Create#find_subject` checks `pay`/`card` in the Espago `description` field.
  - A `payment_method` param that starts with `cli` is an Espago client ID, which means a CIT payment.

### States
States are plain strings, not enums. [config/initializers/statuses.rb](config/initializers/statuses.rb) defines global constants:
- Espago payment states are lowercase (`executed`, `rejected`, `tds_redirected` and so on). They are grouped into `SUCCESS_STATUSES`, `REJECTED_STATUSES`, `PENDING_STATUSES`, `UNCERTAIN_STATUSES` (transport errors) and `AWAITING_STATUSES` (pending + uncertain).
- `ORDER_STATUS_MAP` translates a payment state into the order's human-readable state (`'Preparing for Shipment'`, `'Delivered'`, `'Payment Rejected'` and so on).

Use these constants rather than writing literal state lists. The uncertain state names (`timeout`, `connection_failed`, `server_error` and so on) are the names of `EspagoClient::Response#http_error`, which `Processor::Charge::StateManager` writes as the payment's state. A 4xx answer becomes `client_error`, which is also an `http_error` name.

### Payment flow (synchronous, inside the request)
1. `PaymentsController` (using the `Paymentable` concern) creates a `Payment` in state `new` and calls `Processor::Charge::Create`. The payment stores its Espago channel in the `espago_channel` enum: `elavon_cc` for `iframe` and `cit`, `elavon_google_pay` and `elavon_apple_pay` for the wallets, none for `iframe3` and Secure Web Page, where the customer picks the method on Espago's page.
   - `Paymentable#set_payment_means` picks what Espago charges, which `Create` hands to the `CreateCharge` builder: the one-time Espago card token (`params[:card_token]`) for `iframe`, the `cli_` client ID for `cit`, and the wallet token for `google_pay` and `apple_pay`. It is nil for `iframe3` and Secure Web Page. The payment doesn't store it, but the `Request`'s `raw_body` shows what was charged.
   - For `google_pay` and `apple_pay`, `set_payment_means` first gets a Base64-encoded encrypted wallet token from the gem's `EspagoClient::Sandbox::ApplePayToken` or `GooglePayToken`, before the payment is created. These call Espago's sandbox payload generator (`start.espago.com/api/{apple,google}_pay_token`), so the tokens work only against Espago's sandbox. Their required `scenario:` is one of the generator's presets. Shopik uses `:elavon_success` for Apple Pay, which executes, and `:elavon_pan_only` for Google Pay, which goes through 3-D Secure. `GooglePayToken` takes `Shopik.espago_env`, because the token must carry the account's `app_id` or Espago rejects the charge. A `WalletTokenError` becomes a payment error. Shopik never sends Espago decrypted wallet data or card numbers.
2. `Create` maps `payment_method` to a builder in `Processor::Charge::RequestBuilder`, which builds the `EspagoClient` request of the same name from the payment: `CreateCharge` for `iframe`, `cit`, `google_pay` and `apple_pay`, which sends the payment means as `card`, `client`, `google_pay` or `apple_pay`; `InitCharge` for `iframe3`; `RegisterSecureWebPage` for Secure Web Page. Builders subclass the abstract `RequestBuilder::Base` and implement `#build` and `#action`.
3. `Processor::Charge::RequestSender` sends it with `#call` and logs it: it saves a `Request` before the call and a `Response` after it, then returns the gem's response. Each builder names its `Request` through `#action`. The request goes out with `Shopik.espago_env`, the `EspagoClient::Env` built in [config/initializers/espago_client.rb](config/initializers/espago_client.rb) from `ESPAGO_BASE_URL` and the `espago:` credentials. The gem never raises for what happens on the wire: the `EspagoClient::Response` is exactly one of `request_succeeded?` (2xx, `body` is an `EspagoClient::Model::Charge`, which may still be rejected), `request_failed?` (4xx, Espago processed nothing, details in `api_errors`) or `request_uncertain?` (timeout, 5xx and so on, named by `http_error`).
4. `Processor::Charge::StateManager` takes that response, or a back request, and:
   - writes the payment state and Espago fields,
   - maps the order's state,
   - creates a `Card` after a successful `cof: storing` payment.
5. `Paymentable#handle_response` redirects to Espago's redirect URL, to the iframe3 page, or to the order's page with a flash message.

Other operations use the same Service → `EspagoClient` request → StateManager pattern. Send every charge request through `RequestSender`, so that it is logged:
- `Refund`, `Reverse` and `Check` in `app/services/processor/charge/`. They return nil without calling Espago when the payment has no `espago_payment_id`.
- `Delete` for cards in `app/services/processor/client/`, which isn't logged

Espago webhooks arrive at `POST /back_request`. `BackRequestsController` checks HTTP Basic auth and builds an `EspagoClient::BackRequest` from `request.raw_post`, answering 400 when the body isn't a charge. `Processor::BackRequest::Create` finds the payment by the charge's `description`, logs the body as a `Response` without a `Request` and hands it to `Processor::Charge::StateManager`.

### Jobs
Jobs run on Sidekiq through ActiveJob.
- Only `FinalizePaymentJob` is scheduled (hourly cron, sidekiq-scheduler, [config/sidekiq.yml](config/sidekiq.yml)).
- The status-sync jobs (`UpdatePaymentStatusJob`, `FinalizePaymentJob`, `ResignPaymentJob`, `ResignOrderJob`) also run inline with `perform_now`, in two places:
  - after sign-in (`ApplicationController#after_sign_in_path_for`)
  - on the account page (`UsersController#account`)

  This is how state stays correct locally, where Espago webhooks cannot reach the app.

### Real-time updates
Models call `broadcasts_refreshes`, and child records `touch` their parents so the parent's page refreshes too. [config/initializers/turbo_broadcasts.rb](config/initializers/turbo_broadcasts.rb) runs Turbo's broadcast job on the `:async` adapter because it did not work under Sidekiq.

### Frontend: Phlex + phlex-stimulus
There are no ERB views apart from the Devise mailer templates. Controllers set `layout false` and call `render Views::Orders::Show.new(order:)`.
- **Views:** `app/views/**` is the `Views::` namespace. Every view subclasses `Views::Base`, which wraps the page in `Components::Layout`.
- **Components:** `app/components/**` is the `Components::` namespace and subclasses `Components::Base`. Autoloading for both namespaces is set up in [config/initializers/phlex.rb](config/initializers/phlex.rb).
- **Stimulus controllers come in pairs.** To add one called `foo`, you need both:
  - A TypeScript controller in `app/javascript/controllers/foo_controller.ts`. It extends `TypedController<Element, { targets }>()`, calls `application.register('foo', ...)` itself, and must be imported in `app/javascript/controllers/index.ts`.
  - A Ruby component in `app/components/foo_controller.rb`. It subclasses `Components::Controller` and declares `self.controller_name = 'foo'`, `actions :bar` and `targets :baz`.

  The Ruby side generates helpers that views use instead of raw `data-` strings: `FooController.bar_action`, `FooController.bar_on('change')`, `FooController.baz_target_anchor` and `FooController.value_key(:name)`. Keep action and target names in sync between the two files, then run `bin/types` so Sorbet knows the generated helpers.
- **Styling:** Bootstrap 5 through Sass in [app/assets/stylesheets/application.bootstrap.scss](app/assets/stylesheets/application.bootstrap.scss). `yarn build` and `yarn build:css` output to `app/assets/builds/`.

### Errors
Controllers raise domain errors through helpers from `app/controllers/concerns/errors/`, such as `raise payment_error!` and `raise order_error!`. `ApplicationController` rescues `PaymentError`, `OrderError` and `CardError` and redirects to the account page with a flash alert. `GenericError` redirects to the root page instead.

## Conventions

- **Sorbet:** almost every file in `app/` is `# typed: strict`.
  - Write signatures as RBS comments (`--enable-experimental-rbs-comments`): `#: (String) -> void` on the line above a method, and `#: Type` after an assignment to type an ivar. Don't use `sig {}`: mark abstract methods with a `# @abstract` comment and their implementations with `# @override`, above the `#:` signature. An abstract method's body must be a bare super call: `def url = super`.
  - To narrow a nilable value, write `x = foo #: as !nil`, not `T.must`.
  - RBIs Tapioca cannot generate are written by hand in `sorbet/rbi/model/`, `sorbet/rbi/controllers/` and `sorbet/rbi/shims/`.
  - [sorbet/tapioca/compilers/phlex_controller.rb](sorbet/tapioca/compilers/phlex_controller.rb) patches the phlex-stimulus Tapioca compiler so it skips abstract components.
- **RuboCop is not Rails Omakase.** [.rubocop.yml](.rubocop.yml) sets `EnabledByDefault: true` and then turns individual cops off. Style it enforces:
  - single quotes
  - trailing commas in multiline literals and arguments
  - table-aligned hash values
  - `-> {}` lambdas
- **TypeScript:** strict mode. ESLint style: no semicolons, single quotes, 2-space indent, trailing commas.

## Testing

- **Minitest only.** `test/integration/` holds controller tests and `test/job/` holds job tests. There are no system tests. Phlex output is checked with `assert_select`.
- **Factories:** FactoryBot through factory_bot-sorbet. Call `f.user(:create, email: 'a@example.com')` rather than `create(:user)`.
- **Espago HTTP:** WebMock blocks real requests. Wrap calls in `VCR.use_cassette('<test name>')`; the cassette file in `test/cassettes/` is named after the test. Check outgoing request bodies with `assert_requested`; amounts go out as strings with two decimals (`'10.00'`). A WebMock `stub_request` works inside a cassette, for a call it didn't record or for a transport error (`to_raise(Net::ReadTimeout)`). Recording a new cassette needs real Espago sandbox credentials. The Google Pay and Apple Pay cassettes also record the call to Espago's payload generator.
- **Playwright E2E** (`e2e/playwright/e2e/`):
  - Specs drive the app through the cypress-on-rails middleware at `/__e2e__/command`, for example `app('clean')`, `appFactories([['create', 'user']])` and `appEval('Order.last.public_id')`. The app commands live in `e2e/playwright/app_commands/`.
  - Specs call the real Espago sandbox (no VCR), so they need `.env.test` and valid credentials.
  - They run in parallel: 4 workers by default (`E2E_WORKERS`), 2 retries, `fullyParallel`. Each worker has its own Rails server, started by `webServer` in `e2e/playwright.config.js`: worker N uses port `3001 + N`, the database `storage/e2e-N.sqlite3` and a matching `APP_HOST_URL`, so Espago redirects back to the right server. `app('clean')` and `User.first` therefore only touch that worker's data, and nothing reaches the Minitest database.
  - Specs import `test` and `expect` from `e2e/playwright/support/test.ts`, not from `@playwright/test`: its fixture points `baseURL` at the worker's server. Port numbers live in `e2e/playwright/support/servers.ts`.
  - Shared steps (`login`, `fillCardIframe`, `iframeSuccess` and others) are in `e2e/playwright/support/command.ts`.
  - The directory `e2e/playwright/e2e/orders/retry /` has a trailing space in its name.

## Configuration

- **Environment** (dotenv, in `.env` and `.env.test`): `APP_HOST_URL`, `ESPAGO_BASE_URL`, and optionally `REDIS_URL`.
- **Rails credentials** (`bin/rails credentials:edit`), keys under `espago:`:
  - `app_id` and `password`: API Basic Auth
  - `login_basic_auth` and `password_basic_auth`: webhook auth
  - `public_key`: Espago public key, rendered into the payment pages
- **Public URL:** Espago webhooks and the real Apple Pay button need a public HTTPS address, for example through ngrok.
- **CI:** needs the `RAILS_MASTER_KEY` secret, matching `config/master.key`. After re-keying the credentials, update it with `gh secret set RAILS_MASTER_KEY < config/master.key`.
