import { test, expect } from '../../support/test'
import { app, appFactories, appEval } from '../../support/on-rails'
import { login, createCard } from '../../support/command'

test.describe('Delete Saved Card', () => {
  test.beforeEach(async ({ page }) => {
    await app('clean')
    await appFactories([
      ['create', 'user'],
      ['create', 'product', { title: 'First Product' }],
    ])
    await login(page)
  })

  test('success', async ({ page }) => {
    await createCard(page)

    const espagoClientNumber = await appEval('Card.last.espago_client_id')
    await page.goto('/account')
    await page.getByRole('link', { name: 'Saved Cards' }).click()
    await page.getByRole('link', { name: 'Saved Card Details' }).click()
    await expect(page).toHaveURL(/\/cards\/card_/)
    await expect(page.getByText(`Espago Client ID: ${espagoClientNumber}`)).toBeVisible()

    page.once('dialog', dialog => dialog.accept())
    await page.getByRole('button', { name: 'Delete', exact: true }).click()
    await expect(page.getByText('We have successfully deleted your Saved Card!')).toBeVisible()
  })
})
