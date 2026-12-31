# typed: strict
# frozen_string_literal: true

module Components
  class PaymentController < Controller
    self.controller_name = 'payment'

    actions :updateSaveCard, :openIframe
    targets :integration, :saveCard

    # @override
    #: ?{ -> void } -> void
    def view_template(&)
      div(data: { controller: self.class.controller_name }, class: 'container', style: 'max-width: 480px', &)
    end
  end
end
