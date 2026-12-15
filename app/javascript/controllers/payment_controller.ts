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

  selectedPaymentMethod!: string
  shouldSaveCard!: boolean

  connect() {
    this.loadEspagoMain()
      .then(() => this.loadIframe())
      .then(() => this.initializePayment())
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

  initializePayment() {
    this.updatePaymentMethod()
    this.updateSaveCard()
  }

  updatePaymentMethod() {
    const checked = this.paymentMethodTargets.find(r => r.checked)
    this.selectedPaymentMethod = checked ? checked.value : 'secure_web_page'
    if (checked && checked.value.startsWith('cli')) {
      this.saveCardTargets.forEach(c => {
        c.checked = false
        c.disabled = true
      })
    } else {
      this.saveCardTargets.forEach(c => {
        c.disabled = false
      })
    }
  }

  updateSaveCard() {
    this.shouldSaveCard = this.saveCardTargets.some(c => c.checked)
  }

  processPayment() {
    this.updateForm()
    console.log(this.selectedPaymentMethod)
    switch (this.selectedPaymentMethod) {
      case 'iframe':
        return showEspagoFrame()
      case 'iframe3':
        return this.formBtnTarget.click()
      default:
        this.formBtnTarget.click()
    }
  }

  payWithWallet({ params }: ActionEvent & { params: { wallet: string } }) {
    must(this.paymentMethodTargets.find(r => r.value === params.wallet)).checked = true
    this.formBtnTarget.click()
  }

  updateForm() {
    if (this.shouldSaveCard === true) {
      const saveCardInput = document.createElement('input')
      saveCardInput.type = 'hidden'
      saveCardInput.name = 'cof'
      saveCardInput.value = 'storing'
      this.formTarget.appendChild(saveCardInput)
    }
  }
}

application.register('payment', PaymentController)
