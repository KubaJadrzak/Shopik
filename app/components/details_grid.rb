# typed: strict
# frozen_string_literal: true

# A grid of "Title: value" rows used by the detail cards.
#
# The first row takes the full width, the following rows are laid out
# in pairs on large screens and one per line on smaller ones.
#
#     render Components::DetailsGrid.new do |grid|
#       grid.item('Order Number') { order.public_id }
#       grid.item('Status') { render Components::StatusBadge.new(...) }
#     end
class Components::DetailsGrid < Components::Base
  #: -> void
  def initialize
    @count = 0 #: Integer
  end

  #: { (Components::DetailsGrid) -> void } -> void
  def view_template(&)
    div(class: 'row', &)
  end

  #: (String) { -> void } -> void
  def item(title, &)
    row_break if @count > 0
    @count += 1
    render Components::DetailRow.new(title:), &
  end

  private

  #: -> void
  def row_break
    div(class: @count.odd? ? 'w-100 mb-2' : 'w-100 mb-2 d-lg-none')
  end
end
