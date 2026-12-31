import { FrameLocator, Page, expect } from '@playwright/test'
import { appEval } from './on-rails'

export async function login(page: Page) {
  const email = await appEval('User.first.email')
  const response = await page.request.post('/users/sign_in', { form: { 'user[email]': email, 'user[password]': 'example123' } })
  await expect(response).toBeOK()
}

export async function placeOrder(page: Page, products = ['First Product']) {
  await page.goto('/')
  for (const product of products) {
    await page.locator('.product-card', { hasText: product }).getByText('Add to Cart').click()
    await expect(page.getByText('Product added to cart!')).toBeVisible()
  }
  await page.getByAltText('Cart').click()
  await expect(page.getByText('Your Cart')).toBeVisible()
  for (const product of products) {
    await expect(page.getByText(product)).toBeVisible()
  }
  await page.getByText('Place Order').click()
}

export async function payWithSavedCard(page: Page) {
  await page.getByRole('radio', { name: /^\*{4} \*{4} \*{4} \d{4}/ }).check()
  await page.locator('#pay_btn').click()
}

export async function fillCardIframe(page: Page) {
  await page.getByRole('radio', { name: 'iFrame (legacy)', exact: true }).check()
  await page.waitForFunction('typeof showEspagoFrame === "function"')
  await page.locator('#pay_btn').click()
  const iframe = page.frameLocator('#EspagoFrame')
  await iframe.getByLabel('Imię').fill('Jan')
  await iframe.getByLabel('Nazwisko').fill('Kowalski')
  await iframe.getByLabel('Numer karty').fill('4012000000020006')
  await iframe.getByLabel('MM').fill('1')
  await iframe.getByLabel('RR').fill('30')
  await iframe.getByLabel('CVV').fill('123')
  await iframe.getByRole('button', { name: 'Pay' }).click()
}

export async function swpSuccess(page: Page) {
  await payOnSecureWebPage(page)
  await confirm3DSecure(page)
  await page.getByText('Back to shop').click()
}

export async function swpFail(page: Page) {
  await payOnSecureWebPage(page)
  await reject3DSecure(page)
  await page.getByText('Back to shop').click()
}

export async function iframe3Success(page: Page) {
  await payInIframe3(page, '0000 0002 000601/2029 CVV: 123', 'Payment successful!')
}

export async function iframe3Fail(page: Page) {
  await payInIframe3(page, '0000 0002 000612/2029 CVV: 683', 'Payment declined!')
}

export async function confirm3DSecure(page: Page) {
  const simulation = await open3DSecure(page)
  await simulation.locator('#confirm-btn').click()
}

export async function reject3DSecure(page: Page) {
  const simulation = await open3DSecure(page)
  await simulation.locator('#reject-btn').click()
}

async function open3DSecure(page: Page) {
  await page.waitForURL(/secure_web_page/)
  const simulation = page.frameLocator('iframe')
  await simulation.getByText('3D-Secure 2 Payment - simulation').waitFor()
  return simulation
}

async function payOnSecureWebPage(page: Page) {
  await page.getByLabel('Secure Web Page').check()
  await page.locator('#pay_btn').click()

  await page.waitForURL(/secure_web_page/)
  await payWithTestCard(page, '0000 0002 0006')
}

async function payInIframe3(page: Page, card: string, result: string) {
  await page.getByText('iFrame 3.0').click()
  await page.locator('#pay_btn').click()

  const espago = page.frameLocator('#espagoFrame')
  await payWithTestCard(espago, card)
  await espago.frameLocator('iframe[title="3D-Secure Authorization"]').getByText('Confirm', { exact: true }).click()
  await expect(espago.getByText(result)).toBeVisible({ timeout: 20_000 })
  await espago.getByRole('button', { name: 'Back to shop' }).click()
}

async function payWithTestCard(espago: Page | FrameLocator, card: string) {
  await espago.getByRole('tab', { name: 'Card', exact: true }).click()
  await espago.locator('#test-cards-modal-btn').click()
  await espago.getByText(card).first().click()
  await espago.locator('#submit_payment').click()
}
