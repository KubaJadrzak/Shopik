// The parts of third-party payment SDKs (loaded from <script> tags at runtime) that the controllers use.

/** Opens the Espago iFrame, defined by https://js.espago.com/iframe.js */
declare function showEspagoFrame(): void

/** Espago iFrame 3.0, defined by https://js.espago.com/espagoFrame.js */
declare class EspagoFrame {
  constructor(options: { key: string, env: string, payment: string, token: string })
  init(): Promise<void>
  open(callbacks: { onPaymentResult: () => void, onError: () => void, onClose: () => void }): void
}

/** Defined by https://applepay.cdn-apple.com/jsapi/1.latest/apple-pay-sdk.js and by Safari */
declare class ApplePaySession {
  static canMakePayments(): boolean
}

/** Google Pay API, defined by https://pay.google.com/gp/p/js/pay.js */
declare namespace google.payments.api {
  interface PaymentData {
    paymentMethodData: { tokenizationData: { token: string } }
  }

  class PaymentsClient {
    constructor(options: { environment: 'TEST' | 'PRODUCTION' })
    isReadyToPay(request: object): Promise<{ result: boolean }>
    createButton(options: { onClick: () => void, buttonSizeMode?: 'static' | 'fill' }): HTMLElement
    loadPaymentData(request: object): Promise<PaymentData>
  }
}

interface Window {
  ApplePaySession?: typeof ApplePaySession
  google?: { payments?: typeof google.payments }
}
