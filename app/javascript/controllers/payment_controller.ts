import { must } from '../utils/misc'
import { application } from './application'
import { TypedController } from './typed_controller'

class PaymentController extends TypedController<
  HTMLElement,
  { integration: HTMLInputElement, saveCard: HTMLInputElement }
>() {
  static targets = ['integration', 'saveCard']

  get selectedIntegration() {
    return must(this.integrationTargets.find(radio => radio.checked)).value
  }

  updateSaveCard() {
    const savedCardSelected = this.selectedIntegration.startsWith('card_')
    if (savedCardSelected) this.saveCardTarget.checked = false
    this.saveCardTarget.disabled = savedCardSelected
  }

  openIframe(event: Event) {
    if (this.selectedIntegration !== 'iframe') return

    event.preventDefault()
    showEspagoFrame()
  }
}

application.register('payment', PaymentController)
