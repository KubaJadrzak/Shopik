import type { ActionEvent } from '@hotwired/stimulus'
import { must } from '../utils/misc'
import { loadScript } from '../utils/requests'
import { application } from './application'
import { TypedController } from './typed_controller'

/**
 * Loads the Espago scripts and submits the payment form
 * with the payment method the user picked.
 **/
class PaymentController extends TypedController<
  HTMLElement,
  {
    form: HTMLFormElement,
    formBtn: HTMLInputElement,
    paymentMethod: HTMLInputElement,
    saveCard: HTMLInputElement,
  }
>() {
  static values = { publicKey: String }
  static targets = ['form', 'formBtn', 'paymentMethod', 'saveCard']

  declare readonly publicKeyValue: string

  connect() {
    this.loadEspagoMain()
      .then(() => this.loadIframe())
      .then(() => this.updatePaymentMethod())
      .catch(error => console.error('Error:', error))
  }

  loadEspagoMain() {
    return loadScript('https://js.espago.com/espago-1.3.js')
  }

  loadIframe() {
    return loadScript('https://js.espago.com/iframe.js', {
      'async': 'true',
      'data-id': 'EspagoFrameScript',
      'data-key': this.publicKeyValue,
      'data-live': 'false',
      'data-button': 'Pay',
    })
  }

  get selectedPaymentMethod() {
    return this.paymentMethodTargets.find(r => r.checked)?.value ?? 'secure_web_page'
  }

  updatePaymentMethod() {
    const savedCardSelected = this.selectedPaymentMethod.startsWith('card_')
    this.saveCardTargets.forEach(c => {
      if (savedCardSelected) c.checked = false
      c.disabled = savedCardSelected
    })
  }

  processPayment() {
    if (this.selectedPaymentMethod === 'iframe') return showEspagoFrame()

    this.formBtnTarget.click()
  }

  payWithWallet({ params }: ActionEvent & { params: { wallet: string } }) {
    must(this.paymentMethodTargets.find(r => r.value === params.wallet)).checked = true
    this.formBtnTarget.click()
  }
}

application.register('payment', PaymentController)
