import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { confirm3DSecure, login, payWithSavedCard, placeOrder, reject3DSecure } from '../../../support/command'

test.describe('Order Purchase with Saved Card', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')

    await appFactories([
      ['create', 'user', 'with_card'],
      ['create', 'product', { title: 'First Product' }],
      ['create', 'product', { title: 'Second Product' }],
    ])

    await login(page)
  })

  test('success', async ({ page }) => {
    await placeOrder(page, ['First Product', 'Second Product'])

    await payWithSavedCard(page)

    await confirm3DSecure(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('fail', async ({ page }) => {
    await placeOrder(page, ['First Product', 'Second Product'])

    await payWithSavedCard(page)

    await reject3DSecure(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment rejected!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })
})
