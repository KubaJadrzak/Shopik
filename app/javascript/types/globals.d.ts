// The parts of third-party payment SDKs (loaded from <script> tags at runtime) that the controllers use.

/** Opens the Espago iFrame, defined by https://js.espago.com/iframe.js */
declare function showEspagoFrame(): void

/** Espago iFrame 3.0, defined by https://js.espago.com/espagoFrame.js */
declare class EspagoFrame {
  constructor(options: { key: string, env: 'production' | 'sandbox', payment: string, token: string })
  init(): Promise<void>
  open(callbacks: { onPaymentResult: () => void, onError: () => void, onClose: () => void }): Promise<void>
}
