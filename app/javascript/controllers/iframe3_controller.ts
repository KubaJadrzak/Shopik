import { Controller } from '@hotwired/stimulus'
import { loadScript } from '../utils/requests'
import { application } from './application'

/**
 * Opens the Espago iFrame 3.0 for a payment and posts its result back.
 **/
class Iframe3Controller extends Controller<HTMLElement> {
  static values = {
    publicKey: String,
    espagoPaymentToken: String,
    espagoPaymentId: String,
  }

  declare readonly publicKeyValue: string
  declare readonly espagoPaymentTokenValue: string
  declare readonly espagoPaymentIdValue: string

  connect() {
    this.loadEspagoMain()
      .then(() => this.loadIframe3())
      .then(() => this.showIframe3())
      .catch(error => console.error('Error:', error))
  }

  loadEspagoMain() {
    return loadScript('https://js.espago.com/espago-1.3.js')
  }

  loadIframe3() {
    return loadScript('https://js.espago.com/espagoFrame.js')
  }

  async showIframe3() {
    const espagoFrame = new EspagoFrame({
      key: this.publicKeyValue,
      env: 'sandbox',
      payment: this.espagoPaymentIdValue,
      token: this.espagoPaymentTokenValue,
    })
    await espagoFrame.init()

    // Quoted keys: this is the param name Rails reads, so it stays snake_case
    const onPaymentResult = () =>
      this.submitIframe3Result({ 'espago_payment_id': this.espagoPaymentIdValue })

    const onError = () =>
      this.submitIframe3Result({ 'espago_payment_id': this.espagoPaymentIdValue })

    const onClose = () =>
      this.submitIframe3Result({ 'espago_payment_id': this.espagoPaymentIdValue })

    espagoFrame.open({
      onPaymentResult,
      onError,
      onClose,
    })
  }

  submitIframe3Result(payload: Record<string, string> = {}) {
    const form = document.createElement('form')
    form.method = 'POST'
    form.action = '/payments/iframe3_callback'

    Object.entries(payload).forEach(([name, value]) => {
      const input = document.createElement('input')
      input.type = 'hidden'
      input.name = name
      input.value = value
      form.appendChild(input)
    })

    const csrfToken = document.querySelector<HTMLMetaElement>('meta[name="csrf-token"]')?.content

    if (csrfToken) {
      const csrf = document.createElement('input')
      csrf.type = 'hidden'
      csrf.name = 'authenticity_token'
      csrf.value = csrfToken
      form.appendChild(csrf)
    }
    document.body.appendChild(form)
    form.submit()
  }
}

application.register('iframe3', Iframe3Controller)
