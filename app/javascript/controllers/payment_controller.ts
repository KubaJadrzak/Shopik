import type { ActionEvent } from '@hotwired/stimulus'
import { must } from '../utils/misc'
import { loadEspagoMain, loadScript } from '../utils/requests'
import { application } from './application'
import { TypedController } from './typed_controller'

class PaymentController extends TypedController<
  HTMLElement,
  {
    form: HTMLFormElement,
    formBtn: HTMLInputElement,
    integration: HTMLInputElement,
    saveCard: HTMLInputElement,
  }
>() {
  static values = { publicKey: String, live: Boolean }
  static targets = ['form', 'formBtn', 'integration', 'saveCard']

  declare readonly publicKeyValue: string
  declare readonly liveValue: boolean

  connect() {
    loadEspagoMain()
      .then(() => this.loadIframe())
      .then(() => this.updateSaveCard())
      .catch(error => console.error('Error:', error))
  }

  loadIframe() {
    return loadScript('https://js.espago.com/iframe.js', {
      'async': 'true',
      'data-id': 'EspagoFrameScript',
      'data-key': this.publicKeyValue,
      'data-live': String(this.liveValue),
      'data-button': 'Pay',
    })
  }

  get selectedIntegration() {
    return this.integrationTargets.find(r => r.checked)?.value ?? 'secure_web_page'
  }

  updateSaveCard() {
    const savedCardSelected = this.selectedIntegration.startsWith('card_')
    this.saveCardTargets.forEach(c => {
      if (savedCardSelected) c.checked = false
      c.disabled = savedCardSelected
    })
  }

  processPayment() {
    if (this.selectedIntegration === 'iframe') return showEspagoFrame()

    this.formBtnTarget.click()
  }

  payWithWallet({ params }: ActionEvent & { params: { wallet: string } }) {
    must(this.integrationTargets.find(r => r.value === params.wallet)).checked = true
    this.formBtnTarget.click()
  }
}

application.register('payment', PaymentController)
