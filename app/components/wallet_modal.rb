# typed: strict
# frozen_string_literal: true

# @abstract
class Components::WalletModal < Components::Base
  #: (amount: BigDecimal) -> void
  def initialize(amount:)
    @amount = amount
  end

  #: -> void
  def view_template
    div(class: 'modal fade', id: modal_id, tabindex: '-1', aria_label: wallet_name) do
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
  #: -> String
  def wallet_name = super

  # @abstract
  #: -> String
  def sheet_class = super

  # @abstract
  #: -> void
  def sheet = super
end
