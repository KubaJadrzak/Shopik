import { must } from './misc'

/**
 * Selects the hidden `payment_method` radio with the given id
 * and submits the payment form through its hidden submit button.
 */
export function submitPaymentFormWith(paymentMethodId: string) {
  document
    .querySelectorAll<HTMLInputElement>('input[name="payment_method"]')
    .forEach(r => r.checked = false)

  must(document.querySelector<HTMLInputElement>(`#${paymentMethodId}`)).checked = true

  const submitBtn = document.querySelector<HTMLInputElement>('#espago_form [data-payment-target="formBtn"]')
  if (submitBtn) submitBtn.click()
}
