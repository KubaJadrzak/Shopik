import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { iframe3Fail, iframe3Success, login, placeOrder } from '../../../support/command'

test.describe('Order Purchase with iFrame 3.0', () => {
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

    await iframe3Success(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('fail', async ({ page }) => {
    await placeOrder(page, ['First Product', 'Second Product'])

    await iframe3Fail(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment rejected!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('script of Espago that does not load', async ({ page }) => {
    await page.route('https://js.espago.com/espagoFrame.js', route => route.abort())
    await placeOrder(page)
    await page.getByText('iFrame 3.0').click()
    await page.locator('#pay_btn').click()

    await expect(page.getByText('You haven\'t finished paying for this order.')).toBeVisible({ timeout: 20_000 })
    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText(orderNumber)).toBeVisible()
  })
})
