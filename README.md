# Shopik

Shopik is a demo shop whose real purpose is a complete and secure integration with the [Espago](https://start.espago.com/pl/docs) payment gateway. You browse products, add them to a cart, place an order and pay for it through Espago's sandbox.

<img width="456" alt="Payment page with the order summary, the payment method choice, Google Pay and Apple Pay buttons, and a switch to save the card" src="docs/payment-page.png" />

## Features

- Payments through:
  - Secure Web Page (Espago's hosted payment page),
  - iFrame (Espago's card form embedded in the page),
  - iFrame 3.0,
  - Google Pay and Apple Pay, both simulated (see below).
- Saving a card while paying, paying with it later (CIT payments), and deleting saved cards.
- Cancelling an order (payment reversal) and returning it (refund).
- Retrying a payment that was rejected or abandoned.
- Payment status updates from Espago webhooks (back requests), with jobs that catch up when webhooks can't reach the app.
- Live page updates through Turbo 8 `broadcasts_refreshes`.

### Google Pay and Apple Pay are simulated

Real Google Pay and Apple Pay need merchant registration, and Apple Pay also needs a verified domain (in other words, a blood oath), even in a sandbox. So the buttons and payment sheets on the payment page are look-alikes. When you confirm, the server stands in for the wallet: it asks Espago's sandbox payload generator to encrypt a test card into a real wallet token, Base64-encodes it, stores it on the payment and charges it, as a merchant without PCI DSS certification would. Shopik never sends Espago card data.

### Reversal, refund and settlement

While a payment is `executed`, the order can be cancelled, which reverses the payment. Once the payment is `finalized`, the order can only be returned, which refunds it. Shopik simulates settlement: `FinalizePaymentJob` runs every hour and marks payments that have been `executed` for more than an hour as `finalized`.

## Built with

- Ruby 3.4 and Rails 8.1, with SQLite
- [Phlex](https://www.phlex.fun) views and components instead of ERB, with [phlex-stimulus](https://github.com/espago/phlex-stimulus) pairing each Stimulus controller with a typed Ruby component
- Hotwire (Turbo 8 and Stimulus), with the Stimulus controllers written in TypeScript and bundled by esbuild
- Bootstrap 5 through Sass
- [espago_client](https://github.com/KubaJadrzak/espago_client), a typed Espago API client built on Shale and Faraday. I wrote it, which makes it very important :P
- Devise for user accounts
- Sidekiq and sidekiq-scheduler, on Redis
- Sorbet with Tapioca, with signatures written as RBS comments
- Minitest with VCR cassettes, and Playwright end-to-end tests against the real Espago sandbox
- GitHub Actions running RuboCop and Sorbet, Minitest with SimpleCov coverage, Playwright, and vulnerability scans

## Requirements

- Espago sandbox credentials: Shopik can't take payments without them.
- Ruby 4.0.10 (see `.ruby-version`)
- Node.js 24 (see `.node-version`) and Yarn 1.x
- Redis
- SQLite 3
- [foreman](https://github.com/ddollar/foreman) (`gem install foreman`), which `bin/dev` uses

## Setup

1. Clone the repository:

   ```
   git clone https://github.com/KubaJadrzak/Shopik.git
   cd Shopik
   ```

2. Create `.env` and `.env.test` in the project root. Rails won't boot without them.

   `.env`:

   ```
   APP_HOST_URL=http://localhost:3000
   ESPAGO_BASE_URL=https://sandbox.espago.com
   ```

   `.env.test`:

   ```
   APP_HOST_URL=http://localhost:3001
   ESPAGO_BASE_URL=https://sandbox.espago.com
   ```

   `APP_HOST_URL` is where Espago sends the browser back after a payment. You can also set `REDIS_URL`, which defaults to `redis://localhost:6379/0`.

3. Add your Espago credentials. The committed `config/credentials.yml.enc` is encrypted with my key, so delete it and create your own:

   ```
   rm config/credentials.yml.enc
   bin/rails credentials:edit
   ```

   with these keys:

   ```
   espago:
     app_id: your_espago_app_id
     password: your_espago_api_password
     login_basic_auth: your_back_request_login
     password_basic_auth: your_back_request_password
     public_key: your_espago_public_key
   ```

   `app_id` and `password` authenticate API requests. `login_basic_auth` and `password_basic_auth` are the login and password Espago sends with webhooks. `public_key` loads Espago's card forms.

4. Install gems and JavaScript packages, build the assets and create the database:

   ```
   bin/setup
   ```

   `bin/setup` calls `bin/reset`, which drops the development database and seeds it again. Run `bin/reset` on its own whenever you want the demo data back.

## Running

```
bin/dev
```

This starts Rails on http://localhost:3000, the esbuild and Sass watchers, and Sidekiq. Redis must already be running. To start everything except Rails, for example to run the server under a debugger, use `NO_RAILS=true bin/dev`.

The seeds create 12 products and three users, `user1@example.com`, `user2@example.com` and `user3@example.com`, all with the password `password`. The **Sign in as Example User** button on the sign-in page signs you in as `user1@example.com`.

## Webhooks and a public URL

Espago reports payment status changes by sending back requests (webhooks) to `POST /back_request`, authenticated with `login_basic_auth` and `password_basic_auth`. Espago can only reach a public HTTPS address. To receive webhooks locally, expose the app through a tunnel such as ngrok, then:

- set the back request URL in the Espago panel to `https://<your-tunnel-host>/back_request`, with the same login and password as in your credentials,
- set `APP_HOST_URL` in `.env` to the tunnel's URL,
- add the tunnel's host to `config.hosts` in `config/environments/development.rb`.

You don't need a tunnel to try the app. Without webhooks, Shopik asks Espago for the state of unfinished payments each time you sign in and each time you open the account page.

## Tests

### Minitest

```
bin/test
```

Controller (integration) and job tests. Espago responses are replayed from VCR cassettes in `test/cassettes/`, and WebMock blocks any other HTTP request. Recording a new cassette needs real Espago sandbox credentials. SimpleCov writes a line and branch coverage report to `coverage/index.html`.

### Playwright

```
npx playwright install chromium   # once, to download the browser
bin/playwright
```

The end-to-end specs pay through the real Espago sandbox, so they need `.env.test` and valid credentials. They run on 4 parallel workers. Each worker starts its own test server, on ports 3001 to 3004, with its own SQLite database. Variants:

- `bin/playwright --ui` opens Playwright's UI mode.
- `bin/playwright orders/purchase/iframe` runs only the specs whose path matches.
- `E2E_WORKERS=2 bin/playwright` changes the number of workers.

### Linting and type checks

| Command | What it does |
| --- | --- |
| `bundle exec rubocop` | Lints Ruby |
| `bundle exec srb tc` | Type-checks Ruby with Sorbet |
| `bin/types` | Regenerates RBI files with Tapioca, after you add gems or change models |
| `npx tsc -p tsconfig.json` | Type-checks TypeScript |
| `npx eslint .` | Lints TypeScript |
| `bundle exec brakeman` | Scans the code for security issues |
| `bundle exec bundler-audit check --update` | Checks gems for known vulnerabilities |
| `yarn audit` | Checks JS packages for known vulnerabilities |

CI (GitHub Actions) runs three jobs in parallel on every push and pull request:

- `typecheck_and_lint`: RuboCop and Sorbet
- `tests`: Minitest, then Playwright. The job summary shows the coverage, and the full report is uploaded as the `coverage` artifact.
- `vulnerability_check`: Brakeman, bundler-audit and `yarn audit`, which fails only on high or critical advisories

It needs a `RAILS_MASTER_KEY` secret, matching `config/master.key`, to decrypt the credentials.
