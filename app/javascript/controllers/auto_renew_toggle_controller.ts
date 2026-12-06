import { Controller } from '@hotwired/stimulus'
import { patchTurboStream } from '../utils/requests'
import { application } from './application'

/**
 * Toggles the automatic renewal of the user's subscription.
 **/
class AutoRenewToggleController extends Controller<HTMLElement> {
  static values = { url: String }

  declare readonly urlValue: string

  async toggle() {
    await patchTurboStream(this.urlValue)
  }
}

application.register('auto-renew-toggle', AutoRenewToggleController)
