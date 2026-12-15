# typed: strict
# frozen_string_literal: true

# A simulated "Buy with Apple Pay" button that looks like the one Apple Pay JS renders.
class Components::ApplePayButton < Components::Base
  #: -> void
  def view_template
    button(type: 'button', class: 'simulated-apple-pay', data: { bs_toggle: 'modal', bs_target: "##{Components::ApplePayModal::ID}" }) do
      plain 'Buy with '
      image_tag 'apple_pay_mark.svg', alt: 'Apple Pay'
    end
  end
end
