import { test, expect } from '../../support/test'
import { app, appFactories, appEval } from '../../support/on-rails'
import { fillCardIframe, login, confirm3DSecure, placeOrder } from '../../support/command'

test.describe('Cancel Order', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')
    await appFactories([
      ['create', 'user'],
      ['create', 'product', { title: 'First Product' }],
    ])
    await login(page)
  })

  test('paid, before it ships', async ({ page }) => {
    await placeOrder(page)
    await fillCardIframe(page)
    await confirm3DSecure(page)
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.locator('.badge', { hasText: 'Preparing for Shipment' })).toBeVisible()

    page.once('dialog', dialog => dialog.accept())
    await page.getByRole('button', { name: 'Cancel Order' }).click()
    await expect(page.getByText('Cancellation successful!', { exact: true })).toBeVisible({ timeout: 20_000 })
    await expect(page.locator('.badge', { hasText: 'Cancelled' })).toBeVisible()
    await expect(page.getByRole('button', { name: 'Cancel Order' })).toHaveCount(0)

    expect(await appEval('Payment.last.state')).toBe('reversed')
  })

  test('unpaid', async ({ page }) => {
    await placeOrder(page)
    await expect(page.getByText('Choose How to Pay')).toBeVisible()
    const orderNumber = await appEval('Order.last.public_id')
    await page.goto(`/orders/${orderNumber}`)

    page.once('dialog', dialog => dialog.accept())
    await page.getByRole('button', { name: 'Cancel Order' }).click()
    await expect(page.getByText('Cancellation successful!', { exact: true })).toBeVisible({ timeout: 20_000 })
    await expect(page.locator('.badge', { hasText: 'Cancelled' })).toBeVisible()
    await expect(page.getByRole('button', { name: 'Cancel Order' })).toHaveCount(0)

    expect(await appEval('Order.last.cancelled_at')).not.toBeNull()
  })
})
