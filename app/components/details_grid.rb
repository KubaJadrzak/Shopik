# typed: strict
# frozen_string_literal: true

class Components::DetailsGrid < Components::Base
  #: -> void
  def initialize
    @count = 0 #: Integer
  end

  #: { (Components::DetailsGrid) -> void } -> void
  def view_template(&)
    div(class: 'row', &)
  end

  #: (String, String?) -> void
  def text(title, value)
    item(title) { value.presence || 'N/A' }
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
