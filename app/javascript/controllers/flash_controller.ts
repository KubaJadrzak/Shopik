import { Controller } from '@hotwired/stimulus'
import { application } from './application'

class FlashController extends Controller<HTMLElement> {
  connect() {
    setTimeout(() => {
      this.remove()
    }, 3000)
  }

  remove() {
    this.element.remove()
  }
}

application.register('flash', FlashController)
