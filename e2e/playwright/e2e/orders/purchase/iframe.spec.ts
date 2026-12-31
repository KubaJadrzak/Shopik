import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { confirm3DSecure, fillCardIframe, login, placeOrder, reject3DSecure } from '../../../support/command'

test.describe('Order Purchase with iFrame', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')
    await appFactories([['create', 'user']])
    await appFactories([
      ['create', 'product', { title: 'First Product' }],
      ['create', 'product', { title: 'Second Product' }],
    ])
    await login(page)
  })

  test('success', async ({ page }) => {
    await placeOrder(page, ['First Product', 'Second Product'])

    await expect(page.getByText('Order Summary')).toBeVisible()
    await expect(page.getByRole('cell', { name: 'First Product' })).toBeVisible()
    await expect(page.getByRole('cell', { name: 'Second Product' })).toBeVisible()

    await fillCardIframe(page)

    await confirm3DSecure(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('fail', async ({ page }) => {
    await placeOrder(page, ['First Product', 'Second Product'])

    await fillCardIframe(page)

    await reject3DSecure(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment rejected!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('Enter opens the card form', async ({ page }) => {
    await placeOrder(page)
    await page.getByRole('radio', { name: 'iFrame (legacy)', exact: true }).check()
    await page.waitForFunction('typeof showEspagoFrame === "function"')
    await page.keyboard.press('Enter')

    await expect(page.locator('#EspagoFrame')).toBeVisible()
  })
})
