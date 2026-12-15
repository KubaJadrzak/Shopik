// @ts-check
import path from 'node:path'
import { defineConfig, devices } from '@playwright/test'
import { serverPort, serverURL, workers } from './playwright/support/servers'

/**
 * @see https://playwright.dev/docs/test-configuration
 */
module.exports = defineConfig({
  testDir: './playwright/e2e',
  fullyParallel: true,
  retries: 2,
  workers,
  reporter: 'list',

  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],

  webServer: Array.from({ length: workers }, (_, index) => ({
    command: `bin/rails db:test:prepare && exec bin/rails server -p ${serverPort(index)} -P tmp/pids/e2e-${index}.pid`,
    url: `${serverURL(index)}/up`,
    cwd: path.resolve(__dirname, '..'),
    env: {
      RAILS_ENV: 'test',
      DATABASE_URL: `sqlite3:storage/e2e-${index}.sqlite3`,
      APP_HOST_URL: serverURL(index),
    },
    reuseExistingServer: false,
    timeout: 120_000,
  })),
})
