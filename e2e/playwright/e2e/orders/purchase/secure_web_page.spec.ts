import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { login, placeOrder, swpFail, swpSuccess } from '../../../support/command'

test.describe('Order Purchase with Secure Web Page', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')

    await appFactories([
      ['create', 'user'],
      ['create', 'product', { title: 'First Product' }],
      ['create', 'product', { title: 'Second Product' }],
    ])
    await login(page)
  })

  test('success', async ({ page }) => {
    await placeOrder(page, ['First Product', 'Second Product'])

    await swpSuccess(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('fail', async ({ page }) => {
    await placeOrder(page, ['First Product', 'Second Product'])

    await swpFail(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment rejected!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })
})
