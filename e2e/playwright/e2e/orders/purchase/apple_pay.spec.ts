import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { login, placeOrder } from '../../../support/command'

test.describe('Order Purchase with Apple Pay', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')
    await appFactories([
      ['create', 'user'],
      ['create', 'product', { title: 'First Product' }],
    ])
    await login(page)
  })

  test('success', async ({ page }) => {
    await placeOrder(page)
    await page.getByRole('button', { name: 'Buy with Apple Pay' }).click()
    await page.getByRole('dialog', { name: 'Apple Pay' }).getByRole('button', { name: 'Pay', exact: true }).click()

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })
})
