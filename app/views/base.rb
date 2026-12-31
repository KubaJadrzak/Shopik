# typed: strict
# frozen_string_literal: true

# @abstract
class Views::Base < Components::Base
  #: { -> void } -> void
  def around_template(&)
    render(Components::Layout.new) { super }
  end
end
