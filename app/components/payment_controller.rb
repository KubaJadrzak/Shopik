# typed: strict
# frozen_string_literal: true

module Components
  class PaymentController < Controller
    self.controller_name = 'payment'

    actions :updateSaveCard, :processPayment
    action :payWithWallet do
      param :wallet
    end
    targets :form, :formBtn, :integration, :saveCard

    # @override
    #: ?{ -> void } -> void
    def view_template(&)
      div(
        data:  {
          controller: self.class.controller_name,
          self.class.value_key(:public_key) => Shopik.espago_public_key,
          self.class.value_key(:live)       => Shopik.espago_live?.to_s,
        },
        class: 'container',
        style: 'max-width: 480px',
        &
      )
    end
  end
end
