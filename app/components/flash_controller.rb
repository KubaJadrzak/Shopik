# typed: strict
# frozen_string_literal: true

module Components
  # A flash message that removes itself after a few seconds or when closed.
  class FlashController < Controller
    self.controller_name = 'flash'

    actions :remove

    #: (type: String, message: String) -> void
    def initialize(type:, message:)
      @type = type
      @message = message
    end

    # @override
    #: ?{ -> void } -> void
    def view_template(&)
      div(
        class: class_list(
          'alert',
          @type == 'notice' ? 'alert-success' : 'alert-danger',
          'alert-dismissible fade show shadow position-fixed mt-4 top-0 start-50 translate-middle-x flash-message',
        ),
        data:  { controller: self.class.controller_name },
        style: 'min-width: 320px;',
      ) do
        div { @message }
        button(
          type:       'button',
          class:      'btn-close',
          data:       { action: self.class.remove_action },
          aria_label: 'Close',
        )
      end
    end
  end
end
