# typed: strict
# frozen_string_literal: true

# The centered card with a colored header used by the account forms.
class Components::DeviseCard < Components::Base
  # @param column is the Bootstrap column class that sets the card's width
  #: (title: String, ?column: String) -> void
  def initialize(title:, column: 'col-lg-7')
    @title = title
    @column = column
  end

  #: { -> void } -> void
  def view_template(&)
    div(class: 'container') do
      div(class: 'row justify-content-center') do
        div(class: @column) do
          div(class: 'card shadow-sm') do
            div(class: 'card-header text-white text-center', style: 'background-color: #9B111E;') do
              h3 { @title }
            end
            div(class: 'card-body', &)
          end
        end
      end
    end
  end
end
