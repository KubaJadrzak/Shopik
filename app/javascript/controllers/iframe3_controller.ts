import { Controller } from '@hotwired/stimulus'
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

  async connect() {
    try {
      await this.openFrame()
    } catch (error) {
      console.error(error)
      this.finishPayment()
    }
  }

  async openFrame() {
    const espagoFrame = new EspagoFrame({
      key: this.publicKeyValue,
      env: this.liveValue ? 'production' : 'sandbox',
      payment: this.espagoChargeIdValue,
      token: this.espagoPaymentTokenValue,
    })
    await espagoFrame.init()

    const finishPayment = () => this.finishPayment()
    await espagoFrame.open({ onPaymentResult: finishPayment, onError: finishPayment, onClose: finishPayment })
  }

  finishPayment() {
    window.location.assign(this.finishPathValue)
  }
}

application.register('iframe3', Iframe3Controller)
