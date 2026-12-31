# typed: strict
# frozen_string_literal: true

# @abstract
class Components::WalletModal < Components::Base
  #: (order: ::Order) -> void
  def initialize(order:)
    @order = order
  end

  #: -> void
  def view_template
    div(class: 'modal fade', id: modal_id, tabindex: '-1', aria_label: integration.label) do
      div(class: "modal-dialog modal-dialog-centered #{sheet_class}") do
        div(class: 'modal-content') { sheet }
      end
    end
  end

  private

  # @abstract
  #: -> String
  def modal_id = super

  # @abstract
  #: -> Integration::Base
  def integration = super

  # @abstract
  #: -> String
  def sheet_class = super

  # @abstract
  #: -> void
  def sheet = super

  #: (String text, String css_class) -> void
  def pay_button(text, css_class)
    button_to text, payments_path,
              params: { order_number: @order.public_id, integration: integration.name }, class: css_class, data: { turbo: false }
  end
end
