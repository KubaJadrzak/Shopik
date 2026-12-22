import { FrameLocator, Page, expect } from '@playwright/test'
import { appEval } from '../support/on-rails'

async function openTestCards(scope: Page | FrameLocator) {
  await scope.getByRole('tab', { name: 'Card', exact: true }).click()
  await scope.locator('#test-cards-modal-btn').click()
}

export async function login(page: Page) {
  try {
    const response = await page.request.post('/sign_in_before_test')
    if (!response.ok()) {
      throw new Error(`Login failed with status: ${response.status()}`)
    }
  } catch (error) {
    console.error('Login failed:', error)
    throw error
  }
}

export async function swpSuccess(page: Page) {
  await expect(page.getByText('Choose Payment Method')).toBeVisible()
  await page.getByLabel('Secure Web Page').check()
  // eslint-disable-next-line playwright/no-wait-for-timeout
  await page.waitForTimeout(1000)
  await page.locator('#pay_btn').click()

  await page.waitForURL(/secure_web_page/)
  await openTestCards(page)
  await page.getByText('0000 0002 0006').first().click()
  await page.locator('#submit_payment').click()
  const secureFrame = page.frameLocator('iframe')
  await secureFrame.getByText('3D-Secure 2 Payment - simulation').waitFor()
  await secureFrame.locator('#confirm-btn').click()
  await page.getByText('Back to shop').click()
}

export async function swpFail(page: Page) {
  await expect(page.getByText('Choose Payment Method')).toBeVisible()
  await page.getByLabel('Secure Web Page').check()
  // eslint-disable-next-line playwright/no-wait-for-timeout
  await page.waitForTimeout(1000)
  await page.locator('#pay_btn').click()

  await page.waitForURL(/secure_web_page/)
  await openTestCards(page)
  await page.getByText('0000 0002 0006').first().click()
  await page.locator('#submit_payment').click()
  const secureFrame = page.frameLocator('iframe')
  await secureFrame.getByText('3D-Secure 2 Payment - simulation').waitFor()
  await secureFrame.locator('#reject-btn').click()
  await page.getByText('Back to shop').click()
}

export async function iframeSuccess(page: Page) {
  await page.waitForURL(/secure_web_page/)
  const secureFrame = page.frameLocator('iframe')
  await secureFrame.getByText('3D-Secure 2 Payment - simulation').waitFor()
  await secureFrame.locator('#confirm-btn').click()
}

export async function iframeFail(page: Page) {
  await page.waitForURL(/secure_web_page/)
  const secureFrame = page.frameLocator('iframe')
  await secureFrame.getByText('3D-Secure 2 Payment - simulation').waitFor()
  await secureFrame.locator('#reject-btn').click()
}

export async function fillCardIframe(page: Page) {
  await expect(page.getByText('Choose Payment Method')).toBeVisible()
  await page.getByRole('radio', { name: 'iFrame (legacy)', exact: true }).check()
  // eslint-disable-next-line playwright/no-wait-for-timeout
  await page.waitForTimeout(1000)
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

export async function payWithGooglePay(page: Page) {
  await page.getByRole('button', { name: 'Buy with Google Pay' }).click()
  await page.getByRole('button', { name: 'Continue' }).click()
}

export async function payWithApplePay(page: Page) {
  await page.getByRole('button', { name: 'Buy with Apple Pay' }).click()
  await page.getByRole('dialog', { name: 'Apple Pay' }).getByRole('button', { name: 'Pay', exact: true }).click()
}

export async function withCard(page: Page) {
  await expect(page.getByText('Choose Payment Method')).toBeVisible()
  await page.getByRole('radio', { name: /^\*{4} \*{4} \*{4} \d{4}/ }).check()
  // eslint-disable-next-line playwright/no-wait-for-timeout
  await page.waitForTimeout(1000)
  await page.locator('#pay_btn').click()
}

export async function placeOrder(page: Page) {
  await page.goto('/')
  await page.getByText('Add to Cart').first().click()
  await expect(page.getByText('Product added to cart!')).toBeVisible()
  await page.getByAltText('Cart').click()
  await expect(page.getByText('Your Cart')).toBeVisible()
  await page.getByText('Place Order').click()
}

export async function createCard(page: Page) {
  await placeOrder(page)
  await page.getByRole('switch', { name: 'Save card information for future payments' }).check()

  await swpSuccess(page)

  const orderNumber = await appEval('Order.last.public_id')
  await expect(page.getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
  await expect(page.getByText(orderNumber)).toBeVisible()
}

export async function iframe3Success(page: Page) {
  await page.getByText('iFrame 3.0').click()
  await page.locator('#pay_btn').click()
  await openTestCards(page.locator('#espagoFrame').contentFrame())
  await page.locator('#espagoFrame').contentFrame().getByText('0000 0002 000601/2029 CVV: 123').click()
  await page.locator('#espagoFrame').contentFrame().locator('#submit_payment').click()
  await page.locator('#espagoFrame').contentFrame().locator('iframe[title="3D-Secure Authorization"]').contentFrame().getByText('Confirm', { exact: true }).click()
  await expect(page.locator('#espagoFrame').contentFrame().getByText('Payment successful!')).toBeVisible({ timeout: 20_000 })
  await page.locator('#espagoFrame').contentFrame().getByRole('button', { name: 'Back to shop' }).click()
}

export async function iframe3Fail(page: Page) {
  await page.getByText('iFrame 3.0').click()
  await page.locator('#pay_btn').click()
  await openTestCards(page.locator('#espagoFrame').contentFrame())
  await page.locator('#espagoFrame').contentFrame().getByText('0000 0002 000612/2029 CVV: 683').click()
  await page.locator('#espagoFrame').contentFrame().locator('#submit_payment').click()
  await page.locator('#espagoFrame').contentFrame().locator('iframe[title="3D-Secure Authorization"]').contentFrame().getByText('Confirm', { exact: true }).click()
  await expect(page.locator('#espagoFrame').contentFrame().getByText('Payment declined!')).toBeVisible({ timeout: 20_000 })
  await page.locator('#espagoFrame').contentFrame().getByRole('button', { name: 'Back to shop' }).click()
}
