# typed: strict
# frozen_string_literal: true

module Components
  # Toggles the automatic renewal of the user's subscription.
  class AutoRenewToggleController < Controller
    self.controller_name = 'auto-renew-toggle'

    actions :toggle

    #: (url: String) -> void
    def initialize(url:)
      @url = url
    end

    # @override
    #: { -> void } -> void
    def view_template(&)
      div(data: { controller: self.class.controller_name, self.class.value_key(:url) => @url }, &)
    end
  end
end
