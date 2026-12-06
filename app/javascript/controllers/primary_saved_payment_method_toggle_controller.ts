import { Controller } from '@hotwired/stimulus'
import { patchTurboStream } from '../utils/requests'
import { application } from './application'

/**
 * Makes a saved payment method the user's primary one, or stops it being primary.
 **/
class PrimarySavedPaymentMethodToggleController extends Controller<HTMLElement> {
  static values = { url: String }

  declare readonly urlValue: string

  async toggle() {
    await patchTurboStream(this.urlValue)
  }
}

application.register('primary-saved-payment-method-toggle', PrimarySavedPaymentMethodToggleController)
