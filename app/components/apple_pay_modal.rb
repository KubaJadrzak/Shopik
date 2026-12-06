# typed: strict
# frozen_string_literal: true

# The Apple Pay payment sheet simulation opened by `Components::ApplePayController`.
class Components::ApplePayModal < Components::Base
  #: (amount: BigDecimal) -> void
  def initialize(amount:)
    @amount = amount
  end

  #: -> void
  def view_template
    div(class: 'modal fade', id: 'applePayModal', tabindex: '-1') do
      div(class: 'modal-dialog modal-dialog-centered') do
        div(class: 'modal-content text-center') do
          div(class: 'modal-header justify-content-center border-0') do
            h5(class: 'modal-title fw-bold') { 'Apple Pay Simulation' }
          end
          modal_body
          div(class: 'modal-footer justify-content-center border-0') do
            button(type: 'button', class: 'btn btn-link text-decoration-none', data: { bs_dismiss: 'modal' }) do
              'Cancel'
            end
          end
        end
      end
    end
  end

  private

  #: -> void
  def modal_body
    div(class: 'modal-body') do
      p(class: 'fw-semibold mb-2') { 'Shopik' }
      line('Item Total', number_to_currency(@amount))
      line('Shipping', 'Free')
      hr
      line('Total', number_to_currency(@amount), css: 'd-flex justify-content-between fw-bold mb-2')
      p(class: 'text-muted small mb-4') { 'This is a sandbox environment' }
      div(class: 'apple-pay-modal-button')
    end
  end

  #: (String, String?, ?css: String) -> void
  def line(label, value, css: 'd-flex justify-content-between mb-2')
    div(class: css) do
      span { label }
      span { value }
    end
  end
end
