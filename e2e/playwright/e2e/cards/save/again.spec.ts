import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { fillCardIframe, login, placeOrder, confirm3DSecure } from '../../../support/command'

test.describe('Save the same card again', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')
    await appFactories([
      ['create', 'user'],
      ['create', 'product', { title: 'First Product' }],
    ])
    await login(page)
  })

  test('keeps one Saved Card and moves it to the new Espago Client', async ({ page }) => {
    test.slow()
    await placeOrder(page)
    await page.getByRole('switch', { name: 'Save card information for future payments' }).check()
    await fillCardIframe(page)
    await confirm3DSecure(page)
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    const firstClient = await appEval('Card.sole.espago_client_id')

    await placeOrder(page)
    await page.getByRole('switch', { name: 'Save card information for future payments' }).check()
    await fillCardIframe(page)
    await confirm3DSecure(page)
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })

    expect(await appEval('Card.count')).toBe(1)
    expect(await appEval('Card.sole.espago_client_id')).not.toBe(firstClient)
    expect(await appEval('Payment.where(card: Card.sole).count')).toBe(2)
  })
})
