import { test, expect } from '../../../support/test'
import { app, appFactories, appEval } from '../../../support/on-rails'
import { fillCardIframe, login, iframeFail, iframeSuccess } from '../../../support/command'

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
    await page.goto('/')
    await page.getByText('Add to Cart').first().click()
    await page.getByText('Add to Cart').nth(1).click()
    await page.getByAltText('Cart').click()
    await expect(page.getByText('Your Cart')).toBeVisible()
    await expect(page.getByText('First Product')).toBeVisible()
    await expect(page.getByText('Second Product')).toBeVisible()

    await page.getByText('Place Order').click()

    await expect(page.getByText('Order Summary')).toBeVisible()
    await expect(page.getByRole('cell', { name: 'First Product' })).toBeVisible()
    await expect(page.getByRole('cell', { name: 'Second Product' })).toBeVisible()

    await fillCardIframe(page)

    await iframeSuccess(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })

  test('fail', async ({ page }) => {
    await page.goto('/products')
    await page.getByText('Add to Cart').first().click()
    await page.getByText('Add to Cart').nth(1).click()
    await page.getByAltText('Cart').click()
    await expect(page.getByText('Your Cart')).toBeVisible()
    await expect(page.getByText('First Product')).toBeVisible()
    await expect(page.getByText('Second Product')).toBeVisible()

    await page.getByText('Place Order').click()

    await fillCardIframe(page)

    await iframeFail(page)

    const orderNumber = await appEval('Order.last.public_id')
    await expect(page.getByText('Payment rejected!')).toBeVisible({ timeout: 20_000 })
    await expect(page.getByText(orderNumber)).toBeVisible()
  })
})
