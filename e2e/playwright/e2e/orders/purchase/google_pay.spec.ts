import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { confirm3DSecure, login, placeOrder, reject3DSecure } from '../../../support/command'

test.describe('Order Purchase with Google Pay', () => {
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
    await page.getByRole('button', { name: 'Buy with Google Pay' }).click()
    await page.getByRole('button', { name: 'Continue' }).click()

    await confirm3DSecure(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('fail', async ({ page }) => {
    await placeOrder(page)
    await page.getByRole('button', { name: 'Buy with Google Pay' }).click()
    await page.getByRole('button', { name: 'Continue' }).click()

    await reject3DSecure(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment rejected!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })
})
