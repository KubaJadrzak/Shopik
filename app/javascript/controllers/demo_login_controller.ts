import { Controller } from '@hotwired/stimulus'
import { must } from '../utils/misc'
import { application } from './application'

/**
 * Fills in the sign in form with a demo account and submits it.
 **/
class DemoLoginController extends Controller<HTMLElement> {
  static values = { email: String, password: String }

  declare readonly emailValue: string
  declare readonly passwordValue: string

  login() {
    must(document.querySelector<HTMLInputElement>('input[type="email"]')).value = this.emailValue
    must(document.querySelector<HTMLInputElement>('input[type="password"]')).value = this.passwordValue
    must(document.querySelector('form')).submit()
  }
}

application.register('demo-login', DemoLoginController)
