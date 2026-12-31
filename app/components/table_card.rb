# typed: strict
# frozen_string_literal: true

# @abstract
class Components::TableCard < Components::Base
  #: -> void
  def view_template
    div(class: 'card shadow mt-4') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-2') { heading }
        table(class: 'table table-striped') do
          thead do
            tr do
              columns.each { |column| th { column } }
            end
          end
          tbody { rows }
        end
      end
    end
  end

  private

  # @abstract
  #: -> String
  def heading = super

  # @abstract
  #: -> Array[String]
  def columns = super

  # @abstract
  #: -> void
  def rows = super
end
