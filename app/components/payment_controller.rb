# typed: strict
# frozen_string_literal: true

module Components
  # Loads the Espago scripts and submits the payment form
  # with the payment method the user picked.
  class PaymentController < Controller
    self.controller_name = 'payment'

    actions :updatePaymentMethod, :updateSaveCard, :processPayment
    action :payWithWallet do
      param :wallet
    end
    targets :form, :formBtn, :paymentMethod, :saveCard

    #: (public_key: String) -> void
    def initialize(public_key:)
      @public_key = public_key
    end

    # @override
    #: ?{ -> void } -> void
    def view_template(&)
      div(
        data:  {
          controller: self.class.controller_name,
          self.class.value_key(:public_key) => @public_key,
        },
        class: 'container',
        style: 'max-width: 480px',
        &
      )
    end
  end
end
