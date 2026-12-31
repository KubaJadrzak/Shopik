# typed: strict
# frozen_string_literal: true

class Components::GooglePayButton < Components::Base
  #: -> void
  def view_template
    button(type: 'button', class: 'simulated-google-pay', data: { bs_toggle: 'modal', bs_target: "##{Components::GooglePayModal::ID}" }) do
      image_tag 'google_pay_buy.svg', alt: 'Buy with Google Pay'
    end
  end
end
