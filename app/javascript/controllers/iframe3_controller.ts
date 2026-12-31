import { Controller } from '@hotwired/stimulus'
import { loadEspagoMain, loadScript } from '../utils/requests'
import { application } from './application'

class Iframe3Controller extends Controller<HTMLElement> {
  static values = {
    publicKey: String,
    live: Boolean,
    espagoPaymentToken: String,
    espagoChargeId: String,
    finishPath: String,
  }

  declare readonly publicKeyValue: string
  declare readonly liveValue: boolean
  declare readonly espagoPaymentTokenValue: string
  declare readonly espagoChargeIdValue: string
  declare readonly finishPathValue: string

  connect() {
    loadEspagoMain()
      .then(() => this.loadIframe3())
      .then(() => this.showIframe3())
      .catch(error => console.error('Error:', error))
  }

  loadIframe3() {
    return loadScript('https://js.espago.com/espagoFrame.js')
  }

  async showIframe3() {
    const espagoFrame = new EspagoFrame({
      key: this.publicKeyValue,
      env: this.liveValue ? 'production' : 'sandbox',
      payment: this.espagoChargeIdValue,
      token: this.espagoPaymentTokenValue,
    })
    await espagoFrame.init()

    const finish = () => window.location.assign(this.finishPathValue)

    espagoFrame.open({ onPaymentResult: finish, onError: finish, onClose: finish })
  }
}

application.register('iframe3', Iframe3Controller)
