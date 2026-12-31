import { test, expect } from '../support/test'
import { app, appFactories } from '../support/on-rails'
import { login } from '../support/command'

test.describe('Live refresh', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')
    await appFactories([
      ['create', 'user'],
      ['create', 'product', { title: 'First Product' }],
    ])
    await login(page)
  })

  test('keeps the message and the content of the page', async ({ page }) => {
    await page.goto('/')
    await page.getByText('Add to Cart').click()
    const message = page.getByText('Product added to cart!')
    await expect(message).toBeVisible()

    await page.evaluate(() => new Promise(resolve => {
      document.addEventListener('turbo:morph', () => resolve(null), { once: true })
      document.body.insertAdjacentHTML('beforeend', '<turbo-stream action="refresh"></turbo-stream>')
    }))

    await expect(message).toBeVisible()
    await expect(message).toBeHidden()
    await expect(page.getByText('First Product')).toBeVisible()
  })
})
