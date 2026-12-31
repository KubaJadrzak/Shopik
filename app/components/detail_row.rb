# typed: strict
# frozen_string_literal: true

class Components::DetailRow < Components::Base
  #: (title: String) -> void
  def initialize(title:)
    @title = title
  end

  #: { -> void } -> void
  def view_template(&)
    div(class: 'col d-flex justify-content-between') do
      strong { "#{@title}:" }
      whitespace
      yield
    end
  end
end
