import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { confirm3DSecure, login, payWithSavedCard, reject3DSecure } from '../../../support/command'

test.describe('Order Retry with Saved Card', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')

    await appFactories([
      ['create', 'user', 'with_failed_order', 'with_card'],
    ])

    await login(page)
  })

  test('success', async ({ page }) => {
    const orderNumber = await appEval('Order.last.public_id')

    await page.goto(`/orders/${orderNumber}`)
    await page.getByText('Retry Payment').click()

    await payWithSavedCard(page)

    await confirm3DSecure(page)

    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('fail', async ({ page }) => {
    const orderNumber = await appEval('Order.last.public_id')

    await page.goto(`/orders/${orderNumber}`)
    await page.getByText('Retry Payment').click()

    await payWithSavedCard(page)

    await reject3DSecure(page)

    await expect(page.getByText('Payment rejected!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })
})
