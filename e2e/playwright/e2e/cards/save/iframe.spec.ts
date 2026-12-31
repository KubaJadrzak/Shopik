import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { fillCardIframe, login, placeOrder, confirm3DSecure } from '../../../support/command'

test.describe('Save Card during iFrame payment', () => {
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
    await page.getByRole('switch', { name: 'Save card information for future payments' }).check()

    await fillCardIframe(page)

    await confirm3DSecure(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()

    const espagoClientNumber = await appEval('Card.last.espago_client_id')
    await page.goto('/account')
    await page.getByRole('link', { name: 'Saved Cards' }).click()
    await page.getByRole('link', { name: 'Saved Card Details' }).click()
    await expect(page.getByText(`Espago Client ID: ${espagoClientNumber}`)).toBeVisible()
  })
})
