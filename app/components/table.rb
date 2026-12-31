# typed: strict
# frozen_string_literal: true

class Components::Table < Components::Base
  #: (columns: Array[String]) -> void
  def initialize(columns:)
    @columns = columns
  end

  #: { -> void } -> void
  def view_template(&)
    table(class: 'table table-striped') do
      thead do
        tr do
          @columns.each { |column| th { column } }
        end
      end
      tbody(&)
    end
  end
end
