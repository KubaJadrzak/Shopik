# typed: strict
# frozen_string_literal: true

# @abstract
class Components::DetailsCard < Components::Base
  #: -> void
  def view_template
    div(class: 'card shadow') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-4') { heading }
        render(Components::DetailsGrid.new) { |grid| add_items(grid) }
      end
      below_details
    end
  end

  private

  # @abstract
  #: -> String
  def heading = super

  # @abstract
  #: (Components::DetailsGrid grid) -> void
  def add_items(grid) = super

  #: -> void
  def below_details = nil
end
