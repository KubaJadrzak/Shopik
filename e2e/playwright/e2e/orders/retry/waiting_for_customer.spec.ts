import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { login, placeOrder, swpSuccess } from '../../../support/command'

test.describe('Order Retry after a payment that waits for its customer', () => {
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
    await page.locator('#pay_btn').click()
    await page.waitForURL(/secure_web_page/)

    const orderNumber = await appEval('Order.last.public_id')
    await page.goto(`/orders/${orderNumber}`)
    await expect(page.getByText('Payment in Progress')).toBeVisible()
    await page.getByRole('button', { name: 'Retry Payment' }).click()

    await swpSuccess(page)

    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
    expect(await appEval('Order.last.payments.map(&:state).sort')).toEqual(['discarded', 'executed'])
  })
})
